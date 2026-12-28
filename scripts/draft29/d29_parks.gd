class_name D29Parks
extends Node3D
## Draft 29.5: the two parks. Nehru Park in Panbazar (its real outline: area "park" of that name): walks, dancers and drummers of grey stone
## among the flowers, a pond, a fountain, a small train for the children that really goes round. Shraddhanjali Kanan on Zoo Road (the plan's
## site "kanan"): a round basin with many jets, the yellow swing-ship, red-rimmed paths, a white memorial at the end of the long walk.
## Left out on purpose: statues of real persons, the pillar with the state emblem. Numbers, names, switches: [d29_parks].

const COL := {"path": Color(0.6, 0.55, 0.48, D29Look.PAVE), "edge": Color(0.5, 0.17, 0.11, 1), "grey": Color(0.27, 0.28, 0.29, 0.85), "pool": Color(0.16, 0.36, 0.42, 1), "jet": Color(0.86, 0.92, 0.95, 1), "clean": Color(0.84, 0.84, 0.8, 1), "rim": Color(0.7, 0.69, 0.65, 0.25),
	"iron": Color(0.12, 0.2, 0.15, 1), "moss": Color(0.3, 0.42, 0.14, D29Look.LEAF), "red": Color(0.68, 0.08, 0.05, 1)}

var pl: D29Places
var g: D29Shapes
var _rng := RandomNumberGenerator.new()
var _jets: Array = []       # [node, how fast, how much]
var _train: Array = []      # [node, metres behind the engine]
var _track := []            # [middle (Transform3D), half length, half width]
var _t := 0.0
var _walks: Array = []      # [points, width, closed]
var _rims: Array = []


static func on(key: String) -> bool:
	return Config.has_value("d29_parks", key) and bool(Config.value("d29_parks", key))


static func v_(key: String) -> Variant:
	return Config.value("d29_parks", key)


func build(p: D29Places) -> void:
	pl = p
	_rng.seed = 1889
	var t := Time.get_ticks_msec()
	if on("nehru"):
		_nehru()
	if on("kanan") and not D29Plan.site("kanan").is_empty():
		_kanan()
	print("[D29Parks] two parks in %d ms (d29_parks.gd; [d29_parks])" % (Time.get_ticks_msec() - t))


func _process(delta: float) -> void:
	_t += delta
	for j: Array in _jets:
		var n: Node3D = j[0]
		n.scale.y = 1.0 + sin(_t * float(j[1])) * float(j[2])
	for c: Array in _train:
		var f: Transform3D = _track[0]
		var a: float = _track[1]
		var b: float = _track[2]
		var u := (_t * float(v_("train_speed")) - float(c[1])) / ((a + b) / 2.0)
		var way := Vector3(-sin(u) * a, 0, cos(u) * b).normalized()
		(c[0] as Node3D).transform = f * Transform3D(Basis(Vector3.UP.cross(way), Vector3.UP, way), Vector3(cos(u) * a, 0.0, sin(u) * b))


func _text(f: Transform3D, s: String, size: float, c: Color) -> void:
	var l := Label3D.new()
	l.text = s
	l.font_size = 72
	l.pixel_size = size / 72.0
	l.modulate = c
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.transform = f
	l.visibility_range_end = 110.0
	add_child(l)


## A walk along `line` (closed or not) with a rim on both sides.
func _walk(line: Array, w: float, closed := false) -> void:
	var n := line.size()
	var side: Array = []
	for i in n:
		var a: Vector3 = line[(i + n - 1) % n] if closed or i > 0 else line[0]
		var b: Vector3 = line[(i + 1) % n] if closed or i < n - 1 else line[n - 1]
		side.append((b - a).normalized().cross(Vector3.UP))
	for i in n if closed else n - 1:
		var j := (i + 1) % n
		var a: Vector3 = line[i] + Vector3.UP * 0.05
		var b: Vector3 = line[j] + Vector3.UP * 0.05
		g.quad("path", a - side[i] * w / 2, a + side[i] * w / 2, b + side[j] * w / 2, b - side[j] * w / 2)
		for s: float in [-1.0, 1.0]:
			_rims.append([a + side[i] * s * w / 2, b + side[j] * s * w / 2, _walks.size()])
	_walks.append([line, w, closed])


