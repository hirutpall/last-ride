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
var _glass: ShaderMaterial      # Draft 42 ([d42_buttons]): clear, a little blurred, a thin edge in its colour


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
	if glass_on():
		panel.visible = false
		var g := ColorRect.new()
		g.set_anchors_preset(Control.PRESET_FULL_RECT)
		var room := diameter * PAD
		g.offset_left = -room
		g.offset_top = -room
		g.offset_right = room
		g.offset_bottom = room
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glass = glass(diameter)
		g.material = _glass
		add_child(g)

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


const PAD := 0.3      # room round the button for the wave
var _pop_tween: Tween


## Draft 42: the button moves: it swells, a wave of light runs outwards. When pressed, when it appears, when it is ready again.
func pop(strong := 1.0) -> void:
	if _glass == null or not is_inside_tree():
		return
	if _pop_tween:
		_pop_tween.kill()
	pivot_offset = size / 2.0
	var most := 1.0 + float(Config.value("d42_buttons", "swell")) * strong
	_pop_tween = create_tween().set_ignore_time_scale(true).set_parallel(true)
	_pop_tween.tween_method(func(v: float) -> void: _glass.set_shader_parameter("pulse", v), 1.0, 0.0, float(Config.value("d42_buttons", "pop")))
	scale = Vector2.ONE * (2.0 - most)
	_pop_tween.tween_property(self, "scale", Vector2.ONE * most, 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_pop_tween.tween_property(self, "scale", Vector2.ONE, 0.32).set_delay(0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## The glass itself, also for buttons that draw themselves (D42Glass).
static func glass(diameter: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d42_button_low.gdshader" if D19Detail.low() else "res://shaders/d42_button.gdshader")
	m.set_shader_parameter("px", diameter)
	m.set_shader_parameter("pad", PAD)
	for key: String in ["glow", "glow_wide", "thick", "rim", "rainbow", "shadow", "blur", "warp", "press_warp", "fill", "colour"]:
		m.set_shader_parameter(key, float(Config.value("d42_buttons", key)))
	return m


static func glass_on() -> bool:
	return Config.has_value("d42_buttons", "enabled") and bool(Config.value("d42_buttons", "enabled"))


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
	elif what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		pop(1.6)


func _press(id: int) -> void:
	_touch = id
	set_process(true)
	if latch and held:
		let_go()
		return
	held = true
	_refresh()
	pop()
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
	if _glass:
		_glass.set_shader_parameter("tint", Color(_color.lightened(0.45 if held else 0.2), 1.0))
		_glass.set_shader_parameter("fill", float(Config.value("d42_buttons", "fill_held" if held else "fill")))
	if _style:
		_style.bg_color = _color.lightened(0.35) if held else Color(_color, 0.85)
