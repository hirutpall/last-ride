class_name D23Ask
extends Control
## Draft 23: the timed button of the events: large and round at the bottom right, the word under it, a ring
## that shrinks with the time left. Green flash = done, red flash = missed (D23Film then plays that moment again).
## Modes: "press" (once), "free" (once, no time limit), "tap" (keep the bar up by tapping until the time is over;
## with [d23_ask] easy_hold holding the button is enough). On the laptop also the key: F for SHOOT, else Space.
## It also draws the red / gold mark of an aimed shot (`mark`) and the black bars. Numbers: [d23_ask].

signal answered(good: bool)

var word := ""
var mode := "press"
var secs := 2.0
var left := 0.0
var open := false
var bar := 0.0               # "tap": how far he holds on, 0 .. 1
var auto := false            # tests: every button is pressed by itself
var mark := Vector3.INF      # a place in the world
var mark_gold := 0.0
var on_left := false         # while RUN is held on the right, the timed button is for the other thumb
var _flash := 0.0
var _good := true
var _down := false
var _pulse := 0.0


static func _f(key: String) -> float:
	return float(Config.value("d23_ask", key))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func ask(w: String, seconds: float, how := "press") -> void:
	word = w
	secs = seconds
	left = seconds
	mode = how
	bar = 0.5
	open = true
	_down = false
	AudioCues.play("choice_tick", 1.2)


func stop() -> void:
	open = false
	_flash = 0.0
	mark = Vector3.INF


func key() -> Key:
	return KEY_F if word == "SHOOT" else KEY_SPACE


func middle() -> Vector2:
	return Vector2(_f("from_right") if on_left else size.x - _f("from_right"), size.y - _f("from_bottom"))


func _input(e: InputEvent) -> void:
	if not open:
		return
	var yes := false
	var no := false
	if e is InputEventKey and not e.echo and e.physical_keycode == key():
		yes = e.pressed
		no = not e.pressed
	elif e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * (e.position as Vector2)
		yes = e.pressed and p.distance_to(middle()) < _f("radius") * 1.35
		no = not e.pressed
	if no:
		_down = false
	if yes:
		get_viewport().set_input_as_handled()
		_down = true
		press()


func press() -> void:
	if not open:
		return
	_pulse = 1.0
	if mode == "tap":
		bar = minf(bar + _f("tap_gives"), 1.0)
		return
	_answer(true)


func _answer(good: bool) -> void:
	open = false
	_good = good
	_flash = 1.0
	AudioCues.play("counter_success" if good else "reply_timeout")
	answered.emit(good)


func _process(delta: float) -> void:
	var d := delta / maxf(Engine.time_scale, 0.001)
	_pulse = maxf(_pulse - d * 6.0, 0.0)
	_flash = maxf(_flash - d * 2.4, 0.0)
	if open:
		if mode != "free":
			left -= d
		if auto and (mode == "tap" and fmod(left, 0.2) < d or mode != "tap" and (left < secs * 0.6 or mode == "free")):
			press()
	if open and mode == "tap":
		bar -= _f("tap_drains") * d
		if _down and bool(Config.value("d23_ask", "easy_hold")):
			bar = minf(bar + _f("hold_gives") * d, 1.0)
		if bar <= 0.0:
			_answer(false)
		elif left <= 0.0:
			_answer(true)
	elif open and left <= 0.0:
		_answer(false)
	queue_redraw()


func _draw() -> void:
	var h := size.y * _f("black_bars")
	draw_rect(Rect2(0, 0, size.x, h), Color.BLACK)
	draw_rect(Rect2(0, size.y - h, size.x, h), Color.BLACK)
	var cam := get_viewport().get_camera_3d()
	if mark != Vector3.INF and cam and not cam.is_position_behind(mark):
		var p := get_global_transform_with_canvas().affine_inverse() * cam.unproject_position(mark)
		var c := Color(1.0, 0.08, 0.05).lerp(Color(1.0, 0.8, 0.2), mark_gold)
		var r := 22.0 + 10.0 * mark_gold + 2.0 * sin(Time.get_ticks_msec() * 0.008)
		draw_arc(p, r, 0, TAU, 32, c, 3.0, true)
		draw_circle(p, 4.0, c)
		for k in 4:
			var a := Vector2.from_angle(k * PI / 2)
			draw_line(p + a * (r - 7.0), p + a * (r + 9.0), c, 3.0, true)
	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 1.0, 0.35, 0.16 * _flash) if _good else Color(1.0, 0.05, 0.03, 0.42 * _flash))
	if not open and _flash <= 0.0:
		return
	var m := middle()
	var r := _f("radius") * (1.0 - 0.12 * _pulse)
	var c := Color(1.0, 0.78, 0.25)
	if not open:
		c = Color(0.2, 1.0, 0.4, _flash) if _good else Color(1.0, 0.15, 0.1, _flash)
	draw_circle(m, r, Color(0.03, 0.03, 0.05, 0.62 * c.a))
	draw_circle(m, r * 0.8, Color(c, 0.3 * c.a))
	draw_arc(m, r, 0, TAU, 64, Color(1, 1, 1, 0.85 * c.a), 5.0, true)
	var share := bar if mode == "tap" else left / secs
	if open:
		var wide := r + 14.0 + (0.0 if mode in ["tap", "free"] else 46.0 * share)
		draw_arc(m, wide, -PI / 2, -PI / 2 + TAU * (1.0 if mode == "free" else maxf(share, 0.01)), 64, c.lerp(Color(1, 0.2, 0.1), 1.0 - share), 10.0, true)
	var font := get_theme_default_font()
	var big := 40
	var under := "TAP!" if mode == "tap" else ""
	var inside := under if under != "" else ("F" if key() == KEY_F else "SPACE")
	if DisplayServer.is_touchscreen_available() and under == "":
		inside = "!"
	var w := font.get_string_size(inside, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	draw_string(font, m + Vector2(-w / 2, 14), inside, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(1, 1, 1, c.a))
	w = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
	var at := m + Vector2(-w / 2, r + 62.0)
	draw_string_outline(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, 14, Color(0, 0, 0, c.a))
	draw_string(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, c)