## The red rims, only where no other walk comes in.
func _edges() -> void:
	for r: Array in _rims:
		var n := maxi(1, roundi((r[0] as Vector3).distance_to(r[1]) / 1.2))
		for k in n:
			var a: Vector3 = (r[0] as Vector3).lerp(r[1], float(k) / n)
			var b: Vector3 = (r[0] as Vector3).lerp(r[1], float(k + 1) / n)
			var free := true
			for i in _walks.size():
				var l: Array = _walks[i][0]
				if i == r[2]:
					continue
				for j in range(0 if _walks[i][2] else 1, l.size()):
					var c := Geometry3D.get_closest_point_to_segment((a + b) / 2, l[j - 1], l[j])
					free = free and Vector2(c.x - (a.x + b.x) / 2, c.z - (a.z + b.z) / 2).length() > float(_walks[i][1]) / 2 - 0.05
			if free:
				g.bar("edge", a + Vector3.UP * 0.02, b + Vector3.UP * 0.02, 0.16, 0.16)
	_rims.clear()
	_walks.clear()


func _ring(c: Vector3, a: float, b: float, n: int) -> Array:
	return range(n).map(func(i: int) -> Vector3: return c + Vector3(cos(TAU * i / n) * a, 0, sin(TAU * i / n) * b))


func _bed(c: Vector3, a: float, b: float, colours: Array, many: int) -> void:
	for i in many:
		var q := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf())
		var p := c + Vector3(q.x * a, 0, q.y * b)
		var h := _rng.randf_range(0.25, 0.5)
		g.turned("leaf" if i % 2 else "moss", p, [[0.36, 0.0], [0.42, h * 0.5], [0.2, h], [0.0, h * 1.1]], 6)
		var m: String = colours[i % colours.size()]
		for k in 3:
			var o := p + Vector3(_rng.randf_range(-0.25, 0.25), h * 0.95, _rng.randf_range(-0.25, 0.25))
			g.block(m, Vector3(0.13, 0.09, 0.13), o, _rng.randf())


func _bench(f: Transform3D, at: Vector3, turn: float) -> void:
	var b := Basis(Vector3.UP, turn)
	g.block("wood", Vector3(1.8, 0.07, 0.46), at + Vector3.UP * 0.46, turn)
	g.block("wood", Vector3(1.8, 0.4, 0.06), at + b * Vector3(0, 0.76, -0.23), turn)
	for x: float in [-0.7, 0.7]:
		g.block("iron", Vector3(0.08, 0.46, 0.42), at + b * Vector3(x, 0.23, 0), turn)
	pl.hard(f * Transform3D(b, at), Vector3(1.8, 0.9, 0.5), Vector3(0, 0.45, 0))


func _lamp(f: Transform3D, at: Vector3) -> void:
	g.post("iron", 0.06, 3.3, at, 7)
	g.ball("glowing", 0.2, g.frame * (at + Vector3.UP * 3.5), 8)
	pl.hard(f, Vector3(0.2, 3.3, 0.2), at + Vector3.UP * 1.65)


