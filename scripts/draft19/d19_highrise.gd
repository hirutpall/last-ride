class_name D19Highrise
extends Node3D
## Draft 19 M5: the way to the rooftop ([d19_highrise] in data/draft4.cfg), a
## part of D19Blockade (blockade.highrise), after the talk with the mafia.
## Pictures one after the other (SHOTS, `seconds`):
##   street   all five run to the high-rise, the drivers and the NPC
##            after them; the mafia walks in briskly
##   lobby    in through its door, past the camera
##   stairs   up the stairs; chase: the mafia on the same stairs; top: to the
##            terrace door
##   roof     out on the roof; gang: the mafia comes out too; end: the player
##            with his 4 friends, ready to fight; then "TO BE CONTINUED"
## Places are in the building's own frame: the door is 0, +Z towards the road,
## +X along the road, Y up. `site` turns them into D18Drive's frame.

signal shot_changed(shot: String)

const DOOR := 4.5  # metres before the second row
const OUT := 11.7  # metres from the road's middle to its front
const WIDE := 24.0
const DEEP := 22.0
const TOP := 48.0
const GROUND := 5.0  # height of the ground floor
const STAIRS := Vector3(0, 20.0, -11.0)  # the stairs are one closed box inside the tower
const RAIL := 3.65  # the rail beside the road, from the front
const SHOTS := ["street", "lobby", "stairs", "chase", "top", "roof", "gang", "end"]
const LINE := [Vector2(4.4, -13.0), Vector2(4.9, -14.5), Vector2(4.7, -11.6), Vector2(5.3, -10.3), Vector2(5.4, -15.9)]
const GANG := [Vector2(-1.3, -9.7), Vector2(-1.2, -16.3), Vector2(-2.4, -9.0), Vector2(-0.9, -13.0), Vector2(-1.9, -11.7), Vector2(-1.7, -13.0), Vector2(-1.9, -14.3),
		Vector2(-3.0, -11.2), Vector2(-2.9, -13.0), Vector2(-3.0, -14.8)]  # drivers, NPC; the mafia

static var here: D19Highrise      # (Draft 42: D42Dry)
var blockade: D19Blockade
var site := Transform3D()
var shot := ""
var at_top := false  # they stand on the roof (blockade leaves them alone)
var _t := 0.0
var _runs: Array[Dictionary] = []
var _tower: Node3D
var _stairs: Node3D
var _roof: Node3D
var _skyline: MultiMeshInstance3D
var _dress: D42Roofs
var _floor_a: Label3D
var _floor_b: Label3D
var _lamp: OmniLight3D
var _hidden: Array = []  # [multimesh, index, place] of what made room
var _city: ShaderMaterial
var parkour: D19Parkour  # over the rooftops, after "gang" (null = off)


static func on() -> bool:
	return Config.has_value("d19_highrise", "enabled") and bool(Config.value("d19_highrise", "enabled"))


static func _c(key: String) -> Variant:
	return Config.value("d19_highrise", key)


static func _f(key: String) -> float:
	return float(_c(key))


# --- the building (made while the lane scene plays) ------------------------------------------

func build(b: D19Blockade) -> void:
	blockade = b
	here = self
	_city = ShaderMaterial.new()
	_city.shader = load("res://shaders/d18_city.gdshader")
	D19Look.city(_city)
	_tower = _group()
	_stairs = _group()
	_roof = _group()
	_build_tower()
	await get_tree().process_frame
	_build_stairs()
	await get_tree().process_frame
	_build_roof()
	await get_tree().process_frame
	_skyline = _boxes([Transform3D()], [Color.WHITE], _roof)
	_lamp = OmniLight3D.new()
	_lamp.omni_range = 11.0
	_lamp.light_color = Color(1, 0.9, 0.72)
	_lamp.visible = false
	add_child(_lamp)
	if D19Parkour.on():
		parkour = D19Parkour.new()
		add_child(parkour)
		await parkour.build(self)


func _group() -> Node3D:
	var n := Node3D.new()
	n.visible = false
	add_child(n)
	return n


## Houses with windows (shaders/d18_city.gdshader reads the size and colour).
func _boxes(places: Array, colors: Array, parent: Node3D) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.material_override = _city
	parent.add_child(node)
	_fill(node, places, colors)
	return node


