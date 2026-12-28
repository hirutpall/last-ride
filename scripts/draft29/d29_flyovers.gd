class_name D29Flyovers
extends Node3D
## Draft 29.1: the flyovers. Each one with all its arms is ONE deck: the strips of its roads (the plan: deck = true) are put together
## to one outline (`_outline`), corners where an arm comes in are rounded, and every point gets its height from the roads beside it
## (`height`). So there is no gap, no step and no wall across a road where two of them meet, and a ramp ends flat on the ground.
##   _top     the way on it and the underside, small pieces on ramps, big ones where it is level
##   _rims    parapets all along the outline, only open where a ramp meets the ground
##   _road    per road: lines, divider, lamps, girders, piers, the wall under a ramp where one can no longer walk under it
## Solid is just what one sees. Numbers: [d29_city] pier_every, deck_end.

const HIGH := 0.95      # of the parapet
const THICK := 0.9
const BLOCK := 64.0
const OPEN := 2.6       # from this height on one can walk underneath
const COLOURS := {"tar": Color(0.27, 0.268, 0.262, D29Look.TAR), "side": Color(0.62, 0.61, 0.58, D24Boxes.ROOF), "low": Color(0.5, 0.49, 0.47, D24Boxes.ROOF), "line": Color(0.78, 0.77, 0.72, D24Boxes.PLAIN),
	"rim": Color(0.7, 0.55, 0.16, D24Boxes.PLAIN), "dark": Color(0.1, 0.1, 0.1, D24Boxes.PLAIN), "white_": Color(0.8, 0.79, 0.75, D24Boxes.PLAIN), "art0": Color(0.85, 0.66, 0.12, 1.0), "art1": Color(0.42, 0.3, 0.6, 1.0), "art2": Color(0.7, 0.16, 0.14, 1.0), "art3": Color(0.24, 0.5, 0.2, 1.0), "art4": Color(0.2, 0.46, 0.66, 1.0),
	"foot": Color(0.42, 0.395, 0.345, D29Look.TAR), "lamp": Color(0.42, 0.45, 0.47, D24Boxes.PLAIN)}

var piers := 0
var groups := 0
var _roads: Array = []      # {r, pts, w, group, len (metres from its beginning)}
var _hash := {}             # Vector3i(x, z, group) of 16 m -> [[road, number of the piece]]
var _ground: Array = []     # [box, points, road] of the roads on the ground
var _parts := {}            # Vector2i -> D29Shapes
var _solid := D29Shapes.new().paints(COLOURS)
var _feet: PackedVector3Array = []


var _city: D29City


func build(city: D29City) -> void:
	_city = city
	for r: Dictionary in D29Plan.d["roads"]:
		var pts := D29Plan.line(r)
		if r["k"] == "hill":      # (the road up Sarania Hill: D29Views)
			continue
		if r["deck"]:
			var l := PackedFloat32Array([0.0])
			for i in range(1, pts.size()):
				l.append(l[-1] + pts[i].distance_to(pts[i - 1]))
			_roads.append({"r": r, "pts": pts, "w": float(r["w"]), "group": -1, "len": l})
		else:
			var box := Rect2(Vector2(pts[0].x, pts[0].z), Vector2.ZERO)
			for p in pts:
				box = box.expand(Vector2(p.x, p.z))
			_ground.append([box.grow(float(r["w"]) / 2 + 2.0), pts, r])
	_group()
	for i in _roads.size():
		var pts: PackedVector3Array = _roads[i]["pts"]
		for k in range(1, pts.size()):
			var done := {}
			for t: float in [0.0, 0.5, 1.0]:
				var p := pts[k - 1].lerp(pts[k], t)
				for x: int in [-1, 0, 1]:
					for z: int in [-1, 0, 1]:
						done[Vector3i(floori(p.x / 16.0) + x, floori(p.z / 16.0) + z, _roads[i]["group"])] = true
			for key: Vector3i in done:
				if not _hash.has(key):
					_hash[key] = []
				_hash[key].append([i, k])
	for n in groups:
		var o := _outline(n)
		_top(n, o)
		_rims(n, o)
	for i in _roads.size():
		_road(city, i)
		_noses(i)
	for k: Vector2i in _parts:
		var m := (_parts[k] as D29Shapes).node(0.0, not D19Detail.low())
		m.name = "Deck_%d_%d" % [k.x, k.y]
		m.visibility_range_end = D29City.pair("deck_end")
		add_child(m)
	city.solid_faces(_solid.faces())
	print("[D29Flyovers] %d roads in %d flyovers, %d piers (d29_flyovers.gd build)" % [_roads.size(), groups, piers])
	_parts.clear()
	_solid = null


