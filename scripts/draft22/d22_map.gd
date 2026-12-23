class_name D22Map
extends Control
## Draft 22: the round mini map in the corner (one flat picture per level made from the plan, no
## second camera), the golden line of D22Guide, the mark of the goal on the screen, moon or sun.
## Numbers: [d22_map].

const DOTS := 4  # pixels of the picture per metre
const GOLD := Color(1.0, 0.8, 0.25)
const GREEN := Color(0.25, 1.0, 0.4)

var walk: D22Walk
var guide: D22Guide
var watch: D22Watch  # the guards, once there are any

var _round: ColorRect
var _mat := ShaderMaterial.new()
var _plans: Array[ImageTexture] = []
var _level := -1
var _font: Font


static func _m(key: String) -> float:
	return float(Config.value("d22_map", key))


func begin(w: D22Walk, g: D22Guide) -> void:
	walk = w
	guide = g
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()
	for l in 3:
		_plans.append(ImageTexture.create_from_image(_picture(l)))
	_mat.shader = load("res://shaders/d22_map.gdshader")
	_mat.set_shader_parameter("span", Vector2.ONE * _m("radius") / D22Plan.AREA.size)
	_mat.set_shader_parameter("alpha", _m("alpha"))
	_round = ColorRect.new()
	_round.material = _mat
	_round.show_behind_parent = true
	_round.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_round.size = Vector2.ONE * _m("size")
	_round.position = Vector2(40, 40)
	add_child(_round)


func _picture(l: int) -> Image:
	var a := D22Plan.AREA
	var img := Image.create_empty(int(a.size.x) * DOTS, int(a.size.y) * DOTS, false, Image.FORMAT_RGB8)
	img.fill(Color(0.05, 0.06, 0.08))
	var paint := func(r: Rect2, c: Color) -> void:
		var p := Vector2i(((r.position - a.position) * DOTS).round())
		var e := Vector2i(((r.end - a.position) * DOTS).round())
		img.fill_rect(Rect2i(p, (e - p).max(Vector2i.ONE * 2)), c)
	var d: Dictionary = walk.palace.drawn[l]
	var first := l == 0
	for r: Rect2 in d["floors"]:
		paint.call(r, Color(0.13, 0.15, 0.15) if first else Color(0.27, 0.27, 0.3))
		first = false
	if l == 2 and walk.palace.lake:
		var h := D22Lake.HOLE
		for x in int(h.size.x * DOTS):
			for y in int(h.size.y * DOTS):
				var p := h.position + Vector2(x, y) / DOTS
				if D22Lake.share(Vector3(p.x, 0, p.y)) < 1.0:
					img.set_pixelv(Vector2i((p - a.position) * DOTS), Color(0.12, 0.36, 0.5))
	for s: Array in d["stairs"]:
		if s[1] == "hole":
			paint.call(s[0], Color(0.05, 0.06, 0.08))
	for s: Array in d["stairs"]:
		var r: Rect2 = s[0]
		if s[1] == "up" or l > 0 and r.get_area() < 20.0:  # stairs: stripes
			for i in 7:
				paint.call(Rect2(r.position + (Vector2(r.size.x * i / 7, 0) if r.size.x > r.size.y else Vector2(0, r.size.y * i / 7)), r.size / (Vector2(14, 1) if r.size.x > r.size.y else Vector2(1, 14))), Color(0.55, 0.72, 0.85))
	for w: Array in d["walls"]:
		paint.call(w[0], Color(0.72, 0.7, 0.62) if w[1] else Color(0.42, 0.42, 0.4))
	for k: Dictionary in walk.palace.ladders:
		if roundi(k["y0"] / D22Plan.STORY) == l or roundi(k["y1"] / D22Plan.STORY) == l:
			paint.call(Rect2(k["at"].x - 0.6, k["at"].z - 0.6, 1.2, 1.2), Color(0.35, 0.85, 1.0))
	for j: Array in D22Plan.JUMPS:  # from roof to roof
		if D22Plan.HOUSES[j[0]][5] == l:
			var p: Vector3 = D22Plan.on_side(j[0], j[1], j[4])[0]
			var q: Vector3 = D22Plan.on_side(j[2], j[3], j[4])[0]
			paint.call(Rect2(minf(p.x, q.x), minf(p.z, q.z), absf(p.x - q.x), absf(p.z - q.z)).grow(0.3), Color(0.25, 0.5, 0.95))
	return img


