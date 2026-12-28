class_name D29Plan
extends RefCounted
## Draft 29: the plan of the Gauhati stage, read from data/gauhati/gauhati_plan.json (made from OpenStreetMap by
## docs/gauhati_map/convert.py; ODbL). Metres; x = east, z = south; (0, 0) lies beside Latasil.
##   D29Plan.d         roads, houses, areas, bank, walls, nodes, edges, sites, names, area
##   way(a, b)         the way along the roads (the map); near(p) the nearest piece of road; out(node) the ways that leave a crossing

const FILE := "res://data/gauhati/gauhati_plan.json"

static var d := {}
static var nodes: PackedVector3Array = []
static var edges: Array = []      # {a, b, road, pts, len, one, w, deck, k}
static var _at := {}              # node -> [[edge, +1 / -1]]
static var _star: AStar3D
static var _grid := {}            # Vector2i (64 m) -> [edge, piece, edge, piece, ...] (Draft 30)
static var _lines: Array = []      # the points of each road
static var _polys: Array = []      # [kind, PackedVector2Array, Rect2, name] of the areas


static func read() -> void:
	if not d.is_empty():
		return
	d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for n: Array in d["nodes"]:
		nodes.append(Vector3(n[0], n[1], n[2]))
	_star = AStar3D.new()
	for i in nodes.size():
		_star.add_point(i, nodes[i])
		_at[i] = []
	for e: Array in d["edges"]:
		var r: Dictionary = d["roads"][int(e[2])]
		var pts := PackedVector3Array()
		var l := 0.0
		for p: Array in e[3]:
			pts.append(Vector3(p[0], p[1], p[2]))
			if pts.size() > 1:
				l += pts[-1].distance_to(pts[-2])
		var i := edges.size()
		edges.append({"a": int(e[0]), "b": int(e[1]), "road": int(e[2]), "pts": pts, "len": l, "one": r["one"], "w": float(r["w"]), "deck": r["deck"], "k": r["k"]})
		var box := Rect2(pts[0].x, pts[0].z, 0, 0)
		for k in range(1, pts.size()):
			box = box.expand(Vector2(pts[k].x, pts[k].z))
			var lo := (Vector2(minf(pts[k].x, pts[k - 1].x), minf(pts[k].z, pts[k - 1].z)) / 64.0).floor()
			var hi := (Vector2(maxf(pts[k].x, pts[k - 1].x), maxf(pts[k].z, pts[k - 1].z)) / 64.0).floor()
			for gx in range(int(lo.x), int(hi.x) + 1):
				for gz in range(int(lo.y), int(hi.y) + 1):
					var key := Vector2i(gx, gz)
					if not _grid.has(key):
						_grid[key] = PackedInt32Array()
					_grid[key].append(i)
					_grid[key].append(k)
		edges[i]["box"] = box
		_at[int(e[0])].append([i, 1])
		_at[int(e[1])].append([i, -1])
		_star.connect_points(int(e[0]), int(e[1]))


## The pieces of road (numbers of `edges`) that come nearer than `far` to `p`.
static func edges_near(p: Vector3, far: float) -> PackedInt32Array:
	var o := PackedInt32Array()
	var at := Vector2(p.x, p.z)
	var lo := ((at - Vector2.ONE * far) / 64.0).floor()
	var hi := ((at + Vector2.ONE * far) / 64.0).floor()
	var seen := {}
	for x in range(int(lo.x), int(hi.x) + 1):
		for z in range(int(lo.y), int(hi.y) + 1):
			var g: PackedInt32Array = _grid.get(Vector2i(x, z), PackedInt32Array())
			for i in range(0, g.size(), 2):
				if not seen.has(g[i]):
					seen[g[i]] = true
					if (edges[g[i]]["box"] as Rect2).grow(far).has_point(at):
						o.append(g[i])
	return o


## The areas (parks, tanks, fields ...): [kind, corners, box, name].
static func polys() -> Array:
	if _polys.is_empty():
		for a: Dictionary in d["areas"]:
			var p := flat(a["p"])
			var box := Rect2(p[0], Vector2.ZERO)
			for q in p:
				box = box.expand(q)
			_polys.append([a["k"], p, box, str(a.get("n", a.get("name", "")))])
	return _polys


## The points of road number `i`.
static func line_of(i: int) -> PackedVector3Array:
	if _lines.is_empty():
		for r: Dictionary in d["roads"]:
			_lines.append(line(r))
	return _lines[i]


static func area() -> Rect2:
	var a: Array = d["area"]
	return Rect2(a[0], a[1], a[2], a[3])


static func out(node: int) -> Array:
	return _at[node]


static func line(road: Dictionary) -> PackedVector3Array:
	var p := PackedVector3Array()
	for q: Array in road["p"]:
		p.append(Vector3(q[0], q[1], q[2]))
	return p


