class_name D29Sides
extends RefCounted
## Draft 29.7: what stands at the rims of the streets of Gauhati, after street pictures of the real ones (only looked at):
##   black and white kerbs, white lines at the rims, yellow-red footpaths in Uzan Bazar, iron rails with golden squares
##   street lamps (single arm; black ones with two bells beside the flyovers), poles with more cables, small banners on them
##   pan shops, tea stalls, carts with fruit, coconuts, sugarcane, small boards on posts, a hoarding now and then
## `plan` finds the places once while the city is loaded (D29City.build) and makes them solid; `draw` puts those of one square into
## the mesh of its signs (D29City._street, on another thread), so they are only there near Player 1. Words: side_signs.res
## (scripts/tools/make_gauhati_sides.gd). Numbers: [d29_sides]; enabled = false: the streets as in Draft 29.6.

const COL := {"kerb_w": Color(0.72, 0.71, 0.67, D24Boxes.ROOF), "kerb_b": Color(0.075, 0.075, 0.08, D24Boxes.ROOF), "iron": Color(0.05, 0.05, 0.055, 1.0), "gold": Color(0.78, 0.58, 0.16, 1.0), "lamp": Color(0.6, 0.62, 0.64, 1.0),
	"red_paver": Color(0.43, 0.29, 0.25, D29Look.PAVE), "yellow_paver": Color(0.6, 0.51, 0.33, D29Look.PAVE), "s_blue": Color(0.1, 0.3, 0.55, 0.7), "s_red": Color(0.6, 0.12, 0.09, 0.7), "s_green": Color(0.12, 0.38, 0.22, 0.7), "s_yellow": Color(0.86, 0.66, 0.12, 0.7),
	"tin": Color(0.52, 0.54, 0.55, 0.7), "wood": Color(0.36, 0.24, 0.15, 0.55), "bamboo": Color(0.62, 0.5, 0.28, 1.0), "tarp": Color(0.1, 0.3, 0.55, 1.0), "tarp2": Color(0.78, 0.34, 0.1, 1.0), "tarp3": Color(0.16, 0.42, 0.26, 1.0), "dark": Color(0.06, 0.06, 0.07, 1.0),
	"glass_box": Color(0.5, 0.6, 0.6, 1.0), "leaf": Color(0.2, 0.42, 0.12, 1.0), "orange": Color(0.88, 0.42, 0.06, 1.0), "banana": Color(0.88, 0.7, 0.14, 1.0), "apple": Color(0.62, 0.1, 0.09, 1.0), "coco": Color(0.26, 0.46, 0.14, 1.0), "cane": Color(0.5, 0.55, 0.24, 1.0),
	"white": Color(0.86, 0.85, 0.8, 1.0), "steel": Color(0.6, 0.62, 0.64, 1.0), "drum": Color(0.08, 0.26, 0.52, 1.0), "stool": Color(0.7, 0.12, 0.1, 1.0), "concrete": Color(0.52, 0.51, 0.48, 0.25)}
const TIN := ["s_blue", "s_red", "s_green", "s_yellow"]
const TARP := ["tarp", "tarp2", "tarp3"]

var city: D29City
var items := {}             # square -> [[kind, Transform3D, number], ...]; +z = towards the road
var many := {}              # kind -> how many (tests)
var _posts := {}            # 4 m square -> PackedVector3Array: what a parked vehicle must not stand in
var _rng := RandomNumberGenerator.new()


static func on() -> bool:
	return Config.has_value("d29_sides", "enabled") and bool(Config.value("d29_sides", "enabled"))


static func n_(key: String) -> float:
	return float(Config.value("d29_sides", key))


func _add(kind: String, t: Transform3D, n := 0) -> void:
	var key := Vector2i((Vector2(t.origin.x, t.origin.z) / D29City.CELL).floor())
	if not items.has(key):
		items[key] = []
	items[key].append([kind, t, n])
	many[kind] = int(many.get(kind, 0)) + 1


func _post(p: Vector3) -> void:
	var k := Vector2i(floori(p.x / 4.0), floori(p.z / 4.0))
	if not _posts.has(k):
		_posts[k] = PackedVector3Array()
	(_posts[k] as PackedVector3Array).append(p)


