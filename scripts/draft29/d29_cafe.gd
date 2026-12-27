class_name D29Cafe
extends Node3D
## Draft 29.7: a dark house of glass and hoardings on Zoo Road before Ganeshguri, with the APONG CAFE in it: a place of the story. After
## pictures of the real corner (only looked at); letters, badge and drawings are our own (cafe.res, scripts/tools/make_gauhati_sides.gd).
## One goes up the steps, through the doors and up the broad stairs, and stands before the long counter.
##   D29Cafe.build(places, site)   what is always there: the house, all that is solid, the people's places
##   the inside                    only while Player 1 is nearer than [d29_cafe] near (`_build`)
## In `frame`: x along the front, z out of it, the front at z = 0. He comes in / goes out: signal `entered`, `inside_now`.

signal entered(yes: bool)

const W := 19.0             # half the width
const D := 27.0             # how deep
const G := 0.9              # the ground floor lies so high
const F := 5.9              # the floor of the cafe
const C := 10.1             # its ceiling
const TOP := 21.0
const DOOR := 3.2           # half the width of the doors
const HALL := 5.0           # half the width of the hall behind them
const S0 := -3.5            # the stairs: from here ...
const S1 := -15.5           # ... to here
const SW := 1.7             # half their width
const HOLE := -6.0          # the hole over them begins here
const LAYER := 1 << 12      # the inside: the sun does not reach it

const COL := {"panel": Color(0.13, 0.13, 0.14, 1.0), "panel2": Color(0.2, 0.2, 0.21, 1.0), "stone": Color(0.4, 0.38, 0.36, D29Look.GRANITE), "step": Color(0.55, 0.52, 0.48, D29Look.GRANITE), "cream": Color(0.82, 0.74, 0.58, 1.0), "gold": Color(0.8, 0.58, 0.18, 1.0), "glass": Color(0.07, 0.09, 0.1, D29Look.GLASS),
	"lit": Color(1.0, 0.8, 0.48, 0.1), "lit2": Color(0.55, 0.45, 0.28, 0.1), "purple": Color(0.4, 0.12, 0.75, 0.1), "steel": Color(0.55, 0.57, 0.58, 1.0), "iron": Color(0.045, 0.045, 0.05, 1.0), "leaf": Color(0.17, 0.36, 0.13, D29Look.LEAF), "leaf2": Color(0.3, 0.46, 0.16, D29Look.LEAF), "pot": Color(0.24, 0.23, 0.22, 1.0),
	"trunk": Color(0.42, 0.33, 0.24, D29Look.LEAF), "wood": Color(0.42, 0.27, 0.15, 0.55), "wood2": Color(0.24, 0.15, 0.09, 0.55), "floor": Color(0.34, 0.23, 0.15, 0.55), "brick": Color(0.46, 0.23, 0.16, 0.4), "dark": Color(0.09, 0.09, 0.095, 1.0), "plaster": Color(0.31, 0.3, 0.3, 0.85), "marble": Color(0.6, 0.57, 0.52, D29Look.MARBLE),
	"tile_a": Color(0.78, 0.68, 0.4, D29Look.MARBLE), "tile_b": Color(0.09, 0.085, 0.08, D29Look.MARBLE), "yellow": Color(0.86, 0.62, 0.08, 1.0), "leather": Color(0.33, 0.16, 0.08, 1.0), "cognac": Color(0.55, 0.26, 0.1, 1.0), "black": Color(0.05, 0.05, 0.055, 1.0), "slat": Color(0.72, 0.5, 0.18, 0.55),
	"bulb": Color(1.0, 0.72, 0.34, 0.1), "white": Color(0.85, 0.83, 0.78, 1.0), "red": Color(0.62, 0.07, 0.07, 1.0), "drum": Color(0.42, 0.05, 0.06, 1.0), "tap": Color(0.75, 0.55, 0.22, 1.0), "ceil": Color(0.13, 0.125, 0.12, 0.55), "ale": Color(0.8, 0.45, 0.08, 1.0), "foam": Color(0.93, 0.9, 0.82, 1.0)}

var walk: D22Walk
var people: D29People
var city: D29City
var frame := Transform3D()
var inside: Node3D
var inside_now := false
var built := 0              # tests
var _t := 0.0
var _day := -1.0
var _dim := 1.0


static func on() -> bool:
	return Config.has_value("d29_cafe", "enabled") and bool(Config.value("d29_cafe", "enabled"))


static func n_(key: String) -> float:
	return float(Config.value("d29_cafe", key))


## A piece of cafe.res in points of 1024.
static func pic(g: D29Shapes, r: Rect2, a: Vector3, b: Vector3, high: float) -> void:
	g.picture("cafe", Rect2((r.position + Vector2(1.5, 1.5)) / 1024.0, (r.size - Vector2(3, 3)) / 1024.0), a, b, b + Vector3.UP * high, a + Vector3.UP * high)


const NAME := Rect2(0, 0, 1024, 160)
const HOUSE := Rect2(0, 160, 1024, 128)
const BADGE := Rect2(0, 288, 256, 256)
const TODAY := Rect2(256, 288, 256, 256)
const LIVE := Rect2(512, 288, 256, 256)
const MUG := Rect2(768, 288, 256, 256)
const BOTTLES := Rect2(0, 544, 512, 256)
const GUITAR := Rect2(512, 544, 256, 256)
const GOOD := Rect2(768, 544, 256, 256)
const CLOTHES := Rect2(0, 800, 512, 224)
const SWEETS := Rect2(512, 800, 512, 112)
const JEWELS := Rect2(512, 912, 512, 112)


# --- always there ----------------------------------------------------------------------------------------------------------------------------------

