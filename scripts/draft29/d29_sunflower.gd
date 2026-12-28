class_name D29Sunflower
extends Node3D
## Draft 30: the restaurant SUNFLOWER in Panbazar, on Hem Baruah Road at its real place, about twice as large as the real one. After
## photos of the real house (only looked at); all signs drawn by ourselves (scripts/tools/make_gauhati_sunflower.gd). Name used with
## permission (the designer, 2026-12-28). Built like D29Cafe:
##   D29Sunflower.build(places, site)   always there: the house, all that is solid, the people's places
##   the inside                         only while Player 1 is nearer than [d30_sunflower] near (`_build`)
## In `frame`: x along the front, z out of it to the street, the front wall at z = 0. From the street: green terrace, red doors, front
## room with the counter, the brick arch between lattices with ivy, the yellow and orange hall, the hatch of the kitchen.

signal entered(yes: bool)

const W := 9.0         # half the width
const D := 28.0        # how deep
const G := 0.24        # the floor
const C := 4.14        # the ceiling
const TOP := 4.5       # the walls
const RIDGE := 6.7
const DOOR := 1.15     # half the width of the doors
const ARCH := -9.0     # the wall with the arch
const AW := 1.6        # half the width of the arch
const BACK := -24.8    # the wall of the kitchen
const LAYER := 1 << 12 # (as in D29Cafe: the sun does not reach it)
const TABLES := [Vector2(-3.9, -3.4), Vector2(-7.1, -3.4), Vector2(-3.9, -6.8), Vector2(-7.1, -6.8),
	Vector2(3.4, -11.9), Vector2(6.7, -11.9), Vector2(-3.4, -11.9), Vector2(-6.7, -11.9), Vector2(3.4, -15.2), Vector2(6.7, -15.2), Vector2(-3.4, -15.2), Vector2(-6.7, -15.2),
	Vector2(3.4, -18.5), Vector2(6.7, -18.5), Vector2(-3.4, -18.5), Vector2(-6.7, -18.5), Vector2(3.4, -21.9), Vector2(6.7, -21.9), Vector2(-3.4, -21.9), Vector2(-6.7, -21.9)]
# (night: the panes, as dark as the picture with the words; *2: clean paint, for the inside)
const COL := {"night": Color(0.047, 0.051, 0.063, 1.0), "white2": Color(0.86, 0.85, 0.82, 1.0), "lilac2": Color(0.64, 0.53, 0.72, 1.0), "yellow2": Color(0.88, 0.7, 0.2, 1.0), "orange2": Color(0.86, 0.4, 0.08, 1.0), "peach2": Color(0.8, 0.45, 0.22, 1.0),
	"white": Color(0.82, 0.81, 0.77, 0.85), "cream": Color(0.8, 0.72, 0.5, 1.0), "lilac": Color(0.62, 0.5, 0.68, 0.85), "yellow": Color(0.86, 0.68, 0.16, 0.85), "orange": Color(0.88, 0.42, 0.07, 0.85), "peach": Color(0.82, 0.47, 0.25, 0.85), "olive": Color(0.6, 0.55, 0.25, 0.85),
	"crimson": Color(0.55, 0.06, 0.12, 1.0), "maroon": Color(0.27, 0.045, 0.09, 1.0), "cushion": Color(0.36, 0.05, 0.1, 1.0), "red": Color(0.6, 0.05, 0.05, 1.0), "plastic": Color(0.78, 0.1, 0.07, 1.0), "pane": Color(0.035, 0.038, 0.045, D29Look.GLASS), "black": Color(0.035, 0.032, 0.032, 1.0), "iron": Color(0.09, 0.09, 0.1, 1.0),
	"green": Color(0.16, 0.36, 0.13, 0.25), "tin": Color(0.6, 0.53, 0.4, 0.7), "tin2": Color(0.5, 0.42, 0.3, 0.7), "stone": Color(0.55, 0.52, 0.47, 0.25), "path": Color(0.42, 0.18, 0.12, D29Look.MARBLE), "marble": Color(0.74, 0.73, 0.7, D29Look.MARBLE), "marble2": Color(0.66, 0.65, 0.63, D29Look.MARBLE), "granite": Color(0.2, 0.17, 0.16, D29Look.GRANITE),
	"brick": Color(0.3, 0.13, 0.07, 0.4), "steel": Color(0.6, 0.62, 0.63, 1.0), "ac": Color(0.8, 0.8, 0.77, 1.0), "leaf": Color(0.2, 0.38, 0.12, D29Look.LEAF), "leaf2": Color(0.42, 0.52, 0.18, D29Look.LEAF), "pot": Color(0.45, 0.2, 0.12, 1.0), "gold": Color(0.8, 0.58, 0.18, 1.0), "glass": Color(0.55, 0.62, 0.62, 1.0),
	"noodle": Color(0.72, 0.55, 0.25, 1.0), "bread": Color(0.72, 0.5, 0.25, 1.0), "curry": Color(0.55, 0.2, 0.04, 1.0), "plate": Color(0.86, 0.85, 0.82, 1.0), "paper": Color(0.85, 0.83, 0.77, 1.0),
	"led": Color(1.0, 0.72, 0.12, 0.1), "violet": Color(0.38, 0.12, 0.95, 0.1), "bulb": Color(1.0, 0.86, 0.6, 0.1), "lamp": Color(1.0, 0.97, 0.9, 0.1), "flame": Color(0.25, 0.5, 1.0, 0.1)}
const NAME := Rect2(0, 0, 1024, 288)
const WINDOW := Rect2(0, 300, 512, 200)
const WELCOME := Rect2(512, 300, 512, 96)
const THANKS := Rect2(512, 400, 512, 96)
const OPEN := Rect2(0, 512, 192, 128)
const PARKING := Rect2(192, 512, 256, 128)
const FLOWER := Rect2(512, 512, 256, 256)
const FIELD := Rect2(768, 512, 256, 256)
const MENU := Rect2(0, 768, 256, 256)
const CURTAIN := Rect2(256, 768, 256, 256)

var walk: D22Walk
var people: D29People
var city: D29City
var frame := Transform3D()
var inside: Node3D
var inside_now := false
var built := 0             # tests
var many := 0
var _fans: Array[Node3D] = []
var _t := 0.0
var _day := -1.0
var _dim := 1.0


static func on() -> bool:
	return Config.has_value("d30_sunflower", "enabled") and bool(Config.value("d30_sunflower", "enabled"))


static func n_(key: String) -> float:
	return float(Config.value("d30_sunflower", key))


## A piece of sunflower.res from a (lower left) to b.
static func pic(g: D29Shapes, r: Rect2, a: Vector3, b: Vector3, high: float) -> void:
	g.picture("sunflower", Rect2((r.position + Vector2(1.5, 1.5)) / 1024.0, (r.size - Vector2(3, 3)) / 1024.0), a, b, b + Vector3.UP * high, a + Vector3.UP * high)


