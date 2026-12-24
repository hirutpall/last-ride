class_name D23Place
extends Node3D
## Draft 23, event 1: the first building blocks of the inside of the interrogation building, made for the camera
## of D23Jailer. He always runs ahead (-Z); the upper floor is y 0, the floor of the hall and of the flood room LOW.
## Rooms: "a" corridor, "b" store and missing floor, "c" broken gallery and second gate, "hall", "room" (the flood),
## "out" (the night outside the window). Things that move: gate, chandelier, door, lid, water, chain.
## (D23Jailer moves this whole event 440 m under the palace, a multiple of the 4.4 m of the wall painting.)

const LOW := -4.4
const HOLE := [-44.0, -55.4]        # corridor without a floor: wall run, right wall, left wall
const CROUCH := [-31.0, -30.2]      # the low crate he hurdles
const BREAK := [-64.8, -71.3]       # the broken gallery: jump
const GATE := [-16.0, -88.0]
const RAIL := -101.0
const HOOK := Vector3(0, 7.2, -108)
const ROPE := 5.8                   # from the hook to the ring of the chandelier
const BEAM := 2.2                   # the top of the roof beam
const BEAM_Z := [-117.0, -135.0]
const DOOR_Z := -137.0
const WINDOW_Z := -152.0
const CRACK := Vector3(0, 0, -146)
const PILLAR := Vector3(-1.05, 0, -151.55)

var rooms := {}
var _mats := {}
var _s: D18Shapes
var _gates: Array[Node3D] = []
var _light_node: Node3D   # the chandelier
var _door: Node3D
var _lid: Node3D
var _column: MeshInstance3D
var _outflow: MeshInstance3D
var _sheet: MeshInstance3D
var _rope: Node3D         # the chandelier hangs on it
var _crater: Node3D
var _links: MultiMesh
var _alarm: OmniLight3D
var spray: CPUParticles3D
var sparks: CPUParticles3D
var dust: CPUParticles3D
var _keys: Node3D
static var _soft: GradientTexture2D


static func _f(key: String) -> float:
	return float(Config.value("d23_place", key))