static func build(pl: D29Places, site: Transform3D) -> void:
	var f := site * Transform3D(Basis(), Vector3(0, 0, 6.0))
	pl.cafe = f
	var g := D29Shapes.new().paints(COL)
	g.frame = f
	# Body: the sides, the back, the roof.
	for s: float in [-1.0, 1.0]:
		g.block("panel2", Vector3(0.4, TOP, D), Vector3(s * (W - 0.2), TOP / 2, -D / 2))
		for y in 6:
			g.block("panel", Vector3(0.46, 0.1, D), Vector3(s * (W - 0.2), 2.6 + y * 3.4, -D / 2))
		for z in 7:
			g.block("panel", Vector3(0.46, TOP, 0.1), Vector3(s * (W - 0.2), TOP / 2, -1.5 - z * 4.0))
	g.block("panel2", Vector3(W * 2, TOP, 0.4), Vector3(0, TOP / 2, -D + 0.2))
	g.block("stone", Vector3(W * 2, 0.4, D), Vector3(0, TOP - 0.6, -D / 2))
	g.block("panel", Vector3(9, 2.8, 7), Vector3(-6, TOP + 1.0, -14))
	# The front, floor by floor: shops lit like gold, the band with the name, the windows of the cafe, hoardings above.
	for s: float in [-1.0, 1.0]:
		g.block("cream", Vector3(W - DOOR, 0.5, 0.5), Vector3(s * (W + DOOR) / 2, G + 0.0, -0.25))
		g.quad("lit2", Vector3(s * (W + DOOR) / 2 - 7.5, G + 0.3, -0.42), Vector3(s * (W + DOOR) / 2 + 7.5, G + 0.3, -0.42), Vector3(s * (W + DOOR) / 2 + 7.5, 4.4, -0.42), Vector3(s * (W + DOOR) / 2 - 7.5, 4.4, -0.42), true)
		for k in 5:
			g.block("cream", Vector3(0.55, 4.0, 0.6), Vector3(s * (DOOR + 0.3 + k * 3.8), G + 1.9, -0.2))
		for k in 4:
			var x := s * (DOOR + 2.2 + k * 3.8)
			g.block("gold", Vector3(3.2, 0.07, 0.1), Vector3(x, 3.5, -0.2))
			for q in 3:      # what lies in the windows
				if s < 0.0:
					g.turned(["yellow", "ale", "white"][(q + k) % 3], Vector3(x - 0.9 + q * 0.9, G + 0.95, -0.33), [[0.26, 0.0], [0.22, 0.12], [0.1, 0.3], [0.0, 0.42]], 8)
					g.block("wood", Vector3(0.7, 0.7, 0.16), Vector3(x - 0.9 + q * 0.9, G + 0.6, -0.33))
				else:
					g.post("black", 0.13, 1.35, Vector3(x - 0.9 + q * 0.9, G + 0.25, -0.33), 8, 0.09)
					g.turned("gold", Vector3(x - 0.9 + q * 0.9, G + 1.55, -0.33), [[0.13, 0.0], [0.16, 0.03], [0.13, 0.06]], 9)
		pic(g, SWEETS if s < 0.0 else JEWELS, Vector3(s * 11.2 - 3.4, 3.62, 0.12), Vector3(s * 11.2 + 3.4, 3.62, 0.12), 1.45)
		g.block("black", Vector3(7.0, 1.6, 0.2), Vector3(s * 11.2, 4.34, 0.0))
	g.block("cream", Vector3(DOOR * 2 + 0.6, 0.9, 0.7), Vector3(0, 4.95, -0.2))
	g.block("black", Vector3(W * 2 + 0.3, 1.7, 0.7), Vector3(0, 6.1, -0.05))
	pic(g, HOUSE, Vector3(-5.8, 5.36, 0.32), Vector3(5.8, 5.36, 0.32), 1.45)
	for x: float in [-1.0, 1.0]:
		g.block("lit", Vector3(W - 7.0, 0.07, 0.06), Vector3(x * (W + 7.0) / 2, 5.3, 0.33))
	for k in 11:          # windows of the cafe
		g.block("iron", Vector3(0.14, 2.7, 0.3), Vector3(-W + 0.5 + k * (W * 2 - 1.0) / 10.0, 8.25, -0.2))
	g.block("iron", Vector3(W * 2, 0.12, 0.3), Vector3(0, 8.3, -0.2))
	g.block("panel", Vector3(W * 2 + 0.2, 2.6, 0.6), Vector3(0, 10.9, -0.1))
	g.block("black", Vector3(16.4, 2.45, 0.3), Vector3(-7.0, 10.95, 0.25))
	pic(g, NAME, Vector3(-14.4, 9.82, 0.42), Vector3(0.4, 9.82, 0.42), 2.3)
	pic(g, BADGE, Vector3(3.4, 9.75, 0.24), Vector3(5.9, 9.75, 0.24), 2.4)
	for k in 6:           # small lamps that look down on the letters
		var x := -13.4 + k * 2.6
		g.bar("iron", Vector3(x, 12.15, 0.3), Vector3(x, 12.45, 1.05), 0.05)
		g.block("lit", Vector3(0.3, 0.08, 0.16), Vector3(x, 12.38, 1.08))
	g.block("panel", Vector3(W * 2 + 0.2, TOP - 12.2, 0.6), Vector3(0, (TOP + 12.2) / 2, -0.1))
	g.block("steel", Vector3(14.4, 6.6, 0.2), Vector3(-8.2, 16.4, 0.3))
	pic(g, CLOTHES, Vector3(-15.2, 13.3, 0.42), Vector3(-1.2, 13.3, 0.42), 6.15)
	g.block("steel", Vector3(6.6, 6.6, 0.2), Vector3(4.2, 16.4, 0.3))
	pic(g, GOOD, Vector3(1.1, 13.3, 0.42), Vector3(7.3, 13.3, 0.42), 6.2)
	for x in 8:
		g.block("steel", Vector3(0.14, 7.6, 0.9), Vector3(9.2 + x * 1.3, 16.6, 0.35))
	g.block("panel2", Vector3(W * 2 + 0.8, 0.5, 1.4), Vector3(0, TOP, 0.0))
	# Terrace and steps.
	g.block("step", Vector3(30.0, G, 4.5), Vector3(0, G / 2, 2.25))
	for k in 5:
		g.block("step", Vector3(14.0, G * (5 - k) / 6.0, 0.36), Vector3(0, G * (5 - k) / 12.0, 4.68 + k * 0.36))
	for x: float in [-1.0, 1.0]:
		for z: float in [0.0]:
			g.bar("steel", Vector3(x * 7.1, G + 0.9, 4.4), Vector3(x * 7.1, 0.9, 6.3), 0.06)
			g.bar("steel", Vector3(x * 7.1, G, 4.4), Vector3(x * 7.1, G + 0.9, 4.4), 0.06)
			g.bar("steel", Vector3(x * 7.1, 0, 6.3), Vector3(x * 7.1, 0.9, 6.3), 0.06)
		g.bar("steel", Vector3(x * 7.1, G + 0.95, 4.4), Vector3(x * 14.9, G + 0.95, 4.4), 0.05)
		for k in 6:
			g.bar("steel", Vector3(x * (7.1 + k * 1.56), G, 4.4), Vector3(x * (7.1 + k * 1.56), G + 0.95, 4.4), 0.04)
		for k in 2:       # palms in pots, violet light in them
			var q := Vector3(x * (5.6 + k * 4.6), G, 2.6)
			g.turned("pot", q, [[0.42, 0.0], [0.6, 0.6], [0.64, 0.68], [0.0, 0.62]], 12)
			g.block("purple", Vector3(0.5, 0.05, 0.5), q + Vector3.UP * 0.7)
			g.post("trunk", 0.12, 2.3, q + Vector3.UP * 0.6, 8, 0.08)
			for i in 11:
				var a := TAU * i / 11 + k
				var dir := Vector3(cos(a), 0, sin(a))
				var side := dir.cross(Vector3.UP) * 0.17
				var from := q + Vector3.UP * 2.85
				var mid := from + dir * 0.75 + Vector3.UP * (0.45 - 0.2 * (i % 2))
				g.quad("leaf" if i % 2 else "leaf2", from - side * 0.3, mid - side, mid + side, from + side * 0.3, true)
				g.quad("leaf" if i % 2 else "leaf2", mid - side, mid + dir * 0.85 - Vector3.UP * 0.6, mid + dir * 0.85 - Vector3.UP * 0.6, mid + side, true)
			pl.hard(f, Vector3(1.1, 1.6, 1.1), q + Vector3.UP * 0.8)
	# The forecourt: paving, a low rail with hedges at the road, two red towers with the name of the sweet shop, parked cars.
	g.quad("stone", Vector3(-21, 0.02, 6.4), Vector3(-21, 0.02, 17.0), Vector3(21, 0.02, 17.0), Vector3(21, 0.02, 6.4))
	for s: float in [-1.0, 1.0]:
		g.block("panel2", Vector3(13.5, 0.45, 0.6), Vector3(s * 12.4, 0.22, 16.2))
		g.block("leaf", Vector3(13.2, 0.4, 0.5), Vector3(s * 12.4, 0.62, 16.2))
		g.bar("iron", Vector3(s * 5.7, 1.0, 16.6), Vector3(s * 19.1, 1.0, 16.6), 0.05)
		for k in 10:
			g.bar("iron", Vector3(s * (5.7 + k * 1.488), 0, 16.6), Vector3(s * (5.7 + k * 1.488), 1.0, 16.6), 0.04)
		pl.hard(f, Vector3(13.5, 1.0, 0.9), Vector3(s * 12.4, 0.5, 16.35))
		var o := Vector3(s * 6.6, 0, 14.6)
		g.block("red", Vector3(1.05, 5.4, 0.35), o + Vector3.UP * 2.7)
		for q: float in [-1.0, 1.0]:      # the words run upwards
			var z := 0.185 * q
			var r := Rect2((SWEETS.position + Vector2(2, 2)) / 1024.0, (SWEETS.size - Vector2(4, 4)) / 1024.0)
			g.picture("cafe", r, o + Vector3(0.45 * q, 0.7, z), o + Vector3(0.45 * q, 4.9, z), o + Vector3(-0.45 * q, 4.9, z), o + Vector3(-0.45 * q, 0.7, z))
		pl.hard(f, Vector3(1.05, 5.4, 0.35), o + Vector3.UP * 2.7)
	pl.put(g, "CafeHouse", 600.0)
	for q: Array in [[Vector3(-16.5, 0.05, 11.0), "car"], [Vector3(-13.2, 0.05, 11.2), "van"], [Vector3(-9.9, 0.05, 11.0), "car"], [Vector3(10.0, 0.05, 11.0), "car"], [Vector3(13.4, 0.05, 10.8), "scooter"], [Vector3(14.6, 0.05, 10.8), "motorbike"], [Vector3(15.8, 0.05, 10.8), "scooter"]]:
		pl.parked.append([f * q[0], atan2(-f.basis.z.x, -f.basis.z.z), q[1]])
	pl.spots["cafe"] = f * Vector3(0, 0.05, 9.5)
	_solid(pl, f)
	for q: Array in [[Vector3(-3.0, G, 3.0), Vector3(1, 0, 0), "talk"], [Vector3(-2.0, G, 3.0), Vector3(-1, 0, 0), "talk"], [Vector3(4.4, G, 3.6), Vector3(0, 0, 1), "phone"], [Vector3(-8.0, G, 3.6), Vector3(0, 0, -1), "stand"], [Vector3(11.5, G, 3.4), Vector3(0, 0, -1), "stand"], [Vector3(2.6, 0, 12.0), Vector3(-1, 0, 0.3), "talk"], [Vector3(1.5, 0, 12.2), Vector3(1, 0, -0.2), "talk"],
			[Vector3(-3.8, G, -1.6), Vector3(1, 0, 0.6), "phone"], [Vector3(-2.6, F, -22.9), Vector3(0, 0, 1), "stand"], [Vector3(3.4, F, -22.9), Vector3(0, 0, 1), "stand"], [Vector3(-5.6, F, -19.7), Vector3(1, 0, -0.3), "talk"], [Vector3(-4.6, F, -19.7), Vector3(-1, 0, -0.3), "talk"], [Vector3(5.6, F, -19.8), Vector3(0, 0, -1), "stand"],
			[Vector3(14.6, F + 0.3, -23.6), Vector3(-0.3, 0, 1), "stand"], [Vector3(11.6, F, -18.4), Vector3(0.5, 0, -1), "stand"], [Vector3(10.4, F, -18.0), Vector3(0.7, 0, -1), "phone"], [Vector3(9.0, F, -9.6), Vector3(0.2, 0, -1), "stand"], [Vector3(-10.4, F, -2.0), Vector3(0, 0, 1), "phone"]]:
		pl.stand(f, q[0] + Vector3.UP * 0.02, q[1], q[2])