# --- always there ------------------------------------------------------------------------------------------------------------------

static func build(pl: D29Places, site: Transform3D) -> void:
	var f := site * Transform3D(Basis(), Vector3(0, 0, 12.0))
	pl.sunflower = f
	var g := D29Shapes.new().paints(COL)
	g.frame = f
	# Side walls, back, the two slopes of old tin.
	for s: float in [-1.0, 1.0]:
		g.block("cream", Vector3(0.25, TOP, D), Vector3(s * (W - 0.125), TOP / 2, -D / 2))
		g.block("peach", Vector3(0.3, 0.9, D), Vector3(s * (W - 0.125), 0.45, -D / 2))
		g.quad("cream", Vector3(s * W, TOP, 0), Vector3(s * W, RIDGE, -D / 2), Vector3(s * W, RIDGE, -D / 2), Vector3(s * W, TOP, -D), true)
	g.block("cream", Vector3(W * 2, TOP, 0.25), Vector3(0, TOP / 2, -D + 0.125))
	var o := W + 0.35
	for q: Array in [[0.35, TOP - 0.06, "tin"], [-D - 0.35, TOP - 0.06, "tin2"]]:
		g.quad(q[2], Vector3(-o, q[1], q[0]), Vector3(o, q[1], q[0]), Vector3(o, RIDGE, -D / 2), Vector3(-o, RIDGE, -D / 2), true)
	g.block("tin2", Vector3(o * 2, 0.08, 0.5), Vector3(0, RIDGE + 0.02, -D / 2))
	for x in 18:      # its ribs
		var rx := -o + 0.55 + x * 1.03
		g.bar("tin2", Vector3(rx, TOP - 0.03, 0.35), Vector3(rx, RIDGE + 0.03, -D / 2), 0.05)
	# The front: peach below, black panes in white frames, pillars.
	for s: float in [-1.0, 1.0]:
		var m := s * (W + DOOR + 0.45) / 2
		var wide := W - DOOR - 0.95
		g.block("peach", Vector3(W - DOOR, 0.72, 0.25), Vector3(s * (W + DOOR) / 2, G + 0.36, -0.125))
		g.block("white", Vector3(wide + 0.3, 0.1, 0.36), Vector3(m, G + 0.76, -0.1))
		g.block("night", Vector3(wide, 2.0, 0.08), Vector3(m, G + 1.8, -0.12))
		g.block("white", Vector3(wide + 0.3, 0.12, 0.3), Vector3(m, G + 2.84, -0.1))
		for x: float in [-1.0, 1.0]:
			g.block("white", Vector3(0.12, 2.1, 0.3), Vector3(m + x * (wide / 2 + 0.06), G + 1.8, -0.1))
		g.block("white", Vector3(0.07, 2.0, 0.14), Vector3(m + s * wide * 0.27, G + 1.8, -0.1))
		pic(g, WINDOW, Vector3(m - s * 0.6 - 1.55, G + 1.25, -0.07), Vector3(m - s * 0.6 + 1.55, G + 1.25, -0.07), 1.21)
		g.block("lilac", Vector3(0.45, 3.0, 0.32), Vector3(s * (DOOR + 0.24), G + 1.5, -0.1))
		g.block("lilac", Vector3(0.4, 3.0, 0.32), Vector3(s * (W - 0.2), G + 1.5, -0.1))
	g.block("lilac", Vector3(W * 2, TOP - G - 2.9, 0.3), Vector3(0, (TOP + G + 2.9) / 2, -0.1))
	g.block("paper", Vector3(DOOR * 2, 0.36, 0.34), Vector3(0, G + 2.68, -0.1))
	pic(g, WELCOME, Vector3(-0.95, G + 2.5, 0.08), Vector3(0.95, G + 2.5, 0.08), 0.35)
	for s: float in [-1.0, 1.0]:      # two red leaves, both open
		_leaf(g, Vector3(s * (DOOR - 0.04), G, -0.25), -s)
	# The roof over the terrace: a broad olive board, tin with a scalloped rim, bulbs.
	g.quad("tin", Vector3(-W - 0.3, 3.85, 2.3), Vector3(W + 0.3, 3.85, 2.3), Vector3(W + 0.3, 4.42, 0.1), Vector3(-W - 0.3, 4.42, 0.1), true)
	g.block("olive", Vector3(W * 2 + 0.3, 0.62, 0.1), Vector3(0, 3.5, 2.05))
	g.quad("olive", Vector3(-W, 3.24, 2.0), Vector3(W, 3.24, 2.0), Vector3(W, 3.24, 0), Vector3(-W, 3.24, 0), true)
	for k in 62:
		var x := -W - 0.25 + k * 0.3
		g.quad("tin2", Vector3(x, 3.84, 2.31), Vector3(x + 0.15, 3.7, 2.31), Vector3(x + 0.3, 3.84, 2.31), Vector3(x + 0.3, 3.88, 2.31), true)
	for x: float in [-W + 0.1, -7.16, 7.16, W - 0.1]:
		g.block("white", Vector3(0.16, 3.0, 0.16), Vector3(x, G + 1.5, 1.95))
	for k in 6:
		for e: Array in [[-W + k * 3.0, 3.86, 2.36, 3.0, 0.42], [-W + k * 3.0, 3.24, 2.14, 3.0, 0.3], [-W + k * 3.0 + 1.5, 3.2, 1.0, 1.5, 0.12]]:
			var a := Vector3(e[0], e[1], e[2])
			var b := a + Vector3(e[3], 0, 0)
			g.wire("black", a, b, e[4], 0.007, 6)
			for i in 8:
				var t := (i + 0.5) / 8.0
				_bulb(g, a.lerp(b, t) + Vector3.DOWN * (float(e[4]) * 4.0 * t * (1.0 - t)))
	for s: float in [-1.0, 1.0]:      # wires from the board to the rim of the roof
		for k in 3:
			var a := Vector3(s * 3.9, 6.75, 1.2)
			var b := Vector3(s * (5.4 + k * 1.7), 3.95, 2.3)
			g.wire("black", a, b, 0.25, 0.007, 5)
			for i in 6:
				var t := (i + 0.5) / 6.0
				_bulb(g, a.lerp(b, t) + Vector3.DOWN * (t * (1.0 - t)))
	# The board with the name.
	g.block("black", Vector3(8.0, 2.3, 0.18), Vector3(0, 5.72, 1.1))
	pic(g, NAME, Vector3(-3.92, 4.62, 1.2), Vector3(3.92, 4.62, 1.2), 2.2)
	for x: float in [-3.3, -1.1, 1.1, 3.3]:
		g.bar("iron", Vector3(x, 4.2, 1.0), Vector3(x, 6.7, 1.0), 0.07)
		g.bar("iron", Vector3(x, 6.4, 1.0), Vector3(x, 4.95, -2.4), 0.05)
	for z: float in [0.0, 1.8]:      # violet light at the left end
		g.block("violet", Vector3(0.05, 2.9, 0.05), Vector3(-W + 0.45, G + 1.5, 0.12 + z * 0.92))
	g.block("violet", Vector3(W - DOOR - 1.2, 0.04, 0.04), Vector3(-(W + DOOR) / 2, G + 2.95, 0.12))
	# Terrace with its green carpet, the low wall, the gate.
	g.block("stone", Vector3(W * 2, G, 4.5), Vector3(0, G / 2, 2.25))
	g.quad("green", Vector3(-W, G + 0.012, 4.1), Vector3(W, G + 0.012, 4.1), Vector3(W, G + 0.012, 0.03), Vector3(-W, G + 0.012, 0.03))
	g.block("stone", Vector3(3.2, G / 2, 0.5), Vector3(0, G / 4, 4.72))
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var x := s * (1.9 + k * 2.27)
			g.block("cream", Vector3(0.52, 1.0, 0.3), Vector3(x, G + 0.5, 4.32))
			for y in 3:      # pierced stones
				for i in 2:
					g.block("iron", Vector3(0.13, 0.17, 0.32), Vector3(x - 0.11 + i * 0.22, G + 0.24 + y * 0.26, 4.32))
			g.block("cream", Vector3(0.62, 0.08, 0.4), Vector3(x, G + 1.04, 4.32))
			if k < 3:
				g.block("cream", Vector3(1.75, 0.22, 0.24), Vector3(x + s * 1.135, G + 0.11, 4.32))
				for y: float in [0.45, 0.68, 0.92]:
					g.bar("iron", Vector3(x, G + y, 4.32), Vector3(x + s * 2.27, G + y, 4.32), 0.045)
		g.block("cream", Vector3(0.2, 0.9, 4.2), Vector3(s * (W - 0.1), G + 0.45, 2.1))
	g.block("iron", Vector3(1.34, 0.72, 0.04), Vector3(3.03, G + 0.62, 4.5))
	pic(g, PARKING, Vector3(2.38, G + 0.29, 4.53), Vector3(3.68, G + 0.29, 4.53), 0.65)
	for q: Array in [[Vector3(-7.9, G, 0.8), 2.0], [Vector3(-7.0, G, 0.65), 1.3], [Vector3(-1.95, G, 0.6), 1.1], [Vector3(2.1, G, 0.6), 1.3], [Vector3(7.8, G, 0.75), 1.9], [Vector3(8.2, G, 3.4), 1.2], [Vector3(-8.2, G, 3.4), 1.4]]:
		_plant(g, q[0], q[1])
	for q: Vector3 in [Vector3(-3.4, G, 1.2), Vector3(-4.2, G, 1.5), Vector3(4.8, G, 1.3)]:      # red stools of plastic
		g.block("plastic", Vector3(0.32, 0.04, 0.32), q + Vector3.UP * 0.45)
		g.block("plastic", Vector3(0.36, 0.05, 0.36), q + Vector3.UP * 0.2)
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				g.bar("plastic", q + Vector3(x * 0.18, 0, z * 0.18), q + Vector3(x * 0.13, 0.45, z * 0.13), 0.05)
	pl.put(g, "Sunflower", 420.0)
	pl.spots["sunflower"] = f * Vector3(0, 0.05, 6.4)
	_solid(pl, f)
	for q: Array in [[Vector3(-3.4, G, 2.9), Vector3(1, 0, 0.2), "talk"], [Vector3(-2.4, G, 3.0), Vector3(-1, 0, 0), "talk"], [Vector3(5.6, G, 2.6), Vector3(0, 0, 1), "phone"], [Vector3(4.6, G, -3.4), Vector3(-1, 0, 0), "talk"], [Vector3(2.3, G, -3.4), Vector3(1, 0, 0), "talk"], [Vector3(-1.95, G, -13.5), Vector3(-1, 0, 0.6), "talk"],
			[Vector3(-1.2, G, -26.2), Vector3(-1, 0, 0), "talk"], [Vector3(-2.7, G, -26.2), Vector3(1, 0, 0), "talk"], [Vector3(5.6, G, -23.7), Vector3(1, 0, 0), "talk"], [Vector3(6.9, G, -23.7), Vector3(-1, 0, 0), "talk"]]:
		pl.stand(f, q[0] + Vector3.UP * 0.02, q[1], q[2])


