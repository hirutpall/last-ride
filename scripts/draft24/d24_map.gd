class_name D24Map
extends CanvasLayer
## Draft 24: the maps of the island and what stands on the screen beside them: the round mini map (tap or N: the big map),
## the golden way along the roads, the task, tokens, the button of the medkits (U), health while it is not full, messages.
## A tap on the big map sets a place to go to. Numbers: [d24_map]; the picture is painted once from D24Plan (_paint).

const DOTS := 3
const ALL := Rect2(-184, -158, 368, 316)
const GOLD := Color(1.0, 0.8, 0.25)

var walk: D22Walk
var watch: D24Watch
var garage: D24Garage
var quests: D24Quests
var shops: D24Shops
var treasure: D24Treasure
var robotics: D24Robotics      # (null = no such store)
var cosmetics: D27Cosmetics    # (Draft 27; null = no such store)
var finale: D36Finale          # (Draft 36; null = off)
var target := Vector3.INF      # his own mark
var hidden := false            # scenes
var zoom := D29Zoom.new()      # Draft 30
var pin := D29Pin.new()        # Draft 30: his own mark, in the world
var line_: PackedVector3Array = []
var _round: ColorRect
var _mat := ShaderMaterial.new()
var _draw_on: Control
var _big: Control
var _big_draw: Control
var _plan: ImageTexture
var _kit: Button
var _word: Label
var _word_t := 0.0
var _font: Font
var _new_line := 0.0
var _keyed := false


static func _m(key: String) -> float:
	return float(Config.value("d24_map", key))


static func _s(key: String) -> String:
	return str(Config.value("d24_map", key))


func begin(w: D24Watch, g: D24Garage, q: D24Quests, s: D24Shops, t: D24Treasure) -> void:
	watch = w
	walk = w.walk
	garage = g
	quests = q
	shops = s
	treasure = t
	layer = 39
	process_mode = Node.PROCESS_MODE_ALWAYS
	_plan = ImageTexture.create_from_image(_paint())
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
	_kit = Button.new()
	_kit.focus_mode = Control.FOCUS_NONE
	_kit.position = Vector2(40, 392)
	_kit.custom_minimum_size = Vector2(190, 74)
	_kit.add_theme_font_size_override("font_size", 26)
	_kit.modulate = Color(0.7, 1.0, 0.8, 0.9)
	_kit.pressed.connect(heal)
	_draw_on.add_child(_kit)
	_word = Label.new()
	_word.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_word.offset_left = 380
	_word.offset_right = -330
	_word.offset_top = 36
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_word.add_theme_font_size_override("font_size", 27)
	_word.add_theme_constant_override("outline_size", 9)
	_word.add_theme_color_override("font_outline_color", Color.BLACK)
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw_on.add_child(_word)
	_make_big()
	add_child(pin)
	(watch.sniper as D24Nurse).said = say


func say(s: String) -> void:
	_word.text = s
	_word_t = maxf(3.0, 1.4 + s.length() * 0.055)


func heal() -> void:
	if get_tree().paused:
		return
	if garage.driving == null and walk.busy and not (watch.jet and watch.jet.state == D24Jet.State.AIR):
		return
	if (watch.sniper as D24Nurse).medkit():
		D24Save.put("medkits", (watch.sniper as D24Nurse).medkits)


# --- the picture ----------------------------------------------------------------------------------------------------------------

