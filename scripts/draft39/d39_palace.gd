class_name D39Palace
extends RefCounted
## The buildings upgrade, step 5: the palace in carved stone ([d39_palace]). Only looks: nothing here is solid, D22Palace stays as it is.
##   scalloped arches in doors, windows, between the posts of the corridors and the pillars of the halls
##   half columns, sunshades on brackets, pilasters, ledges, battlements, small towers with domes, bays with lattice on the middle building
## `big` is seen from everywhere, `fine` only near ([d39_palace] seen, seen_low); what is inside goes into the palace's own meshes.
## Arches stay above a man's head, ledges leave out ladders, pipes and jumps, nothing below 2.4 m stands out more than 0.13 m.

const H := D22Plan.STORY
const UP := Vector3.UP
## A ledge from the side: [out, up].
const LEDGE := [Vector2(0, -0.66), Vector2(0.11, -0.6), Vector2(0.14, -0.44), Vector2(0.3, -0.3), Vector2(0.32, -0.22), Vector2(0.4, -0.18), Vector2(0.4, -0.07), Vector2(0.0, -0.01)]
const EAVE := [Vector2(-0.05, -0.02), Vector2(0.42, -0.16), Vector2(0.42, -0.1), Vector2(-0.05, 0.12)]
## Half of a dome from the side, for a radius of 1.
const DOME := [Vector2(1.0, 0.0), Vector2(1.13, 0.22), Vector2(1.13, 0.5), Vector2(0.96, 0.84), Vector2(0.62, 1.14), Vector2(0.26, 1.36), Vector2(0.08, 1.52), Vector2(0.14, 1.62), Vector2(0.05, 1.74), Vector2(0.0, 2.05)]

static var _low := false


static func on() -> bool:
	return Config.has_value("d39_palace", "enabled") and bool(Config.value("d39_palace", "enabled"))


static func _v(key: String) -> Variant:
	return Config.value("d39_palace", key)


## Stone, wood and concrete with the photo grain of the other places instead of one flat colour.
static func materials(p: D22Palace, only: Array = []) -> void:
	_low = D19Detail.low()
	for e: Array in [["trim", "stone", 0], ["stone", "stone", 0], ["carve", "carve", 0], ["dome", "dome", 0], ["wood", "wood", 3], ["concrete", "concrete", 2], ["slab", "concrete", 2], ["trim2", "concrete", 2]]:
		if not only.is_empty() and not e[0] in only:
			continue
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/d39_stone.gdshader")
		D27Place._known.append(weakref(m))
		D27Place._fill(m)
		var c: Color = _v(e[1])
		if e[0] in ["slab", "trim2"]:
			c = c.darkened(0.18 if e[0] == "slab" else 0.32)
		m.set_shader_parameter("tint", c)
		m.set_shader_parameter("grain", [Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1)][e[2]])
		p._mats[e[0]] = m
	if only.is_empty():
		(p._mats["wallout"] as ShaderMaterial).set_shader_parameter("outside", 1.0)


# --- shapes -----------------------------------------------------------------------------------------------------------

## A flat piece with four corners that shows towards `n`.
static func quad(g: D22Boxes, mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	if not g._lists.has(mat):
		g._lists[mat] = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array()]
	var l: Array = g._lists[mat]
	var m := (c - a).cross(d - b)
	if m.dot(n) < 0.0:
		var t := b
		b = d
		d = t
		m = -m
	m = m.normalized()
	var i: int = l[0].size()
	l[0].append_array(PackedVector3Array([a, b, c, d]))
	l[1].append_array(PackedVector3Array([m, m, m, m]))
	l[2].append_array(PackedInt32Array([i, i + 2, i + 1, i, i + 3, i + 2]))


