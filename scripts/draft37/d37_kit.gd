class_name D37Kit
extends RefCounted
## The buildings upgrade: a block of the island with the kit of house pieces (blender_buildings/kit37.py -> assets/models/kit37.res). The solid
## things, ways, lamps and hiding places stay those of D24Island; only what one sees is drawn here: walls with real openings (_side), a room
## behind every window (D36Walls.pane), and the pieces, equal ones of a block together (MultiMesh, nearer than near / far). Material:
## shaders/d37_house. New solid things: the little house of the stairs and stumps on corner roofs. Numbers: [d37_kit]; blocks = which ones.
##   D24Island._block: kit = D37Kit.start(self, i) ... body, opening, rim, put ... kit.finish()

const H := D24Plan.H
const WHITE := Color(0.6, 0.58, 0.52, D24Boxes.PLASTER)
const SHOP_DEEP := 0.55
const PANE_SIZE := Vector2(1.0, 1.3)
const BIG := ["hutdoor", "hutwindow", "shrine", "shala", "capital", "stairroom", "steproom", "tank", "cornice", "eave", "eave_wide", "balcony", "quoin", "plinth", "band", "door", "window", "roller", "awning", "canopy", "board", "antenna", "wallcap", "stump", "shutters", "shutters_half", "shade", "container", "barrier", "sawroof", "pier", "brace", "vent", "fence"]
const SHADOWS := ["stairroom", "steproom", "tank", "eave", "balcony", "awning", "canopy", "container", "barrier", "sawroof"]
const HIGH_ONLY := ["lattice", "meters", "posters", "bricks", "pots", "grille"]

static var _pieces := {}

var isle: D24Island
var number := 0
var _rng := RandomNumberGenerator.new()
var _houses: Array = []      # [rect, y, paint, level, doors and windows, road sides]
var _set := {}               # piece -> [[Transform3D, Color]]
var ever := false            # the big pieces are seen from everywhere (the port)
var _rims: Array = []        # where a low wall stands at the edge of a roof
var _paints: Array
var _doors: Array
var plain_top := false        # nothing new on the roofs (guards walk there, or the rebels live there)
var _signs: Array = []       # where D24Shops puts its board: no window there


static func on() -> bool:
	return Config.has_value("d37_kit", "enabled") and bool(Config.value("d37_kit", "enabled")) and D27Place.on() and ResourceLoader.exists("res://assets/models/kit37.res")


static func start(island: D24Island, i: int) -> D37Kit:
	if island is D36Port or not on() or not i in (Config.value("d37_kit", "blocks") as Array):
		return null
	var k := D37Kit.new()
	k.isle = island
	k.number = i
	k._rng.seed = 370 + i
	k._paints = Config.value("d37_kit", "walls")
	k._doors = Config.value("d37_kit", "doors")
	if i < 24 and i in (Config.value("d24_shops", "blocks") as Array) and D24Plan.kind(i) != "market":
		k._signs.append(island._sides(D24Plan.plot(i, 1, 2))[2][0])
	return k


static func piece(name_: String) -> Mesh:
	if _pieces.is_empty():
		var all: MeshLibrary = load("res://assets/models/kit37.res")
		for id in all.get_item_list():
			_pieces[all.get_item_name(id)] = all.get_item_mesh(id)
	return _pieces[name_]


static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	D27Place.dress(m, "d24_town")
	m.shader = load("res://shaders/d37_house.gdshader")
	return m


## Letters on a wall; big: 1 = as on the board of a shop.
static func words(island: D24Island, at: Vector3, out: Vector3, text: String, big: float, c: Color, far := 0.0) -> void:
	if not island is D36Port:
		D37Near.of(island).letters.append({"at": at, "out": out, "text": text, "size": big, "color": c})
		return
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = 0.0048 * big
	l.outline_size = 0
	l.shaded = true
	l.modulate = c
	l.visibility_range_end = far
	l.position = at
	l.basis = Basis(Vector3.UP.cross(out), Vector3.UP, out)
	island.add_child(l)


