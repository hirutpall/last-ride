class_name D5Brain
extends D4Brain
## The Draft 5 wave brain (GDD "Driver waves: light and heavy attacks").
## Built on the Draft 4 brain, which still hands out the 3 attacker slots,
## refills a free slot after [d4_brain] slot_fill_delay, lets the extra (4th)
## attacker in during a heavy counter chain, and sends helpers. What changes:
## attackers no longer swing on their own rhythm. The brain sends WAVES:
##  - a wave is light ([d5_waves] light_share, 60%) or heavy (40%);
##  - its members are the slot holders free to attack (up to 3);
##  - light wave: every member steps in with a light attack (the Draft 4
##    light_gap still spaces their wind-ups, so each can be countered);
##  - heavy wave: each member is planned heavy with heavy_member_chance
##    (60%), at least one, decided before it starts. The heavies step in one
##    after another (heavy_stagger apart, so they can be countered and
##    chained), and the other members fall back to the circle;
##  - each member swings once. The next wave starts wave_gap (1 s) after the
##    last swing of this one has finished.
## Kept from Draft 4 (designer decision): light attacks at 70% damage with
## the spark, heavy-counter knockdowns, chains of up to 4 with the extra
## attacker, and the drivers outside a heavy chain frozen in slow motion
## (planned heavies are not frozen: in_wave_plan()).
## The slots will be shared with hostile NPCs from Milestone 8.

signal wave_started(kind: String, members: Array, heavies: Array)
signal wave_ended(kind: String)

enum Kind { NONE, LIGHT, HEAVY }

## The running wave (NONE between waves).
var kind := Kind.NONE
var members: Array = []
var heavies: Array = []
## For tests and the readout.
var waves_light := 0
var waves_heavy := 0
## One entry per wave: {kind, members, heavies, start, first_swing, end}.
var wave_log: Array = []
## Seconds until the next wave may start.
var gap_left := 0.0
## Draft 5 Milestone 5, the taunt: `held` stops waves (and ends the running
## one) during his taunt animation; while `reckless` is active every wave
## is a full heavy wave (every member heavy: an icon over every attack, all
## chainable; [d5_taunt] reckless_all_heavy), reckless_wave_gap apart.
var held := false
var reckless: D5Reckless
## Milestone 8: the allied NPCs (D5Joins). ally_target_share of wave
## attacks go at the nearest standing ally instead of Player 1. Hostile
## NPCs (D5Enemy, is_npc) share the slots but only ever attack light.
var allies: Array = []
var ally_attacks := 0
## Debug: the next wave's kind, forced ("" = random).
var force_next := ""

## The formation (designer change): each ring's turn (radians) and which
## way it drifts.
var ring_turn := {"attack": 0.0, "wait": 0.0}
var _drift_dir := 1.0
var _flip_left := 4.0
var _ring_members := {"attack": [], "wait": []}
var _pending: Array = []  # [driver, start second into the wave, heavy]
var _started: Array = []
var _wave_t := 0.0
var _w := {}


func _ready() -> void:
	super()
	for key: String in ["light_share", "heavy_member_chance", "wave_gap", "member_wait", "wave_timeout"]:
		_w[key] = float(Config.value("d5_waves", key))
	_w.heavy_stagger = Config.value("d5_waves", "heavy_stagger")
	gap_left = _w.wave_gap


func _physics_process(delta: float) -> void:
	super(delta)  # slots, the extra chain attacker, helpers
	if fight == null or fight.player == null or not enabled or fight.finisher_running or fight.over:
		return
	_formation(delta)
	# Only waves start attacks (the extra chain attacker excepted).
	for d: D4Driver in fight.drivers:
		if d.has_slot and d != extra:
			d._swing_due = 1.0e9
	if held:
		if kind != Kind.NONE:
			_end()
		gap_left = maxf(gap_left, 0.0)
		return
	if kind == Kind.NONE:
		gap_left -= delta
		if gap_left <= 0.0:
			_plan()
	else:
		_run(delta)


## Slot holders free to start an attack now.
func _free_members() -> Array:
	return fight.drivers.filter(func(d: D4Driver) -> bool:
		return d.has_slot and d != extra and d.can_fight() and d.state == D4Driver.State.IDLE \
				and d.mind != D4Driver.Mind.ATTACKING and d.mind != D4Driver.Mind.HELPING \
				and not fight.player.is_queued(d))


