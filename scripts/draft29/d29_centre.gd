class_name D29Centre
extends Node3D
## Draft 29.7: the middle of Uzan Bazar after street pictures of the real place (only looked at, nothing copied):
##   _campus   the grounds of the planetarium: wall with grooves and a spiked fence, open gate, drive with clipped hedges in orange
##             rails, ring round the flower bed, lawns, cypresses, palms, lamps, benches; one can walk in
##   _temple   the white temple beside it, several beehive towers on a dark red foot (outside only, shut)
##   _court    the tall white court house with the blue glass corner; _police: the station with brown fins (background, no signs, no arms)
##   _row      five small shops with tin roofs at the corner of Lamb Road; _masts: floodlights of the field
##   fence     the black fence on a white wall round the field (D29Places._latasil)
## Places: docs/gauhati_map/convert.py (court2, temple2, police, shops5). Switch: [d29_centre] enabled.

const COL := {"wall": Color(0.86, 0.72, 0.62, 1.0), "groove": Color(0.62, 0.5, 0.42, 1.0), "white": Color(0.88, 0.87, 0.83, 1.0), "iron": Color(0.05, 0.05, 0.055, 1.0), "steel": Color(0.58, 0.6, 0.62, 1.0), "drive": Color(0.56, 0.55, 0.52, 0.25), "orange": Color(0.8, 0.36, 0.08, 1.0),
	"green": Color(0.12, 0.36, 0.2, 1.0), "leaf": Color(0.2, 0.38, 0.12, D29Look.LEAF), "leaf2": Color(0.4, 0.5, 0.14, D29Look.LEAF), "dark_leaf": Color(0.1, 0.22, 0.08, D29Look.LEAF), "pot": Color(0.6, 0.28, 0.17, 1.0), "gold": Color(0.8, 0.58, 0.16, 1.0), "foot": Color(0.36, 0.08, 0.07, 1.0),
	"red": Color(0.58, 0.1, 0.08, 1.0), "glass": Color(0.09, 0.12, 0.14, D29Look.GLASS), "blue": Color(0.1, 0.24, 0.42, D29Look.GLASS), "brown": Color(0.38, 0.23, 0.15, 1.0), "grey": Color(0.76, 0.76, 0.74, 1.0), "lavender": Color(0.62, 0.58, 0.7, 1.0), "shutter": Color(0.42, 0.46, 0.5, 0.7),
	"shutter2": Color(0.2, 0.36, 0.46, 0.7), "tin": Color(0.5, 0.52, 0.53, 0.7), "plaster": Color(0.8, 0.74, 0.6, 0.85), "wood": Color(0.36, 0.24, 0.15, 0.55), "glow": Color(1.0, 0.92, 0.78, 1.0), "pink": Color(0.75, 0.2, 0.36, 1.0), "yellow": Color(0.86, 0.66, 0.14, 1.0), "stone": Color(0.6, 0.58, 0.54, 0.25)}

var pl: D29Places


static func on() -> bool:
	return Config.has_value("d29_centre", "enabled") and bool(Config.value("d29_centre", "enabled"))


func build(p: D29Places) -> void:
	pl = p
	_campus()
	_temple()
	_court()
	_police()
	_row()
	_masts()


func _shapes() -> D29Shapes:
	return D29Shapes.new().paints(COL)


func _put(g: D29Shapes, n: String, far: float) -> void:
	var m := g.node(far)
	m.name = n
	add_child(m)


## Thin upright bars: two faces each instead of six.
static func spikes(g: D29Shapes, mat: String, a: Vector3, b: Vector3, y0: float, y1: float, gap: float) -> void:
	var n := maxi(1, int(a.distance_to(b) / gap * (0.5 if D19Detail.low() else 1.0)))
	var w := (b - a).normalized() * 0.016
	for k in n:
		var p := a.lerp(b, (k + 0.5) / n)
		g.quad(mat, p - w + Vector3.UP * y0, p + w + Vector3.UP * y0, p + w * 0.4 + Vector3.UP * y1, p - w * 0.4 + Vector3.UP * y1, true)