## The upper part of an opening from u0 to u1: below a pointed arch of small round bows, above straight (y1). v0, v1: its two faces.
static func arch(g: D22Boxes, mat: String, way: String, u0: float, u1: float, v0: float, v1: float, y0: float, y1: float, bows := 7, rim := 0.1, face := 0.0) -> void:
	var n := bows * (2 if _low or face != 0.0 else 3)      # (face: a picture of an arch on a wall, only its outer side)
	var a := minf(v0, v1)
	var b := maxf(v0, v1)
	var side := D22Palace._p(way, 0, 1, 0)
	var last := Vector2(u0, y0)
	for k in range(1, n + 1):
		var t := float(k) / n
		var x := absf(2.0 * t - 1.0)
		var s := (1.0 - pow(x, 1.9)) * 0.78 + (1.0 - x) * 0.22
		var y := y0 + (y1 - rim - y0) * clampf(s + 0.075 * absf(sin(t * bows * PI)) * minf(1.0, s * 6.0), 0.0, 1.0)
		var q := Vector2(lerpf(u0, u1, t), y)
		for f: Array in [[a, -side], [b, side]]:
			if face * (f[1] as Vector3).dot(side) < 0.0:
				continue
			quad(g, mat, D22Palace._p(way, last.x, f[0], last.y), D22Palace._p(way, q.x, f[0], q.y), D22Palace._p(way, q.x, f[0], y1), D22Palace._p(way, last.x, f[0], y1), f[1])
		quad(g, mat, D22Palace._p(way, last.x, a, last.y), D22Palace._p(way, q.x, a, q.y), D22Palace._p(way, q.x, b, q.y), D22Palace._p(way, last.x, b, last.y), Vector3.DOWN)
		last = q


## A moulding along a side: `line` = its shape seen from the end. At a real corner (c0, c1) it is cut so that the next side meets it.
static func strip(g: D22Boxes, mat: String, way: String, u0: float, u1: float, v: float, o: float, y: float, line: Array, k := 1.0, c0 := false, c1 := false) -> void:
	var out := D22Palace._p(way, 0, o, 0)
	var along := D22Palace._p(way, 1, 0, 0)
	for i in line.size() - 1:
		var a: Vector2 = line[i] * k
		var b: Vector2 = line[i + 1] * k
		var n := (out * (b.y - a.y) - UP * (b.x - a.x))
		quad(g, mat, D22Palace._p(way, u0 - (a.x if c0 else 0.0), v + o * a.x, y + a.y), D22Palace._p(way, u1 + (a.x if c1 else 0.0), v + o * a.x, y + a.y),
			D22Palace._p(way, u1 + (b.x if c1 else 0.0), v + o * b.x, y + b.y), D22Palace._p(way, u0 - (b.x if c0 else 0.0), v + o * b.x, y + b.y), n)
	for e: Array in [[u0, c0, -1.0], [u1, c1, 1.0]]:      # the cut ends
		if e[1]:
			continue
		for i in range(1, line.size() - 1):
			var t: Array = [line[0], line[i], line[i + 1]].map(func(q: Vector2) -> Vector3: return D22Palace._p(way, e[0], v + o * q.x * k, y + q.y * k))
			quad(g, mat, t[0], t[1], t[2], t[0].lerp(t[2], 0.5), along * e[2])


## Round a rectangle.
static func ring(g: D22Boxes, mat: String, r: Rect2, y: float, line: Array, k := 1.0) -> void:
	for s: Array in _sides(r):
		strip(g, mat, s[1], s[2], s[3], s[4], s[5], y, line, k, true, true)


## [side, along, from, to, where its face is, which way is out]
static func _sides(r: Rect2) -> Array:
	return [["N", "x", r.position.x, r.end.x, r.position.y, -1.0], ["S", "x", r.position.x, r.end.x, r.end.y, 1.0], ["W", "z", r.position.y, r.end.y, r.position.x, -1.0], ["E", "z", r.position.y, r.end.y, r.end.x, 1.0]]


static func turned(g: D22Boxes, mat: String, line: Array, at: Vector3, r: float, seg: int) -> void:
	var rows: Array = []
	for i in seg + 1:
		var a := -TAU * i / seg
		rows.append(PackedVector3Array(line.map(func(q: Vector2) -> Vector3: return at + Vector3(cos(a) * q.x * r, q.y * r, sin(a) * q.x * r))))
	g.grid(rows, func(_r: int, _c: int) -> String: return mat)


