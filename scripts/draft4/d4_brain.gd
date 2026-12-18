class_name D4Brain
extends Node
## The one shared driver brain (GDD "Driver behaviour"): it hands out the
## attacker slots. At most `attackers` drivers hold one; the rest wait.
##  - A slot holder who is down, can't fight, or is further than
##    far_distance from Player 1 gives it up.
##  - A free slot goes to the waiting driver closest to Player 1,
##    slot_fill_delay seconds after it freed up (at once at the start).
##  - Designer change: while Player 1 dodges in a counter chain, one extra
##    driver may attack ([d4_counter] chain_attackers = 4). The closest
##    waiting driver gets the extra slot at once and attacks straight away;
##    once the chain is over and his attack is done, he gives it back.
##  - Designer change: light and heavy attacks. When a slot holder's swing
##    is due, `choose_heavy()` makes it heavy with the "own heavy chance"
##    (worked out from [d4_attacks] heavy_share) and light otherwise. A
##    heavy started on his own leads a heavy wave: with follow_chance, 1 to
##    3 others (random) follow with heavies, a short gap apart, so the
##    player can counter and chain them. A third follower gets the extra
##    (4th) slot for the wave.
## Each driver runs his own four states (D4Driver.Mind) from his slot.
## Numbers: [d4_brain] and [d4_counter] in the data file.

## Off: drivers stand in their stance and don't attack (debug).
var enabled := true
var fight: D4Fight
## For tests: slots handed out so far, and extra (chain) slots among them.
var slots_given := 0
var extra_slots_given := 0
## The driver holding the extra chain slot, if any.
var extra: D4Driver

var _attackers := 3
var _chain_attackers := 4
var _fill_delay := 1.0
var _far := 9.0
var _fill_wait := 0.0
## Heavy waves.
var own_heavy_chance := 0.2
## For tests: waves started, and how many followers each one asked for.
var waves := 0
var wave_sizes: Array = []
var followers_started := 0
var _wave_on := false
var _wave_clock := 0.0
## The planned followers still to start: [driver, time into the wave].
var wave_plan: Array = []
var _wave_lead: D4Driver = null
var _a := {}
## Game time, and when the last light wind-up started.
var _clock := 0.0
var _last_light := -100.0
## Every attack so far, and the heavy ones (followers included), to keep
## the heavy share on target.
var attacks_total := 0
var attacks_heavy := 0


func _ready() -> void:
	_attackers = Config.value("d4_brain", "attackers")
	_chain_attackers = Config.value("d4_counter", "chain_attackers")
	_fill_delay = Config.value("d4_brain", "slot_fill_delay")
	_far = Config.value("d4_brain", "far_distance")
	for key: String in ["heavy_share", "follow_chance", "wave_time", "share_correction", "light_gap"]:
		_a[key] = float(Config.value("d4_attacks", key))
	_a.followers_min = int(Config.value("d4_attacks", "followers_min"))
	_a.followers_max = int(Config.value("d4_attacks", "followers_max"))
	_a.follow_gap = Config.value("d4_attacks", "follow_gap")
	# The own heavy chance that makes heavy_share of all attacks heavy, once
	# the followers are added: H = h(1 + m) / (1 + h m), m = followers per
	# lead on average, so h = H / (1 + m(1 - H)).
	var m: float = _a.follow_chance * (_a.followers_min + _a.followers_max) / 2.0
	own_heavy_chance = _a.heavy_share / (1.0 + m * (1.0 - _a.heavy_share))


## Drivers holding a slot now.
func attackers() -> Array:
	return fight.drivers.filter(func(d: D4Driver) -> bool: return d.has_slot)


## Player 1 is dodging in a heavy counter chain (the extra attacker is
## allowed).
func in_chain() -> bool:
	return fight.player != null and fight.player.state == D4Player.State.COUNTER and fight.player.chain_heavy


func _physics_process(delta: float) -> void:
	_clock += delta
	if fight == null or fight.player == null:
		return
	if not enabled:
		for d: D4Driver in fight.drivers:
			d.has_slot = false
		extra = null
		_fill_wait = 0.0
		return
	if fight.finisher_running:
		return  # everyone else is stunned (Milestone 8)
	if extra and (not is_instance_valid(extra) or not extra.has_slot):
		extra = null
	_send_helpers()
	var chain := in_chain()
	var holding := 0
	for d: D4Driver in fight.drivers:
		if not d.has_slot:
			continue
		if not d.can_fight() or _distance(d) > _far:
			d.has_slot = false
			if d != extra:
				_fill_wait = _fill_delay
		else:
			holding += 1
	# The chain is over: the extra attacker gives his slot back once his
	# attack is done.
	if extra and not chain and not _wave_on and holding > _attackers and not extra.is_attacking():
		extra.has_slot = false
		extra = null
		holding -= 1
	if _wave_on:
		holding = _run_wave(delta, holding)
	if holding >= (_chain_attackers if chain else _attackers):
		return
	if chain and holding >= _attackers and extra == null:
		var pick := _closest_waiting()
		if pick:
			pick.take_slot(true)
			extra = pick
			slots_given += 1
			extra_slots_given += 1
		return
	if holding >= _attackers:
		return
	if _fill_wait > 0.0:
		_fill_wait -= delta
		return
	var best := _closest_waiting()
	if best:
		best.take_slot()
		slots_given += 1


## The waiting driver closest to Player 1 who can fight and isn't far.
func _closest_waiting() -> D4Driver:
	var best: D4Driver = null
	var best_dist := INF
	for d: D4Driver in fight.drivers:
		if d.has_slot or not d.can_fight():
			continue
		var dist := _distance(d)
		if dist <= _far and dist < best_dist:
			best_dist = dist
			best = d
	return best


