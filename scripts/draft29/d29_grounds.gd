class_name D29Grounds
extends Node3D
## Draft 30: the open places of the true-size city, after pictures of the real ones (only looked at, nothing copied):
##   latasil   tall trees close together all round the field, the pitch in its middle, worn earth, the small house of the players in the
##             north, food stalls under tarps and motorbikes along the south side (called by D29Places._latasil)
##   _field    Judges Field, the playground at Chandmari: fence, trees, pitch, goals;  _stadium: Nehru Stadium, terraces and four masts
##   _station  the platforms of the railway station with their roofs;  _campus: the walls round the colleges;  _parks: trees
##   _ends     streets that go on beyond the map: a barrier;  yard: the wall and the gate before a house (the plan: yards)
## Places: docs/gauhati_map/convert.py. Switch and numbers: [d29_grounds].

const COL := {"wall": Color(0.86, 0.8, 0.66, 0.85), "band": Color(0.5, 0.2, 0.14, 0.85), "iron": Color(0.05, 0.05, 0.055, 1.0), "white": Color(0.88, 0.87, 0.83, 1.0), "straw": Color(0.66, 0.58, 0.42, 0.25), "earth": Color(0.47, 0.38, 0.28, 0.25),
	"concrete": Color(0.6, 0.59, 0.55, 0.25), "dark": Color(0.12, 0.12, 0.12, 1.0), "tin": Color(0.5, 0.52, 0.53, 0.7), "tin_blue": Color(0.2, 0.36, 0.5, 0.7), "red": Color(0.62, 0.12, 0.09, 1.0), "yellow": Color(0.85, 0.66, 0.1, 1.0), "steel": Color(0.58, 0.6, 0.62, 1.0),
	"green": Color(0.16, 0.36, 0.24, 1.0), "blue": Color(0.12, 0.32, 0.55, 1.0), "orange": Color(0.78, 0.38, 0.1, 1.0), "wood": Color(0.36, 0.24, 0.15, 0.55), "seat": Color(0.52, 0.5, 0.46, 0.25)}
const WALLS := [Color(0.84, 0.78, 0.64, 0.85), Color(0.78, 0.77, 0.73, 0.85), Color(0.66, 0.64, 0.6, 0.25), Color(0.82, 0.68, 0.5, 0.85), Color(0.62, 0.42, 0.34, 0.4), Color(0.7, 0.76, 0.7, 0.85), Color(0.8, 0.62, 0.52, 0.85), Color(0.72, 0.7, 0.66, 0.25)]
const GATES := [Color(0.1, 0.1, 0.11, 0.7), Color(0.16, 0.28, 0.4, 0.7), Color(0.34, 0.14, 0.1, 0.7), Color(0.14, 0.3, 0.22, 0.7)]

var pl: D29Places
var _rng := RandomNumberGenerator.new()


static func on() -> bool:
	return Config.has_value("d29_grounds", "enabled") and bool(Config.value("d29_grounds", "enabled"))


static func n_(key: String) -> float:
	return float(Config.value("d29_grounds", key))


func hold(where: Node) -> D29Grounds:
	where.add_child(self)
	return self


func build(p: D29Places) -> void:
	pl = p
	_rng.seed = 30
	for a: Array in D29Plan.polys():
		match a[0]:
			"field": _field(a[1], a[3])
			"stadium": _stadium(a[1])
			"platform": _platform(a[1], a[2])
			"campus": _campus(a[1])
			"park": _park(a[1], a[2], a[3])
	_ends()


func _g() -> D29Shapes:
	return D29Shapes.new().paints(COL)


func _put(g: D29Shapes, n: String, far: float, shadow := true) -> void:
	if g.empty():
		return
	var m := g.node(far, shadow)
	m.name = n
	add_child(m)