static func _stone(d: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d22_palace.gdshader")
	for k: String in d:
		m.set_shader_parameter(k, d[k])
	return m


func build() -> void:
	_paint()
	_room_a()
	_room_b()
	_room_c()
	_hall()
	_flood_room()
	_outside()
	await get_tree().process_frame
	_make_gates()
	_make_chandelier()
	_make_door()
	_make_water()
	_make_chain()
	_make_dust()
	rest()


func _paint() -> void:
	var p := func(c: Color, r: float, me := 0.0) -> StandardMaterial3D: return D18Shapes.material(c, r, me)
	_mats = {
		"wall": _stone({"papered": 0.0, "plaster": Color(0.23, 0.225, 0.2), "band": Color(0.05, 0.055, 0.065), "tile_b": Color(0.12, 0.07, 0.055), "dado": 1.0, "tile_a": Color(0.24, 0.225, 0.19)}),
		"rich": _stone({"papered": 0.85, "plaster": Color(0.28, 0.24, 0.185), "band": Color(0.05, 0.055, 0.07), "tile_a": Color(0.27, 0.25, 0.2), "tile_b": Color(0.12, 0.06, 0.045), "dado": 1.25}),
		"floor": _stone({"tile_a": Color(0.25, 0.235, 0.205), "tile_b": Color(0.1, 0.06, 0.05), "tile_size": 0.8}),
		"marble": _stone({"tile_a": Color(0.34, 0.31, 0.26), "tile_b": Color(0.06, 0.07, 0.09), "tile_size": 1.1, "star": 5.0, "star_at": Vector2(0, -108)}),
		"stone": p.call(Color(0.25, 0.24, 0.215), 0.75), "wood": p.call(Color(0.2, 0.095, 0.05), 0.55), "crate": p.call(Color(0.22, 0.165, 0.105), 0.9),
		"iron": p.call(Color(0.07, 0.07, 0.08), 0.45, 0.4), "rust": p.call(Color(0.13, 0.075, 0.05), 0.8), "gold": p.call(Color(0.42, 0.33, 0.17), 0.35, 0.6),
		"black": D18Shapes.material(Color(0.004, 0.005, 0.008), 1.0), "glass": p.call(Color(0.3, 0.42, 0.5), 0.1, 0.3),
		"lamp": D18Shapes.material(Color(1.0, 0.76, 0.42), 0.5, 0.0, 3.0), "red": D18Shapes.material(Color(1.0, 0.1, 0.06), 0.5, 0.0, 4.0),
		"key": D18Shapes.material(Color(1.0, 0.74, 0.25), 0.3, 0.4, 0.5), "lit": D18Shapes.material(Color(1.0, 0.7, 0.36), 0.5, 0.0, 0.9), "moon": D18Shapes.material(Color(0.8, 0.88, 1.0), 0.5, 0.0, 2.4), "night": D18Shapes.material(Color(0.035, 0.045, 0.075), 0.9),
	}


func show_rooms(which: Array) -> void:
	for k: String in rooms:
		(rooms[k] as Node3D).visible = which.has(k)


# --- rooms ----------------------------------------------------------------------------------------------------------------

func _b(mat: String, a: Vector3, z: Vector3) -> void:
	_s.box(mat, (z - a).abs(), (a + z) / 2.0)


func _open() -> void:
	_s = D18Shapes.new()


func _close(named: String) -> Node3D:
	var n := Node3D.new()
	n.name = named
	var m := MeshInstance3D.new()
	m.mesh = _s.mesh(_mats)
	n.add_child(m)
	add_child(n)
	rooms[named] = n
	return n


func _lamp(n: Node3D, at: Vector3, reach: float, power: float, c := Color(1.0, 0.72, 0.4), ball := true) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = at
	o.omni_range = reach
	o.omni_attenuation = 1.1
	o.light_color = c
	o.light_energy = power * _f("light")
	o.shadow_enabled = false
	n.add_child(o)
	if ball:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.09
		s.height = 0.18
		s.radial_segments = 10
		s.rings = 5
		m.mesh = s
		m.material_override = D18Shapes.material(c, 0.5, 0.0, 4.0)
		m.position = at
		n.add_child(m)
	return o


## Walls, floor and ceiling of a straight corridor from z0 to z1 (z1 further ahead).
func _corridor(w: float, z0: float, z1: float, h := 3.2, wall := "wall") -> void:
	_b("floor", Vector3(-w, -0.3, z1), Vector3(w, 0, z0))
	_b("stone", Vector3(-w, h, z1), Vector3(w, h + 0.2, z0))
	for q: float in [-1.0, 1.0]:
		_b(wall, Vector3(q * w, -0.3, z1), Vector3(q * (w + 0.3), h, z0))
		_b("wood", Vector3(q * (w - 0.04), 0, z1), Vector3(q * w, 0.16, z0))
		_b("wood", Vector3(q * (w - 0.06), h - 0.14, z1), Vector3(q * w, h, z0))


## A wall across, with an opening of the width 2 * `o` and the height `top`.
func _across(w: float, z: float, o: float, top: float, h := 3.2, y0 := 0.0, wall := "wall") -> void:
	for q: float in [-1.0, 1.0]:
		_b(wall, Vector3(q * o, y0, z - 0.15), Vector3(q * w, h, z + 0.15))
		_b("wood", Vector3(q * o, y0, z - 0.2), Vector3(q * (o + 0.12), top + 0.12, z + 0.2))
	_b(wall, Vector3(-o, top, z - 0.15), Vector3(o, h, z + 0.15))
	_b("wood", Vector3(-o - 0.12, top, z - 0.2), Vector3(o + 0.12, top + 0.12, z + 0.2))


func _room_a() -> void:
	_open()
	_corridor(1.6, 3.0, -27.0)
	_b("iron", Vector3(-0.95, 0, 2.7), Vector3(0.95, 2.4, 2.8))
	_b("wall", Vector3(-1.6, 0, 2.8), Vector3(1.6, 3.2, 3.0))
	_across(1.6, -27.0, 1.1, 2.6)
	for i in 5:  # cell doors on both sides
		for q: float in [-1.0, 1.0]:
			var z := -2.6 - i * 5.0 - (1.2 if q > 0 else 0.0)
			_b("rust", Vector3(q * 1.6, 0, z - 0.6), Vector3(q * 1.52, 2.2, z + 0.6))
			_b("iron", Vector3(q * 1.6, 1.5, z - 0.25), Vector3(q * 1.49, 1.85, z + 0.25))
			for y: float in [0.35, 1.15]:
				_b("iron", Vector3(q * 1.6, y, z - 0.62), Vector3(q * 1.5, y + 0.08, z + 0.62))
	_b("iron", Vector3(-1.2, 3.0, -26.8), Vector3(-1.08, 3.12, 2.6))
	_b("rust", Vector3(-1.42, 2.96, -26.8), Vector3(-1.32, 3.06, 2.6))
	var n := _close("a")
	_lamp(n, Vector3(0, 2.95, -0.8), 7.0, 1.3)
	_lamp(n, Vector3(0, 2.95, -9.0), 7.5, 1.5)
	_lamp(n, Vector3(0, 2.95, -17.5), 7.0, 1.1, Color(1.0, 0.45, 0.25))
	_lamp(n, Vector3(0, 2.7, -25.2), 5.5, 1.0, Color(1.0, 0.2, 0.12))


func _room_b() -> void:
	_open()
	_corridor(3.2, -27.0, -41.0)
	_across(3.2, -41.0, 1.1, 2.6)
	_across(3.2, -27.2, 1.1, 2.6)
	_b("wood", Vector3(-0.6, 0.78, -34.55), Vector3(2.4, 0.88, -33.45))  # the table he goes over
	for x: float in [-0.5, 2.2]:
		for z: float in [-34.45, -33.65]:
			_b("wood", Vector3(x, 0, z), Vector3(x + 0.1, 0.8, z + 0.1))
	_b("crate", Vector3(1.5, 0.88, -34.3), Vector3(1.9, 1.16, -33.9))
	_b("crate", Vector3(-0.7, 0, CROUCH[0]), Vector3(1.5, 0.5, CROUCH[1]))
	for x: float in [-0.55, 0.4, 1.35]:
		_b("wood", Vector3(x - 0.06, 0, CROUCH[0] - 0.02), Vector3(x + 0.06, 0.53, CROUCH[1] + 0.02))
	for c: Array in [[2.3, -29.5, 0.9], [2.4, -30.6, 0.7], [-2.7, -37.5, 0.9], [2.5, -38.2, 1.1], [-2.7, -29.0, 0.7]]:
		_b("crate", Vector3(c[0] - c[2] / 2, 0, c[1] - c[2] / 2), Vector3(c[0] + c[2] / 2, c[2], c[1] + c[2] / 2))
	# The corridor whose floor has fallen in.
	for z: Array in [[-41.0, HOLE[0]], [HOLE[1], -58.0]]:
		_b("floor", Vector3(-1.4, -0.3, z[1]), Vector3(1.4, 0, z[0]))
	_b("stone", Vector3(-1.4, 3.2, -58.0), Vector3(1.4, 3.4, -41.0))
	for q: float in [-1.0, 1.0]:
		_b("wall", Vector3(q * 1.4, LOW, -58.0), Vector3(q * 1.7, 3.2, -41.0))
		_b("wood", Vector3(q * 1.34, 3.06, -58.0), Vector3(q * 1.4, 3.2, -41.0))
	for k in 9:  # splintered boards at both edges, a few still hang there
		var x := -1.3 + k * 0.31
		_s.box("wood", Vector3(0.2, 0.05, 0.5 + 0.13 * (k * 7 % 4)), Vector3(x, -0.12, HOLE[0] - 0.15), Basis(Vector3.RIGHT, 0.25 + 0.1 * (k % 3)))
		_s.box("wood", Vector3(0.2, 0.05, 0.4 + 0.15 * (k * 5 % 4)), Vector3(x, -0.12, HOLE[1] + 0.12), Basis(Vector3.RIGHT, -0.25 - 0.1 * (k % 3)))
	_b("black", Vector3(-1.4, LOW - 0.2, HOLE[1] - 0.5), Vector3(1.4, LOW, HOLE[0] + 0.5))
	for z: float in [HOLE[0] + 0.05, HOLE[1] - 0.05]:
		_b("black", Vector3(-1.4, LOW, z - 0.05), Vector3(1.4, -0.3, z + 0.05))
	_across(1.6, -58.0, 1.1, 2.6)
	var n := _close("b")
	_lamp(n, Vector3(-1.2, 2.9, -31.0), 7.5, 1.6)
	_lamp(n, Vector3(1.4, 2.9, -38.0), 6.5, 1.2)
	_lamp(n, Vector3(0, 2.95, -44.0), 6.0, 1.3)
	_lamp(n, Vector3(0, 2.95, -55.5), 7.5, 1.5)
	_lamp(n, Vector3(0, LOW + 1.0, -49.5), 5.5, 0.9, Color(0.35, 0.55, 1.0), false)


func _room_c() -> void:
	_open()
	for z: Array in [[-58.0, BREAK[0]], [BREAK[1], -93.0]]:
		_b("floor", Vector3(-1.6, -0.35, z[1]), Vector3(1.6, 0, z[0]))
	_b("stone", Vector3(-1.6, 3.2, -93.0), Vector3(1.6, 3.4, -58.0))
	_b("wall", Vector3(1.6, LOW * 2, -75.8), Vector3(1.9, 3.2, -58.0))
	_b("wall", Vector3(1.6, 0, -93.0), Vector3(1.9, 3.2, -77.2))
	_b("wall", Vector3(1.6, 2.3, -77.2), Vector3(1.9, 3.2, -75.8))
	_b("black", Vector3(2.9, 0, -77.4), Vector3(3.0, 2.4, -75.6))
	_b("floor", Vector3(1.6, -0.3, -77.2), Vector3(2.9, 0, -75.8))
	# Open to the courtyard on the left: arches; behind them the dark yard and a gallery with the gunmen.
	for k in 6:
		var z := -58.4 - k * 3.85
		if z < BREAK[0] and z > BREAK[1]:
			_b("stone", Vector3(-1.75, 2.3, z - 0.18), Vector3(-1.45, 3.2, z + 0.18))
			continue
		_b("stone", Vector3(-1.78, -0.35, z - 0.18), Vector3(-1.42, 3.2, z + 0.18))
		_b("stone", Vector3(-1.84, 2.2, z - 0.26), Vector3(-1.36, 2.36, z + 0.26))
	_b("stone", Vector3(-1.8, 2.75, -78.0), Vector3(-1.4, 3.2, -58.0))
	for z: Array in [[-58.0, BREAK[0]], [BREAK[1], -78.0]]:
		_b("stone", Vector3(-1.72, 0.8, z[1]), Vector3(-1.5, 0.92, z[0]))
		var m := int(absf(z[1] - z[0]) / 0.35)
		for k in m:
			_s.cyl("stone", 0.05, 0.8, Vector3(-1.61, 0.4, z[0] - 0.2 - k * 0.35), "y", 6)
	for k in 7:  # broken edges
		var x := -1.4 + k * 0.45
		_s.box("stone", Vector3(0.4, 0.3, 0.5 + 0.2 * (k * 5 % 3)), Vector3(x, -0.2, BREAK[0] - 0.1), Basis(Vector3.UP, 0.3 * (k % 3 - 1)))
		_s.box("stone", Vector3(0.4, 0.3, 0.3 + 0.1 * (k * 7 % 3)), Vector3(x, -0.2, BREAK[1] + 0.02), Basis(Vector3.UP, 0.2 * (k % 3 - 1)))
	_b("black", Vector3(-14, LOW * 2 - 0.2, -80), Vector3(1.6, LOW * 2, -57))
	_b("wall", Vector3(-14.3, LOW * 2, -80), Vector3(-14, 6.0, -57))
	_b("floor", Vector3(-14, -0.3, -79), Vector3(-11, 0, -58))
	_b("stone", Vector3(-11.1, 0.75, -79), Vector3(-10.95, 0.87, -58))
	for k in 11:
		_b("stone", Vector3(-11.1, -0.3, -58.6 - k * 2.0), Vector3(-10.95, 0.8, -58.4 - k * 2.0))
	_b("wall", Vector3(-1.9, 0, -93.0), Vector3(-1.6, 3.2, -78.0))
	_b("wall", Vector3(-14, LOW * 2, -80.3), Vector3(-1.6, 6.0, -80))
	_b("wall", Vector3(-14, LOW * 2, -57), Vector3(-1.7, 6.0, -56.7))
	_across(1.6, -93.0, 1.2, 2.7)
	for z: float in [GATE[1]]:
		_b("iron", Vector3(-1.6, 0, z - 0.08), Vector3(-1.45, 3.2, z + 0.08))
		_b("iron", Vector3(1.45, 0, z - 0.08), Vector3(1.6, 3.2, z + 0.08))
	var n := _close("c")
	_lamp(n, Vector3(0.9, 2.9, -61.5), 7.0, 1.4)
	_lamp(n, Vector3(0.9, 2.9, -73.5), 7.0, 1.6)
	_lamp(n, Vector3(0, 2.95, -82.5), 6.5, 1.3)
	_lamp(n, Vector3(0, 2.95, -90.5), 6.0, 1.3, Color(1.0, 0.4, 0.22))
	_lamp(n, Vector3(-9.0, 3.0, -68.0), 9.0, 1.6, Color(0.45, 0.6, 1.0), false)


func _hall() -> void:
	_open()
	var top := HOOK.y
	_b("marble", Vector3(-11, LOW - 0.3, DOOR_Z), Vector3(11, LOW, -93))
	_b("stone", Vector3(-11, top, DOOR_Z), Vector3(11, top + 0.3, -93))
	for q: float in [-1.0, 1.0]:
		_b("rich", Vector3(q * 11, LOW, DOOR_Z), Vector3(q * 11.3, top, -93))
		for k in 7:  # columns along both sides
			var z := -98.0 - k * 6.0
			_s.cyl("stone", 0.42, top - LOW, Vector3(q * 8.6, (top + LOW) / 2, z), "y", 14)
			_b("stone", Vector3(q * 8.6 - 0.6, LOW, z - 0.6), Vector3(q * 8.6 + 0.6, LOW + 0.5, z + 0.6))
			_b("gold", Vector3(q * 8.6 - 0.52, top - 0.9, z - 0.52), Vector3(q * 8.6 + 0.52, top - 0.6, z + 0.52))
		_b("stone", Vector3(q * 8.1, top - 0.6, DOOR_Z), Vector3(q * 9.1, top, -93))
	# The gallery he comes out on, its rail.
	_b("floor", Vector3(-11, -0.35, RAIL), Vector3(11, 0, -93))
	_b("wood", Vector3(-11, 0.82, RAIL - 0.08), Vector3(11, 0.92, RAIL + 0.1))
	for k in 45:
		_s.cyl("wood", 0.045, 0.82, Vector3(-10.8 + k * 0.49, 0.41, RAIL), "y", 6)
	for q: float in [-1.0, 1.0]:
		_b("rich", Vector3(q * 1.6, LOW, -93.3), Vector3(q * 11, top, -93))
	_b("rich", Vector3(-1.6, 3.2, -93.3), Vector3(1.6, top, -93))
	_b("rich", Vector3(-1.6, LOW, -93.3), Vector3(1.6, -0.35, -93))
	# Roof beams: one along, some across under the ceiling.
	_b("wood", Vector3(-0.22, BEAM - 0.4, BEAM_Z[1]), Vector3(0.22, BEAM, BEAM_Z[0]))
	for z: float in [-117.5, -124.0, -130.5]:
		_b("wood", Vector3(-11, BEAM - 0.75, z - 0.18), Vector3(11, BEAM - 0.4, z + 0.18))
	for z: float in [-97.0, -103.0, -113.0]:
		_b("wood", Vector3(-11, top - 0.5, z - 0.2), Vector3(11, top - 0.02, z + 0.2))
	# The last wall and the opening of the door.
	for q: float in [-1.0, 1.0]:
		_b("rich", Vector3(q * 0.75, LOW, DOOR_Z - 0.3), Vector3(q * 11, top, DOOR_Z))
		_b("gold", Vector3(q * 0.75, LOW, DOOR_Z), Vector3(q * 0.95, LOW + 2.6, DOOR_Z + 0.06))
	_b("rich", Vector3(-0.75, LOW + 2.4, DOOR_Z - 0.3), Vector3(0.75, top, DOOR_Z))
	_b("gold", Vector3(-0.95, LOW + 2.4, DOOR_Z), Vector3(0.95, LOW + 2.6, DOOR_Z + 0.06))
	var n := _close("hall")
	_lamp(n, Vector3(-7.4, 0.5, -104), 11.0, 1.5)
	_lamp(n, Vector3(7.4, 0.5, -112), 11.0, 1.5)
	_lamp(n, Vector3(-7.4, 0.5, -122), 11.0, 1.4)
	_lamp(n, Vector3(7.4, 0.5, -131), 11.0, 1.4)
	_lamp(n, Vector3(1.5, 4.6, -111.5), 15.0, 1.5, Color(0.55, 0.66, 0.9), false)  # the night through the roof
	_lamp(n, Vector3(0, LOW + 3.3, DOOR_Z + 1.2), 6.5, 1.5, Color(1.0, 0.45, 0.25))


func _flood_room() -> void:
	_open()
	var z0 := DOOR_Z - 0.3
	var z1 := WINDOW_Z
	var h := 1.6
	_b("floor", Vector3(-6, LOW - 0.3, z1), Vector3(6, LOW, z0))
	for e: Array in [[-6.0, 6.0, z1, CRACK.z - h], [-6.0, 6.0, CRACK.z + h, z0], [-6.0, -h, CRACK.z - h, CRACK.z + h], [h, 6.0, CRACK.z - h, CRACK.z + h]]:
		_b("stone", Vector3(e[0], 0, e[2]), Vector3(e[1], 0.35, e[3]))
	for q: float in [-1.0, 1.0]:
		_b("wall", Vector3(q * 6, LOW, z1), Vector3(q * 6.3, 0, z0))
		_b("wall", Vector3(q * 1.7, LOW, z1 - 0.3), Vector3(q * 6, 0, z1))
		_b("wall", Vector3(q * 0.75, LOW, z0 - 0.02), Vector3(q * 6, 0, z0 - 0.1))
		_b("wood", Vector3(q * 1.7, LOW, z1 - 0.35), Vector3(q * 1.55, -1.4, z1 + 0.05))
		_s.cyl("stone", 0.34, 4.4, Vector3(q * 3.6, LOW / 2, -143.0), "y", 14)
		_s.cyl("stone", 0.34, 4.4, Vector3(q * 3.6, LOW / 2, -148.0), "y", 14)
	_b("wall", Vector3(-1.7, -1.4, z1 - 0.3), Vector3(1.7, 0, z1))
	_b("wood", Vector3(-1.7, -1.52, z1 - 0.35), Vector3(1.7, -1.38, z1 + 0.05))
	_s.cyl("stone", 0.13, 4.4, Vector3(PILLAR.x, LOW / 2, PILLAR.z), "y", 12)
	# What is left of the window.
	for e: Array in [[-1.5, -1.5, 0.5, 0.5], [-0.9, -1.45, 0.3, -0.3], [0.7, -1.5, 0.55, 0.2], [1.45, -2.1, 0.4, 0.9], [1.5, -3.3, 0.35, 0.4], [-1.48, -2.7, 0.35, -0.6]]:
		_s.box("glass", Vector3(e[2], e[2], 0.012), Vector3(e[0], e[1], z1 - 0.12), Basis(Vector3.BACK, 0.78 + e[3]))
	# Old furniture against the walls.
	for c: Array in [[-5.2, -140.0, 1.0], [-5.0, -141.6, 0.8], [5.2, -139.6, 1.1], [5.1, -149.8, 0.9]]:
		_b("crate", Vector3(c[0] - c[2] / 2, LOW, c[1] - c[2] / 2), Vector3(c[0] + c[2] / 2, LOW + c[2], c[1] + c[2] / 2))
	var n := _close("room")
	_lamp(n, Vector3(-4.6, -0.6, -140.5), 8.5, 1.3)
	_lamp(n, Vector3(4.6, -0.6, -146.0), 8.5, 1.3)
	_lamp(n, Vector3(-1.2, LOW + 0.7, -154.3), 8.0, 1.5, Color(0.62, 0.74, 1.0), false)
	_lamp(n, Vector3(0, -0.7, -143.4), 5.5, 1.0, Color(0.5, 0.75, 0.95), false)
	_lamp(n, Vector3(2.0, LOW + 2.5, -147.4), 5.0, 1.1, Color(1.0, 0.68, 0.42), false)  # on the Jailer and Arjun
	_alarm = _lamp(n, Vector3(5.6, -0.5, -138.5), 14.0, 0.0, Color(1.0, 0.08, 0.05), false)


func _outside() -> void:
	_open()
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	_b("night", Vector3(-70, -17.4, -260), Vector3(70, -17, WINDOW_Z - 0.3))
	for q: float in [-1.0, 1.0]:  # the outer wall of the building, down to the ground
		_b("night", Vector3(q * 1.7, -17, WINDOW_Z - 0.32), Vector3(q * 20, 4, WINDOW_Z - 0.3))
	_b("night", Vector3(-1.7, -17, WINDOW_Z - 0.32), Vector3(1.7, LOW - 0.3, WINDOW_Z - 0.3))
	_b("stone", Vector3(-3, LOW - 0.42, WINDOW_Z - 0.38), Vector3(3, LOW - 0.22, WINDOW_Z - 0.3))
	for k in 26:
		var x := rng.randf_range(-60, 60)
		var z := rng.randf_range(-250, -180)
		var w := rng.randf_range(5, 11)
		var h := rng.randf_range(8, 26)
		_b("night", Vector3(x - w / 2, -17, z - 4), Vector3(x + w / 2, -17 + h, z + 4))
		for j in 7:
			var u := x + rng.randf_range(-w / 2 + 0.7, w / 2 - 0.7)
			var y := -17 + rng.randf_range(1.5, h - 1.0)
			_b("lit", Vector3(u - 0.35, y - 0.5, z + 4), Vector3(u + 0.35, y + 0.5, z + 4.05))
	_s.ball("moon", 5.0, Vector3(16, 26, -150 - 105), 20)
	_close("out")


# --- what moves --------------------------------------------------------------------------------------------------------------

func _thing(s: D18Shapes, room: String) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = s.mesh(_mats)
	n.add_child(m)
	(rooms[room] as Node3D).add_child(n)
	return n


func _make_gates() -> void:
	for i in 2:
		var w: float = [1.6, 1.46][i]
		var s := D18Shapes.new()
		for k in 11:
			var x := -w + 0.16 + (2 * w - 0.32) * k / 10.0
			s.cyl("iron", 0.043, 3.0, Vector3(x, 1.62, 0), "y", 8)
			s.cyl("iron", 0.06, 0.16, Vector3(x, 0.075, 0), "y", 8, 0.0)  # points that bite into the floor
			for y: float in [0.34, 1.65, 3.0]:
				s.ball("iron", 0.045, Vector3(x, y, 0.09), 6)
		for y: float in [0.34, 1.65, 3.0]:
			s.box("rust", Vector3(2 * w, 0.2, 0.15), Vector3(0, y, 0))
		for q: float in [-1.0, 1.0]:
			s.box("rust", Vector3(0.16, 3.0, 0.17), Vector3(q * (w - 0.08), 1.65, 0))
		var n := _thing(s, ["a", "c"][i])
		n.position.z = GATE[i]
		_gates.append(n)


## up: metres between the floor and the gate; jar: how much it shudders.
func gate(i: int, up: float, jar := 0.0) -> void:
	var c := Time.get_ticks_msec() * 0.001
	_gates[i].position = Vector3(0, up, GATE[i] + 0.035 * jar * sin(c * 83.0))
	_gates[i].rotation = Vector3(0.012 * jar * sin(c * 71.0), 0, 0.01 * jar * sin(c * 97.0))


## A ton of iron falls from `up`, `s` seconds after its chain has snapped: how high it is. It bounces once, low.
static func gate_fall(up: float, s: float, pull := 17.0) -> float:
	if s <= 0.0:
		return up
	var h := up - 0.5 * pull * s * s
	if h > 0.0:
		return h
	var u := s - gate_time(up, pull)
	return 0.09 * sin(PI * u / 0.13) if u < 0.13 else (0.025 * sin(PI * (u - 0.13) / 0.08) if u < 0.21 else 0.0)


static func gate_time(up: float, pull := 17.0) -> float:
	return sqrt(2.0 * up / pull)


func _make_chandelier() -> void:
	var s := D18Shapes.new()
	var up := D18Shapes.new()
	up.cyl("gold", 0.09, 0.3, Vector3(0, -0.1, 0), "y", 10)
	up.cyl("iron", 0.028, ROPE, Vector3(0, -ROPE / 2, 0), "y", 6)
	for k in 28:  # links
		up.box("iron", Vector3(0.1 if k % 2 else 0.03, 0.17, 0.03 if k % 2 else 0.1), Vector3(0, -0.25 - k * 0.2, 0))
	s.cyl("gold", 0.13, 1.1, Vector3(0, -ROPE + 0.4, 0), "y", 12, 0.05)
	for k in 4:  # heavy iron arms up to the chain
		var a := TAU * (k + 0.5) / 4
		s.box("iron", Vector3(1.75, 0.06, 0.08), Vector3(cos(a) * 0.74, -ROPE + 0.48, sin(a) * 0.74), Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.58))
	for e: Array in [[1.5, -ROPE, 24], [0.75, -ROPE + 0.75, 14]]:
		var m: int = e[2]
		for k in m:
			var a := TAU * k / m
			var at := Vector3(cos(a) * e[0], e[1], sin(a) * e[0])
			s.box("gold", Vector3(0.13, 0.2, TAU * e[0] / m * 1.05), at, Basis(Vector3.UP, -a))
			if k % 2 == 0:
				s.cyl("gold", 0.03, 0.2, at + Vector3(0, 0.14, 0), "y", 6)
				s.ball("lamp", 0.06, at + Vector3(0, 0.3, 0), 6)
				s.ball("glass", 0.045, at - Vector3(0, 0.14, 0), 6)
		for k in 6:
			var a := TAU * k / 6
			s.box("gold", Vector3(e[0], 0.09, 0.1), Vector3(cos(a) * e[0] / 2, e[1], sin(a) * e[0] / 2), Basis(Vector3.UP, -a))
	_light_node = _thing(s, "hall")
	_rope = _thing(up, "hall")
	_make_crater()
	var o := OmniLight3D.new()
	o.position = Vector3(0, -ROPE + 0.6, 0)
	o.omni_range = 12.0
	o.light_color = Color(1.0, 0.75, 0.42)
	o.light_energy = 2.2 * _f("light")
	o.name = "Glow"
	_light_node.add_child(o)
	chandelier(0.0, 0.0)