static func two(key: String) -> float:
	return float((Config.value("d37_kit", key) as Array)[0 if D19Detail.low() else 1])


## A piece at the wall: `at` its foot, `out` of the wall, `wide` = how much longer, `tint` its paint.
func put(name_: String, at: Vector3, out: Vector3, tint := Color.WHITE, wide := 1.0, tall := 1.0) -> void:
	if not _set.has(name_):
		_set[name_] = []
	_set[name_].append([Transform3D(Basis(Vector3.UP.cross(out) * wide, Vector3.UP * tall, out), at), tint])


# --- what D24Island tells while it builds ---------------------------------------------------------------------------------------------------------

func body(p: Rect2, y: float, col: String, level: int) -> void:
	var c: Color = _paints[_rng.randi() % _paints.size()]
	c.a = D24Boxes.PLASTER
	if col == "brick" or col == "block":
		c = isle._all_paints[col]
	elif y > 0.0 and _rng.randf() < 0.7 and not _houses.is_empty():
		c = _houses[-1][2]
	_houses.append([p, y, c, level, [], []])


func opening(kind: String, at: Vector3, out: Vector3, lit: bool, road: bool) -> void:
	if _signs.any(func(s: Vector3) -> bool: return s.distance_to(at) < 2.9):
		return
	_houses[-1][4].append({"kind": kind, "at": at, "out": out, "lit": lit, "road": road})


## A belt of pieces round a rect at the height y (cornices, caps).
func belt(name_: String, p: Rect2, y: float, tall := 1.0) -> void:
	for e: Array in isle._sides(p):
		var n := maxi(1, roundi(e[2] * 2))
		for k in n:
			put(name_, e[0] + Vector3.UP * y + Vector3.UP.cross(e[1]) * ((k + 0.5) * e[2] * 2 / n - e[2]), e[1], Color.WHITE, e[2] * 2 / n, tall)


## A hut of tin or wood (its walls and roof are boxes of D24Island): a door, a window, sometimes a pipe, pots, a cooler, a dish.
func hut(q: Rect2, h: float, front: int) -> void:
	var sides := isle._sides(q)
	for k in 4:
		var m: Vector3 = sides[k][0]
		var out: Vector3 = sides[k][1]
		var x := Vector3.UP.cross(out)
		var half: float = sides[k][2]
		var paint := _doors[_rng.randi() % _doors.size()] as Color
		if k == front:
			put("hutdoor", m - x * minf(0.5, half - 0.9), out, paint)
			if half > 1.7:
				_hut_window(m + x * (half - 0.75) + Vector3.UP * 0.95, out, _rng.randf() < 0.4)
		elif half > 1.0 and _rng.randf() < 0.45:
			_hut_window(m + Vector3.UP * 0.95, out, _rng.randf() < 0.3)
		elif _rng.randf() < 0.3:
			put(["bricks", "pots"][_rng.randi() % 2], m + out * 0.24, out)
	if _rng.randf() < 0.35:
		put("dish" if _rng.randf() < 0.5 else "antenna", isle._c3(q.position + Vector2(0.45, 0.45), h), Vector3.BACK, Color.WHITE, 0.8, 0.8)


func _hut_window(at: Vector3, out: Vector3, lit: bool) -> void:
	D36Walls.pane(isle._out, at + out * 0.015, out, Vector2(0.7, 0.7), D36Walls.PANE, _rng.randf_range(0.02, 0.48) if lit else _rng.randf_range(0.52, 0.98))
	put("hutwindow", at, out)


func rim(m: Vector3, out: Vector3, half: float) -> void:
	_rims.append(m + out + Vector3.UP * H)
	var n := maxi(1, roundi(half * 2))
	var x := Vector3.UP.cross(out)
	for k in n:
		put("wallcap", m + Vector3.UP * H + x * ((k + 0.5) * half * 2 / n - half), out, Color.WHITE, half * 2 / n)


