class_name D29Mall
extends Node3D
## Draft 29.1: the inside of "Sheher Centre", our own design: a hall of 28 x 62 m behind the glass doors, three floors round an open
## middle that gets wider upwards, two pairs of escalators that carry one up and stairs beside them, shops on both sides one can
## walk into, a food court at the end, a skylight. All names are invented.
##   D29Mall.solids(places, frame)   what is solid; always there (few boxes)
##   the pictures of it              only while he is nearer than [d29_mall] near (`_build`), taken away again beyond that
## In `frame`: x along the front, z out of the building; the doors are at z = 0. Numbers, names: [d29_mall].

const HALF := 14.0          # half the width of the hall
const DEEP := 62.0
const HIGH := 5.0           # of a floor
const SHOP := 10.0          # the shop fronts stand at x = +-SHOP
const OPEN := [0.0, 5.6, 7.2]                    # half the width of the open middle on each floor
const HOLE := [[0.0, 0.0], [-8.0, -52.0], [-8.0, -47.0]]    # from z, to z
const BRIDGE := [-31.0, -35.0]                   # across the middle on the first floor
const STAIRS := [[1, -19.0, 0.0], [1, -35.0, 5.0]]    # escalators: where each pair begins (z), from which height; 12 m long, 5 up
const WAYS := 6             # shops along each side

const COL := {"cane": Color(0.27, 0.4, 0.15, 1.0), "floor": Color(0.66, 0.64, 0.6, D29Look.MARBLE), "floor2": Color(0.42, 0.4, 0.38, D29Look.GRANITE), "white": Color(0.86, 0.85, 0.82, 1.0), "wall": Color(0.76, 0.73, 0.67, 1.0), "terra": Color(0.62, 0.3, 0.2, 1.0), "steel": Color(0.5, 0.52, 0.54, 1.0), "dark": Color(0.07, 0.07, 0.08, 1.0), "wood": Color(0.42, 0.29, 0.19, 0.55),
	"light": Color(1.0, 0.95, 0.85, 0.1), "warm": Color(1.0, 0.82, 0.55, 0.1), "sky": Color(0.72, 0.86, 0.96, 0.1), "leaf": Color(0.16, 0.34, 0.14, D29Look.LEAF), "leaf2": Color(0.25, 0.44, 0.18, D29Look.LEAF), "pot": Color(0.7, 0.68, 0.64, 1.0), "gold": Color(0.8, 0.6, 0.22, 1.0), "red": Color(0.6, 0.13, 0.1, 1.0),
	"c0": Color(0.62, 0.16, 0.16, 1), "c1": Color(0.16, 0.32, 0.5, 1), "c2": Color(0.8, 0.62, 0.2, 1), "c3": Color(0.2, 0.42, 0.3, 1), "c4": Color(0.78, 0.76, 0.7, 1), "c5": Color(0.46, 0.22, 0.42, 1), "c6": Color(0.14, 0.14, 0.17, 1), "c7": Color(0.8, 0.45, 0.35, 1)}

var walk: D22Walk
var frame := Transform3D()
var inside: Node3D
var built := 0              # tests
var _t := 0.0


static func on() -> bool:
	return Config.has_value("d29_mall", "enabled") and bool(Config.value("d29_mall", "enabled"))


static func n_(key: String) -> float:
	return float(Config.value("d29_mall", key))


## The hall as seen from above (places of the city).
static func hall(f: Transform3D) -> PackedVector2Array:
	var o := PackedVector2Array()
	for q: Vector3 in [Vector3(-HALF, 0, 1.0), Vector3(HALF, 0, 1.0), Vector3(HALF, 0, -DEEP), Vector3(-HALF, 0, -DEEP)]:
		var p := f * q
		o.append(Vector2(p.x, p.z))
	return o