func _paint() -> Image:
	var img := Image.create_empty(int(ALL.size.x) * DOTS, int(ALL.size.y) * DOTS, false, Image.FORMAT_RGB8)
	img.fill(Color(0.03, 0.09, 0.14))
	for y in int(ALL.size.y):
		for x in int(ALL.size.x):
			var s := D24Island.share(ALL.position.x + x, ALL.position.y + y)
			if s < 1.0:
				img.fill_rect(Rect2i(x * DOTS, y * DOTS, DOTS, DOTS), Color(0.36, 0.31, 0.2) if s > 0.93 else Color(0.13, 0.17, 0.12))
	var fill := func(r: Rect2, c: Color) -> void:
		img.fill_rect(Rect2i(Vector2i(((r.position - ALL.position) * DOTS).round()), Vector2i((r.size * DOTS).round()).max(Vector2i.ONE)), c)
	var road := Color(0.42, 0.42, 0.4)
	var h := D24Plan.HALF
	for x: float in D24Plan.ROADS_X:
		fill.call(Rect2(x - h, D24Plan.ROADS_Z[0] - h, h * 2, D24Plan.ROADS_Z[-1] - D24Plan.ROADS_Z[0] + h * 2), road)
	for z: float in D24Plan.ROADS_Z:
		fill.call(Rect2(D24Plan.ROADS_X[0] - h, z - h, D24Plan.ROADS_X[-1] - D24Plan.ROADS_X[0] + h * 2, h * 2), road)
	fill.call(Rect2(D24Plan.GATE.x - h, D24Plan.ROADS_Z[-1], h * 2, 9), road)
	fill.call(Rect2(D24Plan.ROADS_X[3] - h, -108, h * 2, 20), road)
	for i in 24:
		fill.call(D24Plan.block(i), {"mafia": Color(0.27, 0.12, 0.11), "temple": Color(0.17, 0.24, 0.15), "slum": Color(0.2, 0.17, 0.14), "site": Color(0.22, 0.22, 0.17), "safe": Color(0.13, 0.22, 0.2)}.get(D24Plan.kind(i), Color(0.17, 0.17, 0.17)))
	fill.call(D24Plan.PORT, Color(0.27, 0.12, 0.11))
	for w: Array in walk.palace.drawn[0]["walls"]:
		fill.call(w[0], Color(0.33, 0.33, 0.35) if w[1] else Color(0.28, 0.27, 0.25))
	for k in D24Plan.CROSSINGS.size():
		var e := D24Plan.crossing(k)
		var a := Vector2(e[0].x, e[0].z)
		var b := Vector2(e[1].x, e[1].z)
		fill.call(Rect2(a.min(b), (b - a).abs()).grow(0.45), Color(0.8, 0.6, 0.2))
	return img


func _process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	if get_tree().paused:
		return
	if _big.visible:      # (the pause menu has let the game go on)
		_big.visible = false
	_word_t -= delta
	_word.visible = (watch.first == null or watch.first.now == "") and (watch.jet == null or watch.jet._show == "")   # (the hint of a new move stands there)
	if _word_t <= 0.0 and _word.text != "":
		_word.text = ""
	var show_ := not hidden and not watch.story.talking and not shops.is_open() and not (robotics and robotics.is_open()) and not (cosmetics and cosmetics.is_open()) and not (watch.jet and watch.jet.state == D24Jet.State.DEAD)
	_draw_on.visible = show_ and not _big.visible
	pin.show_at(target if show_ else Vector3.INF, delta)
	if not _draw_on.visible:
		return
	var far := _m("radius") * (1.0 if garage.driving == null else 1.0 + 0.6 * clampf(absf(garage.driving.speed) / 12.0, 0.0, 1.0))
	if watch.jet and watch.jet.on():
		far *= 1.5 + 1.2 * clampf(watch.jet.v.length() / 45.0, 0.0, 1.0)
	_far = lerpf(_far, far, 1.0 - exp(-2.0 * delta))
	_mat.set_shader_parameter("span", Vector2.ONE * _far / ALL.size)
	_mat.set_shader_parameter("at", (Vector2(walk.at.x, walk.at.z) - ALL.position) / ALL.size)
	_mat.set_shader_parameter("yaw", walk.yaw)
	_new_line -= delta
	if _new_line <= 0.0:
		_new_line = 0.35
		if target != Vector3.INF and Vector2(target.x - walk.at.x, target.z - walk.at.z).length() < 6.0 and absf(target.y - walk.at.y) < 15.0:
			target = Vector3.INF
		var g := goal()
		line_ = D24Plan.way(walk.at, g) if g != Vector3.INF else PackedVector3Array()
	var n := watch.sniper as D24Nurse
	_kit.text = _s("medkit") % n.medkits
	_kit.position.y = 392.0 + _down()
	_kit.modulate.a = 0.95 if n.medkits > 0 and walk.health < 1.0 else 0.5
	_draw_on.queue_redraw()