## Roads that begin or end on another one belong together.
func _group() -> void:
	for i in _roads.size():
		if _roads[i]["group"] < 0:
			_roads[i]["group"] = groups
			groups += 1
		for j in _roads.size():
			if i == j:
				continue
			var pts: PackedVector3Array = _roads[i]["pts"]
			var other: PackedVector3Array = _roads[j]["pts"]
			for e: Vector3 in [pts[0], pts[-1]]:
				var near := false
				for k in range(1, other.size()):
					var q := Geometry3D.get_closest_point_to_segment(e, other[k - 1], other[k])
					near = near or absf(q.y - e.y) < 1.0 and Vector2(q.x - e.x, q.z - e.z).length() < 2.5 and e.y > 1.0
				if near and _roads[j]["group"] != _roads[i]["group"]:
					var old: int = _roads[j]["group"]
					if old < 0:
						_roads[j]["group"] = _roads[i]["group"]
					else:
						for q: Dictionary in _roads:
							if q["group"] == old:
								q["group"] = _roads[i]["group"]
	var names := {}
	for q: Dictionary in _roads:
		if not names.has(q["group"]):
			names[q["group"]] = names.size()
		q["group"] = names[q["group"]]
	groups = names.size()


static func _ccw(p: PackedVector2Array) -> PackedVector2Array:
	if Geometry2D.is_polygon_clockwise(p):
		p = p.duplicate()
		p.reverse()
	return p


