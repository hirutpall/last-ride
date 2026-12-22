class_name D17Phone
extends CanvasLayer
## Draft 17: the phone screen in the opening cinematic ([d17_phone] in
## data/draft4.cfg). It slides up showing the made-up auto booking app
## SHAPIDO: a status bar, the app bar, a map with the route from the office
## to the hospital, pickup and drop, the ride choices (Auto picked) and a
## glowing BOOK AUTO button. Only the button works; pressing it shows
## "Booking...", then "Auto booked!", and the phone shrinks away towards
## Player 1 (zoom_to, a screen point). Signals: booked (pressed), closed
## (gone). Works in real time.

signal booked
signal closed

var zoom_to := Vector2(960, 700)
var book_button: Button
var _phone: Control
var _glow: Panel
var _glow_t := 0.0
var _status: Label
var _pressed := false


## Draft 18: words that replace the [d17_phone] ones (D18Opening sets them).
static var texts := {}


func _c(key: String) -> Variant:
	return texts[key] if texts.has(key) else Config.value("d17_phone", key)


func _ready() -> void:
	layer = 118
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var size: Vector2 = _c("size")
	_phone = Control.new()
	_phone.size = size
	_phone.position = Vector2(960 - size.x / 2.0, 540 - size.y / 2.0)
	_phone.pivot_offset = size / 2.0
	root.add_child(_phone)
	_build(size)
	# Slide up from the bottom.
	var end := _phone.position
	_phone.position.y = 1100.0
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(_phone, "position", end, float(_c("open_time"))).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _panel(parent: Control, rect: Rect2, color: Color, radius := 0, border := Color(0, 0, 0, 0), bw := 0) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


func _label(parent: Control, text: String, at: Vector2, size: int, color: Color, width := 0.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = at
	if width > 0.0:
		l.size.x = width
		l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _build(size: Vector2) -> void:
	var brand: Color = _c("brand")
	var accent: Color = _c("accent")
	var ink := Color(0.1, 0.11, 0.12)
	# Body and screen.
	_panel(_phone, Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.06), 58, Color(0.3, 0.3, 0.33), 4)
	var bez := 16.0
	var screen := _panel(_phone, Rect2(Vector2(bez, bez), size - Vector2(bez, bez) * 2.0), Color(0.96, 0.96, 0.95), 44)
	screen.clip_contents = true
	var w := screen.size.x
	var h := screen.size.y
	# Status bar.
	_label(screen, str(_c("clock")), Vector2(36, 12), 22, ink)
	_label(screen, "4G   87%", Vector2(0, 12), 20, ink, w - 36, HORIZONTAL_ALIGNMENT_RIGHT)
	_panel(screen, Rect2(Vector2(w / 2.0 - 60, 10), Vector2(120, 30)), Color(0.05, 0.05, 0.06), 15)  # camera notch
	# App bar.
	_panel(screen, Rect2(0, 50, w, 92), brand)
	_label(screen, "SHAPIDO", Vector2(28, 58), 46, Color.WHITE)
	_label(screen, str(_c("tagline")), Vector2(30, 110), 18, Color(1, 1, 1, 0.8))
	_panel(screen, Rect2(Vector2(w - 80, 70), Vector2(52, 52)), accent, 26)
	_label(screen, "R", Vector2(w - 80, 76), 28, brand, 52, HORIZONTAL_ALIGNMENT_CENTER)
	# Map.
	var map := MapView.new()
	map.position = Vector2(0, 142)
	map.size = Vector2(w, h * 0.36)
	map.brand = brand
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(map)
	var y := 142.0 + h * 0.36
	# Pickup and drop.
	var sheet := _panel(screen, Rect2(0, y - 18, w, h - y + 18), Color.WHITE, 26)
	_panel(sheet, Rect2(Vector2(w / 2.0 - 30, 8), Vector2(60, 6)), Color(0.8, 0.8, 0.8), 3)
	var row := 30.0
	for item: Array in [[Color(0.15, 0.65, 0.3), "PICKUP", str(_c("pickup"))], [Color(0.85, 0.18, 0.15), "DROP", str(_c("drop"))]]:
		_panel(sheet, Rect2(Vector2(26, row + 10), Vector2(16, 16)), item[0], 8)
		_label(sheet, item[1], Vector2(56, row - 2), 16, Color(0.45, 0.45, 0.48))
		_label(sheet, item[2], Vector2(56, row + 16), 22, ink, w - 80)
		row += 56.0
	_panel(sheet, Rect2(Vector2(26, row - 6), Vector2(w - 52, 2)), Color(0.9, 0.9, 0.9))
	# Ride choices.
	row += 8.0
	var picked := 0
	var rides: Array = _c("rides")
	for i in rides.size():
		var r: Array = rides[i]
		var on := i == picked
		var box := _panel(sheet, Rect2(Vector2(20, row), Vector2(w - 40, 60)),
				accent.lerp(Color.WHITE, 0.75) if on else Color(0.97, 0.97, 0.97), 14, brand if on else Color(0.88, 0.88, 0.88), 3 if on else 1)
		var icon := RideIcon.new()
		icon.kind = String(r[0])
		icon.color = brand
		icon.position = Vector2(12, 6)
		icon.size = Vector2(70, 50)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)
		_label(box, String(r[0]), Vector2(96, 2), 24, ink)
		_label(box, String(r[1]), Vector2(96, 32), 16, Color(0.45, 0.45, 0.48))
		_label(box, String(r[2]), Vector2(0, 14), 24, ink, w - 64, HORIZONTAL_ALIGNMENT_RIGHT)
		row += 68.0
	# The glowing BOOK AUTO button.
	var bh := 76.0
	var by := sheet.size.y - bh - 52.0
	_glow = _panel(sheet, Rect2(Vector2(14, by - 10), Vector2(w - 28, bh + 20)), Color(accent, 0.0), 30)
	book_button = Button.new()
	book_button.text = str(_c("book_text"))
	book_button.position = Vector2(24, by)
	book_button.size = Vector2(w - 48, bh)
	book_button.focus_mode = Control.FOCUS_NONE
	book_button.add_theme_font_size_override("font_size", 34)
	book_button.add_theme_color_override("font_color", Color.WHITE)
	book_button.add_theme_color_override("font_hover_color", Color.WHITE)
	book_button.add_theme_color_override("font_pressed_color", Color.WHITE)
	book_button.add_theme_color_override("font_disabled_color", Color.WHITE)
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = brand.darkened(0.2 if st == "pressed" else 0.0)
		s.set_corner_radius_all(22)
		book_button.add_theme_stylebox_override(st, s)
	book_button.pressed.connect(press_book)
	sheet.add_child(book_button)
	_status = _label(sheet, "", Vector2(0, by + bh + 4), 20, brand, w, HORIZONTAL_ALIGNMENT_CENTER)
	# Home bar.
	_panel(screen, Rect2(Vector2(w / 2.0 - 70, h - 14), Vector2(140, 6)), Color(0.2, 0.2, 0.2), 3)