func _fill(node: MultiMeshInstance3D, places: Array, colors: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
		mm.set_instance_color(i, colors[i])
	node.multimesh = mm


func _show_mesh(s: D18Shapes, parent: Node3D) -> void:
	var glow := func(c: Color, e: float) -> StandardMaterial3D: return D18Shapes.material(c, 0.5, 0.0, e)
	var mats := {
		"wall": D18Shapes.material(_c("wall"), 0.85), "trim": D18Shapes.material(_c("trim"), 0.7),
		"stone": D18Shapes.material(Color(0.42, 0.41, 0.4), 0.35), "floor": D18Shapes.material(Color(0.5, 0.48, 0.44), 0.25),
		"dark": D18Shapes.material(Color(0.05, 0.05, 0.06), 0.6), "steel": D18Shapes.material(Color(0.45, 0.47, 0.5), 0.35, 0.5),
		"wood": D18Shapes.material(Color(0.32, 0.18, 0.09), 0.5), "plaster": D18Shapes.material(Color(0.62, 0.6, 0.54), 0.9),
		"paint": D18Shapes.material(Color(0.16, 0.34, 0.32), 0.6), "edge": D18Shapes.material(Color(0.75, 0.6, 0.12), 0.7),
		"door": D18Shapes.material(Color(0.13, 0.32, 0.2), 0.5), "tank": D18Shapes.material(Color(0.03, 0.03, 0.035), 0.4),
		"slab": D18Shapes.material(Color(0.3, 0.3, 0.31), 0.7), "leaf": D18Shapes.material(Color(0.1, 0.3, 0.1), 1.0),
		"cloth1": D18Shapes.material(Color(0.7, 0.25, 0.2), 1.0), "cloth2": D18Shapes.material(Color(0.85, 0.83, 0.75), 1.0), "cloth3": D18Shapes.material(Color(0.2, 0.35, 0.65), 1.0),
		"lit": glow.call(Color(1, 0.86, 0.62), 2.2), "red": glow.call(Color(1, 0.08, 0.05), 3.0), "exit": glow.call(Color(0.1, 0.9, 0.35), 1.2)}
	var glass := D18Shapes.material(Color(0.55, 0.75, 0.85, 0.16), 0.05)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mats["glass"] = glass
	var mi := MeshInstance3D.new()
	mi.mesh = s.mesh(mats)
	parent.add_child(mi)


func _words(text: String, size: int, at: Vector3, parent: Node3D, color := Color.WHITE, turn := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.008
	l.outline_size = 0
	l.modulate = color
	l.position = at
	l.rotation.y = turn
	l.double_sided = false
	parent.add_child(l)
	return l


func _build_tower() -> void:
	var tint: Color = _c("tower")
	_boxes([Transform3D(Basis().scaled(Vector3(WIDE, TOP - GROUND, DEEP)), Vector3(0, (TOP + GROUND) / 2.0, -DEEP / 2.0))], [Color(tint, 0.0)], _tower)
	if D42Roofs.on():
		var d := D42Roofs.new()
		d.dress([Transform3D(Basis().scaled(Vector3(WIDE, TOP - GROUND, DEEP)), Vector3(0, (TOP + GROUND) / 2.0, -DEEP / 2.0))], [tint], 1)
		d.show_all(_tower)
	var s := D18Shapes.new()
	var half := WIDE / 2.0
	# The lobby: 10 m wide, 8.6 m deep, open to the road through glass.
	for e: float in [-1.0, 1.0]:
		s.box("stone", Vector3(half - 5.0, GROUND, DEEP), Vector3(e * (half + 5.0) / 2.0, GROUND / 2.0, -DEEP / 2.0))
		s.box("plaster", Vector3(0.1, GROUND, 8.6), Vector3(e * 4.97, GROUND / 2.0, -4.3))
		s.box("glass", Vector3(3.1, 3.4, 0.05), Vector3(e * 3.3, 1.8, -0.3))
		for x: float in [1.72, 3.3, 4.9]:
			s.box("dark", Vector3(0.09, 3.5, 0.12), Vector3(e * x, 1.8, -0.3))
		for k in 3:  # shutters of the shops beside it
			s.box("steel", Vector3(1.9, 2.6, 0.08), Vector3(e * (6.3 + k * 2.15), 1.4, 0.03))
			for j in 8:
				s.box("dark", Vector3(1.9, 0.02, 0.1), Vector3(e * (6.3 + k * 2.15), 0.3 + j * 0.3, 0.035))
		s.box("trim", Vector3(0.55, TOP - 0.5, 0.45), Vector3(e * (half - 0.3), TOP / 2.0, 0.1))
		s.box("trim", Vector3(0.45, TOP - GROUND, 0.35), Vector3(e * 4.2, (TOP + GROUND) / 2.0, 0.1))
		s.box("lit", Vector3(0.12, 0.5, 0.12), Vector3(e * 1.95, 2.6, 0.1))
		s.box("wood", Vector3(0.6, 0.5, 0.6), Vector3(e * 2.3, 0.35, 0.5))
		s.ball("leaf", 0.45, Vector3(e * 2.3, 0.95, 0.5), 10)
	s.box("dark", Vector3(9.9, 0.12, 0.12), Vector3(0, 3.55, -0.3))
	s.box("wall", Vector3(10.0, 1.45, 0.2), Vector3(0, 4.3, -0.3))
	s.box("floor", Vector3(10.0, 0.1, 8.7), Vector3(0, 0.05, -4.3))
	s.box("plaster", Vector3(10.0, 0.1, 8.6), Vector3(0, 3.9, -4.4))
	for z: float in [-2.2, -4.6, -7.0]:
		s.box("lit", Vector3(3.2, 0.05, 0.25), Vector3(0, 3.83, z))
	# Its back wall with the way to the stairs (-2.4 .. -0.4) and a lift.
	s.box("plaster", Vector3(2.6, 3.9, 0.15), Vector3(-3.7, 1.95, -8.6))
	s.box("plaster", Vector3(5.4, 3.9, 0.15), Vector3(2.3, 1.95, -8.6))
	s.box("plaster", Vector3(2.0, 1.5, 0.15), Vector3(-1.4, 3.15, -8.6))
	s.box("dark", Vector3(2.0, 2.5, 0.1), Vector3(-1.4, 1.2, -9.6))
	s.box("exit", Vector3(0.9, 0.28, 0.06), Vector3(-1.4, 2.65, -8.5))
	s.box("steel", Vector3(1.5, 2.3, 0.06), Vector3(1.6, 1.2, -8.5))
	s.box("dark", Vector3(0.03, 2.3, 0.08), Vector3(1.6, 1.2, -8.48))
	s.box("wood", Vector3(0.8, 1.05, 3.0), Vector3(3.9, 0.55, -5.0))
	s.box("stone", Vector3(0.95, 0.06, 3.2), Vector3(3.9, 1.1, -5.0))
	# Over the door: a roof with light, the name; the edge of every third floor.
	s.box("trim", Vector3(5.4, 0.22, 2.0), Vector3(0, 3.75, 0.8))
	s.box("lit", Vector3(4.6, 0.04, 0.2), Vector3(0, 3.62, 1.2))
	s.box("trim", Vector3(WIDE + 0.5, 0.35, 0.6), Vector3(0, GROUND, 0.1))
	for k in 5:
		s.box("trim", Vector3(WIDE + 0.2, 0.2, 0.3), Vector3(0, GROUND + 7.4 + k * 8.0, 0.05))
	s.box("floor", Vector3(5.0, 0.1, 4.0), Vector3(0, 0.05, 2.0))  # paving to the kerb
	_show_mesh(s, _tower)
	_words(str(_c("name")), 110, Vector3(0, 4.42, 0.45), _tower, Color(1, 0.85, 0.45))


## One storey: up at x = -1.1, round the landing, up at x = 1.1 to the terrace door.
func _build_stairs() -> void:
	var s := D18Shapes.new()
	for k in 14:
		var y := (k + 1) * 2.0 / 14.0
		for f in 2:
			var z := (2.6 - 0.4 * k) * (1.0 if f == 0 else -1.0)
			var x := -1.1 if f == 0 else 1.1
			s.box("slab", Vector3(1.9, 0.3, 0.42), Vector3(x, y + f * 2.0 - 0.15, z))
			s.box("edge", Vector3(1.9, 0.03, 0.05), Vector3(x, y + f * 2.0 + 0.002, z + (0.19 if f == 0 else -0.19)))
			if k % 2 == 0:
				s.box("steel", Vector3(0.04, 0.95, 0.04), Vector3(-0.12 if f == 0 else 0.12, y + f * 2.0 + 0.45, z))
	s.box("slab", Vector3(4.3, 0.2, 2.0), Vector3(0, -0.1, 3.8))
	s.box("slab", Vector3(4.3, 0.2, 1.9), Vector3(0, 1.9, -3.75))
	s.box("slab", Vector3(4.3, 0.2, 1.9), Vector3(0, 3.9, 3.75))
	for f in 2:
		var tilt := Basis(Vector3.RIGHT, atan2(2.0, 5.6) * (1.0 if f == 0 else -1.0))
		s.box("steel", Vector3(0.06, 0.06, 5.95), Vector3(-0.12 if f == 0 else 0.12, 2.05 + f * 2.0, 0), tilt)
		s.box("paint", Vector3(0.03, 1.3, 6.1), Vector3(-2.09 if f == 0 else 2.09, 1.65 + f * 2.0, 0), tilt)
	for e: float in [-1.0, 1.0]:
		s.box("plaster", Vector3(0.1, 8.0, 9.6), Vector3(e * 2.15, 3.5, 0))
	s.box("plaster", Vector3(4.4, 8.0, 0.1), Vector3(0, 3.5, 4.7))
	s.box("plaster", Vector3(4.4, 8.0, 0.1), Vector3(0, 3.5, -4.7))
	s.box("plaster", Vector3(4.4, 0.1, 9.6), Vector3(0, 7.0, 0))
	s.box("paint", Vector3(4.3, 1.3, 0.03), Vector3(0, 0.65, 4.63))
	s.box("paint", Vector3(4.3, 1.3, 0.03), Vector3(0, 2.65, -4.63))
	s.box("door", Vector3(1.2, 2.2, 0.08), Vector3(1.1, 5.1, 4.62))
	s.box("steel", Vector3(1.0, 0.07, 0.1), Vector3(1.1, 5.0, 4.55))
	s.box("exit", Vector3(1.3, 0.35, 0.06), Vector3(1.1, 6.5, 4.6))
	for l: Vector3 in [Vector3(1.0, 1.9, 4.62), Vector3(-1.0, 4.6, -4.62), Vector3(-1.1, 6.6, 4.6)]:
		s.box("lit", Vector3(0.9, 0.12, 0.1), l)
	_show_mesh(s, _stairs)
	_floor_a = _words("7", 260, Vector3(-1.1, 2.3, 4.6), _stairs, Color(0.1, 0.12, 0.12), PI)
	_floor_b = _words("14", 260, Vector3(0.9, 3.9, -4.6), _stairs, Color(0.1, 0.12, 0.12))
	_words(str(_c("exit_text")), 34, Vector3(1.1, 6.5, 4.55), _stairs, Color.BLACK, PI)
	_words(str(_c("exit_text")), 34, Vector3(1.1, 5.7, 4.55), _stairs, Color.WHITE, PI)


func _build_roof() -> void:
	var s := D18Shapes.new()
	var half := WIDE / 2.0
	s.box("slab", Vector3(WIDE, 0.1, DEEP), Vector3(0, 0, -DEEP / 2.0))
	for x in range(-2, 3):
		s.box("dark", Vector3(0.04, 0.01, DEEP), Vector3(x * 4.0, 0.052, -DEEP / 2.0))
	for z in 5:
		s.box("dark", Vector3(WIDE, 0.01, 0.04), Vector3(0, 0.052, -2.0 - z * 4.4))
	for e: float in [-1.0, 1.0]:
		s.box("wall", Vector3(0.25, 1.0, DEEP), Vector3(e * (half - 0.12), 0.5, -DEEP / 2.0))
		s.box("trim", Vector3(0.4, 0.1, DEEP), Vector3(e * (half - 0.12), 1.05, -DEEP / 2.0))
	for z: float in [-0.12, -DEEP + 0.12]:
		s.box("wall", Vector3(WIDE, 1.0, 0.25), Vector3(0, 0.5, z))
		s.box("trim", Vector3(WIDE, 0.1, 0.4), Vector3(0, 1.05, z))
	# The stair house: a dark open door towards +X.
	s.box("wall", Vector3(3.6, 3.0, 4.2), Vector3(-7.4, 1.5, -13.0))
	s.box("trim", Vector3(4.0, 0.18, 4.6), Vector3(-7.4, 3.05, -13.0))
	s.box("tank", Vector3(0.04, 2.2, 1.3), Vector3(-5.59, 1.12, -13.0))
	s.box("door", Vector3(1.15, 2.15, 0.07), Vector3(-5.0, 1.12, -12.32))
	s.box("lit", Vector3(0.14, 0.14, 0.7), Vector3(-5.52, 2.55, -13.0))
	# Water tanks on their stands, air conditioners, a dish, pipes, washing.
	for t: Vector3 in [Vector3(-8.8, 0, -4.2), Vector3(-5.9, 0, -4.2), Vector3(8.6, 0, -19.0)]:
		for c in 4:
			s.box("steel", Vector3(0.1, 1.4, 0.1), t + Vector3(-0.7 if c % 2 else 0.7, 0.7, -0.7 if c < 2 else 0.7))
		s.box("slab", Vector3(1.9, 0.12, 1.9), t + Vector3.UP * 1.45)
		s.cyl("tank", 0.95, 1.7, t + Vector3.UP * 2.35, "y", 20)
		for r in 3:
			s.cyl("tank", 1.0, 0.09, t + Vector3.UP * (1.85 + r * 0.5), "y", 20)
		s.cyl("tank", 0.95, 0.35, t + Vector3.UP * 3.37, "y", 20, 0.3)
	for k in 4:
		var a := Vector3(-3.5 + k * 1.7, 0.45, -20.6)
		s.box("steel", Vector3(1.1, 0.8, 0.5), a)
		s.cyl("dark", 0.3, 0.05, a + Vector3(0.15, 0, 0.26), "z", 16)
	s.cyl("steel", 0.05, WIDE - 2.0, Vector3(0, 0.25, -21.3), "x", 8)
	s.cyl("steel", 0.05, 1.6, Vector3(9.8, 0.8, -7.5), "y", 8)
	s.cyl("steel", 0.6, 0.15, Vector3(9.7, 1.7, -7.4), "z", 18, 0.15)
	for x: float in [6.6, 10.6]:
		s.cyl("steel", 0.04, 2.1, Vector3(x, 1.05, -3.2), "y", 8)
	s.box("dark", Vector3(4.0, 0.015, 0.015), Vector3(8.6, 2.05, -3.2))
	for k in 5:
		s.box("cloth%d" % (k % 3 + 1), Vector3(0.6, 0.8 + 0.2 * (k % 2), 0.02), Vector3(7.1 + k * 0.75, 1.6 - 0.1 * (k % 2), -3.2))
	s.cyl("steel", 0.06, 5.0, Vector3(-7.4, 5.5, -13.0), "y", 8)
	s.ball("red", 0.18, Vector3(-7.4, 8.1, -13.0), 10)
	for x: float in [-half + 0.3, half - 0.3]:
		s.ball("red", 0.13, Vector3(x, 1.25, -0.3), 8)
	_show_mesh(s, _roof)


# --- where it stands ----------------------------------------------------------------------------

## Beside the second row, on Arjun's side; the houses there make room.
func place() -> void:
	var here := blockade.race.drive.road_at(blockade.second - DOOR)
	var dir: Vector3 = here[1]
	var side := float(blockade.lead_side)
	var z := dir.cross(Vector3.UP) * -side
	site = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), (here[0] as Vector3) - z * OUT)
	_tower.transform = site
	_stairs.transform = site.translated_local(STAIRS)
	_roof.transform = site.translated_local(Vector3.UP * TOP)
	_tower.visible = true
	D42Roofs.street(_tower.global_position.y)
	_make_room()
	_open_rail(_f("rail_gap") / 2.0)


