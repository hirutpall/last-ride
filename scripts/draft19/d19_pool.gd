class_name D19Pool
extends Node3D
## Draft 19 parkour: the hotel's roof with the swimming pool, 44 m under the window
## of the second hallway (a part of D19Course, course.pool; [d19_parkour] pool_* in
## data/draft4.cfg). D19Runner._dive_in makes the moves, this makes the rest:
## the roof, the water (shaders/d19_pool.gdshader), splash, foam, bubbles, drops,
## and the guests who shout "Woah!".

const DECK := -47.0
const WATER := -47.2
const FLOOR := -51.9
const X := 6.8  # half the width of the pool
const S0 := 301.0
const S1 := 318.5
const HOTEL := [297.0, 336.0, 14.0]  # from s, to s, half its width
## Where the guests are: [x, s, sits]. The first ones are there on LOW too.
const GUESTS := [[-8.3, 310.0, false], [8.4, 313.5, false], [-8.6, 316.6, false], [8.5, 306.6, false], [7.7, 321.4, false],
		[-10.4, 303.0, true], [10.4, 311.0, true], [-7.9, 322.6, false], [-9.3, 312.4, false], [8.9, 316.4, false], [-8.0, 329.6, false], [9.6, 330.4, false]]

var course: D19Course
var guests: Array[Dictionary] = []
var _water: ShaderMaterial
var _rings := []
var _ring := 0
var _drops: Array[CPUParticles3D] = []
var _foam: Array[CPUParticles3D] = []
var _bubbles: CPUParticles3D
var _shout := 0.0  # seconds until somebody may shout again
var _on := true


static func _c(key: String) -> Variant:
	return D19Parkour._c(key)


## Is this place in the pool, under water?
static func under(p: Vector3) -> bool:
	return p.y < WATER and p.z > S0 - 0.5 and p.z < S1 + 0.2 and absf(p.x) < X + 0.3


func build(c: D19Course) -> void:
	course = c
	course._shift = Vector3.ZERO
	var s := D18Shapes.new()
	_basin(s)
	_deck(s)
	_things(s)
	_show(s)
	await get_tree().process_frame
	_make_water()
	_make_drops()
	var count := mini(int(D19Detail.value("parkour_guests")), GUESTS.size())
	for i in count:
		_guest(i)
		await get_tree().process_frame
	_wake(false)


func _show(s: D18Shapes) -> void:
	var m := func(col: Color, rough := 0.8, glow := 0.0) -> StandardMaterial3D: return D18Shapes.material(col, rough, 0.0, glow)
	var mats := course._mats.duplicate()
	mats.merge({"tile": m.call(Color(0.35, 0.78, 0.86), 0.4, 0.45), "tile2": m.call(Color(0.08, 0.34, 0.48), 0.4, 0.25), "stone": m.call(Color(0.74, 0.69, 0.6), 0.6), "plank": m.call(Color(0.48, 0.32, 0.19), 0.7),
			"cushion": m.call(Color(0.93, 0.92, 0.88), 1.0, 0.05), "teal": m.call(Color(0.05, 0.5, 0.55), 0.9, 0.05), "coral": m.call(Color(0.9, 0.36, 0.26), 0.9, 0.05), "leaf": m.call(Color(0.12, 0.38, 0.14), 1.0, 0.04),
			"trunk": m.call(Color(0.36, 0.25, 0.16), 1.0), "pot": m.call(Color(0.86, 0.85, 0.82), 0.6), "warm": m.call(Color(1.0, 0.78, 0.45), 0.5, 2.6), "aqua": m.call(Color(0.35, 0.95, 1.0), 0.5, 2.4), "gold": m.call(Color(0.95, 0.72, 0.3), 0.4, 1.4)})
	var mi := MeshInstance3D.new()
	mi.mesh = s.mesh(mats)
	mi.visibility_range_end = D19Detail.value("parkour_sight")
	add_child(mi)


# --- the roof -----------------------------------------------------------------------------------------