## A railing 1.05 m high along the water: foot, pillars, bars between them ("" = a closed wall); fine = pillars with foot and head.
static func railing(g: D29Shapes, a: Vector3, b: Vector3, bas: Basis, foot: String, post_: String, bars: String, every: float, fine := false) -> void:
	var l := a.distance_to(b)
	var high := 0.42 if bars != "" else 0.78
	g.box(foot, Vector3(l + 0.05, high, 0.24), (a + b) / 2 + Vector3.UP * high / 2, bas)
	var n := maxi(1, roundi(l / every))
	for k in n:
		var p := a.lerp(b, float(k) / n)
		g.box(post_, Vector3(0.3, 1.1, 0.34), p + Vector3.UP * 0.55, bas)
		if fine:
			g.box(post_, Vector3(0.42, 0.1, 0.46), p + Vector3.UP * 1.1, bas)
			g.box(post_, Vector3(0.4, 0.16, 0.44), p + Vector3.UP * 0.08, bas)
			g.box(post_, Vector3(0.22, 0.14, 0.26), p + Vector3.UP * 1.22, bas)
	if bars == "":
		return
	for y: float in [0.52, 0.98]:
		g.box(bars, Vector3(l, 0.045, 0.045), (a + b) / 2 + Vector3.UP * y, bas)
	spikes(g, bars, a, b, 0.42, 1.05, 0.22)


## One piece of the fence round the field: white wall, pillar, black bars.
static func fence(g: D29Shapes, s: Vector3, t: Vector3, b: Basis) -> void:
	var l := s.distance_to(t)
	var m := (s + t) / 2
	g.box("white", Vector3(l + 0.02, 0.55, 0.2), m + Vector3.UP * 0.275, b)
	g.box("white", Vector3(0.3, 1.65, 0.3), s + Vector3.UP * 0.82, b)
	g.box("pale", Vector3(0.38, 0.08, 0.38), s + Vector3.UP * 1.68, b)
	for y: float in [0.7, 1.38]:
		g.box("dark", Vector3(l, 0.045, 0.045), m + Vector3.UP * y, b)
	spikes(g, "dark", s, t, 0.55, 1.6, 0.2)


func _tall_bush(g: D29Shapes, at: Vector3, h: float) -> void:
	g.turned("dark_leaf", at, [[0.12, 0.0], [0.5, 0.35], [0.56, 0.9], [0.44, h * 0.55], [0.2, h * 0.85], [0.0, h]], 9)


func _hedge(g: D29Shapes, f: Transform3D, a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b)
	var way := (b - a) / l
	var turn := atan2(-way.z, way.x)
	g.block("leaf", Vector3(l, 0.62, 0.6), (a + b) / 2 + Vector3.UP * 0.31, turn)
	var o := way.cross(Vector3.UP) * 0.38
	for s: float in [-1.0, 1.0]:
		g.bar("orange", a + o * s + Vector3.UP * 0.55, b + o * s + Vector3.UP * 0.55, 0.05)
		g.bar("green", a + o * s + Vector3.UP * 0.25, b + o * s + Vector3.UP * 0.25, 0.04)
		g.bar("orange", a + o * s, a + o * s + Vector3.UP * 0.58, 0.05)
	pl.hard(f * Transform3D(Basis(Vector3.UP, turn), (a + b) / 2), Vector3(l, 0.7, 0.8), Vector3(0, 0.35, 0))


