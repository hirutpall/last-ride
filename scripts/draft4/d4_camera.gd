class_name D4Camera
extends Camera3D
## The automatic Draft 4 fight camera (a copy of the Draft 3 FightCamera, so
## Draft 3 stays untouched), in the style of the Arkham fights
## (GDD "Camera"):
##  - close behind Player 1, a little above and to the right (over the shoulder)
##  - aims between Player 1 and his current target, and swings round smoothly
##    so both stay in view
##  - pulls back as more drivers crowd in; pushes in briefly on counters
##  - drag on the right side of the screen to turn it yourself; it re-centres
##    about 2 s after the drag ends
##  - if a driver stands between it and Player 1, it rises and looks down
##    over him, so Player 1 is never hidden in a crowd
##  - if something solid (a parked auto, a wall) is in the way, it swings
##    round Player 1 to the nearest clear angle (or, if none, moves in front
##    of it)
## Numbers come from [d4_camera] and [d4_camera_crowd] in the data file.
## Shakes and push-ins are wired up from Milestone 3 (impact feel) on.

var fight: D4Fight

var _distance: float
var _height: float
var _side: float
var _focus_toward: float
var _turn_smoothing: float
var _follow_smoothing: float
var _pull_back: float
var _crowd_radius: float
var _push_in: float
var _push_time: float
var _drag_sensitivity: float
var _recentre_delay: float
var _recentre_smoothing: float

var _yaw := 0.0
var _manual_yaw := 0.0
var _manual_pitch := 0.0
var _since_drag := 99.0
var _push_left := 0.0
var _push_length := 0.5
## Draft 6 (D5Execution): while set, a close-up of Player 1 and this body,
## framed like the finisher ([d6_execute] zoom_distance, zoom_focus).
var close_up: Node3D = null
## Draft 6 (D6Combo): a blocked combo's close-up on Player 1's head slips:
## the attacking driver (null: off). Seen past the driver, onto Player 1's
## face, zoomed in ([d6_combo] focus_*), at the real pace.
var dodge_focus: Node3D = null
var _dodge_on := false
var _focus := Vector3.ZERO
var _shake := 0.0
var _current_distance := 0.0
var _lift := 0.0
## Extra turn (radians) to see past something solid; eases back to 0.
var _avoid_yaw := 0.0
var _avoid_want := 0.0
var _return_clear_for := 0.0
## Seconds a smaller swing must stay clear before the camera swings back.
const AVOID_RETURN_DELAY := 0.6
const AVOID_STEPS := [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4, 1.75, -1.75, 2.1, -2.1]
var _occlusion_lift: float
var _occlusion_radius: float
var _occlusion_smoothing: float
var _occlusion_height: float
## True while a driver blocks the view of Player 1 (for tests).
var occluded := false
var _crane := 0.0  # Draft 17: metres risen over a vehicle
var _vehicles: Array = []  # Draft 17: [transform, half size] of each vehicle box near the fight
var _vehicles_age := 99.0
## Draft 18 (D18Escape): straight behind Player 1, him in the middle, whatever
## the drivers do; nearer when a wall is behind him, never swinging round.
var chasing := false
## Rooftop (D20RoofSession, [d20_roof] cam_*): always behind Player 1's back: the further it is
## off, the faster it comes round; no turn to the front when somebody holds him.
var behind := false
var _far_smoothing := 8.0
var _run_turn := 70.0  # degrees a second at most while he runs (else he would run in circles)
var _side_angle := NAN
var drag_too := true  # [d20_roof] cam_drag: false = dragging (also a click that moves the mouse) turns nothing
var punch := D28View.Punch.new()  # Draft 28: 2 or 3 frames on heavy blows
var zoomed := 0.0  # D20Feel: degrees nearer for a moment
var _fov0 := 0.0
var _kick := 0.0
var _over := 1.0  # over which shoulder, softly
var _frame := 0.0
var _part := 1.0  # (behind) how much of its distance is free of walls