## A leaf of the door, opened inwards: six panes above, cream panels below. `s`: which side of it looks into the opening.
static func _leaf(g: D29Shapes, hinge: Vector3, s: float) -> void:
	var m := hinge + Vector3(0, 1.22, -0.54)
	g.block("red", Vector3(0.06, 2.44, 1.06), m)
	for z: float in [-0.25, 0.25]:
		for y in 3:
			g.block("pane", Vector3(0.075, 0.36, 0.36), m + Vector3(0, -0.02 + y * 0.42, z))
		for y in 2:
			g.block("cream", Vector3(0.075, 0.3, 0.3), m + Vector3(0, -0.95 + y * 0.42, z))
	g.bar("gold", m + Vector3(s * 0.07, -0.25, -0.42), m + Vector3(s * 0.07, 0.1, -0.42), 0.035)
	pic(g, OPEN, m + Vector3(s * 0.045, 0.02, -0.24 * s), m + Vector3(s * 0.045, 0.02, 0.24 * s), 0.32)


static func _bulb(g: D29Shapes, at: Vector3) -> void:
	g.turned("bulb", at + Vector3.DOWN * 0.1, [[0.0, 0.0], [0.036, 0.035], [0.012, 0.1]], 5)


static func _plant(g: D29Shapes, at: Vector3, h: float) -> void:
	g.turned("pot", at, [[0.17, 0.0], [0.26, 0.34], [0.3, 0.36], [0.3, 0.42], [0.0, 0.38]], 10)
	for i in 14:
		var d := Vector3(cos(i * 2.4), 0, sin(i * 2.4))
		var side := d.cross(Vector3.UP) * 0.06
		var from := at + Vector3.UP * 0.38 + d * 0.05
		var top := at + Vector3.UP * (0.5 + h * (0.35 + 0.045 * i)) + d * (0.42 - 0.018 * i)
		g.quad("leaf" if i % 3 else "leaf2", from - side * 0.3, top - side, top + d * 0.24 - Vector3.UP * 0.14, top + side, true)