func _campus() -> void:
	var p := pl._area("planetarium")
	if p.is_empty():
		return
	var f := pl.dome
	var inv := f.affine_inverse()
	var g := _shapes()
	# The front: the side of the plot towards the river road.
	var ga := Vector3.ZERO
	var gb := Vector3.ZERO
	for i in p.size():
		var a := inv * Vector3(p[i].x, 0, p[i].y)
		var b := inv * Vector3(p[(i + 1) % p.size()].x, 0, p[(i + 1) % p.size()].y)
		if a.z > 20.0 and b.z > 20.0 and a.distance_to(b) > 20.0:
			ga = a if a.x < b.x else b
			gb = b if a.x < b.x else a
	var along := (gb - ga).normalized()
	var gate := ga + along * (-ga.x / along.x)
	g.frame = f
	for i in p.size():
		var a := inv * Vector3(p[i].x, 0, p[i].y)
		var b := inv * Vector3(p[(i + 1) % p.size()].x, 0, p[(i + 1) % p.size()].y)
		var l := a.distance_to(b)
		if l < 0.5:
			continue
		var parts: Array = [[a, b]]
		if gate.distance_to(Geometry3D.get_closest_point_to_segment(gate, a, b)) < 0.3:
			var way := (b - a) / l
			parts = [[a, gate - way * 3.7], [gate + way * 3.7, b]]
		for q: Array in parts:
			var s: Vector3 = q[0]
			var t: Vector3 = q[1]
			var way := (t - s).normalized()
			var turn := atan2(-way.z, way.x)
			var n := maxi(1, roundi(s.distance_to(t) / 3.0))
			for k in n:
				var u := s.lerp(t, float(k) / n)
				var v := s.lerp(t, float(k + 1) / n)
				var m := (u + v) / 2
				var w := u.distance_to(v)
				g.block("wall", Vector3(w, 0.9, 0.2), m + Vector3.UP * 0.45, turn)
				for y: float in [0.3, 0.5, 0.7]:
					g.block("groove", Vector3(w - 0.3, 0.04, 0.215), m + Vector3.UP * y, turn)
				g.block("wall", Vector3(0.36, 1.95, 0.36), u + Vector3.UP * 0.97, turn)
				g.block("white", Vector3(0.46, 0.1, 0.46), u + Vector3.UP * 1.99, turn)
				for y: float in [1.05, 1.7]:
					g.bar("steel", u + Vector3.UP * y, v + Vector3.UP * y, 0.045)
				spikes(g, "steel", u, v, 0.9, 2.05, 0.17)
			pl.hard(f * Transform3D(Basis(Vector3.UP, turn), (s + t) / 2), Vector3(s.distance_to(t), 2.1, 0.3), Vector3(0, 1.05, 0))
	# The gate: two thick pillars, a flat beam, the wings stand open.
	for s: float in [-1.0, 1.0]:
		var at := gate + along * s * 3.9
		var turn := atan2(-along.z, along.x)
		g.block("wall", Vector3(0.9, 3.4, 0.9), at + Vector3.UP * 1.7, turn)
		g.block("white", Vector3(1.1, 0.2, 1.1), at + Vector3.UP * 3.5, turn)
		g.turned("glow", at + Vector3.UP * 3.6, [[0.08, 0.0], [0.2, 0.08], [0.25, 0.24], [0.18, 0.41], [0.0, 0.49]], 12)
		pl.hard(f, Vector3(0.95, 3.5, 0.95), at + Vector3.UP * 1.75)
		var wing := at - along * s * 0.5
		var end := wing + Vector3(-s * 0.4, 0, -3.0)
		for y: float in [0.2, 1.1, 1.9]:
			g.bar("iron", wing + Vector3.UP * y, end + Vector3.UP * y, 0.05)
		spikes(g, "iron", wing, end, 0.1, 2.1, 0.16)
		pl.hard(f * Transform3D(Basis.looking_at(end - wing), (wing + end) / 2), Vector3(0.1, 2.0, 3.0), Vector3(0, 1.0, 0))
	var bed := Vector3(0, 0, 25.0)
	# Drive, ring, a place for cars in the west.
	var y := Vector3.UP * 0.03
	g.quad("drive", gate - along * 3.5 + y, gate + along * 3.5 + y, Vector3(2.9, 0.03, 31.0), Vector3(-2.9, 0.03, 31.0))
	for i in 32:
		var a := TAU * i / 32
		var b := TAU * (i + 1) / 32
		var va := Vector3(sin(a), 0, cos(a))
		var vb := Vector3(sin(b), 0, cos(b))
		g.quad("drive", bed + va * 4.3 + y, bed + va * 9.4 + y, bed + vb * 9.4 + y, bed + vb * 4.3 + y)
	g.quad("drive", Vector3(-20.5, 0.028, 29.0), Vector3(-7.5, 0.028, 29.0), Vector3(-7.5, 0.028, 21.0), Vector3(-20.5, 0.028, 21.0))
	# Hedges.
	for s: float in [-1.0, 1.0]:
		_hedge(g, f, Vector3(s * 3.7, 0, 34.2), Vector3(s * 3.7, 0, gate.z - 4.2 - s * 1.2))
	for i in 24:
		var a := TAU * (i + 0.04) / 24
		var b := TAU * (i + 0.96) / 24
		var m := bed + Vector3(sin((a + b) / 2), 0, cos((a + b) / 2)) * 10.0
		if absf(m.x) < 4.6 or m.x < -7.0 and absf(m.z - 25.0) < 5.4:
			continue
		_hedge(g, f, bed + Vector3(sin(a), 0, cos(a)) * 10.0, bed + Vector3(sin(b), 0, cos(b)) * 10.0)
	# Round shrubs, cypresses, pots, beds of flowers.
	for q: Vector3 in [Vector3(-13.5, 0, 34), Vector3(13, 0, 33.5), Vector3(-15.5, 0, 38), Vector3(17, 0, 31), Vector3(12.5, 0, 17.5), Vector3(-13.5, 0, 17.5), Vector3(20, 0, 27), Vector3(-7.5, 0, 38.5), Vector3(8.2, 0, 36.6)]:
		g.turned("leaf2" if int(q.x) % 2 else "leaf", q, [[0.3, 0.0], [0.72, 0.3], [0.78, 0.65], [0.5, 1.05], [0.0, 1.2]], 10)
		pl.hard(f, Vector3(1.1, 1.0, 1.1), q + Vector3.UP * 0.5)
	for q: Vector3 in [Vector3(-6.2, 0, 41.0), Vector3(6.4, 0, 37.6), Vector3(-11.5, 0, 13.8), Vector3(11.5, 0, 13.8), Vector3(22.5, 0, 22), Vector3(-22, 0, 33)]:
		_tall_bush(g, q, 5.2 + fposmod(q.x, 1.7))
		pl.hard(f, Vector3(0.7, 3.0, 0.7), q + Vector3.UP * 1.5)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var q := Vector3(s * 4.55, 0, 14.8 + k * 1.15)
			g.turned("pot", q, [[0.16, 0.0], [0.25, 0.36], [0.28, 0.4], [0.0, 0.38]], 8)
			g.turned(["leaf", "leaf2"][k % 2], q + Vector3.UP * 0.36, [[0.14, 0.0], [0.32, 0.22], [0.2, 0.5], [0.0, 0.62]], 7)
			if k % 2 == 0:
				g.turned(["pink", "yellow", "orange"][k / 2], q + Vector3.UP * 0.8, [[0.0, 0.0], [0.13, 0.08], [0.0, 0.17]], 6)
	for k in 26:
		var q := Vector3(15.0 + (k % 9) * 0.62, 0.0, 22.6 + (k / 9) * 0.62)
		g.turned(["pink", "yellow", "orange"][k / 9], q + Vector3.UP * 0.3, [[0.0, -0.1], [0.17, 0.0], [0.0, 0.14]], 6)
		g.block("leaf", Vector3(0.44, 0.3, 0.44), q + Vector3.UP * 0.13)
	# A sundial and a ring of the heavens on the eastern lawn.
	var dial := Vector3(17.0, 0, 27.4)
	g.post("white", 1.1, 0.35, dial, 18)
	g.post("white", 0.4, 0.8, dial + Vector3.UP * 0.35, 12)
	for e: Array in [[Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.UP], [Vector3.RIGHT, Vector3(0, 0.45, 0.9)]]:
		for k in 14:
			var a := TAU * k / 14
			var b := TAU * (k + 1) / 14
			g.bar("gold", dial + Vector3.UP * 1.85 + (e[0] * cos(a) + e[1] * sin(a)) * 0.7, dial + Vector3.UP * 1.85 + (e[0] * cos(b) + e[1] * sin(b)) * 0.7, 0.045)
	pl.hard(f, Vector3(2.0, 1.6, 2.0), dial + Vector3.UP * 0.8)
	for q: Array in [[Vector3(-12.0, 0, 31.5), 0.6], [Vector3(12.0, 0, 21.0), -1.9], [Vector3(12.2, 0, 29.6), -1.2], [Vector3(-12.0, 0, 18.6), 1.9]]:
		var b := Basis(Vector3.UP, q[1])
		var at: Vector3 = q[0]
		g.block("wood", Vector3(1.7, 0.07, 0.45), at + Vector3.UP * 0.46, q[1])
		g.block("wood", Vector3(1.7, 0.36, 0.06), at + b * Vector3(0, 0.76, -0.22), q[1])
		for x: float in [-0.65, 0.65]:
			g.block("iron", Vector3(0.07, 0.46, 0.4), at + b * Vector3(x, 0.23, 0), q[1])
		pl.hard(f * Transform3D(b, at), Vector3(1.7, 0.9, 0.5), Vector3(0, 0.45, 0))
	for q: Vector3 in [Vector3(-5.2, 0, 35.0), Vector3(5.2, 0, 35.0), Vector3(-10.8, 0, 19.0), Vector3(10.9, 0, 25.0), Vector3(-19.5, 0, 30.2)]:
		g.post("iron", 0.06, 4.2, q, 7, 0.045)
		g.turned("glow", q + Vector3.UP * 4.2, [[0.05, 0.0], [0.3, 0.16], [0.33, 0.24], [0.0, 0.34]], 10)
		pl.hard(f, Vector3(0.2, 4.2, 0.2), q + Vector3.UP * 2.1)
	_put(g, "Campus", 210.0 if D19Detail.low() else 380.0)
	for q: Vector3 in [Vector3(-23, 0, -6), Vector3(-24, 0, -16), Vector3(-15, 0, -27), Vector3(-3, 0, -36), Vector3(-15, 0, -40), Vector3(2, 0, -46), Vector3(8, 0, -22), Vector3(-19.5, 0, 42), Vector3(21.5, 0, 17), Vector3(25, 0, 31.5), Vector3(-23.5, 0, 16)]:
		if Geometry2D.is_point_in_polygon(Vector2((f * q).x, (f * q).z), p):
			pl.city.tree(f * q)
	for q: Vector3 in [Vector3(-17, 0, 12.5), Vector3(17.5, 0, 12), Vector3(-10.5, 0, 41.5), Vector3(11.5, 0, 38.2), Vector3(24.5, 0, 25.5), Vector3(-22.6, 0, 25), Vector3(-8, 0, -20), Vector3(5, 0, -29)]:
		pl.city.palms.append(Transform3D(Basis(Vector3.UP, q.x).scaled(Vector3.ONE * (1.0 + fposmod(q.z, 0.4))), f * q))
	pl.parked.append([f * Vector3(-15.5, 0.05, 23.0), PI / 2, "car"])
	pl.parked.append([f * Vector3(-15.5, 0.05, 26.6), PI / 2, "van"])
	for q: Array in [[Vector3(-3.2, 0, 21.6), Vector3(0.2, 0, -1), "stand"], [Vector3(2.4, 0, 33.0), Vector3(-1, 0, 0), "talk"], [Vector3(1.4, 0, 33.0), Vector3(1, 0, 0), "talk"], [Vector3(15.4, 0, 29.0), Vector3(0.8, 0, -0.8), "phone"], [Vector3(-7.4, 0, 30.0), Vector3(0.4, 0, -0.5), "phone"], [gate + Vector3(5.4, 0, 0.6), Vector3(-1, 0, 0.4), "stand"]]:
		pl.stand(f, q[0], q[1], q[2])
	pl.spots["observatory"] = f * (gate + Vector3(0, 0.05, 2.6))
	pl.spots["garden"] = f * Vector3(0, 0.05, 35.5)