## The floor of level `n` as rectangles [x0, z0, x1, z1].
static func _slabs(n: int) -> Array:
	var h: Array = HOLE[n]
	var x: float = OPEN[n]
	var out: Array = [[-HALF, h[0], HALF, 0.0], [-HALF, -DEEP, HALF, h[1]], [-HALF, h[1], -x, h[0]], [x, h[1], HALF, h[0]]]
	if n == 1:
		out.append([-x, BRIDGE[1], x, BRIDGE[0]])
	return out


static func solids(pl: D29Places, f: Transform3D) -> void:
	for n: int in [1, 2]:
		for r: Array in _slabs(n):
			pl.hard(f, Vector3(r[2] - r[0], 0.4, r[3] - r[1]), Vector3((r[0] + r[2]) / 2, n * HIGH - 0.2, (r[1] + r[3]) / 2))
		for r: Array in _rails(n):
			var a: Vector3 = r[0]
			var b: Vector3 = r[1]
			pl.hard(f, Vector3(absf(a.x - b.x) + 0.1, 1.1, absf(a.z - b.z) + 0.1), (a + b) / 2 + Vector3.UP * 0.55)
	pl.hard(f, Vector3(HALF * 2 + 1, 8, DEEP + 1.0), Vector3(0, 3 * HIGH + 4.0, -DEEP / 2))      # the ceiling
	# The front: walls beside the doors and all of it above them (the back and the sides: D29Places._mall).
	for s: float in [-1.0, 1.0]:
		pl.hard(f, Vector3(HALF + 1.4 - 5.2, HIGH, 0.4), Vector3(s * (HALF + 1.4 + 5.2) / 2, HIGH / 2, -0.2))
	pl.hard(f, Vector3(HALF * 2 + 2.8, 24.0, 0.4), Vector3(0, HIGH - 0.6 + 12.0, -0.2))
	# The shops: walls between them, shelves at the back, a table.
	var w := (DEEP - 14.0) / WAYS
	for n in 3:
		for s: float in [-1.0, 1.0]:
			for i in WAYS + 1:
				pl.hard(f, Vector3(HALF - SHOP, HIGH - 0.4, 0.2), Vector3(s * (HALF + SHOP) / 2, n * HIGH + (HIGH - 0.4) / 2, -6.0 - i * w))
			for i in WAYS:
				var z := -6.0 - (i + 0.5) * w
				pl.hard(f, Vector3(0.6, 2.4, w - 0.4), Vector3(s * (HALF - 0.3), n * HIGH + 1.2, z))
				pl.hard(f, Vector3(0.9, 0.95, 1.9), Vector3(s * (HALF - 1.9), n * HIGH + 0.47, z + w * 0.18))
	# Escalators and stairs: slopes.
	for e: Array in STAIRS:
		for x: float in [-3.2, 0.0, 3.2]:
			var way := Vector3(0, HIGH, -12.0).normalized()
			var bas := f.basis * Basis(Vector3.RIGHT, way.cross(Vector3.RIGHT) * -1.0, -way)
			var long := Vector3(0, HIGH, -12.0).length()
			var mid := Vector3(x, float(e[2]) + HIGH / 2, float(e[1]) - 6.0)
			if x == 0.0:
				pl.city.solid(Vector3(2.4, 0.3, long), f * (mid - bas_up(bas, f) * 0.15), bas)
			else:
				var b := StaticBody3D.new()       # (it carries him: a floor that moves)
				b.collision_layer = D22Palace.LAYER
				b.collision_mask = 0
				b.constant_linear_velocity = f.basis * way * n_("speed") * (1.0 if x < 0.0 else -1.0)
				var c := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(1.3, 0.3, long)
				c.shape = box
				b.add_child(c)
				b.transform = Transform3D(bas, f * (mid - bas_up(bas, f) * 0.15))
				pl.add_child(b)
			for q: float in ([-1.25, 1.25] if x == 0.0 else [-0.72, 0.72]):
				pl.city.solid(Vector3(0.1, 1.1, long), f * (mid + Vector3(q, 0.55, 0)), bas)
	# Food court: tables; the round bed with the bamboo in the hall.
	for q: Vector3 in _tables():
		pl.hard(f, Vector3(1.0, 0.8, 1.0), q + Vector3.UP * 0.4)
	pl.hard(f, Vector3(3.0, 0.9, 3.0), Vector3(0, 0.45, -13.0))
	# Who stands there.
	var k := 0
	for q: Array in [[Vector3(-2.6, 0, -4.0), Vector3(1, 0, 0), "talk"], [Vector3(-1.4, 0, -4.0), Vector3(-1, 0, 0), "talk"], [Vector3(6.5, 0, -10), Vector3(1, 0, 0), "stand"], [Vector3(-7.0, 0, -19), Vector3(-1, 0, 0), "stand"], [Vector3(7.4, 0, -24), Vector3(-1, 0, 0.3), "phone"], [Vector3(-6.4, 0, -33), Vector3(1, 0, 0), "talk"], [Vector3(-5.2, 0, -33), Vector3(-1, 0, 0), "talk"],
			[Vector3(5.8, 0, -44), Vector3(0, 0, -1), "stand"], [Vector3(-2.8, 0, -53.2), Vector3(0, 0, -1), "stand"], [Vector3(1.4, 0, -53.4), Vector3(0, 0, -1), "stand"], [Vector3(-6.4, 5, -12), Vector3(1, 0, 0), "phone"], [Vector3(6.4, 5, -22), Vector3(-1, 0, 0), "stand"], [Vector3(8.8, 5, -40), Vector3(1, 0, 0), "stand"], [Vector3(-8.6, 5, -44), Vector3(0.2, 0, 1), "talk"], [Vector3(-8.4, 5, -42.8), Vector3(-0.2, 0, -1), "talk"],
			[Vector3(8.0, 10, -16), Vector3(-1, 0, 0), "phone"], [Vector3(-8.0, 10, -28), Vector3(1, 0, 0), "stand"], [Vector3(2.0, 10, -52), Vector3(-1, 0, 0), "talk"], [Vector3(0.8, 10, -52), Vector3(1, 0, 0), "talk"]]:
		pl.stand(f, q[0] + Vector3.UP * 0.02, q[1], q[2])
		k += 1
	for n in 3:       # one behind each second table
		for s: float in [-1.0, 1.0]:
			for i in range(int(s < 0.0), WAYS, 2):
				pl.stand(f, Vector3(s * (HALF - 1.05), n * HIGH + 0.02, -6.0 - (i + 0.5) * w + w * 0.18), Vector3(-s, 0, 0), "stand")