## [the outline, [the holes in it]]
func _outline(n: int) -> Array:
	var all := PackedVector2Array()
	var holes: Array = []
	var left := _roads.filter(func(q: Dictionary) -> bool: return q["group"] == n)
	left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["len"][-1] > b["len"][-1])
	while not left.is_empty():
		var took := false
		for q: Dictionary in left:
			var f := PackedVector2Array()
			for p: Vector3 in q["pts"]:
				f.append(Vector2(p.x, p.z))
			for e: int in [0, -1]:      # (up there a little further, so that it reaches into the next one)
				if (q["pts"] as PackedVector3Array)[e].y > 1.0:
					f[e] += (f[e] - f[1 if e == 0 else -2]).normalized() * 2.0
			var s: PackedVector2Array = _ccw(Geometry2D.offset_polyline(f, q["w"] / 2, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT)[0])
			if all.is_empty():
				all = s
			else:
				var m := Geometry2D.merge_polygons(all, s)
				var outer := m.filter(func(p: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(p))
				if outer.size() > 1:
					continue      # (it does not touch it yet: a later one)
				var keep: Array = m.filter(func(p: PackedVector2Array) -> bool: return Geometry2D.is_polygon_clockwise(p)).map(_ccw)
				for h: PackedVector2Array in holes:
					keep.append_array(Geometry2D.clip_polygons(h, s).map(_ccw))
				holes = keep
				all = outer[0]
			left.erase(q)
			took = true
			break
		if not took:
			push_warning("[D29Flyovers] a deck does not touch its flyover: %s" % left[0]["r"]["name"])
			break
	# Round corners where one road comes into the other; a sliver of a hole is closed.
	var wide := Geometry2D.offset_polygon(all, 6.0, Geometry2D.JOIN_ROUND)
	var back := Geometry2D.offset_polygon(_ccw(wide[0]), -6.0, Geometry2D.JOIN_ROUND)
	all = _ccw(back[0])
	var round_: Array = []
	for h: PackedVector2Array in holes:
		for q: PackedVector2Array in Geometry2D.offset_polygon(h, -1.5, Geometry2D.JOIN_ROUND):
			round_.append_array(Geometry2D.offset_polygon(_ccw(q), 1.5, Geometry2D.JOIN_ROUND).map(_ccw))
	return [all, round_]


## How high flyover `n` is at that place.
func height(n: int, x: float, z: float) -> float:
	var sum := 0.0
	var all := 0.0
	var best := {}
	var p := Vector2(x, z)
	for e: Array in _hash.get(Vector3i(floori(x / 16.0), floori(z / 16.0), n), []):
		var pts: PackedVector3Array = _roads[e[0]]["pts"]
		var a := pts[e[1] - 1]
		var b := pts[e[1]]
		var u := Vector2(a.x, a.z)
		var v := Vector2(b.x, b.z)
		var q := Geometry2D.get_closest_point_to_segment(p, u, v)
		var d := q.distance_to(p)
		if not best.has(e[0]) or d < best[e[0]][0]:
			best[e[0]] = [d, lerpf(a.y, b.y, u.distance_to(q) / maxf(u.distance_to(v), 0.01))]
	for i: int in best:
		var k := 1.0 / pow(float(best[i][0]) / float(_roads[i]["w"]) + 0.03, 4.0)
		sum += k * float(best[i][1])
		all += k
	return sum / all + 0.03 if all > 0.0 else 0.03


func _part(p: Vector3) -> D29Shapes:
	var k := Vector2i(floori(p.x / BLOCK), floori(p.z / BLOCK))
	if not _parts.has(k):
		_parts[k] = D29Shapes.new().paints(COLOURS)
	return _parts[k]


# --- the way on it ---------------------------------------------------------------------------------------------------------------------

func _top(n: int, o: Array) -> void:
	var box := Rect2((o[0] as PackedVector2Array)[0], Vector2.ZERO)
	for p: Vector2 in o[0]:
		box = box.expand(p)
	for x in range(floori(box.position.x / BLOCK), floori(box.end.x / BLOCK) + 1):
		for z in range(floori(box.position.y / BLOCK), floori(box.end.y / BLOCK) + 1):
			for p: PackedVector2Array in _cut([o[0]], o[1], Rect2(x * BLOCK, z * BLOCK, BLOCK, BLOCK)):
				for u in 4:
					for v in 4:
						var r := Rect2(x * BLOCK + u * 16.0, z * BLOCK + v * 16.0, 16.0, 16.0)
						for q: PackedVector2Array in _cut([p], [], r):
							var level := true
							for e in q:
								level = level and absf(height(n, e.x, e.y) - 6.43) < 0.004
							if level:
								_piece(n, q)
								continue
							for i in 16:
								for s: PackedVector2Array in _cut([q], [], Rect2(r.position + Vector2(i % 4, i / 4) * 4.0, Vector2.ONE * 4.0)):
									_piece(n, s)


static func _cut(from: Array, holes: Array, r: Rect2) -> Array:
	var sq := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var out: Array = []
	for p: PackedVector2Array in from:
		out.append_array(Geometry2D.intersect_polygons(p, sq))
	for h: PackedVector2Array in holes:
		var next: Array = []
		for p: PackedVector2Array in out:
			var got := Geometry2D.clip_polygons(p, h)
			if got.size() > 1 and got.any(func(q: PackedVector2Array) -> bool: return Geometry2D.is_polygon_clockwise(q)):
				# (the hole lies wholly inside: cut in two through its middle first)
				var m := h[0].x
				for q in h:
					m = maxf(m, q.x)
				m = (m + h[0].x) / 2
				for half: Rect2 in [Rect2(r.position, Vector2(m - r.position.x, r.size.y)), Rect2(m, r.position.y, r.end.x - m, r.size.y)]:
					for q: PackedVector2Array in Geometry2D.intersect_polygons(p, PackedVector2Array([half.position, Vector2(half.end.x, half.position.y), half.end, Vector2(half.position.x, half.end.y)])):
						next.append_array(Geometry2D.clip_polygons(q, h))
			else:
				next.append_array(got)
		out = next
	return out


func _piece(n: int, p: PackedVector2Array) -> void:
	var t := Geometry2D.triangulate_polygon(p)
	var y := PackedFloat32Array()
	for q in p:
		y.append(height(n, q.x, q.y))
	for i in range(0, t.size(), 3):
		var a := Vector3(p[t[i]].x, y[t[i]], p[t[i]].y)
		var b := Vector3(p[t[i + 1]].x, y[t[i + 1]], p[t[i + 1]].y)
		var c := Vector3(p[t[i + 2]].x, y[t[i + 2]], p[t[i + 2]].y)
		var turn := (b.x - a.x) * (c.z - a.z) - (b.z - a.z) * (c.x - a.x)
		if absf(turn) < 0.0005:
			continue
		if turn > 0.0:
			var x := b
			b = c
			c = x
		var g := _part(a)
		for s: D29Shapes in [g, _solid]:
			s.tri("tar", a, b, c)
			if s == g:      # (Draft 33: at its foot it has the colour of the road it comes from, higher up its own)
				var m := s._c.size() - 4
				for k in 4:
					var up := clampf([a, b, c, c][k].y / 1.6, 0.0, 1.0)
					var col: Color = COLOURS["foot"]
					s._c[m + k] = Color(lerpf(col.r, s._c[m + k].r, up), lerpf(col.g, s._c[m + k].g, up), lerpf(col.b, s._c[m + k].b, up), s._c[m + k].a)
			if minf(a.y, minf(b.y, c.y)) > OPEN - 0.6:
				var d := Vector3.DOWN * THICK
				s.tri("low", a + d, c + d, b + d)


## How high the parapet is where the deck lies at `y`: up to its full height within a few metres (Draft 33; before, it rose out of the
## road like a blade).
static func _low_end(y: float) -> float:
	return HIGH * smoothstep(0.1, 0.5, y)


func _striped(n: int, a: Vector3, b: Vector3, in_: Vector3) -> void:
	var g := _part(a)
	var out_ := -in_.normalized() * 0.015
	var many := maxi(1, roundi(a.distance_to(b) / 0.5))
	for q in many:
		var p0 := a.lerp(b, float(q) / many)
		var p1 := a.lerp(b, float(q + 1) / many)
		for off: Vector3 in [out_, in_ - out_]:
			g.quad("rim" if q % 2 else "dark", p0 + off, p1 + off, p1 + off + Vector3.UP * _low_end(p1.y), p0 + off + Vector3.UP * _low_end(p0.y), true)


## Where a ramp leaves the ground: hatched wedges on the road before the tips of its parapets, so that one sees where the ways part.
func _noses(i: int) -> void:
	var pts: PackedVector3Array = _roads[i]["pts"]
	var w: float = _roads[i]["w"]
	for e: int in [0, 1]:
		var p := pts[0] if e == 0 else pts[-1]
		if p.y > 0.1:
			continue
		var way := ((pts[1] - pts[0]) if e == 0 else (pts[-2] - pts[-1])) * Vector3(1, 0, 1)
		way = way.normalized()
		var side := way.cross(Vector3.UP)
		for s: float in [1.0, -1.0]:
			var tip := p + side * s * (w / 2 - 0.15) + Vector3.UP * 0.045
			if not _city.on_road(tip + side * s * 1.2) > 0.6:      # (a footpath lies beside it: nothing parts there)
				continue
			var g := _part(tip)
			for k in 9:
				var a := tip - way * (k * 1.5 + 0.2)
				if _city.on_road(a) < 0.5:
					break
				var half := 1.05 * (1.0 - k / 9.5)
				g.quad("line", a - side * half - way * 0.5, a - side * half, a + way * 0.5, a + way * 0.0, true)
				g.quad("line", a + way * 0.0, a + way * 0.5, a + side * half, a + side * half - way * 0.5, true)


# --- the parapets -----------------------------------------------------------------------------------------------------------------------------

func _rims(n: int, o: Array) -> void:
	for k in 1 + (o[1] as Array).size():
		var p: PackedVector2Array = o[0] if k == 0 else o[1][k - 1]
		var line := PackedVector2Array()
		for i in p.size():
			var a := p[i]
			var b := p[(i + 1) % p.size()]
			if a.distance_to(b) < 0.02:
				continue
			for j in maxi(1, ceili(a.distance_to(b) / 4.0)):
				line.append(a.lerp(b, float(j) / maxi(1, ceili(a.distance_to(b) / 4.0))))
		var m := line.size()
		var in_ := PackedVector2Array()
		var y := PackedFloat32Array()
		for i in m:      # (anticlockwise in x, z: the deck lies on that side; round a hole on the other)
			var u := (line[i] - line[(i + m - 1) % m]).normalized()
			var v := (line[(i + 1) % m] - line[i]).normalized()
			var t := (u + v).normalized() if (u + v).length() > 0.3 else v
			var s := Vector2(-t.y, t.x) * (1.0 if k == 0 else -1.0)
			in_.append(s * 0.28 / clampf(t.dot(v), 0.5, 1.0))
			y.append(height(n, line[i].x, line[i].y))
		for i in m:
			var j := (i + 1) % m
			if y[i] < 0.13 and y[j] < 0.13:      # the mouth of a ramp
				continue
			if _low_end(y[i]) > 0.02 and _low_end(y[j]) > 0.02 and minf(y[i], y[j]) < 0.55:      # (Draft 33: yellow and black where it begins)
				_striped(n, Vector3(line[i].x, y[i], line[i].y), Vector3(line[j].x, y[j], line[j].y), Vector3(in_[i].x, 0, in_[i].y))
			var a := Vector3(line[i].x, y[i], line[i].y)
			var b := Vector3(line[j].x, y[j], line[j].y)
			var ia := a + Vector3(in_[i].x, 0, in_[i].y)
			var ib := b + Vector3(in_[j].x, 0, in_[j].y)
			if k > 0:
				var x := a
				a = b
				b = x
				x = ia
				ia = ib
				ib = x
			var ua := Vector3.UP * _low_end(a.y)
			var ub := Vector3.UP * _low_end(b.y)
			var fa := Vector3(0, -THICK if a.y > OPEN and b.y > OPEN else -a.y - 0.2, 0)
			var fb := Vector3(0, -THICK if a.y > OPEN and b.y > OPEN else -b.y - 0.2, 0)
			var g := _part(a)
			for s: D29Shapes in [g, _solid]:
				s.quad("side", a + fa, b + fb, b + ub, a + ua)
				s.quad("side", ib, ia, ia + ua, ib + ub)
				s.quad("side", a + ua, b + ub, ib + ub, ia + ua)
			if ua.y > 0.9 and ub.y > 0.9:
				var mid := (a + ia) / 2
				var mib := (b + ib) / 2
				g.quad("lamp", mid + ua + Vector3.UP * 0.22, mib + ub + Vector3.UP * 0.22, mib + ub + Vector3.UP * 0.3, mid + ua + Vector3.UP * 0.3, true)
				g.bar("lamp", mid + ua, mid + ua + Vector3.UP * 0.3, 0.06)
				if D29Grounds.on():      # Draft 30: black and white at the foot, the wall above it painted in waves (Prithu), as it is there
					var way := (ib - ia).normalized()
					var off := (ia - a).normalized() * 0.012
					var many := maxi(1, roundi(ia.distance_to(ib) / 0.9))
					for q in many:
						var c0 := ia.lerp(ib, float(q) / many) + off
						var c1 := ia.lerp(ib, float(q + 1) / many) + off
						g.quad("white_" if (q + i * many) % 2 else "dark", c1, c0, c0 + ua * 0.42 + way * 0.12, c1 + ua * 0.42 + way * 0.12)
					if _mural(a):
						for q in 3:
							var c0 := ia.lerp(ib, q / 3.0) + off
							var c1 := ia.lerp(ib, (q + 1) / 3.0) + off
							var k0 := 0.42 + 0.3 * (0.5 + 0.5 * sin((ia.x + q * 1.4) * 0.9))
							var k1 := 0.42 + 0.3 * (0.5 + 0.5 * sin((ia.x + q * 1.4 + 1.4) * 0.9))
							var one := posmod(floori((ia.x + ia.z) / 11.0) + q / 2, 5)
							g.quad("art%d" % one, c1 + ua * 0.42, c0 + ua * 0.42, c0 + ua * k0, c1 + ua * k1)
							g.quad("art%d" % ((one + 2) % 5), c1 + ua * k1, c0 + ua * k0, c0 + ua * 0.99, c1 + ua * 0.99)
				elif i % 2 == 0:
					var off := (ia - a).normalized() * 0.012
					g.quad("rim", ib + ub * 0.35 + off, ia + ua * 0.35 + off, ia + ua * 0.6 + off, ib + ub * 0.6 + off)


# --- what belongs to each road -------------------------------------------------------------------------------------------------------------------

## In another road of the same flyover (its middle line nearer than half its width + `more`)?
func _in_other(i: int, p: Vector3, more: float) -> bool:
	for e: Array in _hash.get(Vector3i(floori(p.x / 16.0), floori(p.z / 16.0), _roads[i]["group"]), []):
		if e[0] == i:
			continue
		var pts: PackedVector3Array = _roads[e[0]]["pts"]
		var a := pts[e[1] - 1]
		var b := pts[e[1]]
		if Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a.x, a.z), Vector2(b.x, b.z)).distance_to(Vector2(p.x, p.z)) < float(_roads[e[0]]["w"]) / 2 + more:
			return true
	return false