## swing: radians (+ = towards the far wall), fallen: metres; tilt: how it leans round its own middle.
func chandelier(swing: float, fallen: float, tilt := Vector2.ZERO) -> void:
	var lean := Basis.from_euler(Vector3(tilt.x, 0, tilt.y))
	var ring := Vector3(0, -ROPE, 0)
	_light_node.transform = Transform3D(Basis(Vector3.RIGHT, swing), HOOK - Vector3(0, fallen, 0)) * Transform3D(lean, ring - lean * ring)
	_rope.position = HOOK - Vector3(0, fallen, 0)
	_rope.rotation = Vector3(swing, 0, 0)
	_rope.visible = fallen < 0.4
	(_light_node.get_node("Glow") as OmniLight3D).light_energy = (2.2 if fallen < 5.0 else 0.0) * _f("light")


const DROP := [2.3, 2.8, 11.0]  # a link opens (it sags with a jerk) / it comes down / metres per second per second
const LIES := 5.44              # so far has it fallen when it lies on the men


## When it hits the floor.
static func drop_time() -> float:
	return float(DROP[1]) + sqrt(2.0 * (LIES - 0.3) / float(DROP[2]))


## Half a ton of brass: `t` = the clock of the step in which it falls. A jerk, a moment of nothing, down, a heavy
## bounce on those under it, then its chain comes after it.
func drop_chandelier(swing: float, t: float) -> void:
	var hit := drop_time()
	var u := t - hit
	var f := 0.3 * pow(clampf((t - float(DROP[0])) / 0.1, 0.0, 1.0), 2.0)
	var tilt := Vector2(0.05 * sin((t - 2.3) * 17.0) * exp(-(t - 2.3) * 5.0), 0.0) if t > 2.3 else Vector2.ZERO
	if t > float(DROP[1]):
		f = minf(0.3 + 0.5 * float(DROP[2]) * pow(t - float(DROP[1]), 2.0), LIES)
		tilt = Vector2(-0.1, 0.13) * (t - float(DROP[1]))
	if u > 0.0:
		f = LIES - (0.24 * sin(PI * u / 0.32) if u < 0.32 else (0.07 * sin(PI * (u - 0.32) / 0.18) if u < 0.5 else 0.0))
		tilt = Vector2(-0.05, 0.1) + Vector2(0.1, -0.16) * exp(-u * 4.5) * sin(u * 17.0 + 0.4)
	chandelier(swing, f, tilt)
	_crater.visible = u >= 0.0
	(_mats["lamp"] as StandardMaterial3D).emission_energy_multiplier = 3.0 if u < 0.0 else (2.0 * float(int(u * 23.0) % 2) if u < 0.4 else 0.0)
	if f < 0.4:
		return
	var hub := HOOK - Vector3(0, f + ROPE - 0.95, 0)
	var end := HOOK - Vector3(0, f, 0)
	if u > 0.0:
		var w := clampf(u / 0.5, 0.0, 1.0)
		end = Vector3(2.6 * w * w, maxf(HOOK.y - LIES - 10.0 * u - 5.5 * u * u, LOW + 0.07), HOOK.z + 0.7 * w)
	chain(hub, end, 0.25 * clampf(u * 3.0, 0.0, 1.0), 1.9)


