class_name D26Vastra
extends D18SuitShop
## Draft 26: "Shubha Vastra", the clothes shop of stop 1 made in Blender
## (C:/game DeV/LAST RIDE/blender_map1/shop1_clothes.py), approved on 2026-12-24;
## [d26_vastra] in data/draft4.cfg. It stands in place of D18SuitShop (the old one comes
## back with enabled = false) and keeps its door, his way in and his changing room.
## New: the shopkeeper behind the counter greets him before he changes.
## The meshes: assets/models/map1/vastra[_low]_*.res (scripts/tools/make_map1_meshes.gd).

const PARTS := "res://assets/models/map1/"
const PICS := "res://assets/textures/map1/"

var keeper: D4Rig


static func on() -> bool:
	return Config.has_value("d26_vastra", "enabled") and bool(Config.value("d26_vastra", "enabled")) and D18SuitShop.on()


static func _v(key: String) -> Variant:
	return Config.value("d26_vastra", key)


func build(d: float, counter_side: float) -> void:
	name = "SuitShop"
	add_to_group("d18_suit_shop")
	position = Track.point(d, counter_side)
	var far := D19Detail.value("shop_far")
	var near := D19Detail.value("vastra_inside")
	_part("outside", self, far)
	_part("outside_glass", self, far)
	_part("inside", self, near)
	for k in 2:  # [0]: the leaf at z < 0, as in D18SuitShop._open
		var leaf := Node3D.new()
		add_child(leaf)
		var side := "door_r" if k == 0 else "door_l"
		_part(side, leaf, far)
		_part(side + "_glass", leaf, near)
		leaf.position = Vector3(FACE - 0.08, 0, (-1.0 if k == 0 else 1.0) * DOOR / 2.0)
		_leaves.append(leaf)
	for k in 3:  # the curtains of the changing rooms: the first is his
		var c := Node3D.new()
		add_child(c)
		_part("curtain", c, near)
		c.position = Vector3(-7.25, 1.22, ROOM.z + 0.845 - 1.6 * k)
		if k == 0:
			_curtain = c
			c.scale.z = 0.16
	# From far away a warm picture-less pane stands for the room.
	var pane := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(16.9, 3.9)
	q.material = D18Shapes.material(_v("far_color"), 0.9, 0.0, 0.35)
	pane.mesh = q
	pane.position = Vector3(FACE - 0.4, 2.2, 0)
	pane.rotation.y = PI / 2.0
	pane.visibility_range_begin = near
	pane.visibility_range_end = far
	add_child(pane)

	var lamp := OmniLight3D.new()  # for the people inside; the room has its own baked light
	lamp.position = Vector3(-4.6, 3.6, 0)
	lamp.omni_range = 9.0
	lamp.light_color = Color(1, 0.84, 0.62)
	lamp.light_energy = float(_v("lamp"))
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = near * 0.6
	lamp.distance_fade_length = 10.0
	add_child(lamp)
	_cam = Camera3D.new()
	_cam.fov = 58.0
	_cam.far = 1500.0
	add_child(_cam)
	_keeper(near)

	var hw := _f("width") / 2.0
	var pane_w := hw - DOOR - 0.1
	for e: float in [-1.0, 1.0]:
		_solid(Vector3(0.3, 4.4, pane_w), Vector3(FACE, 2.2, e * (DOOR + 0.1 + pane_w / 2.0)))
		_solid(Vector3(8.0, 4.4, 0.3), Vector3(-5.0, 2.2, e * (hw - 0.15)))
		_solid(Vector3(0.8, 2.6, 0.9), Vector3(-0.55, 1.3, e * 1.95))  # the foot of the porch
		_solid(Vector3(0.5, 1.2, 0.5), Vector3(0.25, 0.6, e * 2.75))  # the plants
	_solid(Vector3(0.3, 4.4, hw * 2.0), Vector3(-9.0, 2.2, 0))
	_solid(Vector3(0.9, 1.1, 3.06), Vector3(-7.3, 0.55, 3.4))  # the counter
	_door_shape = _solid(Vector3(0.2, 2.9, DOOR * 2.0), Vector3(FACE, 1.45, 0))


func _part(part: String, to: Node3D, far: float) -> void:
	var tag := "vastra_low" if D19Detail.low() else "vastra"
	var mesh: ArrayMesh = load(PARTS + tag + "_" + part + ".res")
	var mi := MeshInstance3D.new()
	mi.name = part.to_pascal_case()
	mi.mesh = mesh
	for i in mesh.get_surface_count():
		mi.set_surface_override_material(i, _look(tag, part, mesh.surface_get_name(i)))
	mi.visibility_range_end = far
	if part != "outside":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(mi)