## A tower like a beehive with ribs and a golden point.
func _hive(g: D29Shapes, at: Vector3, r: float, h: float) -> void:
	var line := [[r, 0.0], [r * 1.05, h * 0.12], [r * 0.98, h * 0.35], [r * 0.8, h * 0.6], [r * 0.52, h * 0.82], [r * 0.24, h * 0.96], [0.0, h]]
	g.turned("white", at, line, 16)
	for y in 5:
		var q: Array = line[y]
		g.turned("groove", at + Vector3.UP * float(q[1]), [[float(q[0]) * 1.01, -0.04], [float(q[0]) * 1.05, 0.03], [float(q[0]) * 0.99, 0.1]], 16)
	for i in 8:
		var d := Vector3(cos(TAU * i / 8), 0, sin(TAU * i / 8))
		for j in 5:
			g.bar("white", at + d * float(line[j][0]) + Vector3.UP * float(line[j][1]), at + d * float(line[j + 1][0]) + Vector3.UP * float(line[j + 1][1]), r * 0.13)
	g.turned("gold", at + Vector3.UP * (h - 0.05), [[r * 0.24, 0.0], [r * 0.28, 0.1], [r * 0.1, 0.24], [r * 0.18, 0.5], [r * 0.05, 0.75], [0.0, 1.2]], 10)


