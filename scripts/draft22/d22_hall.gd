class_name D22Hall
extends Node3D
## Draft 22, step 0: one finished room, the durbar hall, to judge look, light and camera ([d22_room]).
## x to the right, z towards the entrance, floor y = 0. The left wall has the moonlit windows,
## the other three carry the gallery; an arch on the right leads into a lit passage.
## `light_at(p)`: does Player 1 stand in the light?

const HALF := Vector2(15.0, 12.0)
const HIGH := 9.0
const GALLERY := 4.4   # its floor
const DEEP := 3.2      # how far it comes into the room
const DOME := 6.6      # radius
const ARCH_Z := 4.0    # the arch in the right wall
const ARCH_HALF := 1.4
const PASSAGE := 9.0   # its length
const WINDOWS := [-7.0, 0.0, 7.0]
const WIN_HALF := 1.15
const WIN_LOW := 1.5
const WIN_TOP := 5.6   # where the round part begins
const MOON := Vector3(1.0, -1.0, 0.22)   # the way the moonlight falls
## Lamps on the walls: [place, the way they look]
const SCONCES := [[Vector3(-6.5, 2.7, -11.9), Vector3(0, 0, 1)], [Vector3(10.4, 2.7, 11.9), Vector3(0, 0, -1)], [Vector3(14.9, 2.7, -1.4), Vector3(-1, 0, 0)], [Vector3(1.3, 6.9, -11.9), Vector3(0, 0, 1)]]
## Pools of warm light: [x, z, radius, height of the lamp]
const POOLS := [[0.0, 0.0, 5.2, 8.6], [11.4, -7.6, 2.3, 3.7], [19.5, 4.0, 2.4, 3.3]]
## [x, z, half width, half depth, height, what]
const THINGS := [
	[-4.6, -4.6, 1.3, 0.65, 1.15, "crates"], [4.9, 3.9, 0.65, 1.3, 1.15, "crates"], [6.2, -3.4, 0.75, 0.75, 2.1, "tall"], [-6.4, 4.6, 0.8, 0.8, 0.95, "tub"], [3.6, -6.4, 0.8, 0.8, 0.95, "tub"],
	[-2.2, 6.9, 1.5, 0.6, 0.95, "sofa"], [8.4, 7.4, 1.5, 0.6, 0.95, "sofa"], [12.6, -10.2, 1.2, 0.55, 0.9, "desk"], [-9.8, -9.6, 1.4, 0.7, 1.15, "crates"], [-10.6, 9.4, 0.75, 0.75, 2.1, "tall"], [17.0, 5.0, 0.5, 0.4, 1.0, "crates"],
]

var ground := D22Ground.new()
var lamps: Array[SpotLight3D] = []
var rim: DirectionalLight3D  # only people: a thin edge of light, so that they have a shape in the dark
var _mats := {}


static func _f(key: String) -> float:
	return float(Config.value("d22_room", key))


func build() -> void:
	_materials()
	_solid()
	_shell()
	_dome()
	_gallery()
	_windows()
	_passage()
	for t: Array in THINGS:
		_thing(t)
	_lights()


