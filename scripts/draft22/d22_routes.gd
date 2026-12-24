class_name D22Routes
extends RefCounted
## Draft 22: where one can walk in the palace, on three levels, and the way from anywhere to
## anywhere over stairs and ladders. Filled by D22Palace: open(), shut(), link(); then finish().

const CELL := 0.5
static var ORIGIN := Vector2i(-166, -126)   # (D24Island is larger: D24Routes)
static var SIZE := Vector2i(333, 253)
const WIDE := 0.34

var grids: Array[AStarGrid2D] = []
var links: Array = []  # [level, place, level, place, cost]
var _opens: Array = [[], [], []]
var _shuts: Array = [[], [], []]
var _blocks: Array = [[], [], []]
var _twin: D22Routes
var _part: Array = []  # per level: which connected piece a cell belongs to


func open(level: int, r: Rect2) -> void:
	_opens[level].append(r)


func shut(level: int, r: Rect2) -> void:
	_shuts[level].append(r)


func link(la: int, a: Vector3, lb: int, b: Vector3, cost: float) -> void:
	links.append([la, a, lb, b, cost])


static func _cells(r: Rect2) -> Rect2i:
	var a := Vector2i((r.position / CELL).ceil())
	var b := Vector2i((r.end / CELL).floor())
	return Rect2i(a, b - a + Vector2i.ONE).intersection(Rect2i(ORIGIN, SIZE))


## The same ways with grids of their own, for the map (D22Guide), which looks for its way on another thread. Two
## searches at the same time in ONE grid never end and fill the memory: never use `grids` outside the main thread.
func twin() -> D22Routes:
	if _twin == null:
		_twin = D22Routes.new()
		_twin.links = links
		_twin._part = _part
		for l in 3:
			var g := _grid(l)
			for c: Vector2i in _blocks[l]:
				g.set_point_solid(c, true)
			_twin.grids.append(g)
	return _twin


## Something stands there now (D22Watch._block).
func block(l: int, c: Vector2i) -> void:
	grids[l].set_point_solid(c, true)
	_blocks[l].append(c)
	_twin = null  # (a new one at the next search; the old one lives as long as it is used)


func finish() -> void:
	for l in 3:
		var g := _grid(l)
		grids.append(g)
		_part.append(_pieces(g))


func _grid(l: int) -> AStarGrid2D:
	var g := AStarGrid2D.new()
	g.region = Rect2i(ORIGIN, SIZE)
	g.cell_size = Vector2(CELL, CELL)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	g.fill_solid_region(g.region, true)
	for r: Rect2 in _opens[l]:
		var c := _cells(r)
		if c.has_area():
			g.fill_solid_region(c, false)
	for r: Rect2 in _shuts[l]:
		var c := _cells(r.grow(WIDE))
		if c.has_area():
			g.fill_solid_region(c, true)
	return g


## Numbers the connected pieces (a roof is one, the ground another).
func _pieces(g: AStarGrid2D) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(SIZE.x * SIZE.y)
	for y in SIZE.y:
		for x in SIZE.x:
			out[y * SIZE.x + x] = -1 if g.is_point_solid(ORIGIN + Vector2i(x, y)) else 0
	var n := 0
	var todo := PackedInt32Array()
	for i in out.size():
		if out[i] != 0:
			continue
		n += 1
		out[i] = n
		todo.append(i)
		while not todo.is_empty():
			var k := todo[todo.size() - 1]
			todo.resize(todo.size() - 1)
			var x := k % SIZE.x
			if x > 0 and out[k - 1] == 0:
				out[k - 1] = n
				todo.append(k - 1)
			if x < SIZE.x - 1 and out[k + 1] == 0:
				out[k + 1] = n
				todo.append(k + 1)
			if k >= SIZE.x and out[k - SIZE.x] == 0:
				out[k - SIZE.x] = n
				todo.append(k - SIZE.x)
			if k + SIZE.x < out.size() and out[k + SIZE.x] == 0:
				out[k + SIZE.x] = n
				todo.append(k + SIZE.x)
	return out


