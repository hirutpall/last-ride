class_name D4Fight
extends Node3D
## The Draft 4 fight: who is in it, and target choice. The other parts
## (Player 1, drivers, camera, HUD) talk through its signals.
## Milestone 2: Player 1 against one driver.

## A Player 1 strike started towards `target` (null: no driver chosen).
signal strike_started(target: Node3D, move: String)
## A Player 1 strike landed on `driver` (heavy: the chain's big hit).
signal strike_landed(driver: Node3D, heavy: bool)
## A Player 1 strike hit nothing.
signal strike_missed
signal dashed
## A driver's blow hit Player 1.
signal player_hit(driver: Node3D)
## Draft 6 (D6Blood): any blow landed on anyone: who, by whom, the move
## ("" for blows on Player 1), heavy, and the damage (Player 1 only).
signal body_hit(who: Node3D, from: Node3D, move: String, heavy: bool, damage: float)
## A driver starts a punch; its blow lands `windup` seconds later.
signal driver_attack_started(driver: Node3D, windup: float)
## Milestone 5: Player 1 counters `driver` (dodges back out of his punch).
signal counter_started(driver: Node3D)
## Another attacker is auto-dodged inside the chain window.
signal chain_dodged(driver: Node3D)
## A counter-strike starts on `driver`.
signal counter_strike_started(driver: Node3D)
## A counter-strike lands (`place` 0, 1, 2 in the chain).
signal counter_landed(driver: Node3D, place: int)
## The third chained driver blocks the counter-strike (no damage).
signal counter_blocked(driver: Node3D)
## The fourth chained driver blocks the counter-strike and hits back.
signal counter_countered(driver: Node3D)
## Milestone 6: a driver blocks an ordinary strike (it doesn't count).
signal strike_blocked(driver: Node3D)
## Milestone 6: a driver counters an ordinary strike and hits Player 1.
signal strike_countered(driver: Node3D)
## A driver is knocked down (his `number`-th knockdown).
signal driver_knocked_down(driver: Node3D, number: int)
## A driver is out for good (Milestone 8's finisher; the arena's J key now).
signal driver_out(driver: Node3D)
## Milestone 8: the finisher starts (Player 1 on `driver`), its blow lands,
## and it ends (the countdown pauses between start and end; Player 1 regains
## `heal` health at the end).
signal finisher_started(driver: Node3D)
signal finisher_landed(driver: Node3D)
signal finisher_ended(driver: Node3D, heal: float)
## Milestone 9: Player 1's health changed; he is defeated (health 0); the
## fight is over (no more attacks: the drivers stand down).
signal player_health_changed(health: float, max_health: float)
signal player_defeated
signal fight_over
## Milestone 11 (audio): a driver is on his feet again; a driver sets off to
## help a downed one; a helper pulls `driver` up.
signal driver_got_up(driver: Node3D)
signal driver_help_started(helper: Node3D)
signal driver_pulled_up(driver: Node3D)

const DRIVER_LAYER := 4  # physics layer 3: drivers (for the target cast)

