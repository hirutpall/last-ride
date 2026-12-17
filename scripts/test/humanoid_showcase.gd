extends Node3D
## Draft 3 Milestone 1 test scene: Player 1 and Drivers A to F, all playing
## the same placeholder animation, so the jointed bodies can be checked.
## Open scenes/test/humanoid_showcase.tscn and press F6.
##
## Keys:  Left / Right  previous / next animation
##        Up / Down     game speed (slow motion)      Space  pause
##        H             heads follow the yellow ball (head and neck turning)
##        Q / E or drag with the right mouse button: turn the camera
##        Mouse wheel   zoom
## The on-screen buttons do the same on a touch screen.

const AUTO_REPLAY_GAP := 0.8
const SPEEDS := [0.1, 0.25, 0.5, 1.0]

var rigs: Array = []  # HumanoidRig (Draft 3) or D4Rig (Draft 4)
var index := 0
var speed_index := SPEEDS.size() - 1
var paused := false
var heads_follow := false

var _camera: Camera3D
var _yaw := 0.0
var _pitch := -0.25
var _distance := 7.5
var _focus := Vector3(0, 0.9, -1.2)
var _ball: MeshInstance3D
var _ball_angle := 0.0
var _since_start := 0.0
var _title: Label
var _info: Label
var _dragging := false


func _ready() -> void:
	_build_world()
	_build_characters()
	_build_ui()
	_play_current()


func _build_world() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.45, 0.42)
	ground.material_override = gm
	add_child(ground)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.7, 0.85)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.environment.ambient_light_energy = 0.6
	add_child(env)

	_camera = Camera3D.new()
	add_child(_camera)
	_camera.make_current()

	_ball = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.15
	sphere.height = 0.3
	_ball.mesh = sphere
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(1, 0.9, 0.1)
	_ball.material_override = bm
	_ball.visible = false
	add_child(_ball)


func _build_characters() -> void:
	# Player 1 in front, Drivers A to F in a row behind him, all facing the camera.
	var p1 := HumanoidRig.new()
	p1.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"))
	_place(p1, Vector3(0, 0, 0), "PLAYER 1")
	var names: Array = Config.value("humanoid", "driver_names")
	var shirt: Color = Config.value("humanoid", "driver_shirt_color")
	var trousers: Array = Config.value("humanoid", "driver_trouser_colors")
	var towels: Array = Config.value("humanoid", "driver_towels")
	for i in names.size():
		var d := HumanoidRig.new()
		d.setup(HumanoidRig.Look.DRIVER, shirt, towels[i], trousers[i])
		_place(d, Vector3((i - 2.5) * 1.5, 0, -3.0), "DRIVER " + str(names[i]))


func _place(rig: Node3D, at: Vector3, label_text: String) -> void:
	rig.position = at
	rig.rotation.y = PI  # face the camera
	add_child(rig)
	rigs.append(rig)
	var label := Label3D.new()
	label.text = label_text
	label.font_size = 48
	label.pixel_size = 0.005
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at + Vector3(0, 2.15, 0)
	add_child(label)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var box := VBoxContainer.new()
	box.position = Vector2(32, 24)
	layer.add_child(box)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 40)
	_title.add_theme_color_override("font_outline_color", Color.BLACK)
	_title.add_theme_constant_override("outline_size", 8)
	box.add_child(_title)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 24)
	_info.add_theme_color_override("font_outline_color", Color.BLACK)
	_info.add_theme_constant_override("outline_size", 6)
	box.add_child(_info)

	var buttons := HBoxContainer.new()
	buttons.anchor_top = 1.0
	buttons.anchor_bottom = 1.0
	buttons.offset_top = -130
	buttons.offset_left = 32
	buttons.add_theme_constant_override("separation", 16)
	layer.add_child(buttons)
	for b: Array in [["<  PREV", func() -> void: _step(-1)], ["NEXT  >", func() -> void: _step(1)],
			["SLOW", func() -> void: _cycle_speed()], ["PAUSE", func() -> void: _toggle_pause()],
			["HEAD LOOK", func() -> void: heads_follow = not heads_follow]]:
		var button := Button.new()
		button.text = b[0]
		button.custom_minimum_size = Vector2(200, 100)
		button.add_theme_font_size_override("font_size", 28)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(b[1])
		buttons.add_child(button)