## The rail beside the road is open before the door: they go straight in.
func _open_rail(half: float) -> void:
	var at := blockade.race.drive.to_global(site * Vector3(0, 0, RAIL))
	blockade.race.drive.rail.set_shader_parameter("gap", Vector3(at.x, at.z, half))


func _make_room() -> void:
	var back := site.affine_inverse()
	for pair: Array in blockade.race.drive.standing:
		var spots: Array = pair[1]
		if (back * (spots[0] as Transform3D).origin).length() > 700.0:
			continue
		for i in spots.size():
			var t: Transform3D = spots[i]
			var of: Transform3D = pair[2][i]  # (what stands on a house goes with it)
			var l := back * of.origin
			var away := false
			if of.basis.y.length() > 5.0:  # a house
				away = l.z < 2.0 and l.z > -45.0 and absf(l.x) < WIDE / 2.0 + of.basis.z.length() / 2.0 + 0.3
				if parkour and l.z < 2.0 and l.z > -500.0 and absf(l.x) < 24.0 + maxf(of.basis.x.length(), of.basis.z.length()) / 2.0:
					away = true
			else:  # a tree or a post before the door
				away = absf(l.x) < 6.5 and l.z > -1.0 and l.z < 4.1
			if away:
				var mm: MultiMesh = (pair[0] as MultiMeshInstance3D).multimesh
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), t.origin + Vector3.DOWN * 5.0))
				_hidden.append([mm, i, t])
	for s: Array in blockade.race.drive.shops:  # the big shops, by their middle
		var n: Node3D = s[0]
		var size: Vector3 = s[1]
		var l := back * (n.transform * Vector3(0, 0, -size.y / 2.0))
		if l.z < 2.0 and (l.z > -45.0 and absf(l.x) < WIDE / 2.0 + size.x / 2.0 + 0.3 or parkour and l.z > -500.0 and absf(l.x) < 24.0 + size.x / 2.0):
			n.visible = false