func _look(tag: String, part: String, kind: String) -> Material:
	if kind == "glass":
		var g := D18Shapes.material(_v("glass"), 0.05, 0.1)
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		return g
	var inside := part != "outside"
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d26_baked.gdshader")
	if part in ["inside", "outside"]:
		m.set_shader_parameter("light_map", load(PICS + tag + "_" + part + ".res"))
	m.set_shader_parameter("baked", 0.0 if not inside or kind == "glow" else float(_v("baked")) * (1.0 if part == "inside" else 0.22))
	m.set_shader_parameter("shade", 0.0 if inside else float(_v("corners")))
	m.set_shader_parameter("own", float(_v("own_light")) if inside else 1.0)
	m.set_shader_parameter("glow", float(_v("glow")) if kind == "glow" else 0.0)
	m.set_shader_parameter("rough", {"gold": 0.35, "shine": 0.25}.get(kind, 0.8))
	m.set_shader_parameter("metal", 0.35 if kind == "gold" else 0.0)
	return m


## The shopkeeper: behind the counter, looking at the door.
func _keeper(near: float) -> void:
	keeper = D4Rig.new()
	keeper.setup(HumanoidRig.Look.PLAYER, Config.value("humanoid", "player_shirt_color"))
	keeper.set_meta("friend", true)  # (not Player 1: no D25Hero)
	var skin := D18Shapes.material(_v("keeper_skin"), 0.8)
	for piece: MeshInstance3D in keeper._pieces:
		var m := piece.material_override as StandardMaterial3D
		if m and m.albedo_color.is_equal_approx(Config.value("humanoid", "skin_color")):
			piece.material_override = skin
	if not D27Cast.suit_up(keeper, "keeper"):
		D18Suit.wear(keeper, _v("keeper_suit"), _v("keeper_tie"))
	D22Doings.give(keeper)
	add_child(keeper)
	keeper.position = _v("keeper_at")
	keeper.rotation.y = float(_v("keeper_turn"))
	keeper.play("idle")
	for g: GeometryInstance3D in keeper.find_children("*", "GeometryInstance3D", true, false):
		g.visibility_range_end = near


func change(main: Node, wear: Callable) -> void:
	var p: Player = main.player
	p.input_enabled = false
	main.hud.set_on_foot_controls(false)
	main.hud.show_message("")
	_look_from(Vector3(4.6, 2.3, 3.3), Vector3(-3.0, 1.5, -0.6))
	_open(true)
	await _walk(p, [Vector3(0.7, 0, 0), Vector3(-3.0, 0, 0), Vector3(-4.6, 0, 1.3)])
	# The shopkeeper greets him.
	_look_from(_v("greet_from"), _v("greet_at"))
	keeper.play("do/talk")
	var rig := p._rig as D4Rig
	var look := D26Look.at(rig, keeper) if rig else null  # he looks up at him
	var time := float(_v("greet_time"))
	D16Bubble.say(self, keeper, "", str(_v("greeting")), time)
	await get_tree().create_timer(time).timeout
	keeper.play("idle")
	if look:
		look.done()
	_look_from(Vector3(-3.7, 1.9, 0.5), Vector3(-7.3, 1.2, ROOM.z + 0.35))
	await _walk(p, [Vector3(-5.6, 0, ROOM.z + 0.6), Vector3(-6.4, 0, ROOM.z), ROOM])
	await _draw_curtain(1.1)
	AudioCues.play("cloth_change")
	await get_tree().create_timer(_f("change_time") * 0.6).timeout
	wear.call()
	await get_tree().create_timer(_f("change_time") * 0.4).timeout
	await _draw_curtain(0.16)
	await _walk(p, [Vector3(-6.2, 0, ROOM.z)])
	await get_tree().create_timer(_f("show_off")).timeout
	await _walk(p, [Vector3(-4.6, 0, -0.6)])
	_look_from(Vector3(4.6, 2.0, -2.6), Vector3(-2.0, 1.3, 0.3))
	await _walk(p, [Vector3(-2.6, 0, 0), Vector3(2.2, 0, 0)])
	_open(false)
	main.follow_camera.begin(p, -PI / 2.0)  # looking at the waiting auto
	main.hud.set_on_foot_controls(true)
	p.input_enabled = true