## A grey figure: drum (dhol), horn (pepa), dance, clap. Its front is +z.
func _figure(at: Vector3, turn: float, what: String) -> void:
	var keep := g.frame
	g.frame = keep * Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * 1.12), at)
	var m := "grey"
	if what == "dance":
		g.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.34, 0.02], [0.27, 0.3], [0.2, 0.7], [0.23, 0.92], [0.15, 1.1]], 12)
		g.turned(m, Vector3(0.03, 1.08, 0), [[0.15, 0.0], [0.19, 0.2], [0.17, 0.33], [0.06, 0.42], [0.05, 0.5]], 10)
		g.ball(m, 0.11, g.frame * Vector3(0.05, 1.68, 0.01), 10)
		g.ball(m, 0.08, g.frame * Vector3(0.05, 1.69, -0.13), 8)
		for s: float in [-1.0, 1.0]:      # her hands on her hips, one raised
			var e := Vector3(0.03 + s * 0.42, 1.22, -0.05) if s > 0.0 else Vector3(-0.32, 1.62, 0.05)
			g.bar(m, Vector3(0.03 + s * 0.17, 1.44, 0), e, 0.075)
			g.bar(m, e, Vector3(s * 0.2, 1.02, 0.08) if s > 0.0 else Vector3(-0.16, 1.88, 0.08), 0.065)
	else:
		for s: float in [-1.0, 1.0]:
			g.bar(m, Vector3(s * 0.2, 0.0, 0.05 * s), Vector3(s * 0.12, 0.48, 0.08), 0.1)
			g.bar(m, Vector3(s * 0.12, 0.46, 0.08), Vector3(s * 0.09, 0.95, 0), 0.15)
			g.block(m, Vector3(0.1, 0.07, 0.24), Vector3(s * 0.2, 0.04, 0.05 * s + 0.06))
		g.turned(m, Vector3(0, 0.62, 0), [[0.2, 0.0], [0.21, 0.2], [0.17, 0.42]], 10)
		g.turned(m, Vector3(0, 1.0, 0), [[0.17, 0.0], [0.2, 0.25], [0.19, 0.4], [0.06, 0.5], [0.055, 0.58]], 10)
		g.ball(m, 0.115, g.frame * Vector3(0, 1.68, 0.01), 10)
		g.turned(m, Vector3(0, 1.72, 0), [[0.13, 0.0], [0.13, 0.07], [0.0, 0.13]], 10)
		if what == "drum":
			g.cyl(m, 0.19, 0.66, g.frame * Vector3(0, 1.08, 0.32), "x", 14)
			for s: float in [-1.0, 1.0]:
				g.bar(m, Vector3(s * 0.2, 1.42, 0), Vector3(s * 0.46, 1.2, 0.12), 0.08)
				g.bar(m, Vector3(s * 0.46, 1.2, 0.12), Vector3(s * 0.38, 1.12, 0.32), 0.07)
			g.bar(m, Vector3(-0.3, 1.2, 0.3), Vector3(0.12, 1.5, 0.05), 0.04)
		elif what == "horn":
			for s: float in [-1.0, 1.0]:
				g.bar(m, Vector3(s * 0.19, 1.42, 0), Vector3(s * 0.3, 1.4, 0.26), 0.08)
				g.bar(m, Vector3(s * 0.3, 1.4, 0.26), Vector3(s * 0.04, 1.62, 0.36), 0.07)
			g.bar(m, Vector3(0, 1.64, 0.12), Vector3(0, 1.72, 0.45), 0.05)
			g.bar(m, Vector3(0, 1.72, 0.45), Vector3(0.05, 1.95, 0.62), 0.09)
		else:
			for s: float in [-1.0, 1.0]:
				g.bar(m, Vector3(s * 0.19, 1.42, 0), Vector3(s * 0.34, 1.62, 0.12), 0.08)
				g.bar(m, Vector3(s * 0.34, 1.62, 0.12), Vector3(s * 0.05, 1.92, 0.2), 0.07)
	g.frame = keep


func _fountain(f: Transform3D, c: Vector3, r: float, jets: int, high: float) -> void:
	g.turned("rim", c, [[r, 0.0], [r, 0.5], [r - 0.45, 0.5], [r - 0.45, 0.2]], 40)
	g.turned("pool", c + Vector3.UP * 0.34, [[r - 0.4, 0.0], [0.0, 0.001]], 40)
	g.post("clean", r * 0.3, 0.8, c, 20)
	pl.city.solid_points(PackedVector3Array(range(32).map(func(i: int) -> Vector3: return f * (c + Vector3(cos(TAU * (i / 2) / 16) * r, 0.62 * (i % 2), sin(TAU * (i / 2) / 16) * r)))))
	for ring in 2:
		var s := D29Shapes.new().paints(COL)
		var n := jets if ring == 0 else 5
		for i in n:
			var a := TAU * i / n
			var q := Vector3(cos(a), 0, sin(a)) * (r * 0.68 if ring == 0 else r * 0.13)
			var h := high * (0.55 if ring == 0 else 1.0)
			s.turned("jet", q, [[0.03, 0.0], [0.045, h * 0.7], [0.02, h * 0.97], [0.0, h]], 5)
			for k in 16:      # falling drops
				var u := (k + 1) / 17.0
				s.block("jet", Vector3(0.035, 0.1 + 0.1 * u, 0.035), q * (1.0 - 0.28 * u) + Vector3(sin(k * 2.4), 0, cos(k * 2.4)) * (0.05 + 0.3 * u) + Vector3.UP * h * (1.0 - u * u))
		var m := s.node(150.0, false)
		m.transform = f * Transform3D(Basis(), c + Vector3.UP * 0.5)
		add_child(m)
		_jets.append([m, 1.7 - ring * 0.6, 0.16])


