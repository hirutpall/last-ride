class_name D18SuitShop
extends Node3D
## Draft 18: the big glass clothes store at stop 1 ([d18_suit_shop] in
## data/draft4.cfg). Glass front with two sliding glass doors, a lit showroom
## behind it and changing rooms with curtains. BUY WEDDING SUIT (D18Stops)
## runs change(): Player 1 walks in, changes behind the curtain and walks out.
## Made by RoadBuilder._build_shops in place of the old front, with its own
## collision. Same local space as D18Stores: +x the road, face at x = -1.

const FACE := -1.0
const DOOR := 1.3  # half the door opening
const ROOM := Vector3(-8.1, 0.0, -3.4)  # inside his changing room

var _leaves: Array[Node3D] = []
var _curtain: Node3D
var _door_shape: CollisionShape3D
var _cam: Camera3D


static func on() -> bool:
	return Config.has_value("d18_suit_shop", "enabled") and bool(Config.value("d18_suit_shop", "enabled")) and D18Stores.kind(0) == "clothes"


static func _f(key: String) -> float:
	return float(Config.value("d18_suit_shop", key))


## Metres of street the store needs on each side of the stop.
static func half_clear() -> float:
	return _f("width") / 2.0 + 0.6


func build(d: float, counter_side: float) -> void:
	name = "SuitShop"
	add_to_group("d18_suit_shop")
	position = Track.point(d, counter_side)
	var w := _f("width")
	var h := _f("height")
	var g := _f("ground_floor")
	var hw := w / 2.0
	var back := FACE - _f("depth")
	var mid := (FACE + back) / 2.0
	var deep := _f("depth")
	var mats := D18Stores.materials()
	var s := D18Shapes.new()

	# Shell: floor, lit back wall, sides, the upper floors.
	s.box("marble", Vector3(deep, 0.05, w), Vector3(mid, 0.0, 0))
	s.box("red", Vector3(3.6, 0.02, 1.9), Vector3(0.4, 0.03, 0))
	s.box("shop_wall", Vector3(0.1, g, w), Vector3(back + 0.05, g / 2.0, 0))
	s.box("warm", Vector3(0.06, 0.12, w - 0.6), Vector3(back + 0.16, g - 0.5, 0))
	s.box("wood", Vector3(0.1, 0.9, w), Vector3(back + 0.12, 0.45, 0))
	for row in 4:  # shelves of folded shirts along the back wall
		var y := 1.15 + 0.6 * row
		s.box("wood", Vector3(0.45, 0.05, hw + 1.6), Vector3(back + 0.3, y, hw / 2.0 - 1.0))
		for k in 17:
			var sh := 0.12 + 0.05 * ((k * 5 + row * 3) % 6)
			s.box(["white", "navy", "pink", "cloth", "maroon", "blue", "black"][(k * 3 + row * 2) % 7], Vector3(0.34, sh, 0.42), Vector3(back + 0.32, y + 0.025 + sh / 2.0, -1.5 + 0.6 * k))
	for e: float in [-1.0, 1.0]:
		s.box("cream", Vector3(deep, g, 0.25), Vector3(mid, g / 2.0, e * (hw - 0.125)))
	s.box("cream", Vector3(deep, h - g, w), Vector3(mid, (h + g) / 2.0, 0))
	# Glass front: one sheet each side of the door, one over it, gold bars.
	var pane := hw - DOOR - 0.1
	for e: float in [-1.0, 1.0]:
		var zc := e * (DOOR + pane / 2.0)
		s.box("glass", Vector3(0.04, g, pane), Vector3(FACE, g / 2.0, zc))
		s.box("gold", Vector3(0.12, 0.12, pane), Vector3(FACE, 0.08, zc))
		for k in 5:
			s.box("gold", Vector3(0.1, g, 0.07), Vector3(FACE, g / 2.0, e * (DOOR + pane * k / 4.0)))
	s.box("glass", Vector3(0.04, g - 2.95, DOOR * 2.0), Vector3(FACE, (g + 2.95) / 2.0, 0))
	s.box("gold", Vector3(0.16, 0.12, DOOR * 2.0), Vector3(FACE, 2.92, 0))
	# The upper floors: a glass wall in gold bars, sign band and roof line.
	var y0 := g + 1.7
	s.box("navy", Vector3(0.3, 1.6, w), Vector3(FACE + 0.1, g + 0.8, 0))
	for y: float in [g, g + 1.6]:
		s.box("gold", Vector3(0.38, 0.09, w + 0.1), Vector3(FACE + 0.12, y, 0))
	s.box("glass_up", Vector3(0.06, h - y0 - 0.3, w - 0.5), Vector3(FACE + 0.02, (h + y0 - 0.3) / 2.0, 0))
	for k in 11:
		s.box("gold", Vector3(0.1, h - y0 - 0.3, 0.06), Vector3(FACE + 0.06, (h + y0 - 0.3) / 2.0, -hw + 0.25 + (w - 0.5) * k / 10.0))
	for k in 4:
		s.box("gold", Vector3(0.1, 0.07, w - 0.5), Vector3(FACE + 0.06, lerpf(y0, h - 0.3, k / 3.0), 0))
	s.box("gold", Vector3(0.45, 0.35, w + 0.2), Vector3(FACE + 0.05, h, 0))

	# Showroom: dummies in the windows, suits on rails, tables, the till, lamps.
	for e: float in [-1.0, 1.0]:
		s.box("wood", Vector3(1.3, 0.15, pane - 0.6), Vector3(-2.0, 0.1, e * (DOOR + 0.4 + pane / 2.0)))
		for k in 4:
			D18Stores._dummy(s, Vector3(-1.9, 0.18, e * (DOOR + 1.1 + (pane - 1.6) * k / 3.0)), ["navy", "maroon", "black", "cloth"][(k + int(e > 0)) % 4])
		s.cyl("steel", 0.02, 4.4, Vector3(-5.4, 1.85, e * (hw - 0.6)), "x", 8)
		for k in 24:
			s.box(["navy", "black", "cloth", "maroon", "white"][k * 7 % 5], Vector3(0.09, 0.85, 0.42), Vector3(-7.4 + 0.175 * k, 1.38, e * (hw - 0.6)))
	for z: float in [3.6, 6.0]:
		s.box("wood", Vector3(1.7, 0.8, 1.1), Vector3(-5.0, 0.42, z))
		for k in 8:
			s.box(["white", "navy", "pink", "cloth"][k % 4], Vector3(0.34, 0.1, 0.42), Vector3(-5.6 + 0.4 * (k % 4), 0.88 + 0.1 * (k / 4), z + 0.25 * (1 if k % 2 else -1)))
	s.box("wood", Vector3(0.9, 1.0, 2.6), Vector3(-7.6, 0.52, 3.4))
	s.box("marble", Vector3(1.0, 0.06, 2.7), Vector3(-7.6, 1.04, 3.4))
	s.box("dark", Vector3(0.3, 0.3, 0.4), Vector3(-7.6, 1.22, 2.9))
	for x: float in [-3.2, -6.4]:
		for k in 5:
			s.cyl("light", 0.28, 0.06, Vector3(x, g - 0.04, -hw + w * (k + 0.5) / 5.0), "y", 14)
	# Changing rooms: wooden walls, a mirror, curtains (his is moved by change()).
	for k in 4:
		s.box("wood", Vector3(1.7, 2.5, 0.08), Vector3(back + 0.9, 1.25, ROOM.z + 0.8 - 1.6 * k))
	s.box("gold", Vector3(0.08, 0.1, 4.9), Vector3(back + 1.75, 2.5, ROOM.z - 1.6))
	s.box("steel", Vector3(0.03, 1.7, 0.7), Vector3(back + 0.12, 1.1, ROOM.z))
	for k: int in [1, 2]:
		_folds(s, Vector3(back + 1.75, 1.25, ROOM.z - 0.72 - 1.6 * k))
	_mesh(s, mats, self)
	D18Stores._sign(self, str(D18Stores._c("clothes_kn")), Vector3(FACE + 0.28, g + 1.15, 0), 0.0062, Color(1, 0.86, 0.5), true)
	D18Stores._sign(self, str(D18Stores._c("clothes_name")), Vector3(FACE + 0.28, g + 0.45, 0), 0.0078, Color(1, 0.86, 0.5))

	for e: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		add_child(leaf)
		var ls := D18Shapes.new()
		ls.box("glass", Vector3(0.04, 2.8, DOOR), Vector3(0, 1.45, 0))
		for y: float in [0.08, 2.83]:
			ls.box("gold", Vector3(0.07, 0.08, DOOR), Vector3(0, y, 0))
		for z: float in [-DOOR / 2.0 + 0.03, DOOR / 2.0 - 0.03]:
			ls.box("gold", Vector3(0.07, 2.8, 0.06), Vector3(0, 1.45, z))
		ls.cyl("steel", 0.025, 1.1, Vector3(0.08, 1.25, -e * (DOOR / 2.0 - 0.18)), "y", 8)
		_mesh(ls, mats, leaf)
		leaf.position = Vector3(FACE - 0.08, 0, e * DOOR / 2.0)
		_leaves.append(leaf)
	_curtain = Node3D.new()
	add_child(_curtain)
	_curtain.position = Vector3(back + 1.75, 1.25, ROOM.z - 0.72)
	var cs := D18Shapes.new()
	_folds(cs, Vector3.ZERO)
	_mesh(cs, mats, _curtain)
	_curtain.scale.z = 0.16

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-4.6, g - 0.8, 0)
	lamp.omni_range = 11.0
	lamp.light_color = Color(1, 0.88, 0.7)
	lamp.light_energy = _f("lamp")
	add_child(lamp)
	_cam = Camera3D.new()
	_cam.fov = 58.0
	_cam.far = 1500.0
	add_child(_cam)

	# Collision: front glass, doors, sides, back, window platforms and tables.
	for e: float in [-1.0, 1.0]:
		_solid(Vector3(0.2, g, pane), Vector3(FACE, g / 2.0, e * (DOOR + pane / 2.0)))
		_solid(Vector3(deep, g, 0.3), Vector3(mid, g / 2.0, e * (hw - 0.15)))
	_solid(Vector3(0.3, g, w), Vector3(back, g / 2.0, 0))
	_door_shape = _solid(Vector3(0.2, 2.9, DOOR * 2.0), Vector3(FACE, 1.45, 0))


