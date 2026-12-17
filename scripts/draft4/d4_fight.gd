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

var _cast: ShapeCast3D
var _cast_range := 5.0
var _front_angle := deg_to_rad(75.0)
var _cone := deg_to_rad(45.0)


func _ready() -> void:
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
	if player == null or not player.slow_others():
		return false
	return not player.chain.has(d) and not player.is_queued(d) and not brain.in_wave_plan(d)


## Takes a driver out of the fight for good (the arena's T and practice
## keys now; knocked-out drivers later): the player and the brain forget him.
func remove_driver(d: Node3D) -> void:
	drivers.erase(d)
	if player:
		player.forget(d)
	brain.forget(d)
	d.queue_free()
