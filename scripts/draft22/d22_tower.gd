class_name D22Tower
extends RefCounted
## Draft 22: the high-rise in the gate court, an unfinished hotel of TIERS storeys. The way up is
## ROUTE: a string of parkour moves round its outside, always onwards to the right; the friends help
## with some of them; from storey LIFT[0] a lift inside goes up to LIFT[1]. This file builds the
## house; D22Climb plays the moves and has the lift. On its roof stands the sniper (D22Sniper).
##   D22Tower.build(palace)

const AT := Vector3(-28, 0, 42)
const TIERS := 24     # 106 m
const CORE := 4.5     # half of the house
const OUT := 6.1      # half with the ledges
const GAP := 3.0       # between the two walls of the wall leaps ("chimney")
const PIPE := -3.5    # where along the last side the balcony below the roof is
const ROOF_SIDE := 3
const LIFT := [4, 14]
const SHAFT := Rect2(-1.4, -4.2, 2.8, 3.0)  # round the lift, from the middle of the house (x, z)
const SILL := 1.0
const LINTEL := 3.1

## [move, side, from u, to u (gaps), storey, storey after it]
##   boost, boost2 the friends throw him up; hand one above holds out his hand; roof boost to the roof
##   run up a wall; down a wall; side along a wall over a gap; leap, swing over a gap; chimney kicks
##   from wall to wall; in, out through a window; lift
const ROUTE := [
	["boost", 0, -1.0, 0.0, 0, 1],
	["leap", 0, 1.4, 4.4, 1, 1],
	["run", 1, -0.6, 0.0, 1, 2],
	["side", 2, -3.2, 2.6, 2, 2],
	["chimney", 3, 0.6, 0.0, 2, 4],
	["in", 0, -1.0, 0.0, 4, 4],
	["lift", 0, 0.0, 0.0, 4, 14],
	["out", 1, -2.4, 0.0, 14, 14],
	["swing", 1, 0.6, 4.4, 14, 14],
	["hand", 2, -0.8, 0.0, 14, 15],
	["side", 3, -3.2, 2.6, 15, 15],
	["run", 0, -0.6, 0.0, 15, 16],
	["down", 0, 2.6, 0.0, 16, 15],
	["chimney", 1, 0.4, 0.0, 15, 17],
	["leap", 2, -2.4, 1.0, 17, 17],
	["boost2", 3, -0.6, 0.0, 17, 19],
	["swing", 0, -2.4, 1.6, 19, 19],
	["run", 1, -0.6, 0.0, 19, 20],
	["side", 2, -3.2, 2.6, 20, 20],
	["chimney", 3, 0.4, 0.0, 20, 22],
	["leap", 0, -2.4, 1.0, 22, 22],
	["hand", 1, -0.6, 0.0, 22, 23],
	["leap", 2, -2.4, 1.0, 23, 23],
	["roof", 3, PIPE, 0.0, 23, 24],
]
const CRATES := [[1, 2.2, 2], [2, 2.0, 15], [1, 2.2, 20]]  # side, u, storey: something to go over


static func top() -> float:
	return TIERS * D22Plan.STORY


## The roof within its low wall.
static func roof() -> Rect2:
	return Rect2(AT.x - OUT + 0.6, AT.z - OUT + 0.6, OUT * 2 - 1.2, OUT * 2 - 1.2)


## `u` along a side, `v` out from the middle, side 0 = S, 1 = E, 2 = N, 3 = W.
static func spot(side: int, u: float, v: float, y: float) -> Vector3:
	var p: Vector2 = [Vector2(u, v), Vector2(v, -u), Vector2(-u, -v), Vector2(-v, u)][side % 4]
	return AT + Vector3(p.x, y, p.y)


static func way_out(side: int) -> Vector3:
	return [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)][side % 4]


## The way he runs along a side.
static func along(side: int) -> Vector3:
	return [Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 0, 1)][side % 4]


## The other way round: (u, v) of a place on that side.
static func uv(side: int, p: Vector3) -> Vector2:
	var q := p - AT
	return Vector2(q.dot(along(side)), q.dot(way_out(side)))


static func inside(p: Vector3) -> bool:
	return absf(p.x - AT.x) < CORE and absf(p.z - AT.z) < CORE