static func dome(g: D22Boxes, at: Vector3, r: float) -> void:
	var seg := 10 if _low else 14 if r < 0.7 else 20
	turned(g, "carve", [Vector2(1.0, -0.42), Vector2(1.0, -0.12), Vector2(1.28, -0.06), Vector2(1.28, 0.0), Vector2(0.98, 0.03)], at, r, seg)
	turned(g, "dome", DOME, at, r, seg)


## What is left of from..to when the gaps [middle, width] are cut out.
static func _rest(from: float, to: float, gaps: Array) -> Array:
	var out := [[from, to]]
	for q: Array in gaps:
		var a: float = q[0] - q[1] / 2
		var b: float = q[0] + q[1] / 2
		var next: Array = []
		for e: Array in out:
			if b <= e[0] or a >= e[1]:
				next.append(e)
				continue
			if a > e[0] + 0.05:
				next.append([e[0], a])
			if b < e[1] - 0.05:
				next.append([b, e[1]])
		out = next
	return out


static func merlons(g: D22Boxes, way: String, u0: float, u1: float, v: float, y: float, h := 0.36) -> void:
	var n := int((u1 - u0) / 0.62)
	if n < 1:
		return
	var side := D22Palace._p(way, 0, 1, 0)
	var along := D22Palace._p(way, 1, 0, 0)
	for k in n:
		var c := u0 + (u1 - u0) * (k + 0.5) / n
		var w := 0.23
		var f: Array = [Vector2(-w, 0), Vector2(w, 0), Vector2(w, h * 0.55), Vector2(0, h), Vector2(-w, h * 0.55)]
		for q: float in [-0.07, 0.07]:
			var e: Array = f.map(func(a: Vector2) -> Vector3: return D22Palace._p(way, c + a.x, v + q, y + a.y))
			quad(g, "carve", e[0], e[1], e[2], e[4], side * q)
			quad(g, "carve", e[4], e[2], e[3], (e[3] as Vector3).lerp(e[4], 0.5), side * q)
		for i in range(1, 5):
			var a: Vector2 = f[i]
			var b: Vector2 = f[(i + 1) % 5]
			var m := (a + b) / 2 - Vector2(0, h * 0.3)
			quad(g, "carve", D22Palace._p(way, c + a.x, v - 0.07, y + a.y), D22Palace._p(way, c + b.x, v - 0.07, y + b.y), D22Palace._p(way, c + b.x, v + 0.07, y + b.y), D22Palace._p(way, c + a.x, v + 0.07, y + a.y), along * m.x + UP * m.y)


static func _bracket(g: D22Boxes, mat: String, way: String, u: float, v: float, o: float, y: float, out: float, high: float) -> void:
	var line := [Vector2(0, -high), Vector2(out * 0.35, -high * 0.62), Vector2(out * 0.5, -high * 0.25), Vector2(out, -high * 0.12), Vector2(out, 0)]
	strip(g, mat, way, u - 0.055, u + 0.055, v, o, y, line)


## A half column on a wall.
static func _column(g: D22Boxes, way: String, u: float, v: float, o: float, y0: float, y1: float) -> void:
	var b := func(w: float, d: float, a: float, e: float) -> void:
		var p := D22Palace._p(way, u - w, v, a)
		var q := D22Palace._p(way, u + w, v + o * d, e)
		g.box("carve", (q - p).abs(), (p + q) / 2)
	b.call(0.1, 0.13, y0, y0 + 0.16)
	b.call(0.1, 0.13, y1 - 0.14, y1)
	if _low:
		b.call(0.06, 0.09, y0 + 0.16, y1 - 0.14)
	else:
		g.cyl("carve", 0.068, y1 - y0 - 0.3, D22Palace._p(way, u, v + o * 0.05, (y0 + y1) / 2), "y", 8, 0.055)


static func _show(p: D22Palace, named: String, big: D22Boxes, fine: D22Boxes, thin: D22Boxes) -> void:
	for e: Array in [[big, "big", 0.0], [thin, "thin", 0.0], [fine, "fine", float(_v("seen_low" if _low else "seen"))]]:
		var m := MeshInstance3D.new()
		m.mesh = (e[0] as D22Boxes).mesh(p._mats)
		if m.mesh.get_surface_count() == 0:
			m.free()
			continue
		m.name = "%s_%s39" % [named, e[1]]
		m.layers = 1 | 4
		if e[2] > 0.0:
			m.visibility_range_end = e[2]
		if e[0] != big:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(m)