## The place `s` metres from the beginning of road `i`: [place, the way it goes there (level)].
func _at(i: int, s: float) -> Array:
	var l: PackedFloat32Array = _roads[i]["len"]
	var pts: PackedVector3Array = _roads[i]["pts"]
	var k := clampi(l.bsearch(s), 1, l.size() - 1)
	var p := pts[k - 1].lerp(pts[k], clampf((s - l[k - 1]) / maxf(l[k] - l[k - 1], 0.01), 0.0, 1.0))
	var a := pts[maxi(k - 2, 0)]
	var b := pts[mini(k + 1, pts.size() - 1)]
	return [p, ((b - a) * Vector3(1, 0, 1)).normalized()]


func _road(city: D29City, i: int) -> void:
	var w: float = _roads[i]["w"]
	var n: int = _roads[i]["group"]
	var long: float = (_roads[i]["len"] as PackedFloat32Array)[-1]
	var one: bool = _roads[i]["r"]["one"]
	var spot := func(s: float, x: float, up: float) -> Vector3:
		var e := _at(i, s)
		var p: Vector3 = e[0] + (e[1] as Vector3).cross(Vector3.UP) * x
		p.y = height(n, p.x, p.z) + up
		return p
	var strip := func(s0: float, s1: float, x: float, half: float, mat: String, up: float) -> void:
		var a: Vector3 = spot.call(s0, x, up)
		var b: Vector3 = spot.call(s1, x, up)
		var c: Vector3 = (_at(i, s0)[1] as Vector3).cross(Vector3.UP) * half
		var d: Vector3 = (_at(i, s1)[1] as Vector3).cross(Vector3.UP) * half
		_part(a).quad(mat, a - c, a + c, b + d, b - d)
	var step := 4.0
	var many := int(long / step)
	for k in many:
		var s := k * step
		var p: Vector3 = _at(i, s + 2.0)[0]
		if p.y < 0.06:
			continue
		var near := _in_other(i, p, 1.0)
		for x: float in [-w / 2 + 0.62, w / 2 - 0.62]:
			var a: Vector3 = spot.call(s, x, 0.0)
			var b: Vector3 = spot.call(s + step, x, 0.0)
			if not _in_other(i, a, 1.2) and not _in_other(i, b, 1.2):
				strip.call(s, s + step, x, 0.07, "line", 0.02)
		if near:
			continue
		if w > 11.0:
			if k % 2 == 0:
				for x: float in [-w / 4, w / 4]:
					strip.call(s, s + 3.0, x, 0.06, "line", 0.02)
			# The divider: open where another road comes in and at the foot of a ramp.
			if p.y > 1.2 and not _in_other(i, p, 16.0):
				var a: Vector3 = spot.call(s, 0.0, 0.0)
				var b: Vector3 = spot.call(s + step, 0.0, 0.0)
				var c := (b - a).normalized().cross(Vector3.UP).normalized()
				for g: D29Shapes in [_part(a), _solid]:
					for q: float in [1.0, -1.0]:
						var u := [a + c * q * 0.26, b + c * q * 0.26, b + c * q * 0.12 + Vector3.UP * 0.62, a + c * q * 0.12 + Vector3.UP * 0.62]
						if q < 0.0:
							u = [u[1], u[0], u[3], u[2]]
						g.quad("side", u[0], u[1], u[2], u[3])
					g.quad("side", a + c * 0.12 + Vector3.UP * 0.62, b + c * 0.12 + Vector3.UP * 0.62, b - c * 0.12 + Vector3.UP * 0.62, a - c * 0.12 + Vector3.UP * 0.62)
					g.quad("rim", a - c * 0.26, a + c * 0.26, a + c * 0.12 + Vector3.UP * 0.62, a - c * 0.12 + Vector3.UP * 0.62, true)
					g.quad("rim", b + c * 0.26, b - c * 0.26, b - c * 0.12 + Vector3.UP * 0.62, b + c * 0.12 + Vector3.UP * 0.62, true)
		elif not one and k % 2 == 0:
			strip.call(s, s + 2.6, 0.0, 0.06, "line", 0.02)
	# Girders under it, a joint across it every 24 m.
	for k in int(long / 8.0):
		var a := _at(i, k * 8.0)
		var b := _at(i, minf((k + 1) * 8.0, long))
		if minf(a[0].y, b[0].y) < OPEN + 0.4:
			continue
		for q: float in ([-0.32, 0.0, 0.32] if w > 11.0 else [-0.24, 0.24]):
			var d := Vector3.DOWN * (THICK + 0.32)
			_part(a[0]).bar("low", a[0] + (a[1] as Vector3).cross(Vector3.UP) * w * q + d, b[0] + (b[1] as Vector3).cross(Vector3.UP) * w * q + d, 1.0, 0.7)
		if k % 3 == 0 and not _in_other(i, a[0], 1.0):
			var c := (a[1] as Vector3).cross(Vector3.UP) * (w / 2 - 0.3)
			_part(a[0]).quad("dark", a[0] - c - a[1] * 0.07 + Vector3.UP * 0.05, a[0] + c - a[1] * 0.07 + Vector3.UP * 0.05, a[0] + c + a[1] * 0.07 + Vector3.UP * 0.05, a[0] - c + a[1] * 0.07 + Vector3.UP * 0.05)
	# The wall under a ramp where it gets too low to walk under.
	for s in range(2, int(long)):
		var a: Vector3 = _at(i, s - 1.0)[0]
		var b: Vector3 = _at(i, s)[0]
		if (a.y < OPEN) != (b.y < OPEN):
			var way: Vector3 = _at(i, s)[1]
			var c := way.cross(Vector3.UP) * (w / 2 - 0.02)
			var top := Vector3.UP * (minf(a.y, b.y) - 0.1)
			var f := Vector3(b.x, 0, b.z)
			_part(b).quad("side", f - c, f + c, f + c + top, f - c + top, true)
			city.solid(Vector3(w, top.y, 0.5), f + top / 2, Basis(way.cross(Vector3.UP), Vector3.UP, -way))
	# Lamps: double ones over the divider, else at the left rim.
	for k in int(long / 32.0):
		var s := 16.0 + k * 32.0
		var e := _at(i, s)
		if e[0].y < 1.5 or _in_other(i, e[0], 17.0):
			continue
		var x: float = 0.0 if w > 11.0 else -w / 2 + 0.14
		var p: Vector3 = spot.call(s, x, 0.55)
		var g := _part(p)
		var side := (e[1] as Vector3).cross(Vector3.UP)
		g.post("lamp", 0.09, 7.4, p, 6, 0.05)
		for q: float in ([1.0, -1.0] if w > 11.0 else [1.0]):
			g.bar("lamp", p + Vector3.UP * 7.3, p + Vector3.UP * 7.7 + side * q * 1.9, 0.08)
			g.block("line", Vector3(0.6, 0.1, 0.24), p + Vector3.UP * 7.68 + side * q * 2.0)
	var every := float(Config.value("d29_city", "pier_every"))
	var s := 8.0
	while s < long:
		var e := _at(i, s)
		var p: Vector3 = e[0]
		var ok := false
		for off: float in [0.0, 5.0, -5.0, 9.0, -9.0]:      # (a road crosses underneath: a little further)
			e = _at(i, clampf(s + off, 0.0, long))
			p = e[0]
			if p.y > 3.0 and _pier_fits(p) and not Array(_feet).any(func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.z - p.z).length() < 11.0):
				ok = true
				break
		if ok:
			_pier(city, p, e[1], w)
		s += every


