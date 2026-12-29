class_name D40Street
extends RefCounted
## The buildings upgrade on the street of the ride: the houses of D27Kit are no boxes any more. Upper floors that stick out over the pavement, windows
## and pipes on the side walls, and on the roofs: rooms of the stairs, a top floor set back, tin roofs on posts, columns left for a next floor, boards.
## The far towers of the skyline get piers, windows at their sides and other paints (tower). Only looks: the solid walls stay those of RoadBuilder.
## Numbers: [d40_street]; enabled = false = as before.
##   kit.house / kit.back ask: jut, side, top; kit.flush: finish.

const PIPE := Color(0.42, 0.41, 0.39)
const RUST := Color(0.3, 0.17, 0.11)
const RAW := Color(0.5, 0.49, 0.47)

var kit: D27Kit
var _sides: Array = []      # walls between houses, put up in `finish`, when one knows the neighbours
var _houses: Array = []     # [d0, d1, front of the upper floors, back, top]


static func on() -> bool:
	return Config.has_value("d40_street", "enabled") and bool(Config.value("d40_street", "enabled")) and D27Kit.whole()


static func f_(key: String) -> float:
	return float(Config.value("d40_street", key))


static func _dice(d: float, what: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([snappedf(d, 0.01), what, 40])
	return r


## So far the upper floors of this house stick out.
static func jut(d0: float) -> float:
	var r := _dice(d0, 1)
	return r.randf_range(0.45, 1.0) * f_("jut") if r.randf() < f_("jut_share") else 0.0


static func bits(g: Dictionary) -> Array:
	return g.get_or_add("bits", [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()])


## A box in metres of the road (along, to the left, up); `far`: one sees it from afar too.
func box(g: Dictionary, c: Color, d0: float, d1: float, s0: float, s1: float, y0: float, y1: float, far := false, under := false) -> void:
	for into: Array in ([bits(g), g.shell] if far else [bits(g)]):
		var p := func(d: float, s: float, y: float) -> Vector3: return Track.point(d, s, y)
		kit._face(into, c, p.call(d0, s0, y0), p.call(d1, s0, y0), p.call(d1, s0, y1), p.call(d0, s0, y1), Vector3.RIGHT)
		kit._face(into, c, p.call(d1, s0, y0), p.call(d1, s1, y0), p.call(d1, s1, y1), p.call(d1, s0, y1), Vector3.FORWARD)
		kit._face(into, c, p.call(d0, s1, y0), p.call(d0, s0, y0), p.call(d0, s0, y1), p.call(d0, s1, y1), Vector3.BACK)
		kit._face(into, c, p.call(d0, s0, y1), p.call(d1, s0, y1), p.call(d1, s1, y1), p.call(d0, s1, y1), Vector3.UP)
		if under:
			kit._face(into, c, p.call(d0, s0, y0), p.call(d1, s0, y0), p.call(d1, s1, y0), p.call(d0, s1, y0), Vector3.DOWN)


func put(g: Dictionary, tint: Color, piece: String, turn: float, d: float, s: float, y: float, along := 1.0, up := 1.0, deep := 1.0) -> void:
	for part: String in [piece + "_wall", piece + "_fit"]:
		if ResourceLoader.exists(D27Real.PARTS + "kit_" + part + ".res"):
			(g.set.get_or_add(part, []) as Array).append([Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(deep, up, along)), Track.point(d, s, y)), tint])


## One storey of a wall between two houses; way: 1 at its far end (d1), -1 at its near end. windows: may it have some.
func side(g: Dictionary, tint: Color, d: float, way: float, s0: float, s1: float, y: float, high: float, windows: bool) -> void:
	_sides.append([g, tint, d, way, s0, s1, y, high, windows])