func _fence(poly: PackedVector2Array, gate: Vector3, half: float) -> void:
	for i in poly.size():
		var a := Vector3(poly[i].x, 0, poly[i].y)
		var b := Vector3(poly[(i + 1) % poly.size()].x, 0, poly[(i + 1) % poly.size()].y)
		var l := a.distance_to(b)
		if l < 0.05:      # (Draft 30: two corners in the same place have no direction)
			continue
		var n := maxi(1, roundi(l / 3.0))
		var way := (b - a) / l
		var bas := Basis(way, Vector3.UP, way.cross(Vector3.UP))
		for k in n:
			var m := a + way * l * (k + 0.5) / n
			if m.distance_to(gate) < half + 1.5 or pl.city.on_road(m) > -0.2:
				continue
			var w := l / n
			g.box("clean", Vector3(w, 0.55, 0.26), m + Vector3.UP * 0.27, bas)
			g.box("clean", Vector3(0.36, 1.9, 0.36), m - way * w / 2 + Vector3.UP * 0.95, bas)
			for y: float in [0.75, 1.6]:
				g.box("iron", Vector3(w, 0.05, 0.05), m + Vector3.UP * y, bas)
			for q in int(w / 0.3):
				g.box("iron", Vector3(0.03, 1.1, 0.03), m + way * (-w / 2 + 0.3 + q * 0.3) + Vector3.UP * 1.12, bas)
			pl.city.solid(Vector3(w, 1.9, 0.28), m + Vector3.UP * 0.95, bas)


# --- Nehru Park ----------------------------------------------------------------------------------------------------------------------------