# --- the palace -------------------------------------------------------------------------------------------------------

## After D22Palace._house. `openings`: [along, side, out, [middle, width, sill, top], y, level]; `gaps`: where the wall round the roof is open.
static func house(p: D22Palace, i: int, openings: Array, gaps: Dictionary, chimneys: Array) -> void:
	var big := D22Boxes.new()
	var fine := D22Boxes.new()
	var thin := D22Boxes.new()      # seen from everywhere, without a shadow
	var r := D22Plan.rect(i)
	var top := D22Plan.top(i)
	var fort := i == D22Fort.HOUSE
	var two := top > H + 1.0
	var at_side := {}
	for s: Array in _sides(r):
		at_side[s[0]] = s
	var ways := {"N": [], "S": [], "W": [], "E": []}      # ladders and pipes
	for q: Array in D22Plan.LADDERS:
		if q[0] == i:
			ways[q[1]].append([float(q[2]), 1.5])
	var porches := {"N": [], "S": [], "W": [], "E": []}
	for q: Array in D22Plan.BALCONIES:
		if q[0] == i:
			porches[q[1]].append([float(q[2]) + 0.55, 4.7])
			ways[q[1]].append([float(q[2]) + 2.0, 1.5])
	for e: Array in openings:
		var s: Array = at_side[e[1]]
		var way: String = e[0]
		var o: float = e[2]
		var v: float = s[4]
		var h: Array = e[3]
		var y: float = e[4]
		if h[2] > 2.0:      # (slits of the middle building)
			continue
		var w: float = h[1] / 2
		var wide: bool = h[1] > 4.0
		arch(big if wide else fine, "carve", way, h[0] - w, h[0] + w, v - o * 0.16, v + o * 0.045, y + h[3] - (1.15 if wide else 0.62 if h[2] > 0.0 else 0.72), y + h[3], 9 if wide else 7 if h[1] > 2.0 else 5)
		var free := func(half: float) -> bool: return not (ways[e[1]] as Array).any(func(q: Array) -> bool: return absf(q[0] - h[0]) < half + 0.5)
		if free.call(w + 0.3):
			for q: float in [-1.0, 1.0]:
				_column(fine, way, h[0] + q * (w + 0.19), v, o, y + maxf(h[2] - 0.05, 0.02), y + h[3] + 0.1)
		if wide or not free.call(w + 0.42) or (e[5] == 0 and (porches[e[1]] as Array).any(func(q: Array) -> bool: return absf(q[0] - h[0]) < q[1] / 2 + w + 0.4)):
			continue
		# The sunshade: a slab of stone that hangs down a little, on two brackets.
		strip(fine, "carve", way, h[0] - w - 0.38, h[0] + w + 0.38, v, o, y + h[3] + 0.34, [Vector2(0, -0.05), Vector2(0.52, -0.2), Vector2(0.52, -0.14), Vector2(0, 0.06)])
		for q: float in [-1.0, 1.0]:
			_bracket(fine, "carve", way, h[0] + q * (w + 0.19), v, o, y + h[3] + 0.24, 0.4, 0.36)
	for s: Array in _sides(r):
		var way: String = s[1]
		var o: float = s[5]
		var from: float = s[2]
		var to: float = s[3]
		var v: float = s[4]
		var open_: Array = (gaps.get(s[0], []) as Array).map(func(q: Array) -> Array: return [q[0], q[1] + 0.3])
		# The ledge under the roof, its brackets, the edge of the low wall, battlements on the high roofs.
		for e: Array in _rest(from, to, open_ + ways[s[0]]):
			strip(big, "carve", way, e[0], e[1], v, o, top, LEDGE, 1.35 if fort else 1.0, e[0] == from, e[1] == to)
			var n := int((e[1] - e[0]) / 1.35)
			for k in n:
				_bracket(fine, "carve", way, e[0] + (e[1] - e[0]) * (k + 0.5) / n, v, o, top - 0.42, 0.27, 0.42)
		var low_wall := 1.0 if fort else 0.8
		for e: Array in _rest(from, to, gaps.get(s[0], [])):
			var a := D22Palace._p(way, e[0], v + o * 0.05, top + low_wall - 0.06)
			var b := D22Palace._p(way, e[1], v - o * 0.32, top + low_wall + 0.03)
			big.box("carve", (b - a).abs(), (a + b) / 2)
			if two:
				merlons(thin, way, e[0] + 0.3, e[1] - 0.3, v - o * 0.13, top + low_wall + 0.03)
		if fort:
			continue
		# Pilasters between the windows.
		var n := int((to - from) / 4.0)
		for k in range(1, n):
			var u := from + (to - from) * k / n
			var stop := func(q: Array) -> bool: return absf(q[0] - u) < q[1] / 2 + 0.35
			if (ways[s[0]] as Array).any(stop) or (porches[s[0]] as Array).any(stop):
				continue
			if openings.any(func(e: Array) -> bool: return e[1] == s[0] and absf(e[3][0] - u) < e[3][1] / 2 + 0.5):
				continue
			for l in roundi(top / H):
				var a := D22Palace._p(way, u - 0.17, v, l * H + 0.02)
				var b := D22Palace._p(way, u + 0.17, v + o * 0.075, (l + 1) * H - 0.42)
				big.box("carve", (b - a).abs(), (a + b) / 2)
	# Corners: a pilaster, over it a small tower with a dome.
	for x: float in [r.position.x, r.end.x]:
		for z: float in [r.position.y, r.end.y]:
			var o := Vector3(-1.0 if x == r.position.x else 1.0, 0, -1.0 if z == r.position.y else 1.0)
			var a := Vector3(x, 0, z) + o * 0.09
			var b := Vector3(x, top - 0.6, z) - o * 0.27
			big.box("carve", (b - a).abs(), (a + b) / 2)
			if (gaps.get("N" if o.z < 0.0 else "S", []) as Array).any(func(q: Array) -> bool: return absf(q[0] - x) < q[1] / 2 + 0.7) or (gaps.get("W" if o.x < 0.0 else "E", []) as Array).any(func(q: Array) -> bool: return absf(q[0] - z) < q[1] / 2 + 0.7):
				continue
			var t := 0.62 if fort else 0.4 if two else 0.28
			var c := Vector3(x, top, z) + o * (t - 0.42)
			var high := 1.9 if fort else 1.25 if two else 0.9
			big.cyl("carve", t * 0.86, high + 0.5, c + UP * (high - 0.5) / 2, "y", 8)
			dome(big, c + UP * (high + t * 0.42), t)
	if fort:
		_fort(big, fine, r)
	else:
		_stair_house(big, i, r, top)
		for c: Vector3 in chimneys:
			ring(big, "carve", Rect2(c.x - 0.5, c.z - 0.5, 1, 1), top + 1.9, EAVE, 0.7)
			dome(big, Vector3(c.x, top + 2.12, c.z), 0.46)
	_show(p, "house%d" % i, big, fine, thin)