static func _solid(pl: D29Places, f: Transform3D) -> void:
	for s: float in [-1.0, 1.0]:
		pl.hard(f, Vector3(0.3, TOP, D), Vector3(s * (W - 0.15), TOP / 2, -D / 2))
		pl.hard(f, Vector3(W - DOOR, TOP, 0.3), Vector3(s * (W + DOOR) / 2, TOP / 2, -0.12))
		pl.hard(f, Vector3(0.08, 2.44, 1.06), Vector3(s * (DOOR - 0.02), G + 1.22, -0.79))
		pl.hard(f, Vector3(W - 1.62, 1.3, 0.4), Vector3(s * (W + 1.62) / 2, 0.65, 4.32))
		pl.hard(f, Vector3(0.2, 1.15, 4.2), Vector3(s * (W - 0.1), 0.57, 2.1))
		for x: float in [7.16]:
			pl.hard(f, Vector3(0.16, 3.0, 0.16), Vector3(s * x, G + 1.5, 1.95))
		pl.hard(f, Vector3(W - AW, C - G, 0.45), Vector3(s * (W + AW) / 2, (C + G) / 2, ARCH - 0.2))
		pl.hard(f, Vector3(3.6, 0.95, 0.08), Vector3(s * 3.7, G + 0.47, -20.2))
	pl.hard(f, Vector3(DOOR * 2, TOP - G - 2.5, 0.3), Vector3(0, (TOP + G + 2.5) / 2, -0.12))
	pl.hard(f, Vector3(AW * 2, 0.6, 0.45), Vector3(0, C - 0.2, ARCH - 0.2))
	pl.hard(f, Vector3(W * 2, TOP, 0.3), Vector3(0, TOP / 2, -D + 0.15))
	pl.hard(f, Vector3(W * 2, C - G, 0.25), Vector3(0, (C + G) / 2, BACK - 0.12))
	pl.hard(f, Vector3(W * 2, G, D + 4.5), Vector3(0, G / 2, (4.5 - D) / 2))
	pl.hard(f, Vector3(W * 2, TOP - C, D), Vector3(0, (TOP + C) / 2, -D / 2))
	D29Cafe._slope(pl, f, Vector3(0, 0, 5.3), Vector3(0, G, 4.4), 3.2)
	D29Cafe._slope(pl, f, Vector3(0, TOP - 0.02, 0.35), Vector3(0, RIDGE + 0.05, -D / 2), W * 2 + 0.6)
	D29Cafe._slope(pl, f, Vector3(0, TOP - 0.02, -D - 0.35), Vector3(0, RIDGE + 0.05, -D / 2), W * 2 + 0.6)
	pl.hard(f, Vector3(W * 2 + 0.5, 0.9, 2.2), Vector3(0, 3.72, 1.15))
	pl.hard(f, Vector3(8.0, 2.4, 0.3), Vector3(0, 5.7, 1.08))
	# (higher than [d28_over] vault: nobody goes over the counter)
	pl.hard(f, Vector3(0.85, 1.5, 5.2), Vector3(3.3, G + 0.75, -3.9))
	pl.hard(f, Vector3(5.3, 1.5, 0.75), Vector3(6.1, G + 0.75, -6.6))
	for q: Vector2 in TABLES:
		pl.hard(f, Vector3(1.4, 0.92, 1.95), Vector3(q.x, G + 0.46, q.y))
	for q: Vector2 in [Vector2(-7.9, 0.8), Vector2(-7.0, 0.65), Vector2(-1.95, 0.6), Vector2(2.1, 0.6), Vector2(7.8, 0.75), Vector2(8.2, 3.4), Vector2(-8.2, 3.4)]:
		pl.hard(f, Vector3(0.55, 1.2, 0.55), Vector3(q.x, G + 0.6, q.y))


# --- while he is near ----------------------------------------------------------------------------------------------------------------

func begin(w: D22Walk, p: D29People, c: D29City, f: Transform3D) -> void:
	walk = w
	people = p
	city = c
	frame = f


func _process(delta: float) -> void:
	if walk == null:
		return
	var q := frame.affine_inverse() * walk.at
	var in_ := absf(q.x) < W and q.z < -0.4 and q.z > -D and q.y > 0.1 and q.y < C
	if in_ != inside_now:
		inside_now = in_
		entered.emit(in_)
	_shade(delta, in_)
	if inside and q.length() < 40.0:
		for i in _fans.size():
			_fans[i].rotation.y = wrapf(_fans[i].rotation.y + delta * (5.0 + 0.6 * i), 0.0, TAU)
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.3
	var d := q.distance_to(Vector3(0, 0, -6))
	if inside == null and d < n_("near"):
		_build()
	elif inside != null and d > n_("near") + 20.0:
		_fans.clear()
		inside.queue_free()
		inside = null


## Inside it is a little darker than in the street.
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
	_rooms(g)
	_front(g)
	_arch(g)
	_hall(g)
	_kitchen(g)
	for i in TABLES.size():
		_table(g, Vector3(TABLES[i].x, G, TABLES[i].y), i)
	many = g._i.size() / 3
	var m := g.node(0.0, false)
	m.name = "SunflowerInside"
	m.layers = LAYER
	inside.add_child(m)
	_turning()
	_lamps()
	_guests()
	print("[D29Sunflower] inside built in %d ms, %d triangles (d29_sunflower.gd _build; [d30_sunflower] near)" % [Time.get_ticks_msec() - t0, many])