var player: D4Player
## Drivers taking part (standing or down).
var drivers: Array = []
## Drivers out for good (none yet in Milestone 2; used by the camera).
var out_drivers: Array = []
## The shared driver brain (attacker slots).
var brain: D4Brain
## Milestone 6: drivers block and counter ordinary strikes (off in
## practice).
var drivers_defend := true
## Draft 6 Milestone 6: the new driver attacks (D6Attacks), or null.
var specials: Node = null
## Draft 6 (D6Combo): the slow-motion pair (Player 1's attacker; empty: off):
## every other driver runs at focus_others_speed.
var focus_pair: Array = []
var focus_others_speed := 1.0
## Draft 7 (D7Taunt): every enemy driver and hostile NPC moves and animates
## at this speed during the cigarette taunt's animation (1 = normal), and the
## countdown holds while countdown_hold is on.
var taunt_slow := 1.0
## Draft 20 (D20Weapon): everybody but Player 1 goes this slowly (1 = as always).
var others_slow := 1.0
var countdown_hold := false
## Draft 7 (D7Taunt): the taunt ability is on: a heavy counter chain slows
## nobody (GDD "the counter slow-mo is not used inside the taunt chain").
var taunt_chain := false
## Draft 7 designer change (D7Taunt): countered taunt attackers stay at
## taunt_held_speed after the animation until Player 1's hit lands on them.
var taunt_held: Array = []
var taunt_held_speed := 1.0
## Milestone 9: true once Player 1 is defeated or the police are called.
var over := false
## The rooftop: its own numbers for [d7_spacing] (inner_radius, outer_radius, min_gap).
var spacing := {}
## Draft 18 (D18Fight): the opening strike goes to him, however far he is.
var forced_target: Node3D = null
## Draft 18 (D18Escape): the fight is over but Player 1 runs for the lane.
var escaping := false
## Milestone 10: the parked autos as obstacles (null: open ground).
var nav: D4Navigation
## Milestone 10: drivers called but not here yet (counted in Drivers left).
var incoming := 0

var _cast: ShapeCast3D
var _cast_range := 5.0
var _front_angle := deg_to_rad(75.0)
var _cone := deg_to_rad(45.0)


func _ready() -> void:
	D28Senses.fight.call_deferred(self)
	D33Rain.fight.call_deferred(self)
	_cast_range = Config.value("d4_freeflow", "lunge_range")
	_front_angle = deg_to_rad(Config.value("d4_freeflow", "front_angle"))
	_cone = deg_to_rad(Config.value("d4_freeflow", "direction_cone"))
	_cast = ShapeCast3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = Config.value("d4_freeflow", "target_cast_radius")
	_cast.shape = sphere
	_cast.collision_mask = DRIVER_LAYER
	_cast.max_results = 8
	_cast.enabled = false
	add_child(_cast)
	brain = D4Brain.new()
	brain.fight = self
	add_child(brain)


func set_player(p: D4Player) -> void:
	player = p
	p.fight = self
	add_child(p)


func add_driver(d: D4Driver) -> void:
	drivers.append(d)
	d.fight = self
	add_child(d)


## The driver Player 1's strike goes to (GDD "Target choice"; designer
## change: any distance):
##  - stick pushed: a sphere swept from Player 1 in the stick direction
##    picks the first driver it touches (never one behind the stick
##    direction); if it touches nobody, the nearest driver within the
##    direction cone of the stick;
##  - stick untouched: the nearest driver in front of the camera.
## lunge_range limits the distance when it is above 0. Null if none.
func pick_target(from: Node3D, stick_dir: Vector3, view: Node3D) -> Node3D:
	var who := _pick_that_way(from, stick_dir, view)
	if who == null and bool(Config.value("d4_freeflow", "next_target")):
		return nearest_in_direction(from.global_position, Vector3.FORWARD, PI)  # Draft 27: nobody stands that way: the nearest one all round
	return who


## Draft 27: there are enemies, but none of them can be hit now (they all lie on the ground).
func nobody_stands() -> bool:
	return bool(Config.value("d4_freeflow", "next_target")) and drivers.any(func(d: Node3D) -> bool: return not d.is_out()) \
			and not drivers.any(func(d: Node3D) -> bool: return d.can_be_hit())