# --- building it ------------------------------------------------------------------------------------------------------------------------------------

func finish() -> void:
	for h: Array in _houses:
		_house(h)
	_show()


func _house(h: Array) -> void:
	var p: Rect2 = h[0]
	var y: float = h[1]
	var c: Color = h[2]
	var ground := y == 0.0
	var paint := _doors[_rng.randi() % _doors.size()] as Color
	var fine := c.a == D24Boxes.PLASTER and _rng.randf() < 0.6      # with stones at its edges
	var foot := Color(c.r * 0.52, c.g * 0.5, c.b * 0.5, c.a) if _rng.randf() < 0.55 else c      # the lower part in a darker paint
	var tiled := _rng.randf() < 0.6
	var closed := _rng.randf() < 0.5
	var bare: bool = absf(p.get_center().x - D24Plan.block(number).get_center().x) < 2.0 or absf(p.get_center().y - D24Plan.block(number).get_center().y) < 2.0
	for e: Array in isle._sides(p):
		var m: Vector3 = e[0] + Vector3.UP * y
		var out: Vector3 = e[1]
		var half: float = e[2]
		var x := Vector3.UP.cross(out)
		var mine: Array = (h[4] as Array).filter(func(o: Dictionary) -> bool: return (o["out"] as Vector3).dot(out) > 0.9)
		var road := _at_road(m, out)
		if road and ground and not plain_top:
			_shop(mine)
		var holes: Array = []
		for o: Dictionary in mine:
			if o["kind"] == "open":      # (a shop: a deep recess; D24Island puts the goods in)
				holes.append({"x": ((o["at"] as Vector3) - m).dot(x), "w": 2.3, "y": 0.0, "h": 2.2, "deep": SHOP_DEEP})
				_dress(o, o["at"], out, road, ground, tiled, closed, paint)
				continue
			var s: Vector2 = {"door": Vector2(1.0, 2.1), "roller": Vector2(2.1, 2.4), "window": PANE_SIZE}[o["kind"]]
			var at: Vector3 = o["at"]
			var low := 1.3 if o["kind"] == "window" else 0.0
			holes.append({"x": (at - m).dot(x), "w": s.x, "y": low, "h": s.y, "deep": 0.2 if o["kind"] == "window" else 0.16})
			_dress(o, at + Vector3.UP * low, out, road, ground, tiled, closed, paint)
		if ground and foot != c:
			_side(m, out, half, 0.0, 1.15, holes, foot)
			_side(m, out, half, 1.15, H - 0.14, holes, c)
		else:
			_side(m, out, half, 0.0, H - 0.14, holes, c)
		var n := maxi(1, roundi(half * 2))
		for k in n:
			var at := x * ((k + 0.5) * half * 2 / n - half)
			put("cornice", m + at + Vector3.UP * H, out, Color.WHITE, half * 2 / n)
			if ground and not mine.any(func(o: Dictionary) -> bool: return o["kind"] != "window" and absf((m + at - o["at"]).dot(x)) < (1.25 if o["kind"] == "door" else 1.65)):
				put("plinth", m + at, out, Color.WHITE, half * 2 / n)
		# Between the openings: pipe, cooler, meters, vents, posters.
		var free: Array = []
		var u := -half + 0.45
		while u < half - 0.4:
			if holes.all(func(o: Dictionary) -> bool: return absf(float(o["x"]) - u) > float(o["w"]) / 2 + 0.62):
				free.append(u)
			u += 0.5
		if ground and not free.is_empty() and _rng.randf() < 0.75:
			put("pipe", m + x * float(free[-1]), out)
			free.pop_back()
		for thing: String in ["meters", "posters", "lattice", "bricks", "pots"]:
			if free.is_empty() or not ground or _rng.randf() > (0.5 if road else 0.22):
				continue
			var w: float = free.pop_at(_rng.randi() % free.size())
			free = free.filter(func(q: float) -> bool: return absf(q - w) > 0.95)
			put(thing, m + x * w + (out * 0.22 if thing in ["bricks", "pots"] else Vector3.UP * {"meters": 1.35, "posters": 1.2, "lattice": 3.05}[thing]), out)
	if fine:
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			var d := Vector3([Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][[0, 1, 2, 3][int(q.x + q.y * 2) if q.y == 0 else (2 if q.x > 0 else 3)]])
			put("quoin", isle._c3(p.position + p.size * q, y), d)
	if number == D24Plan.SAFE and p.is_equal_approx(D24Plan.plot(number, 0, 2)):      # (the rebels live there)
		bare = true
	if not bare and not plain_top and not (ground and _houses.any(func(o: Array) -> bool: return o[1] > 0.0 and p.intersects(o[0]))):
		_on_top(p, y + H, c)