static func bas_up(b: Basis, f: Transform3D) -> Vector3:
	return f.basis.inverse() * b.y


static func _tables() -> Array:
	var o: Array = []
	for i in 3:
		for z: float in [-54.5, -57.0]:
			o.append(Vector3(4.2 + i * 2.6, 0, z))
			o.append(Vector3(-4.2 - i * 2.6, 0, z))
	return o


## Along the open middle: [from, to] at the height of the floor; open where an escalator or the stairs arrive or begin.
static func _rails(n: int) -> Array:
	var x: float = OPEN[n]
	var h: Array = HOLE[n]
	var y := Vector3.UP * n * HIGH
	var o: Array = [[Vector3(-x, 0, h[0]) + y, Vector3(x, 0, h[0]) + y]]
	if n == 1:
		for s: float in [-1.0, 1.0]:
			o.append([Vector3(s * x, 0, h[0]) + y, Vector3(s * x, 0, BRIDGE[0]) + y])
			o.append([Vector3(s * x, 0, BRIDGE[1]) + y, Vector3(s * x, 0, h[1]) + y])
			for z: float in BRIDGE:
				o.append([Vector3(s * 4.05, 0, z) + y, Vector3(s * x, 0, z) + y])
		o.append([Vector3(-x, 0, h[1]) + y, Vector3(x, 0, h[1]) + y])
	else:
		for s: float in [-1.0, 1.0]:
			o.append([Vector3(s * x, 0, h[0]) + y, Vector3(s * x, 0, h[1]) + y])
			o.append([Vector3(s * 4.05, 0, h[1]) + y, Vector3(s * x, 0, h[1]) + y])
	return o