## More houses all round, only for the view from the roof.
func _make_skyline() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	var drive := blockade.race.drive
	var road := []
	for k in range(-16, 17):
		road.append(site.affine_inverse() * (drive.road_at(maxf(blockade.second + k * 22.0, 0.0))[0] as Vector3))
	var walls: Array = Config.value("d18_drive", "walls")
	var places := []
	var colors := []
	for i in int(D19Detail.value("skyline")):
		var a := rng.randf() * TAU
		var r := rng.randf_range(55.0, 330.0)
		var at := Vector3(cos(a) * r, 0, sin(a) * r - DEEP / 2.0)
		var free := true
		for p: Vector3 in road:
			if Vector2(p.x - at.x, p.z - at.z).length() < 48.0:
				free = false
		if parkour and at.z < 0.0 and at.z > -510.0 and absf(at.x) < 38.0:  # the way over the roofs
			free = false
		if not free:
			continue
		var h := rng.randf_range(16.0, 40.0) + (rng.randf_range(10.0, 45.0) if rng.randf() < 0.35 else 0.0)
		var dig := D19Course.DIG if parkour else 0.0  # (their feet are under the ground)
		places.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)).scaled_local(Vector3(rng.randf_range(14, 26), h + dig, rng.randf_range(14, 26))), at + Vector3(0, (h - dig) / 2.0 - TOP, 0)))
		colors.append(walls[rng.randi() % walls.size()])
	if D42Roofs.on():      # Draft 42
		if is_instance_valid(_dress):
			_dress.queue_free()
		if parkour:
			for k in range(17, 46):
				for e: float in [-1.0, 1.0]:
					road.append(site.affine_inverse() * (drive.road_at(maxf(blockade.second + e * k * 22.0, 0.0))[0] as Vector3))
			D42Roofs.more(places, colors, road, walls)
		_dress = D42Roofs.new()
		_dress.dress(places, colors)
		_dress.show_all(_roof)
	_fill(_skyline, places, colors)