func _at_road(m: Vector3, out: Vector3) -> bool:
	return not D24Plan.block(number).has_point(Vector2(m.x + out.x * 0.5, m.z + out.z * 0.5))


## One or two of the windows to the road become a shop with its shutter down.
func _shop(mine: Array) -> void:
	for k in mine.size():
		var o: Dictionary = mine[k]
		if o["kind"] != "window" or _rng.randf() > Config.value("d37_kit", "shops"):
			continue
		var at: Vector3 = o["at"]
		if mine.any(func(q: Dictionary) -> bool: return q != o and (q["at"] as Vector3).distance_to(at) < (1.75 if q["kind"] == "window" else 2.0)):
			continue
		o["kind"] = "roller"
		return


func _dress(o: Dictionary, at: Vector3, out: Vector3, road: bool, ground: bool, tiled: bool, closed: bool, paint: Color) -> void:
	match o["kind"]:
		"door":
			put("door", at, out, paint)
			if o.has("awning"):      # (its place for parkour is that of D24Island)
				put("eave" if tiled else "awning", at + Vector3.UP * (2.5 if tiled else 2.46), out, Color.WHITE, 1.0 if tiled else 0.9)
		"roller", "open":
			var c := _doors[_rng.randi() % _doors.size()] as Color
			if o["kind"] == "roller":
				put("roller", at, out, c)
			put("canopy" if _rng.randf() < 0.5 else "awning", at + Vector3.UP * 2.5, out, _doors[_rng.randi() % _doors.size()])
			put("board", at + Vector3.UP * 3.0, out, Color(c.r * 0.7, c.g * 0.7, c.b * 0.7), 0.95, 0.9)
			_word(at + Vector3.UP * 3.28 + out * 0.11, out)
			isle.juts.append({"p": at, "out": out, "half": 1.35, "low": 0.0, "high": 3.7, "deep": 1.12, "step": true})
		"window":
			var seed_ := _rng.randf_range(0.02, 0.48) if o["lit"] else _rng.randf_range(0.52, 0.98)
			D36Walls.pane(isle._out, at - out * 0.21, out, PANE_SIZE, D36Walls.PANE, seed_)
			put("window", at, out)
			if not ground and road and _rng.randf() < 0.55:
				var foot := at - Vector3.UP * 1.3
				if not (_set.get("balcony", []) as Array).any(func(b: Array) -> bool: return (b[0] as Transform3D).origin.distance_to(foot) < 3.0):
					put("balcony", foot + Vector3.UP * 0.12, out)
					isle._at("", foot + out * 0.475 - Vector3.UP * 0.05, out, 0.95, 2.4, 1.1, "", true)
					isle.juts.append({"p": foot * Vector3(1, 0, 1), "out": out, "half": 1.25, "low": 0.0, "high": 5.6, "deep": 0.95, "step": false})
			if _rng.randf() < (0.62 if road or not ground else 0.12) and not closed:
				put("shutters" if _rng.randf() < 0.7 else "shutters_half", at, out, paint)
			elif ground:
				put("grille", at, out)
			if not ground or road and _rng.randf() < 0.3:
				put("eave" if tiled else "shade", at + Vector3.UP * (1.72 if tiled else 1.6), out)
				if ground:
					isle.juts.append({"p": at - Vector3.UP * 1.3, "out": out, "half": 0.95, "low": 2.6, "high": 3.4, "deep": 0.72, "step": true})
			elif _rng.randf() < 0.18:
				put("cooler", at + Vector3.UP * 1.72, out)
		"lamp":
			put("lamp", at, out)