## Is something of this here within `r` metres (up to 4)?
func taken(p: Vector3, r: float) -> bool:
	var k := Vector2i(floori(p.x / 4.0), floori(p.z / 4.0))
	for x in range(-1, 2):
		for z in range(-1, 2):
			for q: Vector3 in _posts.get(k + Vector2i(x, z), PackedVector3Array()):
				if Vector2(q.x - p.x, q.z - p.z).length() < r:
					return true
	return false


## Free of the places made by hand: temples, gates, the doors of the mall ...
func _lonely(p: Vector3) -> bool:
	for s: Vector3 in _spots:
		if Vector2(s.x - p.x, s.z - p.z).length() < 10.0:
			return false
	for q: Array in city.places.parked:
		if (q[0] as Vector3).distance_to(p) < 4.5:
			return false
	return true


var _spots: Array = []
var _open := {}


## Not in a square, a plot, the field (looked up once for every 4 m).
func _outside(p: Vector3) -> bool:
	var k := Vector2i(floori(p.x / 4.0), floori(p.z / 4.0))
	if not _open.has(k):
		_open[k] = city._open(p)
	return _open[k]


func plan(c: D29City) -> void:
	city = c
	_rng.seed = 297
	_spots = city.places.spots.values()
	for r: Dictionary in D29Plan.d["roads"]:
		if r["deck"] or r["k"] == "hill":
			continue
		var w: float = r["w"]
		var pts := D29Plan.line(r)
		var long := 0.0
		for i in range(1, pts.size()):
			long += pts[i].distance_to(pts[i - 1])
		if long < 20.0:
			continue
		var big := w > 6.5
		var under: bool = r["k"] == "under"
		var old: bool = pts[0].x < 420.0 and pts[0].z < 620.0         # Uzan Bazar and Panbazar
		for side: float in [1.0, -1.0]:
			if big:
				_walk(pts, side * (w / 2 + 0.42), n_("lamp_every"), n_("lamp_every") * (0.5 if side > 0.0 else 0.25), func(p: Vector3, t: Transform3D, _s: float) -> void:
					if (side > 0.0 and w < 12.0) or taken(p, 2.0) or not city.places or D29Plan.deck_height(p, 1.2) >= 0.0:
						return
					_add("twin" if under else "lamp", t)
					_post(p)
					city.solid(Vector3(0.2, 5.0, 0.2), p + Vector3.UP * 2.5))
			if big and old:
				_walk(pts, side * (w / 2 + 0.3), 2.0, 13.0, func(p: Vector3, t: Transform3D, s: float) -> void:
					var part := int(s / 24.0)
					if hash(part * 31 + int(pts[0].x) * 7 + int(side)) % 100 > int(n_("rails") * 100.0) or fposmod(s, 24.0) > 15.0 or s > long - 13.0:
						return
					if city.on_road(p + t.basis.x * 5.0) > -0.12 or city.on_road(p - t.basis.x * 5.0) > -0.12 or not _lonely(p):
						return
					_add("rail", t)
					_post(p)
					city.solid(Vector3(2.0, 0.95, 0.08), p + Vector3.UP * 0.47, t.basis))
			_shops(pts, long, w, side, big)
	print("[D29Sides] %s (d29_sides.gd plan; [d29_sides])" % many)


## Along a road, `off` metres to its right: calls `f` with the place, its frame (z = towards the road) and the metres gone.
func _walk(pts: PackedVector3Array, off: float, every: float, first: float, f: Callable) -> void:
	var gone := 0.0
	var next := first
	for i in range(1, pts.size()):
		var l := pts[i].distance_to(pts[i - 1])
		if l < 0.05:
			continue
		var way := (pts[i] - pts[i - 1]) / l
		var out := way.cross(Vector3.UP)
		while next < gone + l:
			var p := pts[i - 1] + way * (next - gone) + out * off
			var z := -out * signf(off)
			next += every
			if city.on_road(p) < -0.12 and D29Plan.deck_height(p, 0.6) < 0.0:
				f.call(p, Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), p), next - every)
		gone += l