static func build(p: D22Palace) -> void:
	var H := D22Plan.STORY
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var box := func(mat: String, side: int, u0: float, u1: float, v0: float, v1: float, y0: float, y1: float, hard := true) -> void:
		var a := spot(side, u0, v0, y0)
		var b := spot(side, u1, v1, y1)
		p._box(mat, a.min(b), a.max(b), "out", hard)
	p._start()
	# The house: solid, but for the two storeys where the lift stops.
	var y0 := 0.0
	for t: int in LIFT:
		p._box("concrete", AT + Vector3(-CORE, y0, -CORE), AT + Vector3(CORE, t * H, CORE), "out")
		_room(p, box, t)
		y0 = (t + 1) * H - 0.3
	p._box("concrete", AT + Vector3(-CORE, y0, -CORE), AT + Vector3(CORE, top() - 0.3, CORE), "out")
	p.drawn[0]["walls"].append([Rect2(AT.x - CORE, AT.z - CORE, CORE * 2, CORE * 2), true])
	for l in [1, 2]:
		p.drawn[l]["walls"].append([Rect2(AT.x - OUT, AT.z - OUT, OUT * 2, OUT * 2), true])
	for k in TIERS:
		for side in 4:
			for i in 3:  # windows, a few of them lit
				var u := -3.0 + i * 3.0
				if k in LIFT:
					continue
				box.call("lit" if rng.randf() < 0.14 else "pane", side, u - 0.85, u + 0.85, CORE - 0.05, CORE + 0.03, k * H + 1.1, k * H + 3.2, false)
			box.call("trim2", side, -CORE - 0.12, CORE + 0.12, CORE - 0.1, CORE + 0.12, k * H - 0.34, k * H - 0.02, false)
		for q: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			var c := AT + Vector3(q[0] * CORE, 0, q[1] * CORE)
			p._box("trim2", c + Vector3(-0.22, k * H, -0.22), c + Vector3(0.22, (k + 1) * H, 0.22), "out", false)
	# The ledges: from the end of one move to the beginning of the next, round the corner.
	for n in ROUTE.size():
		var m: Array = ROUTE[n]
		var side: int = m[1]
		var y := float(m[4]) * H
		var y1 := float(m[5]) * H
		match str(m[0]):
			"boost", "boost2", "hand", "run":
				box.call("concrete", side, m[2], m[2] + 1.5, CORE, OUT, y, y1 - 0.28)
				for k in 3:  # iron that sticks out of it
					box.call("rust", side, m[2] + 0.3 + k * 0.4, m[2] + 0.33 + k * 0.4, OUT, OUT + 0.3, y1 - 0.2, y1 - 0.17, false)
			"chimney":
				box.call("concrete", side, m[2], m[2] + 1.5, CORE, OUT, y, y1 - 0.28)
				box.call("concrete", side, m[2] - GAP - 0.4, m[2] - GAP, CORE, OUT, y + 2.7, y1 + 0.9)
			"down":
				box.call("concrete", side, m[2] - 1.2, m[2], CORE, OUT, y1, y - 0.28)
			"swing":
				var mid: float = (m[2] + m[3]) / 2
				for v: float in [CORE - 0.05, OUT + 0.15]:
					box.call("rust", side, mid - 0.09, mid + 0.09, v, v + 0.06, y + 2.66, y + 2.84, false)
				var pole := spot(side, mid, (CORE + OUT) / 2 + 0.1, y + 2.75)
				p._out.cyl("rust", 0.045, OUT - CORE + 0.3, pole, "z" if side % 2 == 0 else "x", 8)
			"side":  # where the feet go, a worn strip
				box.call("trim2", side, m[2], m[3], CORE, CORE + 0.04, y + 0.3, y + 1.9, false)
		if str(m[0]) in ["leap", "swing", "side"]:  # broken edges with bare iron
			for u: float in [m[2], m[3]]:
				for i in 4:
					box.call("rust", side, u - 0.35, u + 0.35, CORE + 0.25 + i * 0.35, CORE + 0.28 + i * 0.35, y - 0.16, y - 0.13, false)
		if n + 1 >= ROUTE.size() or str(m[0]) == "in" or str(m[0]) == "lift":
			continue
		var next: Array = ROUTE[n + 1]
		var from: float = -5.4 if m[0] == "out" else m[3] if str(m[0]) in ["leap", "swing", "side"] else m[2]
		var to: float = float(next[2]) + (2.6 if next[0] == "in" else 1.9 if next[0] == "roof" else 0.0)
		if int(next[1]) == side:
			box.call("slab", side, from, to, CORE, OUT, y1 - 0.28, y1)
		else:
			box.call("slab", side, from, OUT, CORE, OUT, y1 - 0.28, y1)
			box.call("slab", int(next[1]), -CORE, to, CORE, OUT, y1 - 0.28, y1)
	for c: Array in CRATES:
		box.call("crate2", c[0], c[1], c[1] + 0.4, CORE, OUT, c[2] * H, c[2] * H + 0.8)
	# The balcony below the roof.
	var b := (TIERS - 1) * H
	box.call("slab", ROOF_SIDE, PIPE - 1.8, PIPE + 1.9, OUT, OUT + 2.6, b - 0.28, b)
	for u: float in [PIPE - 1.6, PIPE + 1.7]:
		box.call("rust", ROOF_SIDE, u - 0.05, u + 0.05, CORE, OUT + 2.5, b - 0.42, b - 0.28, false)
	# The roof: a low wall with a gap at the balcony, a little house, a tank, crates, a mast with a red lamp.
	var t := top()
	p._box("slab", AT + Vector3(-OUT, t - 0.3, -OUT), AT + Vector3(OUT, t, OUT), "out")
	for side in 4:
		if side == ROOF_SIDE:
			box.call("concrete", side, -OUT, PIPE - 0.65, OUT - 0.26, OUT, t, t + 0.9)
			box.call("concrete", side, PIPE + 0.65, OUT, OUT - 0.26, OUT, t, t + 0.9)
		else:
			box.call("concrete", side, -OUT, OUT, OUT - 0.26, OUT, t, t + 0.9)
	p._box("concrete", AT + Vector3(-1.6, t, -0.4), AT + Vector3(1.6, t + 2.5, 1.8), "out")
	p._box("trim2", AT + Vector3(-1.8, t + 2.5, -0.6), AT + Vector3(1.8, t + 2.65, 2.0), "out", false)
	p._box("crate", AT + Vector3(-4.6, t, 0.4), AT + Vector3(-3.6, t + 1.1, 1.4), "out")
	p._box("crate2", AT + Vector3(3.3, t, 2.6), AT + Vector3(4.4, t + 1.1, 3.7), "out")
	p._out.cyl("iron", 0.06, 6.0, AT + Vector3(0, t + 5.6, 0.7), "y", 6)
	p._out.ball("red", 0.16, AT + Vector3(0, t + 8.7, 0.7), 8)
	p._end("tower")


