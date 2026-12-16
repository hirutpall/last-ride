extends Node3D
## Main scene for Draft 1, Mission 1.
##
## Milestone 2: starts the auto driving to the end of the road and shows a
## debug readout. Later milestones add the ride flow (stops, shops, fight).
##
## Debug keys (Windows preview only):
##   C  switch between the chase camera and the debug fly camera
##   T  fast-forward x4 on / off
##   R  restart the scene

const FAST_FORWARD_SCALE := 4.0

var ride_time := 0.0
var arrived_at_end := false

@onready var auto: AutoRickshaw = $AutoRickshaw
@onready var chase_camera: ChaseCamera = $ChaseCamera
@onready var fly_camera: Camera3D = $DebugFlyCamera
@onready var debug_label: Label = $DebugOverlay/DebugLabel


func _ready() -> void:
	Engine.time_scale = 1.0
	chase_camera.make_current()
	auto.arrived.connect(_on_auto_arrived)
	auto.drive_to(auto.end_distance)


func _process(delta: float) -> void:
	if not arrived_at_end:
		ride_time += delta
	_update_debug_text()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_C:
			_toggle_camera()
		KEY_T:
			Engine.time_scale = 1.0 if Engine.time_scale > 1.0 else FAST_FORWARD_SCALE
		KEY_R:
			Engine.time_scale = 1.0
			get_tree().reload_current_scene()


func _on_auto_arrived(_distance: float) -> void:
	arrived_at_end = true


func _toggle_camera() -> void:
	if chase_camera.current:
		# Start the fly camera where the chase camera is, so it doesn't jump.
		fly_camera.global_transform = chase_camera.global_transform
		fly_camera.make_current()
	else:
		chase_camera.snap_to_target()
		chase_camera.make_current()


func _update_debug_text() -> void:
	var lines: Array[String] = []
	lines.append("Distance: %.1f / %.0f m    Speed: %.1f m/s    Ride time: %.1f s    Game speed: x%.0f" % [
		auto.distance, auto.end_distance, auto.current_speed, ride_time, Engine.time_scale])
	if arrived_at_end:
		lines.append("ARRIVED at the end of the road in %.1f s (game time)" % ride_time)
	lines.append("C: switch camera    T: fast-forward x4    R: restart")
	if fly_camera.current:
		lines.append("FLY CAMERA: WASD move | Q/E down/up | Shift fast | hold Right Mouse to look")
		lines.append("1 Start   2 Shop 1   3 Shop 2   4 Shop 3   5 First pull-off   6 End")
	debug_label.text = "\n".join(lines)