func _temple() -> void:
	var s := D29Plan.site("temple2")
	if s.is_empty():
		return
	var f := D29Places.frame_of(s)
	var g := _shapes()
	g.frame = f
	var w := 7.6
	g.block("foot", Vector3(14.0, 1.0, 10.8), Vector3(0, 0.5, -1.6))
	g.block("groove", Vector3(14.2, 0.14, 11.0), Vector3(0, 1.05, -1.6))
	for i in 4:
		g.block("foot", Vector3(3.6, 0.25, 0.4), Vector3(0, 0.125 + i * 0.25, 5.4 - i * 0.4))
	# The hall with arches and pillars, the towers over it.
	g.block("white", Vector3(12.4, 3.6, 8.6), Vector3(0, 2.9, -2.2))
	for x in 5:
		g.post("white", 0.22, 3.4, Vector3(-5.6 + x * 2.8, 1.1, 2.7), 10)
		g.turned("groove", Vector3(-5.6 + x * 2.8, 1.1, 2.7), [[0.34, 0.0], [0.34, 0.2], [0.24, 0.34]], 10)
		g.turned("groove", Vector3(-5.6 + x * 2.8, 4.1, 2.7), [[0.24, 0.0], [0.38, 0.26], [0.38, 0.4]], 10)
	g.block("white", Vector3(12.8, 0.6, 9.6), Vector3(0, 4.8, -1.8))
	g.block("foot", Vector3(13.0, 0.16, 9.8), Vector3(0, 5.12, -1.8))
	for x in 4:      # pointed arches between the pillars
		var m := Vector3(-4.2 + x * 2.8, 4.5, 2.72)
		for k in 6:
			var a := -1.18 + 2.36 * k / 6.0
			var b := -1.18 + 2.36 * (k + 1) / 6.0
			g.quad("white", m + Vector3(a, -0.95 * absf(a / 1.18) ** 2.0, 0), m + Vector3(b, -0.95 * absf(b / 1.18) ** 2.0, 0), m + Vector3(b, 0.1, 0), m + Vector3(a, 0.1, 0), true)
	g.block("red", Vector3(2.0, 2.7, 0.1), Vector3(0, 2.4, 2.14))
	spikes(g, "gold", Vector3(-0.95, 0, 2.22), Vector3(0.95, 0, 2.22), 1.1, 3.7, 0.16)
	for x: float in [-4.2, 4.2]:
		g.block("glass", Vector3(1.3, 1.5, 0.08), Vector3(x, 2.8, 2.13))
	_hive(g, Vector3(0, 5.2, -3.0), 2.7, 6.6)
	for x: float in [-4.4, 4.4]:
		_hive(g, Vector3(x, 5.2, -0.4), 1.35, 3.1)
		_hive(g, Vector3(x, 5.2, -4.6), 1.35, 3.1)
	g.turned("white", Vector3(0, 5.2, 1.6), [[1.2, 0.0], [1.25, 0.4], [0.9, 1.0], [0.0, 1.5]], 12)
	# Wall and red iron gates towards the road.
	for x: float in [-1.0, 1.0]:
		g.block("white", Vector3(6.0, 0.8, 0.24), Vector3(x * 5.4, 0.4, w - 0.3))
		for k in 3:
			g.block("white", Vector3(0.45, 2.1, 0.45), Vector3(x * (2.3 + k * 3.0), 1.05, w - 0.3))
			g.turned("foot", Vector3(x * (2.3 + k * 3.0), 2.1, w - 0.3), [[0.32, 0.0], [0.26, 0.2], [0.0, 0.5]], 8)
		spikes(g, "red", Vector3(x * 2.5, 0, w - 0.3), Vector3(x * 8.3, 0, w - 0.3), 0.8, 1.9, 0.16)
		g.bar("red", Vector3(x * 2.5, 1.6, w - 0.3), Vector3(x * 8.3, 1.6, w - 0.3), 0.05)
	spikes(g, "red", Vector3(-2.1, 0, w - 0.3), Vector3(2.1, 0, w - 0.3), 0.1, 2.2, 0.14)
	for y: float in [0.2, 1.1, 2.0]:
		g.bar("red", Vector3(-2.1, y, w - 0.3), Vector3(2.1, y, w - 0.3), 0.06)
	for i in 11:      # marigolds between the pillars
		g.turned("orange", Vector3(-5.0 + i, 4.3 - 0.3 * sin(PI * fposmod(i * 0.5, 1.0)), 2.9), [[0.0, 0.0], [0.11, 0.09], [0.11, 0.17], [0.0, 0.26]], 6)
	_put(g, "WhiteTemple", 420.0)
	pl.hard(f, Vector3(16.8, 6.0, 14.8), Vector3(0, 3.0, 0.2), true)
	pl.spots["temple2"] = f * Vector3(0, 0.05, w + 1.6)
	pl.stand(f, Vector3(-1.4, 0, w + 0.8), Vector3(0, 0, -1), "stand")
	pl.stand(f, Vector3(3.4, 0, w + 0.9), Vector3(-1, 0, 0), "talk")
	pl.stand(f, Vector3(2.4, 0, w + 0.9), Vector3(1, 0, 0), "talk")