func _word(at: Vector3, out: Vector3, list: Array = Config.value("d37_kit", "boards")) -> void:
	words(isle, at, out, list[_rng.randi() % list.size()], 1.0, Color(0.9, 0.86, 0.72), two("near"))


## On the roof of a corner house (the parkour goes over the others): a low wall at the road, a tank, the little house of the stairs, stumps with
## iron, an antenna or a dish. All of it solid, none where a token box or a tank stands.
func _on_top(p: Rect2, y: float, c0: Color) -> void:
	var high := y > H + 0.1
	for e: Array in isle._sides(p):
		var m: Vector3 = e[0] + Vector3.UP * y
		var out: Vector3 = e[1]
		if _at_road(m, out) and not _rims.any(func(r: Vector3) -> bool: return r.distance_to(m + out) < 0.1):
			isle._at("", m - out * 0.09, out, 0.18, e[2] * 2, 0.42, "")
			_side(m, out, e[2], 0.0, 0.42, [], c0)
			_side(m - out * 0.18, -out, e[2], 0.0, 0.42, [], c0)
			rim(m - Vector3.UP * H, out, e[2])
	var mid := D24Plan.block(number).get_center()
	var c := p.get_center()
	var to := Vector2(signf(mid.x - c.x), signf(mid.y - c.y))
	var tanks: Array = (_set.get("tank", []) as Array).map(func(t: Array) -> Vector3: return (t[0] as Transform3D).origin)
	var clear := func(at: Vector3, far: float) -> bool: return not (isle.hides + tanks).any(func(s: Vector3) -> bool: return s.distance_to(at) < far)
	if not high:
		for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)]:
			var at := isle._c3(c + to * q * (p.size / 2 - Vector2(1.7, 1.7)), y)
			if not clear.call(at, 2.3):
				continue
			var out := Vector3(0, 0, -to.y * q.y)
			put("stairroom", at, out, _paints[_rng.randi() % _paints.size()])
			isle._box("", at - Vector3(1.1, 0, 1.0), at + Vector3(1.1, 2.95, 1.0), "")
			tanks.append(at)
			break
	if tanks.is_empty() or high:
		var at := isle._c3(c + to * Vector2(-1, -1) * (p.size / 2 - Vector2(1.3, 1.3)), y)
		if clear.call(at, 1.7):
			put("tank", at, Vector3(to.x, 0, 0))
			isle._box("", at - Vector3(0.62, 0, 0.62), at + Vector3(0.62, 1.74, 0.62), "")
			tanks.append(at)
	for q: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1)]:
		var at := isle._c3(c + to * q * (p.size / 2 - Vector2(0.38, 0.38)), y)
		if clear.call(at, 1.1) and _rng.randf() < 0.75:
			put("stump", at, Vector3.BACK)
			isle._box("", at - Vector3(0.14, 0, 0.14), at + Vector3(0.14, 0.75, 0.14), "")
	var edge := isle._c3(c + to * Vector2(-1, 0.25) * (p.size / 2 - Vector2(0.6, 0.6)), y)
	if clear.call(edge, 1.0):
		put("antenna" if _rng.randf() < 0.6 else "dish", edge, Vector3(to.x, 0, 0))