const BOOTHS := [-4.4, -8.2, -12.0, -15.8]
const TABLES := [Vector3(9.4, 0, -4.6), Vector3(13.6, 0, -4.8), Vector3(9.4, 0, -11.4), Vector3(13.8, 0, -10.2), Vector3(13.8, 0, -15.0), Vector3(9.0, 0, -15.6), Vector3(5.0, 0, -3.4), Vector3(-5.0, 0, -3.4)]
const POSTS := [Vector3(-7.0, 0, -6.0), Vector3(7.0, 0, -7.6), Vector3(-7.0, 0, -17.0), Vector3(7.0, 0, -18.4)]


static func _solid(pl: D29Places, f: Transform3D) -> void:
	var up := 28.0
	for s: float in [-1.0, 1.0]:
		pl.hard(f, Vector3(0.5, up, D), Vector3(s * (W - 0.25), up / 2, -D / 2))
		pl.hard(f, Vector3(W - DOOR, F + 0.9, 0.5), Vector3(s * (W + DOOR) / 2, (F + 0.9) / 2, -0.25))      # the front beside the doors
		pl.hard(f, Vector3(0.3, F - 0.3, D), Vector3(s * (HALL + 0.15), (F - 0.3) / 2, -D / 2))
		pl.hard(f, Vector3(7.9, 1.0, 0.1), Vector3(s * 11.0, G + 0.5, 4.42))
	pl.hard(f, Vector3(W * 2, up, 0.5), Vector3(0, up / 2, -D + 0.25))
	pl.hard(f, Vector3(W * 2, up - F - 0.9, 0.5), Vector3(0, (up + F + 0.9) / 2, -0.25))           # the front above them: the panes too
	pl.hard(f, Vector3(DOOR * 2, F + 0.9 - 4.5, 0.5), Vector3(0, (F + 0.9 + 4.5) / 2, -0.25))
	pl.hard(f, Vector3(W * 2, up - C, D), Vector3(0, (up + C) / 2, -D / 2))                       # the ceiling
	pl.hard(f, Vector3(30.0, G, 4.5), Vector3(0, G / 2, 2.25))
	pl.hard(f, Vector3(HALL * 2, G, D), Vector3(0, G / 2, -D / 2))
	var a := Vector3(0, 0.0, 6.45)
	var b := Vector3(0, G, 4.45)
	_slope(pl, f, a, b, 14.0)
	_slope(pl, f, Vector3(0, G, S0), Vector3(0, F, S1), SW * 2)
	for q: Array in _floor():
		pl.hard(f, Vector3(q[2] - q[0], 0.4, q[3] - q[1]), Vector3((q[0] + q[2]) / 2, F - 0.2, (q[1] + q[3]) / 2))
	for s: float in [-1.0, 1.0]:
		pl.hard(f, Vector3(0.1, 1.1, HOLE - S1), Vector3(s * (SW + 0.1), F + 0.55, (HOLE + S1) / 2))
		var way := Vector3(0, F - G, S1 - S0)
		var bas := Basis(Vector3.RIGHT, way.normalized().cross(Vector3.RIGHT) * -1.0, -way.normalized())
		pl.city.solid(Vector3(0.1, 1.2, way.length()), f * (Vector3(s * (SW + 0.1), (G + F) / 2 + 0.5, (S0 + S1) / 2)), f.basis * bas)
	pl.hard(f, Vector3(SW * 2 + 0.3, 1.1, 0.1), Vector3(0, F + 0.55, HOLE))
	pl.hard(f, Vector3(HALL * 2, F - G - 0.6, 0.2), Vector3(0, (F + G) / 2 - 0.3, S1 + 1.6))      # nobody gets under the upper stairs
	pl.hard(f, Vector3(16.6, 1.15, 0.9), Vector3(0, F + 0.57, -21.4))
	for s: float in [-1.0, 1.0]:
		pl.hard(f, Vector3(0.8, 1.15, 2.0), Vector3(s * 7.9, F + 0.57, -22.8))
	pl.hard(f, Vector3(17.0, 3.6, 0.9), Vector3(0, F + 1.8, -26.2))
	for z: float in BOOTHS:
		for s: float in [-1.0, 1.0]:
			pl.hard(f, Vector3(2.6, 1.15, 0.8), Vector3(-W + 1.8, F + 0.57, z + s * 1.14))
		pl.hard(f, Vector3(2.0, 0.76, 0.85), Vector3(-W + 1.6, F + 0.38, z))
	for q: Vector3 in TABLES:
		pl.hard(f, Vector3(0.95, 0.76, 0.95), q + Vector3.UP * (F + 0.38))
	for q: Vector3 in POSTS:
		pl.hard(f, Vector3(0.62, 4.2, 0.62), q + Vector3.UP * (F + 2.1))
	pl.hard(f, Vector3(7.4, 0.3, 5.6), Vector3(14.8, F + 0.15, -23.6))
	pl.hard(f, Vector3(1.7, 1.0, 1.4), Vector3(16.4, F + 0.8, -25.2))
	for s: float in [-1.0, 1.0]:
		pl.hard(f, Vector3(9.4, 1.05, 0.5), Vector3(s * 12.6, F + 0.52, -0.95))