func _nehru() -> void:
	var poly := PackedVector2Array()
	for a: Dictionary in D29Plan.d["areas"]:
		if a["k"] == "park" and a["n"] == "Nehru Park":
			poly = D29Plan.flat(a["p"])
	if poly.size() < 4:
		return
	if poly[0].distance_to(poly[-1]) < 1.0:
		poly.remove_at(poly.size() - 1)
	var mid := Vector2.ZERO
	for q in poly:
		mid += q / poly.size()
	poly = Geometry2D.offset_polygon(poly, -1.5)[0]
	# The gate: in the middle of the long side that lies nearest to a street.
	var gate := Vector2.ZERO
	var best := -INF
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var m := (a + b) / 2
		var d := pl.city.on_road(Vector3(m.x, 0, m.y))
		if a.distance_to(b) > 80.0 and d > best:
			best = d
			gate = m
	var z := (gate - mid).normalized()
	var f := Transform3D(Basis(Vector3.UP.cross(Vector3(z.x, 0, z.y)), Vector3.UP, Vector3(z.x, 0, z.y)), Vector3(mid.x, 0, mid.y))
	var long := gate.distance_to(mid)
	g = pl.shapes().paints(COL)
	_fence(poly, Vector3(gate.x, 0, gate.y), 4.0)
	g.frame = f
	# The gate: two white posts, a beam, the name.
	for s: float in [-1.0, 1.0]:
		g.block("clean", Vector3(1.1, 4.4, 1.1), Vector3(s * 4.0, 2.2, long))
		g.block("edge", Vector3(1.4, 0.25, 1.4), Vector3(s * 4.0, 4.5, long))
		pl.hard(f, Vector3(1.1, 4.4, 1.1), Vector3(s * 4.0, 2.2, long))
	g.block("clean", Vector3(9.4, 1.1, 0.7), Vector3(0, 5.1, long))
	g.block("edge", Vector3(9.8, 0.16, 1.0), Vector3(0, 5.72, long))
	_text(f * Transform3D(Basis(), Vector3(0, 5.1, long + 0.37)), str(v_("nehru_sign")), 1.05, Color(0.32, 0.1, 0.06))
	# Walks: the wide round, the middle, two arms.
	var c := Vector3(0, 0, 0)
	_walk(_ring(c, 58.0, 50.0, 56), 4.0, true)
	_walk([Vector3(0, 0, long - 0.5), Vector3(0, 0, 48.0)], 6.0)
	_walk([Vector3(0, 0, 48.0), Vector3(0, 0, 15.0)], 4.5)
	_walk([Vector3(0, 0, -15.0), Vector3(0, 0, -48.0)], 3.4)
	for s: float in [-1.0, 1.0]:
		_walk([Vector3(s * 15.0, 0, 0), Vector3(s * 28.0, 0, 5.0 * s), Vector3(s * 43.0, 0, -3.0 * s), Vector3(s * 56.0, 0, 0)], 3.0)
	_walk(_ring(c, 14.0, 14.0, 32), 3.4, true)
	_edges()
	_fountain(f, c, 9.0, 12, 4.2)
	# Three groups of Bihu dancers, each on its round lawn among flowers.
	var groups := [[Vector3(-30, 0, 26), 0.6], [Vector3(31, 0, 27), -0.5], [Vector3(-29, 0, -24), 2.4]]
	for q: Array in groups:
		var at: Vector3 = q[0]
		g.turned("moss", at, [[6.4, 0.0], [5.6, 0.35], [3.0, 0.55], [0.0, 0.6]], 20)
		pl.hard(f, Vector3(8.6, 0.6, 8.6), at + Vector3.UP * 0.3)
		var b := Basis(Vector3.UP, q[1])
		var who := ["drum", "dance", "dance", "horn", "dance", "clap"]
		for i in who.size():
			var a := TAU * i / who.size()
			_figure(at + b * Vector3(sin(a) * 2.5, 0.52, cos(a) * 2.0), float(q[1]) + a + (PI if i % 2 else 0.4), who[i])
		for i in 9:
			var a := TAU * i / 9
			_bed(at + Vector3(sin(a), 0, cos(a)) * 6.6, 0.9, 0.9, ["pink", "fresh", "yellow"] if i % 3 else ["orange", "white"], 5)
	# The pond with its bridge.
	var o := Vector3(30, 0, -24)
	g.turned("stone", o, [[10.4, 0.0], [10.2, 0.28], [9.6, 0.3], [9.5, 0.1]], 32)
	g.post("pool", 9.6, 0.14, o, 32)
	for i in 14:
		var a := _rng.randf() * TAU
		g.post("leaf", _rng.randf_range(0.25, 0.5), 0.17, o + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(3.0, 8.6), 9)
		if i % 3 == 0:
			g.turned("pink", o + Vector3(cos(a), 0.15, sin(a)) * 6.0 * Vector3(1, 0.17, 1), [[0.05, 0.0], [0.2, 0.12], [0.0, 0.22]], 7)
	for i in 12:
		var a := TAU * i / 12
		pl.hard(f * Transform3D(Basis(Vector3.UP, -a), o), Vector3(0.7, 0.5, 5.4), Vector3(10.0, 0.25, 0))
	# The small train on its round of rails.
	var t := Transform3D(Basis(), Vector3(0, 0, -33.0))
	_track = [f * t, 13.0, 8.0]
	for e: float in [-0.35, 0.35]:
		var r := _ring(t.origin, 13.0 + e, 8.0 + e, 48)
		for i in 48:
			g.bar("steel", r[i] + Vector3.UP * 0.07, r[(i + 1) % 48] + Vector3.UP * 0.07, 0.06)
	for i in 72:
		var a := TAU * i / 72
		g.block("wood", Vector3(1.1, 0.06, 0.16), t.origin + Vector3(cos(a) * 13.0, 0.03, sin(a) * 8.0), -a)
	_engine()
	g.block("clean", Vector3(5.0, 0.3, 2.0), Vector3(0, 0.15, -23.2))
	for x: float in [-2.2, 2.2]:
		g.post("clean", 0.09, 2.9, Vector3(x, 0.3, -23.2), 8)
	g.block("tin_red", Vector3(5.8, 0.14, 2.8), Vector3(0, 3.2, -23.2))
	pl.hard(f, Vector3(5.0, 0.3, 2.0), Vector3(0, 0.15, -23.2))
	# Benches, lamps, trees, visitors.
	for i in 16:
		var a := TAU * (i + 0.5) / 16
		var n := Vector3(cos(a), 0, sin(a))
		if absf(n.x) < 0.2:
			continue
		if i % 2:
			_bench(f, Vector3(n.x * 54.2, 0, n.z * 46.2), atan2(n.x, n.z))
		_lamp(f, Vector3(n.x * 61.0, 0, n.z * 53.0))
	for i in 8:
		var a := TAU * (i + 0.5) / 8
		_bench(f, Vector3(cos(a), 0, sin(a)) * 16.6, atan2(-cos(a), -sin(a)))
		_bed(Vector3(cos(a + 0.39), 0, sin(a + 0.39)) * 17.8, 1.3, 1.3, ["pink", "fresh", "white"], 7)
	for i in 6:
		for s: float in [-1.0, 1.0]:
			_bed(Vector3(s * 4.4, 0, 20.0 + i * 4.6), 0.7, 1.8, ["yellow", "orange"] if i % 2 else ["fresh", "pink"], 7)
	g.frame = Transform3D()
	var m := g.node(330.0)
	m.name = "NehruPark"
	add_child(m)
	for i in 80:
		var a := _rng.randf() * TAU
		var p := f * Vector3(cos(a) * _rng.randf_range(64.0, 90.0), 0, sin(a) * _rng.randf_range(55.0, 82.0))
		if not Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), poly) or absf((f.affine_inverse() * p).x) < 6.0:
			continue
		if i % 3 == 0:
			pl.city.palms.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * 1.2), p))
		else:
			pl.city.tree(p, i % 3 == 1)
	for i in 10:
		var a := TAU * (i + 0.3) / 10
		pl.city.tree(f * Vector3(cos(a) * 44.0, 0, sin(a) * 39.0), i % 2 == 0)
	for q: Array in [[Vector3(-22, 0, 22), Vector3(-1, 0, 0.4)], [Vector3(-23, 0, 20), Vector3(-1, 0, 0.6)], [Vector3(23, 0, 22), Vector3(1, 0, 0.5)], [Vector3(2, 0, 13), Vector3(0, 0, -1)], [Vector3(-3, 0, 13), Vector3(0, 0, -1)],
			[Vector3(12, 0, 6), Vector3(-1, 0, -0.5)], [Vector3(-1.5, 0, -21.2), Vector3(0, 0, -1)], [Vector3(1.2, 0, -21.3), Vector3(0, 0, -1)], [Vector3(19, 0, -18), Vector3(1, 0, -0.5)], [Vector3(-2.5, 0, long - 6), Vector3(0, 0, 1)], [Vector3(2.0, 0, 40), Vector3(-1, 0, 0)], [Vector3(-55, 0, 4), Vector3(1, 0, 0)]]:
		pl.stand(f, q[0], q[1], "phone" if pl.stands.size() % 3 == 0 else "stand")
	pl.spots["nehru"] = f * Vector3(0, 0.05, long - 9.0)


