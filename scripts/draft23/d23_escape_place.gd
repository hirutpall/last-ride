class_name D23EscapePlace
extends D23Place
## Draft 23, event 2: the places of the escape, one after the other along -Z, made for the camera of D23Escape:
##   cell (Vikram and Sameer) - c1 corridor with tables - c2 second building - dine - glass (Arjun is taken) -
##   lab - yard (four guards) - shaft (the climb) - balcony - front (house wall) - roof - crane - slope (glass roof) -
##   box (hall with a glass ceiling) - end (canopies, Arjun's hand); city and night round the outer ones.
## Things that move are set from the clock of the step: glass(), leaf(), girder(), canopy(). Numbers: [d23_event2].

const Y1 := -8.4          # floor of the yard
const Y2 := -4.9          # first ledge of the climb
const Y3 := 6.2           # top of the shaft
const Y4 := 9.7           # corridor to the balcony
const YR := 34.0          # the high roof
const YJ := 31.0          # the arm of the crane
const YS := 27.0          # top of the slanting roof, and its lower edge
const YE := 20.2
const YC := 16.0          # the glass ceiling
const YH := 10.5          # the half floor under it
const YL := 4.0           # the floor below
const YB := -20.0         # the roof where Arjun is
const GROUND := -36.0
const TABLE_Y := 0.8
const JIB := [-340.0, -424.0]
const JIB_GAP := [-371.0, -377.0]
const BARS := [-373.3, -375.7]     # two bars over the gap, this high above the planks
const BAR_H := 2.45
const DIVE := -23.8                # the low wall in the first corridor
const BENCHES := [-151.0, -158.5, -165.5, -171.0, -178.0, -187.0]   # kong, dash bomb, vault, palm spin, boxspin, roll bomb
const HOLE2 := [-389.6, -392.4]    # the second hole in the planks
const GIANT := Vector3(0, 9.55, -259.4)   # the bar in the upper corridor
const POLE := -430.7               # on the flat roof behind the crane
const WALL_H := 0.85               # the low wall at the end of the high roof
const GIRDER := -404.0
const SLOPE := [-440.0, -460.0]
const SLOPE_FLOOR := 10.0           # of the room under it
const LIP_R := 6.0                  # its lower edge bends up again like a ski jump: how round, how steep at its end
const LIP_END := 32.0
const HALL := [-496.0, -548.0]
const FENCE := -522.0
const LANES := [-2.7, -0.9, 0.9, 2.7]

var _panes := {}
var _leaves := {}
var _girder: Node3D
var _cloth: Array[Node3D] = []
var _torn: Array[Node3D] = []
var _needle: Node3D
var _full: Array[Node3D] = []   # in the box
var _used: Array[Node3D] = []   # on the floor
var _later: Array[MeshInstance3D] = []
var _pools: Array[Transform3D] = []   # light on the ground under small lamps, painted
var box: Node3D
var moon: DirectionalLight3D


static func _e(key: String) -> float:
	var v: Variant = Config.value("d23_event2", key)
	return float(v[0 if D19Detail.low() else 1]) if v is Array else float(v)


func build() -> void:
	_paint()
	_mats["pane"] = _see_through(Color(0.4, 0.55, 0.65, 0.2))
	_mats["roofglass"] = _see_through(Color(0.22, 0.34, 0.44, 0.5))
	_mats["steel"] = D18Shapes.material(Color(0.3, 0.2, 0.05), 0.6, 0.2)
	_mats["tar"] = D18Shapes.material(Color(0.085, 0.09, 0.105), 0.9)
	_mats["lab"] = _stone({"papered": 0.0, "plaster": Color(0.2, 0.235, 0.23), "band": Color(0.05, 0.08, 0.08), "tile_a": Color(0.25, 0.29, 0.28), "tile_b": Color(0.15, 0.19, 0.19), "dado": 1.6})
	_mats["white"] = D18Shapes.material(Color(0.36, 0.39, 0.38), 0.5)
	_mats["green"] = D18Shapes.material(Color(0.12, 0.9, 0.35), 0.4, 0.0, 1.6)
	_mats["bright"] = D18Shapes.material(Color(0.82, 0.86, 0.86), 0.35, 0.0, 0.12)
	_mats["chrome"] = D18Shapes.material(Color(0.85, 0.9, 0.95), 0.2, 0.5, 0.3)
	_mats["brick"] = D18Shapes.material(Color(0.4, 0.2, 0.14), 0.95, 0.0, 0.05)
	_mats["velvet"] = D18Shapes.material(Color(0.2, 0.03, 0.045), 0.9)
	_mats["cloth"] = D18Shapes.material(Color(0.3, 0.07, 0.05), 0.95)
	_mats["cloth2"] = D18Shapes.material(Color(0.36, 0.33, 0.26), 0.95)
	_mats["grass"] = D18Shapes.material(Color(0.045, 0.085, 0.055), 0.95, 0.0, 0.14)
	_mats["sand"] = D18Shapes.material(Color(0.3, 0.27, 0.2), 0.95, 0.0, 0.16)
	_mats["lane"] = D18Shapes.material(Color(0.2, 0.17, 0.125), 0.95, 0.0, 0.18)
	_mats["hut"] = D18Shapes.material(Color(0.23, 0.2, 0.17), 0.95, 0.0, 0.12)
	_mats["tiles"] = D18Shapes.material(Color(0.24, 0.085, 0.05), 0.9, 0.0, 0.16)
	_mats["tin"] = D18Shapes.material(Color(0.15, 0.17, 0.19), 0.6, 0.0, 0.14)
	_mats["tarp"] = D18Shapes.material(Color(0.05, 0.13, 0.3), 0.8, 0.0, 0.2)
	_mats["palm"] = D18Shapes.material(Color(0.04, 0.115, 0.05), 0.9, 0.0, 0.16)
	_mats["basalt"] = D18Shapes.material(Color(0.05, 0.052, 0.062), 0.8, 0.0, 0.1)
	_mats["beam"] = D18Shapes.material(Color(1.0, 0.95, 0.8), 0.5, 0.0, 3.0)
	_mats["night"] = D18Shapes.material(Color(0.09, 0.11, 0.165), 0.9, 0.0, 0.16)
	_cell()
	_c1()
	_c2()
	_dine()
	_glass_hall()
	_solo()
	await get_tree().process_frame
	_lab()
	_yard()
	_shaft()
	_balcony()
	_front()
	await get_tree().process_frame
	_roof()
	_crane()
	_slope()
	_box_hall()
	_end()
	_city()
	await get_tree().process_frame
	_make_glass()
	_make_leaves()
	_make_dust()
	moon = DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, 32, 0)
	moon.light_color = Color(0.6, 0.72, 1.0)
	moon.light_energy = _e("moon")
	add_child(moon)
	_needle = _syringe(self)


## A syringe, its needle towards -z, the middle of its barrel at 0: a clear barrel, the shining green stuff in it, the
## plunger with a plate for the thumb. The children "stuff" and "plunger" move with what is left in it (_left).
func _syringe(parent: Node3D, left := 1.0) -> Node3D:
	var n := Node3D.new()
	n.scale = Vector3.ONE * 1.3
	parent.add_child(n)
	var part := func(named: String, on: Node3D) -> void:
		var m := MeshInstance3D.new()
		m.name = named
		m.mesh = _s.mesh(_mats)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		on.add_child(m)
	_s = D18Shapes.new()
	_s.cyl("pane", 0.021, 0.15, Vector3.ZERO, "z", 12)
	for k in 5:  # the marks on the barrel
		_s.cyl("night", 0.0216, 0.0022, Vector3(0, 0, -0.045 + k * 0.024), "z", 12)
	_s.cyl("bright", 0.024, 0.008, Vector3(0, 0, -0.076), "z", 12)
	_s.box("bright", Vector3(0.078, 0.02, 0.007), Vector3(0, 0, 0.078))  # for two fingers
	_s.cyl("bright", 0.009, 0.026, Vector3(0, 0, -0.092), "z", 8)
	_s.cyl("chrome", 0.0032, 0.1, Vector3(0, 0, -0.153), "z", 6)
	part.call("barrel", n)
	_s = D18Shapes.new()
	_s.cyl("green", 0.0165, 0.13, Vector3(0, 0, 0.065), "z", 10)  # from its front end backwards
	part.call("stuff", n)
	_s = D18Shapes.new()
	_s.cyl("night", 0.0185, 0.014, Vector3.ZERO, "z", 10)
	_s.box("bright", Vector3(0.012, 0.012, 0.13), Vector3(0, 0, 0.066))
	_s.cyl("bright", 0.026, 0.008, Vector3(0, 0, 0.133), "z", 12)
	part.call("plunger", n)
	_left(n, left)
	return n


## What is left in a syringe: 1 full .. 0 empty.
func _left(n: Node3D, left: float) -> void:
	var stuff := n.get_node("stuff") as Node3D
	stuff.position.z = -0.068
	stuff.scale.z = maxf(left, 0.02)
	(n.get_node("plunger") as Node3D).position.z = -0.06 + 0.13 * left