func _basin(s: D18Shapes) -> void:
	var at := D19Course.at
	var deep := DECK - FLOOR
	var mid := (S0 + S1) / 2.0
	var y := FLOOR + deep / 2.0
	s.box("tile", Vector3(X * 2.0, 0.1, S1 - S0), at.call(Vector3(0, FLOOR - 0.05, mid)))
	for e: float in [-1.0, 1.0]:
		s.box("tile", Vector3(0.2, deep, S1 - S0), at.call(Vector3(e * (X + 0.1), y - 0.05, mid)))
		s.box("tile2", Vector3(0.03, 0.4, S1 - S0), at.call(Vector3(e * (X - 0.01), WATER - 0.25, mid)))
		s.box("tile", Vector3(X * 2.0, deep, 0.2), at.call(Vector3(0, y - 0.05, mid + e * ((S1 - S0) / 2.0 + 0.1))))
		s.box("tile2", Vector3(X * 2.0, 0.4, 0.03), at.call(Vector3(0, WATER - 0.25, mid + e * ((S1 - S0) / 2.0 - 0.01))))
	for x: float in [-4.4, 0.0, 4.4]:  # the lanes
		s.box("tile2", Vector3(0.28, 0.02, S1 - S0 - 2.4), at.call(Vector3(x, FLOOR + 0.01, mid)))
		s.box("tile2", Vector3(0.28, 2.6, 0.03), at.call(Vector3(x, FLOOR + 2.0, S1 - 0.02)))
	for k in 8:  # seams, so that one sees how fast he swims
		s.box("tile2", Vector3(X * 2.0, 0.015, 0.05), at.call(Vector3(0, FLOOR + 0.008, S0 + 1.4 + k * 2.1)))
		for e: float in [-1.0, 1.0]:
			s.box("tile2", Vector3(0.02, deep - 0.5, 0.05), at.call(Vector3(e * (X - 0.005), y - 0.25, S0 + 1.4 + k * 2.1)))
	for k in 4:  # lamps under water
		for e: float in [-1.0, 1.0]:
			s.cyl("aqua", 0.17, 0.04, at.call(Vector3(e * (X - 0.02), WATER - 1.5, S0 + 2.4 + k * 4.2)), "x", 12)


func _deck(s: D18Shapes) -> void:
	var at := D19Course.at
	var a: float = HOTEL[0]
	var b: float = HOTEL[1]
	var half: float = HOTEL[2]
	var top := DECK - 0.06
	for e: float in [-1.0, 1.0]:  # round the pool
		s.box("stone", Vector3(half - X - 0.2, 0.12, S1 - S0), at.call(Vector3(e * (half + X + 0.2) / 2.0, top, (S0 + S1) / 2.0)))
		s.box("cushion", Vector3(0.45, 0.1, S1 - S0 + 0.9), at.call(Vector3(e * (X + 0.22), DECK + 0.0, (S0 + S1) / 2.0)))
		s.box("warm", Vector3(0.05, 0.03, S1 - S0), at.call(Vector3(e * (X + 0.5), DECK + 0.02, (S0 + S1) / 2.0)))
		s.box("trim", Vector3(0.3, 5.6, b - a), at.call(Vector3(e * (half - 0.15), DECK - 2.85, (a + b) / 2.0)))
		# A glass rail.
		s.box("steel", Vector3(0.07, 0.06, b - a), at.call(Vector3(e * (half - 0.15), DECK + 1.0, (a + b) / 2.0)))
		for k in 14:
			s.box("steel", Vector3(0.05, 1.0, 0.05), at.call(Vector3(e * (half - 0.15), DECK + 0.5, a + 0.3 + k * 2.95)))
		s.box("aqua", Vector3(0.04, 0.05, b - a), at.call(Vector3(e * (half - 0.3), DECK + 0.05, (a + b) / 2.0)))
	s.box("stone", Vector3(half * 2.0, 0.12, S0 - 0.2 - a), at.call(Vector3(0, top, (a + S0 - 0.2) / 2.0)))
	s.box("stone", Vector3(half * 2.0, 0.12, b - S1 - 0.2), at.call(Vector3(0, top, (b + S1 + 0.2) / 2.0)))
	s.box("cushion", Vector3(X * 2.0, 0.1, 0.42), at.call(Vector3(0, DECK, S0 - 0.2)))
	s.box("cushion", Vector3(X * 2.0, 0.05, 0.42), at.call(Vector3(0, DECK - 0.02, S1 + 0.21)))  # (he climbs out here)
	for z: float in [a + 0.15, b - 0.15]:
		s.box("trim", Vector3(half * 2.0, 5.6, 0.3), at.call(Vector3(0, DECK - 2.85, z)))
	for k in 9:  # planks where one runs
		s.box("plank", Vector3(11.6, 0.02, 1.7), at.call(Vector3(0, DECK + 0.005, S1 + 1.4 + k * 1.82)))
	s.box("yellow", Vector3(11.0, 0.02, 0.3), at.call(Vector3(0, DECK + 0.02, b - 0.5)))