## Rows of windows on a wall in the frame: from x0 to x1, for each floor.
func _windows(g: D29Shapes, x0: float, x1: float, z: float, floors: int, y0: float, high: float, bay: float, mat := "glass", ledge := "white") -> void:
	var n := maxi(1, roundi((x1 - x0) / bay))
	var w := (x1 - x0) / n
	for y in floors:
		for i in n:
			var c := Vector3(x0 + (i + 0.5) * w, y0 + y * high + high * 0.52, z)
			g.quad(mat, c + Vector3(-w * 0.34, -high * 0.24, 0.02), c + Vector3(w * 0.34, -high * 0.24, 0.02), c + Vector3(w * 0.34, high * 0.24, 0.02), c + Vector3(-w * 0.34, high * 0.24, 0.02))
			g.block(ledge, Vector3(w * 0.8, 0.09, 0.36), c + Vector3(0, high * 0.28, 0.16))


func _court() -> void:
	var s := D29Plan.site("court2")
	if s.is_empty():
		return
	var f := D29Places.frame_of(s)
	var g := _shapes()
	g.frame = f
	var high := 3.9
	var top := high * 6
	g.block("white", Vector3(30.0, top, 13.0), Vector3(0, top / 2, -3.2))
	_windows(g, -14.6, 7.6, 3.3, 6, 0.0, high, 2.7)
	for y in 7:
		g.block("grey", Vector3(30.4, 0.3, 13.4), Vector3(0, y * high + (0.15 if y == 0 else 0.0), -3.2))
	for x in 5:
		g.block("white", Vector3(0.7, top, 0.9), Vector3(-14.6 + x * 5.55, top / 2, 3.5))
	# The corner of blue glass, a flat roof over it.
	g.block("blue", Vector3(7.0, top + 1.6, 7.4), Vector3(11.8, (top + 1.6) / 2, 0.4))
	for y in 12:
		g.block("steel", Vector3(7.1, 0.06, 7.5), Vector3(11.8, y * 2.0 + 1.0, 0.4))
	for x in 5:
		g.block("steel", Vector3(0.07, top + 1.6, 7.52), Vector3(8.4 + x * 1.7, (top + 1.6) / 2, 0.4))
	g.block("white", Vector3(9.0, 0.5, 9.4), Vector3(11.8, top + 1.9, 0.4))
	g.block("white", Vector3(30.0, 1.1, 0.25), Vector3(0, top + 0.5, 3.2))
	g.block("grey", Vector3(6.0, 2.8, 5.0), Vector3(-7, top + 1.4, -4))
	g.block("white", Vector3(9.0, 0.5, 4.0), Vector3(-1.0, 4.2, 5.2))
	for x: float in [-5.0, 3.0]:
		g.post("white", 0.28, 4.0, Vector3(x, 0, 6.8), 10)
	# A black gate in a white wall.
	for x: float in [-1.0, 1.0]:
		g.block("white", Vector3(12.4, 1.2, 0.24), Vector3(x * 10.4, 0.6, 9.6))
		spikes(g, "iron", Vector3(x * 4.3, 0, 9.6), Vector3(x * 16.5, 0, 9.6), 1.2, 2.3, 0.2)
		g.bar("iron", Vector3(x * 4.3, 2.0, 9.6), Vector3(x * 16.5, 2.0, 9.6), 0.05)
		g.block("white", Vector3(0.8, 3.0, 0.8), Vector3(x * 4.0, 1.5, 9.6))
	for y: float in [0.25, 1.2, 2.2]:
		g.bar("iron", Vector3(-3.6, y, 9.6), Vector3(3.6, y, 9.6), 0.08)
	spikes(g, "iron", Vector3(-3.6, 0, 9.6), Vector3(3.6, 0, 9.6), 0.1, 2.5, 0.14)
	_put(g, "CourtHouse", 600.0)
	pl.hard(f, Vector3(33.0, 6.0, 0.4), Vector3(0, 3.0, 9.6), true)
	pl.hard(f, Vector3(32.0, 6.0, 19.0), Vector3(0, 3.0, -0.2), true)
	for q: Array in [[Vector3(-7, 0, 11.0), Vector3(1, 0, 0), "talk"], [Vector3(-6, 0, 11.0), Vector3(-1, 0, 0), "talk"], [Vector3(6, 0, 11.1), Vector3(0, 0, 1), "phone"]]:
		pl.stand(f, q[0], q[1], q[2])