func reset() -> void:
	if parkour:
		parkour.reset()
	shot = ""
	at_top = false
	_runs.clear()
	for n: Node3D in [_tower, _stairs, _roof, _lamp]:
		n.visible = false
	for h: Array in _hidden:
		(h[0] as MultiMesh).set_instance_transform(h[1], h[2])
	for s: Array in blockade.race.drive.shops:
		(s[0] as Node3D).visible = true
	_hidden.clear()
	_open_rail(0.0)
	blockade.race.drive.cam.far = 900.0


# --- the pictures ----------------------------------------------------------------------------------

func begin() -> void:
	at_top = false
	_make_skyline()
	if blockade.mafia and not blockade.mafia.gang.is_empty() and not blockade.mafia.gang[0].visible:
		blockade.mafia.line_up()  # (SKIP AREA before the talk)
	blockade._shot = "talk"  # (the camera stands where look() puts it)
	_cut("street")


func gang() -> Array[D4Rig]:
	var list: Array[D4Rig] = []
	if blockade.mafia:
		list.append_array(blockade.mafia.others)
		list.append_array(blockade.mafia.gang)
	return list


## The drivers and the NPC run after them; the mafia walks in briskly behind,
## the leader first, the others in rows of three.
func _walks(r: D4Rig) -> bool:
	return blockade.mafia != null and (blockade.mafia.gang.has(r) or blockade.mafia.newcomers.has(r))


