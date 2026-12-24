class_name D22Trail
extends Node3D
## Draft 22: one shot as one sees it: a small solid, glowing silver bullet flies from the barrel to where it hits; behind it
## the air is warped and blurred, nearly clear (shaders/d22_bullet.gdshader). Numbers: [d22_trail].
## D22Pistol.trace uses a few of them in turn.

static var _bullet_mesh: Mesh
static var _band_mesh: Mesh

var _band: MeshInstance3D
var _bullet: MeshInstance3D
var _halo: MeshInstance3D  # the soft light round it
var _mat: ShaderMaterial
var _a := Vector3.ZERO
var _way := Vector3.FORWARD
var _far := 0.0
var _gone := 0.0   # metres flown
var _old := 0.0    # seconds since it hit


static func _f(key: String) -> float:
	return float(Config.value("d22_trail", key))


static func allowed() -> bool:
	return Config.has_value("d22_trail", "enabled") and bool(Config.value("d22_trail", "enabled"))


func _init() -> void:
	if _band_mesh == null:
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		_band_mesh = q
		var s := D18Shapes.new()
		s.cyl("brass", 0.5, 0.62, Vector3(0, 0, 0.19), "z", 8)
		s.cyl("brass", 0.36, 0.2, Vector3(0, 0, -0.22), "z", 8)
		s.cyl("brass", 0.18, 0.18, Vector3(0, 0, -0.41), "z", 8)
		_bullet_mesh = s.mesh({"brass": D18Shapes.material(Color(1.0, 0.7, 0.28), 0.35, 0.4, 1.4)})
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/d22_bullet.gdshader")
	_band = MeshInstance3D.new()
	_band.mesh = _band_mesh
	_band.material_override = _mat
	_band.custom_aabb = AABB(Vector3.ONE * -0.6, Vector3.ONE * 1.2)
	_bullet = MeshInstance3D.new()
	_bullet.mesh = _bullet_mesh
	var c: Color = Config.value("d22_trail", "bullet_colour")
	var s := StandardMaterial3D.new()
	s.albedo_color = c
	s.metallic = 0.65
	s.roughness = 0.2
	s.emission_enabled = true
	s.emission = c
	s.emission_energy_multiplier = _f("bullet_shine")
	_bullet.material_override = s
	_halo = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * maxf(_f("bullet_halo"), 0.01)
	_halo.mesh = q
	var g := Gradient.new()
	g.offsets = [0.0, 0.12, 0.3, 0.6, 1.0]
	g.colors = [Color(c, 0.7), Color(c, 0.3), Color(c, 0.09), Color(c, 0.015), Color(c, 0.0)]
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var h := StandardMaterial3D.new()
	h.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	h.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	h.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	h.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	h.albedo_texture = t
	h.render_priority = 1
	_halo.material_override = h
	for m: MeshInstance3D in [_band, _bullet, _halo]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	visible = false
	set_process(false)


func fly(a: Vector3, b: Vector3) -> void:
	_a = a
	_far = a.distance_to(b)
	_way = (b - a) / _far
	_gone = 0.0
	_old = 0.0
	var turn := Basis.looking_at(_way, Vector3.UP if absf(_way.y) < 0.95 else Vector3.RIGHT)
	_band.transform = Transform3D(turn * Basis.from_scale(Vector3(0.3, 0.3, _far)), (a + b) / 2.0)
	_bullet.basis = turn * Basis.from_scale(Vector3(_f("bullet_thick"), _f("bullet_thick"), _f("bullet_long")))
	for k: String in ["warp", "blur", "light", "clear", "wide"]:
		_mat.set_shader_parameter(k, _f(k))
	_mat.set_shader_parameter("colour", Config.value("d22_trail", "bullet_colour"))
	_mat.set_shader_parameter("len", _far)
	_show()
	visible = true
	_bullet.visible = true
	set_process(true)


func _show() -> void:
	_bullet.position = _a + _way * minf(_gone, _far)
	_halo.position = _bullet.position
	_halo.visible = _bullet.visible and _f("bullet_halo") > 0.0
	_mat.set_shader_parameter("head", _gone / _far)
	_mat.set_shader_parameter("fade", clampf(1.0 - _old / _f("seconds"), 0.0, 1.0))


func _process(delta: float) -> void:
	# (in slow motion it flies slower too, but never stands still)
	var real := delta / maxf(Engine.time_scale, 0.01) * maxf(Engine.time_scale, 0.35)
	if _gone < _far:
		_gone += _f("speed") * real
	else:
		_bullet.visible = false
		_old += real
		if _old >= _f("seconds"):
			visible = false
			set_process(false)
	_show()