static func level_of(y: float) -> int:
	return clampi(roundi((y - 0.3) / D22Plan.STORY), 0, 2)


## The nearest cell one can stand on.
func cell(l: int, p: Vector3, far := 7) -> Vector2i:
	var c := Vector2i(roundi(p.x / CELL), roundi(p.z / CELL)).clamp(ORIGIN, ORIGIN + SIZE - Vector2i.ONE)
	var g := grids[l]
	if not g.is_point_solid(c):
		return c
	var best := Vector2i(9999, 9999)
	var least := INF
	for x in range(-far, far + 1):
		for z in range(-far, far + 1):
			var o := c + Vector2i(x, z)
			if x * x + z * z < least and g.is_in_boundsv(o) and not g.is_point_solid(o):
				least = x * x + z * z
				best = o
	return best


func piece(l: int, c: Vector2i) -> int:
	if c.x == 9999:
		return -1
	var o := c - ORIGIN
	return _part[l][o.y * SIZE.x + o.x]


func place(l: int, c: Vector2i) -> Vector3:
	return Vector3(c.x * CELL, l * D22Plan.STORY, c.y * CELL)


## [level, place] points from `a` to `b`; empty: there is no way.
func way(la: int, a: Vector3, lb: int, b: Vector3) -> Array:
	var hops := _hops(la, a, lb, b)
	var out: Array = []
	for h: Array in hops:  # [level, from, to]
		var ids := grids[h[0]].get_id_path(cell(h[0], h[1]), cell(h[0], h[2]))
		for c in ids:
			out.append([h[0], place(h[0], c)])
	return out


static func length(way_: Array) -> float:
	var s := 0.0
	for i in range(1, way_.size()):
		s += (way_[i][1] as Vector3).distance_to(way_[i - 1][1])
	return s


## Over which stairs and ladders (shortest by straight lines): [[level, from, to], ...].
func _hops(la: int, a: Vector3, lb: int, b: Vector3) -> Array:
	var goal := piece(lb, cell(lb, b))
	var nodes: Array = [[la, a, piece(la, cell(la, a)), 0.0, -1, false, -1]]  # level, place, piece, cost, from, done, link partner
	if goal < 0 or nodes[0][2] < 0:
		return []
	for k: Array in links:
		var i := nodes.size()
		nodes.append([k[0], k[1], k[5], INF, -1, false, i + 1, k[4]])
		nodes.append([k[2], k[3], k[6], INF, -1, false, i, k[4]])
	var best := INF
	var last := -1
	while true:
		var n := -1
		var least := INF
		for i in nodes.size():
			if not nodes[i][5] and nodes[i][3] < least:
				least = nodes[i][3]
				n = i
		if n < 0 or least >= best:
			break
		var e: Array = nodes[n]
		e[5] = true
		if e[0] == lb and e[2] == goal:
			var t: float = least + _flat(e[1], b)
			if t < best:
				best = t
				last = n
		if e[6] >= 0:
			var m: Array = nodes[e[6]]
			if least + float(e[7]) < m[3]:
				m[3] = least + float(e[7])
				m[4] = n
		for i in range(1, nodes.size()):
			var m: Array = nodes[i]
			if not m[5] and m[0] == e[0] and m[2] == e[2]:
				var t: float = least + _flat(e[1], m[1])
				if t < m[3]:
					m[3] = t
					m[4] = n
	if last < 0:
		return []
	var out: Array = [[lb, nodes[last][1], b]]
	var n := last
	while nodes[n][4] >= 0:
		var p: int = nodes[n][4]
		if nodes[p][0] == nodes[n][0] and nodes[n][6] != p:
			out.push_front([nodes[n][0], nodes[p][1], nodes[n][1]])
		n = p
	return out


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length() * 1.2


## After finish(): every link learns which pieces it joins; links to nowhere are named.
func join() -> Array:
	var lost: Array = []
	for k: Array in links:
		k.append(piece(k[0], cell(k[0], k[1])))
		k.append(piece(k[2], cell(k[2], k[3])))
		if k[5] < 0 or k[6] < 0:
			lost.append(k)
	return lost