## The little house over the stairs: eaves and three domes. (Its roof is too high to climb.)
static func _stair_house(g: D22Boxes, i: int, r: Rect2, y: float) -> void:
	if not D22Plan.HOUSES[i][7]:
		return
	var on_x := r.size.x >= r.size.y
	var uv := func(u: float, v: float) -> Vector2: return r.position + (Vector2(u, v) if on_x else Vector2(v, u))
	var s: Array = D22Palace.STAIR
	var a: Vector2 = uv.call(s[0] - 0.4, 0.0)
	var b: Vector2 = uv.call(s[1] + 0.3, s[3] + 0.7)
	ring(g, "carve", Rect2(a, b - a), y + 2.7, EAVE, 0.8)
	for k: Array in [[0.5, 0.78], [0.16, 0.5], [0.84, 0.5]]:
		var c := Vector2(lerpf(a.x, b.x, k[0]) if on_x else (a.x + b.x) / 2, (a.y + b.y) / 2 if on_x else lerpf(a.y, b.y, k[0]))
		dome(g, Vector3(c.x, y + 2.75 + 0.42 * k[1], c.y), k[1])


## The middle building: a great dome over its stairs and bays with lattice before the barred windows.
static func _fort(big: D22Boxes, fine: D22Boxes, r: Rect2) -> void:
	var m := D22Fort.ROOM
	var y := D22Fort.TOP + 3.06
	ring(big, "carve", m.grow(0.3), y, EAVE, 1.1)
	big.cyl("carve", 2.3, 0.7, Vector3(m.get_center().x, y + 0.35, m.get_center().y), "y", 8 if _low else 12)
	dome(big, Vector3(m.get_center().x, y + 1.5, m.get_center().y), 2.0)
	for x: float in [m.position.x + 0.45, m.end.x - 0.45]:
		for z: float in [m.position.y + 0.45, m.end.y - 0.45]:
			dome(big, Vector3(x, y + 0.4, z), 0.45)
	for s: Array in _sides(r):
		var way: String = s[1]
		var n := int((s[3] - s[2]) / 6.0)
		for k in n:
			var c: float = s[2] + (s[3] - s[2]) * (k + 0.5) / n
			for l in 2:
				var y0: float = [H + 1.2, 2 * H + 1.0][l]
				if (k + l) % 2 == 0:
					_bay(big, fine, way, c, s[4], s[5], y0 - 0.35)
				else:
					strip(big, "carve", way, c - 1.15, c + 1.15, s[4], s[5], y0 + 2.3, [Vector2(0, -0.05), Vector2(0.52, -0.2), Vector2(0.52, -0.14), Vector2(0, 0.06)])
					for q: float in [-1.0, 1.0]:
						_bracket(fine, "carve", way, c + q * 1.0, s[4], s[5], y0 + 2.2, 0.4, 0.36)