func _ready() -> void:
	_distance = Config.value("d4_camera", "distance")
	_height = Config.value("d4_camera", "height")
	_side = Config.value("d4_camera", "side_offset")
	_focus_toward = Config.value("d4_camera", "focus_toward_target")
	_turn_smoothing = Config.value("d4_camera", "turn_smoothing")
	_follow_smoothing = Config.value("d4_camera", "follow_smoothing")
	_pull_back = Config.value("d4_camera", "pull_back_per_driver")
	_crowd_radius = Config.value("d4_camera", "crowd_radius")
	_push_in = Config.value("d4_camera", "push_in")
	_push_time = Config.value("d4_camera", "push_in_time")
	_drag_sensitivity = Config.value("d4_camera", "drag_sensitivity")
	_recentre_delay = Config.value("d4_camera", "recentre_delay")
	_recentre_smoothing = Config.value("d4_camera", "recentre_smoothing")
	_current_distance = _distance
	_occlusion_lift = Config.value("d4_camera_crowd", "occlusion_lift")
	_occlusion_radius = Config.value("d4_camera_crowd", "occlusion_radius")
	_occlusion_smoothing = Config.value("d4_camera_crowd", "occlusion_smoothing")
	_occlusion_height = Config.value("d4_camera_crowd", "occlusion_height")
	if _d17():  # Draft 17: higher, looking down, gentle follow from behind
		for k: String in ["distance", "height", "side_offset", "focus_toward_target", "turn_smoothing", "follow_smoothing"]:
			set("_" + ("side" if k == "side_offset" else ("focus_toward" if k == "focus_toward_target" else k)), float(Config.value("d17_camera", k)))


## Starts behind Player 1, looking the way he faces.
func begin(f: D4Fight) -> void:
	fight = f
	_yaw = f.player.rotation.y
	_focus = f.player.global_position + Vector3.UP * 1.2
	make_current()
	_update(1.0, true)


## The run to the lane: see `chasing` ([d18_escape] cam_*).
func chase() -> void:
	chasing = true
	_side = 0.0
	_distance = float(Config.value("d18_escape", "cam_distance"))
	_height = float(Config.value("d18_escape", "cam_height"))
	_turn_smoothing = float(Config.value("d18_escape", "cam_turn"))
	_follow_smoothing = float(Config.value("d18_escape", "cam_follow"))
	_avoid_want = 0.0


## Manual turn (dragging on the right side of the screen).
func add_look(relative: Vector2) -> void:
	if behind and not drag_too:
		return
	_manual_yaw -= relative.x * _drag_sensitivity
	_manual_pitch = clampf(_manual_pitch - relative.y * _drag_sensitivity, -0.6, 0.5)
	_since_drag = 0.0


## A brief push in (counters; longer for the finisher).
func push(time := -1.0) -> void:
	_push_length = _push_time if time <= 0.0 else time
	_push_left = _push_length


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


## The yaw the camera is turned to (for tests).
func yaw() -> float:
	return _yaw + _manual_yaw


func _process(delta: float) -> void:
	if fight == null or fight.player == null:
		return
	if D28View.on():
		_polish(delta)
	_update(delta, false)
	if D28View.on():
		var knock := punch.turn()
		basis = basis * Basis(Vector3.RIGHT, knock.x) * Basis(Vector3.BACK, knock.y)


## Draft 28 ([d28_camera]): wider when he runs, further back when several are near or one strikes from outside the picture, the other
## shoulder, softly.
func _polish(delta: float) -> void:
	var real := minf(delta / maxf(Engine.time_scale, 0.05), 0.05)
	if _fov0 == 0.0:
		_fov0 = fov
	_over = lerpf(_over, D28View.shoulder, 1.0 - exp(-5.0 * real))
	var near := 0 if chasing else fight.drivers_near(D28View.f("crowd_near"))
	var out := false
	if near > 0:
		for d in fight.drivers:
			if is_instance_valid(d) and d is D4Driver and d.is_winding_up() and D28Senses.hidden(self, d.global_position + Vector3.UP):
				out = true
				break
	_frame = lerpf(_frame, D28View.framing(near, out), 1.0 - exp(-2.5 * real))
	var runs := smoothstep(3.0, 5.5, Vector2(fight.player.velocity.x, fight.player.velocity.z).length()) if fight.player.state == D4Player.State.FREE else 0.0
	_kick = lerpf(_kick, D28View.fov_add(runs, false), 1.0 - exp(-D28View.f("fov_quick") * real))
	fov = _fov0 + _kick - zoomed


