class_name FollowCamera
extends Node3D
## Third-person camera that orbits a target (the player on foot, and later
## the fight). Drag on the right half of the screen (or with the mouse there)
## to turn it. A SpringArm3D pulls the camera in front of walls so it never
## ends up inside a building.

## The node to follow (set by the main scene).
var target: Node3D
## Left/right angle in radians. The player walks relative to this.
var yaw := 0.0
## Up/down angle in radians (negative = looking down).
var pitch := 0.0

var camera: Camera3D

var _height: float
var _sensitivity: float
var _pitch_min: float
var _pitch_max: float
var _smoothing: float
var _arm: SpringArm3D
var _shake_strength := 0.0
var _shake_time := 0.0
var _shake_total := 1.0


func _ready() -> void:
	process_priority = 10  # move after the player has moved this frame
	_height = Config.value("follow_camera", "height")
	_sensitivity = Config.value("follow_camera", "look_sensitivity")
	_pitch_min = deg_to_rad(Config.value("follow_camera", "pitch_min"))
	_pitch_max = deg_to_rad(Config.value("follow_camera", "pitch_max"))
	_smoothing = Config.value("follow_camera", "follow_smoothing")
	pitch = deg_to_rad(Config.value("follow_camera", "pitch_start"))

	_arm = SpringArm3D.new()
	_arm.spring_length = Config.value("follow_camera", "distance")
	var probe := SphereShape3D.new()
	probe.radius = 0.25
	_arm.shape = probe
	add_child(_arm)

	camera = Camera3D.new()
	camera.far = 1500.0
	_arm.add_child(camera)


## Starts following `new_target`, looking in direction `start_yaw`.
func begin(new_target: Node3D, start_yaw: float) -> void:
	target = new_target
	yaw = start_yaw
	if target is CollisionObject3D:
		_arm.clear_excluded_objects()
		_arm.add_excluded_object(target.get_rid())
	global_position = _pivot_position()
	_apply_angles()
	camera.make_current()


## Shakes the camera (hit feedback): up to `strength` metres for `seconds`.
func shake(strength: float, seconds: float) -> void:
	_shake_strength = strength
	_shake_time = seconds
	_shake_total = seconds


## Turns the camera by a screen drag (pixels).
func add_look(drag: Vector2) -> void:
	yaw -= drag.x * _sensitivity
	pitch = clampf(pitch - drag.y * _sensitivity, _pitch_min, _pitch_max)


func _process(delta: float) -> void:
	if target == null:
		return
	var weight := 1.0 - exp(-_smoothing * delta)
	global_position = global_position.lerp(_pivot_position(), weight)
	_apply_angles()

	if _shake_time > 0.0:
		_shake_time -= delta
		var amount := _shake_strength * maxf(_shake_time / _shake_total, 0.0)
		camera.h_offset = randf_range(-amount, amount)
		camera.v_offset = randf_range(-amount, amount)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


func _pivot_position() -> Vector3:
	return target.global_position + Vector3.UP * _height


func _apply_angles() -> void:
	rotation = Vector3(0.0, yaw, 0.0)
	_arm.rotation = Vector3(pitch, 0.0, 0.0)