func _pier(city: D29City, p: Vector3, way: Vector3, w: float) -> void:
	_feet.append(p)
	var g := _part(p)
	var h := p.y - THICK - 1.35
	var bas := Basis(way.cross(Vector3.UP), Vector3.UP, -way)
	var foot := Vector3(p.x, 0, p.z)
	g.box("side", Vector3(1.7, h, 1.2), foot + Vector3.UP * h / 2, bas)
	g.box("rim", Vector3(1.74, 0.55, 1.24), foot + Vector3.UP * 0.8, bas)
	g.box("dark", Vector3(1.74, 0.25, 1.24), foot + Vector3.UP * 1.2, bas)
	g.frame = Transform3D(bas, foot + Vector3.UP * h)
	var x0 := w * 0.42
	for z: float in [0.65, -0.65]:
		g.quad("side", Vector3(-0.85, -0.3, z), Vector3(0.85, -0.3, z), Vector3(x0, 0.72, z), Vector3(-x0, 0.72, z), true)
		g.quad("side", Vector3(-x0, 0.72, z), Vector3(x0, 0.72, z), Vector3(x0, 1.05, z), Vector3(-x0, 1.05, z), true)
	for x: float in [1.0, -1.0]:
		g.quad("side", Vector3(x * 0.85, -0.3, 0.65), Vector3(x * 0.85, -0.3, -0.65), Vector3(x * x0, 0.72, -0.65), Vector3(x * x0, 0.72, 0.65), true)
		g.quad("side", Vector3(x * x0, 0.72, 0.65), Vector3(x * x0, 0.72, -0.65), Vector3(x * x0, 1.05, -0.65), Vector3(x * x0, 1.05, 0.65), true)
	g.quad("side", Vector3(-x0, 1.05, 0.65), Vector3(x0, 1.05, 0.65), Vector3(x0, 1.05, -0.65), Vector3(-x0, 1.05, -0.65))
	g.frame = Transform3D()
	city.solid(Vector3(1.7, h, 1.2), foot + Vector3.UP * h / 2, bas)
	piers += 1


## On the long flyover of G.N.B. Road the walls are painted.
func _mural(p: Vector3) -> bool:
	return p.z < 900.0 and p.x > 60.0


## No pier in the way of a road that runs underneath (those along the middle of the double road are meant).
func _pier_fits(p: Vector3) -> bool:
	for e: Array in _ground:
		if not (e[0] as Rect2).has_point(Vector2(p.x, p.z)):
			continue
		var r: Dictionary = e[2]
		var g: PackedVector3Array = e[1]
		for i in range(1, g.size()):
			var l := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(g[i - 1].x, g[i - 1].z), Vector2(g[i].x, g[i].z)).distance_to(Vector2(p.x, p.z))
			if r["k"] == "under":
				if l > 2.5 and l < float(r["w"]) / 2 + 0.8:
					return false
			elif l < float(r["w"]) / 2 + 0.95:
				return false
	return true