## Rectangles [x0, z0, x1, z1] of the floor of the cafe round the hole of the stairs.
static func _floor() -> Array:
	return [[-W, -D, W, S1], [-W, HOLE, W, 0.0], [-W, S1, -SW, HOLE], [SW, S1, W, HOLE]]


static func _slope(pl: D29Places, f: Transform3D, a: Vector3, b: Vector3, wide: float) -> void:
	var way := (b - a).normalized()
	var bas := Basis(Vector3.RIGHT, way.cross(Vector3.RIGHT) * -1.0, -way)
	pl.city.solid(Vector3(wide, 0.3, a.distance_to(b)), f * ((a + b) / 2 - bas.y * 0.15), f.basis * bas)


# --- while he is near --------------------------------------------------------------------------------------------------------------------------------

func begin(w: D22Walk, p: D29People, c: D29City, f: Transform3D) -> void:
	walk = w
	people = p
	city = c
	frame = f


func _process(delta: float) -> void:
	if walk == null:
		return
	var q := frame.affine_inverse() * walk.at
	var in_ := absf(q.x) < W and q.z < -0.6 and q.z > -D and q.y > 0.3 and q.y < C
	if in_ != inside_now:
		inside_now = in_
		entered.emit(in_)
	_shade(delta, in_)
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.3
	var d := q.distance_to(Vector3(0, 0, -6))
	if inside == null and d < n_("near"):
		_build()
	elif inside != null and d > n_("near") + 20.0:
		inside.queue_free()
		inside = null


## Inside it is darker than in the street.
func _shade(delta: float, in_: bool) -> void:
	var e := walk.cam.environment if walk.cam else null
	if e == null or not in_ and _dim > 0.999:
		_day = -1.0
		_dim = 1.0
		return
	if _day < 0.0:
		_day = e.ambient_light_energy
	_dim = move_toward(_dim, n_("dim") if in_ else 1.0, delta * 1.1)
	e.ambient_light_energy = _day * _dim


func _exit_tree() -> void:
	if walk and is_instance_valid(walk) and walk.cam and walk.cam.environment and _day > 0.0:
		walk.cam.environment.ambient_light_energy = _day


func _build() -> void:
	built += 1
	var t0 := Time.get_ticks_msec()
	inside = Node3D.new()
	inside.name = "Inside"
	inside.transform = frame
	add_child(inside)
	if city.sun:
		city.sun.light_cull_mask = 0xFFFFF & ~LAYER
	var g := D29Shapes.new().paints(COL)
	_hall(g)
	_room(g)
	_bar(g)
	_left(g)
	_right(g)
	_stage(g)
	_ceiling(g)
	var m := g.node(0.0, false)
	m.name = "CafeInside"
	m.layers = LAYER
	inside.add_child(m)
	_panes()
	_lamps()
	_guests()
	print("[D29Cafe] inside built in %d ms, %d triangles (d29_cafe.gd _build; [d29_cafe] near)" % [Time.get_ticks_msec() - t0, g._i.size() / 3])