func _update(delta: float, snap: bool) -> void:
	if is_instance_valid(dodge_focus) and not behind and not fight.finisher_running:
		# Draft 6: the dodge close-up moves at the real pace, focus_ease times faster
		delta *= float(Config.value("d6_combo", "focus_ease")) / maxf(Engine.time_scale, 0.05)
	var p := fight.player
	var target: Node3D = null if chasing else _target()
	var chest := p.global_position + Vector3.UP * 1.2

	# Aim between Player 1 and his target; swing round to look past him at it.
	var focus := chest
	var want_yaw := _yaw
	var delta_turn := 1.0
	if target:
		var to := target.global_position - p.global_position
		to.y = 0.0
		focus = chest.lerp(target.global_position + Vector3.UP * 1.2, _focus_toward)
		if to.length() > 0.3:
			want_yaw = atan2(-to.x, -to.z)
	if _d17() and not snap:
		# Draft 17: follow Player 1 from behind (his facing), leaning only a
		# little towards the target; small turns are ignored (dead zone).
		var back := p.rotation.y
		if target and not behind:
			back = lerp_angle(back, want_yaw, float(Config.value("d17_camera", "target_pull")))
		if behind:
			want_yaw = back
		if chasing:
			want_yaw = back
			if absf(angle_difference(_yaw, back)) > 1.9:  # running towards the camera: turn gently
				delta_turn = 0.3
		elif behind or absf(angle_difference(_yaw, back)) > deg_to_rad(float(Config.value("d17_camera", "dead_zone"))):
			want_yaw = back
		else:
			want_yaw = _yaw
		focus.y -= 1.2 - float(Config.value("d17_camera", "look_height"))
	# Milestone 8: the finisher is framed from the side, so neither body hides
	# the other.
	var framed: Node3D = fight.finisher_target if fight.finisher_running else (close_up if is_instance_valid(close_up) else null)
	var dodging := is_instance_valid(dodge_focus) and not behind and not fight.finisher_running and not is_instance_valid(close_up)
	_dodge_on = dodging
	if dodging:
		# Draft 6: from behind the driver's shoulder, looking at Player 1's face
		var face := p.global_position - dodge_focus.global_position
		face.y = 0.0
		if face.length() > 0.1:
			want_yaw = atan2(-face.x, -face.z) + deg_to_rad(float(Config.value("d6_combo", "focus_angle")))
	elif framed:
		var line := framed.global_position - p.global_position
		line.y = 0.0
		if line.length() > 0.1:
			want_yaw = atan2(-line.x, -line.z) + deg_to_rad(float(Config.value("d4_finisher", "side_angle")) if is_nan(_side_angle) else _side_angle)
	var k := 1.0 if snap else _ease(_turn_smoothing * delta_turn, delta)
	if behind and not snap and framed == null and not chasing:
		_yaw = _come_behind(want_yaw, delta)
	else:
		_yaw = lerp_angle(_yaw, want_yaw, k)

	# Manual turn fades back out ~2 s after the drag ends.
	_since_drag += delta
	if _since_drag > _recentre_delay:
		var r := clampf(_recentre_smoothing * delta, 0.0, 1.0)
		_manual_yaw = lerpf(_manual_yaw, 0.0, r)
		_manual_pitch = lerpf(_manual_pitch, 0.0, r)

	# Distance: pull back for a crowd, push in briefly on counters.
	var crowd := 0 if chasing else maxi(fight.drivers_near(_crowd_radius) - 1, 0)
	var want_distance := _distance + maxf(crowd * _pull_back, _frame)
	if _push_left > 0.0:
		_push_left -= delta
		want_distance -= _push_in * clampf(_push_left / _push_length * 2.0, 0.0, 1.0)
	# Milestone 8: zoom in on the finisher, aimed between the two.
	if is_instance_valid(close_up) and not fight.finisher_running:
		want_distance = float(Config.value("d6_execute", "zoom_distance"))
		focus = chest.lerp(close_up.global_position + Vector3.UP * 0.6, float(Config.value("d6_execute", "zoom_focus")))
	if dodging:
		want_distance = float(Config.value("d6_combo", "focus_distance"))
		var head: Node3D = p.rig.joints.get("head")
		focus = (head.global_position if head else chest + Vector3.UP * 0.3) + Vector3.UP * float(Config.value("d6_combo", "focus_lift"))
	if fight.finisher_running and fight.finisher_target:
		want_distance = Config.value("d4_finisher", "zoom_distance")
		focus = chest.lerp(fight.finisher_target.global_position + Vector3.UP * 1.0, float(Config.value("d4_finisher", "zoom_focus")))
		# Game time runs slowly: zoom at the real pace.
		delta /= maxf(Engine.time_scale, 0.05)
	_current_distance = lerpf(_current_distance, want_distance, 1.0 if snap else _ease(3.0, delta))

	_focus = _focus.lerp(focus, 1.0 if snap else _ease(_follow_smoothing, delta))
	# Something solid in the way: swing to the nearest clear angle.
	var base := _yaw + _manual_yaw
	if chasing or behind:  # (never to his side: a wall only brings it nearer)
		_avoid_want = 0.0
	elif snap or not _view_clear(chest, base + _avoid_want):
		# Blocked: the clear angle nearest to where the camera is now, so it
		# never swings through the obstacle.
		var best := _avoid_want
		var best_gap := INF
		for step: float in AVOID_STEPS:
			var gap := absf(step - _avoid_yaw) + absf(step) * 0.1
			if gap < best_gap and _view_clear(chest, base + step):
				best_gap = gap
				best = step
		_avoid_want = best
		_return_clear_for = 0.0
	else:
		# Clear: ease back towards straight behind, one step at a time, once
		# the next step in has stayed clear a moment.
		var inward := 0.0 if absf(_avoid_want) < 0.01 else _avoid_want - signf(_avoid_want) * 0.35
		if absf(inward) < 0.01:
			inward = 0.0
		if absf(_avoid_want) > 0.01 and _view_clear(chest, base + inward):
			_return_clear_for += delta
			if _return_clear_for >= AVOID_RETURN_DELAY:
				_avoid_want = inward
				_return_clear_for = 0.0
		else:
			_return_clear_for = 0.0
	_avoid_yaw = lerpf(_avoid_yaw, _avoid_want, 1.0 if snap else _ease(6.0 if not _d17() else 3.0, delta))
	var pos := _camera_point(_yaw + _manual_yaw + _avoid_yaw)
	# Rise over any driver standing between the camera and Player 1. (Checked
	# from the normal position, so the camera doesn't bob up and down.)
	occluded = _is_blocked(pos, chest)
	var want_lift := _occlusion_lift if occluded and not _dodge_on else 0.0
	_lift = lerpf(_lift, want_lift, 1.0 if snap else _ease(_occlusion_smoothing, delta))
	pos.y += _lift
	# Draft 17: still an auto in the way (no clear angle): rise over its roof
	# rather than tucking in behind it.
	var want_crane := 0.0
	if _vehicles_on() and not snap and not behind:
		var step := 0.0
		while step <= float(Config.value("d17_vehicles", "max_rise")) and _vehicle_in_way(chest, pos + Vector3.UP * step):
			step += 0.35
		want_crane = minf(step, float(Config.value("d17_vehicles", "max_rise")))
	_crane = lerpf(_crane, want_crane, 1.0 if snap else _ease(float(Config.value("d17_vehicles", "rise_speed")) if _vehicles_on() else 4.0, delta))
	pos.y += _crane
	if behind:
		var full := chest.distance_to(pos)
		var free := chest.distance_to(_clear_of_walls(chest, pos)) / maxf(full, 0.01)
		_part = free if snap or free < _part else lerpf(_part, free, _ease(4.0, delta))
		pos = chest + (pos - chest) * _part + Vector3.UP * maxf(1.6 - full * _part, 0.0) * 0.6
	else:
		pos = _clear_of_walls(chest, pos)
	if _shake > 0.0:
		pos += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake
		_shake = maxf(_shake - delta * 0.6, 0.0)
	global_position = pos
	look_at(_focus, Vector3.UP)