func seen(d: float, way: float, s0: float, s1: float, y1: float) -> bool:
	for h: Array in _houses:
		if absf(float(h[0 if way > 0.0 else 1]) - d) < 0.06 and h[2] <= s0 + 0.05 and h[3] >= s1 - 0.05 and h[4] >= y1 - 0.1:
			return false
	return true


func finish() -> void:
	for e: Array in _sides:
		var g: Dictionary = e[0]
		var d: float = e[2]
		var way: float = e[3]
		var y: float = e[6]
		var high: float = e[7]
		if not seen(d, way, e[4], e[5], y + high):
			continue
		var r := _dice(d + y * 0.13, 5 + int(way))
		var n := maxi(1, roundi((e[5] - e[4]) / D27Kit.WIDE))
		var w: float = (e[5] - e[4]) / n
		for i in n:
			var open: bool = e[8] and r.randf() < f_("side_windows") and seen(d, way, e[4] + i * w, e[4] + (i + 1) * w, y + 0.5)
			put(g, e[1], "window" if open else "side", way * PI / 2.0, d, e[4] + (i if way > 0.0 else i + 1) * w, y, w / D27Kit.WIDE, high / 3.0)
			if open:
				var a: float = e[4] + (i + 0.5) * w - 0.62
				var x := d + way * 0.03
				var k := high / 3.0
				kit._face(g.shell, D27Kit.FLAT.window, Track.point(x, a, y + 0.95 * k), Track.point(x, a + 1.24, y + 0.95 * k), Track.point(x, a + 1.24, y + 2.25 * k), Track.point(x, a, y + 2.25 * k), Vector3.FORWARD * way)
				kit._face(g.shell, D27Kit.STONE, Track.point(d, a - 0.12, y + 2.38 * k), Track.point(d, a + 1.36, y + 2.38 * k), Track.point(d + way * 0.5, a + 1.36, y + 2.3 * k), Track.point(d + way * 0.5, a - 0.12, y + 2.3 * k), Vector3.UP)
	# Pipes run down the open side walls.
	for h: Array in _houses:
		for way: float in [-1.0, 1.0]:
			var d: float = h[1] if way > 0.0 else h[0]
			if not seen(d, way, h[2], h[3], h[4]):
				continue
			var s: float = lerpf(h[2], h[3], _dice(d, 9).randf_range(0.36, 0.42))
			box(h[5], PIPE, minf(d, d + way * 0.11), maxf(d, d + way * 0.11), s, s + 0.1, 0.2, h[4] + 0.3)
	_sides.clear()


## One storey of the back of a house.
func rear(g: Dictionary, tint: Color, d0: float, d1: float, f1: float, y: float, high: float, windows: bool) -> void:
	var r := _dice(d0 + y * 0.17, 11)
	var n := maxi(1, roundi((d1 - d0) / D27Kit.WIDE))
	var w := (d1 - d0) / n
	var k := high / 3.0
	for i in n:
		var a := d0 + i * w
		var open := windows and r.randf() < f_("back_windows")
		put(g, tint, "window" if open else "side", PI, a + w, f1, y, w / D27Kit.WIDE, k)
		if open:
			kit._face(g.shell, D27Kit.FLAT.window, Track.point(a + 0.29 * w, f1 + 0.03, y + 0.95 * k), Track.point(a + 0.71 * w, f1 + 0.03, y + 0.95 * k), Track.point(a + 0.71 * w, f1 + 0.03, y + 2.25 * k), Track.point(a + 0.29 * w, f1 + 0.03, y + 2.25 * k), Vector3.LEFT)
			kit._face(g.shell, D27Kit.STONE, Track.point(a + 0.24 * w, f1, y + 2.4 * k), Track.point(a + 0.76 * w, f1, y + 2.4 * k), Track.point(a + 0.76 * w, f1 + 0.5, y + 2.32 * k), Track.point(a + 0.24 * w, f1 + 0.5, y + 2.32 * k), Vector3.UP)
	box(g, PIPE, d0 + 0.14, d0 + 0.24, f1, f1 + 0.11, y, y + high)