## Floor, walls, ceiling, the red cornice.
func _rooms(g: D29Shapes) -> void:
	var y := G + 0.012
	for z in 25:
		for x in 7:
			for s: float in [-1.0, 1.0]:
				var a := Vector3(1.45 + x * 1.06, y, -0.25 - z)
				var x0 := a.x if s > 0 else -a.x - 1.06
				g.quad("marble" if (x + z) % 2 else "marble2", Vector3(x0, y, a.z), Vector3(x0 + 1.06, y, a.z), Vector3(x0 + 1.06, y, a.z - 1), Vector3(x0, y, a.z - 1))
	g.quad("path", Vector3(-1.45, y, 0), Vector3(1.45, y, 0), Vector3(1.45, y, BACK), Vector3(-1.45, y, BACK))
	var w := W - 0.27
	for s: float in [-1.0, 1.0]:
		g.quad("lilac2", Vector3(s * w, G, 0), Vector3(s * w, G, ARCH), Vector3(s * w, C, ARCH), Vector3(s * w, C, 0), true)
		g.quad("yellow2", Vector3(s * w, G, ARCH), Vector3(s * w, G, -D), Vector3(s * w, C, -D), Vector3(s * w, C, ARCH), true)
		g.quad("peach2", Vector3(s * (w - 0.015), G, 0), Vector3(s * (w - 0.015), G, BACK), Vector3(s * (w - 0.015), G + 0.6, BACK), Vector3(s * (w - 0.015), G + 0.6, 0), true)
		for q: Array in [[-0.3, ARCH], [ARCH - 0.4, BACK]]:
			g.block("crimson", Vector3(0.16, 0.2, absf(q[1] - q[0])), Vector3(s * (w - 0.08), C - 0.34, (q[0] + q[1]) / 2))
			g.block("crimson", Vector3(0.3, 0.08, absf(q[1] - q[0])), Vector3(s * (w - 0.14), C - 0.22, (q[0] + q[1]) / 2))
	g.quad("white2", Vector3(-W, C - 0.01, -D), Vector3(W, C - 0.01, -D), Vector3(W, C - 0.01, 0), Vector3(-W, C - 0.01, 0), true)
	for q: Array in [[0.0, -14.6, 5.2, 8.2], [0.0, -4.6, 4.0, 3.0]]:      # the raised frames of the ceiling
		for s: float in [-1.0, 1.0]:
			g.block("white2", Vector3(q[2] + 0.5, 0.16, 0.5), Vector3(q[0], C - 0.09, q[1] + s * q[3] / 2))
			g.block("crimson", Vector3(q[2] + 0.56, 0.1, 0.1), Vector3(q[0], C - 0.19, q[1] + s * (q[3] / 2 + 0.24)))
			g.block("white2", Vector3(0.5, 0.16, q[3]), Vector3(q[0] + s * q[2] / 2, C - 0.09, q[1]))
			g.block("crimson", Vector3(0.1, 0.1, q[3] + 0.5), Vector3(q[0] + s * (q[2] / 2 + 0.24), C - 0.19, q[1]))
	for x: float in [-7.4, -4.2, 0.0, 4.2, 7.4]:
		for z: float in [-2.2, -7.4, -10.6, -14.6, -18.4, -22.8]:
			g.post("lamp", 0.11, 0.02, Vector3(x, C - 0.04, z), 10)


## The front room: curtains, the counter, a lamp of black tin over it.
func _front(g: D29Shapes) -> void:
	for s: float in [-1.0, 1.0]:
		var m := s * (W + DOOR + 0.45) / 2
		g.quad("lilac2", Vector3(s * DOOR, G, -0.28), Vector3(s * W, G, -0.28), Vector3(s * W, G + 0.72, -0.28), Vector3(s * DOOR, G + 0.72, -0.28), true)
		g.quad("lilac2", Vector3(s * DOOR, G + 2.84, -0.28), Vector3(s * W, G + 2.84, -0.28), Vector3(s * W, C, -0.28), Vector3(s * DOOR, C, -0.28), true)
		g.quad("lilac2", Vector3(s * DOOR, G, -0.28), Vector3(s * (DOOR + 0.5), G, -0.28), Vector3(s * (DOOR + 0.5), C, -0.28), Vector3(s * DOOR, C, -0.28), true)
		g.block("night", Vector3(W - DOOR - 0.9, 2.05, 0.04), Vector3(m, G + 1.8, -0.24))
		for x: float in [-3.3, 0.2, 3.3]:
			pic(g, CURTAIN, Vector3(m + x + 0.45, G + 0.5, -0.42), Vector3(m + x - 0.45, G + 0.5, -0.42), 2.6)
		g.bar("gold", Vector3(m - 3.8, G + 3.12, -0.42), Vector3(m + 3.8, G + 3.12, -0.42), 0.04)
	g.quad("lilac2", Vector3(-DOOR, G + 2.5, -0.28), Vector3(DOOR, G + 2.5, -0.28), Vector3(DOOR, C, -0.28), Vector3(-DOOR, C, -0.28), true)
	pic(g, THANKS, Vector3(0.95, G + 2.56, -0.3), Vector3(-0.95, G + 2.56, -0.3), 0.35)
	# The counter, its side to the shelves, the till, jars.
	for e: Array in [[Vector3(0.6, 1.05, 5.0), Vector3(3.3, G + 0.52, -3.9)], [Vector3(5.1, 1.05, 0.55), Vector3(6.2, G + 0.52, -6.6)]]:
		g.block("cream", e[0], e[1])
	g.block("granite", Vector3(0.85, 0.06, 5.2), Vector3(3.3, G + 1.08, -3.9))
	g.block("granite", Vector3(5.3, 0.06, 0.75), Vector3(6.1, G + 1.08, -6.6))
	for z in 12:
		for y in 3:
			if (z + y) % 2:
				g.block("brick", Vector3(0.03, 0.3, 0.38), Vector3(2.99, G + 0.2 + y * 0.31, -1.6 - z * 0.41))
	g.block("led", Vector3(0.03, 0.03, 5.0), Vector3(2.93, G + 1.02, -3.9))
	g.block("black", Vector3(0.36, 0.3, 0.42), Vector3(3.35, G + 1.26, -3.4))
	g.block("lamp", Vector3(0.02, 0.2, 0.3), Vector3(3.54, G + 1.28, -3.4))
	for k in 5:
		g.post(["curry", "bread", "leaf2", "plate", "red"][k], 0.09, 0.22, Vector3(3.3, G + 1.11, -5.0 - k * 0.25), 9)
		g.post("steel", 0.092, 0.04, Vector3(3.3, G + 1.33, -5.0 - k * 0.25), 9)
	g.block("paper", Vector3(0.24, 0.03, 0.32), Vector3(3.2, G + 1.13, -2.5))
	for y in 4:      # shelves behind it with cups, tins, boxes
		g.block("brick", Vector3(0.36, 0.05, 4.4), Vector3(W - 0.5, G + 0.9 + y * 0.55, -3.9))
		for k in 12:
			var c: String = ["paper", "red", "gold", "leaf", "plate", "orange"][(k * 5 + y * 2) % 6]
			g.block(c, Vector3(0.18, 0.18 + 0.05 * ((k + y) % 4), 0.2), Vector3(W - 0.5, G + 1.03 + 0.025 * ((k + y) % 4) + y * 0.55, -1.95 - k * 0.35))
	pic(g, MENU, Vector3(3.8, G + 1.35, -8.98), Vector3(5.4, G + 1.35, -8.98), 1.6)
	for z: float in [-2.4, -4.0, -5.6]:
		g.bar("black", Vector3(3.3, C, z), Vector3(3.3, G + 2.5, z), 0.015)
		g.turned("black", Vector3(3.3, G + 2.2, z), [[0.26, 0.0], [0.22, 0.12], [0.06, 0.28], [0.02, 0.32]], 12)
		g.ball("lamp", 0.06, Vector3(3.3, G + 2.24, z), 7)
	for z: float in [-3.4, -6.8]:
		var r: Rect2 = FLOWER if z > -5 else FIELD
		pic(g, r, Vector3(-W + 0.31, G + 1.5, z + 0.65), Vector3(-W + 0.31, G + 1.5, z - 0.65), 1.3)