## A bay on a wall: a foot of carved steps, a low wall, posts with arches, a roof with a dome.
static func _bay(big: D22Boxes, fine: D22Boxes, way: String, c: float, v: float, o: float, y: float) -> void:
	var w := 1.15
	var out := 0.72
	var b := func(g: D22Boxes, u0: float, u1: float, v0: float, v1: float, y0: float, y1: float) -> void:
		var p := D22Palace._p(way, c + u0, v + o * v0, y + y0)
		var q := D22Palace._p(way, c + u1, v + o * v1, y + y1)
		g.box("carve", (q - p).abs(), (p + q) / 2)
	for k in 4:      # the foot
		var f := 0.3 + 0.22 * k
		b.call(big, -w * (0.35 + 0.2 * k), w * (0.35 + 0.2 * k), -0.05, out * f, -0.66 + k * 0.15, -0.5 + k * 0.15)
	b.call(big, -w - 0.06, w + 0.06, -0.05, out + 0.06, -0.08, 0.04)
	b.call(big, -w, w, out - 0.08, out, 0.04, 0.6)
	b.call(big, -w - 0.03, w + 0.03, out - 0.11, out + 0.03, 0.6, 0.68)
	for q: float in [-1.0, 1.0]:
		b.call(big, q * w - (0.08 if q > 0.0 else 0.0), q * w + (0.0 if q > 0.0 else 0.08), 0.0, out, 0.04, 0.6)
		b.call(big, q * w - (0.12 if q > 0.0 else 0.0), q * w + (0.0 if q > 0.0 else 0.12), out - 0.12, out, 0.6, 2.35)
		arch(fine, "carve", "z" if way == "x" else "x", minf(v, v + o * (out - 0.1)), maxf(v, v + o * (out - 0.1)), c + q * w, c + q * (w - 0.08), y + 1.7, y + 2.35, 3)
	b.call(big, -0.05, 0.05, out - 0.1, out, 0.6, 2.35)
	for q: float in [-1.0, 0.0]:
		arch(big, "carve", way, c + q * w + 0.05, c + (q + 1.0) * w - 0.05, v + o * (out - 0.09), v + o * out, y + 1.72, y + 2.35, 5)
	b.call(big, -w, w, 0.0, out, 2.35, 2.47)
	var a := D22Palace._p(way, c - w, v - o * 0.1, 0)
	var e := D22Palace._p(way, c + w, v + o * out, 0)
	var rect := Rect2(minf(a.x, e.x), minf(a.z, e.z), absf(a.x - e.x), absf(a.z - e.z))
	ring(big, "carve", rect, y + 2.52, EAVE, 0.7)
	dome(big, D22Palace._p(way, c, v + o * 0.2, y + 2.75), 0.5)