func _row(r: D4Rig) -> int:
	return (blockade.mafia.gang.find(r) + 2) / 3


## Metres to the side in his row (-1, 0, 1).
func _lane(r: D4Rig) -> float:
	var i := blockade.mafia.gang.find(r)
	return 0.0 if i == 0 else float((i - 1) % 3 - 1)


func step(delta: float) -> void:
	if shot == "":
		return
	_t += delta
	for r in _runs.duplicate():
		_step_run(r, delta)
	if parkour and parkour.active():
		parkour.step(delta)
		return
	if parkour and shot == "roof" and _t > D19Parkour._f("door_seconds"):  # nobody waits for them: on to the edge
		parkour.begin()
		return
	if parkour and shot == "gang" and _t > float((_c("seconds") as Dictionary).gang):
		parkour.begin()
		return
	if shot != "end" and _t > float((_c("seconds") as Dictionary)[shot]):
		_cut(SHOTS[SHOTS.find(shot) + 1])
	elif shot == "end" and blockade.stage == "run" and _t > float((_c("seconds") as Dictionary).end):
		blockade._end()


## SKIP AREA: true = something else is on now, false = to the end card.
func skip() -> bool:
	if parkour:
		if parkour.active():
			return parkour.skip()
		_cut("gang")
		parkour.begin()
		parkour.start_play()
		return true
	if shot != "end":
		_cut("end")
	return false


## In the building's frame.
func _look(from: Vector3, at: Vector3, fov: float, light: Vector3, energy := 2.2) -> void:
	blockade._cam_from = site * from
	blockade._look = site * at
	blockade._fov = fov
	_lamp.position = site * light
	_lamp.light_energy = energy
	_lamp.visible = true


