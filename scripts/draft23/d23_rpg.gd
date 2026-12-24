class_name D23Rpg
extends Node3D
## Draft 23, event 2: the man with the RPG (steps "rpg" and "rocket" of D23Escape): his launcher, the rocket with its
## fire and smoke, the blast, and fires that burn on. Everything in the event's own places. Numbers: [d23_rpg].
##   hold(at, way)    the launcher on his shoulder        fly(at, way)   the rocket (INF: none)
##   blast(at)        the wall goes up                    fire(at, size) a fire that burns as long as its parent is shown

var launcher: Node3D
var _loaded: Node3D       # the rocket's head in front of the tube
var _rocket: Node3D
var _glow: OmniLight3D
var _smoke: CPUParticles3D
var _flash: OmniLight3D
var _bursts: Array[CPUParticles3D] = []
static var _soft: Texture2D


static func _f(key: String) -> float:
	var v: Variant = Config.value("d23_rpg", key)
	return float(v[0 if D19Detail.low() else 1]) if v is Array else float(v)


static func on() -> bool:
	return Config.has_value("d23_rpg", "enabled") and bool(Config.value("d23_rpg", "enabled"))


func _ready() -> void:
	var mats := {"olive": D18Shapes.material(Color(0.16, 0.19, 0.11), 0.6, 0.2), "steel": D18Shapes.material(Color(0.2, 0.21, 0.22), 0.4, 0.5),
			"wood": D18Shapes.material(Color(0.33, 0.17, 0.08), 0.6), "brass": D18Shapes.material(Color(0.6, 0.45, 0.2), 0.3, 0.6)}
	var s := D18Shapes.new()  # -z is forwards, 0 = where it lies on the shoulder
	s.cyl("steel", 0.042, 1.0, Vector3(0, 0, 0.0), "z", 12)
	s.cyl("wood", 0.056, 0.3, Vector3(0, 0, 0.02), "z", 12)
	for k in 5:
		s.cyl("steel", 0.05 + k * 0.012, 0.035, Vector3(0, 0, 0.5 + k * 0.034), "z", 12)
	s.box("wood", Vector3(0.035, 0.13, 0.05), Vector3(0, -0.1, -0.2), Basis(Vector3.RIGHT, 0.25))
	s.box("wood", Vector3(0.035, 0.11, 0.045), Vector3(0, -0.09, -0.03))
	s.box("steel", Vector3(0.03, 0.09, 0.09), Vector3(-0.06, 0.06, -0.22))
	launcher = _part(s, mats)
	_loaded = _part(_head(), mats)
	_loaded.reparent(launcher, false)
	_loaded.position = Vector3(0, 0, -0.52)
	_rocket = Node3D.new()
	add_child(_rocket)
	_part(_head(), mats).reparent(_rocket, false)
	s = D18Shapes.new()
	s.cyl("steel", 0.02, 0.3, Vector3(0, 0, 0.2), "z", 8)
	for q: Vector3 in [Vector3.RIGHT, Vector3.UP]:
		s.box("steel", Vector3(0.006, 0.006, 0.1) + q * 0.24, Vector3(0, 0, 0.3))
	_part(s, mats).reparent(_rocket, false)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.6, 0.25)
	_glow.omni_range = 9.0
	_glow.light_energy = 5.0
	_glow.position.z = 0.7
	_rocket.add_child(_glow)
	var jet := MeshInstance3D.new()  # the fire behind it
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = 0.075
	c.height = 0.8
	jet.mesh = c
	jet.material_override = _shine(Color(1.0, 0.62, 0.25))
	jet.rotation.x = PI / 2
	jet.position.z = 0.78
	_rocket.add_child(jet)
	_smoke = _cloud(int(_f("smoke")), 1.1, Color(0.62, 0.6, 0.58, 0.42), Color(0.25, 0.25, 0.27, 0.0), 0.34, 1.3, false)
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_smoke.emission_box_extents = Vector3(0.03, 0.05, 0.4)
	_smoke.emitting = false
	add_child(_smoke)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.62, 0.3)
	_flash.omni_range = 26.0
	_flash.light_energy = 0.0
	add_child(_flash)
	tidy()