func _pick_that_way(from: Node3D, stick_dir: Vector3, view: Node3D) -> Node3D:
	if is_instance_valid(forced_target) and forced_target.can_be_hit():
		return forced_target
	if stick_dir.length() > 0.05:
		var dir := Vector3(stick_dir.x, 0.0, stick_dir.z).normalized()
		var start := from.global_position + Vector3.UP * 1.0
		_cast.global_position = start
		_cast.target_position = dir * _reach()
		_cast.force_shapecast_update()
		var best: Node3D = null
		var best_along := INF
		for i in _cast.get_collision_count():
			var d := _cast.get_collider(i) as Node3D
			if d == null or not drivers.has(d) or not d.can_be_hit():
				continue
			var along := (d.global_position - from.global_position).dot(dir)
			if along <= 0.0:
				continue  # behind: the sphere starts wide enough to touch him
			if along < best_along:
				best_along = along
				best = d
		if best:
			return best
		return nearest_in_direction(from.global_position, dir, _cone)
	var forward := Vector3.FORWARD
	if view:
		forward = -view.global_transform.basis.z
	return nearest_in_front(from.global_position, forward)


## How far targeting looks: lunge_range, or (0) the whole fight.
func _reach() -> float:
	return _cast_range if _cast_range > 0.0 else 1000.0


## The nearest standing driver whose direction from `at` is within `angle`
## (radians) of `dir` (flat), within the lunge range if one is set.
func nearest_in_direction(at: Vector3, dir: Vector3, angle: float) -> Node3D:
	var best: Node3D = null
	var best_dist := INF
	for d: Node3D in drivers:
		if not d.can_be_hit():
			continue
		var to := d.global_position - at
		to.y = 0.0
		var dist := to.length()
		if dist > _reach() or dist < 0.01:
			continue
		if dir.angle_to(to) > angle:
			continue
		if dist < best_dist:
			best_dist = dist
			best = d
	return best


## The nearest standing driver whose direction from `at` is within the
## front angle of `forward` (flat), within the lunge range if one is set.
func nearest_in_front(at: Vector3, forward: Vector3) -> Node3D:
	forward.y = 0.0
	if forward.length() < 0.5:
		return nearest_in_direction(at, Vector3.FORWARD, PI)
	return nearest_in_direction(at, forward.normalized(), _front_angle)


func nearest_driver(at: Vector3) -> Node3D:
	var best: Node3D = null
	var best_dist := INF
	for d: Node3D in drivers:
		if d.is_out():
			continue
		var dist := d.global_position.distance_to(at)
		if dist < best_dist:
			best_dist = dist
			best = d
	return best


## How many drivers are within `radius` of Player 1 (the camera pulls back).
func drivers_near(radius: float) -> int:
	var n := 0
	for d: Node3D in drivers:
		if not d.is_out() and d.global_position.distance_to(player.global_position) <= radius:
			n += 1
	return n


## Designer change: while a heavy counter chain runs (until its last
## counter-strike lands), drivers who aren't part of it play slowly.
func is_slowed(d: Node3D) -> bool:
	if player == null or not player.slow_others() or taunt_chain:  # Draft 7: no counter slow-mo in the taunt chain (GDD)
		return false
	if bool(Config.value("d7_chain_slow", "enabled")):
		return _d7_chain_slowed(d)
	return not player.chain.has(d) and not player.is_queued(d) and not brain.in_wave_plan(d)


## Takes a driver out of the fight for good (the arena's T and practice
## keys now; knocked-out drivers later): the player and the brain forget him.
func remove_driver(d: Node3D) -> void:
	drivers.erase(d)
	if player:
		player.forget(d)
	brain.forget(d)
	d.queue_free()


## Milestone 7: drivers not yet out for good (the HUD's "Drivers left").
func drivers_left() -> int:
	return drivers.filter(func(d: Node3D) -> bool: return not d.out and not d.is_npc).size() + incoming


## Draft 5: drivers left plus hostile NPCs still fighting (the police come
## when this reaches 0).
func enemies_left() -> int:
	return drivers.filter(func(d: Node3D) -> bool: return not d.out).size() + incoming


## `d` is the only driver left in the fight.
func is_last(d: Node3D) -> bool:
	return not d.out and drivers_left() == 1


## Milestone 8: a finisher is playing (the others are stunned, the game is
## in slow motion), on `finisher_target`.
var finisher_running := false
var finisher_target: Node3D = null