func _plan() -> void:
	var free := _free_members()
	if free.is_empty():
		gap_left = 0.2  # nobody free yet: look again shortly
		return
	free.shuffle()
	var heavy_wave: bool
	if force_next != "":
		heavy_wave = force_next == "heavy"
		force_next = ""
	else:
		heavy_wave = randf() >= float(_w.light_share)
	var all_heavy := _reckless_now() and bool(Config.value("d5_taunt", "reckless_all_heavy"))
	if all_heavy:
		heavy_wave = true
	if heavy_wave and free.all(func(x: D4Driver) -> bool: return x.is_npc):
		heavy_wave = false  # only NPCs free: they punch light
	kind = Kind.HEAVY if heavy_wave else Kind.LIGHT
	members = free
	heavies = []
	_pending.clear()
	_started.clear()
	_wave_t = 0.0
	if heavy_wave:
		for d: D4Driver in free:
			if d.is_npc:
				continue  # NPCs punch light only
			if all_heavy or randf() < float(_w.heavy_member_chance):
				heavies.append(d)
		if heavies.is_empty():
			var drivers_free := free.filter(func(x: D4Driver) -> bool: return not x.is_npc)
			if not drivers_free.is_empty():
				heavies.append(drivers_free[0])
		var t := 0.0
		for i in heavies.size():
			if i > 0:
				t += randf_range(_w.heavy_stagger[0], _w.heavy_stagger[1])
			_pending.append([heavies[i], t, true])
		# NPC members come in with their light punch after the heavies.
		for d: D4Driver in free:
			if d.is_npc:
				t += randf_range(_w.heavy_stagger[0], _w.heavy_stagger[1])
				_pending.append([d, t, false])
		# The others fall back to the circle for this wave.
		for d: D4Driver in free:
			if not heavies.has(d) and not d.is_npc and d.mind == D4Driver.Mind.CIRCLING:
				d._set_mind(D4Driver.Mind.RETREATING)
		waves_heavy += 1
		waves += 1
		wave_sizes.append(heavies.size())
	else:
		for d: D4Driver in free:
			_pending.append([d, 0.0, false])
		waves_light += 1
	wave_log.append({"kind": "heavy" if heavy_wave else "light", "members": free.size(),
			"heavies": heavies.size(), "start": _clock, "first_swing": -1.0, "end": -1.0})
	wave_started.emit("heavy" if heavy_wave else "light", members, heavies)


func _run(delta: float) -> void:
	_wave_t += delta
	var still: Array = []
	for e: Array in _pending:
		var d: D4Driver = e[0]
		if not is_instance_valid(d) or not d.can_fight() or not d.has_slot:
			continue  # down, out or lost his slot: he drops out of the wave
		if _wave_t < float(e[1]):
			still.append(e)
			continue
		if d.state == D4Driver.State.IDLE and d.mind != D4Driver.Mind.ATTACKING and not d.hit_locked() \
				and d.mind != D4Driver.Mind.HELPING and not fight.player.is_queued(d):
			d._begin_attack(bool(e[2]))
			d.attack_target = _ally_for(d)
			_started.append(d)
			attacks_total += 1
			if e[2]:
				attacks_heavy += 1
		elif _wave_t - float(e[1]) < float(_w.member_wait):
			still.append(e)  # busy (hit, reacting): he starts when free
	_pending = still
	var log: Dictionary = wave_log[-1]
	if float(log.first_swing) < 0.0:
		for d in _started:
			if is_instance_valid(d) and d.state == D4Driver.State.SWING:
				log.first_swing = _clock
	var busy := not _pending.is_empty()
	for d in _started:
		if is_instance_valid(d) and d.is_attacking():
			busy = true
	if not busy or _wave_t > float(_w.wave_timeout):
		_end()


func _end() -> void:
	(wave_log[-1] as Dictionary).end = _clock
	var was := "heavy" if kind == Kind.HEAVY else "light"
	kind = Kind.NONE
	members = []
	heavies = []
	_pending.clear()
	_started.clear()
	gap_left = float(Config.value("d5_taunt", "reckless_wave_gap")) if _reckless_now() else float(_w.wave_gap)
	wave_ended.emit(was)


## Light or heavy for an attack the wave didn't start: only the extra chain
## attacker. During a heavy counter chain he comes in heavy, so he can join
## it (Draft 4's 4th attacker); otherwise light.
func choose_heavy(_d: D4Driver, paused := false) -> bool:
	if _d.is_npc:
		attacks_total += 1
		return false
	attacks_total += 1
	if paused:
		attacks_heavy += 1
	return paused


## `d` is a planned heavy of the running wave, not yet done: he waits his
## turn and is not frozen by a heavy chain's slow motion.
func in_wave_plan(d: Node3D) -> bool:
	if kind != Kind.HEAVY:
		return false
	for e: Array in _pending:
		if e[0] == d:
			return true
	return _started.has(d) and (d as D4Driver).heavy_attacking()


