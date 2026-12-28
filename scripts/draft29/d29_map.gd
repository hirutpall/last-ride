class_name D29Map
extends CanvasLayer
## Draft 29: the maps of Gauhati: the round one (tap or N: the big one), the golden way along the real streets (D29Plan.way), the
## names of the places, health while it is not full, messages. A tap on the big map sets a place to go to.
## Picture: data/gauhati/gauhati_map.png (docs/gauhati_map/convert.py). Numbers: [d29_map].

const GOLD := Color(1.0, 0.8, 0.25)

var walk: D22Walk
var garage: D24Garage
var jet: D24Jet                # Draft 30: the map opens while he flies (null: no store)
var zoom := D29Zoom.new()
var treasure: D29Treasure      # Draft 30 (null: none)
var pin := D29Pin.new()        # his mark, in the world
var target := Vector3.INF
var line_: PackedVector3Array = []
var place_ := ""
var store := Vector2.INF       # JETPACK ROBOTICS
var rides: D29Rides            # Draft 32 (null: none)
var _asks := Callable()        # an auto asks where to: called with (the place or INF, does he skip the way)
var _go: Array[Button] = []    # RIDE, SKIP RIDE
var _was := Vector3.INF
var _all: Rect2
var _round: ColorRect
var _mat := ShaderMaterial.new()
var _draw_on: Control
var _big: Control
var _big_draw: Control
var _plan: Texture2D
var _word: Label
var _word_t := 0.0
var _font: Font
var _new_line := 0.0
var _far := 60.0


static func _m(key: String) -> float:
	return float(Config.value("d29_map", key))


static func _s(key: String) -> String:
	return str(Config.value("d29_map", key))


func begin(w: D22Walk, g: D24Garage) -> void:
	walk = w
	garage = g
	layer = 39
	process_mode = Node.PROCESS_MODE_ALWAYS
	_all = D29Plan.area()
	if (walk.palace as D29City).store != Transform3D():
		var p: Vector3 = (walk.palace as D29City).places.spots["robotics"]
		store = Vector2(p.x, p.z)
	_plan = load("res://data/gauhati/gauhati_map.png")
	_mat.shader = load("res://shaders/d22_map.gdshader")
	_mat.set_shader_parameter("plan", _plan)
	_mat.set_shader_parameter("alpha", _m("alpha"))
	_draw_on = Control.new()
	_draw_on.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_draw_on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_draw_on)
	_font = _draw_on.get_theme_default_font()
	_draw_on.draw.connect(_draw_small)
	_round = D35Icon.Map.new()
	_round.material = _mat
	_round.show_behind_parent = true
	_round.size = Vector2.ONE * _m("size")
	_round.position = Vector2(40, 40)
	_round.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			open(true))
	_draw_on.add_child(_round)
	_word = Label.new()
	AudioCues.hints(_word)
	_word.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_word.offset_left = 420
	_word.offset_right = -330
	_word.offset_top = 36
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_word.add_theme_font_size_override("font_size", 29)
	_word.add_theme_constant_override("outline_size", 9)
	_word.add_theme_color_override("font_outline_color", Color.BLACK)
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw_on.add_child(_word)
	_make_big()
	add_child(pin)


func say(s: String) -> void:
	_word.text = s
	_word_t = maxf(3.0, 1.4 + s.length() * 0.055)


## The place whose name is nearest (D29Plan names), "" on the way between.
func where() -> String:
	var best := ""
	var least := _m("place_near")
	for n: Array in D29Plan.d["names"]:
		var l := Vector2(n[1] - walk.at.x, n[2] - walk.at.z).length()
		if l < least:
			least = l
			best = n[0]
	return best