func _stone(d: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	D27Place.dress(m, "d22_palace")   # Draft 27
	for k: String in d:
		m.set_shader_parameter(k, d[k])
	return m


func _materials() -> void:
	var p := func(c: Color, r: float, me := 0.0) -> StandardMaterial3D: return D18Shapes.material(c, r, me)
	_mats = {
		"floor": _stone({"star": 5.0, "tile_size": 1.0}), "wall": _stone({}),
		"cool": _stone({"tile_a": Color(0.42, 0.55, 0.5), "tile_b": Color(0.08, 0.16, 0.2), "plaster": Color(0.34, 0.46, 0.42), "tile_size": 0.6, "story": 9.0, "papered": 0.0, "dado": 1.7}),
		"trim": p.call(Color(0.36, 0.27, 0.16), 0.5), "wood": p.call(Color(0.17, 0.075, 0.04), 0.4), "wood2": p.call(Color(0.1, 0.045, 0.025), 0.45), "crate": p.call(Color(0.46, 0.34, 0.2), 0.85), "crate2": p.call(Color(0.3, 0.2, 0.11), 0.85),
		"iron": p.call(Color(0.035, 0.035, 0.04), 0.5), "brass": D18Shapes.material(Color(0.75, 0.5, 0.18), 0.3, 0.5), "marble": p.call(Color(0.5, 0.45, 0.36), 0.35), "leaf": p.call(Color(0.06, 0.16, 0.05), 0.7), "earth": p.call(Color(0.06, 0.045, 0.03), 0.95),
		"red": p.call(Color(0.36, 0.035, 0.03), 0.75), "cloth": p.call(Color(0.05, 0.1, 0.26), 0.9), "paint": p.call(Color(0.16, 0.2, 0.13), 0.6), "paint2": p.call(Color(0.3, 0.16, 0.08), 0.6), "paper": p.call(Color(0.7, 0.66, 0.55), 0.9),
		"lamp": D18Shapes.material(Color(1.0, 0.8, 0.48), 0.5, 0.0, 3.2), "cold": D18Shapes.material(Color(0.7, 1.0, 0.9), 0.5, 0.0, 2.6), "night": D18Shapes.material(Color(0.05, 0.085, 0.19), 0.5, 0.0, 1.0),
	}


func _solid() -> void:
	ground.area = Rect2(-HALF.x, -HALF.y, HALF.x * 2 + PASSAGE, HALF.y * 2)
	# The right wall beside the arch, and everything outside the passage.
	var x0 := HALF.x
	var xm := x0 + PASSAGE / 2.0
	ground.add(xm, (-HALF.y + ARCH_Z - ARCH_HALF) / 2.0, PASSAGE / 2.0, (ARCH_Z - ARCH_HALF + HALF.y) / 2.0, 99.0, "wall")
	ground.add(xm, (HALF.y + ARCH_Z + ARCH_HALF) / 2.0, PASSAGE / 2.0, (HALF.y - ARCH_Z - ARCH_HALF) / 2.0, 99.0, "wall")
	for c: Vector2 in _columns():
		ground.add(c.x, c.y, 0.38, 0.38, 99.0, "column")
	for t: Array in THINGS:
		ground.solids.append(t)
	ground.make_grid()


## Where the gallery stands on the floor.
func _columns() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var x := HALF.x - DEEP
	var z := HALF.y - DEEP
	for i in 5:
		for s: float in [-1.0, 1.0]:
			out.append(Vector2(-12.4 + i * (x + 12.4) / 4.0, s * z))
	for zz: float in [-4.4, 0.0, 4.4]:
		out.append(Vector2(x, zz))
	return out


func _add(s: D18Shapes, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = s.mesh(_mats)
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


# --- walls, dome ------------------------------------------------------------------------------------------

func _shell() -> void:
	var s := D18Shapes.new()
	var x := HALF.x
	var z := HALF.y
	s.box("floor", Vector3(x * 2, 0.2, z * 2), Vector3(0, -0.1, 0))
	s.box("wall", Vector3(x * 2 + 0.6, HIGH, 0.3), Vector3(0, HIGH / 2, -z - 0.15))
	s.box("wall", Vector3(x * 2 + 0.6, HIGH, 0.3), Vector3(0, HIGH / 2, z + 0.15))
	# Right wall round the arch.
	var a := ARCH_Z - ARCH_HALF
	var b := ARCH_Z + ARCH_HALF
	s.box("wall", Vector3(0.4, HIGH, a + z), Vector3(x + 0.2, HIGH / 2, (a - z) / 2))
	s.box("wall", Vector3(0.4, HIGH, z - b), Vector3(x + 0.2, HIGH / 2, (b + z) / 2))
	s.box("wall", Vector3(0.4, HIGH - 3.9, ARCH_HALF * 2), Vector3(x + 0.2, 3.9 + (HIGH - 3.9) / 2, ARCH_Z))
	_arch(s, "wall", Vector3(x + 0.2, 2.5, ARCH_Z), ARCH_HALF, 0.4, 3.9)
	_arch_trim(s, "trim", Vector3(x - 0.03, 2.5, ARCH_Z), ARCH_HALF + 0.09, 2.5)
	# Mouldings along the walls, pictures, doors.
	for y: float in [HIGH - 0.35, HIGH - 0.12]:
		var out := 0.12 if y < HIGH - 0.2 else 0.3
		for sz: float in [-1.0, 1.0]:
			s.box("trim", Vector3(x * 2, 0.18, out), Vector3(0, y, sz * (z - out / 2)))
		for sx: float in [-1.0, 1.0]:
			s.box("trim", Vector3(out, 0.18, z * 2), Vector3(sx * (x - out / 2), y, 0))
	for i in 4:
		_picture(s, Vector3(-9.3 + i * 5.6, 2.35, -z + 0.03), 0.0, i)
		_picture(s, Vector3(-6.5 + i * 5.2, GALLERY + 1.9, -z + 0.03), 0.0, i + 1)
		_picture(s, Vector3(-9.3 + i * 5.6, 2.35, z - 0.03), PI, i + 2)
	_picture(s, Vector3(x - 0.03, 2.3, -3.6), -PI / 2, 1)
	_picture(s, Vector3(x - 0.03, 2.3, 8.6), -PI / 2, 2)
	for d: Array in [[Vector3(-3.7, 0, -z), 0.0], [Vector3(4.0, 0, z), PI], [Vector3(7.5, GALLERY, -z), 0.0]]:
		_door(s, d[0], d[1])
	_add(s)


## The part of a wall over a round arch: `at` = middle of the round part, thick along x.
func _arch(s: D18Shapes, mat: String, at: Vector3, r: float, thick: float, top: float) -> void:
	var n := 14
	for i in n:
		var z0 := -r + 2.0 * r * i / n
		var zc := z0 + r / n
		var y := at.y + sqrt(maxf(r * r - zc * zc, 0.0))
		s.box(mat, Vector3(thick, top - y, 2.0 * r / n + 0.002), Vector3(at.x, (top + y) / 2, at.z + zc))


func _arch_trim(s: D18Shapes, mat: String, at: Vector3, r: float, post: float) -> void:
	for i in 14:
		var a := PI * (i + 0.5) / 14.0
		s.box(mat, Vector3(0.16, 0.2, PI * r / 14.0 + 0.03), at + Vector3(0, sin(a) * r, cos(a) * r), Basis(Vector3.RIGHT, PI / 2 - a))
	for q: float in [-1.0, 1.0]:
		s.box(mat, Vector3(0.16, post, 0.2), Vector3(at.x, at.y - post / 2, at.z + q * r))
	s.box("brass", Vector3(0.2, 0.34, 0.2), at + Vector3(0, r + 0.06, 0))


func _picture(s: D18Shapes, at: Vector3, turn: float, i: int) -> void:
	var b := Basis(Vector3.UP, turn)
	var w := 1.0 + 0.35 * (i % 3)
	var h := 1.25 - 0.2 * (i % 2)
	s.box("brass", Vector3(w + 0.16, h + 0.16, 0.05), at, b)
	s.box("paint" if i % 2 else "paint2", Vector3(w, h, 0.07), at, b)
	s.box("paint2" if i % 2 else "paper", Vector3(w * 0.36, h * 0.3, 0.075), at + b * Vector3(w * (0.12 if i % 2 else -0.14), -h * 0.12, 0), b)


func _door(s: D18Shapes, at: Vector3, turn: float) -> void:
	var b := Basis(Vector3.UP, turn)
	s.box("trim", Vector3(1.9, 2.75, 0.12), at + b * Vector3(0, 1.375, 0.03), b)
	for q: float in [-0.41, 0.41]:
		s.box("wood", Vector3(0.8, 2.5, 0.12), at + b * Vector3(q, 1.25, 0.07), b)
		for y: float in [0.65, 1.75]:
			s.box("wood2", Vector3(0.52, 0.8, 0.14), at + b * Vector3(q, y, 0.07), b)
		s.box("brass", Vector3(0.05, 0.2, 0.06), at + b * Vector3(signf(q) * 0.1, 1.15, 0.16), b)


func _dome() -> void:
	var s := D18Shapes.new()
	# The flat ceiling round the round hole: from the circle out to the walls.
	var rows: Array = []
	var n := 48
	for i in n + 1:
		var a := TAU * i / n
		var d := Vector2(cos(a), sin(a))
		var far := minf(HALF.x / maxf(absf(d.x), 0.001), HALF.y / maxf(absf(d.y), 0.001))
		rows.append(PackedVector3Array([Vector3(d.x * DOME, HIGH, d.y * DOME), Vector3(d.x * far, HIGH, d.y * far)]))
	s.grid(rows, func(_r: int, _c: int) -> String: return "ceiling")
	var bowl: Array = []
	for i in n + 1:
		var a := TAU * i / n
		var line := PackedVector3Array()
		for k in 9:
			var b := PI / 2 * k / 8.0
			line.append(Vector3(cos(a) * cos(b) * DOME, HIGH + 0.5 + sin(b) * 3.4, sin(a) * cos(b) * DOME))
		bowl.append(line)
	s.grid(bowl, func(_r: int, c: int) -> String: return "gold" if c in [0, 4] else "ceiling")
	for i in n:  # the ring under it, and its ribs
		var a := TAU * (i + 0.5) / n
		var b := Basis(Vector3.UP, -a)
		s.box("trim", Vector3(0.35, 0.6, TAU * DOME / n + 0.05), Vector3(cos(a) * DOME, HIGH + 0.2, sin(a) * DOME), b)
		s.box("brass", Vector3(0.42, 0.07, TAU * DOME / n + 0.06), Vector3(cos(a) * DOME, HIGH - 0.08, sin(a) * DOME), b)
	var both := D18Shapes.material(Color(0.42, 0.35, 0.24), 0.9)
	both.cull_mode = BaseMaterial3D.CULL_DISABLED
	var gold := D18Shapes.material(Color(0.5, 0.32, 0.12), 0.5, 0.3)
	gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats["ceiling"] = both
	_mats["gold"] = gold
	_add(s)
	# The chandelier.
	var c := D18Shapes.new()
	c.cyl("iron", 0.025, 4.6, Vector3(0, HIGH + 1.6, 0), "y", 6)
	c.cyl("brass", 0.1, 0.9, Vector3(0, HIGH - 0.8, 0), "y", 10, 0.05)
	c.ball("brass", 0.2, Vector3(0, HIGH - 1.25, 0), 10)
	for ring: Array in [[1.35, HIGH - 1.05, 12], [0.8, HIGH - 0.5, 8]]:
		var r: float = ring[0]
		var m: int = ring[2]
		for i in m:
			var a := TAU * i / m
			var dir := Vector3(cos(a), 0, sin(a))
			c.box("brass", Vector3(r, 0.035, 0.035), dir * r / 2 + Vector3.UP * float(ring[1]), Basis(Vector3.UP, -a))
			c.box("brass", Vector3(0.05, 0.06, TAU * r / m + 0.03), Vector3(cos(a + PI / m) * r, ring[1], sin(a + PI / m) * r), Basis(Vector3.UP, -a - PI / m))
			c.cyl("paper", 0.028, 0.16, dir * r + Vector3.UP * (float(ring[1]) + 0.1), "y", 6)
			c.ball("lamp", 0.05, dir * r + Vector3.UP * (float(ring[1]) + 0.22), 6)
	_add(c, false)


# --- the gallery ---------------------------------------------------------------------------------------------

func _gallery() -> void:
	var s := D18Shapes.new()
	var x := HALF.x
	var z := HALF.y
	var y := GALLERY - 0.17
	for q: float in [-1.0, 1.0]:
		s.box("floor2", Vector3(x * 2 - 1.8, 0.34, DEEP), Vector3(0.9, y, q * (z - DEEP / 2)))
	s.box("floor2", Vector3(DEEP, 0.34, (z - DEEP) * 2), Vector3(x - DEEP / 2, y, 0))
	_mats["floor2"] = _stone({"tile_size": 0.7, "plaster": Color(0.3, 0.2, 0.11)})
	var ends: Array = [[Vector3(-x + 1.8, 0, -z + DEEP), Vector3(x - DEEP, 0, -z + DEEP)], [Vector3(-x + 1.8, 0, z - DEEP), Vector3(x - DEEP, 0, z - DEEP)], [Vector3(x - DEEP, 0, -z + DEEP), Vector3(x - DEEP, 0, z - DEEP)], [Vector3(-x + 1.8, 0, -z), Vector3(-x + 1.8, 0, -z + DEEP)], [Vector3(-x + 1.8, 0, z - DEEP), Vector3(-x + 1.8, 0, z)]]
	for e: Array in ends:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var long := a.distance_to(b)
		var mid := (a + b) / 2
		var turn := Basis(Vector3.UP, atan2(-(b - a).z, (b - a).x))
		s.box("trim", Vector3(long, 0.42, 0.22), mid + Vector3.UP * (GALLERY - 0.19), turn)
		s.box("brass", Vector3(long, 0.05, 0.26), mid + Vector3.UP * (GALLERY + 0.03), turn)
		s.box("wood", Vector3(long + 0.1, 0.08, 0.13), mid + Vector3.UP * (GALLERY + 1.03), turn)
		s.box("iron", Vector3(long, 0.03, 0.03), mid + Vector3.UP * (GALLERY + 0.16), turn)
		s.box("iron", Vector3(long, 0.03, 0.03), mid + Vector3.UP * (GALLERY + 0.86), turn)
		var n := int(long / 0.3)
		for i in n + 1:  # iron bars, every third with a diamond
			var p := a.lerp(b, i / float(n))
			s.box("iron", Vector3(0.022, 0.85, 0.022), p + Vector3.UP * (GALLERY + 0.55), turn)
			if i % 3 == 1:
				s.box("iron", Vector3(0.2, 0.2, 0.018), p + Vector3.UP * (GALLERY + 0.52), turn * Basis(Vector3.BACK, PI / 4))
	for c: Vector2 in _columns():
		_column(s, Vector3(c.x, 0, c.y), GALLERY - 0.38)
		_column(s, Vector3(c.x, GALLERY, c.y), HIGH - GALLERY, 0.72)
	_add(s)


func _column(s: D18Shapes, at: Vector3, h: float, k := 1.0) -> void:
	s.box("marble", Vector3(0.76, 0.24, 0.76) * Vector3(k, 1, k), at + Vector3.UP * 0.12)
	s.cyl("marble", 0.33 * k, 0.12, at + Vector3.UP * 0.3, "y", 16, 0.27 * k)
	s.cyl("wood", 0.25 * k, h - 0.9, at + Vector3.UP * (h / 2 - 0.05), "y", 16, 0.215 * k)
	s.cyl("brass", 0.262 * k, 0.07, at + Vector3.UP * 0.62, "y", 16)
	s.cyl("brass", 0.25 * k, 0.07, at + Vector3.UP * (h - 0.62), "y", 16)
	s.cyl("trim", 0.22 * k, 0.3, at + Vector3.UP * (h - 0.4), "y", 16, 0.36 * k)
	s.box("trim", Vector3(0.8 * k, 0.26, 0.8 * k), at + Vector3.UP * (h - 0.13))


# --- the windows ------------------------------------------------------------------------------------------------

func _windows() -> void:
	var s := D18Shapes.new()
	var x := -HALF.x - 0.15
	var from := -HALF.y
	for i in WINDOWS.size() + 1:  # the wall between them
		var to: float = WINDOWS[i] - WIN_HALF if i < WINDOWS.size() else HALF.y
		s.box("wall", Vector3(0.3, HIGH, to - from), Vector3(x, HIGH / 2, (from + to) / 2))
		if i < WINDOWS.size():
			from = WINDOWS[i] + WIN_HALF
	var top := WIN_TOP + WIN_HALF
	for z: float in WINDOWS:
		s.box("wall", Vector3(0.3, WIN_LOW, WIN_HALF * 2), Vector3(x, WIN_LOW / 2, z))
		s.box("wall", Vector3(0.3, HIGH - top, WIN_HALF * 2), Vector3(x, (HIGH + top) / 2, z))
		_arch(s, "wall", Vector3(x, WIN_TOP, z), WIN_HALF, 0.3, top + 0.01)
		_arch_trim(s, "trim", Vector3(-HALF.x + 0.03, WIN_TOP, z), WIN_HALF + 0.09, WIN_TOP - WIN_LOW)
		s.box("trim", Vector3(0.4, 0.12, WIN_HALF * 2 + 0.5), Vector3(-HALF.x + 0.08, WIN_LOW - 0.04, z))
		for q: float in [-0.38, 0.38]:  # the bars
			s.box("iron", Vector3(0.07, WIN_TOP - WIN_LOW + 1.05, 0.06), Vector3(x, (WIN_TOP + WIN_LOW + 1.05) / 2, z + q))
		for k in 5:
			s.box("iron", Vector3(0.07, 0.055, WIN_HALF * 2), Vector3(x, WIN_LOW + 0.05 + k * 1.02, z))
	_add(s)
	var n := D18Shapes.new()  # the night behind
	n.box("night", Vector3(0.05, 12, 34), Vector3(-HALF.x - 5.0, 5, 0))
	for i in 9:
		n.cyl("iron", 0.16, 7.0 + i % 3, Vector3(-HALF.x - 4.2 + 0.3 * (i % 2), 2.0, -13.0 + i * 3.3), "y", 6, 0.08)
	_add(n, false)


# --- the passage behind the arch ------------------------------------------------------------------------------------

func _passage() -> void:
	var s := D18Shapes.new()
	var xm := HALF.x + PASSAGE / 2.0
	s.box("cool", Vector3(PASSAGE, 0.2, ARCH_HALF * 2 + 0.6), Vector3(xm, -0.1, ARCH_Z))
	for q: float in [-1.0, 1.0]:
		s.box("cool", Vector3(PASSAGE - 0.4, 3.9, 0.3), Vector3(xm + 0.2, 1.95, ARCH_Z + q * (ARCH_HALF + 0.15)))
	s.box("cool", Vector3(0.3, 3.9, ARCH_HALF * 2 + 0.6), Vector3(HALF.x + PASSAGE + 0.15, 1.95, ARCH_Z))
	s.box("wall", Vector3(PASSAGE, 0.2, ARCH_HALF * 2 + 0.6), Vector3(xm, 4.0, ARCH_Z))
	_door(s, Vector3(HALF.x + PASSAGE, 0, ARCH_Z), -PI / 2)
	s.cyl("iron", 0.012, 0.55, Vector3(19.5, 3.65, ARCH_Z), "y", 5)
	s.cyl("iron", 0.24, 0.16, Vector3(19.5, 3.36, ARCH_Z), "y", 14, 0.06)
	s.ball("cold", 0.075, Vector3(19.5, 3.26, ARCH_Z), 8)
	_add(s)


# --- furniture ------------------------------------------------------------------------------------------------------

func _thing(t: Array) -> void:
	var s := D18Shapes.new()
	var at := Vector3(t[0], 0, t[1])
	var hw: float = t[2]
	var hd: float = t[3]
	var h: float = t[4]
	match t[5]:
		"crates", "tall":
			var n := maxi(int(roundf(maxf(hw, hd) / 0.62)), 1)
			var side := maxf(hw, hd) * 2 / n
			var layers := 2 if t[5] == "tall" else 1
			for i in n:
				for l in layers:
					var hh := h / layers - 0.05 * (i % 2)
					var size := Vector3(side - 0.06, hh, hd * 2) if hw >= hd else Vector3(hw * 2, hh, side - 0.06)
					if l == 1:
						size *= Vector3(0.82, 0.92, 0.82)
					var o := (i - (n - 1) / 2.0) * side
					var p := at + (Vector3(o, 0, 0) if hw >= hd else Vector3(0, 0, o)) + Vector3.UP * (h / layers * l + size.y / 2)
					var b := Basis(Vector3.UP, 0.16 * l)
					s.box("crate", size - Vector3(0.06, 0.06, 0.06), p, b)
					for y: float in [-1.0, 1.0]:
						s.box("crate2", Vector3(size.x, 0.1, size.z), p + Vector3.UP * y * (size.y / 2 - 0.05), b)
						for q: float in [-1.0, 1.0]:
							s.box("crate2", Vector3(0.1, size.y - 0.02, 0.1), p + b * Vector3(y * (size.x / 2 - 0.05), 0, q * (size.z / 2 - 0.05)), b)
		"tub":
			s.box("marble", Vector3(hw * 1.7, h - 0.2, hd * 1.7), at + Vector3.UP * (h - 0.2) / 2)
			s.box("marble", Vector3(hw * 2, 0.16, hd * 2), at + Vector3.UP * (h - 0.12))
			s.box("marble", Vector3(hw * 1.9, 0.14, hd * 1.9), at + Vector3.UP * 0.07)
			s.box("earth", Vector3(hw * 1.7, 0.05, hd * 1.7), at + Vector3.UP * (h - 0.03))
			for i in 22:  # long leaves
				var a := i * 2.399
				var lean := 0.35 + 0.75 * fmod(i * 0.37, 1.0)
				var long := 0.75 + 0.5 * fmod(i * 0.61, 1.0)
				var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean)
				s.box("leaf", Vector3(0.1, long, 0.012), at + Vector3.UP * h + b * Vector3(0, long / 2, 0), b)
				var tip := at + Vector3.UP * h + b * Vector3(0, long, 0)
				var b2 := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean + 0.7)
				s.box("leaf", Vector3(0.075, long * 0.6, 0.012), tip + b2 * Vector3(0, long * 0.28, 0), b2)
		"sofa":
			s.box("wood", Vector3(hw * 2, 0.14, hd * 1.9), at + Vector3.UP * 0.25)
			s.box("red", Vector3(hw * 1.9, 0.2, hd * 1.7), at + Vector3.UP * 0.4)
			s.box("red", Vector3(hw * 1.9, h - 0.5, 0.2), at + Vector3(0, 0.45 + (h - 0.5) / 2, hd - 0.14))
			s.box("wood", Vector3(hw * 2, 0.07, 0.26), at + Vector3(0, h - 0.03, hd - 0.14))
			for q: float in [-1.0, 1.0]:
				s.box("wood", Vector3(0.14, 0.62, hd * 1.8), at + Vector3(q * (hw - 0.07), 0.36, 0))
		"desk":
			s.box("wood", Vector3(hw * 2, 0.07, hd * 2), at + Vector3.UP * (h - 0.035))
			for q: float in [-1.0, 1.0]:
				s.box("wood2", Vector3(0.6, h - 0.07, hd * 1.8), at + Vector3(q * (hw - 0.34), (h - 0.07) / 2, 0))
			s.box("paper", Vector3(0.3, 0.015, 0.4), at + Vector3(0.15, h + 0.008, 0.1), Basis(Vector3.UP, 0.3))
			s.cyl("brass", 0.012, 0.4, at + Vector3(-0.75, h + 0.2, -0.1), "y", 6)
			s.cyl("paint", 0.15, 0.13, at + Vector3(-0.75, h + 0.42, -0.1), "y", 12, 0.08)
			s.box("brass", Vector3(0.18, 0.02, 0.18), at + Vector3(-0.75, h + 0.01, -0.1))
	_add(s)