func begin(w: D22Walk, f: Transform3D) -> void:
	walk = w
	frame = f


func _process(delta: float) -> void:
	_t -= delta
	if walk == null or _t > 0.0:
		return
	_t = 0.3
	var d := (frame * Vector3(0, 0, -DEEP / 2)).distance_to(walk.at)
	if inside == null and d < n_("near"):
		_build()
	elif inside != null and d > n_("near") + 25.0:
		inside.queue_free()
		inside = null


func _build() -> void:
	built += 1
	var t0 := Time.get_ticks_msec()
	inside = Node3D.new()
	inside.name = "Inside"
	inside.transform = frame
	add_child(inside)
	var g := D29Shapes.new().paints(COL)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	# Floors with a pattern of tiles, their edges in terracotta.
	for x in 7:
		for z in 15:
			g.block("floor" if (x + z) % 2 else "floor2" if x == 3 else "floor", Vector3(3.98, 0.03, 4.1), Vector3(-12 + x * 4.0, 0.0, -2.1 - z * 4.13))
	for n: int in [1, 2]:
		for r: Array in _slabs(n):
			var at := Vector3((r[0] + r[2]) / 2, n * HIGH - 0.2, (r[1] + r[3]) / 2)
			g.block("white", Vector3(r[2] - r[0], 0.38, r[3] - r[1]), at - Vector3.UP * 0.01)
			g.block("floor", Vector3(r[2] - r[0], 0.02, r[3] - r[1]), at + Vector3.UP * 0.19)
		for r: Array in _rails(n):
			var a: Vector3 = r[0]
			var b: Vector3 = r[1]
			g.bar("steel", a + Vector3.UP * 1.06, b + Vector3.UP * 1.06, 0.07)
			g.bar("terra", a - Vector3.UP * 0.2, b - Vector3.UP * 0.2, 0.44, 0.1)
			var many := maxi(1, int(a.distance_to(b) / 2.0))
			for k in many + 1:
				g.bar("steel", a.lerp(b, float(k) / many), a.lerp(b, float(k) / many) + Vector3.UP * 1.05, 0.04)
	# Walls, ceiling, the skylight over the middle with its beams.
	for s: float in [-1.0, 1.0]:
		g.quad("wall", Vector3(s * HALF, 0, 0), Vector3(s * HALF, 0, -DEEP), Vector3(s * HALF, 15, -DEEP), Vector3(s * HALF, 15, 0), true)
	g.quad("wall", Vector3(-HALF, 0, -DEEP), Vector3(HALF, 0, -DEEP), Vector3(HALF, 15, -DEEP), Vector3(-HALF, 15, -DEEP), true)
	g.quad("wall", Vector3(-HALF, HIGH - 0.6, -0.42), Vector3(HALF, HIGH - 0.6, -0.42), Vector3(HALF, 15, -0.42), Vector3(-HALF, 15, -0.42), true)
	for s: float in [-1.0, 1.0]:
		g.quad("wall", Vector3(s * 5.2, 0, -0.42), Vector3(s * HALF, 0, -0.42), Vector3(s * HALF, HIGH, -0.42), Vector3(s * 5.2, HIGH, -0.42), true)
		g.block("white", Vector3(HALF - 7.2, 0.2, DEEP), Vector3(s * (HALF + 7.2) / 2, 14.9, -DEEP / 2))
	g.quad("sky", Vector3(-7.2, 14.95, 0), Vector3(7.2, 14.95, 0), Vector3(7.2, 14.95, -DEEP), Vector3(-7.2, 14.95, -DEEP), true)
	for i in 16:
		g.block("white", Vector3(14.6, 0.5, 0.18), Vector3(0, 14.7, -1.0 - i * 4.0))
	for x: float in [-3.6, 0.0, 3.6]:
		g.block("white", Vector3(0.12, 0.3, DEEP), Vector3(x, 14.8, -DEEP / 2))
	# Pillars.
	for s: float in [-1.0, 1.0]:
		for z: float in [-7.0, -23.0, -39.0, -53.0]:
			g.post("white", 0.34, 15.0, Vector3(s * 9.6, 0, z), 12)
			for n in 3:
				g.post("terra", 0.38, 0.5, Vector3(s * 9.6, n * HIGH, z), 12)
	_shops(g, rng)
	_stairs(g)
	# The bed in the hall: bamboo in a round pot, a bench round it.
	g.post("terra", 1.5, 0.55, Vector3(0, 0, -13.0), 20)
	g.post("wood", 1.75, 0.1, Vector3(0, 0.42, -13.0), 20)
	for i in 11:
		var a := i * 2.4
		var p := Vector3(cos(a), 0, sin(a)) * (0.25 + 0.09 * i) + Vector3(0, 0.5, -13.0)
		var h := 3.2 + rng.randf() * 2.4
		g.post("cane", 0.045, h, p, 6)
		for k in 9:
			var q := p + Vector3.UP * h * (0.35 + 0.075 * k)
			var d := Vector3(cos(k * 2.1 + i), -0.3, sin(k * 2.1 + i)) * 0.7
			var s := d.cross(Vector3.UP).normalized() * 0.07
			g.quad("leaf" if k % 2 else "leaf2", q - s, q + d, q + s, q + d * 0.2, true)
	# Food court: counters, tables, stools.
	for i in 4:
		var x := -10.5 + i * 7.0
		g.block("wood", Vector3(5.6, 1.1, 0.7), Vector3(x, 0.55, -DEEP + 1.6))
		g.block("white", Vector3(5.8, 0.08, 0.9), Vector3(x, 1.12, -DEEP + 1.6))
		g.block("warm", Vector3(5.2, 1.2, 0.05), Vector3(x, 2.0, -DEEP + 0.1))
		g.block(["red", "c3", "c2", "c1"][i], Vector3(5.8, 0.8, 0.25), Vector3(x, 3.4, -DEEP + 1.4))
		for k in 5:
			g.turned(["c2", "c0", "c4"][k % 3], Vector3(x - 2.0 + k, 1.16, -DEEP + 1.6), [[0.0, 0.0], [0.2, 0.02], [0.24, 0.12], [0.0, 0.16]], 8)
		_text(str((Config.value("d29_mall", "food") as Array)[i]), Vector3(x, 3.4, -DEEP + 1.54), 0.0, 58, Color(1, 0.97, 0.88))
	for q: Vector3 in _tables():
		g.post("steel", 0.05, 0.74, q, 6)
		g.post("white", 0.5, 0.05, q + Vector3.UP * 0.74, 12)
		for k in 3:
			g.post("terra", 0.17, 0.45, q + Vector3(cos(k * 2.1), 0, sin(k * 2.1)) * 0.85, 8)
	# Bihu: gamosas and paper lamps hang down in the middle.
	for i in 7:
		var z := -10.0 - i * 6.0
		for x: float in [-2.4, 2.4]:
			g.gamosa(Vector3(x - 0.45, 14.4, z), Vector3(x + 0.45, 14.4, z), 3.0)
		g.turned("warm", Vector3(0, 11.4 - (i % 3) * 0.7, z), [[0.0, 0.0], [0.34, 0.18], [0.4, 0.45], [0.3, 0.72], [0.0, 0.85]], 10)
		g.bar("steel", Vector3(0, 12.2 - (i % 3) * 0.7, z), Vector3(0, 14.6, z), 0.02)
	g.board(0, Vector3(-3.4, 11.2, -8.1), Vector3(3.4, 11.2, -8.1), 2.0, true)
	var m := g.node(0.0, false)
	m.name = "MallInside"
	inside.add_child(m)
	_panes()
	print("[D29Mall] inside built in %d ms, %d triangles (d29_mall.gd _build; [d29_mall] near)" % [Time.get_ticks_msec() - t0, g._i.size() / 3])