static func _see_through(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.3
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## (what D23Jailer moves, and this place has not)
func no_chain() -> void:
	pass


func keys(_at: Vector3) -> void:
	pass


# --- building blocks --------------------------------------------------------------------------------------------------------

## A straight corridor of the half width w from z0 to z1 with its floor at y.
func _way(w: float, z0: float, z1: float, y := 0.0, h := 3.2, wall := "wall", floor_ := "floor", lid_ := true) -> void:
	_b(floor_, Vector3(-w, y - 0.3, z1), Vector3(w, y, z0))
	if lid_:
		_b("stone", Vector3(-w, y + h, z1), Vector3(w, y + h + 0.2, z0))
	for q: float in [-1.0, 1.0]:
		_b(wall, Vector3(q * w, y - 0.3, z1), Vector3(q * (w + 0.3), y + h, z0))
		_b("wood", Vector3(q * (w - 0.04), y, z1), Vector3(q * w, y + 0.16, z0))


## A wall across at z with a door of the half width o.
func _gap(w: float, z: float, o: float, y := 0.0, h := 3.2, top := 2.8, wall := "wall") -> void:
	_across(w, z, o, y + top, y + h, y, wall)


func _table(z: float, w: float, h: float, deep: float, y := 0.0, x := 0.0, mat := "wood") -> void:
	_b(mat, Vector3(x - w, y + h - 0.07, z - deep / 2), Vector3(x + w, y + h, z + deep / 2))
	for q: float in [-1.0, 1.0]:
		for u: float in [-1.0, 1.0]:
			_b(mat, Vector3(x + q * (w - 0.08) - 0.05, y, z + u * (deep / 2 - 0.08) - 0.05), Vector3(x + q * (w - 0.08) + 0.05, y + h - 0.07, z + u * (deep / 2 - 0.08) + 0.05))


## A house of the night: dark, with some lit windows towards +z and the sides.
func _house(rng: RandomNumberGenerator, x: float, z: float, w: float, d: float, top: float, lit := 8) -> void:
	_b("night", Vector3(x - w / 2, GROUND, z - d / 2), Vector3(x + w / 2, top, z + d / 2))
	for j in lit:
		var y := rng.randf_range(maxf(GROUND + 1.0, top - 40.0), top - 1.2)
		var side := j % 3
		if side < 2:
			var u := x + rng.randf_range(-w / 2 + 0.8, w / 2 - 0.8)
			var q := 1.0 if side == 0 else -1.0
			_b("lit", Vector3(u - 0.4, y - 0.55, z + q * d / 2), Vector3(u + 0.4, y + 0.55, z + q * (d / 2 + 0.05)))
		else:
			var u := z + rng.randf_range(-d / 2 + 0.8, d / 2 - 0.8)
			var q := -signf(x)
			_b("lit", Vector3(x + q * w / 2, y - 0.55, u - 0.4), Vector3(x + q * (w / 2 + 0.05), y + 0.55, u + 0.4))


# --- the places in their order -----------------------------------------------------------------------------------------------

func _cell() -> void:
	_open()
	_way(4.2, 6.0, -9.0)
	_b("wall", Vector3(-4.2, 0, 6.0), Vector3(4.2, 3.2, 6.3))
	_gap(4.2, -9.0, 1.7)
	for k in 17:  # an open cage on the left
		if k < 6 or k > 10:
			_s.cyl("iron", 0.025, 3.2, Vector3(-1.9, 1.6, 5.6 - k * 0.42), "y", 6)
	for k in 6:
		_s.cyl("iron", 0.025, 3.2, Vector3(-4.0 + k * 0.42, 1.6, -1.2), "y", 6)
	_table(-3.6, 0.9, 0.85, 0.7, 0.0, 3.2)
	_table(-6.6, 0.9, 0.85, 0.8, 0.0, 3.2)
	for c: Array in [[-3.6, -7.6, 0.9], [-3.4, -5.9, 0.7], [3.6, 4.6, 1.0]]:
		_b("crate", Vector3(c[0] - c[2] / 2, 0, c[1] - c[2] / 2), Vector3(c[0] + c[2] / 2, c[2], c[1] + c[2] / 2))
	var n := _close("cell")
	_lamp(n, Vector3(-2.8, 2.9, 2.6), 7.0, 1.3)
	_lamp(n, Vector3(1.2, 2.9, -2.0), 7.5, 1.5)
	_lamp(n, Vector3(0, 2.9, -7.6), 6.0, 1.1, Color(1.0, 0.4, 0.22))
	# The first aid kit: shiny green, with a white cross.
	_open()
	_b("green", Vector3(-0.21, 0, -0.14), Vector3(0.21, 0.02, 0.14))
	for q: float in [-1.0, 1.0]:
		_b("green", Vector3(-0.21, 0, q * 0.13 - 0.01), Vector3(0.21, 0.26, q * 0.13 + 0.01))
		_b("green", Vector3(q * 0.2 - 0.01, 0, -0.13), Vector3(q * 0.2 + 0.01, 0.26, 0.13))
	_s.box("green", Vector3(0.42, 0.02, 0.28), Vector3(0, 0.38, -0.19), Basis(Vector3.RIGHT, 1.25))  # its lid
	_b("night", Vector3(-0.19, 0.12, -0.12), Vector3(0.19, 0.14, 0.12))
	_b("white", Vector3(-0.09, 0.1, 0.14), Vector3(0.09, 0.16, 0.15))
	_b("white", Vector3(-0.03, 0.04, 0.14), Vector3(0.03, 0.22, 0.15))
	box = _thing(_s, "cell")
	for i in 5:
		var one := _syringe(box)
		one.position = Vector3(-0.14 + 0.07 * i, 0.25, 0.02)
		one.basis = Basis(Vector3.RIGHT, -PI / 2 + 0.12).scaled(Vector3.ONE * 1.1)
		_full.append(one)
	for i in 5:  # and where they lie when they are empty
		var used := _syringe(rooms["cell"], 0.0)
		used.position = [Vector3(-0.35, 0.022, -0.75), Vector3(0.75, 0.022, -0.35), Vector3(0.7, 0.022, -2.35), Vector3(-0.35, 0.022, -2.6), Vector3(0.1, 0.022, -1.2)][i]
		used.rotation = Vector3(0, 0.9 + i * 1.7, 0)
		_used.append(used)
	box.position = Vector3(2.9, 0.85, -3.6)
	box.rotation.y = -0.9
	_lamp(box, Vector3(0, 0.45, 0.2), 2.6, 0.9, Color(0.25, 1.0, 0.45), false)


func _c1() -> void:
	_open()
	_way(2.3, -9.0, -31.0)
	_gap(2.3, -31.15, 1.75)
	_table(-14.9, 1.95, 0.85, 0.9)
	_table(-19.3, 1.95, 0.8, 0.8)
	_b("crate", Vector3(1.5, 0.85, -15.2), Vector3(1.85, 1.1, -14.7))
	_b("stone", Vector3(-2.3, 0, DIVE - 0.2), Vector3(2.3, 0.7, DIVE + 0.2))  # a half built wall: over it in a dive
	_b("rust", Vector3(-2.3, 0.7, DIVE - 0.24), Vector3(2.3, 0.76, DIVE + 0.24))
	# The alley between the two houses.
	_b("night", Vector3(-9, -9, -35.2), Vector3(9, -8.8, -31.3))
	for q: float in [-1.0, 1.0]:
		_b("night", Vector3(q * 1.9, -9, -31.4), Vector3(q * 9, 7, -31.3))
		_b("night", Vector3(q * 1.9, -9, -35.2), Vector3(q * 9, 7, -35.1))
	_b("night", Vector3(-1.9, 3.0, -31.4), Vector3(1.9, 7, -31.3))
	_b("night", Vector3(-1.9, -9, -31.4), Vector3(1.9, -0.3, -31.3))
	_b("night", Vector3(-1.9, -9, -35.2), Vector3(1.9, -0.3, -35.1))
	var n := _close("c1")
	_lamp(n, Vector3(0, 2.9, -13.0), 7.0, 1.3)
	_lamp(n, Vector3(0, 2.9, -21.0), 7.0, 1.4)
	_lamp(n, Vector3(0, 2.9, -28.5), 6.0, 1.2)
	_lamp(n, Vector3(0, 3.6, -33.2), 6.0, 1.2, Color(0.5, 0.65, 1.0), false)


func _c2() -> void:
	_open()
	_way(2.4, -35.2, -74.0)
	_gap(2.4, -35.3, 1.75)
	_gap(2.4, -46.0, 1.7)
	for i in 4:
		for q: float in [-1.0, 1.0]:
			var z := -51.0 - i * 5.6
			_b("wood", Vector3(q * 2.4, 0, z - 0.6), Vector3(q * 2.32, 2.3, z + 0.6))
	_b("crate", Vector3(-2.35, 0, -40.0), Vector3(-1.7, 0.7, -39.2))
	var n := _close("c2")
	for z: float in [-40.0, -50.0, -59.0, -68.0]:
		_lamp(n, Vector3(0, 2.9, z), 7.0, 1.3)


func _dine() -> void:
	_open()
	var h := 5.0
	_way(7.0, -74.0, -112.0, 0.0, h, "rich", "marble")
	_gap(7.0, -74.0, 1.75, 0.0, h, 2.9, "rich")
	_gap(7.0, -112.0, 1.75, 0.0, h, 2.9, "rich")
	for t: Array in [[0.1, -84.0, -97.0, 0.65], [3.2, -91.0, -98.0, 0.6], [-4.4, -83.0, -100.0, 0.7]]:
		_b("wood", Vector3(t[0] - t[3], TABLE_Y - 0.07, t[2]), Vector3(t[0] + t[3], TABLE_Y, t[1]))
		_b("cloth2", Vector3(t[0] - 0.25, TABLE_Y, t[2]), Vector3(t[0] + 0.25, TABLE_Y + 0.008, t[1]))
		var legs := int((t[1] - t[2]) / 3.0)
		for k in legs + 1:
			for q: float in [-1.0, 1.0]:
				_b("wood", Vector3(t[0] + q * (t[3] - 0.1) - 0.05, 0, lerpf(t[1] - 0.1, t[2] + 0.1, float(k) / legs) - 0.05), Vector3(t[0] + q * (t[3] - 0.1) + 0.05, TABLE_Y - 0.07, lerpf(t[1] - 0.1, t[2] + 0.1, float(k) / legs) + 0.05))
		for k in int((t[1] - t[2]) / 1.3):  # plates and candles at the sides
			var z := float(t[1]) - 0.8 - k * 1.3
			for q: float in [-1.0, 1.0]:
				_s.cyl("white", 0.12, 0.015, Vector3(t[0] + q * (t[3] - 0.16), TABLE_Y + 0.01, z), "y", 12)
	for q: float in [-1.0, 1.0]:
		for k in 5:
			_s.cyl("stone", 0.3, h, Vector3(q * 6.3, h / 2, -78.0 - k * 7.5), "y", 12)
	var n := _close("dine")
	_lamp(n, Vector3(0, 4.2, -80.0), 10.0, 1.4)
	_lamp(n, Vector3(0, 4.2, -91.0), 10.0, 1.5)
	_lamp(n, Vector3(0, 4.2, -102.0), 10.0, 1.4)
	_lamp(n, Vector3(5.0, 3.0, -96.0), 7.0, 0.9)
	_lamp(n, Vector3(-5.0, 3.0, -96.0), 7.0, 0.9)


## The scene with the RPG: a hallway of his own, the friends in another one beside it, the street between two houses, and the
## rooms behind the wall that the rocket opens (they end at the door of the glass hall). In the same place as the dining
## hall: never shown together.
const EDGE := -58.0
const TORN := [-2.6, 8.6, 5.0]   # x from, to, height
const BURNING := [-84.0, -92.0, -100.5]

func _solo() -> void:
	_open()
	_b("floor", Vector3(-1.6, -0.3, EDGE), Vector3(1.6, 0, 3.0))
	_b("stone", Vector3(-1.6, 3.2, EDGE), Vector3(1.6, 3.4, 3.0))
	_b("wall", Vector3(1.6, -0.3, EDGE), Vector3(1.9, 3.2, 3.0))
	for z: Array in [[3.0, -25.8], [-28.2, EDGE]]:
		_b("wall", Vector3(-1.9, -0.3, z[1]), Vector3(-1.6, 3.2, z[0]))
		_b("wood", Vector3(-1.6, 0, z[1]), Vector3(-1.56, 0.16, z[0]))
	_b("wood", Vector3(1.56, 0, EDGE), Vector3(1.6, 0.16, 3.0))
	_b("wall", Vector3(-1.9, 2.7, -28.2), Vector3(-1.6, 3.2, -25.8))
	_b("floor", Vector3(-5.0, -0.3, -28.4), Vector3(-1.6, 0, -25.6))  # where he comes from
	_b("stone", Vector3(-5.0, 3.2, -28.4), Vector3(-1.9, 3.4, -25.6))
	_b("wall", Vector3(-5.2, 0, -28.4), Vector3(-5.0, 3.2, -25.6))
	_b("wall", Vector3(-5.0, 0, -28.6), Vector3(-1.9, 3.2, -28.4))
	_b("wall", Vector3(-5.0, 0, -25.6), Vector3(-1.9, 3.2, -25.4))
	for k in 7:  # doors
		for q: float in [-1.0, 1.0]:
			if not (q < 0.0 and (k == 3 or k == 4)):
				_b("wood", Vector3(minf(q * 1.6, q * 1.55), 0, -5.0 - k * 7.4 - q), Vector3(maxf(q * 1.6, q * 1.55), 2.3, -4.0 - k * 7.4 - q))
	for k in 12:
		_s.cyl("iron", 0.03, 5.0, Vector3(-1.57, 2.95 - 0.09 * (k % 2), 0.5 - k * 5.0), "z", 6)
	# The friends' hallway beside it.
	_b("floor", Vector3(4.2, -0.3, EDGE), Vector3(8.2, 0, -20.0))
	_b("stone", Vector3(4.2, 3.2, EDGE), Vector3(8.2, 3.4, -20.0))
	_b("wall", Vector3(3.9, -0.3, EDGE), Vector3(4.2, 3.2, -20.0))
	_b("wall", Vector3(8.2, -0.3, EDGE), Vector3(8.5, 3.2, -20.0))
	_b("wall", Vector3(4.2, 0, -20.0), Vector3(8.2, 3.2, -19.8))
	var n := _close("solo")
	for k in 6:
		_lamp(n, Vector3(0, 2.95, -4.0 - k * 10.0), 7.0, 1.2, Color(1.0, 0.72, 0.4) if k % 2 == 0 else Color(1.0, 0.5, 0.28))
	_lamp(n, Vector3(6.2, 2.95, -54.0), 9.0, 1.6)
	_lamp(n, Vector3(-3.6, 2.6, -27.0), 5.0, 1.3, Color(1.0, 0.3, 0.18))
	_open()  # the grate that falls behind him
	for k in 13:
		_s.cyl("iron", 0.03, 3.1, Vector3(-1.5 + k * 0.25, 1.55, 0), "y", 6)
	for y: float in [0.1, 1.1, 2.1, 3.0]:
		_b("iron", Vector3(-1.58, y, -0.03), Vector3(1.58, y + 0.09, 0.03))
	_grate = _thing(_s, "solo")
	_grate.position = Vector3(0, 3.2, GRATE_Z)

	# The street between the houses.
	_open()
	for x: Array in [[-18.0, -1.6], [1.6, 4.2], [8.2, 20.0]]:
		_b("night", Vector3(x[0], -0.3, EDGE - 0.05), Vector3(x[1], 3.2, EDGE + 0.3))
	_b("night", Vector3(-18.0, 3.2, EDGE - 0.05), Vector3(20.0, 16.0, EDGE + 0.3))
	_b("night", Vector3(-18.0, -26.0, EDGE - 0.05), Vector3(20.0, -0.3, EDGE + 0.3))
	_b("stone", Vector3(-1.9, -0.3, EDGE - 0.35), Vector3(1.9, 0.0, EDGE))
	_b("stone", Vector3(3.9, -0.3, EDGE - 0.35), Vector3(8.5, 0.0, EDGE))
	var z := -72.0
	_b("night", Vector3(-18.0, -26.0, z - 0.3), Vector3(TORN[0], 16.0, z))
	_b("night", Vector3(TORN[1], -26.0, z - 0.3), Vector3(20.0, 16.0, z))
	_b("night", Vector3(TORN[0], TORN[2], z - 0.3), Vector3(TORN[1], 16.0, z))
	_b("night", Vector3(TORN[0], -26.0, z - 0.3), Vector3(TORN[1], -0.02, z))
	_b("tar", Vector3(-18.0, -26.3, z), Vector3(20.0, -26.0, EDGE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k in 40:
		var on_b := k % 2 == 0
		var x := rng.randf_range(-16.0, 18.0)
		var y := float(rng.randi_range(-6, 3)) * 3.6 + 1.0
		if y > -2.0 and y < 5.4 and x > -4.0 and x < 10.0:
			continue
		var zz := z + 0.01 if on_b else EDGE - 0.07
		_b("lit" if rng.randf() < 0.4 else "pane", Vector3(x - 0.5, y, zz - 0.02), Vector3(x + 0.5, y + 1.4, zz + 0.02))
	for y: float in [-3.6, 5.4]:
		_b("stone", Vector3(-18.0, y, z), Vector3(20.0, y + 0.18, z + 0.22))
	for q: float in [-1.0, 1.0]:  # the torn edge of the hole, inside the wall as long as it stands
		for k in 17:
			var far := rng.randf_range(0.1, 0.75)
			var e: float = TORN[0] if q < 0.0 else TORN[1]
			_b("brick", Vector3(minf(e, e - q * far), k * 0.295, z - 0.27), Vector3(maxf(e, e - q * far), k * 0.295 + 0.28, z - 0.03))
	for k in 36:
		_b("brick", Vector3(TORN[0] + k * 0.31, TORN[2] - rng.randf_range(0.08, 0.7), z - 0.27), Vector3(TORN[0] + k * 0.31 + 0.3, TORN[2], z - 0.03))
	var g := _close("gap")
	for x: float in [-2.6, 9.2]:  # lamps on the wall beside both ways out
		_lamp(g, Vector3(x, 3.6, EDGE - 0.6), 12.0, 2.2, Color(1.0, 0.66, 0.36))
	_lamp(g, Vector3(2.0, 6.5, -66.0), 14.0, 1.5, Color(0.6, 0.72, 1.0), false)
	_lamp(g, Vector3(-9, -2.0, -65.0), 16.0, 1.2, Color(0.55, 0.68, 1.0), false)
	_lamp(g, Vector3(12, 4.0, -65.0), 16.0, 1.1, Color(0.55, 0.68, 1.0), false)

	# The rooms that burn.
	_open()
	var x0 := -3.0
	var x1 := 9.0
	var h := 5.0
	_b("marble", Vector3(x0, -0.3, -112.0), Vector3(x1, 0, z - 0.3))
	_b("stone", Vector3(x0, h, -112.0), Vector3(x1, h + 0.2, z - 0.3))
	_b("wall", Vector3(x0 - 0.3, 0, -112.0), Vector3(x0, h, z - 0.3))
	_b("wall", Vector3(x1, 0, -112.0), Vector3(x1 + 0.3, h, z - 0.3))
	_b("wall", Vector3(x0, 0, -112.0), Vector3(-1.4, h, -111.7))
	_b("wall", Vector3(1.4, 0, -112.0), Vector3(x1, h, -111.7))
	_b("wall", Vector3(-1.4, 2.8, -112.0), Vector3(1.4, h, -111.7))
	for e: Array in [[-1.52, -1.4], [1.4, 1.52]]:
		_b("wood", Vector3(e[0], 0, -112.0), Vector3(e[1], 2.9, -111.64))
	_b("wood", Vector3(-1.52, 2.8, -112.0), Vector3(1.52, 2.92, -111.64))
	for k in BURNING.size():  # a fallen beam on boxes, a long table, a cupboard on its side
		var at_: float = BURNING[k]
		_b(["rust", "wood", "wood"][k], Vector3(-2.6, 0.62, at_ - 0.36), Vector3(5.4, 0.82, at_ + 0.36))
		for x: float in [-2.3, -0.9, 0.7, 2.1, 3.6, 5.0]:
			_b(["crate", "wood", "rust"][k], Vector3(x - (0.42 if k != 1 else 0.07), 0, at_ - 0.3), Vector3(x + (0.42 if k != 1 else 0.07), 0.62, at_ + 0.3))
	for e: Array in [[7.2, -80.0, 1.5, 0.9], [-2.3, -88.0, 0.9, 1.1], [7.6, -95.5, 1.8, 1.3], [-2.3, -104.5, 1.0, 1.4], [5.6, -107.0, 2.0, 1.0]]:
		_b("crate", Vector3(e[0] - e[2] / 2, 0, e[1] - 0.6), Vector3(e[0] + e[2] / 2, e[3], e[1] + 0.6))
	for e: Array in [[6.4, -84.5, 0.55, 0.5], [7.0, -100.0, -0.5, 0.4]]:  # beams that hang down from the ceiling
		_s.box("rust", Vector3(0.3, 5.6, 0.3), Vector3(e[0], 2.55, e[1]), Basis(Vector3.BACK, e[2]) * Basis(Vector3.RIGHT, e[3]))
	for k in 5:
		_b("rust", Vector3(x0, h - 0.3, -76.0 - k * 7.5), Vector3(x1, h, -75.7 - k * 7.5))
	var f_ := _close("fire")
	for k in BURNING.size():
		var at_: float = BURNING[k]
		D23Rpg.fire(f_, Vector3(-1.9, 0.8, at_ - 0.1), 1.0, 0.8)   # beside where they go over it, and under it
		D23Rpg.fire(f_, Vector3(3.6, 0.8, at_), 3.2, 1.0)
		D23Rpg.fire(f_, Vector3(0.3, 0.1, at_ - 0.05), 1.8, 0.55)
		_lamp(f_, Vector3(2.6, 1.7, at_ + 0.4), 9.5, 1.9, Color(1.0, 0.45, 0.14), false)
	for e: Array in [[7.2, 0.9, -80.0, 1.4], [-2.3, 1.1, -88.0, 0.9], [7.6, 1.3, -95.5, 1.7], [-2.3, 1.4, -104.5, 1.0], [5.6, 1.0, -107.0, 1.8]]:
		D23Rpg.fire(f_, Vector3(e[0], e[1], e[2]), e[3], 1.35)
	for e: Array in [[-2.2, 0.0, -73.0, 0.8], [8.0, 0.0, -73.2, 1.2]]:
		D23Rpg.fire(f_, Vector3(e[0], e[1], e[2]), e[3], 1.1)
	_lamp(f_, Vector3(3.0, 3.2, -76.0), 11.0, 1.6, Color(1.0, 0.5, 0.2), false)
	_lamp(f_, Vector3(0.5, 2.6, -107.5), 8.0, 1.3, Color(1.0, 0.5, 0.2), false)


const GRATE_Z := -13.0
var _grate: Node3D

## The grate s seconds after it was let go.
func grate(s: float) -> void:
	var y := 3.15 - 9.0 * s * s if s > 0.0 else 3.15
	if y < 0.0:
		y = 0.12 * absf(sin((s - 0.59) * 16.0)) * exp(-(s - 0.59) * 9.0)
	_grate.position.y = y


func _glass_hall() -> void:
	_open()
	_b("floor", Vector3(-2.2, -0.3, -138.0), Vector3(2.2, 0, -112.0))
	_b("stone", Vector3(-2.2, 3.2, -138.0), Vector3(2.2, 3.4, -112.0))
	for z: Array in [[-112.0, -124.4], [-127.6, -138.0]]:
		_b("wall", Vector3(-2.5, 0, z[1]), Vector3(-2.2, 3.2, z[0]))
	_b("wall", Vector3(-2.5, 2.95, -127.6), Vector3(-2.2, 3.2, -124.4))
	_b("floor", Vector3(-8, -0.3, -127.8), Vector3(-2.2, 0, -124.2))
	_b("stone", Vector3(-8, 3.2, -127.8), Vector3(-2.5, 3.4, -124.2))
	_b("wall", Vector3(-8.2, 0, -127.8), Vector3(-8, 3.2, -124.2))
	_b("wall", Vector3(-8, 0, -128.0), Vector3(-2.5, 3.2, -127.8))
	_b("wall", Vector3(-8, 0, -124.2), Vector3(-2.5, 3.2, -124.0))
	var teeth := RandomNumberGenerator.new()  # the torn edge of the hole (inside the wall as long as it stands)
	teeth.seed = 11
	for q: float in [-1.0, 1.0]:
		for k in 12:
			var far := teeth.randf_range(0.05, 0.42)
			var edge := -126.0 + q * 1.6
			_b("brick", Vector3(-2.47, k * 0.245, minf(edge, edge - q * far)), Vector3(-2.23, k * 0.245 + 0.235, maxf(edge, edge - q * far)))
	for k in 11:
		_b("brick", Vector3(-2.47, 2.95 - teeth.randf_range(0.05, 0.4), -127.6 + k * 0.29), Vector3(-2.23, 2.95, -127.6 + k * 0.29 + 0.28))
	_b("wall", Vector3(2.2, 0, -117.0), Vector3(2.5, 3.2, -112.0))
	_b("wall", Vector3(2.2, 0, -138.0), Vector3(2.5, 3.2, -135.0))
	for k in 7:
		_b("iron", Vector3(2.2, 0, -117.0 - k * 3.0 - 0.05), Vector3(2.32, 3.2, -117.0 - k * 3.0 + 0.05))
	_b("iron", Vector3(2.2, 3.0, -135.0), Vector3(2.32, 3.2, -117.0))
	for k in 6:
		if k != 3 and k != 2:
			_b("pane", Vector3(2.25, 0, -120.0 - k * 3.0), Vector3(2.27, 3.0, -117.0 - k * 3.0))
	# The night on the other side of the glass, and the drop at the end.
	_b("night", Vector3(24, -26, -170), Vector3(24.2, 9, -95))
	_b("night", Vector3(2.5, -26.2, -170), Vector3(24, -26, -95))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 22:
		var p := Vector3(23.9, rng.randf_range(-20, 7), rng.randf_range(-165, -100))
		_b("lit", p - Vector3(0, 0.6, 0.45), p + Vector3(0.05, 0.6, 0.45))
	_b("night", Vector3(-9, -9, -143.4), Vector3(2.5, -8.8, -138.0))
	for q: float in [-1.0, 1.0]:
		_b("night", Vector3(q * 4.6, -9, -143.5), Vector3(q * 12, 7, -143.4))
	var n := _close("glass")
	_lamp(n, Vector3(-0.5, 3.0, -115.0), 7.0, 1.2)
	_lamp(n, Vector3(-0.5, 3.0, -124.0), 7.0, 1.3)
	_lamp(n, Vector3(-0.5, 3.0, -133.0), 7.0, 1.2)
	_lamp(n, Vector3(4.6, 2.0, -127.0), 9.0, 1.5, Color(0.5, 0.65, 1.0), false)


func _lab() -> void:
	_open()
	_way(4.6, -143.5, -200.0, 0.0, 3.6, "lab", "lab")
	_b("lab", Vector3(-4.6, 3.0, -143.7), Vector3(4.6, 3.6, -143.5))
	for z: float in BENCHES:
		var half := 0.75 if z == BENCHES[5] else 0.3 if z == BENCHES[3] else 0.45
		_b("white", Vector3(-3.7, 0.78, z - half), Vector3(3.7, 0.85, z + half))
		_b("iron", Vector3(-3.6, 0, z - half + 0.1), Vector3(3.6, 0.78, z + half - 0.1))
		for x: float in [-3.4, -3.1, 3.2, 3.45]:
			_s.cyl("pane", 0.05, 0.2, Vector3(x, 0.95, z), "y", 8)
			_s.cyl("green", 0.04, 0.08, Vector3(x, 0.89, z), "y", 8)
	for q: float in [-1.0, 1.0]:
		for k in 12:
			var z := -146.5 - k * 4.4
			_b("iron", Vector3(q * 4.6, 0, z - 1.6), Vector3(q * 4.2, 2.2, z))
			for y: float in [0.7, 1.3, 1.9]:
				_b("green" if k % 3 == 0 else "white", Vector3(q * 4.19, y, z - 1.2), Vector3(q * 4.17, y + 0.2, z - 0.9))
	var n := _close("lab")
	for z: float in [-148.0, -157.0, -166.0, -175.0, -184.0, -194.0]:
		_lamp(n, Vector3(0, 3.35, z), 8.0, 1.2, Color(0.7, 1.0, 0.85))


func _yard() -> void:
	_open()
	var top := 5.0
	_b("marble", Vector3(-10, Y1 - 0.3, -250.0), Vector3(10, Y1, -200.0))
	_b("stone", Vector3(-10, top, -250.0), Vector3(10, top + 0.3, -200.0))
	for q: float in [-1.0, 1.0]:
		_b("rich", Vector3(q * 10, Y1, -250.0), Vector3(q * 10.3, top, -200.0))
		_b("rich", Vector3(q * 4.6, Y1, -200.2), Vector3(q * 10, top, -200.0))
		_b("rich", Vector3(q * 1.5, Y1, -250.3), Vector3(q * 10, top, -250.0))
		for k in 6:
			_s.cyl("stone", 0.4, top - Y1, Vector3(q * 7.8, (top + Y1) / 2, -206.0 - k * 7.5), "y", 14)
			_b("stone", Vector3(q * 7.8 - 0.55, Y1, -206.0 - k * 7.5 - 0.55), Vector3(q * 7.8 + 0.55, Y1 + 0.5, -206.0 - k * 7.5 + 0.55))
	_b("rich", Vector3(-4.6, Y1, -200.2), Vector3(4.6, -0.3, -200.0))
	_b("rich", Vector3(-4.6, 3.6, -200.2), Vector3(4.6, top, -200.0))
	_b("wall", Vector3(-1.5, Y1, -250.3), Vector3(1.5, Y2, -250.0))
	_b("stone", Vector3(-1.5, Y2 - 0.2, -250.34), Vector3(1.5, Y2, -249.94))
	_b("rich", Vector3(-1.5, Y2 + 3.4, -250.3), Vector3(1.5, top, -250.0))
	var n := _close("yard")
	_lamp(n, Vector3(-6.5, -3.0, -208.0), 13.0, 1.5)
	_lamp(n, Vector3(6.5, -3.0, -220.0), 13.0, 1.5)
	_lamp(n, Vector3(-6.5, -3.0, -232.0), 13.0, 1.5)
	_lamp(n, Vector3(6.5, -3.0, -243.0), 13.0, 1.5)
	_lamp(n, Vector3(0, -4.0, -238.0), 9.0, 1.0, Color(1.0, 0.45, 0.25), false)


func _shaft() -> void:
	_open()
	_b("floor", Vector3(-1.5, Y2 - 0.3, -254.0), Vector3(1.5, Y2, -250.0))
	for q: float in [-1.0, 1.0]:
		_b("wall", Vector3(q * 1.5, Y2, -254.0), Vector3(q * 1.8, 11.0, -250.3))
	_b("wall", Vector3(-1.8, Y2 + 3.4, -250.6), Vector3(1.8, 11.0, -250.3))
	_b("wall", Vector3(-1.5, Y2, -254.3), Vector3(1.5, Y3, -254.0))
	_b("stone", Vector3(-1.5, Y3 - 0.2, -254.3), Vector3(1.5, Y3, -253.94))
	_b("stone", Vector3(-1.8, 11.0, -254.3), Vector3(1.8, 11.2, -250.3))
	for k in 5:
		_b("iron", Vector3(-1.5, Y2 + 2.0 + k * 1.9, -250.62), Vector3(1.5, Y2 + 2.1 + k * 1.9, -250.58))
	# The upper corridor and its high step.
	_way(2.2, -254.3, -272.0, Y3, 7.0)
	for q: float in [-1.0, 1.0]:
		_b("wall", Vector3(q * 1.5, Y3, -254.4), Vector3(q * 2.2, Y3 + 7.0, -254.2))
	_b("wall", Vector3(-1.5, 11.0, -254.4), Vector3(1.5, Y3 + 7.0, -254.2))
	_b("wall", Vector3(-2.2, Y3, -272.3), Vector3(2.2, Y4, -272.0))
	_b("stone", Vector3(-2.2, Y4 - 0.2, -272.34), Vector3(2.2, Y4, -271.94))
	_s.cyl("iron", 0.03, 4.4, GIANT, "x", 10)  # the bar he goes round
	for q: float in [-1.0, 1.0]:
		_s.cyl("rust", 0.1, 0.06, GIANT + Vector3(q * 2.17, 0, 0), "x", 12)
	var n := _close("shaft")
	_lamp(n, Vector3(0, Y2 + 2.6, -250.9), 6.0, 1.3)
	_lamp(n, Vector3(0, 2.0, -250.9), 7.0, 1.3)
	_lamp(n, Vector3(0, 9.6, -251.2), 7.0, 1.3)
	_lamp(n, Vector3(1.4, Y3 + 4.6, -259.5), 8.0, 1.4)
	_lamp(n, Vector3(-1.4, Y3 + 3.4, -267.5), 8.0, 1.4)


func _balcony() -> void:
	_open()
	_way(2.2, -272.3, -280.0, Y4, 3.5)
	_gap(2.2, -280.0, 1.75, Y4, 3.5, 2.9)
	_b("stone", Vector3(-3.4, Y4 - 0.35, -284.2), Vector3(3.4, Y4, -280.0))
	_b("stone", Vector3(-3.4, Y4 + 0.78, -284.2), Vector3(3.4, Y4 + 0.9, -283.95))
	for k in 18:
		_s.cyl("stone", 0.05, 0.8, Vector3(-3.2 + k * 0.376, Y4 + 0.4, -284.08), "y", 6)
	for q: float in [-1.0, 1.0]:
		_b("stone", Vector3(q * 3.4, Y4 + 0.78, -284.2), Vector3(q * 3.2, Y4 + 0.9, -280.0))
		_b("night", Vector3(q * 1.9, GROUND, -280.2), Vector3(q * 12, 20, -280.0))
	_b("night", Vector3(-1.9, GROUND, -280.2), Vector3(1.9, Y4 - 0.35, -280.0))
	_b("night", Vector3(-1.9, Y4 + 3.0, -280.2), Vector3(1.9, 20, -280.0))
	var n := _close("balcony")
	_lamp(n, Vector3(0, Y4 + 3.0, -276.0), 7.0, 1.3)
	_lamp(n, Vector3(1.6, Y4 + 2.7, -280.6), 5.0, 0.8)


## The house wall they climb: a stone ledge every 3 m from 11.5 up to the roof.
func _front() -> void:
	_open()
	_b("night", Vector3(-14, GROUND, -291.4), Vector3(14, YR, -291.0))
	for k in 8:
		var y := 11.5 + k * 3.2
		if y < YR - 1.0:
			_b("stone", Vector3(-14, y - 0.22, -291.0), Vector3(14, y, -290.74))
			for j in 7:
				var x := -12.0 + j * 4.0
				_b("wood", Vector3(x - 0.7, y + 0.35, -291.0), Vector3(x + 0.7, y + 2.5, -290.95))
				_b("lit" if (j * 5 + k * 3) % 7 == 0 else "black", Vector3(x - 0.6, y + 0.45, -290.95), Vector3(x + 0.6, y + 2.4, -290.93))
	_b("stone", Vector3(-14, YR - 0.4, -291.0), Vector3(14, YR, -290.7))
	var n := _close("front")
	_lamp(n, Vector3(3.0, 17.5, -286.5), 11.0, 1.1, Color(0.6, 0.72, 1.0), false)
	_lamp(n, Vector3(-3.0, 31.5, -286.5), 11.0, 1.1, Color(0.6, 0.72, 1.0), false)


func _roof() -> void:
	_open()
	_b("tar", Vector3(-14, YR - 0.4, -336.0), Vector3(14, YR, -291.0))
	_b("night", Vector3(-14, GROUND, -336.0), Vector3(14, YR - 0.4, -291.4))
	for q: float in [-1.0, 1.0]:
		_b("stone", Vector3(q * 14, YR, -336.0), Vector3(q * 13.6, YR + 0.6, -291.0))
		_b("stone", Vector3(q * 3.0, YR, -336.0), Vector3(q * 14, YR + 1.1, -335.6))
	_b("stone", Vector3(-3.0, YR, -336.0), Vector3(3.0, YR + WALL_H, -335.6))
	for c: Array in [[-7.0, -302.0, 3.0, 1.6], [6.5, -310.0, 2.4, 2.0], [-6.0, -323.0, 2.0, 1.3], [8.0, -326.0, 3.2, 2.4]]:
		_b("stone", Vector3(c[0] - c[2] / 2, YR, c[1] - c[2] / 2), Vector3(c[0] + c[2] / 2, YR + c[3], c[1] + c[2] / 2))
		_b("iron", Vector3(c[0] - c[2] / 2 + 0.2, YR + c[3], c[1] - 0.3), Vector3(c[0] + c[2] / 2 - 0.2, YR + float(c[3]) + 0.25, c[1] + 0.3))
	_b("iron", Vector3(-14, YR + 0.3, -314.2), Vector3(14, YR + 0.45, -314.0))  # a pipe across
	for k in 8:
		_b("iron", Vector3(-13 + k * 3.7, YR, -314.2), Vector3(-12.85 + k * 3.7, YR + 0.3, -314.0))
	_s.cyl("iron", 0.05, 6.0, Vector3(9.5, YR + 3.0, -298.0), "y", 6)
	_b("red", Vector3(9.4, YR + 6.0, -298.1), Vector3(9.6, YR + 6.2, -297.9))
	_close("roof")


## One lattice girder from z0 to z1: two lower beams, one upper, struts between.
func _lattice(z0: float, z1: float, y: float, half: float, high: float) -> void:
	for q: float in [-1.0, 1.0]:
		_b("steel", Vector3(q * half - 0.07, y - 0.16, z1), Vector3(q * half + 0.07, y - 0.02, z0))
		_b("steel", Vector3(q * half - 0.05, y + high - 0.1, z1), Vector3(q * half + 0.05, y + high, z0))
	var m := maxi(int((z0 - z1) / 2.4), 1)
	var step := (z0 - z1) / m
	for k in m:
		var z := z0 - k * step
		for q: float in [-1.0, 1.0]:
			_rod(Vector3(q * half, y - 0.1, z), Vector3(q * half, y + high, z - step / 2), 0.035)
			_rod(Vector3(q * half, y + high, z - step / 2), Vector3(q * half, y - 0.1, z - step), 0.035)
		_rod(Vector3(-half, y - 0.1, z), Vector3(half, y - 0.1, z - step), 0.03)


func _rod(a: Vector3, z: Vector3, r: float, mat := "steel") -> void:
	var d := z - a
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	_s.box(mat, Vector3(r * 2, r * 2, d.length()), (a + z) / 2.0, Basis.looking_at(d, up))


## A building crane way up in the sky: they run along its arm.
func _crane() -> void:
	_open()
	_lattice(JIB[0], JIB[1], YJ, 1.15, 1.0)
	for z: Array in [[JIB[0], JIB_GAP[0]], [JIB_GAP[1], HOLE2[0]], [HOLE2[1], JIB[1]]]:  # the planks they run on
		_b("crate", Vector3(-0.95, YJ - 0.07, z[1]), Vector3(0.95, YJ, z[0]))
	for k in 5:  # what is left of them at the gap
		_s.box("crate", Vector3(0.3, 0.05, 0.6 + 0.2 * (k % 3)), Vector3(-0.8 + k * 0.4, YJ - 0.06 - 0.03 * (k % 2), JIB_GAP[0] - 0.15), Basis(Vector3.RIGHT, 0.25))
		_s.box("crate", Vector3(0.3, 0.05, 0.4 + 0.15 * (k % 3)), Vector3(-0.8 + k * 0.4, YJ - 0.05, JIB_GAP[1] + 0.1), Basis(Vector3.RIGHT, -0.12))
	for z: float in BARS:  # two scaffold bars over the hole
		_s.cyl("iron", 0.03, 2.5, Vector3(0, YJ + BAR_H, z), "x", 10)
		for q: float in [-1.0, 1.0]:
			_b("steel", Vector3(q * 1.15 - 0.05, YJ + 0.9, z - 0.05), Vector3(q * 1.15 + 0.05, YJ + BAR_H + 0.1, z + 0.05))
	# The mast below, the cab beside it, the top with its cables.
	var mz := -362.0
	for q: float in [-1.0, 1.0]:
		for u: float in [-1.0, 1.0]:
			_b("steel", Vector3(q * 1.1 - 0.1, GROUND, mz + u * 1.1 - 0.1), Vector3(q * 1.1 + 0.1, YJ - 0.2, mz + u * 1.1 + 0.1))
			_rod(Vector3(q * 1.5, YJ, mz + u * 1.2), Vector3(q * 0.35, YJ + 9.0, mz), 0.08)
	for k in 23:
		var y := YJ - 0.6 - k * 3.0
		for q: float in [-1.0, 1.0]:
			_rod(Vector3(q * 1.1, y, mz - 1.1), Vector3(q * 1.1, y - 3.0, mz + 1.1), 0.045)
			_rod(Vector3(-1.1, y, mz + q * 1.1), Vector3(1.1, y - 3.0, mz + q * 1.1), 0.045)
	_b("steel", Vector3(-0.4, YJ + 8.8, mz - 0.3), Vector3(0.4, YJ + 9.2, mz + 0.3))
	_b("red", Vector3(-0.12, YJ + 9.2, mz - 0.12), Vector3(0.12, YJ + 9.45, mz + 0.12))
	for q: float in [-1.0, 1.0]:
		_rod(Vector3(q * 0.35, YJ + 9.0, mz), Vector3(q * 1.15, YJ + 1.0, JIB[1] + 14.0), 0.03, "iron")
		_rod(Vector3(q * 0.35, YJ + 9.0, mz), Vector3(q * 1.15, YJ + 1.0, JIB[0] - 2.0), 0.03, "iron")
	_b("steel", Vector3(1.5, YJ - 1.4, mz - 1.0), Vector3(3.1, YJ + 0.9, mz + 1.0))
	_b("lit", Vector3(1.7, YJ - 0.4, mz - 1.03), Vector3(2.9, YJ + 0.7, mz - 1.0))
	_b("red", Vector3(1.0, YJ + 1.0, JIB[1] + 0.1), Vector3(1.3, YJ + 1.2, JIB[1] + 0.3))
	var n := _close("crane")
	for z: float in [-344.0, -356.0, -370.0, -377.0, -400.0, -414.0]:
		_lamp(n, Vector3(1.3, YJ + 1.5, z), 10.0, 1.3, Color(1.0, 0.6, 0.3), false)
	# The load that swings across: a bundle of beams on two cables, 1.3 m over the planks.
	_open()
	for k in 3:
		_b("rust", Vector3(-3.4, 1.35 + 0.24 * (k / 2), -0.35 + 0.36 * (k % 2)), Vector3(3.4, 1.57 + 0.24 * (k / 2), -0.05 + 0.36 * (k % 2)))
	for q: float in [-1.0, 1.0]:
		_rod(Vector3(q * 2.4, 1.6, 0), Vector3(0, 6.0, 0), 0.02, "iron")
	_rod(Vector3(0, 6.0, 0), Vector3(0, 24.0, 0), 0.025, "iron")
	_girder = Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = _s.mesh(_mats)
	m.position.y = -24.0
	_girder.add_child(m)
	n.add_child(_girder)
	_girder.position = Vector3(0, YJ + 24.0, GIRDER)


## side: how far it is swung out (radians).
func girder(side: float) -> void:
	_girder.rotation = Vector3(0, 0, side)


## On the bent lower edge of the glass roof, u 0 .. 1: [place, how steep in degrees].
static func lip(u: float) -> Array:
	var f0 := -atan2(YS - YE, SLOPE[0] - SLOPE[1])
	var f := lerpf(f0, deg_to_rad(LIP_END), u)
	return [Vector3(0, YE + LIP_R * (cos(f0) - cos(f)), SLOPE[1] - LIP_R * (sin(f) - sin(f0))), rad_to_deg(f)]


func _slope() -> void:
	_open()
	var w := 7.0
	_b("tar", Vector3(-w, YS - 0.4, SLOPE[0]), Vector3(w, YS, -429.0))
	# A deep room under the glass: guards fall into it.
	_b("night", Vector3(-w, GROUND, -463.0), Vector3(w, SLOPE_FLOOR, -429.0))
	_b("night", Vector3(-w, SLOPE_FLOOR, SLOPE[0]), Vector3(w, YS - 0.4, -429.0))
	_b("marble", Vector3(-w + 0.3, SLOPE_FLOOR, -462.7), Vector3(w - 0.3, SLOPE_FLOOR + 0.04, SLOPE[0]))
	_b("rich", Vector3(-w + 0.3, SLOPE_FLOOR, SLOPE[0] - 0.06), Vector3(w - 0.3, YS - 0.6, SLOPE[0]))
	_b("night", Vector3(-w, SLOPE_FLOOR, -463.0), Vector3(w, YE - 1.0, -462.7))
	for q: float in [-1.0, 1.0]:
		_b("night", Vector3(q * w, SLOPE_FLOOR, -462.7), Vector3(q * (w - 0.3), YE - 1.0, SLOPE[0]))
		_b("rich", Vector3(q * (w - 0.3), SLOPE_FLOOR, -462.7), Vector3(q * (w - 0.34), YE - 1.0, SLOPE[0]))
	var a := Vector3(0, YS, SLOPE[0])
	var z := Vector3(0, YE, SLOPE[1])
	var b := Basis.looking_at(z - a, Vector3.UP)
	var mid := (a + z) / 2.0 - b.y * 0.04
	for k in 8:
		_s.box("iron", Vector3(0.07, 0.1, a.distance_to(z)), mid + b.x * (-w + k * 2.0) - b.y * 0.02, b)
	for k in 8:
		_s.box("iron", Vector3(w * 2, 0.1, 0.07), a.lerp(z, k / 7.0) - b.y * 0.07, b)
	_s.cyl("iron", 0.055, 7.6, Vector3(0, YS + 3.8, POLE), "y", 12)
	_b("red", Vector3(-0.09, YS + 7.6, POLE - 0.09), Vector3(0.09, YS + 7.8, POLE + 0.09))
	_s.cyl("stone", 0.2, 0.12, Vector3(0, YS + 0.06, POLE), "y", 12)
	for k in 6:  # warm light under the glass
		_b("lit", Vector3(-5.6 + k * 2.2, SLOPE_FLOOR + 0.05, -456.0 + 2.6 * (k % 3)), Vector3(-4.8 + k * 2.2, SLOPE_FLOOR + 0.1, -453.0 + 2.6 * (k % 3)))
	# The bent lower edge throws them up.
	for k in 10:
		var p0: Vector3 = lip(k / 10.0)[0]
		var p1: Vector3 = lip((k + 1) / 10.0)[0]
		var lb := Basis.looking_at(p1 - p0, Vector3.UP)
		_s.box("roofglass", Vector3(w * 2, 0.08, p0.distance_to(p1)), (p0 + p1) / 2.0 - lb.y * 0.04, lb)
		for i in 8:
			_s.box("iron", Vector3(0.09, 0.14, p0.distance_to(p1) + 0.02), (p0 + p1) / 2.0 + Vector3(-w + i * 2.0, 0, 0) - lb.y * 0.1, lb)
	var tip: Vector3 = lip(1.0)[0]
	_s.cyl("iron", 0.09, w * 2, tip - Vector3(0, 0.1, 0), "x", 10)
	_b("night", Vector3(-w, YE - 0.6, SLOPE[1] - 0.4), Vector3(w, YE - 0.45, tip.z + 0.1))
	for i in 8:  # struts carry it
		_rod(Vector3(-w + i * 2.0, YE - 0.5, tip.z + 0.5), tip + Vector3(-w + i * 2.0, -0.12, 0.1), 0.05, "iron")
	var n := _close("slope")
	_lamp(n, Vector3(0, SLOPE_FLOOR + 5.0, -453.0), 17.0, 2.8, Color(1.0, 0.72, 0.42), false)
	_lamp(n, Vector3(-3.0, YE + 0.3, -451.0), 8.0, 1.0, Color(1.0, 0.65, 0.35), false)
	_lamp(n, Vector3(4.0, YS + 2.5, -436.0), 10.0, 0.9, Color(0.6, 0.72, 1.0), false)


func _box_hall() -> void:
	_open()
	var w := 9.0
	var z0: float = HALL[0]
	var z1: float = HALL[1]
	_b("marble", Vector3(-w, YL - 0.3, z1), Vector3(w, YL, z0))
	_b("floor", Vector3(-w, YH - 0.35, FENCE), Vector3(w, YH, z0))
	_b("night", Vector3(-w - 0.3, GROUND, z1), Vector3(w + 0.3, YL - 0.3, z0))
	for q: float in [-1.0, 1.0]:
		_b("rich", Vector3(q * w, YL, z1), Vector3(q * (w + 0.3), YC, z0))
		for k in 6:
			_s.cyl("stone", 0.32, YC - YL, Vector3(q * 8.0, (YC + YL) / 2, z0 - 4.0 - k * 8.6), "y", 12)
	_b("rich", Vector3(-w, YL, z0), Vector3(w, YC, z0 + 0.3))
	# The fence of the half floor.
	_b("wood", Vector3(-w, YH + 0.82, FENCE), Vector3(w, YH + 0.92, FENCE + 0.12))
	for k in 48:
		_s.cyl("iron", 0.025, 0.84, Vector3(-w + 0.2 + k * 0.375, YH + 0.42, FENCE + 0.06), "y", 6)
	# The glass ceiling between iron bars; four of its panes break (_make_glass).
	for k in 11:
		_b("iron", Vector3(-w + k * 1.8 - 0.05, YC - 0.12, z1), Vector3(-w + k * 1.8 + 0.05, YC, z0))
	for k in 12:
		var z := z0 - k * 4.7
		_b("iron", Vector3(-w, YC - 0.12, z - 0.05), Vector3(w, YC, z + 0.05))
	for k in 11:
		for j in 10:
			if k != 2 and k != 3 or j < 3 or j > 6:
				_b("pane", Vector3(-w + j * 1.8 + 0.05, YC - 0.05, maxf(z0 - (k + 1) * 4.7, z1)), Vector3(-w + j * 1.8 + 1.75, YC - 0.03, z0 - k * 4.7))
	# Expensive furniture: a long marble table, a velvet sofa; a piano, vases.
	_b("white", Vector3(-4.2, YL + 0.76, -533.45), Vector3(4.2, YL + 0.85, -532.55))
	for x: float in [-3.6, -1.2, 1.2, 3.6]:
		_b("gold", Vector3(x - 0.1, YL, -533.2), Vector3(x + 0.1, YL + 0.76, -532.8))
	_b("velvet", Vector3(-4.2, YL + 0.12, -540.0), Vector3(4.2, YL + 0.45, -539.05))
	_b("velvet", Vector3(-4.2, YL + 0.45, -539.35), Vector3(4.2, YL + 0.82, -539.05))
	_b("gold", Vector3(-4.25, YL, -540.0), Vector3(4.25, YL + 0.12, -539.05))
	_b("black", Vector3(5.2, YL + 0.6, -536.5), Vector3(7.0, YL + 0.95, -534.4))
	for x: float in [5.3, 6.9]:
		_b("black", Vector3(x - 0.06, YL, -534.6), Vector3(x + 0.06, YL + 0.6, -534.48))
	for p: Vector3 in [Vector3(-6.4, YL, -530), Vector3(-6.4, YL, -542), Vector3(6.4, YL, -543)]:
		_s.lathe("gold", [[0.0, 0.02], [0.2, 0.02], [0.32, 0.45], [0.14, 0.85], [0.2, 1.0]].map(func(e: Array) -> Vector2: return Vector2(e[0], e[1])), p, 14)
	# The glass front towards the city.
	for k in 11:
		_b("iron", Vector3(-w + k * 1.8 - 0.05, YL, z1 - 0.05), Vector3(-w + k * 1.8 + 0.05, YC, z1 + 0.05))
	for y: float in [YL + 3.4, YL + 7.0]:
		_b("iron", Vector3(-w, y - 0.05, z1 - 0.05), Vector3(w, y + 0.05, z1 + 0.05))
	for k in 10:
		_b("pane", Vector3(-w + k * 1.8 + 0.05, YL + 3.45, z1 - 0.01), Vector3(-w + k * 1.8 + 1.75, YC, z1 + 0.01))
		if k < 3 or k > 6:
			_b("pane", Vector3(-w + k * 1.8 + 0.05, YL, z1 - 0.01), Vector3(-w + k * 1.8 + 1.75, YL + 3.35, z1 + 0.01))
	var n := _close("box")
	_lamp(n, Vector3(-5.5, YH + 3.4, -504.0), 11.0, 1.4)
	_lamp(n, Vector3(5.5, YH + 3.4, -514.0), 11.0, 1.4)
	_lamp(n, Vector3(0, YL + 5.2, -527.0), 12.0, 1.5)
	_lamp(n, Vector3(-5.5, YL + 4.5, -537.0), 11.0, 1.4)
	_lamp(n, Vector3(5.5, YL + 4.5, -544.0), 11.0, 1.2)


func _end() -> void:
	_open()
	_b("tar", Vector3(-9, YB - 0.4, -598.0), Vector3(9, YB, -551.0))
	_b("night", Vector3(-9, GROUND, -598.0), Vector3(9, YB - 0.4, -551.0))
	_b("stone", Vector3(-9, YB, -598.0), Vector3(-8.6, YB + 0.6, -551.0))
	for c: Array in [[-6.4, -570.0, 2.4, 1.6], [-5.5, -583.0, 3.0, 2.2], [5.0, -587.0, 2.0, 1.4]]:
		_b("stone", Vector3(c[0] - c[2] / 2, YB, c[1] - c[2] / 2), Vector3(c[0] + c[2] / 2, YB + c[3], c[1] + c[2] / 2))
	for level in 2:  # the frames of the canopies
		var y := YB + 5.2 - level * 2.3
		var z := -556.0 - level * 1.6
		for x: float in [-5.0, 0.0, 5.0]:
			for u: float in [-2.2, 2.2]:
				_s.cyl("iron", 0.04, y - YB, Vector3(x, (y + YB) / 2, z + u), "y", 6)
		for u: float in [-2.2, 2.2]:
			_b("iron", Vector3(-5, y - 0.03, z + u - 0.03), Vector3(5, y + 0.03, z + u + 0.03))
	var n := _close("end")
	_lamp(n, Vector3(-4.5, YB + 3.2, -567.0), 10.0, 1.2, Color(1.0, 0.65, 0.35))
	_lamp(n, Vector3(6.0, YB + 3.6, -575.0), 11.0, 1.1, Color(0.6, 0.72, 1.0), false)
	_lamp(n, Vector3(-3.0, YB + 3.0, -582.0), 10.0, 1.0, Color(1.0, 0.65, 0.35), false)
	for level in 2:
		_open()
		for k in 10:
			_b("cloth" if k % 2 else "cloth2", Vector3(-5.0 + k, -0.02, -2.2), Vector3(-4.0 + k, 0.02, 2.2))
		var whole := _thing(_s, "end")
		whole.position = Vector3(0, YB + 5.2 - level * 2.3, -556.0 - level * 1.6)
		_cloth.append(whole)
		_open()
		for k in 10:
			for q: float in [-1.0, 1.0]:
				_s.box("cloth" if k % 2 else "cloth2", Vector3(0.9, 0.03, 1.9), Vector3(-4.5 + k, -0.82 - 0.05 * (k % 3), q * 1.72), Basis(Vector3.RIGHT, q * (1.05 + 0.08 * (k % 2))))
		var rags := _thing(_s, "end")
		rags.position = whole.position
		_torn.append(rags)


## A canopy: s seconds after somebody fell into it (below 0: whole). It gives, then it tears.
func canopy(level: int, s: float) -> void:
	_cloth[level].visible = s < 0.09
	_torn[level].visible = s >= 0.09
	_cloth[level].position.y = YB + 5.2 - level * 2.3 - 5.0 * maxf(s, 0.0)
	_torn[level].scale.y = 1.0 + 0.25 * sin(maxf(s, 0.0) * 14.0) * exp(-maxf(s, 0.0) * 2.5)


func _city() -> void:
	_open()
	var rng := RandomNumberGenerator.new()
	rng.seed = 230
	_land()
	# Lanes, not roads: one along the island, small ones to the shore, one round the cove; a lamp here and there.
	_lane(Vector3(-17, 0, -165), Vector3(-17, 0, -640), 3.4)
	for z: float in [-205.0, -262.0, -309.0, -352.0, -381.0, -409.0, -470.0, -534.0, -584.0]:
		_lane(Vector3(-17, 0, z), Vector3(-68, 0, z - 7.0), 2.6)
		if z > -340.0 or z < -420.0:
			_lane(Vector3(-17, 0, z), Vector3(66, 0, z + 6.0), 2.6)
	_lane(Vector3(-17, 0, -352), Vector3(12, 0, -352), 2.6)
	_lane(Vector3(11, 0, -352), Vector3(11, 0, -409), 3.0)
	_lane(Vector3(11, 0, -409), Vector3(-17, 0, -409), 2.6)
	# The small poor town the palace stands in: patched huts wall to wall along crooked lanes.
	for z: float in [-347.0, -358.2, -364.3, -370.4, -376.0, -388.5, -394.4, -400.2, -415.0, -421.0]:
		for x: float in [-10.0, -4.0, 3.5, -23.2, -29.6, -35.8, -42.0, -48.4, -55.0, -61.5]:
			if (absf(z + 362.0) > 7.0 or x < -12.0) and rng.randf() < 0.9:
				_hut(rng, x + rng.randf_range(-0.5, 0.5), z + rng.randf_range(-0.4, 0.4))
	for z: float in [-196.0, -212.0, -219.0, -254.0, -270.0, -277.0]:
		for x: float in [-24.0, -30.5, -37.0, -43.5, -50.0, 22.0, 28.5, 35.0, 41.5]:
			if rng.randf() < 0.8:
				_hut(rng, x + rng.randf_range(-0.6, 0.6), z + rng.randf_range(-0.5, 0.5))
	for k in 60:
		var z := rng.randf_range(-625, -170)
		var x := rng.randf_range(20, 66) * (1.0 if k % 2 else -1.0)
		if (z < -338 and z > -424) or (x < -36 and z < -300 and z > -360) or absf(x - 48) < 11 and absf(z + 320) < 13:
			continue
		if k % 5 == 0:  # a bigger house of the people of the palace
			_house(rng, x, z, rng.randf_range(9, 14), rng.randf_range(9, 14), GROUND + rng.randf_range(8, 19), 9)
		else:
			_hut(rng, x, z)
	for k in 150:  # coconut palms, most along the shore
		var z := rng.randf_range(-640, -160)
		var side := 1.0 if k % 2 else -1.0
		var x := side * (_shore(z, side) - rng.randf_range(2.0, 9.0))
		if k % 5 == 0:
			x = side * rng.randf_range(21, 30)
			if side > 0.0 and z < -345 and z > -420:
				continue
		_palm(rng, x, z)
	for p: Vector2 in [Vector2(-11.5, -349), Vector2(-12, -371), Vector2(-9, -384), Vector2(8.5, -357), Vector2(7.5, -394), Vector2(8, -412), Vector2(-21.5, -391), Vector2(-22, -362)]:
		_palm(rng, p.x, p.y)
	# The cove under the crane: a jetty, boats with lanterns.
	_b("crate", Vector3(13, GROUND + 0.4, -382.0), Vector3(40, GROUND + 0.6, -379.4))
	_b("crate", Vector3(29, GROUND + 0.4, -391.0), Vector3(31, GROUND + 0.6, -382.0))
	for k in 7:
		_s.cyl("wood", 0.16, 2.6, Vector3(14 + k * 4.2, GROUND, -382.1), "y", 6)
		_b("lit", Vector3(13.85 + k * 4.2, GROUND + 1.6, -379.4), Vector3(14.15 + k * 4.2, GROUND + 1.9, -379.1))
	for e: Array in [[24, -375, 0.1], [33, -376.5, 0.0], [25, -386, 0.2], [36, -388, 1.4], [20, -396, 0.5], [44, -371, 0.9], [52, -392, -0.4], [62, -380, 0.2], [76, -398, 0.7], [90, -366, 1.2]]:
		_boat(e[0], e[1], e[2])
	# Guards search with jeeps: two white lights ahead, two red behind.
	for e: Array in [[-17, -344, 0.0], [-17, -398, PI], [-3, -352, PI / 2], [11, -372, 0.0], [-30, -382.8, -PI / 2], [-17, -300, 0.0], [-17, -455, PI]]:
		_jeep(e[0], e[1], e[2])
	# The black basalt columns the island is known for.
	for k in 90:
		var z := rng.randf_range(-630, -165)
		var side := -1.0 if k % 2 else 1.0
		if k < 26:
			z = rng.randf_range(-404, -354)
			side = 1.0
		var x := side * (_shore(z, side) + rng.randf_range(0.5, 5.0))
		var h := rng.randf_range(1.0, 4.6)
		_s.cyl("basalt", rng.randf_range(0.7, 1.4), h, Vector3(x, GROUND - 1.0 + h / 2, z), "y", 6)
	# The lights of the mainland, far behind the sea.
	for k in 26:
		_b("lit", Vector3(-331 + k * 26.0 + rng.randf_range(-6, 6), GROUND + 2, -905), Vector3(-325 + k * 26.0, GROUND + 4.5 + 3.0 * (k % 3), -904))
	# The palace itself: long wings, domes, and the sniper tower, exactly as high as the roof they stand on.
	_b("night", Vector3(-120, GROUND, -352), Vector3(-46, GROUND + 16, -318))
	_b("night", Vector3(-100, GROUND + 16, -348), Vector3(-66, GROUND + 25, -322))
	for x: float in [-114.0, -52.0]:
		_s.ball("night", 7.0, Vector3(x, GROUND + 17, -335), 14)
	_s.ball("night", 13.0, Vector3(-83, GROUND + 27, -335), 16)
	_s.cyl("gold", 0.3, 7.0, Vector3(-83, GROUND + 43, -335), "y", 6)
	for k in 22:
		_b("lit", Vector3(-118 + k * 3.3, GROUND + 5, -318.0), Vector3(-116.9 + k * 3.3, GROUND + 8, -317.9))
		_b("lit", Vector3(-118 + k * 3.3, GROUND + 11, -318.0), Vector3(-116.9 + k * 3.3, GROUND + 13.5, -317.9))
		if k < 10:
			_b("lit", Vector3(-46.0, GROUND + 5, -350 + k * 3.3), Vector3(-45.9, GROUND + 8, -348.9 + k * 3.3))
			_b("lit", Vector3(-46.0, GROUND + 11, -350 + k * 3.3), Vector3(-45.9, GROUND + 13.5, -348.9 + k * 3.3))
	_b("night", Vector3(44, GROUND, -324), Vector3(52, YR - 1.0, -316))
	_b("night", Vector3(42.8, YR - 1.0, -325.2), Vector3(53.2, YR, -314.8))
	_b("lit", Vector3(45, YR - 4.0, -316.0), Vector3(51, YR - 2.2, -315.9))
	_b("red", Vector3(47.8, YR + 3.0, -320.2), Vector3(48.2, YR + 3.4, -319.8))
	_s.cyl("iron", 0.1, 3.0, Vector3(48, YR + 1.5, -320), "y", 6)
	_s.ball("moon", 13.0, Vector3(150, 120, -792), 20)
	var n := _close("city")
	for m: MeshInstance3D in _later:
		n.add_child(m)
	_later.clear()
	var disc := PlaneMesh.new()
	disc.size = Vector2(2, 2)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/d23_pool.gdshader")
	disc.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = disc
	mm.instance_count = _pools.size()
	for i in _pools.size():
		mm.set_instance_transform(i, _pools[i])
		mm.set_instance_color(i, Color(1.0, 0.62, 0.28, 0.8))
	var all_ := MultiMeshInstance3D.new()
	all_.multimesh = mm
	all_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(all_)


## The island (St. Mary, as D22Palace): how far the shore is from the middle at z, on the right (1) or the left (-1).
func _shore(z: float, side: float) -> float:
	var w := 78.0 + 7.0 * sin(z * 0.021 + side) + 4.0 * sin(z * 0.06 + side * 2.0)
	if side < 0.0:
		w += 58.0 * exp(-pow((z + 335.0) / 62.0, 2.0))  # room for the palace
	else:
		w = lerpf(w, 13.5, smoothstep(-350.0, -362.0, z) * smoothstep(-410.0, -398.0, z))  # the cove under the crane
	return maxf(w * sqrt(clampf((z + 668.0) / 60.0, 0.0, 1.0)), 0.5)


## Grass, sand down to the water, the sea with its surf.
func _land() -> void:
	var sea := ShaderMaterial.new()
	sea.shader = load("res://shaders/d23_sea.gdshader")
	for b: Array in [["grass", 0.0, -5.0, 0.0, 0.0], ["sand", -5.0, 5.0, 0.0, -1.7], ["sea", 2.0, 16.0, -1.0, -1.0], ["sea", 16.0, 700.0, -1.0, -1.0]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side: float in [-1.0, 1.0]:
			for j in 134:
				var q: Array = []
				for e: Array in [[j, 0], [j, 1], [j + 1, 0], [j + 1, 1]]:
					var z: float = -150.0 - e[0] * 4.0
					var x: float = 0.0 if b[1] == 0.0 and e[1] == 0 else maxf(_shore(z, side) + float(b[1 + e[1]]), 0.0)
					q.append([Vector3(side * x, GROUND + float(b[3 + e[1]]), z), Vector2(1.0 - e[1] if b[1] == 2.0 else 0.0, 0)])
				for i: int in ([0, 1, 2, 2, 1, 3] if side < 0.0 else [0, 2, 1, 1, 2, 3]):
					st.set_normal(Vector3.UP)
					st.set_uv(q[i][1])
					st.add_vertex(q[i][0])
		if b[1] == 16.0:  # and ahead, behind the end of the island
			for p: Vector3 in [Vector3(-800, 0, -680), Vector3(-800, 0, -1500), Vector3(800, 0, -680), Vector3(800, 0, -680), Vector3(-800, 0, -1500), Vector3(800, 0, -1500)]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2.ZERO)
				st.add_vertex(p + Vector3(0, GROUND - 1.0, 0))
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = sea if b[0] == "sea" else _mats[b[0]]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_later.append(m)


func _lane(a: Vector3, z: Vector3, w: float) -> void:
	var d := z - a
	_s.box("lane", Vector3(w, 0.06, d.length() + w), (a + z) / 2.0 + Vector3(0, GROUND + 0.03, 0), Basis.looking_at(d, Vector3.UP))
	var n := int(d.length() / 13.0)
	var side := d.normalized().cross(Vector3.UP) * (w / 2 + 0.4)
	for k in n + 1:
		_glow_at(a + d * (float(k) + 0.5) / (n + 1.0) + side * (1.0 if k % 2 else -1.0) + Vector3(0, GROUND + 3.0, 0), 2.6)


## A small lamp and the light it throws on the ground (painted, no real light).
func _glow_at(p: Vector3, r: float) -> void:
	_b("lit", p - Vector3.ONE * 0.16, p + Vector3.ONE * 0.16)
	_pools.append(Transform3D(Basis().scaled(Vector3(r * 1.7, 1, r * 1.7)), Vector3(p.x, GROUND + 0.12, p.z)))
	_s.cyl("wood", 0.05, p.y - GROUND, Vector3(p.x, (p.y + GROUND) / 2, p.z), "y", 5)


## A poor house: old tiles, or rusty tin with stones on it, or bare concrete with a water tank; tarps, washing.
func _hut(rng: RandomNumberGenerator, x: float, z: float) -> void:
	var w := rng.randf_range(4.4, 5.8)
	var d := rng.randf_range(3.8, 5.0)
	var h := rng.randf_range(2.4, 3.3)
	var kind := rng.randi() % 5
	var b := Basis(Vector3.UP, rng.randf_range(-0.16, 0.16))
	var at := Vector3(x, GROUND, z)
	if kind == 4:
		h += rng.randf_range(0.6, 3.0)
	_s.box("hut", Vector3(w, h, d), at + Vector3(0, h / 2, 0), b)
	if kind == 4:  # a flat roof
		_s.box("stone", Vector3(w + 0.3, 0.16, d + 0.3), at + Vector3(0, h + 0.08, 0), b)
		_s.cyl("black", 0.6, 1.1, at + b * Vector3(w * 0.25, h + 0.7, -d * 0.2), "y", 10)
		for k in 4:  # washing on a line
			_s.box(["cloth2", "tarp", "cloth", "hut"][k], Vector3(0.6, 0.75, 0.03), at + b * Vector3(-w * 0.4 + k * 0.72, h + 1.1, d * 0.2), b)
	elif kind >= 2:  # sheets of tin, one lies crooked
		var t := b * Basis(Vector3.RIGHT, 0.14)
		for k in 3:
			_s.box("tin" if (k + kind) % 3 else "rust", Vector3(w * 0.37, 0.06, d * 1.2), at + b * Vector3((k - 1) * w * 0.35, h + 0.3 + 0.03 * k, 0), t * Basis(Vector3.UP, 0.07 * (k - 1)))
		_s.box("stone", Vector3(0.4, 0.25, 0.35), at + b * Vector3(w * 0.2, h + 0.5, d * 0.1), b)
		if kind == 3:
			_s.box("tarp", Vector3(w * 0.5, 0.05, d * 0.55), at + b * Vector3(-w * 0.2, h + 0.42, -d * 0.15), t * Basis(Vector3.UP, 0.3))
	for q: float in [-1.0, 1.0]:
		if kind < 2:  # two slopes of tiles
			_s.box("tiles", Vector3(w * 1.12, 0.16, d * 0.68), at + b * Vector3(0, h + 0.55, q * d * 0.29), b * Basis(Vector3.RIGHT, q * 0.5))
		if rng.randf() < 0.45:
			_s.box("lit", Vector3(0.9, 0.9, 0.06), at + b * Vector3(rng.randf_range(-1.4, 1.4), 1.6, q * (d / 2 + 0.02)), b)


func _palm(rng: RandomNumberGenerator, x: float, z: float) -> void:
	var h := rng.randf_range(7.0, 11.0)
	var lean := Vector3(rng.randf_range(-1.2, 1.2), h, rng.randf_range(-1.2, 1.2))
	var a := Vector3(x, GROUND, z)
	_rod(a, a + lean, 0.14, "wood")
	for k in 7:
		var b := Basis(Vector3.UP, TAU * k / 7.0 + x) * Basis(Vector3.RIGHT, 0.45)
		_s.box("palm", Vector3(0.55, 0.05, 3.1), a + lean + b * Vector3(0, 0, 1.5), b)


func _boat(x: float, z: float, turn: float) -> void:
	var b := Basis(Vector3.UP, turn)
	var at := Vector3(x, GROUND - 0.75, z)
	_s.box("wood", Vector3(1.7, 0.7, 5.6), at, b)
	_s.box("crate", Vector3(1.3, 0.1, 4.8), at + Vector3(0, 0.36, 0), b)
	for q: float in [-1.0, 1.0]:
		_s.box("wood", Vector3(1.2, 0.6, 1.2), at + b * Vector3(0, 0.15, q * 2.9), b * Basis(Vector3.UP, PI / 4))
	_s.box("cloth2", Vector3(1.6, 0.08, 1.9), at + b * Vector3(0, 1.7, 0.6), b)
	_s.box("lit", Vector3(0.34, 0.34, 0.34), at + b * Vector3(0, 1.2, -1.6), b)


func _jeep(x: float, z: float, turn: float) -> void:
	var b := Basis(Vector3.UP, turn)
	var at := Vector3(x, GROUND + 0.7, z)
	_s.box("night", Vector3(1.7, 0.8, 3.7), at, b)
	_s.box("black", Vector3(1.5, 0.6, 1.7), at + b * Vector3(0, 0.65, 0.4), b)
	for q: float in [-0.55, 0.55]:
		_s.box("beam", Vector3(0.36, 0.24, 0.1), at + b * Vector3(q, 0.1, -1.86), b)
		_s.box("red", Vector3(0.3, 0.2, 0.1), at + b * Vector3(q, 0.1, 1.86), b)
		_pools.append(Transform3D(b.scaled_local(Vector3(1.5, 1, 6.5)), Vector3(at.x, GROUND + 0.14, at.z) + b * Vector3(q * 1.6, 0, -7.2)))


# --- glass that breaks, doors that fly open -----------------------------------------------------------------------------------

func _make_glass() -> void:
	_pane("window", "c1", Vector3(3.5, 2.8, 0.03), Vector3(0, 1.4, -31.15), Vector3(0, 0.6, -6))
	_pane("wall", "glass", Vector3(0.3, 2.95, 3.2), Vector3(-2.35, 1.475, -126.0), Vector3(8.5, 1.2, -1.0), Basis(), 1.0, "wall", true)
	_pane("rocket", "gap", Vector3(TORN[1] - TORN[0], TORN[2], 0.3), Vector3((TORN[0] + TORN[1]) / 2.0, TORN[2] / 2.0, -72.15), Vector3(0, 1.0, -8.0), Basis(), 1.2, "night", true)
	_pane("hall", "glass", Vector3(0.03, 3.0, 6.0), Vector3(2.26, 1.5, -126.0), Vector3(7, 1.0, -2))
	for i in 4:
		_pane("roof%d" % i, "box", Vector3(1.7, 0.03, 9.3), Vector3(LANES[i], YC - 0.04, HALL[0] - 14.1), Vector3(0, -5.0, -2.5))
	# The slanting roof: four by two big panes.
	var a := Vector3(0, YS, SLOPE[0])
	var z := Vector3(0, YE, SLOPE[1])
	var b := Basis.looking_at(z - a, Vector3.UP)
	for i in 8:
		_pane("slope%d" % i, "slope", Vector3(3.5, 0.08, a.distance_to(z) / 2.0), a.lerp(z, 0.25 + 0.5 * float(i / 4)) - b.y * 0.04 + b.x * (-5.25 + 3.5 * (i % 4)), Vector3(0, -2.2, -1.0), b, 1.6, "roofglass")
	_pane("front", "box", Vector3(7.1, 3.35, 0.03), Vector3(0, YL + 1.68, HALL[1]), Vector3(0, 0.8, -7))


func _pane(named: String, room: String, size: Vector3, at: Vector3, push: Vector3, turn := Basis(), big := 1.0, mat_ := "pane", stone := false) -> void:
	var whole := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	whole.mesh = b
	whole.material_override = _mats[mat_]
	whole.position = at
	whole.basis = turn
	(rooms[room] as Node3D).add_child(whole)
	var count := int(_e("shards") * (0.75 if stone and push.x > 1.0 else 1.0))
	var tri := PrismMesh.new()
	tri.size = Vector3(0.24, 0.3, 0.012)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tri
	mm.instance_count = count
	var bits := MultiMeshInstance3D.new()
	bits.multimesh = mm
	var mat := _see_through(Color(0.7, 0.85, 0.95, 0.5))
	mat.emission_enabled = true
	mat.emission = Color(0.5, 0.65, 0.8)
	mat.emission_energy_multiplier = 0.35
	bits.material_override = mat
	if stone:  # bricks, and some big lumps of the wall
		var brick := BoxMesh.new()
		brick.size = Vector3(0.2, 0.13, 0.27)
		mm.mesh = brick
		bits.material_override = _mats["brick"]
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bits.custom_aabb = AABB(at - Vector3.ONE * 25, Vector3.ONE * 50)
	(rooms[room] as Node3D).add_child(bits)
	var rng := RandomNumberGenerator.new()
	rng.seed = named.hash()
	var list: Array = []
	for i in count:
		var u := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)) * size
		u = turn * u
		list.append([at + u, (_thrown(rng, u, push, i) if stone else push * rng.randf_range(0.25, 1.1) + u * 1.5) + (Vector3(0, 0, rng.randf_range(-0.3, 0.3)) if stone else Vector3(1, 1, 1)) * Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(-0.6, 1.4), rng.randf_range(-1.2, 1.2)),
				Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized(), rng.randf_range(-11, 11), (rng.randf_range(2.0, 3.0) if i % 9 == 0 and (push.x < 1.0 or u.z > 0.3) else rng.randf_range(0.5, 1.5)) if stone else rng.randf_range(0.4, 1.7) * big])
	_panes[named] = {"whole": whole, "bits": bits, "list": list, "stone": stone}
	glass(named, -1.0)