static func _v(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


static func _bas(way: Vector3) -> Basis:
	return Basis(way, Vector3.UP, way.cross(Vector3.UP))


static func _mid(p: PackedVector2Array) -> Vector2:
	var m := Vector2.ZERO
	for q in p:
		m += q / p.size()
	return m


## Out of the area at side `i`.
static func _out(p: PackedVector2Array, i: int) -> Vector3:
	return _v(D29City._outward(p, i))


# --- the yard before a house (worker threads; the same near and far) ---------------------------------------------------------------------

## `y` = [x0, z0, x1, z1, where the gate is 0..1, kind]
static func yard(g: D29Shapes, y: Array) -> void:
	var a := Vector3(y[0], 0, y[1])
	var b := Vector3(y[2], 0, y[3])
	var l := a.distance_to(b)
	if l < 3.0:
		return
	var way := (b - a) / l
	var bas := _bas(way)
	var k := int(y[5])
	var high := 1.35 + 0.1 * (k % 4)
	g.paints({"yard": WALLS[k], "coping": Color(WALLS[k] * 0.72, 0.25), "gate": GATES[k % 4], "pillar": Color(WALLS[(k + 3) % 8] * 0.94, 0.85)})
	var gate := clampf(float(y[4]) * l, 2.4, l - 2.4)
	for part: Array in [[0.0, gate - 1.5], [gate + 1.5, l]]:
		var w: float = part[1] - part[0]
		if w < 0.3:
			continue
		var m: Vector3 = a + way * (part[0] + part[1]) / 2
		g.box("yard", Vector3(w, high, 0.16), m + Vector3.UP * high / 2, bas)
		g.box("coping", Vector3(w, 0.07, 0.24), m + Vector3.UP * (high + 0.03), bas)
	for s: float in [-1.5, 1.5]:
		g.box("pillar", Vector3(0.32, high + 0.35, 0.32), a + way * (gate + s) + Vector3.UP * (high + 0.35) / 2, bas)
	g.box("gate", Vector3(2.7, high - 0.15, 0.05), a + way * gate + Vector3.UP * (high / 2 + 0.02), bas)


static func yard_box(y: Array) -> Array:
	var a := Vector3(y[0], 0, y[1])
	var b := Vector3(y[2], 0, y[3])
	return [Vector3(a.distance_to(b), 1.6, 0.2), Transform3D(_bas((b - a).normalized()), (a + b) / 2 + Vector3.UP * 0.8)]


# --- fields -------------------------------------------------------------------------------------------------------------------------------

## A pitch: worn straw-coloured earth, white lines, `at` its middle, `way` along it.
func _pitch(g: D29Shapes, at: Vector3, way: Vector3) -> void:
	var o := way.cross(Vector3.UP)
	for e: Array in [["earth", 3.3, 13.4, 0.012], ["straw", 1.6, 10.6, 0.02]]:
		g.quad(e[0], at - way * e[2] - o * e[1] + Vector3.UP * e[3], at - way * e[2] + o * e[1] + Vector3.UP * e[3], at + way * e[2] + o * e[1] + Vector3.UP * e[3], at + way * e[2] - o * e[1] + Vector3.UP * e[3], true)
	for s: float in [-1.0, 1.0]:
		var c := at + way * s * 9.0 + Vector3.UP * 0.027
		g.quad("white", c - o * 1.5 - way * 0.04, c + o * 1.5 - way * 0.04, c + o * 1.5 + way * 0.04, c - o * 1.5 + way * 0.04, true)


## Trees along the rim of `p`, `inn` metres inside it.
func _ring(p: PackedVector2Array, inn: float, every: float, skip := Callable()) -> void:
	for i in p.size():
		var a := _v(p[i])
		var b := _v(p[(i + 1) % p.size()])
		var l := a.distance_to(b)
		var o := _out(p, i)
		var n := roundi(l / every)
		for k in n:
			var q := a.lerp(b, (k + 0.5) / n) - o * (inn + _rng.randf_range(-0.7, 0.9))
			if pl.city.on_road(q) < -1.0 and not (skip.is_valid() and skip.call(q)):
				pl.city.tree(q, _rng.randf() < 0.2)


func _field(p: PackedVector2Array, name_: String) -> void:
	var g := _g()
	var m := _mid(p)
	var best := 0
	for i in p.size():
		if p[i].distance_to(p[(i + 1) % p.size()]) > p[best].distance_to(p[(best + 1) % p.size()]):
			best = i
	var way := _v((p[(best + 1) % p.size()] - p[best]).normalized())
	_pitch(g, _v(m), way)
	for s: float in [-1.0, 1.0]:      # goals
		var c := _v(m) + way * s * 34.0
		var o := way.cross(Vector3.UP)
		if Geometry2D.is_point_in_polygon(Vector2(c.x, c.z), p):
			g.bar("white", c - o * 3.6, c - o * 3.6 + Vector3.UP * 2.4, 0.1)
			g.bar("white", c + o * 3.6, c + o * 3.6 + Vector3.UP * 2.4, 0.1)
			g.bar("white", c - o * 3.6 + Vector3.UP * 2.4, c + o * 3.6 + Vector3.UP * 2.4, 0.1)
	for i in p.size():
		var a := _v(p[i])
		var b := _v(p[(i + 1) % p.size()])
		var l := a.distance_to(b)
		var n := maxi(1, roundi(l / 3.0))
		for k in n:
			if i == best and k == n / 2:
				continue      # (the way in)
			var s := a.lerp(b, float(k) / n)
			var t := a.lerp(b, float(k + 1) / n)
			if pl.city.on_road((s + t) / 2) > -0.3:
				continue
			var bas := _bas((t - s).normalized())
			g.box("wall", Vector3(s.distance_to(t) + 0.02, 0.6, 0.2), (s + t) / 2 + Vector3.UP * 0.3, bas)
			g.box("wall", Vector3(0.26, 1.5, 0.26), s + Vector3.UP * 0.75, bas)
			for y: float in [0.85, 1.15, 1.42]:
				g.box("iron", Vector3(s.distance_to(t), 0.04, 0.04), (s + t) / 2 + Vector3.UP * y, bas)
			pl.city.solid(Vector3(s.distance_to(t) + 0.02, 1.5, 0.2), (s + t) / 2 + Vector3.UP * 0.75, bas)
	_put(g, "Field", 320.0)
	_ring(p, 3.0, n_("ring"))
	pl.spots["field_" + name_.to_lower().left(6)] = _v(m, 0.05)


## Terraces round the grass, a wall outside, a roof over the western side, four masts with lamps.
func _stadium(p: PackedVector2Array) -> void:
	var g := _g()
	var m := _mid(p)
	_pitch(g, _v(m), Vector3(0.35, 0, 1).normalized())
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		if a.distance_to(b) < 0.5:
			continue
		var ia := (m - a).normalized()
		var ib := (m - b).normalized()
		var gate := i % 6 == 2
		var roof := ((a + b) / 2 - m).x < -70.0
		for k in 6:
			var h := 0.9 + k * 0.85
			var o0 := 11.0 - k * 1.9
			var q := [_v(a + ia * o0), _v(b + ib * o0), _v(b + ib * (o0 - 1.9)), _v(a + ia * (o0 - 1.9))]
			var up := Vector3.UP * h
			g.quad("seat" if k % 2 else "concrete", q[0] + up, q[1] + up, q[2] + up, q[3] + up, true)
			g.quad("concrete", q[0] + up - Vector3.UP * 0.9, q[1] + up - Vector3.UP * 0.9, q[1] + up, q[0] + up, true)
		var top := Vector3.UP * 6.4
		g.quad("wall", _v(a), _v(b), _v(b) + top, _v(a) + top, true)
		g.quad("band", _v(a) * 1.0 + Vector3.UP * 5.4, _v(b) + Vector3.UP * 5.4, _v(b) + Vector3.UP * 5.9, _v(a) + Vector3.UP * 5.9, true)
		var l := a.distance_to(b)
		var way := _v((b - a) / l)
		for k in int(l / 5.0):
			var c := _v(a.lerp(b, (k + 0.5) / int(l / 5.0))) + _out(p, i) * 0.12
			g.box("wall", Vector3(0.4, 6.6, 0.4), c + Vector3.UP * 3.3, _bas(way))
		if gate:
			g.box("green", Vector3(minf(l * 0.6, 5.0), 3.2, 0.2), _v((a + b) / 2) + _out(p, i) * 0.1 + Vector3.UP * 1.6, _bas(way))
		if roof:
			g.quad("tin", _v(a) + Vector3.UP * 9.6, _v(b) + Vector3.UP * 9.6, _v(b + ib * 12.0) + Vector3.UP * 10.8, _v(a + ia * 12.0) + Vector3.UP * 10.8, true)
			g.bar("steel", _v(a + ia * 0.3) + Vector3.UP * 5.0, _v(a + ia * 0.3) + Vector3.UP * 9.7, 0.2)
			g.bar("steel", _v(a + ia * 7.5) + Vector3.UP * 2.0, _v(a + ia * 7.5) + Vector3.UP * 10.3, 0.2)
		var pts := PackedVector3Array()
		for e: Array in [[a, 0.0, 6.4], [b, 0.0, 6.4], [a + ia * 11.0, 0.0, 0.9], [b + ib * 11.0, 0.0, 0.9]]:
			pts.append(_v(e[0], 0.0))
			pts.append(_v(e[0], e[2]))
		pl.city.solid_points(pts)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var far := 0.0
		for q in p:
			far = maxf(far, (q - m).dot(s.normalized()))
		var c := _v(m + s.normalized() * (far - 13.0))
		for x: float in [-0.8, 0.8]:
			for z: float in [-0.8, 0.8]:
				g.bar("steel", c + Vector3(x, 0, z), c + Vector3(x * 0.4, 30, z * 0.4), 0.12)
		for y in 9:
			g.box("steel", Vector3(1.7 - y * 0.1, 0.08, 1.7 - y * 0.1), c + Vector3.UP * (3.0 + y * 3.1))
		var look := _v(-s.normalized())
		g.box("steel", Vector3(6.0, 3.6, 0.2), c + Vector3.UP * 31.5, _bas(look.cross(Vector3.UP)))
		for k in 15:
			g.box("white", Vector3(0.9, 0.8, 0.12), c + Vector3.UP * (30.4 + (k / 5) * 1.1) + look.cross(Vector3.UP) * ((k % 5) - 2) * 1.12 + look * 0.16, _bas(look.cross(Vector3.UP)))
		pl.city.solid(Vector3(1.8, 30, 1.8), c + Vector3.UP * 15)
	_put(g, "Stadium", 700.0)
	pl.spots["stadium"] = _v(m, 0.05)


# --- railway station, colleges, parks -----------------------------------------------------------------------------------------------------------

func _platform(p: PackedVector2Array, box: Rect2) -> void:
	var g := _g()
	g.extrude("concrete", "concrete", p, 0.0, 0.85)
	var way := Vector3(1, 0, -0.05).normalized()
	var x := box.position.x + 20.0
	var sign := 0
	while x < box.end.x - 24.0:
		var line := PackedVector2Array([Vector2(x, box.position.y - 5), Vector2(x, box.end.y + 5)])
		var cut := Geometry2D.intersect_polyline_with_polygon(line, p)
		if not cut.is_empty() and cut[0].size() > 1 and absf(cut[0][0].y - cut[0][-1].y) > 3.0:
			var a: Vector2 = cut[0][0]
			var b: Vector2 = cut[0][-1]
			var c := _v((a + b) / 2)
			var w := a.distance_to(b)
			pl.city.solid(Vector3(12.2, 0.85, w), c + Vector3.UP * 0.42, _bas(way))
			if x < box.position.x + box.size.x * 0.8 and x > box.position.x + box.size.x * 0.15:
				g.bar("steel", c + Vector3.UP * 0.85, c + Vector3.UP * 4.9, 0.24)
				for s: float in [-1.0, 1.0]:
					var o := way.cross(Vector3.UP) * s
					g.bar("steel", c + Vector3.UP * 4.4, c + o * w * 0.55 + Vector3.UP * 5.5, 0.12)
					g.quad("tin_blue", c - way * 6.1 + Vector3.UP * 4.95, c + way * 6.1 + Vector3.UP * 4.95, c + way * 6.1 + o * w * 0.62 + Vector3.UP * 5.6, c - way * 6.1 + o * w * 0.62 + Vector3.UP * 5.6, true)
				g.block("wood", Vector3(2.4, 0.08, 0.5), c + way * 3.5 + Vector3.UP * 1.3)
				g.block("dark", Vector3(2.2, 0.42, 0.1), c + way * 3.5 + Vector3.UP * 1.06)
				pl.city.solid(Vector3(0.3, 4.2, 0.3), c + Vector3.UP * 2.9)
			sign += 1
			if sign % 14 == 3:
				_name("GUWAHATI", c + way * 5.0, way, g)
		x += 12.0
	_put(g, "Platform", 420.0)
	pl.spots["station"] = _v(box.get_center(), 1.0)


## A yellow board with a name on two posts.
func _name(text: String, at: Vector3, way: Vector3, g: D29Shapes) -> void:
	for s: float in [-1.7, 1.7]:
		g.bar("dark", at + way * s + Vector3.UP * 0.8, at + way * s + Vector3.UP * 3.3, 0.1)
	g.box("yellow", Vector3(3.8, 1.1, 0.08), at + Vector3.UP * 2.9, _bas(way))
	for s: float in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = text
		l.font_size = 96
		l.pixel_size = 0.6 / 96.0
		l.modulate = Color(0.05, 0.05, 0.05)
		l.outline_size = 0
		l.shaded = true
		l.double_sided = false
		var z := way.cross(Vector3.UP) * s
		l.transform = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), at + Vector3.UP * 2.9 + z * 0.06)
		l.visibility_range_end = 90.0
		add_child(l)