## The finisher begins: the others are stunned and the game slows down.
func start_finisher(d: Node3D) -> void:
	finisher_running = true
	finisher_target = d
	finisher_started.emit(d)  # (the hit freeze lets go of the game speed first)
	D17GameSpeed.slow("finisher", float(Config.value("d4_finisher", "slow_motion")))
	for o: Node3D in drivers:
		if o != d:
			o.stun(true)


## The finisher is over: normal speed, the others recover and resume.
func end_finisher() -> void:
	var d := finisher_target
	D17GameSpeed.clear("finisher")
	finisher_running = false
	finisher_target = null
	for o: Node3D in drivers:
		if is_instance_valid(o):
			o.stun(false)
	finisher_ended.emit(d, float(Config.value("d4_finisher", "heal")))


## Milestone 9: Player 1's health ran out (D4Player._defeat()).
func defeat_player() -> void:
	player_defeated.emit()
	end_fight()


## Milestone 9: the fight stops: the brain hands out no more attacks and
## every driver stands down (a punch already on its way hits nothing).
func end_fight() -> void:
	if over:
		return
	over = true
	brain.enabled = false
	for d: D4Driver in drivers:
		d.stand_down()
	if player:
		player.stand_down()
	fight_over.emit()


## Draft 7 designer change ([d7_chain_slow]): from the first successful
## heavy counter until the chain's last hit lands, every driver is slowed,
## the countered attackers too until Player 1's counter-strike lands on each.
## Not slowed: attackers still winding up to join the chain (they must reach
## their blow to be dodged) and, unless slow_wave_followers, the heavy wave's
## planned followers (so they can still join it).
func _d7_chain_slowed(d: Node3D) -> bool:
	if player._pending.has(d):
		return bool(Config.value("d7_chain_slow", "late_join"))  # at his own speed (d7_join_speed)
	if player.chain.has(d) or player.is_queued(d):
		return player.is_queued(d)  # until his counter-strike lands
	if brain.in_wave_plan(d) and not bool(Config.value("d7_chain_slow", "slow_wave_followers")):
		return false
	return true


## Draft 7 designer change ([d7_chain_slow] late_join): the speed of an
## attacker winding up to join the heavy chain, or -1 if he isn't one: his
## wind-up left (at full speed) over the game time until the hit on the
## attacker ahead of him lands (Player 1 starts on him one recovery later)
## less join_margin, between the chain speed and 1.
## Recomputed every frame, so it corrects itself as the chain goes.
func d7_join_speed(d: Node3D) -> float:
	if player == null or not bool(Config.value("d7_chain_slow", "late_join")) or not d.is_winding_up():
		return -1.0
	if not (player._pending.has(d) or player.late_joiners.has(d)) or not player.chain.has(d):
		return -1.0
	var budget := _d7_time_to_strike_on(d) - float(Config.value("d7_chain_slow", "join_margin"))
	var low := float(Config.value("d7_chain_slow", "speed"))
	return clampf(d.time_to_blow() / maxf(budget, 0.05), low, 1.0)


## Game seconds until Player 1 begins his counter-strike on `d` (estimate:
## [d7_chain_slow] strike_estimate per counter-strike before his).
func _d7_time_to_strike_on(d: Node3D) -> float:
	var est := float(Config.value("d7_chain_slow", "strike_estimate"))
	var p := player
	if p.state == D4Player.State.COUNTER:
		var before := maxi(p.chain.find(d), 0)
		return maxf(maxf(p._window_left, p._c.dodge_time - p.state_time), 0.0) + before * est
	var ahead := 0
	for e: Array in p._counter_queue:
		if e[0] == d:
			break
		ahead += 1
	var current := 0.0
	if p._counter_move:
		if p.state == D4Player.State.STRIKE:
			current = maxf(p._hit_at + p._n.cooldown - p.state_time, 0.0)
		else:
			current = est
	return current + ahead * est