## How a piece of a wall flies: along `push`; from the wall that the rocket opens some of it back over the street.
static func _thrown(rng: RandomNumberGenerator, u: Vector3, push: Vector3, i: int) -> Vector3:
	if push.x > 1.0:  # the giant: the pieces on the side of the camera stay low, one sees the two of them
		return Vector3(rng.randf_range(2.0, 6.0) if u.z < -0.2 else rng.randf_range(3.0, 11.0), rng.randf_range(-3.0, 0.2) if u.z < -0.2 else rng.randf_range(-1.5, 2.6), u.z * 0.5)
	var way := push * (rng.randf_range(-0.9, -0.3) if i % 3 == 0 else rng.randf_range(0.3, 1.4))
	return way + Vector3(u.x * 0.8, u.y * 0.8 + rng.randf_range(-1.0, 3.0), 0)


## The pane s seconds after it broke (below 0: whole). bottom: where the bits come to rest.
func glass(named: String, s: float, bottom := -INF) -> void:
	var p: Dictionary = _panes[named]
	(p.whole as Node3D).visible = s < 0.0
	var bits: MultiMeshInstance3D = p.bits
	bits.visible = s >= 0.0 and s < (99.0 if p.stone else 5.0)
	if not bits.visible:
		return
	var list: Array = p.list
	for i in list.size():
		var e: Array = list[i]
		var at: Vector3 = e[0] + (e[1] as Vector3) * s + Vector3(0, -6.5 * s * s, 0)
		var spin := s
		if at.y < bottom + 0.02:
			at.y = bottom + 0.02
			spin = 0.0
		var b := Basis(e[2], float(e[3]) * spin + i) if spin > 0.0 else Basis(Vector3.UP, i) * Basis(Vector3.RIGHT, PI / 2)
		bits.multimesh.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * float(e[4])), at))