## One storey with the lift in it: bare walls, one open window, a lamp, what the builders left.
static func _room(p: D22Palace, box: Callable, t: int) -> void:
	var y := t * D22Plan.STORY
	var y1 := y + D22Plan.STORY - 0.3
	var c := CORE - 0.3
	for side in 4:
		var hole := INF
		for m: Array in ROUTE:
			if str(m[0]) in ["in", "out"] and int(m[4]) == t and int(m[1]) == side:
				hole = m[2]
		if hole == INF:
			box.call("concrete", side, -CORE, CORE, c, CORE, y, y1)
			for i in 3:
				box.call("pane", side, -3.85 + i * 3.0, -2.15 + i * 3.0, CORE - 0.05, CORE + 0.03, y + 1.1, y + 3.2, false)
			continue
		box.call("concrete", side, -CORE, hole - 0.75, c, CORE, y, y1)
		box.call("concrete", side, hole + 0.75, CORE, c, CORE, y, y1)
		box.call("concrete", side, hole - 0.75, hole + 0.75, c, CORE, y, y + SILL)
		box.call("concrete", side, hole - 0.75, hole + 0.75, c, CORE, y + LINTEL, y1)
		for u: float in [hole - 0.82, hole + 0.74]:  # a frame that shows from far
			box.call("lit", side, u, u + 0.08, CORE, CORE + 0.05, y + SILL, y + LINTEL, false)
		for q: float in [SILL - 0.08, LINTEL]:
			box.call("lit", side, hole - 0.82, hole + 0.82, CORE, CORE + 0.05, y + q, y + q + 0.08, false)
		p.windows.append({"at": spot(side, hole, CORE, y), "out": way_out(side)})
	# Round the shaft; its door to the south.
	var s := SHAFT
	var o := AT + Vector3.UP * y
	p._box("trim2", o + Vector3(s.position.x, 0, s.position.y), o + Vector3(s.position.x + 0.18, y1 - y, s.end.y), "out")
	p._box("trim2", o + Vector3(s.end.x - 0.18, 0, s.position.y), o + Vector3(s.end.x, y1 - y, s.end.y), "out")
	p._box("trim2", o + Vector3(s.position.x, 0, s.end.y - 0.18), o + Vector3(-0.8, y1 - y, s.end.y), "out")
	p._box("trim2", o + Vector3(0.8, 0, s.end.y - 0.18), o + Vector3(s.end.x, y1 - y, s.end.y), "out")
	p._box("trim2", o + Vector3(-0.8, 2.3, s.end.y - 0.18), o + Vector3(0.8, y1 - y, s.end.y), "out")
	for x: float in [-0.86, 0.8]:
		p._box("iron", o + Vector3(x, 0, s.end.y), o + Vector3(x + 0.06, 2.36, s.end.y + 0.04), "out", false)
	p._lamp(o + Vector3(0, 3.1, 1.6), 3.2, t)
	p._lamp(o + Vector3(3.0, 3.1, -2.6), 2.2, t, true)
	for e: Array in [[-3.7, -3.4, "crate"], [-3.6, -2.2, "crate2"], [3.6, 3.6 if t == LIFT[0] else -3.6, "crate"]]:
		p._box(e[2], o + Vector3(e[0] - 0.5, 0, e[1] - 0.5), o + Vector3(e[0] + 0.5, 1.0, e[1] + 0.5), "out")
	p._box("rust", o + Vector3(-4.0, 0, 0.6), o + Vector3(-3.6, 0.12, 3.6), "out", false)
	p._box("sand", o + Vector3(2.2, 0, 3.2 if t == LIFT[1] else -0.4), o + Vector3(3.1, 0.25, 4.0 if t == LIFT[1] else 0.5), "out", false)