# --- light -----------------------------------------------------------------------------------------------------------

func _lights() -> void:
	var low := D19Detail.low()
	for i in POOLS.size():
		var p: Array = POOLS[i]
		var l := SpotLight3D.new()
		l.position = Vector3(p[0], p[3] - (0.0 if i else 1.3), p[1])
		l.rotation_degrees.x = -90
		l.spot_angle = rad_to_deg(atan(p[2] / l.position.y))
		l.spot_range = l.position.y * 1.7 + 1.0
		l.spot_attenuation = 0.6
		l.spot_angle_attenuation = _f("edge")
		if bool(Config.value("d37_light", "enabled")) and bool(Config.value("d37_light", "palace")):      # soft, no hard circle (light_at as before)
			var wide: float = p[2] * float(Config.value("d37_light", "hall_wide"))
			l.spot_angle = rad_to_deg(atan(wide / l.position.y))
			l.spot_range = Vector2(l.position.y, wide).length() * float(Config.value("d37_light", "range"))
			l.spot_angle_attenuation = float(Config.value("d37_light", "edge"))
		l.light_color = Color(0.72, 1.0, 0.9) if i == 2 else Color(1.0, 0.78, 0.46)
		l.light_energy = _f("lamp") * (1.0 if i == 0 else 0.55)
		l.shadow_enabled = i == 0 or not low and i == 1
		l.shadow_blur = 0.6
		add_child(l)
		lamps.append(l)
		_shaft(l.position, Vector3(p[0], 0, p[1]), 0.12 if i else 0.9, p[2], l.light_color, _f("haze") * (1.0 if i == 0 else 1.6))
	# Weak light without a shadow: what the bright floor throws back to the dome and the gallery.
	var bounce := OmniLight3D.new()
	bounce.position = Vector3(0, 2.2, 0)
	bounce.omni_range = 13.0
	bounce.light_color = Color(1.0, 0.72, 0.42)
	bounce.light_energy = _f("bounce")
	bounce.light_specular = 0.0
	add_child(bounce)
	var desk := OmniLight3D.new()
	desk.position = Vector3(11.85, 1.25, -10.2)
	desk.omni_range = 3.2
	desk.light_color = Color(1.0, 0.62, 0.3)
	desk.light_energy = 0.9
	add_child(desk)
	for c: Array in SCONCES:
		_sconce(c[0], c[1])
	rim = DirectionalLight3D.new()
	rim.light_color = Color(0.62, 0.72, 1.0)
	rim.light_energy = _f("rim")
	rim.light_cull_mask = 2
	rim.shadow_enabled = false
	add_child(rim)
	# The moon.
	var moon_color := Color(0.36, 0.52, 1.0)
	if low:
		for z: float in WINDOWS:
			var s := SpotLight3D.new()
			s.position = Vector3(-HALF.x + 0.3, 4.6, z)
			add_child(s)
			s.basis = Basis.looking_at(MOON.normalized())
			s.spot_angle = 17.0
			s.spot_range = 12.0
			s.spot_attenuation = 0.3
			s.spot_angle_attenuation = _f("edge")
			s.light_color = moon_color
			s.light_energy = _f("moon") * 1.6
	else:
		var m := DirectionalLight3D.new()
		add_child(m)
		m.basis = Basis.looking_at(MOON.normalized())
		m.light_color = moon_color
		m.light_energy = _f("moon")
		m.shadow_enabled = true
		m.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		m.directional_shadow_max_distance = 45.0
		m.shadow_blur = 0.4
		var roof := MeshInstance3D.new()  # nothing of the moon through the roof
		var b := BoxMesh.new()
		b.size = Vector3(HALF.x * 2 + PASSAGE + 2, 0.3, HALF.y * 2 + 2)
		roof.mesh = b
		roof.position = Vector3(PASSAGE / 2, HIGH + 4.6, 0)
		roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(roof)
		var side := roof.duplicate() as MeshInstance3D
		var b2 := BoxMesh.new()
		b2.size = Vector3(0.3, 5.0, HALF.y * 2 + 2)
		side.mesh = b2
		side.position = Vector3(-HALF.x - 0.2, HIGH + 2.4, 0)
		add_child(side)
	for z: float in WINDOWS:
		_window_shaft(z, moon_color)