func _part(s: D18Shapes, mats: Dictionary) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = s.mesh(mats)
	add_child(m)
	return m


## The fat green head of the rocket, its tip towards -z.
static func _head() -> D18Shapes:
	var s := D18Shapes.new()
	s.cyl("olive", 0.034, 0.12, Vector3(0, 0, 0.03), "z", 12)
	for k in 8:  # round and thick, then a long point
		var u := k / 7.0
		s.cyl("olive", lerpf(0.05, 0.078, sin(u * PI)) * (1.0 - 0.7 * u * u), 0.046, Vector3(0, 0, -0.05 - k * 0.044), "z", 14)
	s.cyl("brass", 0.013, 0.06, Vector3(0, 0, -0.41), "z", 8)
	return s


static func _shine(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c.r * 2.0, c.g * 2.0, c.b * 2.0, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


## Soft round spots that turn to the camera: smoke, or (bright) fire.
static func _cloud(n: int, life: float, from: Color, to: Color, small: float, big: float, bright: bool) -> CPUParticles3D:
	if _soft == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_soft = t
	var e := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if bright:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = _soft
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	q.material = m
	e.mesh = q
	e.amount = maxi(n, 1)
	e.lifetime = life
	e.local_coords = false
	e.angle_min = 0.0
	e.angle_max = 360.0
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([from, from.lerp(to, 0.35), to])
	ramp.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	e.color_ramp = ramp
	var grow := Curve.new()
	grow.max_value = maxf(big, small)
	grow.add_point(Vector2(0, small))
	grow.add_point(Vector2(1, big))
	e.scale_amount_curve = grow
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return e


func tidy() -> void:
	hold(Vector3.INF)
	fly(Vector3.INF)
	_flash.light_energy = 0.0
	for e in _bursts:
		if is_instance_valid(e):
			e.queue_free()
	_bursts.clear()


func hold(at: Vector3, way := Vector3.FORWARD, loaded := true) -> void:
	launcher.visible = at != Vector3.INF
	if launcher.visible:
		launcher.position = at
		launcher.basis = Basis.looking_at(way, Vector3.UP)
		_loaded.visible = loaded


## Where the rocket sits in the launcher.
func tip() -> Vector3:
	return launcher.transform * _loaded.position


func fly(at: Vector3, way := Vector3.FORWARD) -> void:
	_rocket.visible = at != Vector3.INF
	_smoke.emitting = _rocket.visible
	if _rocket.visible:
		_rocket.position = at
		_rocket.basis = Basis.looking_at(way, Vector3.UP) * Basis(Vector3.BACK, Time.get_ticks_msec() * 0.004)
		_smoke.position = at + _rocket.basis.z * 0.6
		_glow.light_energy = 5.0 + randf() * 2.0


func _once(e: CPUParticles3D, at: Vector3, way: Vector3, spread: float, slow: float, fast: float, up: float) -> void:
	e.one_shot = true
	e.explosiveness = 0.94
	e.direction = way
	e.spread = spread
	e.initial_velocity_min = slow
	e.initial_velocity_max = fast
	e.damping_min = fast * 0.7
	e.damping_max = fast * 1.1
	e.gravity = Vector3(0, up, 0)
	e.position = at
	add_child(e)
	e.emitting = true
	_bursts.append(e)


## Fire and smoke out of both ends of the tube.
func puff(at: Vector3, way: Vector3) -> void:
	_once(_cloud(int(_f("puff")), 0.5, Color(1.0, 0.45, 0.14, 0.3), Color(0.9, 0.2, 0.04, 0.0), 0.15, 0.4, true), at, way, 14.0, 1.0, 5.0, 0.0)
	_once(_cloud(int(_f("puff")), 0.5, Color(1.0, 0.45, 0.14, 0.35), Color(0.9, 0.2, 0.04, 0.0), 0.2, 0.6, true), at - way * 1.3, -way, 18.0, 2.0, 8.0, 0.0)
	_once(_cloud(int(_f("puff")), 1.4, Color(0.6, 0.58, 0.55, 0.45), Color(0.3, 0.3, 0.3, 0.0), 0.4, 1.6, false), at - way * 1.3, -way, 26.0, 1.0, 7.0, 0.4)
	_shines(at, 2.6, 0.2)


func _shines(at: Vector3, power: float, secs: float) -> void:
	_flash.position = at
	_flash.light_energy = power
	create_tween().tween_property(_flash, "light_energy", 0.0, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## way: from the wall towards where the rocket came from.
func blast(at: Vector3, way: Vector3) -> void:
	var n := int(_f("blast"))
	_once(_cloud(n, 0.75, Color(1.0, 0.42, 0.1, 0.5), Color(0.7, 0.07, 0.01, 0.0), 0.9, 2.7, true), at + way * 0.3, way, 80.0, 1.0, 9.0, 1.0)
	_once(_cloud(n / 4, 0.16, Color(1.0, 0.8, 0.5, 0.7), Color(1.0, 0.4, 0.1, 0.0), 1.2, 2.8, true), at + way * 0.3, way, 90.0, 0.5, 3.0, 0.0)
	_once(_cloud(n, 2.6, Color(0.13, 0.115, 0.105, 0.75), Color(0.09, 0.09, 0.1, 0.0), 1.2, 4.6, false), at + way * 0.2, (way + Vector3.UP).normalized(), 75.0, 1.0, 7.0, 1.6)
	var sparks := CPUParticles3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.025, 0.025, 0.2)
	b.material = _shine(Color(1.0, 0.55, 0.18))
	sparks.mesh = b
	sparks.amount = maxi(n * 2, 1)
	sparks.lifetime = 1.3
	sparks.local_coords = false
	sparks.particle_flag_align_y = true
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_once(sparks, at + way * 0.3, way, 75.0, 5.0, 19.0, -9.0)
	_shines(at + way * 1.6, 7.0, 0.8)


## A fire on `parent`: flames, now and then smoke over it. It burns when it is seen.
static func fire(parent: Node3D, at: Vector3, wide: float, size := 1.0) -> void:
	var e := _cloud(int(_f("flames") * maxf(wide, 0.6)), 0.62, Color(1.0, 0.4, 0.09, 0.5), Color(0.75, 0.07, 0.01, 0.0), 0.55 * size, 0.1 * size, true)
	(e.mesh as QuadMesh).size = Vector2(0.62, 1.5)
	e.angle_min = -9.0
	e.angle_max = 9.0
	e.preprocess = 0.6
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	e.emission_box_extents = Vector3(wide / 2.0, 0.04, 0.16)
	e.direction = Vector3.UP
	e.spread = 12.0
	e.initial_velocity_min = 0.8 * size
	e.initial_velocity_max = 2.2 * size
	e.gravity = Vector3(0, 1.2, 0)
	e.position = at
	parent.add_child(e)
	if _f("fire_smoke") > 0.0:
		var s := _cloud(int(_f("fire_smoke")), 1.9, Color(0.09, 0.08, 0.075, 0.0), Color(0.06, 0.06, 0.065, 0.0), 0.5 * size, 1.9 * size, false)
		s.color_ramp.colors = PackedColorArray([Color(0.1, 0.085, 0.08, 0.0), Color(0.09, 0.085, 0.08, 0.36), Color(0.06, 0.06, 0.065, 0.0)])
		s.preprocess = 1.9
		s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		s.emission_box_extents = Vector3(wide / 2.0, 0.1, 0.2)
		s.direction = Vector3.UP
		s.spread = 14.0
		s.initial_velocity_min = 0.9
		s.initial_velocity_max = 1.9
		s.gravity = Vector3(0, 0.3, 0)
		s.position = at + Vector3(0, 0.7 * size, 0)
		parent.add_child(s)