static func flat(poly: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q: Array in poly:
		p.append(Vector2(q[0], q[1]))
	if p.size() > 1 and p[0].distance_to(p[-1]) < 0.02:
		p.remove_at(p.size() - 1)
	return p


## The piece of road nearest to `p` (the height counts thrice: under a flyover is not on it): {edge, i, at, off}.
static func near(p: Vector3, decks := true) -> Dictionary:
	var best := {}
	var least := INF
	var up := Vector3(1, 3, 1)
	var c := Vector2i(floori(p.x / 64.0), floori(p.z / 64.0))
	for ring in 90:
		if least < pow(maxf(ring - 1, 0) * 64.0, 2.0):
			break
		for x in range(-ring, ring + 1):
			for z in range(-ring, ring + 1):
				if maxi(absi(x), absi(z)) != ring:
					continue
				var g: PackedInt32Array = _grid.get(c + Vector2i(x, z), PackedInt32Array())
				for n in range(0, g.size(), 2):
					var e := g[n]
					if edges[e]["deck"] and not decks:
						continue
					var pts: PackedVector3Array = edges[e]["pts"]
					var i := g[n + 1]
					var q := Geometry3D.get_closest_point_to_segment(p, pts[i - 1], pts[i])
					var l := ((q - p) * up).length_squared()
					if l < least:
						least = l
						best = {"edge": e, "i": i, "at": q}
	best["off"] = sqrt(least)
	return best


static func way(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := near(from)
	var b := near(to)
	var best := PackedVector3Array()
	if a["edge"] == b["edge"]:
		var p: PackedVector3Array = edges[a["edge"]]["pts"]
		best.append(from)
		best.append(a["at"])
		if b["i"] > a["i"]:
			best.append_array(p.slice(a["i"], b["i"]))
		else:
			for k in range(a["i"] - 1, b["i"] - 1, -1):
				best.append(p[k])
		best.append(b["at"])
		best.append(to)
		return best
	var least := INF
	for s: int in [1, -1]:
		for t: int in [1, -1]:
			var first := _part(a, s)
			var last := _part(b, t)
			var ea: Dictionary = edges[a["edge"]]
			var eb: Dictionary = edges[b["edge"]]
			var ids := _star.get_id_path(ea["b"] if s > 0 else ea["a"], eb["b"] if t > 0 else eb["a"])
			var w := PackedVector3Array([from])
			w.append_array(first)
			for i in range(1, ids.size()):
				w.append_array(_between(ids[i - 1], ids[i]))
			last.reverse()
			w.append_array(last)
			w.append(to)
			var l := 0.0
			for i in range(1, w.size()):
				l += w[i].distance_to(w[i - 1])
			if l < least:
				least = l
				best = w
	return best


## From a place on a piece of road to its end (+1) or its beginning.
static func _part(n: Dictionary, s: int) -> PackedVector3Array:
	var p: PackedVector3Array = edges[n["edge"]]["pts"]
	var o := PackedVector3Array([n["at"]])
	if s > 0:
		o.append_array(p.slice(n["i"]))
	else:
		for k in range(n["i"] - 1, -1, -1):
			o.append(p[k])
	return o


static func _between(a: int, b: int) -> PackedVector3Array:
	var best := PackedVector3Array()
	var least := INF
	for e: Array in _at[a]:
		var x: Dictionary = edges[e[0]]
		if (x["b"] if e[1] > 0 else x["a"]) == b and x["len"] < least:
			least = x["len"]
			best = x["pts"].duplicate()
			if e[1] < 0:
				best.reverse()
	return best


## A line `off` metres to the left (India drives there) of `pts`.
static func beside(pts: PackedVector3Array, off: float) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in pts.size():
		var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) * Vector3(1, 0, 1)
		o.append(pts[i] - t.normalized().cross(Vector3.UP) * off)
	return o


## The height of the flyover above or below `p` (its middle line nearer than half its width + clear), else -1.
static var _decks: Array = []      # [half width, points, box, points on the ground]


static func deck_height(p: Vector3, clear := 0.0) -> float:
	if _decks.is_empty():
		for r: Dictionary in d["roads"]:
			if r["deck"]:
				var g := line(r)
				var f := PackedVector2Array()
				var box := Rect2(Vector2(g[0].x, g[0].z), Vector2.ZERO)
				for q in g:
					f.append(Vector2(q.x, q.z))
					box = box.expand(f[-1])
				_decks.append([float(r["w"]) / 2, g, box, f])
	var h := -1.0
	var at := Vector2(p.x, p.z)
	for e: Array in _decks:
		var far: float = e[0] + clear
		if not (e[2] as Rect2).grow(far).has_point(at):
			continue
		var g: PackedVector3Array = e[1]
		var f: PackedVector2Array = e[3]
		var i := 1
		while i < f.size():
			var a := f[i - 1]
			var long := a.distance_to(at) - far
			if long > 14.0:      # (no piece is longer than 6 m: some can be left out)
				i += int(long / 6.5)
				continue
			var q := Geometry2D.get_closest_point_to_segment(at, a, f[i])
			if q.distance_squared_to(at) < far * far:
				h = maxf(h, lerpf(g[i - 1].y, g[i].y, a.distance_to(q) / maxf(a.distance_to(f[i]), 0.01)))
			i += 1
	return h


## The height of Sarania Hill ("hill" of the plan) and Kharghuli Hill ("belle"); 0 beside them (Draft 29.4), 4 m a point.
static func hill_at(x: float, z: float) -> float:
	for k: String in ["hill", "belle"]:
		var y := _hill_y(d.get(k, {}), x, z)
		if y > 0.0:
			return y
	return 0.0


static func _hill_y(h: Dictionary, x: float, z: float) -> float:
	if h.is_empty():
		return 0.0
	var u := (x - float(h["x0"])) / float(h["step"])
	var v := (z - float(h["z0"])) / float(h["step"])
	var n := int(h["nx"])
	if u < 0.0 or v < 0.0 or u >= n - 1.0 or v >= float(h["nz"]) - 1.0:
		return 0.0
	var i := int(v) * n + int(u)
	var a: Array = h["h"]
	return maxf(lerpf(lerpf(a[i], a[i + 1], u - int(u)), lerpf(a[i + n], a[i + n + 1], u - int(u)), v - int(v)) / 100.0, 0.0)


static func site(n: String) -> Dictionary:
	for s: Dictionary in d["sites"]:
		if s["n"] == n:
			return s
	return {}


# --- Draft 29.8: round the corners, so that nobody walks or drives across the footpath or the road of the others ------------------------

## The way along the piece of road `e` as one goes there (`dir` +1 / -1), and the direction in which it leaves its beginning.
static func along(e: int, dir: int) -> PackedVector3Array:
	var p: PackedVector3Array = (edges[e]["pts"] as PackedVector3Array).duplicate()
	if dir < 0:
		p.reverse()
	return p


static func leaves(e: int, dir: int) -> Vector3:
	var p := along(e, dir)
	var i := 1
	while i < p.size() - 1 and Vector2(p[i].x - p[0].x, p[i].z - p[0].z).length() < 4.0:
		i += 1
	return ((p[i] - p[0]) * Vector3(1, 0, 1)).normalized()


## Two lines that leave the same crossing along `u` and `v`, `a` and `b` beside them: [metres along u, metres along v, where they meet].
static func meet(node: Vector3, u: Vector3, a: Vector3, v: Vector3, b: Vector3, most_u: float, most_v: float) -> Array:
	var k := u.x * v.z - u.z * v.x
	if absf(k) < 0.2:
		return [0.0, 0.0, node + (a + b) / 2]
	var d := b - a
	var p := (d.x * v.z - d.z * v.x) / k
	var q := (d.x * u.z - d.z * u.x) / k
	if p > most_u or q > most_v or p < -24.0 or q < -24.0:
		p = clampf(p, 0.0, most_u)
		q = clampf(q, 0.0, most_v)
		return [p, q, node + (a + u * p + b + v * q) / 2]
	return [p, q, node + a + u * p]


## The piece of `line` from `s0` to `s1` metres after its beginning.
static func piece(line: PackedVector3Array, s0: float, s1: float) -> PackedVector3Array:
	var o := PackedVector3Array()
	var gone := 0.0
	for i in range(1, line.size()):
		var l := Vector2(line[i].x - line[i - 1].x, line[i].z - line[i - 1].z).length()
		if l < 0.01:
			continue
		if o.is_empty() and s0 <= gone + l:
			o.append(line[i - 1].lerp(line[i], clampf((s0 - gone) / l, 0.0, 1.0)))
		if not o.is_empty():
			if s1 <= gone + l:
				o.append(line[i - 1].lerp(line[i], clampf((s1 - gone) / l, 0.0, 1.0)))
				return o
			o.append(line[i])
		gone += l
	return o


static var _kerbs := {}
static var _shut := {}
static var on_road := Callable()      # D29City.on_road: metres inside a road


## Draft 33: is the deck of a flyover so low there that nobody can walk under it (the foot of a ramp)?
static func ramp_at(p: Vector3, clear := 0.35) -> bool:
	var h := deck_height(p, clear)
	return h > 0.08 and h < 3.0


static func _ramp_between(a: Vector3, b: Vector3) -> bool:
	var n := int(a.distance_to(b) / 0.6) + 1
	for i in n + 1:
		if ramp_at(a.lerp(b, float(i) / n)):
			return true
	return false


## No footpath there: the other half of a double road lies on that side.
static func no_path(e: int, dir: int, side: float) -> bool:
	var key := e * 2 + (1 if dir * side > 0.0 else 0)
	if not _shut.has(key):
		var line := beside(along(e, dir), side * (walk_off(e, side)))
		var long: float = edges[e]["len"]
		var s := minf(12.0, long * 0.4)
		var bad := 0
		var all := 0
		while s <= long - minf(12.0, long * 0.4) + 0.01:
			var p := piece(line, s, s + 0.2)
			if not p.is_empty() and on_road.is_valid():
				all += 1
				bad += 1 if float(on_road.call(p[0])) > -0.25 else 0
				if ramp_at(p[0]):      # (Draft 33: a ramp stands on it)
					bad += 1000
			s += 4.0 if long > 60.0 else 2.0
		_shut[key] = all > 0 and bad * 4 > all
	return _shut[key]


static func walk_off(e: int, side: float) -> float:
	var w: float = edges[e]["w"]
	var k: Array = Config.value("d29_people", "beside2")
	return w / 2 + (float(k[0]) + float(k[1]) * side if w > 6.5 else 0.42 + 0.18 * side)


## Who walks on the footpath of `e` (`side` +1 = on his left) goes on round the corner on the same footpath: [edge, dir, the corner,
## metres before the crossing, metres after it]. He crosses no road.
static func kerb(e: int, dir: int, side: float) -> Array:
	var key := e * 4 + (2 if dir > 0 else 0) + (1 if side > 0.0 else 0)
	if _kerbs.has(key):
		return _kerbs[key]
	var x: Dictionary = edges[e]
	var node: int = x["b"] if dir > 0 else x["a"]
	var u := leaves(e, -dir)
	var best: Array = []
	var least := INF
	for o: Array in out(node):
		if edges[o[0]]["deck"] or o[0] == e and o[1] == -dir:
			continue
		var v := leaves(o[0], o[1])
		var turn := fposmod((atan2(v.x, -v.z) - atan2(u.x, -u.z)) * side, TAU)
		if turn < least:
			least = turn
			best = o
	var got: Array
	if not best.is_empty() and not no_path(best[0], best[1], side):
		var v := leaves(best[0], best[1])
		var m := meet(nodes[node], u, u.cross(Vector3.UP) * side * walk_off(e, side), v, -v.cross(Vector3.UP) * side * walk_off(best[0], side), float(x["len"]) * 0.48, float(edges[best[0]]["len"]) * 0.48)
		got = [best[0], best[1], m[2], m[0], m[1]]
		var here := piece(beside(along(e, -dir), -side * walk_off(e, side)), maxf(m[0], 0.0) + 0.5, maxf(m[0], 0.0) + 12.0)
		var there := piece(beside(along(best[0], best[1]), side * walk_off(best[0], side)), maxf(m[1], 0.0) + 0.5, maxf(m[1], 0.0) + 12.0)
		if here.is_empty() or there.is_empty():
			if ramp_at(m[2]):
				got = []
		else:
			here.reverse()
			var all := here + PackedVector3Array([m[2]]) + there
			for i in range(1, all.size()):
				if _ramp_between(_flat(all[i - 1]), _flat(all[i])):      # (Draft 33: the foot of a ramp lies between: he turns round before it)
					got = []
					break
	if got.is_empty():
		var line := beside(along(e, -dir), -side * walk_off(e, side))      # (back: he turns round before he comes to the road)
		var s := 0.0
		while on_road.is_valid() and s < float(x["len"]) * 0.45:
			var p := piece(line, s, s + 0.2)
			if not p.is_empty() and float(on_road.call(p[0])) < -0.4 and not ramp_at(p[0], 0.9):
				break
			s += 1.0
		var end := piece(line, s, s + 0.2)
		got = [e, -dir, end[0] if not end.is_empty() else line[0], s, s]
	_kerbs[key] = got
	return got


## All the way along one footpath, from corner to corner.
static func footpath(e: int, dir: int, side: float) -> PackedVector3Array:
	var pts := along(e, dir)
	for i in pts.size():
		pts[i].y = 0.0
	var from := kerb(e, -dir, -side)
	var to := kerb(e, dir, side)
	var line := beside(pts, side * walk_off(e, side))
	var long := 0.0
	for i in range(1, line.size()):
		long += line[i].distance_to(line[i - 1])
	var o := PackedVector3Array([_flat(from[2])])
	var s0 := maxf(float(from[3]), 0.0) + 0.5
	var s1 := long - maxf(float(to[3]), 0.0) - 0.5
	if s1 > s0 + 1.0:
		o.append_array(piece(line, s0, s1))
	o.append(_flat(to[2]))
	return o


static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x, 0.0, p.z)