## (behind) One step of the way back behind him.
func _come_behind(want: float, delta: float) -> float:
	var p := fight.player
	var gap := angle_difference(_yaw, want)
	var runs: bool = p.state == D4Player.State.FREE and p.velocity.length() > 0.5
	var rate := lerpf(_turn_smoothing, _far_smoothing, smoothstep(deg_to_rad(10.0), deg_to_rad(60.0), absf(gap)))
	if p.state == D4Player.State.COUNTER:
		rate *= 0.7  # (he turns from one to the next)
	delta = minf(delta / maxf(Engine.time_scale, 0.05), 0.05)  # (at the real pace, in slow motion too)
	var step := gap * _ease(rate, delta)
	if runs and not p.way_held and not p.facing_foe:
		var most := deg_to_rad(_run_turn) * delta * (0.35 if absf(gap) > 2.0 else 1.0)  # (towards the camera: gently)
		step = clampf(step, -most, most)
	return wrapf(_yaw + step, -PI, PI)


## Where the camera sits when turned to `yaw` (before lift and shake).
func _camera_point(yaw: float) -> Vector3:
	var h := float(Config.value("d6_combo", "focus_height")) if _dodge_on else _height + _manual_pitch * 3.0  # (Draft 6: low for the dodge close-up)
	var offset := Basis(Vector3.UP, yaw) * Vector3(0.0 if _dodge_on else _side * _over, h, _current_distance)
	var pos := _focus + offset - Vector3.UP * 1.2
	pos.y = maxf(pos.y, 0.6)
	return pos