## What stands on and in front of a house: fu = front of its upper floors, f0 = of its shop.
func house(g: Dictionary, tint: Color, d0: float, d1: float, f0: float, fu: float, f1: float, gf: float, top: float, tank_at: float) -> void:
	_houses.append([d0, d1, fu, f1, top, g])
	var r := _dice(d0, 2)
	var long := d1 - d0
	if fu < f0 - 0.05:      # the slab that carries the upper floors, a beam at each end
		box(g, D27Kit.STONE, d0, d1, fu - 0.06, f0 + 0.02, gf - 0.02, gf + 0.16, true, true)
		for d: float in [d0 + 0.02, d1 - 0.3]:
			box(g, tint, d, d + 0.28, fu + 0.05, f0 + 0.02, gf - 0.34, gf, false, true)
	box(g, D27Kit.STONE, d0 - 0.04, d1 + 0.04, fu - 0.16, fu, top - 0.02, top + 0.12, true, true)      # a ledge under the low wall
	if r.randf() < f_("fin") and long > 5.5:      # a slab of another paint up the front, higher than the roof
		var c := tint.lerp([Color(0.62, 0.6, 0.55), Color(0.4, 0.2, 0.15), Color(0.3, 0.33, 0.36)][r.randi() % 3], 0.75)
		var d := d0 + 0.02 if r.randf() < 0.5 else d1 - 0.62
		box(g, c, d, d + 0.6, fu - 0.32, fu + 0.02, gf - 0.1, top + r.randf_range(1.3, 1.9), true, true)
	else:
		box(g, PIPE, d1 - 0.16, d1 - 0.06, fu - 0.1, fu, gf + 0.1, top)
	_on_top(g, tint, d0, d1, fu, f1, top, tank_at, r)