## A closed curtain 1.45 m wide from `at` along +z.
func _folds(s: D18Shapes, at: Vector3) -> void:
	for k in 10:
		s.cyl("maroon", 0.085, 2.35, at + Vector3(0.03 if k % 2 else -0.03, 0, 0.07 + 0.145 * k), "y", 8)


func _mesh(s: D18Shapes, mats: Dictionary, to: Node3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = s.mesh(mats)
	to.add_child(mi)


func _solid(size: Vector3, at: Vector3) -> CollisionShape3D:
	var body := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	body.position = at
	body.add_child(c)
	add_child(body)
	return c


# --- Going in, changing, coming out ------------------------------------------


## The whole visit; `wear` puts the suit on while the curtain is closed.
func change(main: Node, wear: Callable) -> void:
	var p: Player = main.player
	p.input_enabled = false
	main.hud.set_on_foot_controls(false)
	main.hud.show_message("")
	_look_from(Vector3(4.6, 2.3, 3.3), Vector3(-3.0, 1.5, -0.6))
	_open(true)
	await _walk(p, [Vector3(0.7, 0, 0), Vector3(-3.0, 0, 0)])
	_look_from(Vector3(-3.7, 1.9, 0.5), Vector3(-7.3, 1.2, ROOM.z + 0.35))
	await _walk(p, [Vector3(-5.6, 0, ROOM.z + 0.6), Vector3(-6.4, 0, ROOM.z), ROOM])
	await _draw_curtain(1.04)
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


func _look_from(from: Vector3, at: Vector3) -> void:
	_cam.position = from
	_cam.look_at(to_global(at))
	_cam.make_current()


func _open(yes: bool) -> void:
	AudioCues.play("shop_door")
	_door_shape.disabled = yes
	var t := create_tween().set_parallel()
	for i in 2:
		var e := -1.0 if i == 0 else 1.0
		t.tween_property(_leaves[i], "position:z", e * (DOOR * (1.45 if yes else 0.5)), _f("door_time")).set_trans(Tween.TRANS_SINE)


func _draw_curtain(to: float) -> void:
	var t := create_tween()
	t.tween_property(_curtain, "scale:z", to, 0.45).set_trans(Tween.TRANS_SINE)
	await t.finished


func _walk(p: Player, points: Array) -> void:
	for at: Vector3 in points:
		var goal := to_global(at)
		var left := 4.0
		while true:
			var to := goal - p.global_position
			to.y = 0.0
			if to.length() < 0.2:
				break
			left -= get_physics_process_delta_time()
			if left <= 0.0:  # held up by something: put him there
				p.global_position = Vector3(goal.x, p.global_position.y, goal.z)
				break
			p.guide_direction = to
			await get_tree().physics_frame
	p.guide_direction = Vector3.ZERO