## The broken floor under it.
func _make_crater() -> void:
	var s := D18Shapes.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 13:
		var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / 13
		var at := Vector2.from_angle(a) * 0.5
		for k in 6:
			a += rng.randf_range(-0.5, 0.5)
			var to := at + Vector2.from_angle(a) * rng.randf_range(0.3, 0.62)
			var mid := (at + to) / 2
			s.box("black", Vector3(at.distance_to(to) + 0.03, 0.012, 0.085 * (1.0 - k / 6.5)), Vector3(mid.x, 0.006, mid.y), Basis(Vector3.UP, -(to - at).angle()))
			at = to
	for i in 34:
		var a := rng.randf() * TAU
		var r := rng.randf_range(1.5, 3.3)
		var b := rng.randf_range(0.05, 0.2)
		s.box("stone", Vector3(b * 1.5, b * 0.7, b), Vector3(cos(a) * r, b * 0.3, sin(a) * r), Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), a * 3.0, 0.3)))
	_crater = _thing(s, "hall")
	_crater.position = Vector3(0, LOW, HOOK.z)
	_crater.visible = false


## A place on its chain, `down` metres under the hook.
static func on_chain(swing: float, down: float) -> Vector3:
	return HOOK + Vector3(0, -cos(swing) * down, -sin(swing) * down)


