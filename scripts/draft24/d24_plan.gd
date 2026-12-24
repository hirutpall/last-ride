class_name D24Plan
extends RefCounted
## Draft 24: the plan of the island town. Everything is a number here; D24Island builds it, D24Map draws it,
## D24Watch, D24Garage, D24People, D24Shops, D24Treasure and D24Quests look here for their places.
## Metres; x to the east, z to the south, the closed palace lies in the north, the port in the south.

const H := 4.4                               # one storey (D22Plan.STORY)
const AREA := Rect2(-148, -112, 296, 236)    # what the ways and the map know
const SHORE := Vector2(168, 142)             # half the island
const ROADS_X := [-128.0, -86.0, -46.0, -4.0, 40.0, 80.0, 126.0]
const ROADS_Z := [-88.0, -48.0, -6.0, 38.0, 80.0]
const HALF := 3.0                            # half a road
const SETBACK := 0.9                         # from the road to the houses
const ALLEY := 2.5
## The 24 blocks, row by row from the north-west: what is in them.
const BLOCKS := [
	["homes", "mafia", "homes", "temple", "homes", "mafia"],
	["slum", "homes", "market", "homes", "site", "homes"],
	["homes", "mafia", "homes", "safe", "slum", "homes"],
	["mafia", "homes", "slum", "homes", "homes", "market"],
]
## Over a road from roof to roof: [block, block beside it, which of the three rows (columns) of houses, how].
## how: "plank" (one walks), "wall" (along a hoarding), "bar" (swing), "wire" (hanging, from high to low), "gap" (a leap)
const CROSSINGS := [
	[0, 6, 1, "plank"], [2, 8, 1, "wall"], [7, 8, 1, "bar"], [8, 9, 1, "wall"], [9, 15, 1, "plank"], [14, 15, 1, "bar"], [8, 14, 1, "plank"],
	[14, 20, 1, "wall"], [19, 20, 1, "plank"], [21, 22, 1, "wall"], [15, 21, 1, "bar"], [22, 23, 1, "plank"], [17, 23, 1, "wall"], [16, 17, 1, "plank"],
	[11, 17, 1, "bar"], [10, 11, 1, "wall"], [9, 10, 1, "plank"], [4, 10, 1, "wall"], [6, 12, 1, "bar"], [6, 7, 1, "plank"], [20, 21, 1, "plank"],
]
const PORT := Rect2(-46, 88, 118, 32)        # walled; the boat lies behind it
const GATE := Vector3(6, 0, 88)              # of the port
const SAFE := 15                             # the block with the rooftop of the rebels
const MAFIA := [1, 5, 13, 18]                # blocks with a yard of the mafia
const MARKETS := [8, 23]


static func block(i: int) -> Rect2:
	var c := i % 6
	var r := i / 6
	var e := HALF + SETBACK
	var x: float = ROADS_X[c] + e
	var z: float = ROADS_Z[r] + e
	return Rect2(x, z, ROADS_X[c + 1] - e - x, ROADS_Z[r + 1] - e - z)


static func kind(i: int) -> String:
	return BLOCKS[i / 6][i % 6]


## House `c`, `r` (0 .. 2) of a block of homes.
static func plot(i: int, c: int, r: int) -> Rect2:
	var b := block(i)
	var w := (b.size.x - 2 * ALLEY) / 3
	var d := (b.size.y - 2 * ALLEY) / 3
	return Rect2(b.position + Vector2(c * (w + ALLEY), r * (d + ALLEY)), Vector2(w, d))


## Can one walk on the roofs of this block from its middle to its rim?
static func has_roofs(i: int) -> bool:
	return kind(i) in ["homes", "market", "safe", "slum", "site"]