func _police() -> void:
	var s := D29Plan.site("police")
	if s.is_empty():
		return
	var f := D29Places.frame_of(s)
	var g := _shapes()
	g.frame = f
	var high := 3.6
	g.block("grey", Vector3(22.0, high * 3, 8.4), Vector3(0, high * 1.5, -2.5))
	_windows(g, -10.8, 10.8, 1.7, 3, 0.0, high, 2.4, "glass", "grey")
	for x in 19:
		if absf(-10.8 + x * 1.2) > 2.2:
			g.block("brown", Vector3(0.12, high * 2 - 0.3, 0.7), Vector3(-10.8 + x * 1.2, high * 2, 2.0))
	for y: float in [high, high * 2, high * 3]:
		g.block("white", Vector3(22.6, 0.35, 9.4), Vector3(0, y, -2.2))
	g.block("white", Vector3(6.0, 0.3, 3.4), Vector3(0, 3.2, 3.2))
	for x: float in [-2.7, 2.7]:
		g.post("lavender", 0.24, 3.1, Vector3(x, 0, 4.6), 10)
	g.block("glass", Vector3(3.0, 2.4, 0.1), Vector3(0, 1.3, 1.76))
	for x: float in [-1.0, 1.0]:      # a wall of flat bars between lavender pillars
		for k in 4:
			g.block("lavender", Vector3(0.5, 1.9, 0.5), Vector3(x * (3.0 + k * 3.2), 0.95, 6.5))
		for y in 6:
			g.block("grey", Vector3(9.6, 0.16, 0.12), Vector3(x * 7.8, 0.25 + y * 0.27, 6.5))
	_put(g, "Station", 420.0)
	pl.hard(f, Vector3(25.6, 5.0, 13.4), Vector3(0, 2.5, 0.1), true)


