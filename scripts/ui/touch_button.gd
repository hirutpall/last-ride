class_name TouchButton
extends Control
## A round on-screen button that works with several fingers at once (walk
## with the stick AND punch), which Godot's normal Button can't do reliably.
## Also works with the mouse for testing on Windows.
## Signals: `pressed` when touched, `released` when let go; `held` while down.

signal pressed
signal released

const MOUSE_ID := -100

var held := false
var latch := false  # Draft 22: one tap keeps it on, the next tap ends it (so that the thumb is free)

var _touch := -1
var _style: StyleBoxFlat
var _color: Color


func setup(text: String, diameter: float, color: Color) -> void:
	_color = color
	custom_minimum_size = Vector2.ONE * diameter
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP

	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style = StyleBoxFlat.new()
	_style.set_corner_radius_all(int(diameter / 2.0))
	_style.border_color = Color.WHITE
	_style.set_border_width_all(5)
	panel.add_theme_stylebox_override("panel", _style)
	add_child(panel)

	var label := Label.new()
	label.text = text
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", int(diameter / 6.0))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	_refresh()
	set_process(false)


## Draft 28: another colour (the red button becomes the katana's).
func recolour(c: Color) -> void:
	_color = c
	_refresh()


func _ready() -> void:
	TouchFingers.watch(self)


## Draft 27: the finger was lifted while nobody told the button (pause, another app).
func _process(_delta: float) -> void:
	if _touch == -1:
		set_process(false)
	elif not TouchFingers.is_down(_touch):
		_release()


func _gui_input(event: InputEvent) -> void:
	# Phones also send a fake mouse event per touch: ignore it.
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _touch == -1:
			_press(event.index)
		elif not event.pressed and event.index == _touch:
			_release()
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _touch == -1:
			_press(MOUSE_ID)
		elif not event.pressed and _touch == MOUSE_ID:
			_release()
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		if held:
			_release()
		_touch = -1


func _press(id: int) -> void:
	_touch = id
	set_process(true)
	if latch and held:
		let_go()
		return
	held = true
	_refresh()
	pressed.emit()


## Off again, also when it had been latched.
func let_go() -> void:
	if held:
		held = false
		_refresh()
		released.emit()


func _release() -> void:
	_touch = -1
	if latch and is_visible_in_tree():
		return
	held = false
	_refresh()
	released.emit()


func _refresh() -> void:
	if _style:
		_style.bg_color = _color.lightened(0.35) if held else Color(_color, 0.85)