## The brick arch, on both sides an opening with a lattice full of ivy and a line of yellow light.
func _arch(g: D29Shapes) -> void:
	var z0 := ARCH
	var z1 := ARCH - 0.4
	var spring := G + 2.0
	for s: float in [-1.0, 1.0]:
		var c := "yellow2" if s > 0 else "orange2"
		g.block(c, Vector3(0.95, C - G, 0.4), Vector3(s * (AW + 0.475), (C + G) / 2, ARCH - 0.2))
		g.block(c, Vector3(1.3, C - G, 0.4), Vector3(s * (W - 0.65), (C + G) / 2, ARCH - 0.2))
		var a := AW + 0.95
		var b := W - 1.3
		g.block("orange2", Vector3(b - a, 0.85, 0.4), Vector3(s * (a + b) / 2, G + 0.42, ARCH - 0.2))
		g.block("maroon", Vector3(b - a, 0.05, 0.5), Vector3(s * (a + b) / 2, G + 0.87, ARCH - 0.2))
		g.block(c, Vector3(b - a, C - G - 3.0, 0.4), Vector3(s * (a + b) / 2, (C + G + 3.0) / 2, ARCH - 0.2))
		for z: float in [z0 + 0.03, z1 - 0.03]:
			for x: float in [a, b]:
				g.block("led", Vector3(0.05, 2.1, 0.03), Vector3(s * x, G + 1.95, z))
			for y: float in [0.92, 3.0]:
				g.block("led", Vector3(b - a, 0.05, 0.03), Vector3(s * (a + b) / 2, G + y, z))
		for k in 17:
			var x := s * (a + (k + 0.5) * (b - a) / 17.0)
			g.bar("bread", Vector3(x, G + 0.88, ARCH - 0.2), Vector3(x, G + 3.0, ARCH - 0.2), 0.022)
		for k in 7:
			g.bar("bread", Vector3(s * a, G + 1.15 + k * 0.27, ARCH - 0.2), Vector3(s * b, G + 1.15 + k * 0.27, ARCH - 0.2), 0.022)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7 + int(s)
		for k in 190:
			var vine := k % 9
			var x := a + (vine + 0.5) * (b - a) / 9.0 + rng.randf_range(-0.2, 0.2)
			var p := Vector3(s * x, G + rng.randf_range(1.0, 2.95), ARCH - 0.2 + rng.randf_range(-0.07, 0.07))
			var t := rng.randf() * TAU
			var u := Vector3(cos(t), sin(t), 0.3) * rng.randf_range(0.05, 0.09)
			var v := Vector3(-sin(t), cos(t), -0.2) * 0.045
			g.quad("leaf" if k % 3 else "leaf2", p - u, p + v, p + u, p - v, true)
	var many_ := 14
	for i in many_:      # the round of the arch
		var a0 := PI * i / many_
		var a1 := PI * (i + 1) / many_
		var p0 := Vector2(cos(a0) * AW, spring + sin(a0) * AW)
		var p1 := Vector2(cos(a1) * AW, spring + sin(a1) * AW)
		for z: float in [z0, z1]:
			g.quad("yellow2" if p0.x + p1.x > 0 else "orange2", Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z), Vector3(p1.x, C, z), Vector3(p0.x, C, z), true)
			var q0 := Vector2(cos(a0) * (AW + 0.13), spring + sin(a0) * (AW + 0.13))
			var q1 := Vector2(cos(a1) * (AW + 0.13), spring + sin(a1) * (AW + 0.13))
			var o := 0.02 if z == z0 else -0.02
			g.quad("brick", Vector3(p0.x, p0.y, z + o), Vector3(p1.x, p1.y, z + o), Vector3(q1.x, q1.y, z + o), Vector3(q0.x, q0.y, z + o), true)
		g.quad("brick", Vector3(p0.x, p0.y, z0 + 0.02), Vector3(p1.x, p1.y, z0 + 0.02), Vector3(p1.x, p1.y, z1 - 0.02), Vector3(p0.x, p0.y, z1 - 0.02), true)
	for s: float in [-1.0, 1.0]:
		g.block("brick", Vector3(0.13, spring - G, 0.46), Vector3(s * (AW + 0.045), (spring + G) / 2, ARCH - 0.2))
	for z: float in [z0 + 0.09, z1 - 0.09]:
		g.block("crimson", Vector3(W * 2 - 0.6, 0.2, 0.18), Vector3(0, C - 0.24, z))
		g.block("crimson", Vector3(W * 2 - 0.6, 0.08, 0.3), Vector3(0, C - 0.12, z))
	# Green and small golden bells hang in it.
	var h := Vector3(0, spring + AW - 0.05, ARCH - 0.2)
	g.bar("black", h, h + Vector3.DOWN * 0.3, 0.012)
	for k in 26:
		var d := Vector3(cos(k * 2.4), 0, sin(k * 2.4))
		g.quad("leaf" if k % 2 else "leaf2", h + Vector3.DOWN * 0.28, h + d * 0.16 + Vector3.DOWN * 0.24, h + d * 0.27 + Vector3.DOWN * (0.42 + 0.01 * k), h + d * 0.1 + Vector3.DOWN * 0.42, true)
	for k in 7:
		var d := Vector3(cos(TAU * k / 7), 0, sin(TAU * k / 7)) * 0.13
		var low := 0.62 + 0.09 * (k % 3)
		g.bar("gold", h + d + Vector3.DOWN * 0.35, h + d + Vector3.DOWN * low, 0.008)
		g.turned("gold", h + d + Vector3.DOWN * (low + 0.07), [[0.045, 0.0], [0.035, 0.03], [0.0, 0.08]], 7)