var _far := 40.0


## A quest first, else his own mark on the map.
func goal() -> Vector3:
	var g := quests.goal()
	return g if g != Vector3.INF else target


func _on_map(p: Vector3) -> Vector2:
	return Vector2(p.x - walk.at.x, p.z - walk.at.z).rotated(walk.yaw) * _round.size.x / 2 / _far


func _icons() -> Array:
	var out: Array = []    # [place, kind, always at the rim]
	for p in shops.places:
		out.append([p, "shop", false])
	if robotics:
		out.append([D24Robotics.MID, "jet", D24Jet.owned_now == 0])
	if cosmetics:
		out.append([D27Cosmetics.MID, "dress", false])
	for i in quests.open_():
		out.append([quests.rebels[i].position, "rebel", true])
	for i in watch.island.yards.size():
		if not watch.cleared.has(i):
			out.append([D24Island._c3((watch.island.yards[i]["rect"] as Rect2).get_center()), "port" if watch.island.yards[i]["port"] else "mafia", false])
	for b in treasure.boxes:
		if not b["open"] and (b["at"] as Vector3).distance_to(walk.at) < _m("boxes_from"):
			out.append([b["at"], "red" if b["red"] else "box", false])
	out.append([watch.island.safe_roof, "home", false])
	if finale and finale.open:
		out.append([finale.at, "finale", true])
	return out


func _draw_small() -> void:
	var half := _round.size.x / 2
	var mid := _round.position + Vector2.ONE * half
	var rim := half * 0.92
	for i in range(1, line_.size()):
		var a := _on_map(line_[i - 1])
		var b := _on_map(line_[i])
		var c := _clip(a, b, rim)
		if not c.is_empty():
			_draw_on.draw_line(mid + c[0], mid + c[1], GOLD, 6.0, true)
	for c in garage.cars:
		var q := _on_map(c.position)
		if c != garage.driving and q.length() < rim:
			_draw_on.draw_circle(mid + q, 4.0, Color(0.45, 0.75, 1.0))
	for m in watch.story.mates:
		_draw_on.draw_circle(mid + _on_map(m.position).limit_length(rim), 5.0, Color(0.3, 1.0, 0.5))
	for g in watch.guards:
		if g.alive() and (watch.shootout or watch.instinct and watch.instinct.on) and g.position.distance_to(walk.at) < _far:
			_draw_on.draw_circle(mid + _on_map(g.position).limit_length(rim), 5.0, Color(1.0, 0.16, 0.1))
	for e: Array in _icons():
		var q := _on_map(e[0])
		if q.length() < rim or e[2]:
			_icon(_draw_on, mid + q.limit_length(rim), e[1], 1.0)
	if target != Vector3.INF:
		D29Pin.draw(_draw_on, _font, target, walk.at, Rect2(_round.position, _round.size).grow(30))
	var g := goal()
	if g != Vector3.INF:
		_diamond(_draw_on, mid + _on_map(g).limit_length(rim), 12.0)
		var cam := get_viewport().get_camera_3d()
		var p := g + Vector3.UP * 2.0
		if cam and not cam.is_position_behind(p) and not (g == target and D29Pin.allowed()):
			var s := cam.unproject_position(p)
			if Rect2(Vector2.ZERO, _draw_on.size).grow(-40).has_point(s) and not Rect2(_round.position, _round.size).grow(30).has_point(s):
				_diamond(_draw_on, s, 11.0)
				_text(_draw_on, s + Vector2(20, 8), "%d m" % roundi(g.distance_to(walk.at)), 22, Color.WHITE)
	_draw_on.draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -15), mid + Vector2(10, 11), mid + Vector2(0, 5), mid + Vector2(-10, 11)]), Color.WHITE)
	var foot := _round.position + Vector2(0, _round.size.y + 34 + _down())
	var task := quests.line()
	_text(_draw_on, foot, task if task != "" else _s("free") % quests.open_().size() if not quests.open_().is_empty() else str(D36Finale.t_("line")) if finale and finale.open else _s("all"), 27, GOLD)
	_text(_draw_on, foot + Vector2(0, 34), _s("tokens") % D22Tokens.total(), 25, Color(1, 0.93, 0.7))
	if walk.health < 0.995:
		var r := Rect2(foot + Vector2(200, 52), Vector2(230, 20))
		_draw_on.draw_rect(r.grow(3), Color(0, 0, 0, 0.6))
		_draw_on.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(walk.health, 0.0, 1.0), r.size.y)), Color(0.85, 0.16, 0.12) if walk.health < 0.35 else Color(0.85, 0.7, 0.25) if walk.health < 0.7 else Color(0.3, 0.8, 0.4))


