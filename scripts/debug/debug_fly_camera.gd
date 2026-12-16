extends Camera3D
## DEBUG ONLY: a free-flying camera for checking the road blockout.
## The auto's chase camera replaces it as the main camera in Milestone 2.
##
## Controls (keyboard + mouse, Windows preview):
##   W A S D        move          Q / E    down / up
##   Shift (hold)   move faster
##   Right mouse (hold) + move mouse   look around
##   1-6            jump to: start, shop 1, shop 2, shop 3, first pull-off, end

@export var move_speed := 25.0
@export var fast_multiplier := 4.0
@export var look_sensitivity := 0.004

var _jump_points: Array[float] = []


func _ready() -> void:
	far = 1500.0
	_jump_points.append(0.0)
	for shop in Config.value("road", "shop_positions"):
		_jump_points.append(float(shop))
	_jump_points.append(float(Config.value("road", "pulloff_points")[0]))
	_jump_points.append(float(Config.value("road", "length")))
	_add_help_text()
	_jump_to(0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		rotation.y -= event.relative.x * look_sensitivity
		rotation.x = clampf(rotation.x - event.relative.y * look_sensitivity, -1.5, 1.5)
	elif event is InputEventKey and event.pressed and not event.echo:
		var index: int = event.physical_keycode - KEY_1
		if index >= 0 and index < _jump_points.size():
			_jump_to(index)


func _process(delta: float) -> void:
	var input := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): input.z -= 1.0
	if Input.is_physical_key_pressed(KEY_S): input.z += 1.0
	if Input.is_physical_key_pressed(KEY_A): input.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D): input.x += 1.0
	if Input.is_physical_key_pressed(KEY_Q): input.y -= 1.0
	if Input.is_physical_key_pressed(KEY_E): input.y += 1.0
	if input == Vector3.ZERO:
		return

	var speed := move_speed
	if Input.is_physical_key_pressed(KEY_SHIFT):
		speed *= fast_multiplier
	var flat := global_transform.basis * Vector3(input.x, 0.0, input.z)
	var move := flat + Vector3.UP * input.y
	position += move.normalized() * speed * delta


## Places the camera above and behind a point on the road, looking forward.
func _jump_to(index: int) -> void:
	var d := _jump_points[index]
	position = Track.point(d - 30.0, -12.0, 15.0)
	look_at(Track.point(d + 5.0, 6.0, 0.0))


func _add_help_text() -> void:
	var layer := CanvasLayer.new()
	var label := Label.new()
	label.text = "DEBUG CAMERA   WASD move | Q/E down/up | Shift fast | hold Right Mouse to look\n" \
			+ "1 Start   2 Shop 1   3 Shop 2   4 Shop 3   5 First pull-off   6 End"
	label.position = Vector2(20, 20)
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	layer.add_child(label)
	add_child(layer)