func _process(_delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	var l := walk.level()
	if l != _level:
		_level = l
		_mat.set_shader_parameter("plan", _plans[l])
	_mat.set_shader_parameter("at", (Vector2(walk.at.x, walk.at.z) - D22Plan.AREA.position) / D22Plan.AREA.size)
	_mat.set_shader_parameter("yaw", walk.yaw)
	queue_redraw()


func _on_map(p: Vector3) -> Vector2:
	var half := _round.size.x / 2
	return Vector2(p.x - walk.at.x, p.z - walk.at.z).rotated(walk.yaw) * half / _m("radius")


func _draw() -> void:
	if walk == null or walk.ui == null:
		return
	var half := _round.size.x / 2
	var mid := _round.position + Vector2.ONE * half
	var rim := half * 0.94
	# The golden line; the part on other floors is thin.
	var last := Vector2.ZERO
	var climb := 0
	var n := guide.line.size()
	for i in range(1, n):
		var a: Array = guide.line[i]
		var p := _on_map((a[1] + guide.line[maxi(i - 2, 0)][1] + guide.line[mini(i + 2, n - 1)][1]) / 3.0)
		if climb == 0 and a[0] != _level:
			climb = signi(a[0] - _level)
		if p.length() < rim and last.length() < rim:
			var here: bool = a[0] == _level
			draw_line(mid + last, mid + p, GOLD if here else Color(GOLD, 0.45), 6.0 if here else 3.0, true)
		last = p
		if a[1].distance_to(walk.at) > _m("radius") * 1.6:
			break
	if watch and watch.pistol:
		for e: Dictionary in watch.pistol.lying:  # ammunition he has seen
			var q := _on_map(e["at"])
			if e["seen"] and q.length() < rim and absf(e["at"].y - walk.at.y) < 2.2:
				draw_circle(mid + q, 5.5, Color.BLACK)
				draw_circle(mid + q, 4.0, Color(1.0, 0.85, 0.2))
	if watch and watch.story and watch.story.stash:
		for b: Vector3 in watch.story.stash.marked():
			_box(mid + _on_map(b).limit_length(rim), 11.0)
			if b.distance_to(walk.at) < D22Stash._f("mark_near"):
				_goal(b, true)
	if watch:
		_guards(mid, rim, half)
	if guide.goal >= 0:
		var g := guide.where(guide.goal)
		var p := _on_map(g).limit_length(rim)
		_diamond(mid + p, 13.0)
		_goal(g)
		var s := "%s  %d m" % [D22Plan.GOALS[guide.goal][0], roundi(guide.metres)]
		_text(Vector2(_round.position.x, _round.position.y + _round.size.y + 34), s, 26, GOLD)
	draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -15), mid + Vector2(10, 11), mid + Vector2(0, 5), mid + Vector2(-10, 11)]), Color.WHITE)
	# Up or down next; which floor he is on; moon or sun.
	var side := _round.position + Vector2(_round.size.x + 34, 40)
	_draw_sign(side)
	_text(side + Vector2(-26, 74), str((Config.value("d22_map", "floors") as Array)[_level if _level >= 0 else 0]), 24, Color.WHITE)
	if climb != 0:
		var c := side + Vector2(0, 112)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -16 * climb), c + Vector2(15, 10 * climb), c + Vector2(-15, 10 * climb)]), GOLD)


## Red dots while Survival Instinct is on, with the way they look; pale ones where they were last.
func _guards(mid: Vector2, rim: float, half: float) -> void:
	var i := watch.instinct
	if i == null:
		return
	if i.on:
		var r := D22Instinct._f("radius") * half / _m("radius")
		if r < rim:
			draw_arc(mid, r, 0, TAU, 60, Color(1.0, 0.3, 0.2, 0.55), 2.0, true)
		for g in watch.guards:
			if not g.alive() or not i.reaches(g.position):
				continue
			var p := _on_map(g.position)
			if p.length() > rim:
				continue
			var here := absf(g.position.y - walk.at.y) < 2.2
			var c := Color(1.0, 0.16, 0.1, 1.0 if here else 0.5)
			var a := g.ahead()
			var d := Vector2(a.x, a.z).rotated(walk.yaw)
			var s := d.orthogonal() * 5.0
			draw_colored_polygon(PackedVector2Array([mid + p + d * 15.0, mid + p + s, mid + p - s]), c)
			draw_circle(mid + p, 6.0 if here else 4.5, c)
	for e: Array in i.last:
		var p := _on_map(e[0])
		if p.length() < rim:
			draw_circle(mid + p, 5.0, Color(1.0, 0.5, 0.45, 0.6 * minf(e[1], 1.0)))


func _text(p: Vector2, s: String, size_: int, c: Color) -> void:
	draw_string_outline(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 8, Color.BLACK)
	draw_string(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, c)


func _diamond(p: Vector2, r: float) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 3), p + Vector2(r + 3, 0), p + Vector2(0, r + 3), p + Vector2(-r - 3, 0)]), Color.BLACK)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), GOLD)


## A stash: a small green box.
func _box(p: Vector2, r: float) -> void:
	draw_rect(Rect2(p - Vector2(r + 3, r * 0.75 + 3), Vector2(r + 3, r * 0.75 + 3) * 2.0), Color.BLACK)
	draw_rect(Rect2(p - Vector2(r, r * 0.75), Vector2(r, r * 0.75) * 2.0), GREEN)
	draw_line(p + Vector2(-r, -1.5), p + Vector2(r, -1.5), Color(0.0, 0.25, 0.08), 2.5)


## The same place marked in the world.
func _goal(g: Vector3, stash := false) -> void:
	var cam := walk.cam
	var p := g + Vector3.UP * 2.0
	if cam.is_position_behind(p):
		return
	var s := cam.unproject_position(p)
	if Rect2(Vector2.ZERO, size).grow(-30).has_point(s) and not Rect2(_round.position, _round.size + Vector2(90, 60)).has_point(s):
		if stash:
			_box(s, 11.0)
		else:
			_diamond(s, 11.0)
		_text(s + Vector2(20, 8), "%d m" % roundi(g.distance_to(walk.at)), 22, Color.WHITE)


## A moon in the dark, a sun in the light.
func _draw_sign(at: Vector2) -> void:
	draw_circle(at, 28.0, Color(0, 0, 0, 0.5))
	if walk.light > 0.4:
		var c := Color(1.0, 0.8, 0.3)
		draw_circle(at, 10.0, c)
		for i in 8:
			var d := Vector2.from_angle(TAU * i / 8.0)
			draw_line(at + d * 14.0, at + d * 21.0, c, 3.0, true)
	else:
		draw_circle(at, 16.0, Color(0.7, 0.8, 1.0))
		draw_circle(at + Vector2(7, -5), 13.5, Color(0.07, 0.08, 0.12))