## The wall round a college, only where a street runs along it; a gate now and then.
func _campus(p: PackedVector2Array) -> void:
	var g := _g()
	var gone := 0.0
	for i in p.size():
		var a := _v(p[i])
		var b := _v(p[(i + 1) % p.size()])
		var l := a.distance_to(b)
		var o := _out(p, i)
		var n := maxi(1, roundi(l / 4.0))
		if l < 1.0:
			continue
		var bas := _bas((b - a) / l)
		for k in n:
			gone += l / n
			var m := a.lerp(b, (k + 0.5) / n) - o * 0.6
			while pl.city.on_path(m) > -0.3 and m.distance_to(a.lerp(b, (k + 0.5) / n)) < 7.0:
				m -= o * 0.5
			if pl.city.on_path(m) > -0.3 or pl.city.on_path(m + o * 7.0) < -0.5 or not pl.city.clear(m, 1.0):
				continue
			if fposmod(gone, 72.0) < l / n:      # a gate with a beam over it
				for s: float in [-1.0, 1.0]:
					g.box("wall", Vector3(0.6, 4.2, 0.6), m + bas.x * s * 2.4 + Vector3.UP * 2.1, bas)
				g.box("band", Vector3(5.6, 0.7, 0.5), m + Vector3.UP * 4.3, bas)
				if D33Campus.on():      # Draft 33: the gate stands open
					for s: float in [-1.0, 1.0]:
						g.box("iron", Vector3(0.05, 2.0, 2.0), m + bas.x * s * 2.05 - o * 1.1 + Vector3.UP * 1.05, bas)
						pl.city.solid(Vector3(0.7, 4.2, 0.7), m + bas.x * s * 2.4 + Vector3.UP * 2.1, bas)
					continue
				g.box("iron", Vector3(4.2, 2.0, 0.05), m + Vector3.UP * 1.05, bas)
			else:
				g.box("wall", Vector3(l / n + 0.3, 1.75, 0.2), m + Vector3.UP * 0.87, bas)
				g.box("band", Vector3(l / n + 0.3, 0.12, 0.3), m + Vector3.UP * 1.8, bas)
				g.box("wall", Vector3(0.36, 2.0, 0.36), m - bas.x * l / n / 2 + Vector3.UP, bas)
			pl.city.solid(Vector3(l / n + 0.3, 1.9, 0.24), m + Vector3.UP * 0.95, bas)
	_put(g, "College", 320.0)