## Draft 35: the texts under the map make room for the button of the SUPER CAR ([d35_icons] texts_down).
func _down() -> float:
	return D35Icon.f("texts_down") if watch.garage and watch.garage.super_ and watch.garage.super_.has and D35Icon.rings(walk) else 0.0


## The part of a line inside the round.
static func _clip(a: Vector2, b: Vector2, r: float) -> Array:
	var d := b - a
	var l := d.length_squared()
	if l < 0.01:
		return []
	var m := a.dot(d) / l
	var k := m * m - (a.length_squared() - r * r) / l
	if k <= 0.0:
		return []
	var from := maxf(-m - sqrt(k), 0.0)
	var to := minf(-m + sqrt(k), 1.0)
	return [a + d * from, a + d * to] if from < to else []


func _text(on: Control, p: Vector2, s: String, size_: int, c: Color) -> void:
	on.draw_string_outline(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 8, Color.BLACK)
	on.draw_string(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, c)


func _diamond(on: Control, p: Vector2, r: float) -> void:
	on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 3), p + Vector2(r + 3, 0), p + Vector2(0, r + 3), p + Vector2(-r - 3, 0)]), Color.BLACK)
	on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), GOLD)


func _icon(on: Control, p: Vector2, kind: String, k: float) -> void:
	on.draw_circle(p, 12.0 * k, Color(0.02, 0.02, 0.03, 0.9))
	match kind:
		"shop":
			on.draw_rect(Rect2(p - Vector2(8, 2.6) * k, Vector2(16, 5.2) * k), Color(0.2, 1.0, 0.45))
			on.draw_rect(Rect2(p - Vector2(2.6, 8) * k, Vector2(5.2, 16) * k), Color(0.2, 1.0, 0.45))
		"jet":
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -10) * k, p + Vector2(4, -4) * k, p + Vector2(4, 5) * k, p + Vector2(-4, 5) * k, p + Vector2(-4, -4) * k]), Color(0.35, 0.88, 1.0))
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 6) * k, p + Vector2(3, 6) * k, p + Vector2(0, 11) * k]), Color(1.0, 0.5, 0.1))
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(4, 0) * k, p + Vector2(8, 6) * k, p + Vector2(4, 5) * k]), Color(0.35, 0.88, 1.0))
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(-4, 0) * k, p + Vector2(-8, 6) * k, p + Vector2(-4, 5) * k]), Color(0.35, 0.88, 1.0))
		"dress":   # a hanger
			var c := Color(0.86, 0.5, 1.0)
			on.draw_arc(p + Vector2(0, -6) * k, 2.6 * k, -PI, PI * 0.5, 8, c, 1.8 * k)
			on.draw_polyline(PackedVector2Array([p + Vector2(0, -3.4) * k, p + Vector2(0, -1) * k, p + Vector2(9, 5.5) * k, p + Vector2(-9, 5.5) * k, p + Vector2(0, -1) * k]), c, 2.2 * k)
		"rebel":
			on.draw_circle(p, 9.0 * k, Color(0.25, 0.75, 1.0))
			on.draw_string(_font, p + Vector2(-5, 7) * k, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(20 * k), Color.BLACK)
		"mafia", "port":
			on.draw_circle(p, 9.0 * k, Color(0.9, 0.12, 0.08))
			on.draw_circle(p - Vector2(3.4, 1) * k, 2.2 * k, Color.BLACK)
			on.draw_circle(p + Vector2(3.4, -1) * k, 2.2 * k, Color.BLACK)
			on.draw_rect(Rect2(p + Vector2(-3, 4) * k, Vector2(6, 2) * k), Color.BLACK)
		"box":
			on.draw_rect(Rect2(p - Vector2(8, 5) * k, Vector2(16, 11) * k), GOLD)
			on.draw_line(p + Vector2(-8, -1) * k, p + Vector2(8, -1) * k, Color(0.4, 0.25, 0.05), 2.0 * k)
		"red":     # Draft 28: a big one in a hideout
			on.draw_rect(Rect2(p - Vector2(10, 6) * k, Vector2(20, 14) * k), Color(0.95, 0.08, 0.05))
			on.draw_line(p + Vector2(-10, -1) * k, p + Vector2(10, -1) * k, GOLD, 2.4 * k)
		"finale":     # Draft 36: a star
			var star := PackedVector2Array()
			for i in 10:
				star.append(p + Vector2(0, -14.0 if i % 2 == 0 else -6.0).rotated(i * PI / 5) * k)
			on.draw_colored_polygon(star, GOLD)
		"home":
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -9) * k, p + Vector2(9, 0) * k, p + Vector2(6, 0) * k, p + Vector2(6, 8) * k, p + Vector2(-6, 8) * k, p + Vector2(-6, 0) * k, p + Vector2(-9, 0) * k]), Color(0.9, 0.9, 0.95))