func _process(delta: float) -> void:
	if walk == null or walk.ui == null or get_tree().paused:
		return
	pin.show_at(target if visible else Vector3.INF, delta)
	_big.visible = false       # (the pause menu has let the game go on)
	_word_t -= delta
	if _word_t <= 0.0 and _word.text != "":
		_word.text = ""
	var far := _m("radius") * (1.0 if garage.driving == null else 1.0 + 0.9 * clampf(absf(garage.driving.speed) / 12.0, 0.0, 1.0))
	_far = lerpf(_far, far, 1.0 - exp(-2.0 * delta))
	_mat.set_shader_parameter("span", Vector2.ONE * _far / _all.size)
	_mat.set_shader_parameter("at", (Vector2(walk.at.x, walk.at.z) - _all.position) / _all.size)
	_mat.set_shader_parameter("yaw", walk.yaw)
	_new_line -= delta
	if _new_line <= 0.0:
		_new_line = 0.6
		if target != Vector3.INF and not (rides and rides.guest_ == "in") and Vector2(target.x - walk.at.x, target.z - walk.at.z).length() < 9.0 and absf(target.y - walk.at.y) < 15.0:
			target = Vector3.INF
			say(_s("there"))
		line_ = D29Plan.way(walk.at, target) if target != Vector3.INF else PackedVector3Array()
		place_ = where()
	_draw_on.queue_redraw()


func _on_map(p: Vector3) -> Vector2:
	return Vector2(p.x - walk.at.x, p.z - walk.at.z).rotated(walk.yaw) * _round.size.x / 2 / _far


func _draw_small() -> void:
	var half := _round.size.x / 2
	var mid := _round.position + Vector2.ONE * half
	var rim := half * 0.92
	for i in range(1, line_.size()):
		var c := D24Map._clip(_on_map(line_[i - 1]), _on_map(line_[i]), rim)
		if not c.is_empty():
			_draw_on.draw_line(mid + c[0], mid + c[1], GOLD, 6.0, true)
	for c in garage.cars:
		var q := _on_map(c.position)
		if c != garage.driving and q.length() < rim:
			_draw_on.draw_circle(mid + q, 4.0, Color(0.45, 0.8, 1.0))
	for b: Dictionary in _boxes(_far):
		_box(_draw_on, mid + _on_map(b["at"]), 1.0)
	if store != Vector2.INF:
		var q := _on_map(Vector3(store.x, 0, store.y))
		if q.length() < rim:
			_sky(_draw_on, mid + q, 13.0)
	if target != Vector3.INF:
		_diamond(_draw_on, mid + _on_map(target).limit_length(rim), 12.0)
		D29Pin.draw(_draw_on, _font, target, walk.at, Rect2(_round.position, _round.size).grow(30))
	_draw_on.draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -15), mid + Vector2(10, 11), mid + Vector2(0, 5), mid + Vector2(-10, 11)]), Color.WHITE)
	var foot := _round.position + Vector2(0, _round.size.y + 34)
	if place_ != "":
		_text(_draw_on, foot, place_, 27, GOLD)
	if target != Vector3.INF:
		_text(_draw_on, foot + Vector2(0, 34), "%d m" % roundi(target.distance_to(walk.at)), 25, Color.WHITE)
	if walk.health < 0.995:
		var r := Rect2(foot + Vector2(0, 52), Vector2(230, 20))
		_draw_on.draw_rect(r.grow(3), Color(0, 0, 0, 0.6))
		_draw_on.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(walk.health, 0.0, 1.0), r.size.y)), Color(0.85, 0.16, 0.12) if walk.health < 0.35 else Color(0.3, 0.8, 0.4))


func _text(on: Control, p: Vector2, s: String, size_: int, c: Color) -> void:
	on.draw_string_outline(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 8, Color.BLACK)
	on.draw_string(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, c)


## Draft 30: the token boxes on the roofs that are still shut, not further than `far`.
func _boxes(far: float) -> Array:
	return treasure.boxes.filter(func(b: Dictionary) -> bool: return not b["open"] and Vector2(b["at"].x - walk.at.x, b["at"].z - walk.at.z).length() < far * 0.9) if treasure else []