## The hall behind the doors and the stairs.
func _hall(g: D29Shapes) -> void:
	for x in 5:
		for z in 7:
			g.block("marble" if (x + z) % 2 else "stone", Vector3(1.98, 0.03, 1.98), Vector3(-4.0 + x * 2.0, G + 0.005, -1.0 - z * 2.0))
	for s: float in [-1.0, 1.0]:
		g.quad("plaster", Vector3(s * HALL, G, 0), Vector3(s * HALL, G, S1), Vector3(s * HALL, F - 0.4, S1), Vector3(s * HALL, F - 0.4, 0), true)
		g.block("wood", Vector3(0.06, 1.1, 13.5), Vector3(s * (HALL - 0.03), G + 0.55, -7.0))
		g.block("gold", Vector3(0.08, 0.05, 13.5), Vector3(s * (HALL - 0.04), G + 1.12, -7.0))
		g.quad("plaster", Vector3(s * DOOR, G, -0.52), Vector3(s * HALL, G, -0.52), Vector3(s * HALL, F - 0.4, -0.52), Vector3(s * DOOR, F - 0.4, -0.52), true)
	for k in 2:
		pic(g, [TODAY, GOOD][k], Vector3(HALL - 0.05, G + 1.5, -1.6 - k * 2.6), Vector3(HALL - 0.05, G + 1.5, -3.2 - k * 2.6), 1.6)
		pic(g, [LIVE, MUG][k], Vector3(-HALL + 0.05, G + 1.5, -3.2 - k * 2.6), Vector3(-HALL + 0.05, G + 1.5, -1.6 - k * 2.6), 1.6)
	g.quad("wood", Vector3(-HALL, F - 0.41, HOLE), Vector3(HALL, F - 0.41, HOLE), Vector3(HALL, F - 0.41, 0), Vector3(-HALL, F - 0.41, 0), true)
	for s: float in [-1.0, 1.0]:
		g.quad("wood", Vector3(s * SW, F - 0.41, S1), Vector3(s * HALL, F - 0.41, S1), Vector3(s * HALL, F - 0.41, HOLE), Vector3(s * SW, F - 0.41, HOLE), true)
		g.quad("wood2", Vector3(s * SW, F - 0.42, HOLE), Vector3(s * SW, F - 0.42, S1), Vector3(s * SW, F, S1), Vector3(s * SW, F, HOLE), true)
	g.quad("wood2", Vector3(-SW, F - 0.42, HOLE), Vector3(SW, F - 0.42, HOLE), Vector3(SW, F, HOLE), Vector3(-SW, F, HOLE), true)
	g.quad("plaster", Vector3(-HALL, G, S1 + 1.7), Vector3(HALL, G, S1 + 1.7), Vector3(HALL, F - 0.4, S1 + 1.7), Vector3(-HALL, F - 0.4, S1 + 1.7), true)
	for x: float in [-2.4, 2.4]:
		g.block("lit", Vector3(0.12, 0.04, 5.0), Vector3(x, F - 0.44, -3.2))
	# Steps with a line of light, a rail of brass and dark glass.
	var many := 28
	for k in many:
		var y := G + (k + 1) * (F - G) / many
		var z := S0 - (k + 0.5) * (S0 - S1) / many
		g.block("wood", Vector3(SW * 2, 0.06, (S0 - S1) / many + 0.05), Vector3(0, y - 0.03, z))
		g.block("wood2", Vector3(SW * 2, (F - G) / many, 0.03), Vector3(0, y - (F - G) / many / 2 - 0.03, z + (S0 - S1) / many / 2))
		if k % 2 == 0:
			g.block("lit", Vector3(SW * 2 - 0.3, 0.015, 0.02), Vector3(0, y - 0.075, z + (S0 - S1) / many / 2 + 0.02))
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * (SW + 0.08), G, S0)
		var b := Vector3(s * (SW + 0.08), F, S1)
		g.quad("wood2", a + Vector3.DOWN * 0.1, b + Vector3.DOWN * 0.4, b + Vector3.UP * 0.15, a + Vector3.UP * 0.25, true)
		g.bar("gold", a + Vector3.UP * 1.05, b + Vector3.UP * 1.05, 0.06)
		for k in 9:
			g.bar("iron", a.lerp(b, k / 8.0), a.lerp(b, k / 8.0) + Vector3.UP * 1.05, 0.035)
		var u := Vector3(s * (SW + 0.08), F, HOLE)
		g.bar("gold", b + Vector3.UP * 1.05, u + Vector3.UP * 1.05, 0.06)
		for k in 8:
			g.bar("iron", b.lerp(u, k / 7.0), b.lerp(u, k / 7.0) + Vector3.UP * 1.05, 0.035)
	g.quad("wood2", Vector3(-SW, G - 0.2, S0 - 0.2), Vector3(SW, G - 0.2, S0 - 0.2), Vector3(SW, F - 0.42, S1), Vector3(-SW, F - 0.42, S1), true)
	g.bar("gold", Vector3(-SW - 0.08, F + 1.05, HOLE), Vector3(SW + 0.08, F + 1.05, HOLE), 0.06)
	for k in 5:
		g.bar("iron", Vector3(-SW + k * SW / 2, F, HOLE), Vector3(-SW + k * SW / 2, F + 1.05, HOLE), 0.035)
	for s: float in [-1.0, 1.0]:
		_plant(g, Vector3(s * 4.2, G, -1.2), 1.5)


func _plant(g: D29Shapes, at: Vector3, h: float) -> void:
	g.turned("pot", at, [[0.2, 0.0], [0.3, 0.42], [0.32, 0.48], [0.0, 0.44]], 10)
	for i in 14:
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP) * 0.09
		var from := at + Vector3.UP * 0.44 + d * 0.06
		var top := at + Vector3.UP * (0.6 + h * (0.35 + 0.045 * i)) + d * (0.5 - 0.02 * i)
		g.quad("leaf" if i % 3 else "leaf2", from - side * 0.3, top - side, top + d * 0.22 - Vector3.UP * 0.12, top + side, true)


## Floor, walls, posts.
func _room(g: D29Shapes) -> void:
	for q: Array in _floor():
		g.quad("floor", Vector3(q[0], F + 0.005, q[3]), Vector3(q[2], F + 0.005, q[3]), Vector3(q[2], F + 0.005, q[1]), Vector3(q[0], F + 0.005, q[1]))
	for x in 18:          # the checked floor before the counter
		for z in 5:
			var a := Vector3(-8.1 + x * 0.9, F + 0.012, -16.6 - z * 0.9)
			g.quad("tile_a" if (x + z) % 2 else "tile_b", a, a + Vector3(0.9, 0, 0), a + Vector3(0.9, 0, -0.9), a + Vector3(0, 0, -0.9))
	g.quad("brick", Vector3(-W + 0.45, F, 0), Vector3(-W + 0.45, F, -D), Vector3(-W + 0.45, C, -D), Vector3(-W + 0.45, C, 0), true)
	g.quad("plaster", Vector3(W - 0.45, F, 0), Vector3(W - 0.45, F, -D), Vector3(W - 0.45, C, -D), Vector3(W - 0.45, C, 0), true)
	g.quad("plaster", Vector3(-W, F, -D + 0.45), Vector3(W, F, -D + 0.45), Vector3(W, C, -D + 0.45), Vector3(-W, C, -D + 0.45), true)
	g.quad("ceil", Vector3(-W, C, -D), Vector3(W, C, -D), Vector3(W, C, 0), Vector3(-W, C, 0), true)
	g.quad("plaster", Vector3(-W, F, -0.42), Vector3(W, F, -0.42), Vector3(W, F + 0.95, -0.42), Vector3(-W, F + 0.95, -0.42), true)
	g.quad("plaster", Vector3(-W, 9.6, -0.42), Vector3(W, 9.6, -0.42), Vector3(W, C, -0.42), Vector3(-W, C, -0.42), true)
	for q: Vector3 in POSTS:
		g.block("brick" if q.x < 0 else "plaster", Vector3(0.6, C - F, 0.6), q + Vector3.UP * (F + C) / 2)
		g.block("wood", Vector3(0.7, 1.1, 0.7), q + Vector3.UP * (F + 0.55))
		g.block("gold", Vector3(0.72, 0.04, 0.72), q + Vector3.UP * (F + 1.12))
	# Doors in the back: kitchen, rooms.
	for x: float in [-13.0, -10.4]:
		g.block("wood2", Vector3(1.5, 2.5, 0.12), Vector3(x, F + 1.25, -D + 0.52))
		g.block("wood", Vector3(1.15, 2.2, 0.14), Vector3(x, F + 1.12, -D + 0.54))
		g.post("glass", 0.2, 0.02, Vector3(x, F + 1.7, -D + 0.62), 10)
		g.block("lit", Vector3(0.9, 0.2, 0.06), Vector3(x, F + 2.75, -D + 0.52))


func _stool(g: D29Shapes, at: Vector3) -> void:
	g.post("iron", 0.2, 0.03, at, 10)
	g.post("steel", 0.03, 0.74, at, 6)
	g.post("steel", 0.15, 0.02, at + Vector3.UP * 0.28, 8)
	g.post("cognac", 0.2, 0.09, at + Vector3.UP * 0.73, 12)