## Everything of `who` is also lit by `rim`.
func shape_light(who: Node) -> void:
	for n: Node in who.find_children("*", "GeometryInstance3D", true, false):
		if (n as GeometryInstance3D).layers != 0:  # (0 = the body hidden under the suit: D19Clothes.hide_body)
			(n as GeometryInstance3D).layers |= 2


## A brass arm with a glass; the wall round it is warm.
func _sconce(at: Vector3, way: Vector3) -> void:
	var s := D18Shapes.new()
	s.box("brass", Vector3(0.12, 0.34, 0.12), at + way * 0.02)
	s.box("brass", Vector3(0.04, 0.04, 0.04) + Vector3(absf(way.x), 0, absf(way.z)) * 0.2, at + way * 0.12)
	s.cyl("lamp", 0.05, 0.2, at + way * 0.24 + Vector3.UP * 0.12, "y", 10, 0.075)
	_add(s, false)
	var l := OmniLight3D.new()
	l.position = at + way * 0.55 + Vector3.UP * 0.15
	l.omni_range = 4.2
	l.omni_attenuation = 1.3
	l.light_color = Color(1.0, 0.58, 0.26)
	l.light_energy = _f("sconce")
	l.light_specular = 0.2
	add_child(l)


## Haze under a lamp: an open cone that is only a little light added.
func _shaft(from: Vector3, to: Vector3, r0: float, r1: float, color: Color, strength: float) -> void:
	if not D18StreetLights.cones():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 32
	for i in n:
		var pts: Array = []
		for k in 2:
			var a := TAU * (i + k) / n
			var d := Vector3(cos(a), 0, sin(a))
			pts.append([from + d * r0, d, 1.0])
			pts.append([to + d * r1 * 0.97, d, 0.12])
		for j: int in [0, 1, 2, 2, 1, 3]:
			st.set_color(Color(1, 1, 1, pts[j][2]))
			st.set_normal(pts[j][1])
			st.add_vertex(pts[j][0])
	_haze(st.commit(), color, strength, 1.8)