func _process(delta: float) -> void:
	if _pressed or _glow == null:
		return
	_glow_t += delta / maxf(Engine.time_scale, 0.001)
	var k := 0.5 + 0.5 * sin(_glow_t * float(_c("glow_speed")))
	var s := _glow.get_theme_stylebox("panel") as StyleBoxFlat
	var accent: Color = _c("accent")
	s.bg_color = Color(accent, 0.35 + 0.55 * k)
	s.shadow_color = Color(accent, 0.6 * k)
	s.shadow_size = int(10 + 18 * k)
	book_button.scale = Vector2.ONE * (1.0 + 0.03 * k)
	book_button.pivot_offset = book_button.size / 2.0


## BOOK AUTO pressed (tests call this too).
func press_book() -> void:
	if _pressed:
		return
	_pressed = true
	AudioCues.play("convo_start")
	booked.emit()
	book_button.scale = Vector2.ONE
	book_button.disabled = true
	book_button.text = str(_c("booking_text"))
	var s := _glow.get_theme_stylebox("panel") as StyleBoxFlat
	s.bg_color = Color(0, 0, 0, 0)
	s.shadow_size = 0
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_interval(float(_c("booking_time")))
	t.tween_callback(func() -> void:
		book_button.text = str(_c("booked_text"))
		_status.text = str(_c("booked_status")))
	t.tween_interval(float(_c("booked_time")))
	# Zoom out: shrink towards Player 1 and fade.
	t.tween_property(_phone, "scale", Vector2.ONE * 0.08, float(_c("zoom_time"))).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_phone, "position", zoom_to - _phone.size / 2.0, float(_c("zoom_time"))).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(get_child(0).get_child(0), "modulate:a", 0.0, float(_c("zoom_time")))
	t.parallel().tween_property(_phone, "modulate:a", 0.0, float(_c("zoom_time"))).set_delay(float(_c("zoom_time")) * 0.5)
	t.tween_callback(func() -> void:
		closed.emit()
		queue_free())


