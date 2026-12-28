class_name D29Zoom
extends RefCounted
## Draft 30: the big maps of Gauhati (D29Map) and the island (D24Map) can be made bigger and moved ([d29_zoom] in data/draft4.cfg):
## two fingers or the mouse wheel, the buttons + and -, one finger or the held mouse moves the picture. A touch that did not
## move is a tap: `tapped`.
##
##   zoom = D29Zoom.new(); zoom.begin(control, _tap)      # `control` draws the map and gets the touches
##   zoom.view()                                          # what the map without zoom is multiplied with

var on: Control
var tapped := Callable()
var z := 1.0
var off := Vector2.ZERO
var _fingers := {}
var _moved := false
var _held := false
var _from := Vector2.ZERO


static func allowed() -> bool:
	return Config.has_value("d29_zoom", "enabled") and bool(Config.value("d29_zoom", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d29_zoom", key))


func begin(control: Control, tap: Callable) -> void:
	on = control
	tapped = tap
	on.gui_input.connect(_touch)
	if not allowed():
		return
	for i in 2:
		var b := Button.new()
		b.text = ["+", "-"][i]
		b.focus_mode = Control.FOCUS_NONE
		b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		b.offset_left = -136
		b.offset_right = -40
		b.offset_top = -104 + i * 112
		b.offset_bottom = b.offset_top + 96
		b.add_theme_font_size_override("font_size", 52)
		b.pressed.connect(func() -> void: by(_f("button") if i == 0 else 1.0 / _f("button"), on.size / 2))
		on.add_child(b)


## The whole map again.
func reset() -> void:
	z = 1.0
	off = Vector2.ZERO
	_fingers.clear()
	_held = false


func view() -> Transform2D:
	return Transform2D(Vector2(z, 0), Vector2(0, z), off)


## `k` times bigger; what lies at `at` stays there.
func by(k: float, at: Vector2) -> void:
	if not allowed():
		return
	var to := clampf(z * k, 1.0, _f("most"))
	off = at - (at - off) * to / z
	z = to
	_keep()


func move(d: Vector2) -> void:
	off += d
	_keep()


func _keep() -> void:
	off = off.clamp(on.size * (1.0 - z), Vector2.ZERO)
	on.queue_redraw()


func _touch(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_fingers[e.index] = e.position
			_moved = _moved and _fingers.size() > 1 or _fingers.size() > 1
		else:
			_fingers.erase(e.index)
	elif e is InputEventScreenDrag and _fingers.has(e.index):
		if _fingers.size() == 2:
			var was: Array = _fingers.values()
			_fingers[e.index] = e.position
			var now: Array = _fingers.values()
			_moved = true
			move(((now[0] + now[1]) - (was[0] + was[1])) / 2.0)
			by((now[0] as Vector2).distance_to(now[1]) / maxf((was[0] as Vector2).distance_to(was[1]), 20.0), (now[0] + now[1]) / 2.0)
		else:
			_fingers[e.index] = e.position
	elif e is InputEventMagnifyGesture:
		by(e.factor, e.position)
	elif e is InputEventMouseButton:      # (a finger comes as the left mouse button too)
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_held = true
				_from = e.position
				_moved = _fingers.size() > 1
			elif _held:
				_held = false
				if not _moved and _fingers.size() < 2:
					tapped.call(e.position)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			by(_f("wheel") if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / _f("wheel"), e.position)
	elif e is InputEventMouseMotion and _held and _fingers.size() < 2:
		if not _moved and e.position.distance_to(_from) > _f("slip"):
			_moved = true
			move(e.position - _from)
		elif _moved:
			move(e.relative)