func _window_shaft(z: float, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var way := MOON / -MOON.y
	for q: float in [-0.8, -0.4, 0.0, 0.4, 0.8]:  # thin sheets one behind the other
		var a := Vector3(-HALF.x, WIN_LOW, z + q * WIN_HALF)
		var b := Vector3(-HALF.x, WIN_TOP + 0.8, z + q * WIN_HALF)
		var pts := [[a, 0.9], [b, 0.9], [a + way * a.y, 0.05], [b + way * b.y, 0.05]]
		for j: int in [0, 1, 2, 2, 1, 3]:
			st.set_color(Color(1, 1, 1, pts[j][1]))
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(pts[j][0])
	_haze(st.commit(), color, _f("haze") * 0.55, 0.7)


func _haze(mesh: Mesh, color: Color, strength: float, soft: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/d22_shaft.gdshader")
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("strength", strength)
	mat.set_shader_parameter("soft", soft)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## 1 = `p` is in a pool of light, 0 = in the dark (a narrow edge between).
func light_at(p: Vector3) -> float:
	var k := 0.0
	for q: Array in POOLS:
		k = maxf(k, 1.0 - smoothstep(q[2] - 0.25, q[2] + 0.15, Vector2(p.x - q[0], p.z - q[1]).length()))
	var up := 0.8  # his chest: back along the moonlight to the window
	var y := up + (p.x + HALF.x) * -MOON.y / MOON.x
	if y > WIN_LOW and y < WIN_TOP + 0.7:
		var z := p.z - (y - up) * MOON.z / -MOON.y
		for w: float in WINDOWS:
			if absf(z - w) < WIN_HALF:
				k = maxf(k, 0.75)
	for c: Array in SCONCES:
		if c[0].y < GALLERY:
			k = maxf(k, 0.8 * (1.0 - smoothstep(1.5, 2.0, Vector2(p.x - c[0].x, p.z - c[0].z).length())))
	return k


func air() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.008, 0.012, 0.025)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.46, 0.54, 0.76)
	e.ambient_light_energy = _f("dark") * _f("brightness")
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = _f("brightness")
	if not D19Detail.low():
		e.glow_enabled = true
		e.glow_intensity = 0.6
		e.glow_bloom = 0.04
	D39Grade.look(e, "hall")
	return e