func _mug(g: D29Shapes, at: Vector3) -> void:
	g.post("ale", 0.042, 0.12, at, 7)
	g.post("foam", 0.044, 0.03, at + Vector3.UP * 0.12, 7)


## The long counter, the taps, the lit shelves, a black frame with hanging green over it.
func _bar(g: D29Shapes) -> void:
	g.block("wood2", Vector3(16.4, 1.02, 0.6), Vector3(0, F + 0.51, -21.45))
	for k in 82:
		g.block("slat", Vector3(0.1, 0.86, 0.06), Vector3(-8.1 + k * 0.2, F + 0.52, -21.12))
	g.block("bulb", Vector3(16.2, 0.03, 0.03), Vector3(0, F + 1.0, -21.02))
	g.block("bulb", Vector3(16.2, 0.03, 0.03), Vector3(0, F + 0.07, -21.08))
	g.block("stone", Vector3(16.9, 0.07, 0.95), Vector3(0, F + 1.09, -21.35))
	g.bar("gold", Vector3(-8.1, F + 0.2, -20.85), Vector3(8.1, F + 0.2, -20.85), 0.05)
	for s: float in [-1.0, 1.0]:
		g.block("wood2", Vector3(0.6, 1.02, 2.0), Vector3(s * 7.9, F + 0.51, -22.7))
		g.block("stone", Vector3(0.8, 0.07, 2.1), Vector3(s * 7.9, F + 1.09, -22.8))
	for k in 9:
		_stool(g, Vector3(-7.0 + k * 1.75, F, -20.35))
	for x: float in [-1.6, 1.6]:      # taps of brass
		g.post("tap", 0.05, 0.42, Vector3(x - 0.3, F + 1.12, -21.5), 8)
		g.post("tap", 0.05, 0.42, Vector3(x + 0.3, F + 1.12, -21.5), 8)
		g.bar("tap", Vector3(x - 0.55, F + 1.56, -21.5), Vector3(x + 0.55, F + 1.56, -21.5), 0.13)
		for k in 4:
			var q := Vector3(x - 0.42 + k * 0.28, F + 1.56, -21.42)
			g.bar("steel", q, q + Vector3(0, -0.16, 0.1), 0.025)
			g.post(["red", "yellow", "white", "black"][k], 0.03, 0.2, q + Vector3(0, 0.08, 0), 7, 0.02)
		g.block("steel", Vector3(1.1, 0.02, 0.3), Vector3(x, F + 1.13, -21.28))
	for x: float in [-5.4, -4.9, -3.2, 0.3, 4.4, 5.1, 6.6]:
		_mug(g, Vector3(x, F + 1.125, -21.2))
	for x: float in [-6.6, 3.4]:
		g.block("black", Vector3(0.42, 0.3, 0.04), Vector3(x, F + 1.3, -21.6), 0.2)
	# Shelves: the picture of the lit fridges, above them wood with glasses and kegs.
	g.block("black", Vector3(16.8, 4.0, 0.3), Vector3(0, F + 2.0, -26.4))
	for k in 4:
		var x := -6.15 + k * 4.1
		pic(g, BOTTLES, Vector3(x - 1.95, F + 0.25, -26.0), Vector3(x + 1.95, F + 0.25, -26.0), 1.95)
		g.block("black", Vector3(4.1, 0.22, 0.7), Vector3(x, F + 0.11, -26.1))
		g.block("bulb", Vector3(3.8, 0.04, 0.05), Vector3(x, F + 2.26, -25.95))
	g.block("wood", Vector3(16.6, 0.07, 0.55), Vector3(0, F + 2.36, -26.0))
	for k in 7:
		var x := -7.2 + k * 2.4
		if k % 2 == 0:
			g.cyl("steel", 0.24, 0.62, g.frame * Vector3(x, F + 2.65, -26.0), "z" , 12)
			g.cyl("yellow", 0.245, 0.1, g.frame * Vector3(x, F + 2.65, -26.0), "z", 12)
		else:
			for q in 6:
				g.post(["ale", "leaf", "red", "white"][q % 4], 0.05, 0.3, Vector3(x - 0.5 + q * 0.2, F + 2.4, -26.0), 6, 0.025)
	g.block("black", Vector3(6.4, 0.94, 0.06), Vector3(0, F + 3.7, -20.62))
	pic(g, NAME, Vector3(-2.9, F + 3.25, -20.58), Vector3(2.9, F + 3.25, -20.58), 0.9)
	for x: float in [-6.0, 0.0, 6.0]:
		pic(g, BADGE, Vector3(x - 0.5, F + 2.75, -26.2), Vector3(x + 0.5, F + 2.75, -26.2), 1.0)
	# The frame over the counter, green hanging from it, glasses, lamps.
	for z: float in [-22.1, -20.7]:
		g.bar("iron", Vector3(-8.3, F + 2.7, z), Vector3(8.3, F + 2.7, z), 0.07)
		g.bar("iron", Vector3(-8.3, F + 3.2, z), Vector3(8.3, F + 3.2, z), 0.07)
	for k in 7:
		var x := -8.3 + k * 2.766
		g.bar("iron", Vector3(x, F + 2.7, -22.1), Vector3(x, F + 2.7, -20.7), 0.05)
		g.bar("iron", Vector3(x, F + 2.7, -20.7), Vector3(x, C, -20.7), 0.05)
		g.bar("iron", Vector3(x, F + 2.7, -22.1), Vector3(x, C, -22.1), 0.05)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in 150:
		var p := Vector3(rng.randf_range(-8.3, 8.3), F + 3.2, -20.7 + rng.randf_range(-0.16, 0.16))
		var l := rng.randf_range(0.3, 0.95)
		var a := rng.randf() * TAU
		var side := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.06, 0.12)
		g.quad(["leaf", "leaf2", "leaf"][k % 3], p - side, p + side + Vector3.DOWN * l * 0.4, p + Vector3.DOWN * l, p - side + Vector3.DOWN * l * 0.5, true)
	for k in 13:         # small red hearts of paper on a string
		var x := -7.8 + k * 1.3
		var p := Vector3(x, F + 2.55 - 0.1 * (k % 2), -20.45)
		g.quad("red", p + Vector3(0, -0.13, 0), p + Vector3(0.12, 0.03, 0), p + Vector3(0.06, 0.1, 0), p + Vector3(0, 0.05, 0), true)
		g.quad("red", p + Vector3(0, -0.13, 0), p + Vector3(0, 0.05, 0), p + Vector3(-0.06, 0.1, 0), p + Vector3(-0.12, 0.03, 0), true)