# --- the big map -------------------------------------------------------------------------------------------------------------------

func _make_big() -> void:
	_big = Control.new()
	_big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_big.process_mode = Node.PROCESS_MODE_ALWAYS
	_big.visible = false
	add_child(_big)
	var back := ColorRect.new()
	back.color = Color(0.01, 0.02, 0.03, 0.93)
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


func open(yes: bool) -> void:
	if yes and (hidden or watch.story.talking or shops.is_open() or robotics and robotics.is_open() or cosmetics and cosmetics.is_open() or walk.busy and garage.driving == null and not (watch.jet and watch.jet.state == D24Jet.State.AIR)):
		return
	if yes:
		zoom.reset()
	_big.visible = yes
	get_tree().paused = yes
	_big_draw.queue_redraw()


func is_open() -> bool:
	return _big != null and _big.visible


func _frame() -> Rect2:
	var s := _big_draw.size
	var k := minf((s.x - 560.0) / ALL.size.x, (s.y - 120.0) / ALL.size.y)
	return zoom.view() * Rect2(Vector2(420.0 + (s.x - 560.0 - ALL.size.x * k) / 2, (s.y - ALL.size.y * k) / 2), ALL.size * k)


func _tap(p: Vector2) -> void:
	var r := _frame()
	if not r.has_point(p):
		return
	var q := (p - r.position) / r.size * ALL.size + ALL.position
	var v := Vector3(q.x, 0, q.y)
	target = Vector3.INF if target != Vector3.INF and target.distance_to(v) < 9.0 / zoom.z else v
	for e: Array in _icons():
		if Vector2(e[0].x - v.x, e[0].z - v.z).length() < 9.0 / zoom.z:
			target = e[0]
	line_ = D24Plan.way(walk.at, goal()) if goal() != Vector3.INF else PackedVector3Array()
	AudioCues.play("choice_tick", 1.2)
	_big_draw.queue_redraw()