func _park(p: PackedVector2Array, box: Rect2, name_: String) -> void:
	if name_ in ["Nehru Park", "Dighalipukhuri War Memorial"] or box.size.x > 420.0:      # (D29Parks; the strip along the river)
		return
	for i in mini(int(box.size.x * box.size.y / n_("park_tree")), 60):
		var q := box.position + Vector2(_rng.randf(), _rng.randf()) * box.size
		if Geometry2D.is_point_in_polygon(q, p) and pl.city.is_free(_v(q), 1.5):
			pl.city.tree(_v(q), _rng.randf() < 0.3)


## Streets that go on beyond the map: red and white boards on drums, some concrete before them.
func _ends() -> void:
	for e: Array in D29Plan.d["ends"]:
		var g := _g()
		var in_ := Vector3(e[2], 0, e[3])
		var way := in_.cross(Vector3.UP)
		var w := minf(float(e[4]), 30.0)
		var at := Vector3(e[0], 0, e[1]) + in_ * 7.0
		if D29Plan.deck_height(at, 2.0) > 0.0:
			continue
		var n := maxi(2, roundi(w / 2.4))
		for k in n:
			var c := at + way * ((k + 0.5) / n - 0.5) * w
			for s in 6:
				g.box("red" if (s + k) % 2 else "white", Vector3(w / n / 6.0, 0.3, 0.05), c + way * ((s + 0.5) / 6.0 - 0.5) * w / n + Vector3.UP * 1.0, _bas(way))
			g.box("concrete", Vector3(w / n * 0.8, 0.6, 0.4), c - in_ * 0.9 + Vector3.UP * 0.3, _bas(way))
			g.bar("steel", c - way * w / n * 0.42, c - way * w / n * 0.42 + Vector3.UP * 1.15, 0.06)
		_put(g, "End", 260.0)
		pl.city.solid(Vector3(w, 1.3, 1.2), at - in_ * 0.45 + Vector3.UP * 0.65, _bas(way))