func _cut(to: String) -> void:
	shot = to
	_t = 0.0
	_runs.clear()
	var people := blockade.people
	var others := gang()
	var up := Vector3.UP * TOP
	var speed := _f("run_speed")
	var chase := _f("chase_speed")
	var walk := _f("mafia_speed")
	var inside := to in ["stairs", "chase", "top"]
	_stairs.visible = inside
	_roof.visible = to in ["roof", "gang", "end"]
	at_top = _roof.visible
	blockade.race.drive.cam.far = 45.0 if inside else 900.0
	blockade._light.visible = to == "street"
	if to != "street":
		for p in people + others:
			_hide(p)
	match to:
		"street":
			var s := float(blockade.lead_side)  # (the wrecks lie at +X or -X)
			_look(Vector3(6.6 * s, 4.1, 13.8), Vector3(-0.2, 0.9, 4.2), 58.0, Vector3(0, 3.2, 2.4), 3.0)
			AudioCues.play("driver_yell", 0.95)
			for i in people.size():
				_run(people[i], [_side(i, 5.0, 0.55), _side(i, 1.0, 0.45), _side(i, -3.0, 0.4), Vector3(-1.4, 0.1, -8.8)], speed, 0.12 * i)
			for i in others.size():
				var r := others[i]
				if _walks(r):
					var x := _lane(r)
					_run(r, [Vector3(x * 0.8, 0.1, 5.2), Vector3(x * 0.8, 0.1, 1.0), Vector3(x * 0.7, 0.1, -3.0), Vector3(-1.4 + x * 0.4, 0.1, -8.8)], walk, _f("mafia_wait") + 0.45 * _row(r))
				else:  # round the front of the mafia, then after them
					var round_ := site.affine_inverse() * blockade._spot(5.2 + 0.7 * i, 0.0)
					_run(r, [Vector3(round_.x, 0.1, round_.z), _side(i, 5.0, 0.6), _side(i, 1.0, 0.5), _side(i, -3.0, 0.4), Vector3(-1.4, 0.1, -8.8)], chase, _f("gang_wait") + 0.2 * i)
		"lobby":
			AudioCues.play("shop_door")
			_look(Vector3(2.3, 1.75, -7.6), Vector3(-0.5, 1.05, 0.5), 62.0, Vector3(0.6, 3.3, -4.0), 1.8)
			for i in people.size():
				_start(people[i], [_side(i, 1.6 + 1.1 * i, 0.4), _side(i, -3.5, 0.5), Vector3(-1.4, 0.1, -7.0), Vector3(-1.4, 0.1, -9.2)], speed, 0.0)
			for i in others.size():
				var r := others[i]
				if _walks(r):
					var x := _lane(r)
					_start(r, [Vector3(x * 0.8, 0.1, 6.0), Vector3(x * 0.75, 0.1, -3.5), Vector3(-1.4 + x * 0.5, 0.1, -7.0), Vector3(-1.4 + x * 0.4, 0.1, -9.2)], walk, 1.1 + 0.45 * _row(r))
				else:
					_start(r, [_side(i, 7.2 + 1.0 * i, 0.5), _side(i, -3.5, 0.5), Vector3(-1.4, 0.1, -7.0), Vector3(-1.4, 0.1, -9.2)], chase, 0.0)
		"stairs", "chase":
			_floor_a.text = "7" if to == "stairs" else "11"
			_look(STAIRS + Vector3(1.55, 3.75, -4.2), STAIRS + Vector3(-1.0, 1.05, 1.6), 62.0, STAIRS + Vector3(0.2, 3.9, -2.0), 1.7)
			if to == "chase":
				AudioCues.play("snap_scream", 0.9)
				blockade._cam_from = site * (STAIRS + Vector3(0.1, 5.2, -4.4))
			var who: Array[D4Rig] = people if to == "stairs" else others
			for i in who.size():
				var x := -1.1 + (0.38 if i % 2 else -0.38)
				var way := [Vector3(x, 0, 4.2 - 0.0 * i), Vector3(x, 0, 2.9), Vector3(x, 2, -2.9), Vector3(x * 0.6, 2, -3.7 - 0.25 * (i % 2)), Vector3(-x, 2, -3.2), Vector3(-x, 4, 2.9)]
				var go := walk if _walks(who[i]) else _f("stairs_speed") * (1.12 if to == "chase" else 1.0)
				var wait := 0.34 * i if not _walks(who[i]) else 0.9 + 0.36 * (i - 3)
				_start(who[i], way.map(func(v: Vector3) -> Vector3: return v + STAIRS), go, wait)
		"top":
			_floor_b.text = "14"
			_look(STAIRS + Vector3(-1.6, 5.75, 4.3), STAIRS + Vector3(1.0, 3.3, -1.6), 64.0, STAIRS + Vector3(0.4, 6.2, 2.0), 1.7)
			for i in people.size():
				var x := 1.1 + (0.36 if i % 2 else -0.36)
				var way := [Vector3(x, 2, -3.4), Vector3(x, 2, -2.9), Vector3(x, 4, 2.9), Vector3(1.1, 4, 4.5)]
				_start(people[i], way.map(func(v: Vector3) -> Vector3: return v + STAIRS), _f("stairs_speed"), 0.34 * i)
		"roof":
			AudioCues.play("door_slam")
			if parkour:  # out of the door and straight on to the edge
				_look(up + Vector3(2.4, 1.5, -17.2), up + Vector3(-3.2, 1.05, -13.2), 62.0, up + Vector3(-2.4, 2.9, -13.6), 2.8)
				for i in people.size():
					_start(people[i], [up + Vector3(-5.9, 0.05, -13.0), up + Vector3(-4.4, 0.05, -13.0), up + Vector3(4.4 + 0.5 * (i % 3), 0.05, -17.0 - 0.5 * i), up + Vector3(6.0, 0.05, -20.5)], 6.6, 0.22 * i)
				shot_changed.emit(to)
				return
			for p in people:
				if D19Hurt.of(p):  # up here they stand and fight
					D19Hurt.of(p).start(1)
			_look(up + Vector3(0.6, 1.9, -8.6), up + Vector3(-3.4, 1.05, -13.0), 58.0, up + Vector3(-3.4, 2.9, -12.2), 2.6)
			for i in people.size():
				_start(people[i], [up + Vector3(-5.9, 0.05, -13.0), up + Vector3(-4.4, 0.05, -13.0), _on_roof(LINE[i])], speed, 0.3 * i, "turn")
		"gang":
			_look(up + Vector3(8.2, 2.35, -9.2), up + Vector3(-1.5, 0.9, -13.6), 54.0, up + Vector3(1.4, 3.6, -11.6), 3.2)
			for i in people.size():
				_stand(people[i], LINE[i], Vector2(-6, -13), "fight_idle")
			for i in others.size():
				_start(others[i], [up + Vector3(-5.9, 0.05, -13.0), up + Vector3(-4.6, 0.05, -13.0), _on_roof(GANG[i])], walk if _walks(others[i]) else speed, 0.26 * i if not _walks(others[i]) else 0.7 + 0.4 * _row(others[i]) + 0.12 * _lane(others[i]), "turn")
		"end":
			_look(up + Vector3(-0.4, 1.35, -12.4), up + Vector3(4.8, 1.15, -13.1), 50.0, up + Vector3(1.6, 3.0, -12.4), 2.4)
			for i in people.size():
				_stand(people[i], LINE[i], Vector2(-2, -13), "fight_idle")
	shot_changed.emit(to)