## A wall from y0 to y1 with its openings (their sides, but not what is behind them).
func _side(m: Vector3, out: Vector3, half: float, y0: float, y1: float, holes: Array, c: Color) -> void:
	var x := Vector3.UP.cross(out)
	var at := func(u: float, v: float, back := 0.0) -> Vector3: return m + x * u + Vector3.UP * v - out * back
	var list := holes.filter(func(o: Dictionary) -> bool: return o["y"] < y1 - 0.01 and o["y"] + o["h"] > y0 + 0.01)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["x"] < b["x"])
	var u := -half
	for o: Dictionary in list:
		var a: float = maxf(o["x"] - o["w"] / 2, u)
		var b: float = minf(o["x"] + o["w"] / 2, half)
		var low := maxf(o["y"], y0)
		var top := minf(o["y"] + o["h"], y1)
		var deep: float = o["deep"]
		_quad(at.call(u, y0), x * (a - u), Vector3.UP * (y1 - y0), c)
		_quad(at.call(a, y0), x * (b - a), Vector3.UP * (low - y0), c)
		_quad(at.call(a, top), x * (b - a), Vector3.UP * (y1 - top), c)
		_quad(at.call(a, low, deep), Vector3.UP * (top - low), out * deep, WHITE)
		_quad(at.call(b, low, deep), out * deep, Vector3.UP * (top - low), WHITE)
		if low > y0 or o["y"] >= y0:
			_quad(at.call(a, low, deep), out * deep, x * (b - a), WHITE)
		if top < y1:
			_quad(at.call(a, top, deep), x * (b - a), out * deep, WHITE)
		u = b
	_quad(at.call(u, y0), x * (half - u), Vector3.UP * (y1 - y0), c)


func _quad(p: Vector3, u: Vector3, v: Vector3, c: Color) -> void:
	if u.length() > 0.005 and v.length() > 0.005:
		isle._out._face(p, p + u, p + u + v, p + v, u.cross(v).normalized(), c)


## The port: equal pieces together. The island: every part of the block goes to D37Near. On LOW without the finest things.
func _show() -> void:
	var low := D19Detail.low()
	var tris := 0
	var parts := int(two("parts"))
	var mid := Vector3.ZERO if ever or number > 24 else D24Plan.GATE + Vector3(4, 0, 16) if number == 24 else isle._c3(D24Plan.block(number).get_center())      # (24: the port, 25: the beach)
	var chunks := {}
	for name_: String in _set:
		if low and name_ in HIGH_ONLY:
			continue
		var list: Array = _set[name_]
		tris += list.size() * piece(name_).get_faces().size() / 3
		if ever:
			_many(name_, list, 0.0, 0.0 if name_ in BIG else two("near"))
			continue
		for e: Array in list:
			var at: Vector3 = (e[0] as Transform3D).origin
			var g := floori(at.x / 40) * 100 + floori(at.z / 40) if number > 24 else (int(at.x > mid.x) if parts > 1 else 0) + (2 * int(at.z > mid.z) if parts > 2 else 0)
			if not chunks.has(g):
				chunks[g] = {}
			if not (chunks[g] as Dictionary).has(name_):
				chunks[g][name_] = []
			chunks[g][name_].append(e)
	for g: int in chunks:
		D37Near.of(isle).add(chunks[g], "kit%02d_%d" % [number, g])
	print("[D37Kit] block %d: %d houses, %d kinds of pieces, %d triangles when near (d37_kit.gd; [d37_kit])" % [number, _houses.size(), _set.size(), tris])


func _many(name_: String, list: Array, from: float, to: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = piece(name_)
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i][0])
		var c: Color = list[i][1]
		c.a = fmod(i * 0.37, 1.0)
		mm.set_instance_custom_data(i, c)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.name = "kit%02d_%s" % [number, name_]
	n.material_override = isle._block_mat
	n.layers = 1 | 4
	n.visibility_range_begin = from
	n.visibility_range_end = to
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if name_ in SHADOWS else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	isle.add_child(n)