func _box(on: Control, p: Vector2, k: float) -> void:
	on.draw_circle(p, 12.0 * k, Color(0.02, 0.02, 0.03, 0.9))
	on.draw_rect(Rect2(p - Vector2(8, 5) * k, Vector2(16, 11) * k), GOLD)
	on.draw_line(p + Vector2(-8, -1) * k, p + Vector2(8, -1) * k, Color(0.4, 0.25, 0.05), 2.0 * k)


## The store: a small jetpack in a blue ring.
func _sky(on: Control, p: Vector2, r: float) -> void:
	on.draw_circle(p, r + 2, Color(0, 0.03, 0.06, 0.9))
	on.draw_arc(p, r, 0, TAU, 24, Color(0.2, 0.8, 1.0), 3.0, true)
	for x: float in [-0.3, 0.3]:
		on.draw_line(p + Vector2(x, -0.45) * r, p + Vector2(x, 0.25) * r, Color.WHITE, r * 0.36)
		on.draw_line(p + Vector2(x, 0.35) * r, p + Vector2(x, 0.65) * r, Color(1.0, 0.6, 0.15), r * 0.26)


func _diamond(on: Control, p: Vector2, r: float) -> void:
	on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 3), p + Vector2(r + 3, 0), p + Vector2(0, r + 3), p + Vector2(-r - 3, 0)]), Color.BLACK)
	on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), GOLD)


# --- the big map -------------------------------------------------------------------------------------------------------------------

func _make_big() -> void:
	_big = Control.new()
	_big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_big.visible = false
	add_child(_big)
	var back := ColorRect.new()
	back.color = Color(0.01, 0.02, 0.03, 0.95)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_big.add_child(back)
	_big_draw = Control.new()
	_big_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_big_draw.draw.connect(_draw_big)
	_big.add_child(_big_draw)
	zoom.begin(_big_draw, _tap)      # Draft 30
	var close := Button.new()
	close.text = _s("close")
	close.focus_mode = Control.FOCUS_NONE
	close.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	close.offset_left = -230
	close.offset_right = -40
	close.offset_top = 36
	close.offset_bottom = 116
	close.add_theme_font_size_override("font_size", 28)
	close.pressed.connect(open.bind(false))
	_big.add_child(close)
	if D29Rides.on():
		for i in 2:
			var b := Button.new()
			b.text = D29Rides.s_(["ride", "skip"][i])
			b.focus_mode = Control.FOCUS_NONE
			b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
			b.offset_left = -150 + i * 330
			b.offset_right = b.offset_left + 300
			b.offset_top = -130
			b.offset_bottom = -30
			b.add_theme_font_size_override("font_size", 36)
			b.modulate = [Color(0.6, 1.0, 0.7), Color(0.65, 0.85, 1.0)][i]
			b.pressed.connect(_decide.bind(i == 1))
			b.visible = false
			_big.add_child(b)
			_go.append(b)


## Draft 32: the big map opens and asks for a place; `done` is called with it (Vector3.INF: closed without one) and with "skip the way".
func choose(done: Callable) -> void:
	_was = target
	target = Vector3.INF
	line_ = PackedVector3Array()
	_asks = done
	open(true)
	if not is_open():
		_answer(Vector3.INF, false)


func _answer(p: Vector3, skips: bool) -> void:
	var a := _asks
	_asks = Callable()
	if p == Vector3.INF:
		target = _was
	if a.is_valid():
		a.call(p, skips)


func rides_to(p: Vector3) -> bool:
	return target == p


func _decide(skips: bool) -> void:
	var p := target
	_big.visible = false
	get_tree().paused = false
	_answer(p, skips)


func open(yes: bool) -> void:
	if yes and walk.busy and garage.driving == null and not (jet and jet.state == D24Jet.State.AIR):
		return
	if yes:
		zoom.reset()
	_big.visible = yes
	get_tree().paused = yes
	for b in _go:
		b.visible = false
	if not yes and _asks.is_valid():
		_answer(Vector3.INF, false)
	_big_draw.queue_redraw()