## True if nothing solid blocks the view from the camera turned to `yaw`:
## three sight lines (centre and 0.5 m to each side) must all be clear.
func _view_clear(chest: Vector3, yaw: float) -> bool:
	var at := _camera_point(yaw)
	var side := Basis(Vector3.UP, yaw) * Vector3(0.5, 0, 0)
	for offset: Vector3 in [Vector3.ZERO, side, -side]:
		if _clear_of_walls(chest + offset * 0.3, at + offset) != at + offset:
			return false
		if _vehicle_in_way(chest + offset * 0.3, at + offset):
			return false  # Draft 17: an auto's roof counts too
	return true


## Moves the camera in front of anything solid between Player 1 and it
## (the fighters themselves don't count).
func _clear_of_walls(from: Vector3, to: Vector3) -> Vector3:
	if not is_inside_tree():
		return to
	var query := PhysicsRayQueryParameters3D.create(from, to, D28Solid.VIEW)
	var skip: Array[RID] = [fight.player.get_rid()]
	for d in fight.drivers:
		skip.append(d.get_rid())
	for d in fight.out_drivers:
		skip.append(d.get_rid())
	query.exclude = skip
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return to
	var back := (from - to).normalized()
	return hit.position + back * 0.3


## True if a standing driver is close to the line from `from` to `to`.
func _is_blocked(from: Vector3, to: Vector3) -> bool:
	var line := to - from
	var flat := Vector2(line.x, line.z)
	if flat.length() < 0.1:
		return false
	for d in fight.drivers:
		if d.is_down() or d.is_out():
			continue
		var rel := Vector2(d.global_position.x - from.x, d.global_position.z - from.z)
		var t := rel.dot(flat) / flat.length_squared()
		if t < 0.05 or t > 0.95:
			continue
		var gap := (rel - flat * t).length()
		var y := from.y + line.y * t  # height of the sight line there
		if gap < _occlusion_radius and y < _occlusion_height:
			return true
	return false


## Draft 7: the driver the camera aims at when Player 1 has no target.
var _held_target: Node3D = null