func _lounger(s: D18Shapes, x: float, z: float, turn: float, towel := "") -> void:
	var o: Vector3 = D19Course.at(Vector3(x, DECK, z))
	var b := Basis(Vector3.UP, turn)
	s.box("plank", Vector3(0.7, 0.07, 1.9), o + b * Vector3(0, 0.3, 0), b)
	s.box("cushion", Vector3(0.62, 0.1, 1.25), o + b * Vector3(0, 0.38, 0.3), b)
	s.box("cushion", Vector3(0.62, 0.1, 0.75), o + b * Vector3(0, 0.6, -0.6), b * Basis(Vector3.RIGHT, 0.75))
	if towel != "":
		s.box(towel, Vector3(0.64, 0.03, 0.6), o + b * Vector3(0, 0.44, 0.45), b)
	for e: float in [-0.7, 0.7]:
		s.box("plank", Vector3(0.62, 0.28, 0.07), o + b * Vector3(0, 0.14, e), b)


func _umbrella(s: D18Shapes, x: float, z: float, mat: String) -> void:
	var o: Vector3 = D19Course.at(Vector3(x, DECK, z))
	s.cyl("steel", 0.035, 2.6, o + Vector3.UP * 1.3, "y", 6)
	s.cyl(mat, 1.55, 0.5, o + Vector3.UP * 2.55, "y", 10, 0.06)
	s.cyl("pot", 0.3, 0.1, o + Vector3.UP * 0.05, "y", 10)


func _palm(s: D18Shapes, x: float, z: float, h: float) -> void:
	var o: Vector3 = D19Course.at(Vector3(x, DECK, z))
	s.cyl("pot", 0.36, 0.7, o + Vector3.UP * 0.35, "y", 12, 0.48)
	for k in 5:
		s.cyl("trunk", 0.13 - 0.012 * k, h / 5.0 + 0.04, o + Vector3(0.05 * k, 0.7 + (k + 0.5) * h / 5.0, 0), "y", 7, 0.1 - 0.012 * k)
	for k in 8:
		var b := Basis(Vector3.UP, k * TAU / 8.0 + x)
		var crown := o + Vector3(0.22, 0.7 + h, 0)
		s.box("leaf", Vector3(0.3, 0.03, 0.95), crown + b * Vector3(0, 0.12, 0.42), b * Basis(Vector3.RIGHT, -0.25))
		s.box("leaf", Vector3(0.24, 0.03, 0.95), crown + b * Vector3(0, -0.06, 1.22), b * Basis(Vector3.RIGHT, 0.65))