# --- the field of Latasil ---------------------------------------------------------------------------------------------------------------------------

## `f`: its frame (z = south), `poly` its corners.
func latasil(p: D29Places, f: Transform3D, poly: PackedVector2Array) -> void:
	pl = p
	_rng.seed = 31
	var inv := f.affine_inverse()
	var stage_ := D29Stage.on()
	_ring(poly, 2.6, n_("ring") * 0.72, func(q: Vector3) -> bool:
		var o := inv * q
		return absf(o.x) < 7.0 and o.z < 0.0)
	# (the thick wood along Lamb Road in the east: a second and a third row)
	for row in 2:
		for i in 9:
			var q := f * Vector3(43.0 - row * 4.6 + _rng.randf_range(-1, 1), 0, -38.0 + i * 6.6 + row * 3.0)
			if Geometry2D.is_point_in_polygon(Vector2(q.x, q.z), poly) and (inv * q).z < 14.0 and i % 4 != 3:
				pl.city.tree(q, i % 3 == 0)
	var g := _g()
	_pitch(g, f * Vector3(0, 0, -8.0), f.basis * Vector3(-0.12, 0, 1).normalized())
	for i in 34:      # worn earth under the trees and at the gate
		var u := _rng.randf()
		var k := _rng.randi() % poly.size()
		var c := _v(poly[k].lerp(poly[(k + 1) % poly.size()], u)) - _out(poly, k) * _rng.randf_range(2.0, 6.0)
		if poly[k].distance_to(poly[(k + 1) % poly.size()]) < 12.0:
			c = f * Vector3(_rng.randf_range(-5, 5), 0, _rng.randf_range(-44, -32))
		var r := _rng.randf_range(1.2, 3.2)
		var last := c + Vector3(r, 0.008 + i * 0.0003, 0)
		for n in 9:
			var a := (n + 1) * TAU / 9
			var next := c + Vector3(cos(a) * r * (0.7 + 0.3 * sin(a * 3.0 + i)), 0.008 + i * 0.0003, sin(a) * r * 0.8)
			g.tri("earth", c + Vector3.UP * (0.008 + i * 0.0003), next, last)
			last = next
	# The house of the players at the northern edge: two storeys, verandah, tin roof.
	var h := f * Transform3D(Basis(), Vector3(-22.0, 0, -40.5))
	if Geometry2D.is_point_in_polygon(Vector2(h.origin.x, h.origin.z), poly):
		g.frame = h
		g.block("wall", Vector3(13, 3.2, 4.4), Vector3(0, 1.6, -0.6))
		g.block("concrete", Vector3(13.6, 0.35, 6.4), Vector3(0, 0.17, 0.4))
		g.block("concrete", Vector3(13.4, 0.18, 6.2), Vector3(0, 3.3, 0.3))
		g.block("wall", Vector3(8, 2.5, 3.6), Vector3(-2, 4.6, -0.8))
		g.block("tin", Vector3(9.4, 0.1, 5.6), Vector3(-2, 6.0, 0.0))
		for x in 6:
			g.block("white", Vector3(0.24, 3.0, 0.24), Vector3(-6.3 + x * 2.52, 1.7, 3.1))
			g.block("green" if x % 2 else "dark", Vector3(1.1, 2.1 if x % 2 else 1.2, 0.06), Vector3(-5.2 + x * 2.1, 1.4 if x % 2 else 1.8, 1.63))
		g.block("iron", Vector3(13.2, 0.06, 0.06), Vector3(0, 4.3, 3.2))
		for x in 16:
			g.block("iron", Vector3(0.04, 0.9, 0.04), Vector3(-6.5 + x * 0.87, 3.85, 3.2))
		g.frame = Transform3D()
		pl.hard(h, Vector3(13.4, 3.4, 5.4), Vector3(0, 1.7, -0.2))
		pl.hard(h, Vector3(8, 2.6, 3.6), Vector3(-2, 4.7, -0.8))
	# Along the southern side, between fence and road: tarps on bamboo, food carts, motorbikes in a row.
	var n := 0
	for i in poly.size():
		var o := _out(poly, i)
		if (inv.basis * o).z < 0.7:
			continue
		var a := _v(poly[i])
		var b := _v(poly[(i + 1) % poly.size()])
		var l := a.distance_to(b)
		var way := (b - a) / l
		var s := 4.0
		while s < l - 4.0:
			var c := a + way * s + o * 1.15
			if pl.city.on_road(c + o * 0.6) < -0.15 and pl.city.on_road(c + o * 0.6 + way * 1.4) < -0.15 and pl.city.on_road(c + o * 0.6 - way * 1.4) < -0.15:
				g.frame = Transform3D(Basis(Vector3.UP.cross(o), Vector3.UP, o), c)
				var t: String = ["blue", "orange", "green", "blue", "yellow"][n % 5]
				for x: float in [-1.4, 1.4]:
					g.bar("wood", Vector3(x, 0, -0.75), Vector3(x, 2.5, -0.75), 0.06)
					g.bar("wood", Vector3(x, 0, 0.7), Vector3(x, 2.1, 0.7), 0.06)
				g.quad(t, Vector3(-1.6, 2.55, -0.85), Vector3(1.6, 2.55, -0.85), Vector3(1.6, 2.08, 0.95), Vector3(-1.6, 2.08, 0.95), true)
				g.block("wood", Vector3(2.0, 0.85, 0.7), Vector3(0, 0.42, 0.1))
				g.block("white", Vector3(1.96, 0.3, 0.03), Vector3(0, 0.6, 0.47))
				for k in 4:
					g.post(["steel", "red", "orange", "steel"][k], 0.12, 0.22, Vector3(-0.7 + k * 0.46, 0.85, 0.1), 8)
				g.block("red", Vector3(0.3, 0.42, 0.3), Vector3(1.75, 0.21, 0.4))
				pl.hard(g.frame, Vector3(2.2, 1.0, 0.9), Vector3(0, 0.5, 0.1))
				pl.stand(g.frame, Vector3(0.2, 0, -0.55), Vector3(0, 0, 1), "shop")
				g.frame = Transform3D()
				n += 1
			s += 5.6
	_put(g, "LatasilGround", 420.0)
	print("[D29Grounds] Latasil: %d food stalls (d29_grounds.gd latasil; [d29_grounds])" % n)