func _play_current() -> void:
	var entry: Array = _list()[index]
	for rig in rigs:
		rig.play(entry[0])
	_since_start = 0.0


func _step(by: int) -> void:
	index = posmod(index + by, _list().size())
	_play_current()


func _cycle_speed() -> void:
	speed_index = (speed_index + SPEEDS.size() - 1) % SPEEDS.size()


func _toggle_pause() -> void:
	paused = not paused


func _process(delta: float) -> void:
	Engine.time_scale = 0.0 if paused else SPEEDS[speed_index]
	var entry: Array = _list()[index]
	var anim_name: String = entry[0]
	var rig0 = rigs[0]
	var looping: bool = rig0.anim.get_animation(anim_name).loop_mode != Animation.LOOP_NONE
	_since_start += delta
	if not looping and _since_start > rig0.length_of(anim_name) + AUTO_REPLAY_GAP:
		_play_current()  # replay one-off moves so they can be watched again

	_title.text = "%d / %d   %s" % [index + 1, _list().size(), anim_name]
	_info.text = "%s   (%.2f s%s)\nSpeed x%s%s   Heads follow ball: %s\nLeft/Right: animation   Up/Down: speed   Space: pause   H: head look   Q/E or right-drag: turn   Wheel: zoom" % [
		entry[1], rig0.length_of(anim_name), ", loops" if looping else "",
		str(SPEEDS[speed_index]), "  PAUSED" if paused else "", "on" if heads_follow else "off"]

	# Yellow ball circling the group: heads turn to follow it.
	_ball.visible = heads_follow
	if heads_follow:
		_ball_angle += delta * 0.8
		_ball.position = Vector3(sin(_ball_angle) * 5.0, 1.6, -1.5 + cos(_ball_angle) * 3.5)
	for rig in rigs:
		rig.look_target = _ball if heads_follow else null

	if Input.is_key_pressed(KEY_Q):
		_yaw += 1.5 * _real_delta()
	if Input.is_key_pressed(KEY_E):
		_yaw -= 1.5 * _real_delta()
	_update_camera()


## Camera keys work at full speed even in slow motion.
func _real_delta() -> float:
	return get_process_delta_time() / maxf(Engine.time_scale, 0.001) if Engine.time_scale > 0.0 else 1.0 / 60.0


func _update_camera() -> void:
	var offset := Vector3(0, 0, _distance).rotated(Vector3.RIGHT, _pitch).rotated(Vector3.UP, _yaw)
	_camera.position = _focus + offset
	_camera.look_at(_focus)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_RIGHT: _step(1)
			KEY_LEFT: _step(-1)
			KEY_SPACE: _toggle_pause()
			KEY_H: heads_follow = not heads_follow
			KEY_UP: speed_index = mini(speed_index + 1, SPEEDS.size() - 1)
			KEY_DOWN: speed_index = maxi(speed_index - 1, 0)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = event.pressed
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_distance = maxf(_distance - 0.5, 2.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_distance = minf(_distance + 0.5, 20.0)
	elif event is InputEventMouseMotion and _dragging:
		_yaw -= event.relative.x * 0.006
		_pitch = clampf(_pitch - event.relative.y * 0.006, -1.3, 0.2)
	elif event is InputEventScreenDrag:
		_yaw -= event.relative.x * 0.006
		_pitch = clampf(_pitch - event.relative.y * 0.006, -1.3, 0.2)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


## The animations shown, in order: [name, description, ...].
func _list() -> Array:
	return HumanoidAnimations.LIST