func is_open() -> bool:
	return _big != null and _big.visible


## North is on the left, so that the long town fills the wide screen: a place of the town -> the screen.
func _frame() -> Transform2D:
	var s := _big_draw.size
	var k := minf((s.x - 420.0) / _all.size.y, (s.y - 70.0) / _all.size.x)
	# x (east) goes up, z (south) goes right
	return zoom.view() * Transform2D(Vector2(0, -k), Vector2(k, 0), Vector2(360.0 + (s.x - 420.0 - _all.size.y * k) / 2, s.y - 35.0 - (s.y - 70.0 - _all.size.x * k) / 2))


func _tap(p: Vector2) -> void:
	var q := _frame().affine_inverse() * p + _all.position
	if not _all.has_point(q):
		return
	var v := Vector3(q.x, 0, q.y)
	if _asks.is_valid():      # Draft 32: where does the auto go?
		var g: Vector3 = D29Plan.near(v, false)["at"]
		if g.distance_to(walk.at) < D29Rides.n_("least"):
			return
		target = g
		line_ = D29Plan.way(walk.at, target)
		for b in _go:
			b.visible = true
		AudioCues.play("choice_tick", 1.2)
		_big_draw.queue_redraw()
		return
	if rides and (rides.guest_ == "in" or rides.cab_ == "ride"):      # (the place is fixed)
		return
	target = Vector3.INF if target != Vector3.INF and Vector2(target.x - v.x, target.z - v.z).length() < 40.0 / zoom.z else D29Plan.near(v)["at"]
	line_ = D29Plan.way(walk.at, target) if target != Vector3.INF else PackedVector3Array()
	AudioCues.play("choice_tick", 1.2)
	_big_draw.queue_redraw()


func _draw_big() -> void:
	var f := _frame()
	var on := func(x: float, z: float) -> Vector2:
		return f * (Vector2(x, z) - _all.position)
	_big_draw.draw_set_transform_matrix(f)
	_big_draw.draw_texture_rect(_plan, Rect2(Vector2.ZERO, _all.size), false)
	_big_draw.draw_set_transform_matrix(Transform2D())
	for i in range(1, line_.size()):
		_big_draw.draw_line(on.call(line_[i - 1].x, line_[i - 1].z), on.call(line_[i].x, line_[i].z), GOLD, 6.0, true)
	for c in garage.cars:
		_big_draw.draw_circle(on.call(c.position.x, c.position.z), 4.0, Color(0.45, 0.8, 1.0))
	for b: Dictionary in _boxes(float(Config.value("d30_roofs", "map_far"))):
		_box(_big_draw, on.call(b["at"].x, b["at"].z), 0.8)
	_names(on)
	if store != Vector2.INF:
		var q: Vector2 = on.call(store.x, store.y)
		_sky(_big_draw, q, 14.0)
		_text(_big_draw, q + Vector2(20, 9), D24Robotics._s("sign"), 22, Color(0.5, 0.9, 1.0))
	if target != Vector3.INF:
		_diamond(_big_draw, on.call(target.x, target.z), 13.0)
	var me: Vector2 = on.call(walk.at.x, walk.at.z)
	var pts := PackedVector2Array()
	for v: Vector2 in [Vector2(0, -19), Vector2(13, 14), Vector2(0, 6), Vector2(-13, 14)]:
		pts.append(me + v.rotated(-walk.yaw - PI / 2))
	_big_draw.draw_colored_polygon(pts, Color(0.3, 1.0, 0.5))
	_big_draw.draw_rect(Rect2(0, 0, 344, _big_draw.size.y), Color(0.01, 0.02, 0.03, 0.88))      # (the map may lie under the words)
	_text(_big_draw, Vector2(40, 70), _s("title") if not _asks.is_valid() else D29Rides.s_("map_title"), 40, GOLD)
	var y := 130.0
	for e: Array in [[Color(0.3, 1.0, 0.5), "you"], [Color(0.45, 0.8, 1.0), "vehicle"], [Color(0.81, 0.63, 0.33), "flyover"], [Color(0.16, 0.36, 0.48), "water"], [Color(0.24, 0.42, 0.18), "green"]]:
		_big_draw.draw_circle(Vector2(56, y), 10.0, e[0])
		_text(_big_draw, Vector2(84, y + 9), _s("word_" + str(e[1])), 25, Color.WHITE)
		y += 46.0
	if treasure:
		_box(_big_draw, Vector2(56, y), 1.0)
		_text(_big_draw, Vector2(84, y + 9), str(Config.value("d30_roofs", "word")) % treasure.left(), 25, Color.WHITE)
		y += 46.0
	_big_draw.draw_multiline_string(_font, Vector2(40, y + 40), _s("tap") if not _asks.is_valid() else D29Rides.s_("map_tap") % int(D29Rides.n_("price")), HORIZONTAL_ALIGNMENT_LEFT, 300, 25, 10, Color(1, 0.93, 0.7))
	# north
	var a := Vector2(90, _big_draw.size.y - 150)
	_big_draw.draw_line(a + Vector2(46, 0), a, Color.WHITE, 4.0, true)
	_big_draw.draw_colored_polygon(PackedVector2Array([a + Vector2(-16, 0), a + Vector2(2, -10), a + Vector2(2, 10)]), Color.WHITE)
	_text(_big_draw, a + Vector2(-46, 9), "N", 26, Color.WHITE)
	_big_draw.draw_multiline_string(_font, Vector2(40, _big_draw.size.y - 90), str(Config.value("d29_city", "credit")), HORIZONTAL_ALIGNMENT_LEFT, 320, 17, 4, Color(0.75, 0.75, 0.75))