func in_wave() -> bool:
	return kind == Kind.HEAVY


func forget(d: Node3D) -> void:
	super(d)
	_pending = _pending.filter(func(e: Array) -> bool: return e[0] != d)
	_started.erase(d)


func _reckless_now() -> bool:
	return reckless != null and reckless.active


## Designer change: the drivers keep a circle round Player 1, spread evenly.
## Slot holders take places on the attack ring, the others on the wait ring
## ([d5_circle] attack_radius / wait_radius), at equal angles (360 / count),
## in the order they already stand in (nobody crosses another). Each ring
## turns slowly (drift, rad/s), changing direction every flip_every seconds.
## Neighbours on a ring of radius R with n places are 2 R sin(180 / n) apart.
func _formation(delta: float) -> void:
	var p := fight.player
	_flip_left -= delta
	if _flip_left <= 0.0:
		var f: Array = Config.value("d5_circle", "flip_every")
		_flip_left = randf_range(float(f[0]), float(f[1]))
		_drift_dir = -_drift_dir
	var drift := float(Config.value("d5_circle", "drift")) * _drift_dir * delta
	var rings := {"attack": [], "wait": []}
	for d: D4Driver in fight.drivers:
		d.formation_angle = NAN
		if not d.can_fight() or d.mind == D4Driver.Mind.HELPING or d.state == D4Driver.State.DOWN:
			continue
		(rings.attack if d.has_slot else rings.wait).append(d)
	for ring: String in rings:
		var members: Array = rings[ring]
		var n := members.size()
		if n == 0:
			continue
		var radius := float(Config.value("d5_circle", ring + "_radius"))
		var d7 := bool(Config.value("d7_spacing", "enabled"))  # Draft 7 Milestone 3
		if d7:
			var key := "inner_radius" if ring == "attack" else "outer_radius"
			radius = float(fight.spacing.get(key, Config.value("d7_spacing", key)))
		var step := TAU / n
		var angles := members.map(func(d: D4Driver) -> float:
			var v := d.global_position - p.global_position
			return atan2(v.z, v.x))
		# A change of who is on the ring: turn it to suit where they stand.
		if members != _ring_members[ring]:
			_ring_members[ring] = members
			ring_turn[ring] = _best_turn(angles, step)
		ring_turn[ring] = wrapf(ring_turn[ring] + drift, -PI, PI)
		# Draft 7: the outer ring's places sit between the inner ring's.
		if d7 and ring == "wait" and not (rings.attack as Array).is_empty():
			ring_turn[ring] = wrapf(float(ring_turn.attack) + PI / (rings.attack as Array).size(), -PI, PI)
		# Places in order round the ring, matched to the drivers' order with
		# the rotation that moves them least.
		var order := range(n)
		order.sort_custom(func(i: int, j: int) -> bool:
			return wrapf(angles[i] - ring_turn[ring], 0.0, TAU) < wrapf(angles[j] - ring_turn[ring], 0.0, TAU))
		var best_shift := 0
		var best := INF
		for s in n:
			var cost := 0.0
			for k in n:
				cost += absf(angle_difference(angles[order[k]], ring_turn[ring] + step * ((k + s) % n)))
			if cost < best:
				best = cost
				best_shift = s
		for k in n:
			var d: D4Driver = members[order[k]]
			d.formation_angle = ring_turn[ring] + step * ((k + best_shift) % n)
			d.formation_radius = radius


## The ring's turn that moves drivers standing at `angles` least: the
## circular mean of each one's offset from his evenly spaced place.
func _best_turn(angles: Array, step: float) -> float:
	var sorted := angles.duplicate()
	sorted.sort()
	var x := 0.0
	var y := 0.0
	for k in sorted.size():
		var a: float = sorted[k] - step * k
		x += cos(a)
		y += sin(a)
	return atan2(y, x)




## Milestone 8: with [d5_npc] ally_target_share, an attack goes at the
## standing ally nearest to `d` (null: at Player 1).
func _ally_for(d: D4Driver) -> Node3D:
	var standing := allies.filter(func(a) -> bool: return is_instance_valid(a) and not a.is_out())
	if standing.is_empty() or randf() >= float(Config.value("d5_npc", "ally_target_share")):
		return null
	var best: Node3D = null
	for a: Node3D in standing:
		if best == null or D4Player.flat_distance(a.global_position, d.global_position) < D4Player.flat_distance(best.global_position, d.global_position):
			best = a
	ally_attacks += 1
	return best
