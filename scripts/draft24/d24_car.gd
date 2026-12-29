class_name D24Car
extends CharacterBody3D
## Draft 24: a vehicle of the island: parked (a solid box one can climb on), driven by Player 1 (`drive`) or by the town's
## people (`follow`, on the roads). Made by D24Garage. Numbers for every kind: [d24_car] kinds.

signal crashed(at: Vector3, hard: float)

var kind := ""
var number := 0           # (Draft 27: which colour)
var colour := Color.WHITE
var spec := {}
var driven := false       # by Player 1
var road: PackedVector3Array = []   # (townspeople) where he goes on the road
var rider: D4Rig
var speed := 0.0
var steer := 0.0
var rolls := -1.0         # Draft 35: loses so much without gas (m/s2; less than 0: [d24_car] roll)
var skid := 0.0           # how much it slides sideways (m/s)
var locked := ""          # quests: not everybody may take it; the reason
var home := Transform3D()
var _view: MeshInstance3D
var _box: CollisionShape3D
var _roll: CollisionShape3D
var _lean := Vector2.ZERO
var _was := 0.0


static func _f(key: String) -> float:
	return float(Config.value("d24_car", key))


func make(what: String, c: Color) -> void:
	kind = what
	colour = c
	spec = D35Car.spec() if what == "super" else (Config.value("d24_car", "kinds") as Dictionary)[what]
	name = what.capitalize()
	collision_layer = D22Palace.LAYER
	collision_mask = D22Palace.LAYER
	floor_snap_length = 0.3
	safe_margin = 0.03
	wall_min_slide_angle = 0.05
	var size: Vector3 = spec["size"]
	if what == "super":   # Draft 35
		_view = D35CarView.create()
	elif D27Traffic.on():   # Draft 27
		_view = D27Traffic.town(what, c, number)
	else:
		_view = MeshInstance3D.new()
		_view.mesh = D24Models.mesh(what, c)
	_view.layers = 1 | 4
	if not _view is D27Traffic and what != "super":
		_view.visibility_range_end = 130.0
	for n: Node in _view.get_children():
		if n is VisualInstance3D:
			(n as VisualInstance3D).layers = 1 | 4
	add_child(_view)
	_box = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	_box.shape = b
	_box.position.y = size.y / 2
	add_child(_box)
	_roll = CollisionShape3D.new()   # round at both ends: driven it slides along walls and does not hang on corners
	var k := CapsuleShape3D.new()
	k.radius = size.x / 2
	k.height = maxf(size.z, size.x + 0.02)
	_roll.shape = k
	_roll.rotation.x = PI / 2
	_roll.position.y = size.x / 2 + 0.06
	_roll.disabled = true
	add_child(_roll)
	set_physics_process(false)


func park(at: Vector3, yaw: float) -> void:
	if D42Crash.now:
		D42Crash.now.forget(self)
	position = at
	rotation = Vector3(0, yaw, 0)
	home = transform


## Player 1 is in it (then nobody's ray stops at it: the camera, the bullets at him).
func take(yes: bool) -> void:
	driven = yes
	if _view is D27Traffic:   # its wheels turn
		_view.set_process(yes)
	_box.disabled = yes
	_roll.disabled = not yes
	collision_layer = 0 if yes else D22Palace.LAYER
	if not yes:
		velocity = Vector3.ZERO
		speed = 0.0
		_view.transform = Transform3D()


func seats() -> Array:
	return spec["seats"]


## A place in the world, from his seat number.
func seat(i: int) -> Vector3:
	return global_transform * _view.transform * (spec["seats"][i] as Vector3)


func open() -> bool:
	return bool(spec.get("open", true))


## `gas` -1 .. 1 (less than 0: brake, then backwards), `turn` -1 (left) .. 1, `hand` the hand brake.
func drive(delta: float, gas: float, turn: float, hand := false) -> void:
	var fwd := -basis.z
	var flat := Vector3(velocity.x, 0, velocity.z)
	var along := flat.dot(fwd)
	var side := flat - fwd * along
	var top: float = spec["top"]
	var pull: float = spec["pull"]
	if hand:
		along = move_toward(along, 0.0, _f("brake") * 0.7 * delta)
	elif gas > 0.05:
		along += (pull if along >= 0.0 else _f("brake")) * gas * maxf(1.0 - along / top, 0.0) * delta
	elif gas < -0.05:
		if along > 0.4:
			along = move_toward(along, 0.0, _f("brake") * -gas * delta)
		else:
			along = maxf(along + pull * 0.6 * gas * delta, -top * 0.32)
	else:
		along = move_toward(along, 0.0, (_f("roll") if rolls < 0.0 else rolls) * delta)
	steer = move_toward(steer, turn, _f("steer_speed") * delta)
	var quick := clampf(absf(along) / 5.0, 0.0, 1.0)
	var rate: float = float(spec["turn"]) * steer * quick / (1.0 + absf(along) / top * _f("stiff")) * signf(along) * (1.45 if hand else 1.0)
	rotation.y -= rate * delta
	fwd = -basis.z
	side *= exp(-(_f("grip_hand") if hand else _f("grip")) * delta)
	skid = side.length()
	var y := velocity.y - 17.0 * delta if not is_on_floor() else -1.0
	velocity = fwd * along + side + Vector3.UP * y
	var want := Vector3(velocity.x, 0, velocity.z)
	var before := position
	move_and_slide()
	if D42Crash.now:      # Draft 42: the others are pushed, he bounces off
		D42Crash.now.met(self, want, delta)
	var got := Vector3(velocity.x, 0, velocity.z)
	speed = got.dot(fwd)
	if want.length() - got.length() > 2.2:
		var p := position + fwd * (spec["size"] as Vector3).z / 2 * signf(along)
		if get_slide_collision_count() > 0:
			p = get_slide_collision(get_slide_collision_count() - 1).get_position()
		crashed.emit(p, want.length() - got.length())
	if before.distance_to(position) < 0.002 and absf(speed) < 0.2:
		speed = 0.0
	# The body leans: out of the bend, back when he starts, forward when he brakes; two wheels lean into it.
	var push := clampf((speed - _was) / maxf(delta, 0.001) / 14.0, -1.0, 1.0)
	_was = speed
	var two := bool(spec.get("two", false))
	_lean = _lean.lerp(Vector2(push * 0.05, rate * absf(speed) / 24.0 * (-0.5 if two else 0.12)), 1.0 - exp(-7.0 * delta))
	_view.rotation = Vector3(_lean.x, 0, _lean.y)
	_view.position.y = 0.012 * sin(Time.get_ticks_msec() * 0.05) * quick


## A townsman on his way along `road`; `free`: nothing is before him.
func follow(delta: float, free: bool) -> void:
	if road.is_empty():
		speed = 0.0
		return
	var to := road[0] - position
	to.y = 0.0
	if to.length() < 1.6:
		road.remove_at(0)
		return
	speed = move_toward(speed, float(spec["town"]) if free else 0.0, (4.0 if free else 11.0) * delta)
	var yaw := atan2(-to.x, -to.z)
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-3.6 * delta * clampf(speed / 4.0, 0.0, 1.0)))
	position += (-basis.z * 0.75 + to.normalized() * 0.25).normalized() * speed * delta
