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
var _wave_times: Array = []
var _wave_used: Array = []
var _a := {}
## Every attack so far, and the heavy ones (followers included), to keep
## the heavy share on target.
var attacks_total := 0
var attacks_heavy := 0


func _ready() -> void:
	_attackers = Config.value("d4_brain", "attackers")
	_chain_attackers = Config.value("d4_counter", "chain_attackers")
	_fill_delay = Config.value("d4_brain", "slot_fill_delay")
	_far = Config.value("d4_brain", "far_distance")
	for key: String in ["heavy_share", "follow_chance", "wave_time", "share_correction"]:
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
	if fight == null or fight.player == null:
		return
	if not enabled:
		for d: D4Driver in fight.drivers:
			d.has_slot = false
		extra = null
		_fill_wait = 0.0
		return
	if extra and (not is_instance_valid(extra) or not extra.has_slot):
		extra = null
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


func _start_wave(lead: D4Driver) -> void:
	if randf() >= _a.follow_chance:
		return
	var count := randi_range(_a.followers_min, _a.followers_max)
	waves += 1
	wave_sizes.append(count)
	_wave_on = true
	_wave_clock = 0.0
	_wave_used = [lead]
	_wave_times.clear()
	var t := 0.0
	for i in count:
		t += randf_range(_a.follow_gap[0], _a.follow_gap[1])
		_wave_times.append(minf(t, _a.wave_time))


## Starts each follower's heavy when his time comes (a free slot holder
## who hasn't attacked in this wave; a third one may take the extra slot).
## Returns the attackers now holding a slot.
func _run_wave(delta: float, holding: int) -> int:
	_wave_clock += delta
	if _wave_times.is_empty() or _wave_clock > _a.wave_time:
		_wave_on = false
		_wave_times.clear()
		return holding
	if _wave_clock < _wave_times[0]:
		return holding
	for d: D4Driver in fight.drivers:
		if d.has_slot and not _wave_used.has(d) and d.attack_heavy_now():
			_follow(d)
			return holding
	# Nobody free: one more attacker for the wave, if the extra slot is open.
	if extra == null and holding < _chain_attackers:
		var pick := _closest_waiting()
		if pick:
			pick.take_slot()
			extra = pick
			slots_given += 1
			extra_slots_given += 1
			if pick.attack_heavy_now():
				_follow(pick)
			return holding + 1
	return holding


func _follow(d: D4Driver) -> void:
	_wave_used.append(d)
	_wave_times.pop_front()
	followers_started += 1
	attacks_total += 1
	attacks_heavy += 1
	if _wave_times.is_empty():
		_wave_on = false


## A heavy wave is running (its followers may include a 4th attacker).
func in_wave() -> bool:
	return _wave_on
