class_name D28Puff
extends Node3D
## Draft 28: a tiny flash and three grains of dust exactly where a fist or a foot meets something ([d28_puff] in data/draft4.cfg).
## Unlit, no lights, a few nodes used again and again.   D28Puff.at(node, place, away, big)
## D4Impact (blows in fights), D22Walk (landings), D28Katana.

static var _me: D28Puff
static var _pic: Texture2D
var _pool: Array = []      # [flash, dust]
var _next := 0


static func on() -> bool:
	return Config.has_value("d28_puff", "enabled") and bool(Config.value("d28_puff", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d28_puff", key))


## flash = false: only dust (a landing).
static func at(from: Node, p: Vector3, away: Vector3, big := false, flash := true) -> void:
	if not on() or not from.is_inside_tree():
		return
	if not is_instance_valid(_me) or not _me.is_inside_tree():
		_me = D28Puff.new()
		_me.name = "Puffs"
		_me.top_level = true
		from.get_tree().current_scene.add_child(_me)
	_me._show(p, away, big, flash)


static func _soft() -> Texture2D:
	if _pic == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 32
		t.height = 32
		_pic = t
	return _pic


static func _mat(add: bool, c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED if add else BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = _soft()
	m.albedo_color = c
	m.vertex_color_use_as_albedo = not add
	return m


func _ready() -> void:
	for i in 5:
		var q := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		q.mesh = quad
		q.material_override = _mat(true, Config.value("d28_puff", "colour"))
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.visible = false
		add_child(q)
		var d := CPUParticles3D.new()
		var m := QuadMesh.new()
		m.size = Vector2.ONE * f("dust_size")
		m.material = _mat(false, Color.WHITE)
		d.mesh = m
		d.amount = 3
		d.one_shot = true
		d.explosiveness = 1.0
		d.lifetime = 0.45
		d.emitting = false
		d.spread = 55.0
		d.gravity = Vector3(0, -0.6, 0)
		d.damping_min = 2.0
		d.damping_max = 3.0
		d.color = Config.value("d28_puff", "dust")
		var fade := Curve.new()
		fade.add_point(Vector2(0, 0.5))
		fade.add_point(Vector2(1, 1.3))
		d.scale_amount_curve = fade
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		d.color_ramp = ramp
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(d)
		_pool.append([q, d])


func _show(p: Vector3, away: Vector3, big: bool, flash: bool) -> void:
	var e: Array = _pool[_next]
	_next = (_next + 1) % _pool.size()
	var q: MeshInstance3D = e[0]
	var d: CPUParticles3D = e[1]
	if flash:
		q.global_position = p
		q.visible = true
		var size := f("flash_size") * (1.5 if big else 1.0)
		q.scale = Vector3.ONE * size
		var tw := q.create_tween().set_ignore_time_scale()
		tw.tween_property(q, "scale", Vector3.ONE * size * 0.25, f("seconds"))
		tw.tween_callback(q.hide)
	d.global_position = p
	d.direction = away.normalized() if away.length() > 0.05 else Vector3.UP
	d.initial_velocity_min = 0.7 if not big else 1.1
	d.initial_velocity_max = 1.4 if not big else 2.0
	d.restart()
