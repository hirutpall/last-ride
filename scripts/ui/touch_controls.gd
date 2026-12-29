class_name TouchControls
extends Control
## On-foot touch controls (GDD "HUD and controls"):
##  - Left: a virtual stick. Drag it to walk. Read `move_vector`.
##  - Right half of the screen: drag to turn the camera (`look_dragged`).
## Both also work with the mouse (left button held), so they can be tried in
## the Windows preview. Buttons drawn on top (CONFIRM, attack...) still get
## their taps first.

## Emitted while dragging on the right half: how far the finger moved (pixels).
signal look_dragged(relative: Vector2)

const STICK_AREA_SIZE := 380.0
const STICK_RADIUS := 130.0
const KNOB_SIZE := 110.0
static var looking := false   # Draft 28: a finger rests on the right side now

const MOUSE_ID := -100  # stands for "the mouse" next to real touch indexes

## Stick direction: x = right, y = down (forward is y < 0). Length 0..1.
var move_vector := Vector2.ZERO

var _stick_area: Control
var _stick_base: Panel
var _knob: Panel
var _stick_touch := -1
var _look_area: Control
var _look_touch := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # (Draft 7 phone fix: set_anchors_preset kept a 0x0 size, so the stick sat off-screen)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Right half: camera drag area (added first so it sits behind everything).
	_look_area = Control.new()
	_look_area.name = "LookArea"
	_look_area.anchor_left = 0.5
	_look_area.anchor_right = 1.0
	_look_area.anchor_bottom = 1.0
	_look_area.gui_input.connect(_on_look_input)
	add_child(_look_area)

	# Bottom-left: the stick.
	_stick_area = Control.new()
	_stick_area.name = "StickArea"
	_stick_area.anchor_top = 1.0
	_stick_area.anchor_bottom = 1.0
	_stick_area.offset_left = 40.0
	_stick_area.offset_right = 40.0 + STICK_AREA_SIZE
	_stick_area.offset_top = -40.0 - STICK_AREA_SIZE
	_stick_area.offset_bottom = -40.0
	_stick_area.gui_input.connect(_on_stick_input)
	add_child(_stick_area)

	# Draft 14 ([ui] joystick_alpha): the knob's opacity; the base keeps a third of it
	# (Draft 12: knob 0.45, base 0.15).
	var knob_a := float(Config.value("ui", "joystick_alpha")) if Config.has_value("ui", "joystick_alpha") else 0.45
	_stick_base = _make_circle(STICK_RADIUS * 2.0, Color(1, 1, 1, knob_a / 3.0))
	_stick_base.position = Vector2.ONE * (STICK_AREA_SIZE / 2.0 - STICK_RADIUS)
	_stick_area.add_child(_stick_base)
	_knob = _make_circle(KNOB_SIZE, Color(1, 1, 1, knob_a))
	_stick_area.add_child(_knob)
	_reset_stick()
	TouchFingers.watch(self)
	if _floats():      # Draft 28: a bigger field, the stick is wherever the thumb lands in it
		_stick_area.offset_left = 0.0
		_stick_area.offset_bottom = 0.0
		_stick_area.offset_right += float(Config.value("d28_float", "wider"))
		_stick_area.offset_top -= float(Config.value("d28_float", "higher"))
		_home = Vector2(40.0, float(Config.value("d28_float", "higher"))) + Vector2.ONE * STICK_AREA_SIZE / 2.0
		_reset_stick()


## Draft 27: the stick follows the finger that really is on the screen (TouchFingers): a thumb that
## stayed on it while the controls were hidden steers again at once, and one that was lifted
## unnoticed lets go.
func _process(_delta: float) -> void:
	if is_visible_in_tree():
		looking = _look_touch != -1
	if _stick_touch != -1 and not TouchFingers.is_down(_stick_touch):
		_stick_touch = -1
		_reset_stick()
	if _look_touch != -1 and not TouchFingers.is_down(_look_touch):
		_look_touch = -1
	if not is_visible_in_tree():
		return
	if _stick_touch == -1:
		for id: int in TouchFingers.down:
			if id != _look_touch and _stick_area.get_global_rect().has_point(TouchFingers.down[id][0]):
				_stick_touch = id
				_land(TouchFingers.down[id][0] - _stick_area.get_global_rect().position)
				break
	if _stick_touch != -1 and TouchFingers.down.has(_stick_touch):
		_move_stick(TouchFingers.down[_stick_touch][1] - _stick_area.get_global_rect().position)