func _on_top(g: Dictionary, tint: Color, d0: float, d1: float, fu: float, f1: float, top: float, tank_at: float, r: RandomNumberGenerator) -> void:
	var long := d1 - d0
	var what := r.randf()
	var back := f1 - 0.2
	if what < f_("set_back"):      # a top floor behind a terrace
		var s := fu + r.randf_range(2.6, 3.6)
		var bays := maxi(1, roundi(long / D27Kit.WIDE))
		var w := long / bays
		var h := 2.8
		for i in bays:
			var door := i == bays / 2
			put(g, tint, "house" if door else "window", 0.0, d0 + i * w, s, top, w / 3.0, h / (4.5 if door else 3.0))
			put(g, tint, "roof", 0.0, d0 + i * w, s, top + h, w / 3.0, 0.7)
			kit._face(g.shell, D27Kit.FLAT.window, Track.point(d0 + (i + 0.3) * w, s - 0.03, top + 0.9), Track.point(d0 + (i + 0.7) * w, s - 0.03, top + 0.9), Track.point(d0 + (i + 0.7) * w, s - 0.03, top + 2.1), Track.point(d0 + (i + 0.3) * w, s - 0.03, top + 2.1), Vector3.RIGHT)
		side(g, tint, d0, -1.0, s, f1, top, h, true)
		side(g, tint, d1, 1.0, s, f1, top, h, true)
		put(g, tint, "side", PI, d1, f1, top, long / 3.0, h / 3.0)
		put(g, tint, "top", 0.0, d0, s, top + h + 0.02, long / 3.0, 1.0, (f1 - s) / 3.0)
		_block(g, tint, d0, d1, s, f1, top, top + h)
		box(g, D27Kit.STONE, d0 - 0.05, d1 + 0.05, s - 0.5, s + 0.02, top + h - 0.12, top + h + 0.02, true, true)
		return
	# The room of the stairs, at the end where the tank is not.
	var wide := minf(3.0, long * 0.45)
	var at := d0 + 0.35 if tank_at > (d0 + d1) / 2.0 else d1 - 0.35 - wide
	if what < f_("set_back") + f_("stairs"):
		var deep := 3.2
		var h := r.randf_range(2.4, 2.7)
		var s := back - deep
		put(g, tint, "house", 0.0, at, s, top, wide / 3.0, h / 4.5)
		put(g, tint, "side", PI / 2.0, at + wide, s, top, deep / 3.0, h / 3.0)
		put(g, tint, "side", -PI / 2.0, at, back, top, deep / 3.0, h / 3.0)
		put(g, tint, "side", PI, at + wide, back, top, wide / 3.0, h / 3.0)
		_block(g, tint, at, at + wide, s, back, top, top + h)
		box(g, D27Kit.STONE, at - 0.3, at + wide + 0.3, s - 0.55, back + 0.1, top + h, top + h + 0.14, true, true)
		if r.randf() < 0.5:      # a mast for the television
			var m := at + wide * 0.7
			box(g, PIPE, m, m + 0.05, s + 1.0, s + 1.05, top + h, top + h + 2.6)
			for k in 4:
				box(g, PIPE, m - 0.45 + 0.06 * k, m + 0.5 - 0.06 * k, s + 1.0, s + 1.03, top + h + 1.7 + k * 0.25, top + h + 1.73 + k * 0.25)
	var more := r.randf()
	if more < f_("tin") and long > 5.0:      # a tin roof on posts over half of the roof
		var paints: Array = Config.value("d40_street", "tins")
		var c: Color = paints[r.randi() % paints.size()]
		var s0 := fu + 0.7
		var s1 := fu + 5.2
		var h0 := top + 2.3
		var h1 := top + 2.9
		for into: Array in [bits(g), g.shell]:
			for up: float in [1.0, -1.0]:
				kit._face(into, c, Track.point(d0 + 0.3, s0, h0 + 0.02 * up), Track.point(d1 - 0.3, s0, h0 + 0.02 * up), Track.point(d1 - 0.3, s1, h1 + 0.02 * up), Track.point(d0 + 0.3, s1, h1 + 0.02 * up), Vector3(0.13, 1, 0) * up)
			for k in 6:      # (from below it gets the light of the street, else it is black)
				into[1][into[1].size() - 1 - k] = Vector3(0.9, 0.45, 0).normalized()
		var n := maxi(1, roundi((long - 1.0) / 3.5))
		for i in n + 1:
			var d := lerpf(d0 + 0.45, d1 - 0.52, float(i) / n)
			box(g, PIPE, d, d + 0.07, s0 + 0.1, s0 + 0.17, top, h0)
			box(g, PIPE, d, d + 0.07, s1 - 0.17, s1 - 0.1, top, h1)
	elif more < f_("tin") + f_("stumps"):      # columns for a floor that was never built
		var n := maxi(1, roundi(long / 4.0))
		for i in n + 1:
			var d := lerpf(d0 + 0.05, d1 - 0.33, float(i) / n)
			for s: float in [fu + 0.05, fu + 4.0]:
				var h := top + r.randf_range(1.0, 1.5)
				box(g, RAW, d, d + 0.28, s, s + 0.28, top, h, true)
				for k in 4:
					var x := d + 0.05 + 0.15 * (k % 2)
					var z := s + 0.05 + 0.15 * (k / 2)
					box(g, RUST, x, x + 0.025, z, z + 0.025, h, h + 0.45 + 0.12 * k)
	elif more < f_("tin") + f_("stumps") + f_("boards") and long > 7.0:      # a board over the front
		var a := (d0 + d1) / 2.0 - 2.9
		for d: float in [a + 0.4, a + 5.3]:
			box(g, PIPE, d, d + 0.09, fu + 0.3, fu + 0.39, top, top + 1.4)
			box(g, PIPE, d, d + 0.06, fu + 0.39, fu + 1.3, top + 0.8, top + 0.86)
		box(g, PIPE, a - 0.06, a + 5.86, fu + 0.24, fu + 0.32, top + 1.34, top + 3.06, true, true)
		kit._name(g.names, r.randi() % 14, a, a + 5.8, fu + 0.22, top + 1.4, top + 3.0)


