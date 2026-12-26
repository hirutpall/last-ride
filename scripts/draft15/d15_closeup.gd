class_name D15CloseUp
extends Camera3D
## Draft 15 G5: the finisher close-up ([power_taunt_l2] close_*).
## At a Level 2 finisher's key moment this camera takes over from the fight
## camera (D4Camera, left untouched): it swoops in over swoop_time (or cuts,
## when something solid is between the two places) to a close side view of the
## point of impact, holds it while the bone slow-mo runs (hold, in REAL
## seconds, so the slow-mo doesn't stretch it), then swoops back to wherever
## the fight camera is now and hands over.
##
## Never inside a wall: the shot's place is tried at several angles round the
## point of impact (close_angles, degrees from the side of the line of the
## hit); the first with a clear line of sight (a ray from the point of impact,
## which only characters may cross) is used, pulled in short of anything it
## meets; none clear: the nearest clear distance of the first angle (at least
## close_min_distance), or no close-up at all.
##
##   closeup.shoot(target_node, offset, line, distance, height, hold)

## True while the close-up has the screen (for tests).
var active := false
## For tests: the angle used (degrees, "" = none) and whether it cut.
var last_angle := ""
var last_cut := false
## The people who must not stand in the shot (set by D15PowerL2 before
## shoot(): drivers, NPCs, bystanders, allies; Player 1 and the victim too,
## except near the point of impact).
var people: Array = []

var _from: Camera3D
var _target: Node3D
var _offset := Vector3.ZERO
var _fixed := Vector3.ZERO
var _shot := Transform3D()
var _phase := ""
var _t := 0.0
var _hold := 0.0
var _start := Transform3D()
var _last_us := 0
var _shake := 0.0


func _f(key: String) -> float:
	return float(Config.value("power_taunt_l2", key))


## A close-up on `target` (+ `offset`, world), seen from the side of the
## ground direction `line` (the line of the hit), `distance` m away,
## `height` m above the point. Returns false if no clear place was found.
func shoot(target: Node3D, offset: Vector3, line: Vector3, distance: float, height: float, hold: float) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam == self:
		return false
	_from = cam
	_target = target
	_offset = offset
	_fixed = target.global_position + offset
	var place: Variant = _clear_place(_fixed, line, distance, height)
	if place == null:
		last_angle = ""
		return false
	_shot = Transform3D(Basis(), place as Vector3).looking_at(_fixed, Vector3.UP)
	_start = _from.global_transform
	fov = _from.fov
	global_transform = _start
	# A cut when the way from the fight camera to the shot is blocked.
	last_cut = not _ray_clear(_start.origin, (place as Vector3))
	if last_cut:
		global_transform = _shot
	_hold = hold
	_phase = "hold" if last_cut else "in"
	_t = 0.0
	_last_us = Time.get_ticks_usec()
	make_current()
	active = true
	return true


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _process(_delta: float) -> void:
	if not active:
		return
	# Real time (the slow-mo must not stretch the shot).
	var now := Time.get_ticks_usec()
	var dt := float(now - _last_us) / 1000000.0
	_last_us = now
	_t += dt
	var point := _fixed
	if is_instance_valid(_target):
		point = point.lerp(_target.global_position + _offset, 0.5)
	var down := _shot.origin.direction_to(point)
	if absf(down.y) > 0.96:  # Draft 20: he falls off the roof under the camera: it does not follow all the way
		point = _shot.origin + Vector3((down.x if Vector2(down.x, down.z).length() > 0.01 else 0.01), 0, down.z).normalized() * 0.28 + Vector3.UP * signf(down.y) * 0.96
	var shot := Transform3D(Basis(), _shot.origin).looking_at(point, Vector3.UP)
	match _phase:
		"in":
			var k := smoothstep(0.0, 1.0, clampf(_t / maxf(_f("close_swoop_time"), 0.01), 0.0, 1.0))
			global_transform = _start.interpolate_with(shot, k)
			if k >= 1.0:
				_phase = "hold"
				_t = 0.0
		"hold":
			global_transform = shot
			if _t >= _hold:
				_phase = "out"
				_t = 0.0
				_start = global_transform
		"out":
			if not is_instance_valid(_from):
				_finish()
				return
			var k := smoothstep(0.0, 1.0, clampf(_t / maxf(_f("close_return_time"), 0.01), 0.0, 1.0))
			global_transform = _start.interpolate_with(_from.global_transform, k)
			if k >= 1.0:
				_finish()
				return
	if _shake > 0.0:
		global_position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * 0.4
		_shake = maxf(_shake - dt * 1.5, 0.0)


func _finish() -> void:
	active = false
	_phase = ""
	if is_instance_valid(_from):
		_from.make_current()


## Hands the screen straight back (the scene ends, the fight is over...).
func stop() -> void:
	if active:
		_finish()


## The first clear place round `point`: the angles in close_angles (degrees
## from the side of `line`, both sides), `distance` away, `height` up.
func _clear_place(point: Vector3, line: Vector3, distance: float, height: float) -> Variant:
	line.y = 0.0
	if line.length() < 0.01:
		line = Vector3.FORWARD
	line = line.normalized()
	var side := line.cross(Vector3.UP)
	var first_pulled: Variant = null
	var first_clear: Variant = null
	var first_clear_angle := ""
	for a in Config.value("power_taunt_l2", "close_angles"):
		var r := deg_to_rad(float(a))
		var dir := (side * cos(r) + line * sin(r)).normalized()
		var want := point + dir * distance + Vector3.UP * height
		var hit: Variant = _ray_hit(point, want)
		if hit == null:
			if not _person_in_way(point, want):
				last_angle = str(a)
				return want
			if first_clear == null:
				first_clear = want
				first_clear_angle = str(a) + " (someone in view)"
			continue
		if first_pulled == null:
			var got := (hit as Vector3).distance_to(point) - _f("close_wall_margin")
			if got >= _f("close_min_distance"):
				var pulled := point + (want - point).normalized() * got
				first_pulled = pulled
				last_angle = str(a) + " (pulled in)"
	if first_clear != null:
		last_angle = first_clear_angle
		return first_clear
	return first_pulled


func _ray_clear(a: Vector3, b: Vector3) -> bool:
	return _ray_hit(a, b) == null


## Where a ray from `a` to `b` first meets something solid that is not a
## character (people may stand in the way; walls, autos and cars may not).
func _ray_hit(a: Vector3, b: Vector3) -> Variant:
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = []
	for i in 8:
		var q := PhysicsRayQueryParameters3D.create(a, b, D28Solid.VIEW)
		q.exclude = exclude
		var h := space.intersect_ray(q)
		if h.is_empty():
			return null
		if h.collider is CharacterBody3D:
			exclude.append(h.rid)
			continue
		return h.position
	return null


## True if someone stands in the line of sight from `cam` to `point` (within
## close_people_radius m of it, away from the point itself) or right by the
## camera.
func _person_in_way(point: Vector3, cam: Vector3) -> bool:
	var r := _f("close_people_radius")
	var seg := cam - point
	for n in people:
		if not (n is Node3D) or not is_instance_valid(n) or not (n as Node3D).visible:
			continue
		# The body as a short upright line from the knees to the head.
		var base: Vector3 = (n as Node3D).global_position
		for h: float in [0.5, 1.0, 1.5]:
			var q := base + Vector3.UP * h
			var u := clampf((q - point).dot(seg) / seg.length_squared(), 0.0, 1.0)
			if u * seg.length() < _f("close_people_skip"):
				continue  # at the point of impact (the victim, Player 1)
			if q.distance_to(point + seg * u) < r:
				return true
	return false
