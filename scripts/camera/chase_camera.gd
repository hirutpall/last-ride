class_name ChaseCamera
extends Camera3D
## Follows a target (the auto) from behind and above, looking a little ahead.
## Distances come from the [camera] section of data/draft2.cfg.

## The node to follow. Set it in the Inspector (Main scene: the auto).
@export var target_path: NodePath

var target: Node3D

var _distance: float
var _height: float
var _look_ahead: float
var _look_height: float
var _smoothing: float


func _ready() -> void:
	# Run after the auto has moved this frame, so the camera never lags a frame.
	process_priority = 10
	target = get_node(target_path)
	_distance = Config.value("camera", "chase_distance")
	_height = Config.value("camera", "chase_height")
	_look_ahead = Config.value("camera", "look_ahead")
	_look_height = Config.value("camera", "look_height")
	_smoothing = Config.value("camera", "follow_smoothing")
	snap_to_target()


## Jumps straight to the follow position (no smoothing).
func snap_to_target() -> void:
	global_position = _wanted_position()
	_look_at_target()


func _process(delta: float) -> void:
	# Frame-rate independent smoothing: same feel at 30 or 120 FPS.
	var weight := 1.0 - exp(-_smoothing * delta)
	global_position = global_position.lerp(_wanted_position(), weight)
	_look_at_target()


func _wanted_position() -> Vector3:
	# The auto faces -Z, so "behind" is +Z in the auto's own space.
	return target.global_transform * Vector3(0.0, _height, _distance)


func _look_at_target() -> void:
	look_at(target.global_transform * Vector3(0.0, _look_height, -_look_ahead))