## Releases the stick (e.g. when the controls are hidden).
func release() -> void:
	_stick_touch = -1
	_look_touch = -1
	_reset_stick()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		release()


func _on_stick_input(event: InputEvent) -> void:
	if _is_emulated_mouse(event):
		return
	if event is InputEventScreenTouch:
		if event.pressed and _stick_touch == -1:
			_stick_touch = event.index
			_land(event.position)
			_move_stick(event.position)
		elif not event.pressed and event.index == _stick_touch:
			_stick_touch = -1
			_reset_stick()
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		_move_stick(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _stick_touch == -1:
			_stick_touch = MOUSE_ID
			_land(event.position)
			_move_stick(event.position)
		elif not event.pressed and _stick_touch == MOUSE_ID:
			_stick_touch = -1
			_reset_stick()
	elif event is InputEventMouseMotion and _stick_touch == MOUSE_ID:
		_move_stick(event.position)


func _on_look_input(event: InputEvent) -> void:
	if _is_emulated_mouse(event):
		return
	if event is InputEventScreenTouch:
		if event.pressed and _look_touch == -1:
			_look_touch = event.index
		elif not event.pressed and event.index == _look_touch:
			_look_touch = -1
	elif event is InputEventScreenDrag and event.index == _look_touch:
		look_dragged.emit(event.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _look_touch == -1:
			_look_touch = MOUSE_ID
		elif not event.pressed and _look_touch == MOUSE_ID:
			_look_touch = -1
	elif event is InputEventMouseMotion and _look_touch == MOUSE_ID:
		look_dragged.emit(event.relative)


## On phones Godot also sends a fake mouse event for every touch; skip those
## so each finger is only counted once.
func _is_emulated_mouse(event: InputEvent) -> bool:
	return (event is InputEventMouse) and event.device == InputEvent.DEVICE_ID_EMULATION


## Draft 28 ([d28_float]): the stick's middle jumps under the thumb; while nobody touches it, it waits in its corner.
static func _floats() -> bool:
	return Config.has_value("d28_float", "enabled") and bool(Config.value("d28_float", "enabled"))


var _home := Vector2.ONE * STICK_AREA_SIZE / 2.0
var _origin := Vector2.ONE * STICK_AREA_SIZE / 2.0

func _land(at: Vector2) -> void:
	if not _floats():
		return
	var room := _stick_area.size
	var edge := STICK_RADIUS * 0.75
	_origin = Vector2(clampf(at.x, edge, maxf(room.x - edge * 0.5, edge)), clampf(at.y, edge * 0.5, maxf(room.y - edge, edge)))
	_stick_base.position = _origin - Vector2.ONE * STICK_RADIUS


func _move_stick(local_position: Vector2) -> void:
	var centre := _origin
	var offset := (local_position - centre).limit_length(STICK_RADIUS)
	move_vector = offset / STICK_RADIUS
	_knob.position = centre + offset - Vector2.ONE * KNOB_SIZE / 2.0


func _reset_stick() -> void:
	move_vector = Vector2.ZERO
	_origin = _home
	if _knob:
		_stick_base.position = _home - Vector2.ONE * STICK_RADIUS
		_knob.position = _home - Vector2.ONE * KNOB_SIZE / 2.0


func _make_circle(diameter: float, color: Color) -> Panel:
	var panel := Panel.new()
	panel.size = Vector2.ONE * diameter
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(int(diameter / 2.0))
	panel.add_theme_stylebox_override("panel", style)
	var g := D42Glass.behind(panel)      # Draft 42: the stick is glass too
	if g:
		style.bg_color = Color(color, 0.0)
		g.put(panel.size / 2.0, diameter, Color(color, 1.0), 0.0, color.a * 0.4)
	return panel