func _target() -> Node3D:
	var p := fight.player
	if p.target and is_instance_valid(p.target) and p.target.global_position.distance_to(p.global_position) < 10.0:
		return p.target
	var near := fight.nearest_driver(p.global_position)
	# Draft 7 fix ([d7_camera] switch_margin): keep the driver it aims at until
	# another is clearly nearer. Drivers ringed at one distance round Player 1
	# (the taunt) swapped "nearest" every frame and the screen jittered.
	if bool(Config.value("d7_camera", "enabled")) and is_instance_valid(_held_target) and _held_target != near \
			and near != null and fight.drivers.has(_held_target) and not _held_target.is_out():
		var held_dist := _held_target.global_position.distance_to(p.global_position)
		if held_dist < 10.0 and held_dist <= near.global_position.distance_to(p.global_position) + float(Config.value("d7_camera", "switch_margin")):
			return _held_target
	_held_target = near
	return near


## Draft 17 ([d17_camera]): the camera settings for a smoother follow.
static func _d17() -> bool:
	return Config.has_value("d17_camera", "enabled") and bool(Config.value("d17_camera", "enabled"))


## How far to ease towards a goal this frame at `rate`. With Draft 17 on it is
## frame-rate independent (1 - e^(-rate * dt)): the same glide at 30 fps on a
## phone as at 60 on a computer. Off: the old rate * dt.
func _ease(rate: float, delta: float) -> float:
	if _d17():
		return 1.0 - exp(-rate * delta)
	return clampf(rate * delta, 0.0, 1.0)


# --- Draft 17: vehicles in the camera's way ([d17_vehicles]) ---------------------

static func _vehicles_on() -> bool:
	return Config.has_value("d17_vehicles", "enabled") and bool(Config.value("d17_vehicles", "enabled"))


## True if the line from `from` to `to` passes through a vehicle (an auto, a
## car): any solid box near the fight no longer than long_max m, counted
## extra_height m taller than its collision box so the roof canopy counts.
func _vehicle_in_way(from: Vector3, to: Vector3) -> bool:
	if not _vehicles_on() or not is_inside_tree():
		return false
	_vehicles_age += get_process_delta_time()
	if _vehicles_age > 1.0:
		_vehicles_age = 0.0
		_find_vehicles()
	for v: Array in _vehicles:
		var t: Transform3D = v[0]
		var half: Vector3 = v[1]
		var a := t.affine_inverse() * from
		var b := t.affine_inverse() * to
		if _segment_hits_box(a, b, half):
			return true
	return false


func _find_vehicles() -> void:
	_vehicles.clear()
	var root := get_tree().current_scene
	if root == null or fight == null or fight.player == null:
		return
	var p := fight.player.global_position
	var extra := float(Config.value("d17_vehicles", "extra_height"))
	var long_max := float(Config.value("d17_vehicles", "long_max"))
	var near := float(Config.value("d17_vehicles", "search_radius"))
	for body: Node in root.find_children("*", "StaticBody3D", true, false):
		var sb := body as StaticBody3D
		if sb.collision_layer == D22Palace.LAYER or sb.collision_layer == D28Solid.PROPS:
			continue  # (Draft 22: the palace, thousands of boxes, none of them a vehicle)
		if not sb.is_visible_in_tree() or sb.global_position.distance_to(p) > near:
			continue
		for c: Node in sb.get_children():
			var cs := c as CollisionShape3D
			if cs == null or cs.disabled or not (cs.shape is BoxShape3D):
				continue
			var size := (cs.shape as BoxShape3D).size
			if maxf(size.x, size.z) > long_max or size.y < 0.8 or size.y > 3.0:
				continue  # a wall or a building, not a vehicle
			var t := cs.global_transform
			var half := size / 2.0 + Vector3(0.1, 0.0, 0.1)
			half.y += extra / 2.0
			t.origin += t.basis.y.normalized() * (extra / 2.0)
			_vehicles.append([t.orthonormalized(), half])


## Slab test: does the segment a-b (box space) cross the box of `half` size?
static func _segment_hits_box(a: Vector3, b: Vector3, half: Vector3) -> bool:
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	for i in 3:
		if absf(d[i]) < 1e-6:
			if a[i] < -half[i] or a[i] > half[i]:
				return false
		else:
			var u := (-half[i] - a[i]) / d[i]
			var w := (half[i] - a[i]) / d[i]
			if u > w:
				var s := u
				u = w
				w = s
			t0 = maxf(t0, u)
			t1 = minf(t1, w)
			if t0 > t1:
				return false
	return true