func _shops(pts: PackedVector3Array, long: float, w: float, side: float, big: bool) -> void:
	var s := 14.0 + _rng.randf() * 20.0
	while s < long - 12.0:
		var step := _rng.randf_range(n_("shop_gap") * 0.6, n_("shop_gap") * 1.5) * (1.0 if big else 2.2)
		var kind: String = ["paan", "paan", "tea", "fruit", "board", "paan", "coco", "board", "tea", "cane", "paan", "fruit"][_rng.randi() % 12]
		var num := _rng.randi() % 1000
		var u := _rng.randf()
		_walk(pts, side * (w / 2 + 0.6), 1e6, s, func(edge: Vector3, t: Transform3D, _s: float) -> void:
			var back := -t.basis.z
			if not _outside(edge + back * 3.0) or not _lonely(edge) or city.on_road(edge + t.basis.x * 4.0) > -0.1 or city.on_road(edge - t.basis.x * 4.0) > -0.1:
				return
			var free := city.clear(edge + back * 2.6, 1.2)
			var at := edge + back * (2.1 if free else 1.5)              # (its middle; it is about a metre deep)
			if kind == "board":
				at = edge + back * (0.5 if big else 1.0)
			elif not free and (not big or u > 0.45):
				return
			if city.on_road(at) > (-1.6 if big and kind != "board" else -0.7) or taken(at, 3.4) or D29Plan.deck_height(at, 1.5) >= 0.0 or not city.clear(at, 0.55 if not free else 0.9):
				return
			var f := Transform3D(t.basis, Vector3(at.x, 0, at.z))
			if kind == "board" and num % 5 == 0 and city.clear(edge + back * 3.2, 2.0):
				_add("hoard", f, num)
			else:
				_add(kind, f, num)
			_post(at)
			match kind:
				"board": city.solid(Vector3(1.5, 2.2, 0.12), f.origin + Vector3.UP * 1.1, f.basis)
				"paan": city.solid(Vector3(1.6, 2.3, 1.0), f.origin + Vector3.UP * 1.15, f.basis)
				_: city.solid(Vector3(1.8, 1.0, 0.95), f.origin + Vector3.UP * 0.5, f.basis)
			if kind != "board":
				if free and kind != "paan":
					city.places.stand(f, Vector3(0.2, 0, -0.85), Vector3(0, 0, 1), "shop")
				if num % 2 == 0 and free:
					city.places.stand(f, Vector3(0.5, 0, 0.9), Vector3(0, 0, -1), "shop"))
		s += step


# --- the pictures (on another thread) -------------------------------------------------------------------------------------------------------------

## The same words on both sides, none of them mirrored.
static func both_(g: D29Shapes, i: int, a: Vector3, b: Vector3, high: float) -> void:
	board_(g, i, a, b, high)
	var o := (b - a).normalized().cross(Vector3.UP) * -0.07
	board_(g, i, b + o, a + o, high)


static func board_(g: D29Shapes, i: int, a: Vector3, b: Vector3, high: float, both := false) -> void:
	var u := Vector3.UP * high
	g.picture("side_signs", Rect2((i % 2) * 0.5 + 0.002, (i / 2) * 0.125 + 0.001, 0.496, 0.123), a, b, b + u, a + u, both)


## 0 packets, 1 Bihu fair, 2 book fair, 3 theatre
static func square_(g: D29Shapes, i: int, a: Vector3, b: Vector3, high: float, both := false) -> void:
	var u := Vector3.UP * high
	g.picture("side_signs", Rect2(i * 0.25 + 0.002, 0.752, 0.246, 0.246), a, b, b + u, a + u, both)


func draw(g: D29Shapes, key: Vector2i) -> void:
	if not items.has(key):
		return
	g.paints(COL)
	var keep := g.frame
	for e: Array in items[key]:
		g.frame = e[1]
		var n: int = e[2]
		match e[0]:
			"lamp": _lamp(g)
			"twin": _twin(g)
			"rail": _rail(g)
			"paan": _paan(g, n)
			"tea": _tea(g, n)
			"fruit", "coco", "cane": _cart(g, n, e[0])
			"board": _board(g, n)
			"hoard": _hoard(g, n)
	g.frame = keep