## The same room as plain faces for the far houses.
func _block(g: Dictionary, c: Color, d0: float, d1: float, s0: float, s1: float, y0: float, y1: float) -> void:
	kit._face(g.shell, c, Track.point(d0, s0, y0), Track.point(d1, s0, y0), Track.point(d1, s0, y1), Track.point(d0, s0, y1), Vector3.RIGHT)
	kit._face(g.shell, c, Track.point(d1, s0, y0), Track.point(d1, s1, y0), Track.point(d1, s1, y1), Track.point(d1, s0, y1), Vector3.FORWARD)
	kit._face(g.shell, c, Track.point(d0, s1, y0), Track.point(d0, s0, y0), Track.point(d0, s0, y1), Track.point(d0, s1, y1), Vector3.BACK)
	kit._face(g.shell, D27Kit.STONE, Track.point(d0, s0, y1), Track.point(d1, s0, y1), Track.point(d1, s1, y1), Track.point(d0, s1, y1), Vector3.UP)


# --- the towers far away ----------------------------------------------------------------------------------------------

## The paint of a tower.
static func tower_paint(road: Node, d0: float, sgn: float, was: String) -> String:
	if not on():
		return was
	var paints: Array = Config.value("d40_street", "towers")
	var i := _dice(d0 + sgn * 0.3, 7).randi() % paints.size()
	road._rs_colors["d40_tower_%d" % i] = paints[i]
	return "d40_tower_%d" % i


## Piers between the balconies, windows at the sides, a crown: after RoadBuilder._apartment.
static func tower(road: Node, d0: float, d1: float, f: float, b: float, n: int, fh: float, sgn: float, paint: String) -> void:
	if not on():
		return
	var r := _dice(d0 + sgn * 0.3, 8)
	var h := n * fh
	var out := -sgn
	var w := d1 - d0
	var bays := maxi(3, roundi(w / 4.2))
	var o := f + out * r.randf_range(1.25, 1.6)
	for i in bays + 1:      # walls between the balconies
		var d := lerpf(d0 + 0.7, d1 - 1.0, float(i) / bays)
		road._rs_box(paint, d, d + 0.3, minf(f, o), maxf(f, o), 0.0, h + 0.2)
	for e: float in [-1.0, 1.0]:
		var d := d0 if e < 0.0 else d1
		var x := d + e * 0.06
		for k in n:
			var y := k * fh
			for q: float in [0.2, 0.58]:
				var s0 := lerpf(f, b, q)
				var s1 := lerpf(f, b, q + 0.2)
				road._rs_box("sk_window", minf(d, x), maxf(d, x), minf(s0, s1), maxf(s0, s1), y + 0.9, y + 2.3)
			road._rs_box("sk_white", minf(d, d + e * 0.12), maxf(d, d + e * 0.12), minf(f, b), maxf(f, b), y + fh - 0.14, y + fh)
		var m0 := lerpf(f, b, 0.44)      # a stair tower in the middle of the side
		var m1 := lerpf(f, b, 0.54)
		road._rs_box(paint, minf(d, d + e * 0.5), maxf(d, d + e * 0.5), minf(m0, m1), maxf(m0, m1), 0.0, h + 1.8)
	var t0 := lerpf(f, b, 0.12)
	var t1 := lerpf(f, b, 0.5)
	for q: float in ([0.12, 0.66] if r.randf() < 0.6 else [0.3]):      # rooms and tanks on the roof
		var a := d0 + w * q
		road._rs_box(paint, a, a + w * 0.22, minf(t0, t1), maxf(t0, t1), h, h + r.randf_range(2.2, 4.2))