## Orange fields with white lines, coolers, loudspeakers, pictures, the black rail.
func _hall(g: D29Shapes) -> void:
	var x := -W + 0.29
	for k in 2:
		var z := ARCH - 0.5 - k * 7.4
		for t: Array in [["orange2", Vector2(0, C - 0.4), Vector2(0, G + 0.6), Vector2(-3.4, G + 0.6)], ["orange2", Vector2(-7.0, C - 0.4), Vector2(-3.7, C - 0.4), Vector2(-5.4, G + 2.0)]]:
			g.quad(t[0], Vector3(x, t[1].y, z + t[1].x), Vector3(x, t[2].y, z + t[2].x), Vector3(x, t[3].y, z + t[3].x), Vector3(x, t[3].y, z + t[3].x), true)
		for l: Array in [[Vector2(0, C - 0.4), Vector2(-3.4, G + 0.6)], [Vector2(-3.4, G + 0.6), Vector2(-7.0, C - 0.4)], [Vector2(-5.4, G + 2.0), Vector2(-3.7, C - 0.4)]]:
			g.bar("white2", Vector3(x, l[0].y, z + l[0].x), Vector3(x, l[1].y, z + l[1].x), 0.07)
	for z: float in [-12.4, -19.6]:      # split coolers above, old window coolers below
		g.block("ac", Vector3(0.3, 0.36, 1.15), Vector3(W - 0.43, C - 0.85, z))
		g.block("black", Vector3(0.05, 0.05, 1.0), Vector3(W - 0.58, C - 0.99, z))
		g.block("steel", Vector3(0.3, 0.5, 0.72), Vector3(W - 0.4, G + 1.75, z - 2.4))
		for k in 6:
			g.block("iron", Vector3(0.02, 0.02, 0.6), Vector3(W - 0.56, G + 1.56 + k * 0.07, z - 2.4))
	for s: float in [-1.0, 1.0]:
		for z: float in [-10.4, -23.2]:
			g.block("black", Vector3(0.24, 0.42, 0.26), Vector3(s * (W - 0.44), C - 0.85, z))
	pic(g, FLOWER, Vector3(W - 0.31, G + 1.5, -16.8), Vector3(W - 0.31, G + 1.5, -15.5), 1.3)
	pic(g, FIELD, Vector3(W - 0.31, G + 1.5, -23.3), Vector3(W - 0.31, G + 1.5, -22.0), 1.3)
	for s: float in [-1.0, 1.0]:
		for y: float in [0.5, 0.95]:
			g.bar("black", Vector3(s * 1.9, G + y, -20.2), Vector3(s * 5.5, G + y, -20.2), 0.045)
		for k in 4:
			g.bar("black", Vector3(s * (1.9 + k * 1.2), G, -20.2), Vector3(s * (1.9 + k * 1.2), G + 0.95, -20.2), 0.045)
	var l := Vector3(0, C - 0.2, -11.0)      # a lamp of glass drops behind the arch
	for k in 14:
		var a := TAU * k / 7
		var r := 0.2 if k < 7 else 0.1
		g.bar("lamp", l + Vector3(cos(a) * r, 0, sin(a) * r), l + Vector3(cos(a) * r, -0.35 if k < 7 else -0.5, sin(a) * r), 0.02)
	g.post("gold", 0.24, 0.04, l + Vector3.UP * 0.02, 12)


## The back wall with the hatch, behind it the kitchen.
func _kitchen(g: D29Shapes) -> void:
	var z := BACK
	g.block("yellow2", Vector3(3.7, C - G, 0.2), Vector3(-W + 2.0, (C + G) / 2, z - 0.1))
	g.block("yellow2", Vector3(7.8, C - G, 0.2), Vector3(W - 3.9, (C + G) / 2, z - 0.1))
	g.block("orange2", Vector3(6.2, 1.0, 0.2), Vector3(-2.0, G + 0.5, z - 0.1))
	g.block("orange2", Vector3(6.2, C - G - 2.4, 0.2), Vector3(-2.0, (C + G + 2.4) / 2, z - 0.1))
	g.block("steel", Vector3(6.3, 0.05, 0.6), Vector3(-2.0, G + 1.02, z + 0.02))
	g.block("led", Vector3(6.2, 0.04, 0.04), Vector3(-2.0, G + 2.42, z + 0.03))
	g.block("crimson", Vector3(W * 2 - 0.6, 0.2, 0.2), Vector3(0, C - 0.24, z + 0.1))
	for k in 5:
		var q := Vector3(-4.4 + k * 1.1, G + 1.05, z + 0.05)
		g.post("plate", 0.15, 0.02, q, 12)
		g.turned(["noodle", "bread", "curry"][k % 3], q + Vector3.UP * 0.02, [[0.12, 0.0], [0.09, 0.04], [0.0, 0.06]], 9)
	g.block("red", Vector3(1.1, 2.15, 0.08), Vector3(3.6, G + 1.08, z + 0.02))
	g.block("pane", Vector3(0.4, 0.5, 0.1), Vector3(3.6, G + 1.6, z + 0.02))
	pic(g, MENU, Vector3(5.2, G + 1.1, z + 0.02), Vector3(7.2, G + 1.1, z + 0.02), 2.0)
	g.block("plate", Vector3(0.6, 0.18, 0.42), Vector3(8.2, G + 0.85, z + 0.22))      # where one washes one's hands
	g.bar("steel", Vector3(8.2, G + 0.94, z + 0.08), Vector3(8.2, G + 1.2, z + 0.12), 0.03)
	g.block("glass", Vector3(0.6, 0.75, 0.03), Vector3(8.2, G + 1.7, z + 0.02))
	var b := -D + 0.28
	g.quad("white2", Vector3(-W, G, b), Vector3(W, G, b), Vector3(W, C, b), Vector3(-W, C, b), true)
	g.quad("marble2", Vector3(-W, G + 0.01, z), Vector3(W, G + 0.01, z), Vector3(W, G + 0.01, -D), Vector3(-W, G + 0.01, -D), true)
	g.block("steel", Vector3(7.0, 0.85, 0.6), Vector3(-2.0, G + 0.42, b + 0.35))
	g.block("steel", Vector3(5.0, 0.5, 0.8), Vector3(-2.0, G + 2.5, b + 0.42))
	for k in 4:
		var q := Vector3(-3.8 + k * 1.2, G + 0.86, b + 0.35)
		g.post("flame", 0.12, 0.03, q, 9)
		g.post("steel" if k % 2 else "black", 0.21, 0.2 if k % 2 else 0.1, q + Vector3.UP * 0.05, 12)
	for k in 7:
		g.post("steel", 0.11, 0.02, Vector3(-4.9 + k * 0.95, G + 1.75, b + 0.06), 9)


