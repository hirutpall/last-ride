extends Camera3D
## DEBUG ONLY: a free-flying camera for checking the road blockout.
## Press C in the game to switch between it and the chase camera.
## It only reacts to keys while it is the active camera.
##
## Controls (keyboard + mouse, Windows preview):
##   W A S D        move          Q / E    down / up
##   Shift (hold)   move faster
##   Right mouse (hold) + move mouse   look around
##   1-7            jump to: start, shop 1, 2, 3, 4, 5, end of road
##   8              jump to conversation 1 (100 m)

@export var move_speed := 25.0
@export var fast_multiplier := 4.0
@export var look_sensitivity := 0.004

var _jump_points: Array[float] = []


func _ready() -> void:
	far = 2500.0
	_jump_points.append(0.0)
	for shop in Config.value("road", "shop_positions"):
		_jump_points.append(float(shop))
	_jump_points.append(float(Config.value("road", "length")))
	_jump_points.append(float(Config.value("conversations", "first_at")))
	_jump_to(0)


func _unhandled_input(event: InputEvent) -> void:
	if not current:
		return
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		rotation.y -= event.relative.x * look_sensitivity
		rotation.x = clampf(rotation.x - event.relative.y * look_sensitivity, -1.5, 1.5)
	elif event is InputEventKey and event.pressed and not event.echo:
		var index: int = event.physical_keycode - KEY_1
		if index >= 0 and index < _jump_points.size():
			_jump_to(index)


func _process(delta: float) -> void:
	if not current:
		return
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