## The place of runner `i` in the door's frame, `z` metres before the door.
func _side(i: int, z: float, apart: float) -> Vector3:
	return Vector3(((i % 3) - 1) * apart, 0.1, z)


func _on_roof(p: Vector2) -> Vector3:
	return Vector3(p.x, TOP + 0.05, p.y)


# --- the people --------------------------------------------------------------------------------------

func _hide(r: D4Rig) -> void:
	r.visible = false
	r.process_mode = Node.PROCESS_MODE_DISABLED


func _show(r: D4Rig, at: Vector3) -> void:
	r.position = site * at
	r.visible = true
	r.process_mode = Node.PROCESS_MODE_INHERIT
	r._last_position = r.global_position


func _face(r: D4Rig, to: Vector3) -> void:
	if Vector2(to.x, to.z).length() > 0.001:
		r.rotation.y = atan2(-to.x, -to.z)


func _stand(r: D4Rig, at: Vector2, look: Vector2, clip: String) -> void:
	_show(r, _on_roof(at))
	_face(r, site.basis * Vector3(look.x - at.x, 0, look.y - at.y))
	r.play(clip)
	r.anim.seek(randf() * r.length_of(clip), true)


## Starts at the first place (hidden until his turn); _run: from where he is.
func _start(r: D4Rig, way: Array, speed: float, wait: float, then: Variant = "") -> void:
	_show(r, way[0])
	_face(r, site.basis * ((way[1] as Vector3) - (way[0] as Vector3)))
	r.visible = wait <= 0.0
	_run(r, way.slice(1), speed, wait, then)


func _run(r: D4Rig, way: Array, speed: float, wait: float, then: Variant = "") -> void:
	_runs.append({"rig": r, "way": way.map(func(v: Vector3) -> Vector3: return site * v), "speed": speed, "wait": wait, "then": then, "y": r.position.y, "on": false})


func _step_run(m: Dictionary, delta: float) -> void:
	var r: D4Rig = m.rig
	m.wait -= delta
	if float(m.wait) > 0.0:
		return
	if not m.on:
		m.on = true
		r.visible = true
		if _walks(r) and float(m.speed) < 3.5:
			r.play("walk", float(m.speed) / 1.3, randf() * 0.4)
		else:
			r.play("run", clampf(float(m.speed) / 5.0, 0.7, 1.4), randf() * 0.4)
	var at := Vector3(r.position.x, m.y, r.position.z)
	var to: Vector3 = (m.way as Array)[0] - at
	var go := float(m.speed) * delta
	if to.length() <= go:
		(m.way as Array).pop_front()
		if (m.way as Array).is_empty():
			_runs.erase(m)
			if m.then is Callable:
				(m.then as Callable).call(r)
			elif m.then == "turn":
				r.play("fight_idle")
				_face(r, site.basis * Vector3(-1.0 if blockade.people.has(r) else 1.0, 0, 0))
			else:
				_hide(r)
		return
	at += to.normalized() * go
	m.y = at.y
	r.position = at
	r.rotation.y = lerp_angle(r.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-12.0 * delta))