## The names of the areas, each where there is room for it next to its place, with a line to it if it stands further off (Draft 30).
func _names(on: Callable) -> void:
	var size_ := int(_m("names"))
	var full: Array[Rect2] = []
	if store != Vector2.INF:
		full.append(Rect2(on.call(store.x, store.y) + Vector2(-16, -16), Vector2(36 + _font.get_string_size(D24Robotics._s("sign"), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x, 32)))
	for n: Array in D29Plan.d["names"]:
		var p: Vector2 = on.call(n[1], n[2])
		if not Rect2(345, 0, _big_draw.size.x - 345.0, _big_draw.size.y).has_point(p):
			continue
		var s := Vector2(_font.get_string_size(n[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x, size_ * 1.05)
		var box := Rect2()
		var found := false
		for ring in 9:
			for k in 12:
				var way := Vector2.UP.rotated(TAU * ((k + 1) / 2) / 12.0 * (1.0 if k % 2 else -1.0))
				box = Rect2(p + way * (Vector2(s.x / 2 + 8, s.y / 2 + 7) + Vector2.ONE * ring * 14.0) - s / 2, s)
				if box.position.x > 350.0 and box.end.x < _big_draw.size.x - 20.0 and box.position.y > 20.0 and box.end.y < _big_draw.size.y - 10.0 and not full.any(func(o: Rect2) -> bool: return o.intersects(box)):
					found = true
					break
			if found:
				break
		if not found:
			continue
		full.append(box.grow(1.0))
		var to := p.clamp(box.position, box.end)
		if to.distance_to(p) > 12.0:
			_big_draw.draw_line(p, to, Color(1, 1, 1, 0.55), 1.5, true)
		_big_draw.draw_circle(p, 3.5, Color.WHITE)
		_text(_big_draw, box.position + Vector2(0, size_ * 0.86), n[0], size_, Color.WHITE)


func _input(event: InputEvent) -> void:
	if walk == null or walk.ui == null or not walk.keyboard or not event is InputEventKey or not event.pressed or event.is_echo():
		return
	if (event as InputEventKey).physical_keycode == KEY_N and (is_open() or not get_tree().paused):
		open(not is_open())


func _exit_tree() -> void:
	if is_open():
		get_tree().paused = false