func _make_door() -> void:
	var s := D18Shapes.new()
	s.box("wood", Vector3(1.48, 2.38, 0.08), Vector3(0, 1.2, 0))
	for y: float in [0.65, 1.7]:
		for x: float in [-0.35, 0.35]:
			s.box("rust", Vector3(0.5, 0.8, 0.02), Vector3(x, y, 0.05))
	s.ball("gold", 0.05, Vector3(0.6, 1.15, 0.09), 8)
	_door = _thing(s, "hall")
	door(0.0)


## 0 shut, 1 it lies in the room.
func door(w: float) -> void:
	_door.position = Vector3(0.5 * w, LOW + sin(PI * w) * 0.7 + 0.05 * w, DOOR_Z - 0.1 - 3.4 * w)
	_door.rotation = Vector3(-PI / 2 * minf(w * 1.15, 1.0), 0.6 * w, 0)


func _make_water() -> void:
	var s := D18Shapes.new()  # the piece of ceiling with the crack
	s.box("stone", Vector3(3.2, 0.3, 3.2), Vector3(0, 0.17, 0))
	var was := Vector2(-1.5, 0.2)
	for k in 11:  # a jagged line across, with branches
		var to := Vector2(-1.5 + (k + 1) * 0.27, 0.32 * sin(k * 2.3) + 0.1 * (k % 2))
		for e: Array in [[was, to, 0.05], [to, to + Vector2(0.15 * (k % 3 - 1), 0.42 * (1 if k % 2 else -1)), 0.03]]:
			var a: Vector2 = e[0]
			var z: Vector2 = e[1]
			var mid := (a + z) / 2
			s.box("black", Vector3(a.distance_to(z) + 0.02, 0.012, e[2]), Vector3(mid.x, 0.012, mid.y), Basis(Vector3.UP, -(z - a).angle()))
		was = to
	_lid = _thing(s, "room")
	_lid.position = CRACK
	var fall := ShaderMaterial.new()
	fall.shader = load("res://shaders/d23_fall.gdshader")
	_column = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.45
	c.bottom_radius = 1.75
	c.height = 5.4
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 20
	_column.mesh = c
	_column.material_override = fall
	fall.set_shader_parameter("foot", 0.5)  # (the side of a cylinder only uses half of the picture)
	_column.position = CRACK + Vector3(0, -1.75, 0)
	(rooms["room"] as Node3D).add_child(_column)
	_outflow = MeshInstance3D.new()  # over the edge of the window
	var q := QuadMesh.new()  # the whole width of the window, from its sill down the wall (he hangs in front of it)
	q.size = Vector2(3.3, 9.0)
	_outflow.mesh = q
	var m2 := fall.duplicate() as ShaderMaterial
	m2.set_shader_parameter("speed", 4.5)
	m2.set_shader_parameter("foot", 1.0)
	_outflow.material_override = m2
	_outflow.position = Vector3(0, LOW - 4.47, WINDOW_Z - 0.4)
	(rooms["room"] as Node3D).add_child(_outflow)
	var pool := ShaderMaterial.new()
	pool.shader = load("res://shaders/d23_flood.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(12, 15.1)
	plane.subdivide_width = int(_f("water_net")) - 1
	plane.subdivide_depth = int(_f("water_net") * 1.25) - 1
	var mid := (DOOR_Z + WINDOW_Z) / 2 - 0.2
	pool.set_shader_parameter("hole", Vector2(CRACK.x, CRACK.z - mid))
	pool.set_shader_parameter("brink", WINDOW_Z - 0.35 - mid)
	_sheet = MeshInstance3D.new()
	_sheet.mesh = plane
	_sheet.material_override = pool
	_sheet.position = Vector3(0, LOW + 0.004, mid)
	_sheet.extra_cull_margin = 1.5
	(rooms["room"] as Node3D).add_child(_sheet)
	spray = _puffs(int(_f("spray")), 0.8, 0.13, Color(0.42, 0.5, 0.55, 0.3), 4.5)
	spray.position = CRACK + Vector3(0, LOW + 0.3, 0)
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	spray.emission_sphere_radius = 1.75
	(rooms["room"] as Node3D).add_child(spray)


## level: metres over the floor; strong: how much comes down, 0 .. 1; front: how far it has run (metres).
func water(level: float, strong: float, front := 99.0) -> void:
	_sheet.visible = level > 0.004
	var m := _sheet.material_override as ShaderMaterial
	m.set_shader_parameter("level", level)
	m.set_shader_parameter("front", front)
	m.set_shader_parameter("boil", smoothstep(0.02, 0.5, strong))
	_column.visible = strong > 0.02
	(_column.material_override as ShaderMaterial).set_shader_parameter("amount", strong)
	_outflow.visible = level > 0.05 and front > 6.0
	(_outflow.material_override as ShaderMaterial).set_shader_parameter("amount", clampf(level * 1.7, 0.0, 1.0))
	spray.emitting = strong > 0.1


## The piece of the ceiling: metres fallen.
func lid(fallen: float) -> void:
	_lid.position = CRACK - Vector3(0, fallen, 0)
	_lid.rotation = Vector3(fallen * 0.16, 0, fallen * -0.1)
	_lid.visible = fallen < 4.6


func alarm(yes: bool) -> void:
	_alarm.light_energy = (2.6 * maxf(sin(Time.get_ticks_msec() * 0.007), 0.0) if yes else 0.0) * _f("light")


func _make_chain() -> void:
	var t := TorusMesh.new()
	t.inner_radius = 0.026
	t.outer_radius = 0.052
	t.rings = 8
	t.ring_segments = 5
	t.material = _mats["iron"]
	_links = MultiMesh.new()
	_links.transform_format = MultiMesh.TRANSFORM_3D
	_links.mesh = t
	_links.instance_count = int(_f("links"))
	var m := MultiMeshInstance3D.new()
	m.multimesh = _links
	m.custom_aabb = AABB(Vector3(-20, -20, -170), Vector3(40, 40, 180))
	add_child(m)
	_links.visible_instance_count = 0
	# The jailer's keys, for the picture in the water.
	var s := D18Shapes.new()
	var n := 14
	for k in n:
		var a := TAU * k / n
		s.box("key", Vector3(0.012, 0.012, 0.05), Vector3(cos(a) * 0.1, 0, sin(a) * 0.1), Basis(Vector3.UP, -a))
	for k in 5:
		var b := Basis(Vector3.UP, 0.5 + k * 0.35)
		s.box("key", Vector3(0.018, 0.01, 0.15), b * Vector3(0, 0, 0.19), b)
		s.box("key", Vector3(0.05, 0.01, 0.03), b * Vector3(0.02, 0, 0.25), b)
	_keys = _thing(s, "room")


func keys(at: Vector3) -> void:
	_keys.visible = at != Vector3.INF
	if _keys.visible:
		_keys.position = at


## Iron links from `a` to `z`, hanging through by `sag`.
func chain(a: Vector3, z: Vector3, sag: float, thick := 1.0) -> void:
	var far := a.distance_to(z)
	var n := clampi(int(far / (0.075 * thick)), 2, _links.instance_count)
	_links.visible_instance_count = n
	var was := a
	for k in n:
		var w := (k + 1.0) / n
		var p := a.lerp(z, w) - Vector3(0, sag * 4.0 * w * (1.0 - w), 0)
		var d := p - was
		var b := Basis.looking_at(d, Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT) if d.length() > 0.0001 else Basis()
		if k % 2:
			b = b * Basis(Vector3.BACK, PI / 2)
		_links.set_instance_transform(k, Transform3D(b * Basis.from_scale(Vector3(0.8 * thick, 0.8 * thick, maxf(d.length() * 13.0, 1.0))), (was + p) / 2))
		was = p


func no_chain() -> void:
	_links.visible_instance_count = 0


static func _puffs(count: int, life: float, big: float, c: Color, speed: float) -> CPUParticles3D:
	var e := CPUParticles3D.new()
	var m := QuadMesh.new()  # soft round spots
	m.size = Vector2.ONE * big * 2.6
	if _soft == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 64
		_soft.height = 64
	var s := StandardMaterial3D.new()
	s.albedo_color = c
	s.albedo_texture = _soft
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.proximity_fade_enabled = big > 0.1
	s.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	s.distance_fade_min_distance = 0.4
	s.distance_fade_max_distance = 1.6
	m.material = s
	e.mesh = m
	e.amount = maxi(count, 1)
	e.lifetime = life
	e.direction = Vector3.UP
	e.spread = 70.0
	e.initial_velocity_min = speed * 0.3
	e.initial_velocity_max = speed
	e.scale_amount_min = 0.4
	e.scale_amount_max = 1.3
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.emitting = false
	return e


func _make_dust() -> void:
	sparks = _puffs(int(_f("sparks")), 0.35, 0.012, Color(1.0, 0.75, 0.3), 3.2)
	add_child(sparks)
	dust = _puffs(int(_f("dust")), 1.6, 0.4, Color(0.2, 0.185, 0.165, 0.2), 6.0)
	dust.one_shot = true
	dust.explosiveness = 0.95
	dust.gravity = Vector3(0, -1.5, 0)
	dust.damping_min = 2.0
	dust.damping_max = 4.0
	add_child(dust)


## A burst of dust (and splinters) at `at`.
func burst(at: Vector3) -> void:
	dust.position = at
	dust.restart()


func spark(at: Vector3, yes: bool) -> void:
	sparks.position = at
	sparks.emitting = yes


## Everything as before anything happened.
func rest() -> void:
	gate(0, 2.9)
	gate(1, 2.6)
	chandelier(0.0, 0.0)
	door(0.0)
	_crater.visible = false
	lid(0.0)
	water(0.0, 0.0)
	alarm(false)
	keys(Vector3.INF)
	spark(Vector3.ZERO, false)
	no_chain()