func _lamp(g: D29Shapes) -> void:
	g.post("lamp", 0.075, 7.2, Vector3.ZERO, 6, 0.05)
	g.block("concrete", Vector3(0.34, 0.3, 0.34), Vector3(0, 0.15, 0))
	g.bar("lamp", Vector3(0, 7.15, 0), Vector3(0, 7.65, 1.7), 0.055)
	g.block("lamp", Vector3(0.2, 0.08, 0.62), Vector3(0, 7.7, 1.95))
	g.quad("white", Vector3(-0.08, 7.65, 1.68), Vector3(0.08, 7.65, 1.68), Vector3(0.08, 7.65, 2.22), Vector3(-0.08, 7.65, 2.22), true)


func _twin(g: D29Shapes) -> void:
	g.post("iron", 0.13, 0.9, Vector3.ZERO, 8, 0.09)
	g.post("iron", 0.065, 5.0, Vector3(0, 0.9, 0), 7, 0.05)
	g.turned("gold", Vector3(0, 5.9, 0), [[0.06, 0.0], [0.1, 0.1], [0.0, 0.3]], 7)
	for s: float in [-1.0, 1.0]:
		g.bar("iron", Vector3(0, 5.2, 0), Vector3(0, 5.75, s * 0.55), 0.045)
		g.bar("iron", Vector3(0, 5.75, s * 0.55), Vector3(0, 5.6, s * 1.05), 0.045)
		g.turned("iron", Vector3(0, 5.15, s * 1.05), [[0.3, 0.0], [0.24, 0.16], [0.1, 0.3], [0.0, 0.46]], 9)
		g.turned("white", Vector3(0, 5.0, s * 1.05), [[0.0, 0.0], [0.14, 0.06], [0.16, 0.17]], 7)


func _rail(g: D29Shapes) -> void:
	for x: float in [-1.0, 0.0]:
		g.block("iron", Vector3(0.05, 0.95, 0.05), Vector3(x, 0.47, 0))
	for y: float in [0.25, 0.62, 0.92]:
		g.block("iron", Vector3(2.0, 0.045, 0.045), Vector3(0, y, 0))
	for x: float in [-0.5, 0.5]:
		g.quad("gold", Vector3(x - 0.13, 0.31, 0.012), Vector3(x + 0.13, 0.31, 0.012), Vector3(x + 0.13, 0.56, 0.012), Vector3(x - 0.13, 0.56, 0.012), true)


## A box on legs, a counter, jars, strips of packets, a tin roof.
func _paan(g: D29Shapes, n: int) -> void:
	var c: String = TIN[n % 4]
	for x: float in [-0.66, 0.66]:
		for z: float in [-0.36, 0.36]:
			g.block("concrete", Vector3(0.2, 0.3, 0.2), Vector3(x, 0.15, z))
	g.block(c, Vector3(1.56, 0.66, 0.92), Vector3(0, 0.63, 0))
	g.quad(c, Vector3(0.78, 0.96, -0.46), Vector3(-0.78, 0.96, -0.46), Vector3(-0.78, 2.15, -0.46), Vector3(0.78, 2.15, -0.46), true)
	for s: float in [-1.0, 1.0]:
		g.quad(c, Vector3(s * 0.78, 0.96, -0.46), Vector3(s * 0.78, 0.96, 0.3), Vector3(s * 0.78, 2.15, 0.3), Vector3(s * 0.78, 2.15, -0.46), true)
		square_(g, 0, Vector3(s * 0.56 - 0.2, 1.38, 0.36), Vector3(s * 0.56 + 0.2, 1.38, 0.36), 0.75)
	square_(g, 0, Vector3(-0.74, 1.3, -0.43), Vector3(0.74, 1.3, -0.43), 0.8)
	g.block("glass_box", Vector3(1.5, 0.22, 0.3), Vector3(0, 1.07, 0.28))
	g.block("steel", Vector3(1.56, 0.03, 0.36), Vector3(0, 1.2, 0.28))
	for k in 5:
		g.post(["orange", "white", "banana", "apple", "leaf"][(k + n) % 5], 0.075, 0.2, Vector3(-0.5 + k * 0.24, 1.21, 0.24), 6)
	g.block("tin", Vector3(1.8, 0.04, 1.1), Vector3(0, 2.2, -0.02))
	g.quad(TARP[n % 3], Vector3(-0.9, 1.98, 1.12), Vector3(0.9, 1.98, 1.12), Vector3(0.9, 2.2, 0.46), Vector3(-0.9, 2.2, 0.46), true)
	board_(g, [0, 1, 4, 0, 1][n % 5], Vector3(-0.86, 2.24, 0.42), Vector3(0.86, 2.24, 0.42), 0.43)
	g.block(c, Vector3(1.74, 0.45, 0.03), Vector3(0, 2.46, 0.4))
	g.block("stool", Vector3(0.32, 0.4, 0.28), Vector3(1.12, 0.2, 0.1))