## A table for four under a maroon cloth, with sauce, spices, napkins, food; bent black chairs with maroon seats.
func _table(g: D29Shapes, at: Vector3, n: int) -> void:
	var half := Vector2(0.68, 0.42)
	g.block("maroon", Vector3(half.x * 2, 0.03, half.y * 2), at + Vector3.UP * 0.75)
	for k in 8:      # the cloth hangs down in folds
		for s: float in [-1.0, 1.0]:
			var x0 := -half.x + k * half.x / 4
			var x1 := x0 + half.x / 4
			var o := 0.035 if k % 2 else 0.0
			g.quad("maroon", at + Vector3(x0, 0.76, s * half.y), at + Vector3(x1, 0.76, s * half.y), at + Vector3(x1, 0.5, s * (half.y + 0.035 - o)), at + Vector3(x0, 0.5, s * (half.y + o)), true)
			if k < 5:
				var z0 := -half.y + k * half.y * 0.4
				g.quad("maroon", at + Vector3(s * half.x, 0.76, z0), at + Vector3(s * half.x, 0.76, z0 + half.y * 0.4), at + Vector3(s * (half.x + 0.035 - o), 0.5, z0 + half.y * 0.4), at + Vector3(s * (half.x + o), 0.5, z0), true)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			g.block("black", Vector3(0.05, 0.74, 0.05), at + Vector3(x * 0.6, 0.37, z * 0.34))
			_chair(g, at + Vector3(x * 0.34, 0, z * 0.68), z > 0.0)
	var t := at + Vector3.UP * 0.767
	g.post("red", 0.03, 0.15, t + Vector3(0.05, 0, 0), 7, 0.02)
	g.post("leaf", 0.03, 0.14, t + Vector3(-0.04, 0, 0.03), 7, 0.018)
	g.block("brick", Vector3(0.16, 0.08, 0.12), t + Vector3(-0.17, 0.04, -0.02))
	g.block("paper", Vector3(0.1, 0.09, 0.06), t + Vector3(0.17, 0.045, 0.02))
	if n % 3 == 1:
		g.block("paper", Vector3(0.22, 0.012, 0.3), t + Vector3(0.42, 0.006, 0.1), 0.3)
		return
	for s: float in [-1.0, 1.0]:
		var p := t + Vector3(s * 0.36, 0, s * 0.2)
		g.post("plate", 0.13, 0.014, p, 12)
		g.turned(["noodle", "bread", "curry", "noodle"][(n + int(s > 0)) % 4], p + Vector3.UP * 0.012, [[0.1, 0.0], [0.08, 0.03], [0.0, 0.05]], 8)
		g.post("steel", 0.035, 0.1, p + Vector3(s * -0.04, 0, s * -0.24), 8)


func _chair(g: D29Shapes, at: Vector3, front: bool) -> void:
	var s := 1.0 if front else -1.0      # (its back is on this side)
	g.post("cushion", 0.2, 0.06, at + Vector3.UP * 0.43, 10)
	g.post("black", 0.21, 0.03, at + Vector3.UP * 0.4, 10)
	for x: float in [-1.0, 1.0]:
		g.bar("black", at + Vector3(x * 0.17, 0, -s * 0.17), at + Vector3(x * 0.14, 0.42, -s * 0.13), 0.028)
		g.bar("black", at + Vector3(x * 0.18, 0, s * 0.23), at + Vector3(x * 0.17, 0.45, s * 0.17), 0.028)
	var last := Vector3(0.17, 0.45, s * 0.17)
	for k in range(1, 7):      # the back: one round bow, a round cushion in it
		var a := PI * k / 6
		var p := Vector3(cos(a) * 0.18, 0.66 + sin(a) * 0.24, s * (0.2 + 0.03 * sin(a)))
		if k == 6:
			p = Vector3(-0.17, 0.45, s * 0.17)
		g.bar("black", at + last, at + p, 0.028)
		last = p
	g.block("cushion", Vector3(0.23, 0.27, 0.035), at + Vector3(0, 0.67, s * 0.2))


## Fans that turn.
func _turning() -> void:
	var g := D29Shapes.new().paints(COL)
	g.post("ac", 0.11, 0.12, Vector3(0, -0.06, 0), 12)
	g.post("gold", 0.05, 0.05, Vector3(0, -0.1, 0), 8)
	for k in 3:
		g.frame = Transform3D(Basis(Vector3.UP, TAU * k / 3), Vector3.ZERO)
		g.box("ac", Vector3(0.62, 0.012, 0.13), g.frame * Vector3(0.42, 0.02, 0), g.frame.basis * Basis(Vector3.RIGHT, 0.16))
	var proto := g.node(0.0, false)
	var still := D29Shapes.new().paints(COL)
	for q: Vector2 in [Vector2(-5.4, -5.0), Vector2(6.0, -4.0), Vector2(-5.0, -13.4), Vector2(5.0, -13.4), Vector2(-5.0, -19.4), Vector2(5.0, -19.4)]:
		var m := MeshInstance3D.new()
		m.mesh = proto.mesh
		m.layers = LAYER
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(q.x, C - 0.55, q.y)
		inside.add_child(m)
		_fans.append(m)
		still.bar("gold", Vector3(q.x, C, q.y), Vector3(q.x, C - 0.5, q.y), 0.03)
		still.turned("crimson", Vector3(q.x, C - 0.05, q.y), [[0.0, 0.0], [0.34, 0.01], [0.3, 0.05]], 12)
	proto.free()
	var s := still.node(0.0, false)
	s.layers = LAYER
	inside.add_child(s)


func _lamps() -> void:
	var k := n_("lamp")
	for e: Array in [[Vector3(-4.6, C - 0.5, -4.8), Color(1.0, 0.88, 0.86), 1.2, 9.5], [Vector3(4.6, C - 0.6, -4.0), Color(0.86, 0.74, 1.0), 1.1, 8.0], [Vector3(-4.4, C - 0.5, -13.4), Color(1.0, 0.92, 0.78), 1.3, 10.5], [Vector3(4.4, C - 0.5, -13.4), Color(1.0, 0.92, 0.78), 1.3, 10.5],
			[Vector3(-3.6, C - 0.5, -20.6), Color(1.0, 0.92, 0.78), 1.3, 10.5], [Vector3(4.4, C - 0.5, -20.6), Color(1.0, 0.92, 0.78), 1.3, 10.5], [Vector3(-2.0, G + 2.6, -26.0), Color(1.0, 0.97, 0.9), 0.9, 5.0]]:
		var l := OmniLight3D.new()
		l.position = e[0]
		l.light_color = e[1]
		l.light_energy = float(e[2]) * k
		l.omni_range = e[3]
		l.shadow_enabled = false
		l.light_specular = 0.3
		inside.add_child(l)


## Some who sit and eat.
func _guests() -> void:
	if people == null:
		return
	var all := [[6, -0.34, 1.0], [6, 0.34, -1.0], [9, -0.34, 1.0], [0, 0.34, -1.0], [15, 0.34, 1.0]]
	for i in 2 if D19Detail.low() else all.size():
		var q: Vector2 = TABLES[all[i][0]]
		var s: float = all[i][2]
		var r := people.body([97, 99, 106, 104, 107][i])      # (models without a bag)
		D19Street.sleep(r, false)
		r.scale = Vector3.ONE
		if r.get_parent():
			r.reparent(inside, false)
		else:
			inside.add_child(r)
		r.sit("ride")
		r.position = Vector3(q.x + float(all[i][1]), G + 0.5 + 0.1 - r.seated_hip_height(), q.y + s * 0.68)
		r.rotation = Vector3(0, 0.0 if s > 0 else PI, 0)