## A roofed corridor: arches between its posts, a ledge along its roof.
static func corridor(p: D22Palace, c: Array) -> void:
	var g := p._out as D22Boxes
	var r := Rect2(c[0], c[1], c[2], c[3])
	var way: String = c[4]
	var long := r.size.x if way == "x" else r.size.y
	var a := r.position.x if way == "x" else r.position.y
	var n := roundi(long / 3.7)
	for s: Array in _sides(r):
		if s[1] != way:
			continue
		var v: float = s[4] - s[5] * 0.3
		for i in n:
			arch(g, "carve", way, a + long * i / n + (0.16 if i else 0.0), a + long * (i + 1) / n - (0.16 if i < n - 1 else 0.0), v - 0.09, v + 0.09, 2.75, H - 0.3, 7)
		for e: Array in _rest(a, a + long, [[a + long * 0.5, 2.6]]):
			strip(g, "carve", way, e[0], e[1], s[4], s[5], H, LEDGE, 0.6)


## Between the pillars of a hall.
static func hall(p: D22Palace, i: int, l: int) -> void:
	var g := p._in as D22Boxes
	var hole := D22Plan.rect(i).grow(-D22Palace.HALL_DEEP)
	var y := l * H
	for s: Array in _sides(hole):
		var n := maxi(roundi((s[3] - s[2]) / 6.5), 1)
		for k in n:
			arch(g, "carve", s[1], s[2] + (s[3] - s[2]) * k / n + 0.22, s[2] + (s[3] - s[2]) * (k + 1) / n - 0.22, s[4] - 0.1, s[4] + 0.1, y + 2.75, y + H - D22Palace.FLAT, 9)


## The door of a room to the corridor inside.
static func door(p: D22Palace, way: String, v: float, h: Array, y: float) -> void:
	if not _low:
		arch(p._in as D22Boxes, "trim", way, h[0] - h[1] / 2 + 0.05, h[0] + h[1] / 2 - 0.05, v - 0.07, v + 0.07, y + h[3] - 0.6, y + h[3] - 0.05, 5)


## The wall round everything: a row of blind arches to the courts, battlements, at the gate two towers.
static func outer(p: D22Palace) -> void:
	var a := D22Plan.AREA
	var w := D22Plan.WALL_WIDE
	var big := D22Boxes.new()
	var fine := D22Boxes.new()
	var thin := D22Boxes.new()      # seen from everywhere, without a shadow
	for s: Array in _sides(a):
		merlons(thin, s[1], s[2] + 0.2, s[3] - 0.2, s[4] - s[5] * 0.15, H + 0.9)
		var x := D22Palace._p(s[1], s[2], s[4] + s[5] * 0.05, H + 0.84)
		var z := D22Palace._p(s[1], s[3], s[4] - s[5] * 0.35, H + 0.92)
		big.box("carve", (z - x).abs(), (x + z) / 2)
		var south: bool = s[0] == "S"
		for e: Array in _rest(s[2], s[3], [[0.0, 7.5]] if south else []):
			strip(big, "carve", s[1], e[0], e[1], s[4], s[5], H, LEDGE, 1.0, e[0] == s[2], e[1] == s[3])
			_blind(thin, s[1], e[0], e[1], s[4], s[5])
	for s: Array in _sides(a.grow(-w)):
		var steps: Array = [[0.0, 5.4]] if s[0] == "S" else []
		for l: Array in D22Plan.WALL_LADDERS:
			if l[0] == s[0]:
				steps.append([float(l[1]), 1.6])
		for e: Array in _rest(s[2], s[3], steps):
			strip(fine, "carve", s[1], e[0], e[1], s[4], -s[5], H, LEDGE, 0.55)
			_blind(thin, s[1], e[0], e[1], s[4], -s[5])
	var z1 := a.end.y
	arch(big, "carve", "x", -2.5, 2.5, z1 - 0.3, z1 + 0.08, 2.35, 3.7, 9)
	arch(big, "carve", "x", -2.5, 2.5, z1 - w - 0.06, z1 - w + 0.3, 2.35, 3.7, 9)
	for q: float in [-1.0, 1.0]:
		var c := Vector3(q * 3.7, 0, z1 + 0.75)
		big.cyl("carve", 1.0, H + 2.2, c + UP * (H + 2.2) / 2, "y", 8 if _low else 12)
		for y: float in [1.2, H]:
			big.cyl("carve", 1.1, 0.2, c + UP * y, "y", 8 if _low else 12)
		dome(big, c + UP * (H + 2.6), 1.0)
	_show(p, "wall", big, fine, thin)