func _engine() -> void:
	for i in 4:
		var s := pl.shapes().paints(COL)
		var c: String = ["yellow", "fresh", "green", "blue"][i]
		if i == 0:
			s.cyl("yellow", 0.42, 1.2, Vector3(0, 0.85, 0.45), "z", 14)
			s.cyl("dark", 0.44, 0.08, Vector3(0, 0.85, 1.06), "z", 14)
			s.post("dark", 0.12, 0.5, Vector3(0, 1.25, 0.75), 10, 0.18)
			s.block("yellow", Vector3(1.05, 0.5, 2.2), Vector3(0, 0.45, 0.1))
		else:
			s.block(c, Vector3(1.05, 0.65, 2.2), Vector3(0, 0.55, 0))
		for x: float in [-0.48, 0.48]:
			for z: float in ([-0.95, 0.0, 0.95] if i > 0 else [-0.95, -0.1]):
				s.block(c, Vector3(0.09, 0.95, 0.12), Vector3(x, 1.3, z))
			for z: float in [-0.7, 0.7]:
				s.cyl("dark", 0.2, 0.1, Vector3(x * 0.8, 0.22, z), "x", 10)
		s.block("red" if i == 0 else c, Vector3(1.25, 0.1, 2.3 if i > 0 else 1.2), Vector3(0, 1.82, 0.0 if i > 0 else -0.55))
		var m := s.node(160.0)
		m.name = "ParkTrain%d" % i
		add_child(m)
		_train.append([m, i * 2.6])


# --- Shraddhanjali Kanan -----------------------------------------------------------------------------------------------------------------