func _tea(g: D29Shapes, n: int) -> void:
	var c: String = TARP[n % 3]
	for x: float in [-1.0, 1.0]:
		g.bar("bamboo", Vector3(x, 0, -0.5), Vector3(x, 2.05, -0.5), 0.055)
		g.bar("bamboo", Vector3(x, 0, 0.62), Vector3(x, 2.3, 0.62), 0.055)
	g.quad(c, Vector3(-1.2, 2.32, 0.85), Vector3(1.2, 2.32, 0.85), Vector3(1.2, 2.0, -0.7), Vector3(-1.2, 2.0, -0.7), true)
	g.block("wood", Vector3(1.7, 0.05, 0.75), Vector3(0, 0.84, 0))
	g.block("wood", Vector3(1.6, 0.8, 0.6), Vector3(0, 0.42, -0.02))
	board_(g, 2, Vector3(-0.8, 0.36, 0.29), Vector3(0.8, 0.36, 0.29), 0.4)
	g.turned("steel", Vector3(-0.5, 0.87, 0.0), [[0.15, 0.0], [0.19, 0.12], [0.15, 0.26], [0.05, 0.3], [0.0, 0.33]], 9)
	g.turned("dark", Vector3(0.0, 0.87, 0.0), [[0.13, 0.0], [0.15, 0.15], [0.08, 0.22], [0.0, 0.23]], 9)
	for k in 6:
		g.post("glass_box", 0.032, 0.09, Vector3(0.3 + (k % 3) * 0.11, 0.87, -0.08 + (k / 3) * 0.13), 5)
	for k in 3:
		g.post(["orange", "banana", "apple"][k], 0.07, 0.2, Vector3(0.7, 0.87, -0.2 + k * 0.17), 6)
	g.post("drum", 0.24, 0.72, Vector3(-1.3, 0, -0.2), 10)
	g.block("wood", Vector3(0.28, 0.05, 1.0), Vector3(1.35, 0.42, 0.0))
	g.block("wood", Vector3(0.24, 0.4, 0.06), Vector3(1.35, 0.2, 0.36))
	g.block("wood", Vector3(0.24, 0.4, 0.06), Vector3(1.35, 0.2, -0.36))