static func _blind(g: D22Boxes, way: String, from: float, to: float, v: float, o: float) -> void:
	var n := roundi((to - from) / 5.0)
	for k in n:
		var a := from + (to - from) * k / n
		var b := from + (to - from) * (k + 1) / n
		arch(g, "carve", way, a + 0.2, b - 0.2, v, v + o * 0.07, 2.5, 3.72, 7, 0.1, o)
		for u: float in [a + 0.1, b - 0.1]:
			var x := D22Palace._p(way, u - 0.1, v, 0.0)
			var z := D22Palace._p(way, u + 0.1, v + o * 0.09, 3.76)
			g.box("carve", (z - x).abs(), (x + z) / 2)


## The shut palace as one sees it from the island (D24Island._closed_palace): `z` = the front of its wall, `g` = the middle of its gate.
static func closed(p: D22Palace, z: float, g: float) -> void:
	materials(p, ["carve", "dome"])
	var big := D22Boxes.new()
	var fine := D22Boxes.new()
	var thin := D22Boxes.new()
	merlons(thin, "x", -70, 62, z - 0.6, 7.0, 0.7)
	for e: Array in [[-70.0, g - 6.0], [g + 6.0, 62.0]]:
		strip(big, "carve", "x", e[0], e[1], z, 1.0, 7.0, LEDGE)
		_blind(thin, "x", e[0], e[1], z, 1.0)
	arch(big, "carve", "x", g - 4.0, g + 4.0, z - 0.35, z + 0.1, 3.7, 5.7, 9)
	for e: Array in [[-48, 24, 13], [-20, 20, 17], [10, 26, 14], [42, 22, 12]]:
		var r := Rect2(e[0] - e[1] / 2.0, z - 20.0, e[1], 14.0)
		var h: float = e[2]
		ring(big, "carve", r.grow(0.6), h + 0.2, EAVE, 1.4)
		for x: float in [r.position.x, r.end.x]:
			big.cyl("carve", 0.7, h + 2.0, Vector3(x, h / 2 + 1.0, r.end.y), "y", 8)
			dome(big, Vector3(x, h + 2.35, r.end.y), 0.8)
		merlons(thin, "x", r.position.x + 1.0, r.end.x - 1.0, r.end.y, h + 0.25, 0.7)
		for l in int(h / 4.4):
			for k in int(e[1] / 3.2):
				var u := r.position.x + 1.6 + k * 3.2
				var y := 2.4 + l * 4.4
				if y < 5.0:      # (behind the wall)
					continue
				arch(thin, "carve", "x", u - 0.66, u + 0.66, r.end.y + 0.06, r.end.y + 0.16, y + 0.2, y + 1.0, 5, 0.1, 1.0)
				strip(thin, "carve", "x", u - 0.85, u + 0.85, r.end.y, 1.0, y + 1.22, [Vector2(0, -0.05), Vector2(0.52, -0.2), Vector2(0.52, -0.14), Vector2(0, 0.06)])
	for x: float in [-34.0, 26.0]:
		big.cyl("carve", 3.7, 0.5, Vector3(x, 21.6, z - 14), "y", 16)
		turned(big, "dome", DOME, Vector3(x, 21.8, z - 14), 3.4, 16 if _low else 28)
	_show(p, "closed", big, fine, thin)