func _kanan() -> void:
	var s := D29Plan.site("kanan")
	var f := D29Places.frame_of(s)
	var w := float(s["w"])
	var d := float(s["d"])
	g = pl.shapes().paints(COL)
	var x := w / 2 - 0.5
	var z := d / 2 - 0.5
	var poly := PackedVector2Array()
	for q: Vector3 in [Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(-x, 0, z)]:
		poly.append(Vector2((f * q).x, (f * q).z))
	_fence(poly, f * Vector3(0, 0, z), 4.6)
	g.frame = f
	for q: float in [-1.0, 1.0]:      # the gate: terracotta, a round arch, white lines
		g.block("orange", Vector3(1.6, 4.6, 1.2), Vector3(q * 4.4, 2.3, z))
		g.block("clean", Vector3(1.9, 0.25, 1.5), Vector3(q * 4.4, 4.0, z))
		g.block("clean", Vector3(1.9, 0.4, 1.5), Vector3(q * 4.4, 0.2, z))
		pl.hard(f, Vector3(1.6, 4.6, 1.2), Vector3(q * 4.4, 2.3, z))
	for i in 12:
		var a := PI * (i + 0.5) / 12
		g.bar("orange", Vector3(cos(PI * i / 12) * 3.9, 4.2 + sin(PI * i / 12) * 1.7, z), Vector3(cos(PI * (i + 1) / 12) * 3.9, 4.2 + sin(PI * (i + 1) / 12) * 1.7, z), 0.9, 0.6)
		g.block("clean", Vector3(0.3, 0.3, 1.0), Vector3(cos(a) * 3.45, 4.2 + sin(a) * 1.25, z))
	g.block("orange", Vector3(10.6, 1.3, 0.8), Vector3(0, 6.5, z))
	g.block("clean", Vector3(11.0, 0.18, 1.1), Vector3(0, 7.2, z))
	for i in 3:
		g.turned("orange", Vector3((i - 1) * 2.0, 7.25, z), [[0.6, 0.0], [0.7, 0.3], [0.35, 0.75], [0.1, 1.0], [0.0, 1.3]], 12)
	_text(f * Transform3D(Basis(), Vector3(0, 6.5, z + 0.42)), str(v_("kanan_sign")), 0.72, Color(1.0, 0.96, 0.88))
	# Walks, winding.
	var fo := Vector3(-14.0, 0, 6.0)
	_walk([Vector3(0, 0, z - 0.5), Vector3(0, 0, 26.0)], 6.0)
	var way: Array = []
	for i in 60:
		var a := TAU * i / 60
		way.append(Vector3(cos(a) * (44.0 + 4.0 * sin(a * 3.0)), 0, sin(a) * (30.0 + 3.0 * cos(a * 4.0))))
	_walk(way, 3.4, true)
	_walk([Vector3(0, 0, 32.0), Vector3(-3, 0, 24), Vector3(-7, 0, 19), Vector3(-10, 0, 17)], 3.6)
	_walk([Vector3(2, 0, 32.0), Vector3(10, 0, 22), Vector3(20, 0, 12), Vector3(27, 0, 0), Vector3(28, 0, -14)], 3.4)
	_walk(_ring(fo, 14.5, 14.5, 36), 4.0, true)
	_walk([Vector3(-24, 0, -4.5), Vector3(-28, 0, -14), Vector3(-29, 0, -24)], 3.0)
	_edges()
	_fountain(f, fo, 11.0, 18, 5.4)
	# The memorial: white, narrower upwards, on steps.
	var o := Vector3(28.0, 0, -22.0)
	for i in 3:
		g.block("clean", Vector3(6.0 - i * 1.3, 0.35, 6.0 - i * 1.3), o + Vector3.UP * (0.17 + i * 0.35))
	pl.hard(f, Vector3(4.7, 0.9, 4.7), o + Vector3.UP * 0.45)
	for k in 3:
		var y0: float = [1.05, 3.2, 5.6][k]
		var y1: float = [3.2, 5.6, 7.6][k]
		var a: float = [1.35, 0.95, 0.62][k]
		var b: float = [1.05, 0.7, 0.3][k]
		for t in 4:
			var bas := Basis(Vector3.UP, t * PI / 2)
			g.quad("clean", o + bas * Vector3(-a, y0, a), o + bas * Vector3(a, y0, a), o + bas * Vector3(b, y1, b), o + bas * Vector3(-b, y1, b))
		g.block("stone", Vector3(a * 2.25, 0.16, a * 2.25), o + Vector3.UP * y0)
	g.turned("clean", o + Vector3.UP * 7.5, [[0.34, 0.0], [0.4, 0.2], [0.15, 0.6], [0.0, 1.0]], 10)
	pl.hard(f, Vector3(2.7, 7.6, 2.7), o + Vector3.UP * 4.0)
	# The swing-ship under its yellow legs, slide and swings.
	var r := Vector3(31.0, 0, 18.0)
	for q: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			g.bar("yellow", r + Vector3(e * 4.2, 0, q * 1.6), r + Vector3(0, 8.4, q * 1.2), 0.22)
	g.bar("yellow", r + Vector3(0, 8.4, -1.3), r + Vector3(0, 8.4, 1.3), 0.3)
	for q: float in [-1.0, 1.0]:
		g.bar("dark", r + Vector3(q * 0.4, 8.2, 0), r + Vector3(q * 2.0, 1.7, 0), 0.1)
	for i in 9:
		var t := (i - 4) / 4.0
		g.block("red" if i % 2 else "yellow", Vector3(0.75, 0.9, 1.7 - t * t * 0.9), r + Vector3(t * 2.9, 1.35 + t * t * 0.9, 0))
	pl.hard(f, Vector3(7.4, 2.6, 2.0), r + Vector3.UP * 1.3)
	var p := Vector3(14.0, 0, -6.0)
	for i in 3:
		g.bar("blue", p + Vector3(i * 2.4, 0, -1.0), p + Vector3(i * 2.4, 2.5, 0), 0.09)
		g.bar("blue", p + Vector3(i * 2.4, 0, 1.0), p + Vector3(i * 2.4, 2.5, 0), 0.09)
		if i < 2:
			for q: float in [0.8, 1.6]:
				g.bar("steel", p + Vector3(i * 2.4 + q, 0.6, 0), p + Vector3(i * 2.4 + q, 2.5, 0), 0.03)
			g.block("red", Vector3(0.85, 0.05, 0.3), p + Vector3(i * 2.4 + 1.2, 0.58, 0))
	g.bar("blue", p + Vector3(0, 2.5, 0), p + Vector3(4.8, 2.5, 0), 0.09)
	g.bar("yellow", p + Vector3(1.0, 2.0, -7.6), p + Vector3(1.0, 0.25, -4.2), 0.8, 0.08)
	g.block("fresh", Vector3(1.0, 0.1, 1.0), p + Vector3(1.0, 2.0, -8.1))
	for q: float in [-0.45, 0.45]:
		g.bar("green", p + Vector3(1.0 + q, 0, -9.0), p + Vector3(1.0 + q, 2.9, -8.5), 0.08)
		g.bar("green", p + Vector3(1.0 + q, 0, -7.7), p + Vector3(1.0 + q, 2.9, -7.7), 0.08)
	pl.hard(f, Vector3(1.0, 2.0, 4.6), p + Vector3(1.0, 1.0, -6.6))
	# The snack hut, beds, benches, lamps.
	var h := Vector3(-38.0, 0, -31.0)
	g.block("clean", Vector3(8.0, 3.0, 4.0), h + Vector3.UP * 1.5)
	g.block("dark", Vector3(5.6, 1.3, 0.1), h + Vector3(0, 1.85, 2.02))
	g.block("wood", Vector3(6.0, 0.1, 0.7), h + Vector3(0, 1.1, 2.2))
	g.quad("tin_red", h + Vector3(-4.8, 2.9, 3.6), h + Vector3(4.8, 2.9, 3.6), h + Vector3(4.8, 4.1, 0), h + Vector3(-4.8, 4.1, 0), true)
	g.quad("tin_red", h + Vector3(-4.8, 4.1, 0), h + Vector3(4.8, 4.1, 0), h + Vector3(4.8, 3.0, -2.8), h + Vector3(-4.8, 3.0, -2.8), true)
	pl.hard(f, Vector3(8.0, 4.0, 4.0), h + Vector3.UP * 2.0)
	for i in 14:
		var a := TAU * i / 14
		var q := Vector3(cos(a), 0, sin(a))
		if i % 2:
			_bench(f, fo + q * 17.6, atan2(-q.x, -q.z))
		else:
			_bed(fo + q * 18.2, 1.6, 1.6, ["fresh", "yellow", "pink"], 9)
		if i % 2 == 0:
			_lamp(f, Vector3(q.x * 41.0, 0, q.z * 26.5))
	for i in 5:
		for q: float in [-1.0, 1.0]:
			_bed(Vector3(q * 4.6, 0, 27.0 + i * 2.8), 0.6, 1.2, ["orange", "yellow"] if i % 2 else ["pink", "white"], 6)
	g.frame = Transform3D()
	var m := g.node(330.0)
	m.name = "ShraddhanjaliKanan"
	add_child(m)
	for i in 34:
		var a := TAU * i / 34
		var q := Vector3(clampf(cos(a) * 70.0, -x + 2.4, x - 2.4), 0, clampf(sin(a) * 60.0, -z + 2.4, z - 2.4))
		if q.distance_to(h) < 7.0 or absf(q.x) < 8.0 and q.z > 0.0:
			continue
		if i % 3 == 0:
			pl.city.palms.append(f * Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * 1.2), q))
		else:
			pl.city.tree(f * q, i % 3 == 1)
	for q: Vector3 in [Vector3(8, 0, -24), Vector3(-6, 0, -22), Vector3(12, 0, 12), Vector3(36, 0, -8), Vector3(-36, 0, 14)]:
		pl.city.tree(f * q)
	for i in 9:
		var a := TAU * i / 9
		pl.stand(f, fo + Vector3(cos(a), 0, sin(a)) * 13.6, Vector3(-cos(a), 0, -sin(a)), "phone" if i % 3 == 0 else "stand")
	for q: Array in [[Vector3(26, 0, 15), Vector3(1, 0, 0.5)], [Vector3(15, 0, -3.6), Vector3(0, 0, -1)], [Vector3(24.8, 0, -17), Vector3(0.5, 0, -1)], [Vector3(-37, 0, -27.4), Vector3(0, 0, -1)], [Vector3(2, 0, 30), Vector3(0, 0, -1)]]:
		pl.stand(f, q[0], q[1], "stand")
	pl.spots["kanan"] = f * Vector3(0, 0.05, z - 4.0)