## The map: blocks, roads, the route and the two pins.
class MapView extends Control:
	var brand := Color(0.1, 0.5, 0.4)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.9, 0.91, 0.88))
		var block := Color(0.83, 0.85, 0.8)
		for bx in range(0, 6):
			for by in range(0, 4):
				draw_rect(Rect2(Vector2(bx * w / 5.0 + 14, by * h / 3.0 + 12), Vector2(w / 5.0 - 28, h / 3.0 - 24)), block)
		draw_rect(Rect2(Vector2(w * 0.62, h * 0.1), Vector2(w * 0.25, h * 0.25)), Color(0.72, 0.86, 0.7))  # a park
		var road := Color.WHITE
		for i in 6:
			draw_line(Vector2(i * w / 5.0, 0), Vector2(i * w / 5.0, h), road, 9.0)
		for i in 4:
			draw_line(Vector2(0, i * h / 3.0), Vector2(w, i * h / 3.0), road, 9.0)
		draw_line(Vector2(0, h * 0.9), Vector2(w, h * 0.15), Color(1, 0.95, 0.75), 14.0)  # main road
		var a := Vector2(w * 0.2, h * 0.78)
		var b := Vector2(w * 0.8, h * 0.22)
		var route := PackedVector2Array([a, Vector2(w * 0.2, h * 0.67), Vector2(w * 0.6, h * 0.67), Vector2(w * 0.6, h * 0.33), Vector2(w * 0.8, h * 0.33), b])
		draw_polyline(route, brand.darkened(0.3), 10.0, true)
		draw_polyline(route, brand.lightened(0.2), 6.0, true)
		_pin(a, Color(0.15, 0.65, 0.3))
		_pin(b, Color(0.85, 0.18, 0.15))
		# The nearby autos.
		for p: Vector2 in [Vector2(w * 0.32, h * 0.9), Vector2(w * 0.05, h * 0.45), Vector2(w * 0.45, h * 0.6)]:
			draw_rect(Rect2(p - Vector2(9, 6), Vector2(18, 12)), Color(0.95, 0.75, 0.1))
			draw_rect(Rect2(p - Vector2(9, 6), Vector2(18, 12)), Color(0.2, 0.2, 0.2), false, 2.0)

	func _pin(at: Vector2, c: Color) -> void:
		draw_circle(at + Vector2(0, -22), 15.0, c)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-11, -14), at + Vector2(11, -14), at]), c)
		draw_circle(at + Vector2(0, -22), 6.0, Color.WHITE)


## A small drawing of an auto, a bike or a cab.
class RideIcon extends Control:
	var kind := "Auto"
	var color := Color(0.1, 0.5, 0.4)

	func _draw() -> void:
		var dark := Color(0.15, 0.15, 0.17)
		match kind:
			"Auto":
				draw_colored_polygon(PackedVector2Array([Vector2(8, 38), Vector2(14, 12), Vector2(50, 8), Vector2(62, 22), Vector2(62, 38)]), Color(0.2, 0.55, 0.25))
				draw_rect(Rect2(Vector2(12, 6), Vector2(50, 8)), Color(0.95, 0.78, 0.1))
				draw_rect(Rect2(Vector2(36, 16), Vector2(16, 12)), Color(0.75, 0.9, 1.0))
				for x: float in [16.0, 54.0]:
					draw_circle(Vector2(x, 40), 7.0, dark)
			"Bike":
				draw_line(Vector2(14, 38), Vector2(32, 22), color, 4.0)
				draw_line(Vector2(32, 22), Vector2(54, 38), color, 4.0)
				draw_line(Vector2(28, 14), Vector2(40, 14), dark, 4.0)
				for x: float in [14.0, 54.0]:
					draw_arc(Vector2(x, 38), 9.0, 0.0, TAU, 20, dark, 3.0)
			_:
				draw_rect(Rect2(Vector2(6, 20), Vector2(58, 16)), Color(0.85, 0.85, 0.88))
				draw_colored_polygon(PackedVector2Array([Vector2(16, 20), Vector2(24, 8), Vector2(46, 8), Vector2(54, 20)]), Color(0.75, 0.75, 0.8))
				for x: float in [18.0, 52.0]:
					draw_circle(Vector2(x, 38), 7.0, dark)