func _things(s: D18Shapes) -> void:
	var at := D19Course.at
	for k in 4:  # sun loungers along both sides, umbrellas between them
		var z := 303.0 + k * 4.0
		for e: float in [-1.0, 1.0]:
			_lounger(s, e * 10.6, z, -PI / 2.0 * e, ["teal", "coral", ""][k % 3])
			if k % 2 == 0:
				_umbrella(s, e * 11.4, z + 2.0, "coral" if e < 0.0 else "teal")
	for k in 6:  # a row right across: he hurdles them
		_lounger(s, -4.9 + k * 1.96, 324.75, PI / 2.0, ["", "teal", "coral"][k % 3])
	for p: Vector3 in [Vector3(-12.6, 299.2, 3.0), Vector3(12.6, 299.2, 3.4), Vector3(-12.6, 319.5, 3.3), Vector3(12.8, 320.5, 2.8), Vector3(-12.4, 334.0, 3.2), Vector3(7.6, 334.4, 2.7)]:
		_palm(s, p.x, p.y, p.z)
	# The bar.
	s.box("plank", Vector3(1.0, 1.1, 6.0), at.call(Vector3(11.0, DECK + 0.55, 328.5)))
	s.box("cushion", Vector3(1.2, 0.07, 6.2), at.call(Vector3(11.0, DECK + 1.13, 328.5)))
	s.box("aqua", Vector3(0.04, 0.05, 6.0), at.call(Vector3(10.47, DECK + 0.95, 328.5)))
	s.box("plank", Vector3(3.2, 0.12, 6.8), at.call(Vector3(12.0, DECK + 2.9, 328.5)))
	for z: float in [325.3, 331.7]:
		s.box("plank", Vector3(0.12, 2.9, 0.12), at.call(Vector3(10.6, DECK + 1.45, z)))
	for k in 9:
		s.cyl(["coral", "teal", "gold"][k % 3], 0.045, 0.3, at.call(Vector3(13.0, DECK + 1.55 + 0.45 * (k % 2), 326.2 + k * 0.55)), "y", 6)
	for k in 3:
		s.cyl("steel", 0.035, 0.75, at.call(Vector3(10.0, DECK + 0.37, 326.6 + k * 1.7)), "y", 6)
		s.cyl("coral", 0.2, 0.07, at.call(Vector3(10.0, DECK + 0.77, 326.6 + k * 1.7)), "y", 10)
	# Strings of lamps over the terrace.
	for z: float in [321.0, 331.0]:
		for e: float in [-1.0, 1.0]:
			s.box("steel", Vector3(0.07, 4.2, 0.07), at.call(Vector3(e * 13.2, DECK + 2.1, z)))
		for k in 13:
			var u := k / 12.0
			s.ball("warm", 0.075, at.call(Vector3(lerpf(-13.2, 13.2, u), DECK + 4.1 - 0.9 * sin(PI * u), z)), 6)
	# The hotel itself beside it: a lit entrance, balconies and its name.
	s.box("warm", Vector3(0.06, 2.4, 3.0), at.call(Vector3(15.95, DECK + 1.2, 310.0)))
	s.box("gold", Vector3(0.5, 0.12, 3.8), at.call(Vector3(15.8, DECK + 2.6, 310.0)))
	s.box("stone", Vector3(2.4, 0.2, 6.0), at.call(Vector3(15.0, DECK - 0.1, 310.0)))
	for k in 5:
		s.box("trim", Vector3(0.7, 0.14, 34.0), at.call(Vector3(15.7, DECK + 4.6 + k * 3.4, 319.0)))
	var name_ := Label3D.new()
	name_.text = str(_c("pool_hotel"))
	name_.font_size = 200
	name_.pixel_size = 0.011
	name_.outline_size = 0
	name_.modulate = Color(1.0, 0.8, 0.42)
	name_.position = at.call(Vector3(15.2, DECK + 6.4, 318.0))
	name_.rotation.y = -PI / 2.0
	name_.shaded = false
	name_.visibility_range_end = 130.0
	add_child(name_)
	if D19Detail.value("parkour_lamps") > 0.5:
		for l: Array in [[Vector3(-3.4, WATER - 1.2, 305.5), Color(0.3, 0.9, 1.0), 10.0], [Vector3(3.4, WATER - 1.2, 314.5), Color(0.3, 0.9, 1.0), 10.0], [Vector3(-8.0, DECK + 2.6, 310.0), Color(1, 0.8, 0.55), 10.0],
				[Vector3(8.5, DECK + 2.6, 312.0), Color(1, 0.8, 0.55), 10.0], [Vector3(0, DECK + 3.2, 324.0), Color(1, 0.8, 0.55), 11.0], [Vector3(8.6, DECK + 2.4, 330.0), Color(1, 0.75, 0.5), 9.0]]:
			course._light(l[0], l[1], l[2], 0.3 if (l[0] as Vector3).y < WATER else 1.25)


# --- the water ------------------------------------------------------------------------------------------