func _make_leaves() -> void:
	for e: Array in [["out", "cell", -9.0, 1.7], ["second", "c2", -46.0, 1.7]]:
		var pair: Array = []
		for q: float in [-1.0, 1.0]:
			_open()
			_b("wood", Vector3(0, 0, -0.04), Vector3(-q * float(e[3]), 2.8, 0.04))
			for y: float in [0.3, 1.5]:
				_b("rust", Vector3(-q * 0.2, y, -0.06), Vector3(-q * (float(e[3]) - 0.2), y + 0.9, 0.06))
			var leaf_ := _thing(_s, e[1])
			leaf_.position = Vector3(q * float(e[3]), 0, e[2])
			pair.append(leaf_)
		_leaves[e[0]] = pair


## A door s seconds after somebody ran into it: it flies open and swings back a little.
func leaf(named: String, s: float) -> void:
	var a := 0.0
	if s > 0.0:
		a = 1.75 * (1.0 - exp(-s * 16.0)) - 0.28 * sin(minf(s, 1.2) * 6.0) * exp(-s * 2.0)
	var pair: Array = _leaves[named]
	(pair[0] as Node3D).rotation.y = a
	(pair[1] as Node3D).rotation.y = -a


## The needle in his hand (INF: away).
func needle(at: Vector3, to := Vector3.FORWARD, left := 1.0, gone := 0, lying := 0) -> void:
	for i in 5:
		_full[i].visible = i >= gone
		_used[i].visible = i < lying
	_left(_needle, left)
	_needle.visible = at != Vector3.INF
	if _needle.visible:
		_needle.position = at
		_needle.basis = Basis.looking_at(to, Vector3.UP if absf(to.normalized().y) < 0.95 else Vector3.RIGHT).scaled(Vector3.ONE * 1.3)


## Everything whole and shut.
func rest() -> void:
	for k: String in _panes:
		glass(k, -1.0)
	for k: String in _leaves:
		leaf(k, 0.0)
	for i in 2:
		canopy(i, -1.0)
	girder(0.9)
	grate(0.0)
	needle(Vector3.INF)
	spark(Vector3.ZERO, false)