## Where a crossing leaves the first roof and comes to the second: [from, to, "x" or "z"].
static func crossing(k: int) -> Array:
	var e: Array = CROSSINGS[k]
	var a: int = e[0]
	var b: int = e[1]
	var n: int = e[2]
	if b == a + 1:
		var p := plot(a, 2, n)
		var q := plot(b, 0, n)
		var z := (maxf(p.position.y, q.position.y) + minf(p.end.y, q.end.y)) / 2
		return [Vector3(p.end.x, H, z), Vector3(q.position.x, H, z), "x"]
	var p := plot(a, n, 2)
	var q := plot(b, n, 0)
	var x := (maxf(p.position.x, q.position.x) + minf(p.end.x, q.end.x)) / 2
	return [Vector3(x, H, p.end.y), Vector3(x, H, q.position.y), "z"]


## The corner of two roads.
static func corner(c: int, r: int) -> Vector3:
	return Vector3(ROADS_X[c], 0, ROADS_Z[r])


static func on_road(p: Vector3, wide := HALF) -> bool:
	if p.x < ROADS_X[0] - wide or p.x > ROADS_X[-1] + wide or p.z < ROADS_Z[0] - wide or p.z > ROADS_Z[-1] + wide:
		return absf(p.x - GATE.x) < wide and p.z > ROADS_Z[-1] and p.z < GATE.z or absf(p.x - ROADS_X[3]) < wide and p.z < ROADS_Z[0] and p.z > -108.0
	for x: float in ROADS_X:
		if absf(p.x - x) < wide:
			return true
	for z: float in ROADS_Z:
		if absf(p.z - z) < wide:
			return true
	return false


# --- the roads as a net ---------------------------------------------------------------------------------------------------

## The nearest corner: [column, row].
static func near_corner(p: Vector3) -> Vector2i:
	var best := Vector2i.ZERO
	for c in ROADS_X.size():
		if absf(p.x - ROADS_X[c]) < absf(p.x - ROADS_X[best.x]):
			best.x = c
	for r in ROADS_Z.size():
		if absf(p.z - ROADS_Z[r]) < absf(p.z - ROADS_Z[best.y]):
			best.y = r
	return best


static func road_point(p: Vector3) -> Vector3:
	var c := near_corner(p)
	var x := clampf(p.x, ROADS_X[0], ROADS_X[-1])
	var z := clampf(p.z, ROADS_Z[0], ROADS_Z[-1])
	return Vector3(ROADS_X[c.x], 0, z) if absf(p.x - ROADS_X[c.x]) < absf(p.z - ROADS_Z[c.y]) else Vector3(x, 0, ROADS_Z[c.y])


## Along the roads from `a` to `b` (every corner is joined to its four neighbours: no search needed).
static func way(a: Vector3, b: Vector3) -> PackedVector3Array:
	if a.distance_to(b) < 26.0:
		return PackedVector3Array([a, b])
	var p := road_point(a)
	var q := road_point(b)
	var out := PackedVector3Array([a, p])
	var p_up := ROADS_X.any(func(x: float) -> bool: return absf(x - p.x) < 0.1)   # (on a road from north to south)
	var q_up := ROADS_X.any(func(x: float) -> bool: return absf(x - q.x) < 0.1)
	if p_up and q_up and absf(p.x - q.x) > 0.1:
		var z := _best(ROADS_Z, p.z, q.z)
		out.append_array([Vector3(p.x, 0, z), Vector3(q.x, 0, z)])
	elif not p_up and not q_up and absf(p.z - q.z) > 0.1:
		var x := _best(ROADS_X, p.x, q.x)
		out.append_array([Vector3(x, 0, p.z), Vector3(x, 0, q.z)])
	elif p_up and not q_up:
		out.append(Vector3(p.x, 0, q.z))
	elif q_up and not p_up:
		out.append(Vector3(q.x, 0, p.z))
	out.append(q)
	out.append(b)
	return out


static func _best(roads: Array, from: float, to: float) -> float:
	var best: float = roads[0]
	for v: float in roads:
		if absf(v - from) + absf(v - to) < absf(best - from) + absf(best - to) - 0.01:
			best = v
	return best


static func length(w: PackedVector3Array) -> float:
	var s := 0.0
	for i in range(1, w.size()):
		s += w[i].distance_to(w[i - 1])
	return s