func _make_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(X * 2.0, S1 - S0)
	_water = ShaderMaterial.new()
	_water.shader = load("res://shaders/d19_pool.gdshader")
	plane.material = _water
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.position = D19Course.at(Vector3(0, WATER, (S0 + S1) / 2.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = D19Detail.value("parkour_sight")
	add_child(mi)
	for i in 6:
		_rings.append(Vector4(0, 0, 99.0, 0))


func _soft(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.width = 32
	g.height = 32
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.gradient.colors = PackedColorArray([color, Color(color, color.a * 0.7), Color(color, 0.0)])
	m.albedo_texture = g
	return m


func _spray(count: int, life: float, size: float, color: Color) -> CPUParticles3D:
	var b := CPUParticles3D.new()
	b.amount = maxi(count, 1)
	b.one_shot = true
	b.emitting = false
	b.explosiveness = 0.93
	b.lifetime = life
	b.local_coords = false
	b.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	b.emission_sphere_radius = 0.35
	b.direction = Vector3.UP
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = _soft(color)
	b.mesh = quad
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	b.color_ramp = fade
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b)
	return b


func _make_drops() -> void:
	var n := D19Detail.value("parkour_splash")
	for k in 5:
		var d := _spray(int(n), 1.5, 0.16, Color(0.85, 0.97, 1.0, 0.95))
		d.spread = 32.0
		d.gravity = Vector3(0, -11.0, 0)
		d.scale_amount_min = 0.4
		d.scale_amount_max = 1.7
		_drops.append(d)
		var f := _spray(int(n * 0.3), 0.95, 1.0, Color(0.88, 0.97, 1.0, 0.5))
		f.spread = 24.0
		f.gravity = Vector3(0, -8.0, 0)
		f.scale_amount_min = 0.7
		f.scale_amount_max = 1.9
		_foam.append(f)
	_bubbles = _spray(maxi(int(n * 0.6), 6), 1.3, 0.1, Color(0.85, 1.0, 1.0, 0.75))
	_bubbles.one_shot = false
	_bubbles.explosiveness = 0.0
	_bubbles.emission_sphere_radius = 0.45
	_bubbles.spread = 60.0
	_bubbles.gravity = Vector3(0, 2.2, 0)
	_bubbles.initial_velocity_min = 0.2
	_bubbles.initial_velocity_max = 0.9
	_bubbles.scale_amount_min = 0.4
	_bubbles.scale_amount_max = 1.8


## Somebody goes into (or comes out of) the water at `p`; size 0..1.
func splash(p: Vector3, size: float) -> void:
	_rings[_ring] = Vector4(p.x, (S0 + S1) / 2.0 - p.z, 0.0, size)
	_ring = (_ring + 1) % _rings.size()
	var at := D19Course.at(Vector3(p.x, WATER + 0.05, p.z))
	var d: CPUParticles3D = _drops.pop_front()
	_drops.append(d)
	d.position = at
	d.spread = 40.0
	d.amount = maxi(int(D19Detail.value("parkour_splash") * clampf(size * 0.9, 0.12, 1.0)), 3)  # a small splash: few drops
	d.initial_velocity_min = 2.5 * size
	d.initial_velocity_max = 11.0 * size
	var f: CPUParticles3D = _foam.pop_front()
	_foam.append(f)
	f.position = at
	var big := 1.5 if size > 0.9 else 1.0
	d.initial_velocity_max = 11.0 * size * big
	f.spread = 24.0 * big * big
	f.scale_amount_min = 0.7 * big
	f.scale_amount_max = 1.9 * big
	f.initial_velocity_min = 1.5 * size
	f.initial_velocity_max = 8.0 * size * big
	f.restart()
	d.restart()
	if size > 0.9:  # the player: a second, higher column when the hole closes
		get_tree().create_timer(0.22, false).timeout.connect(_column.bind(at))


func _column(at: Vector3) -> void:
	var d: CPUParticles3D = _drops.pop_front()
	_drops.append(d)
	d.position = at
	d.spread = 9.0
	d.initial_velocity_min = 6.0
	d.initial_velocity_max = 15.0
	d.restart()
	var f: CPUParticles3D = _foam.pop_front()
	_foam.append(f)
	f.position = at
	f.spread = 12.0
	f.initial_velocity_min = 3.0
	f.initial_velocity_max = 11.0
	f.restart()

# --- the guests ----------------------------------------------------------------------------------------------

func _guest(i: int) -> void:
	var g: Array = GUESTS[i]
	var shirts: Array = _c("pool_shirts")
	var shorts: Array = _c("pool_shorts")
	var skins: Array = Config.value("d19_mafia", "skins")
	var r := D4Rig.new()
	r.setup(HumanoidRig.Look.PLAYER, shirts[i % shirts.size()], false, shorts[i % shorts.size()])
	var skin := D18Shapes.material(skins[(i * 2 + 1) % skins.size()], 0.8)
	var old: Color = Config.value("humanoid", "skin_color")
	for piece: MeshInstance3D in r._pieces:  # short sleeves, shorts, bare feet
		var m := piece.material_override as StandardMaterial3D
		if m == null:
			continue
		var bone := (piece.get_parent() as BoneAttachment3D).bone_name
		if m.albedo_color.is_equal_approx(old) or bone.ends_with("ForeArm") or bone.ends_with("Leg") and not bone.ends_with("UpLeg") or bone.ends_with("Foot"):
			piece.material_override = skin
	if D19Clothes.of(r):
		D19Clothes.outfit(r, "shorts", {"shirt": shirts[i % shirts.size()], "trousers": shorts[i % shorts.size()]}, true)
	add_child(r)
	D19Moves.give(r)
	if D27Cast.on():  # Draft 27: real people
		D27People.dress(r, i, "pool")
	else:
		r.scale = Vector3.ONE * [1.0, 0.95, 1.03, 0.92][i % 4]
	r.position = D19Course.at(Vector3(g[0], DECK, g[1]))
	r.rotation.y = PI / 2.0 * signf(float(g[0])) if float(g[1]) < S1 else (0.0 if absf(float(g[0])) > 9.0 else PI / 2.0 * signf(float(g[0])))
	var l := Label3D.new()
	l.font_size = 92
	l.pixel_size = 0.0085
	l.outline_size = 30
	l.modulate = Color(1, 0.95, 0.4)
	l.outline_modulate = Color(0.05, 0.03, 0.02)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.visible = false
	add_child(l)
	guests.append({"rig": r, "sits": g[2], "home": r.position, "word": l, "left": 0.0, "wait": -1.0, "back": 0.0})


func _rest(g: Dictionary) -> void:
	var r: D4Rig = g.rig
	if g.sits:
		r.sit("ride")
		r.position = (g.home as Vector3) + Vector3.UP * (0.5 - r.seated_hip_height() * r.scale.y)
		r.in_air = true
	else:
		r.play("idle")
		r.anim.seek(randf() * r.length_of("idle"), true)


func _wake(yes: bool) -> void:
	if yes == _on:
		return
	_on = yes
	visible = true
	for g: Dictionary in guests:
		var r: D4Rig = g.rig
		r.visible = yes
		r.process_mode = Node.PROCESS_MODE_INHERIT if yes else Node.PROCESS_MODE_DISABLED
		if yes:
			_rest(g)


func reset() -> void:
	_shout = 0.0
	_bubbles.emitting = false
	for i in _rings.size():
		_rings[i] = Vector4(0, 0, 99.0, 0)
	for g: Dictionary in guests:
		g.left = 0.0
		g.wait = -1.0
		g.back = 0.0
		(g.word as Label3D).visible = false
		(g.rig as D4Rig).position = g.home
	_wake(false)


## Somebody fell into the pool: `all` of them shout, or one or two.
func react(all: bool) -> void:
	if guests.is_empty() or not all and _shout > 0.0:
		return
	_shout = 0.7
	AudioCues.play("pool_woah" if all else "pool_woah_2", randf_range(0.94, 1.06))
	for i in guests.size():
		if all or randf() < 0.3:
			guests[i].wait = randf() * (0.45 if all else 0.15)


## Every frame of the run; `p` = where the player is.
func step(delta: float, player: D19Runner) -> void:
	var near := player.p.z > 262.0 and player.p.z < 352.0
	_wake(near)
	if not near:
		_bubbles.emitting = false
		return
	_shout -= delta
	var sum := []
	for i in _rings.size():
		_rings[i].z += delta
		sum.append(_rings[i])
	_water.set_shader_parameter("rings", sum)
	var body := D19Course.at(player.p + Vector3(0, 1.0, 0))
	_bubbles.emitting = under(player.p + Vector3(0, 0.95, 0))
	_bubbles.visible = _bubbles.emitting  # (none of them over the edge, when he is out)
	_bubbles.position = body
	var words: Array = _c("pool_words")
	for i in guests.size():
		var g := guests[i]
		var r: D4Rig = g.rig
		var l: Label3D = g.word
		if g.wait >= 0.0:
			g.wait -= delta
			if g.wait < 0.0:
				g.left = 2.0
				l.text = str(words[randi() % words.size()])
				if not g.sits:
					r.play("pk/woah", randf_range(0.9, 1.15), 0.0)
		if g.left > 0.0:
			g.left -= delta
			if g.left <= 0.0 and not g.sits:
				r.play("idle")
			if not g.sits:  # a step back from the edge
				g.back = move_toward(g.back, 0.7, delta * 1.6)
				r.position = (g.home as Vector3) + r.basis.orthonormalized().z * float(g.back)
		var k: float = 2.0 - float(g.left)
		l.visible = g.left > 0.0
		if l.visible:
			l.position = r.position + Vector3.UP * ((1.55 if g.sits else 2.15) + 0.3 * smoothstep(0.0, 1.0, k) + 0.25 * (i % 2))
			l.scale = Vector3.ONE * (1.0 + 0.35 * exp(-k * 7.0) * cos(k * 22.0)) * smoothstep(-0.02, 0.1, k)
			l.modulate.a = smoothstep(2.0, 1.6, k)
			l.outline_modulate.a = l.modulate.a