## Booths of brown leather along the wall of bricks, drawings in frames, chalk boards.
func _left(g: D29Shapes) -> void:
	for i in BOOTHS.size() * 2:
		var s := -1.0 if i % 2 else 1.0      # (this bench stands behind or before its table)
		var z: float = BOOTHS[i / 2] + s * 1.35
		g.block("leather", Vector3(2.5, 1.1, 0.22), Vector3(-W + 1.8, F + 0.6, z))
		for k in 5:       # quilted
			g.block("cognac", Vector3(0.42, 0.55, 0.26), Vector3(-W + 0.8 + k * 0.5, F + 0.86, z))
		g.block("leather", Vector3(2.5, 0.2, 0.52), Vector3(-W + 1.8, F + 0.44, z - s * 0.34))
		g.block("wood2", Vector3(2.4, 0.34, 0.44), Vector3(-W + 1.8, F + 0.17, z - s * 0.32))
		g.block("wood", Vector3(0.1, 1.25, 0.3), Vector3(-W + 3.1, F + 0.62, z))
	for i in BOOTHS.size():
		var z: float = BOOTHS[i] + 0.1
		if i > 0:
			_plant(g, Vector3(-W + 1.5, F, (BOOTHS[i] + BOOTHS[i - 1]) / 2), 1.2)
		g.block("wood", Vector3(2.0, 0.07, 0.85), Vector3(-W + 1.6, F + 0.73, z - 0.1))
		g.post("iron", 0.05, 0.7, Vector3(-W + 1.7, F, z - 0.1), 7)
		_meal(g, Vector3(-W + 1.5, F + 0.765, z - 0.1), i)
		var r: Rect2 = [TODAY, MUG, GUITAR, LIVE][i]
		var at := Vector3(-W + 0.5, F + 1.75, z)
		g.block("wood2", Vector3(0.05, 1.45, 1.45), at + Vector3(0, 0.65, -0.1))
		pic(g, r, at + Vector3(0.05, 0.0, 0.55), at + Vector3(0.05, 0.0, -0.75), 1.3)
		_hanging(g, Vector3(-W + 1.7, F + 2.15, z - 0.1), "yellow" if i % 2 else "black")


## Plates, glasses, a bottle of sauce.
func _meal(g: D29Shapes, at: Vector3, n: int) -> void:
	g.post("white", 0.13, 0.015, at + Vector3(0.1, 0, 0.1), 10)
	g.turned("ale" if n % 2 else "leaf2", at + Vector3(0.1, 0.012, 0.1), [[0.09, 0.0], [0.06, 0.04], [0.0, 0.05]], 7)
	_mug(g, at + Vector3(-0.2, 0, 0.18))
	if n % 3 != 1:
		_mug(g, at + Vector3(0.3, 0, -0.16))
	g.post("red", 0.026, 0.15, at + Vector3(-0.02, 0, -0.18), 6, 0.014)
	g.post("steel", 0.045, 0.07, at + Vector3(-0.12, 0, -0.15), 7)


## A lamp like a bell on a wire.
func _hanging(g: D29Shapes, at: Vector3, c: String) -> void:
	g.bar("iron", at + Vector3.UP * 0.2, Vector3(at.x, C, at.z), 0.015)
	g.turned(c, at, [[0.24, 0.0], [0.2, 0.09], [0.07, 0.2], [0.03, 0.26]], 12)
	g.turned("gold", at + Vector3.UP * 0.005, [[0.05, 0.16], [0.17, 0.07], [0.225, 0.0]], 10)
	g.ball("bulb", 0.055, g.frame * (at + Vector3.UP * 0.03), 7)


func _chair(g: D29Shapes, at: Vector3, turn: float, c: String) -> void:
	var b := Basis(Vector3.UP, turn)
	g.block(c, Vector3(0.42, 0.05, 0.42), at + Vector3.UP * 0.46, turn)
	for x: float in [-0.18, 0.18]:
		g.bar("iron", at + b * Vector3(x, 0, 0.18), at + b * Vector3(x, 0.46, 0.17), 0.03)
		g.bar("iron", at + b * Vector3(x, 0, -0.2), at + b * Vector3(x, 0.9, -0.22), 0.03)
	for y: float in [0.62, 0.74, 0.88]:
		g.block(c, Vector3(0.4, 0.07, 0.03), at + b * Vector3(0, y, -0.215), turn)


## Tables and chairs, a yellow wall, high tables along the panes.
func _right(g: D29Shapes) -> void:
	for i in TABLES.size():
		var q: Vector3 = TABLES[i] + Vector3.UP * F
		g.block("wood", Vector3(0.95, 0.05, 0.95), q + Vector3.UP * 0.74)
		g.post("iron", 0.045, 0.72, q, 7)
		g.block("iron", Vector3(0.55, 0.03, 0.55), q + Vector3.UP * 0.015)
		_meal(g, q + Vector3.UP * 0.765, i)
		for k in 4:
			var a := TAU * k / 4 + (0.12 if i % 2 else -0.08)
			_chair(g, q + Vector3(sin(a), 0, cos(a)) * -0.86, a, "yellow" if (i + k) % 3 == 0 else "black")
		_hanging(g, q + Vector3.UP * 2.1, "black" if i % 2 else "yellow")
	# The yellow wall with a grid of laths.
	g.block("yellow", Vector3(0.08, 3.4, 10.5), Vector3(W - 0.5, F + 1.9, -9.6))
	pic(g, GOOD, Vector3(W - 0.56, F + 1.3, -4.9), Vector3(W - 0.56, F + 1.3, -7.1), 2.2)
	for k in 9:
		g.block("wood", Vector3(0.1, 2.6, 0.08), Vector3(W - 0.58, F + 1.9, -8.4 - k * 0.72))
		if k < 7:
			g.block("wood", Vector3(0.1, 0.08, 5.8), Vector3(W - 0.6, F + 0.75 + k * 0.4, -11.3))
	for i in 3:
		pic(g, [MUG, BADGE, GUITAR][i], Vector3(W - 0.68, F + 1.3 + 0.35 * (i % 2), -8.7 - i * 1.9), Vector3(W - 0.68, F + 1.3 + 0.35 * (i % 2), -10.0 - i * 1.9), 1.3)
	for s: float in [-1.0, 1.0]:
		g.block("wood", Vector3(9.4, 0.07, 0.5), Vector3(s * 12.6, F + 1.03, -0.95))
		for k in 5:
			g.bar("iron", Vector3(s * (8.1 + k * 2.25), F, -0.8), Vector3(s * (8.1 + k * 2.25), F + 1.0, -0.8), 0.05)
			_stool(g, Vector3(s * (8.7 + k * 1.95), F, -1.65))
			if k % 2 == 0:
				_mug(g, Vector3(s * (8.7 + k * 1.95), F + 1.065, -0.95))
	for q: Vector3 in [Vector3(-W + 1.3, F, -1.8), Vector3(W - 1.2, F, -1.9), Vector3(8.6, F, -20.0), Vector3(-9.4, F, -25.6), Vector3(W - 1.2, F, -17.6)]:
		_plant(g, q, 1.7)