func _text(s: String, at: Vector3, turn: float, size: int, c: Color) -> void:
	var l := Label3D.new()
	l.text = s
	l.font_size = size
	l.pixel_size = 0.0075
	l.modulate = c
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.position = at
	l.rotation.y = turn
	l.visibility_range_end = 45.0
	inside.add_child(l)


## What is in the shops: 0 clothes, 1 shoes, 2 books, 3 lamps and screens, 4 jars and boxes.
func _shops(g: D29Shapes, rng: RandomNumberGenerator) -> void:
	var names: Array = Config.value("d29_mall", "shops")
	var w := (DEEP - 14.0) / WAYS
	var number := 0
	for n in 3:
		for s: float in [-1.0, 1.0]:
			for i in WAYS + 1:
				g.block("wall", Vector3(HALF - SHOP, HIGH - 0.4, 0.2), Vector3(s * (HALF + SHOP) / 2, n * HIGH + (HIGH - 0.4) / 2, -6.0 - i * w))
			for i in WAYS:
				var shop: Array = names[number % names.size()]
				number += 1
				var z := -6.0 - (i + 0.5) * w
				var y := n * HIGH
				var tone: String = "c%d" % (number % 8)
				g.block(tone, Vector3(0.3, 0.95, w - 0.2), Vector3(s * SHOP, y + 3.95, z))
				g.block("light", Vector3(0.06, 0.06, w - 0.6), Vector3(s * (SHOP - 0.17), y + 3.5, z))
				_text(shop[0], Vector3(s * (SHOP - 0.17), y + 3.97, z), -s * PI / 2, 66, Color(1, 0.97, 0.9))
				g.block("light", Vector3(HALF - SHOP - 0.6, 0.05, 0.3), Vector3(s * (HALF + SHOP) / 2, y + 4.4, z - 1.6))
				g.block("light", Vector3(HALF - SHOP - 0.6, 0.05, 0.3), Vector3(s * (HALF + SHOP) / 2, y + 4.4, z + 1.6))
				g.block("wood", Vector3(HALF - SHOP, 0.03, w - 0.2), Vector3(s * (HALF + SHOP) / 2, y + 0.03, z))
				g.block("wood", Vector3(0.9, 0.95, 1.9), Vector3(s * (HALF - 1.9), y + 0.47, z + w * 0.18))
				g.block("dark", Vector3(0.05, 0.34, 0.5), Vector3(s * (HALF - 1.8), y + 1.14, z + w * 0.18))
				var back := s * (HALF - 0.3)
				for k in 4:
					g.block("wood" if int(shop[1]) != 3 else "steel", Vector3(0.5, 0.05, w - 0.6), Vector3(back, y + 0.35 + k * 0.62, z))
				var many := int((w - 0.8) / 0.34)
				for k in 4:
					for j in many:
						if rng.randf() < 0.12:
							continue
						var at := Vector3(back - s * 0.05, y + 0.38 + k * 0.62, z - (w - 0.8) / 2 + (j + 0.5) * 0.34)
						var c := "c%d" % rng.randi_range(0, 7)
						match int(shop[1]):
							0: g.block(c, Vector3(0.34, 0.12 + rng.randf() * 0.16, 0.28), at + Vector3.UP * 0.1)
							1:
								g.block(c, Vector3(0.27, 0.07, 0.1), at + Vector3(0, 0.04, -0.07))
								g.block(c, Vector3(0.27, 0.07, 0.1), at + Vector3(0, 0.04, 0.07))
							2: g.block(c, Vector3(0.22, 0.24 + rng.randf() * 0.1, 0.3), at + Vector3.UP * 0.15)
							3: g.block("dark" if j % 3 else "sky", Vector3(0.05, 0.24, 0.3), at + Vector3.UP * 0.16)
							4: g.post(c, 0.1, 0.24, at, 8)
				if int(shop[1]) == 0:      # two rails with clothes, one figure in the front
					for q: float in [-0.32, -0.08]:
						var o := Vector3(s * (SHOP + 1.5), y, z + w * q)
						g.bar("steel", o + Vector3(-0.7, 1.5, 0), o + Vector3(0.7, 1.5, 0), 0.03)
						for e: float in [-0.7, 0.7]:
							g.bar("steel", o + Vector3(e, 0, 0), o + Vector3(e, 1.5, 0), 0.03)
						for k in 9:
							g.block("c%d" % rng.randi_range(0, 7), Vector3(0.07, 0.78, 0.4), o + Vector3(-0.6 + k * 0.15, 1.08, 0))
	# The lifts nobody waits for: only their doors, at the back wall upstairs.
	for n: int in [1, 2]:
		for x: float in [-3.0, 0.0, 3.0]:
			g.block("steel", Vector3(1.6, 2.3, 0.08), Vector3(x, n * HIGH + 1.15, -DEEP + 0.06))
			g.block("dark", Vector3(0.03, 2.3, 0.1), Vector3(x, n * HIGH + 1.15, -DEEP + 0.07))