## A flat wooden cart on four thin wheels: fruit, green coconuts or a press for sugarcane; a big umbrella.
func _cart(g: D29Shapes, n: int, what: String) -> void:
	g.block("wood", Vector3(1.8, 0.09, 0.95), Vector3(0, 0.74, 0))
	g.block("wood", Vector3(1.8, 0.12, 0.05), Vector3(0, 0.84, 0.46))
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.42, 0.42]:
			for k in 10:
				var a := TAU * k / 10
				var b := TAU * (k + 1) / 10
				var c := Vector3(x, 0.3, z)
				g.quad("dark", c + Vector3(cos(a), sin(a), 0) * 0.3, c + Vector3(cos(b), sin(b), 0) * 0.3, c + Vector3(cos(b), sin(b), 0) * 0.23, c + Vector3(cos(a), sin(a), 0) * 0.23, true)
				if k % 2 == 0:
					g.tri("steel", c, c + Vector3(cos(a), sin(a), 0) * 0.24, c + Vector3(cos(a + 0.09), sin(a + 0.09), 0) * 0.24)
					g.tri("steel", c, c + Vector3(cos(a + 0.09), sin(a + 0.09), 0) * 0.24, c + Vector3(cos(a), sin(a), 0) * 0.24)
		g.block("wood", Vector3(0.07, 0.4, 0.8), Vector3(x, 0.52, 0))
	var c: String = ["tarp2", "tarp", "tarp3", "s_yellow"][n % 4]
	g.post("steel", 0.02, 2.0, Vector3(-0.55, 0.4, -0.3), 5)
	for k in 8:
		var a := TAU * k / 8
		var b := TAU * (k + 1) / 8
		g.quad(c if k % 2 else "white", Vector3(-0.55 + cos(b) * 1.15, 2.12, -0.1 + sin(b) * 1.15), Vector3(-0.55 + cos(a) * 1.15, 2.12, -0.1 + sin(a) * 1.15), Vector3(-0.55, 2.5, -0.1), Vector3(-0.55, 2.5, -0.1), true)
	match what:
		"fruit":
			for k in 4:
				g.turned(["orange", "apple", "banana", "leaf"][(k + n) % 4], Vector3(-0.63 + k * 0.42, 0.79, 0.12), [[0.2, 0.0], [0.17, 0.1], [0.08, 0.19], [0.0, 0.22]], 7)
				g.turned(["banana", "orange", "leaf", "apple"][(k + n) % 4], Vector3(-0.63 + k * 0.42, 0.79, -0.24), [[0.17, 0.0], [0.14, 0.1], [0.0, 0.2]], 7)
		"coco":
			for k in 17:
				var row := 0 if k < 10 else 1 if k < 15 else 2
				var i: int = k - [0, 10, 15][row]
				g.turned("coco", Vector3(-0.55 + (i % 5) * 0.24 + row * 0.1, 0.78 + row * 0.17, 0.22 - (i / 5) * 0.25 - row * 0.1), [[0.0, 0.0], [0.11, 0.05], [0.12, 0.13], [0.05, 0.22], [0.0, 0.23]], 6)
			board_(g, 10, Vector3(-0.8, 0.36, 0.49), Vector3(0.8, 0.36, 0.49), 0.36)
		"cane":
			g.block("s_green", Vector3(0.6, 0.55, 0.5), Vector3(0.4, 1.06, 0))
			for x: float in [0.25, 0.55]:
				g.post("steel", 0.08, 0.3, Vector3(x, 1.33, 0), 8)
			g.turned("steel", Vector3(-0.15, 0.79, 0.15), [[0.13, 0.0], [0.15, 0.2], [0.12, 0.22]], 8)
			for k in 7:
				g.bar("cane", Vector3(-0.85 + k * 0.045, 0.8, -0.35), Vector3(-0.8 + k * 0.05, 2.0 + 0.08 * (k % 3), -0.42), 0.035)
			board_(g, 9, Vector3(-0.8, 0.36, 0.49), Vector3(0.8, 0.36, 0.49), 0.36)


func _board(g: D29Shapes, n: int) -> void:
	for x: float in [-0.62, 0.62]:
		g.bar("steel", Vector3(x, 0, 0), Vector3(x, 2.35, 0), 0.05)
	both_(g, [3, 5, 6, 7, 8, 11, 7][n % 7], Vector3(-0.8, 1.75, 0.035), Vector3(0.8, 1.75, 0.035), 0.42)
	if n % 3 == 0:
		both_(g, [6, 4, 5][n % 9 / 3], Vector3(-0.8, 1.28, 0.035), Vector3(0.8, 1.28, 0.035), 0.42)


func _hoard(g: D29Shapes, n: int) -> void:
	for x: float in [-1.5, 1.5]:
		g.bar("steel", Vector3(x, 0, -0.1), Vector3(x, 6.4, -0.1), 0.14)
	g.block("steel", Vector3(3.9, 3.9, 0.08), Vector3(0, 5.2, 0.0))
	square_(g, 1 + n % 3, Vector3(-1.85, 3.35, 0.06), Vector3(1.85, 3.35, 0.06), 3.7)


## Banners on a pole: called for every third one.
static func banner(g: D29Shapes, p: Vector3, way: Vector3, n: int) -> void:
	var a := p + Vector3.UP * 3.0 + way * 0.14
	var b := a + way * 0.68
	var o := way.cross(Vector3.UP) * 0.01
	square_(g, 1 + n % 3, a + o, b + o, 0.95)
	square_(g, 1 + n % 3, b - o, a - o, 0.95)