## A low stage in the corner: drums, microphone, guitar, boxes, violet light.
func _stage(g: D29Shapes) -> void:
	g.block("wood2", Vector3(7.4, 0.3, 5.6), Vector3(14.8, F + 0.15, -23.6))
	g.block("purple", Vector3(7.4, 0.05, 0.03), Vector3(14.8, F + 0.24, -20.78))
	g.block("purple", Vector3(0.03, 0.05, 5.6), Vector3(11.09, F + 0.24, -23.6))
	for k in 12:
		g.block("dark", Vector3(0.4, 3.9, 0.1), Vector3(11.4 + k * 0.6, F + 2.1, -D + 0.52))
	g.block("purple", Vector3(6.6, 0.06, 0.05), Vector3(14.8, F + 3.4, -D + 0.62))
	pic(g, BADGE, Vector3(13.9, F + 1.75, -D + 0.63), Vector3(15.5, F + 1.75, -D + 0.63), 1.6)
	var o := Vector3(16.4, F + 0.3, -25.1)
	g.cyl("drum", 0.3, 0.4, g.frame * (o + Vector3(0, 0.3, 0.1)), "z", 16)
	g.cyl("white", 0.28, 0.42, g.frame * (o + Vector3(0, 0.3, 0.1)), "z", 16)
	for q: Array in [[Vector3(-0.32, 0.62, 0.1), 0.15, 0.18], [Vector3(0.3, 0.62, 0.1), 0.17, 0.2], [Vector3(0.62, 0.36, -0.1), 0.21, 0.34], [Vector3(-0.62, 0.5, -0.1), 0.18, 0.13]]:
		g.post("drum", q[1], q[2], o + q[0], 12)
		g.post("white", float(q[1]) * 0.96, 0.01, o + q[0] + Vector3.UP * float(q[2]), 12)
	for q: Vector3 in [Vector3(-0.85, 1.0, 0.05), Vector3(0.85, 1.15, 0.05)]:
		g.post("steel", 0.012, q.y, o + Vector3(q.x, 0, q.z), 5)
		g.turned("gold", o + q, [[0.24, 0.0], [0.06, 0.03], [0.0, 0.04]], 12)
	var m := Vector3(14.2, F + 0.3, -21.9)
	g.post("iron", 0.14, 0.02, m, 10)
	g.post("steel", 0.013, 1.5, m, 5)
	g.bar("black", m + Vector3(0, 1.5, 0), m + Vector3(0, 1.58, 0.13), 0.045)
	for x: float in [11.7, 17.9]:
		g.block("black", Vector3(0.5, 1.1, 0.45), Vector3(x, F + 0.85, -21.4))
		for y: float in [0.6, 1.05]:
			g.cyl("dark", 0.17, 0.03, g.frame * Vector3(x, F + y, -21.16), "z", 12)
	var e := Vector3(12.6, F + 0.3, -25.4)      # a guitar on its stand
	g.turned("cognac", e + Vector3.UP * 0.12, [[0.0, 0.0], [0.16, 0.05], [0.2, 0.18], [0.13, 0.33], [0.15, 0.46], [0.08, 0.56], [0.0, 0.57]], 10)
	g.bar("wood2", e + Vector3.UP * 0.6, e + Vector3.UP * 1.2, 0.05)


## Pipes, beams of a pergola with green, strings of bulbs.
func _ceiling(g: D29Shapes) -> void:
	for x: float in [-10.6, 11.2]:
		for k in 6:
			var a := Vector3(x, C - 0.42, -1.4 - k * 4.0)
			g.cyl("steel", 0.27, 3.96, g.frame * (a + Vector3(0, 0, -2.0)), "z", 12)
			g.cyl("steel", 0.3, 0.08, g.frame * a, "z", 12)
			g.block("dark", Vector3(0.36, 0.05, 0.6), a + Vector3(0, -0.27, -2.0))
	for k in 10:          # over the stairs
		g.block("wood", Vector3(9.0, 0.2, 0.1), Vector3(0, C - 0.62, -2.2 - k * 1.5))
	for x: float in [-4.2, 4.2]:
		g.block("wood", Vector3(0.14, 0.26, 15.0), Vector3(x, C - 0.4, -9.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 90:
		var p := Vector3(rng.randf_range(-4.4, 4.4), C - 0.5, -2.2 - rng.randi() % 10 * 1.5)
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), -0.8, sin(a)) * rng.randf_range(0.25, 0.55)
		var side := d.cross(Vector3.UP).normalized() * 0.09
		g.quad("leaf" if k % 3 else "leaf2", p - side, p + d, p + side, p + d * 0.3, true)
	for k in 5:
		var a := Vector3(-17.8, C - 0.5, -3.0 - k * 3.6)
		for s: float in [-1.0, 1.0]:
			var p0 := Vector3(s * 4.4, C - 0.6, a.z)
			var p1 := Vector3(s * 17.8, C - 0.6, a.z - 1.2)
			g.wire("black", p0, p1, 0.45, 0.008, 8)
			for i in 9:
				var t := (i + 0.5) / 9.0
				g.ball("bulb", 0.045, g.frame * (p0.lerp(p1, t) + Vector3.DOWN * (0.45 * 4.0 * t * (1.0 - t) + 0.07)), 5)


## The panes towards the street, seen through from both sides.
func _panes() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.32, 0.36, 0.36, 0.2)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.04
	m.metallic = 0.4
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for e: Array in [[Vector2(W * 2 - 0.6, 2.7), Vector3(0, 8.25, -0.3)], [Vector2(1.5, 3.4), Vector3(-2.4, G + 1.7, -0.3)], [Vector2(1.5, 3.4), Vector3(2.4, G + 1.7, -0.3)]]:
		var q := QuadMesh.new()
		q.size = e[0]
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.position = e[1]
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = LAYER
		inside.add_child(mi)


func _lamps() -> void:
	var k := n_("lamp")
	for e: Array in [[Vector3(-3.8, F + 3.2, -19.4), Color(1.0, 0.72, 0.4), 1.5, 9.5], [Vector3(3.8, F + 3.2, -19.4), Color(1.0, 0.72, 0.4), 1.5, 9.5], [Vector3(-13.6, F + 2.9, -10.0), Color(1.0, 0.66, 0.36), 1.7, 12.0], [Vector3(11.6, F + 2.9, -9.6), Color(1.0, 0.76, 0.44), 1.7, 12.0],
			[Vector3(0, F + 2.9, -6.6), Color(1.0, 0.78, 0.5), 1.2, 9.0], [Vector3(14.6, F + 2.8, -22.2), Color(0.5, 0.22, 1.0), 2.2, 7.5], [Vector3(0, G + 3.7, -2.6), Color(1.0, 0.82, 0.58), 1.4, 7.0]]:
		var l := OmniLight3D.new()
		l.position = e[0]
		l.light_color = e[1]
		l.light_energy = float(e[2]) * k
		l.omni_range = e[3]
		l.shadow_enabled = false
		l.light_specular = 0.4
		inside.add_child(l)


## Four who sit (two on a slow phone).
func _guests() -> void:
	if people == null:
		return
	var many := 2 if D19Detail.low() else 4
	for i in many:
		var e: Array = [[Vector3(-W + 1.9, F + 0.54, -4.4 - 1.0), 0.0], [Vector3(-W + 1.7, F + 0.54, -8.2 + 1.0), PI], [Vector3(9.4, F + 0.5, -11.4 - 0.84), 0.0], [Vector3(13.8 + 0.84, F + 0.5, -10.2), -PI / 2]][i]
		var r := people.body(70 + i * 3)
		D19Street.sleep(r, false)
		r.scale = Vector3.ONE
		if r.get_parent():
			r.reparent(inside, false)
		else:
			inside.add_child(r)
		r.sit("ride")
		r.position = (e[0] as Vector3) + Vector3.UP * (0.1 - r.seated_hip_height())
		r.rotation = Vector3(0, float(e[1]) + PI, 0)