## Five small shops under one tin roof; two are shut.
func _row() -> void:
	var s := D29Plan.site("shops5")
	if s.is_empty():
		return
	var f := D29Places.frame_of(s)
	var g := _shapes()
	g.frame = f
	g.block("plaster", Vector3(20.0, 3.3, 0.2), Vector3(0, 1.65, -3.3))
	for k in 6:
		g.block("plaster", Vector3(0.24, 3.3, 5.4), Vector3(-9.88 + k * 3.95, 1.65, -0.6))
	g.quad("tin", Vector3(-10.4, 3.0, 3.5), Vector3(10.4, 3.0, 3.5), Vector3(10.4, 4.1, -3.6), Vector3(-10.4, 4.1, -3.6), true)
	g.block("wood", Vector3(20.6, 0.12, 0.1), Vector3(0, 2.96, 3.4))
	for k in 6:
		g.bar("wood", Vector3(-9.9 + k * 3.95, 0, 3.2), Vector3(-9.9 + k * 3.95, 3.0, 3.2), 0.1)
	for k in 5:
		var x := -7.9 + k * 3.95
		D29Sides.board_(g, [2, 4, 3, 11, 0][k], Vector3(x - 1.5, 2.42, 2.3), Vector3(x + 1.5, 2.42, 2.3), 0.62)
		g.block("wood", Vector3(3.6, 0.1, 0.1), Vector3(x, 2.4, 2.24))
		if k in [1, 3]:
			g.block(["shutter", "shutter2"][k / 2], Vector3(3.6, 2.4, 0.06), Vector3(x, 1.2, 2.1))
			continue
		g.block("wood", Vector3(2.6, 0.9, 0.6), Vector3(x + 0.4, 0.45, 1.7))
		D29Sides.square_(g, 0, Vector3(x - 1.7, 1.0, -3.15), Vector3(x + 1.7, 1.0, -3.15), 1.6)
		D29Sides.square_(g, 0, Vector3(x - 1.4, 1.5, 2.2), Vector3(x - 0.7, 1.5, 2.2), 0.85)
		for q in 6:
			g.post(["pink", "yellow", "orange", "green", "white"][(q + k) % 5], 0.1, 0.26, Vector3(x - 0.6 + q * 0.38, 0.9, 1.65), 6)
		pl.stand(f, Vector3(x + 0.4, 0, 0.7), Vector3(0, 0, 1), "stand")
		pl.stand(f, Vector3(x + 0.2, 0, 3.0), Vector3(0, 0, -1), "stand")
	_put(g, "CornerShops", 260.0)
	pl.hard(f, Vector3(20.4, 4.0, 5.6), Vector3(0, 2.0, -0.7))
	pl.spots["shops5"] = f * Vector3(0, 0.05, 4.6)


## Floodlights at the corners of the field.
func _masts() -> void:
	var g := _shapes()
	var c := Vector3(-38, 0, -4)
	for q: Vector3 in [Vector3(4.0, 0, -62), Vector3(-98.0, 0, -29), Vector3(-72.0, 0, 50.0), Vector3(22.0, 0, 6.0)]:
		var to := (c - q).normalized()
		var p := q + to * 2.4
		var b := Basis(to.cross(Vector3.UP), Vector3.UP, -to)
		g.post("steel", 0.24, 19.0, p, 9, 0.12)
		g.box("stone", Vector3(1.0, 0.6, 1.0), p + Vector3.UP * 0.3, b)
		for y in 3:
			g.box("steel", Vector3(3.2, 0.09, 0.09), p + Vector3.UP * (17.2 + y * 0.8), b)
			for x in 4:
				g.box("iron", Vector3(0.52, 0.5, 0.2), p + b * Vector3(-1.2 + x * 0.8, 17.2 + y * 0.8, -0.16), b)
				g.box("glow", Vector3(0.44, 0.42, 0.04), p + b * Vector3(-1.2 + x * 0.8, 17.2 + y * 0.8, -0.28), b)
		pl.city.solid(Vector3(0.5, 6.0, 0.5), p + Vector3.UP * 3.0)
	_put(g, "Floodlights", 500.0)