func _stairs(g: D29Shapes) -> void:
	for e: Array in STAIRS:
		var y0 := float(e[2])
		var z0 := float(e[1])
		var many := 28
		for x: float in [-3.2, 0.0, 3.2]:
			var half := 1.2 if x == 0.0 else 0.62
			for k in many:
				g.block("floor2" if x == 0.0 else "steel", Vector3(half * 2, 0.2, 12.0 / many + 0.02), Vector3(x, y0 + (k + 0.5) * HIGH / many - 0.1, z0 - (k + 0.5) * 12.0 / many))
				if x != 0.0:
					g.block("gold", Vector3(half * 2, 0.012, 0.03), Vector3(x, y0 + (k + 0.5) * HIGH / many + 0.005, z0 - k * 12.0 / many - 0.03))
			for q: float in [-half - 0.1, half + 0.1]:
				var a := Vector3(x + q, y0, z0)
				var b := Vector3(x + q, y0 + HIGH, z0 - 12.0)
				g.quad("white", a + Vector3.DOWN * 0.05, b + Vector3.DOWN * 0.45, b + Vector3.UP * 0.1, a + Vector3.UP * 0.1, true)
				g.bar("dark", a + Vector3.UP * 1.0, b + Vector3.UP * 1.0, 0.09)
				for k in 5:
					g.bar("steel", a.lerp(b, k / 4.0), a.lerp(b, k / 4.0) + Vector3.UP * 1.0, 0.04)
			g.quad("white", Vector3(x - half - 0.1, y0 - 0.05, z0), Vector3(x + half + 0.1, y0 - 0.05, z0), Vector3(x + half + 0.1, y0 + HIGH - 0.45, z0 - 12.0), Vector3(x - half - 0.1, y0 + HIGH - 0.45, z0 - 12.0), true)


## Clear glass along the middle.
func _panes() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.7, 0.85, 0.88, 0.16)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	for n: int in [1, 2]:
		for r: Array in _rails(n):
			var a: Vector3 = r[0]
			var b: Vector3 = r[1]
			var u := Vector3.UP
			for p: Vector3 in [a + u * 0.08, b + u * 0.08, b + u, a + u * 0.08, b + u, a + u]:
				v.append(p)
				no.append((b - a).normalized().cross(u))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = no
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inside.add_child(mi)
