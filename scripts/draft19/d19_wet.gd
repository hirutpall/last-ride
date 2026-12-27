class_name D19Wet
extends Node3D
## Draft 19 (designer's wish): who fell into the hotel's pool comes out wet
## ([d19_wet] in data/draft4.cfg) and stays wet on the last roof:
##   soak  his clothes, hair and shoes are darker and shine, his skin shines; the
##         blood and the dust of the crash are washed off (D19Hurt.wash)
##   pour  water drips from him: a lot at first, then drop by drop until he is dry()
##
##   D19Wet.soak(rig)   # D19Parkour._in_pool when he hits the water
##   D19Wet.pour(rig)   # when he is out of it
##   D19Wet.dry(rig)    # the run starts again

var rig: D4Rig
var _was: Array[Array] = []  # [mesh, surface (-1 = all of it), its dry material]
var _drops: CPUParticles3D
var _gush: CPUParticles3D
var _left := 0.0


static func on() -> bool:
	return Config.has_value("d19_wet", "enabled") and bool(Config.value("d19_wet", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d19_wet", key))


static func of(r: D4Rig) -> D19Wet:
	return r.get_node_or_null("Wet") as D19Wet


static func soak(r: D4Rig) -> void:
	if D19Hurt.of(r):
		D19Hurt.of(r).wash()
	if not on() or of(r):
		return
	var w := D19Wet.new()
	w.name = "Wet"
	w.rig = r
	r.add_child(w)
	w._dress()


static func pour(r: D4Rig) -> void:
	if of(r):
		of(r)._pour()


static func dry(r: D4Rig) -> void:
	if D19Hurt.of(r):
		D19Hurt.of(r).unwash()
	var w := of(r)
	if w == null:
		return
	for x in w._was:
		if is_instance_valid(x[0]):
			if x[1] < 0:
				(x[0] as MeshInstance3D).material_override = x[2]
			else:
				(x[0] as MeshInstance3D).set_surface_override_material(x[1], x[2])
	w.name = "WetGone"
	w.queue_free()


func _dress() -> void:
	var skins: Array = [Config.value("humanoid", "skin_color")]
	skins.append_array(Config.value("d19_friends", "skins"))
	skins.append_array(Config.value("d19_mafia", "skins"))
	var made := {}
	for mi: MeshInstance3D in rig.skeleton.find_children("*", "MeshInstance3D", true, false):
		if mi.material_override:
			var m := _wet_of(mi.material_override, skins, made)
			if m:
				_was.append([mi, -1, mi.material_override])
				mi.material_override = m
		elif mi.mesh:
			for i in mi.mesh.get_surface_count():
				var m := _wet_of(mi.get_active_material(i), skins, made)
				if m:
					_was.append([mi, i, mi.get_surface_override_material(i)])
					mi.set_surface_override_material(i, m)


## The same material, wet. Null: it stays as it is (steel, glass, lights).
func _wet_of(from: Material, skins: Array, made: Dictionary) -> Material:
	if from is ShaderMaterial and D28Jacket._sewn.values().has(from):  # Draft 28: wool and satin
		if not made.has(from):
			made[from] = from.duplicate()
			(made[from] as ShaderMaterial).set_shader_parameter("wet", 1.0)
		return made[from]
	if from is ShaderMaterial and from.has_meta("wet"):      # Draft 28: skin (D28Joints)
		if not made.has(from):
			made[from] = from.duplicate()
			(made[from] as ShaderMaterial).set_shader_parameter("wet", 1.0)
		return made[from]
	var old := from as StandardMaterial3D
	if old == null or old.metallic >= 0.3 or old.emission_enabled or old.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return null
	if not made.has(old):
		var m := old.duplicate() as StandardMaterial3D
		var skin := old.has_meta("skin")  # (D25Hero)
		for c: Color in skins:
			skin = skin or old.albedo_color.is_equal_approx(c)
		var k := 0.92 if skin else _f("darker")
		m.albedo_color = Color(old.albedo_color.r * k, old.albedo_color.g * k, old.albedo_color.b * k)
		m.roughness_texture = null
		m.rim_enabled = false
		m.normal_scale = old.normal_scale * 1.25  # it clings: every fold shows
		m.roughness = _f("skin_rough") if skin else _f("rough")
		m.metallic_specular = _f("shine")
		made[old] = m
	return made[old]


func _pour() -> void:
	if _drops:
		return
	var n := int(D19Detail.value("parkour_drips"))
	_drops = _rain(n, 0.75, _f("drop_size"))
	_gush = _rain(n, 0.6, _f("drop_size") * 1.15)
	_left = _f("gush_seconds")


func _rain(count: int, life: float, size: float) -> CPUParticles3D:
	var b := CPUParticles3D.new()
	b.amount = maxi(count, 1)
	b.lifetime = life
	b.randomness = 0.7
	b.local_coords = false
	b.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	b.emission_box_extents = Vector3(0.27, 0.42, 0.13)
	b.direction = Vector3.DOWN
	b.spread = 12.0
	b.gravity = Vector3(0, -9.8, 0)
	b.initial_velocity_max = 0.3
	b.scale_amount_min = 0.5
	b.scale_amount_max = 1.2
	var drop := QuadMesh.new()
	drop.size = Vector2(size * 0.42, size)
	drop.material = _water()
	b.mesh = drop
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.visibility_range_end = 30.0
	add_child(b)
	return b


static var _lens: Material


## Clear drops that bend the picture behind them; on LOW (reading the picture costs a
## phone a lot) only a faint shine.
static func _water() -> Material:
	if D19Detail.value("parkour_drop_warp") > 0.5:
		if not _lens is ShaderMaterial:
			_lens = ShaderMaterial.new()
			(_lens as ShaderMaterial).shader = load("res://shaders/d19_drop.gdshader")
		(_lens as ShaderMaterial).set_shader_parameter("warp", _f("drop_warp"))
		return _lens
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.75, 0.9, 1.0, 0.16)
	return m


func _process(delta: float) -> void:
	if _drops == null:
		return
	var sk := rig.skeleton
	var at := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(D4Rig.B + "Hips")).origin
	global_position = at + Vector3(0, 0.12, 0)
	_left -= delta
	_drops.emitting = rig.is_visible_in_tree()
	_gush.emitting = _drops.emitting and _left > 0.0
