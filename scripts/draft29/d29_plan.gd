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
		_at[int(e[0])].append([i, 1])
		_at[int(e[1])].append([i, -1])
		_star.connect_points(int(e[0]), int(e[1]))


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
	for e in edges.size():
		if edges[e]["deck"] and not decks:
			continue
		var pts: PackedVector3Array = edges[e]["pts"]
		for i in range(1, pts.size()):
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