func _distance(d: Node3D) -> float:
	return D4Player.flat_distance(d.global_position, fight.player.global_position)


## A slot holder's swing is due: heavy or light? A heavy started on his own
## (no wave running) leads a new heavy wave.
## `paused`: a heavy counter chain is running, so a light roll doesn't
## start (and isn't counted); the driver tries again shortly.
func choose_heavy(d: D4Driver, paused := false) -> bool:
	# The worked-out chance, nudged towards heavy_share by how far off the
	# fight has been so far (overlapping waves start fewer followers than the
	# sum assumes).
	# During a wave only its planned drivers attack heavy (designer change).
	if _wave_on:
		if paused:
			return false
		attacks_total += 1
		return false
	var chance: float = own_heavy_chance
	if attacks_total >= 8:
		var off: float = _a.heavy_share - float(attacks_heavy) / attacks_total
		chance = clampf(chance + off * _a.share_correction, 0.02, 0.8)
	var is_heavy := randf() < chance
	if paused and not is_heavy:
		return false
	attacks_total += 1
	if is_heavy:
		attacks_heavy += 1
	if is_heavy and not _wave_on:
		_start_wave(d)
	return is_heavy


## Plans the wave when it starts (designer change): how many follow, which
## drivers (shuffled, so it looks random) and when each starts his heavy.
## Slot holders are picked first; one more may take the extra slot.
func _start_wave(lead: D4Driver) -> void:
	if randf() >= _a.follow_chance:
		return
	var holders: Array = []
	var others: Array = []
	for d: D4Driver in fight.drivers:
		if d == lead or not d.can_defend() or d.is_helping() or d.out or fight.player.is_queued(d):
			continue
		(holders if d.has_slot else others).append(d)
	holders.shuffle()
	others.shuffle()
	var pool: Array = holders.duplicate()
	if extra == null and not others.is_empty():
		pool.append(others[0])  # a 4th attacker, let in for the wave
	var count := mini(randi_range(_a.followers_min, _a.followers_max), pool.size())
	if count == 0:
		return
	var picked: Array = pool.slice(0, count)
	picked.shuffle()  # the order they come in
	waves += 1
	wave_sizes.append(count)
	_wave_on = true
	_wave_clock = 0.0
	_wave_lead = lead
	wave_plan.clear()
	var t := 0.0
	for d: D4Driver in picked:
		t += randf_range(_a.follow_gap[0], _a.follow_gap[1])
		wave_plan.append([d, minf(t, _a.wave_time)])


## Starts each planned follower's heavy when his time comes (or as soon as
## he is free after it); one without a slot takes the extra slot.
## Returns the attackers now holding a slot.
func _run_wave(delta: float, holding: int) -> int:
	_wave_clock += delta
	if wave_plan.is_empty() or _wave_clock > _a.wave_time:
		_end_wave()
		return holding
	var next: Array = wave_plan[0]
	var d: D4Driver = next[0]
	if not is_instance_valid(d) or not d.can_defend():
		wave_plan.pop_front()  # knocked down meanwhile: he drops out
		return holding
	if _wave_clock < next[1]:
		return holding
	if not d.has_slot:
		if extra != null or holding >= _chain_attackers:
			return holding  # wait for the extra slot
		d.take_slot()
		extra = d
		slots_given += 1
		extra_slots_given += 1
		holding += 1
	if d.attack_heavy_now():
		wave_plan.pop_front()
		followers_started += 1
		attacks_total += 1
		attacks_heavy += 1
		if wave_plan.is_empty():
			_end_wave()
	return holding


func _end_wave() -> void:
	_wave_on = false
	wave_plan.clear()
	_wave_lead = null


## Driver `d` is in the running wave: its lead, or planned to follow.
func in_wave_plan(d: Node3D) -> bool:
	if not _wave_on:
		return false
	if d == _wave_lead:
		return true
	for e: Array in wave_plan:
		if e[0] == d:
			return true
	return false


## A heavy wave is running (its followers may include a 4th attacker).
func in_wave() -> bool:
	return _wave_on


## Light wind-ups come at least light_gap seconds apart (designer change).
func light_free() -> bool:
	return _clock - _last_light >= float(_a.light_gap) - 0.0001


func note_light() -> void:
	_last_light = _clock


## Driver `d` leaves the fight: out of the wave plan and the extra slot.
func forget(d: Node3D) -> void:
	wave_plan = wave_plan.filter(func(e: Array) -> bool: return e[0] != d)
	if _wave_lead == d:
		_wave_lead = null
	if extra == d:
		extra = null


## Milestone 7: each driver who goes down gets the nearest inactive driver
## (waiting with no slot, not in a heavy wave, not owed a counter-strike) as
## his helper, while help can still save time on the ground.
func _send_helpers() -> void:
	var window: float = Config.value("d4_help", "help_send_window")
	for d: D4Driver in fight.drivers:
		if not d.is_down() or d.out or d.helper != null or d.state_time > window or d._help_refused:
			continue
		var best: D4Driver = null
		var best_dist := INF
		for h: D4Driver in fight.drivers:
			if h == d or h.is_npc or d.is_npc or h.has_slot or not h.can_fight() or h.is_attacking() or h.state != D4Driver.State.IDLE:
				continue
			if in_wave_plan(h) or fight.player.is_queued(h):
				continue
			var dist := D4Player.flat_distance(h.global_position, d.global_position)
			if dist < best_dist:
				best_dist = dist
				best = h
		if best:
			best.start_help(d)