func _draw_big() -> void:
	var r := _frame()
	_big_draw.draw_texture_rect(_plan, r, false)
	_big_draw.draw_rect(r, Color(0.75, 0.66, 0.42), false, 4.0)
	var on := func(p: Vector3) -> Vector2:
		return r.position + (Vector2(p.x, p.z) - ALL.position) / ALL.size * r.size
	for i in range(1, line_.size()):
		_big_draw.draw_line(on.call(line_[i - 1]), on.call(line_[i]), GOLD, 7.0, true)
	for c in garage.cars:
		_big_draw.draw_circle(on.call(c.position), 5.0, Color(0.45, 0.75, 1.0))
	for e: Array in _icons():
		_icon(_big_draw, on.call(e[0]), e[1], 1.4)
	if goal() != Vector3.INF:
		_diamond(_big_draw, on.call(goal()), 14.0)
	var me: Vector2 = on.call(walk.at)
	var pts := PackedVector2Array()
	for v: Vector2 in [Vector2(0, -19), Vector2(13, 14), Vector2(0, 6), Vector2(-13, 14)]:
		pts.append(me + v.rotated(-walk.yaw))
	_big_draw.draw_colored_polygon(pts, Color.WHITE)
	_big_draw.draw_rect(Rect2(0, 0, 410, _big_draw.size.y), Color(0.01, 0.02, 0.03, 0.88))      # (the map may lie under the words)
	var y := 120.0
	_text(_big_draw, Vector2(40, 70), _s("title"), 40, GOLD)
	for e: Array in [["home", 0], ["rebel", 1], ["mafia", 2], ["shop", 3], ["box", 4]]:
		_icon(_big_draw, Vector2(60, y), e[0], 1.4)
		_text(_big_draw, Vector2(92, y + 9), str((Config.value("d24_map", "words") as Array)[e[1]]), 25, Color.WHITE)
		y += 52.0
	if robotics:
		_icon(_big_draw, Vector2(60, y), "jet", 1.4)
		_text(_big_draw, Vector2(92, y + 9), _s("word_jet"), 25, Color.WHITE)
		y += 52.0
	if cosmetics:
		_icon(_big_draw, Vector2(60, y), "dress", 1.4)
		_text(_big_draw, Vector2(92, y + 9), D27Cosmetics._s("sign"), 25, Color.WHITE)
		y += 52.0
	if finale and finale.open:
		_icon(_big_draw, Vector2(60, y), "finale", 1.4)
		_text(_big_draw, Vector2(92, y + 9), str(D36Finale.t_("title")), 25, Color.WHITE)
		y += 52.0
	_big_draw.draw_circle(Vector2(60, y), 7.0, Color(0.45, 0.75, 1.0))
	_text(_big_draw, Vector2(92, y + 9), str((Config.value("d24_map", "words") as Array)[5]), 25, Color.WHITE)
	y += 80.0
	for s: String in [_s("left_boxes") % [treasure.left(), treasure.boxes.size()], _s("left_rebels") % [quests.rebels.size() - quests.open_().size(), quests.rebels.size()], _s("tokens") % D22Tokens.total(), _s("tap")]:
		_big_draw.draw_multiline_string(_font, Vector2(40, y), s, HORIZONTAL_ALIGNMENT_LEFT, 360, 25, 3, Color(1, 0.93, 0.7))
		y += 46.0


## (also while the game waits)
func _input(event: InputEvent) -> void:
	if walk == null or walk.ui == null or not walk.keyboard or not event is InputEventKey or not event.pressed or event.is_echo():
		return
	var k := (event as InputEventKey).physical_keycode
	if k == KEY_N and (is_open() or not get_tree().paused):
		open(not is_open())
	elif k == KEY_U and not get_tree().paused:
		heal()


func _exit_tree() -> void:
	if is_open():
		get_tree().paused = false
