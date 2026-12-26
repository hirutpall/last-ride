class_name D24Fire
extends Node3D
## Draft 24: what comes out of the boosters: flame (shaders/d24_booster), glare (d24_glare), hot swimming air (d24_heat, HIGH),
## glowing trails, sparks, one lamp. ADVANCED JETPACK: from both palms and both soles; JETPACK: from its two nozzles.
##   power   0 .. 1.5, set every frame by D24Jet (all of them)
##   burst   a short blast on foot: D24Jet._on_foot (sprint, jumps, parkour)
##   ring    the ring of pressed air
## Numbers: [d24_fire]; [LOW, HIGH] where a phone needs less.

var advanced := false
var rig: D4Rig
var power := 0.0
var plain := false                       # Draft 28: no lamp, no hot air, no sparks (the rebels on a phone)
var trail := 0.0                         # 0 .. 1: how bright the trails are
var way := Vector3.DOWN                  # tests: the way of the last flame
var _pack: Node3D                        # with it: from here (D24Jet.wear)
var _each: Array[float] = [0.0, 0.0, 0.0, 0.0]    # blasts: left palm, right palm, left sole, right sole
var _cones: Array[MeshInstance3D] = []
var _stars: Array[MeshInstance3D] = []
var _heat: MeshInstance3D
var _lamp: OmniLight3D
var _sparks: CPUParticles3D
var _lines: MeshInstance3D
var _im := ImmediateMesh.new()
var _was: Array[Array] = [[], [], [], []]
var _bones: Array = []

static var _cone: ArrayMesh


static func _f(key: String) -> float:
	var v: Variant = Config.value("d24_fire", key)
	return float(v[0 if D19Detail.low() else 1]) if v is Array else float(v)


func make(r: D4Rig, adv: bool, pack: Node3D) -> void:
	rig = r
	advanced = adv
	_pack = pack
	var core: Color = Config.value("d24_fire", "core")
	var fire: Color = Config.value("d24_fire", "advanced_colour" if adv else "pack_colour")
	for b: Array in [["LeftForeArm", "LeftHand"], ["RightForeArm", "RightHand"], ["LeftLeg", "LeftFoot"], ["RightLeg", "RightFoot"]]:
		_bones.append([rig.skeleton.find_bone(D4Rig.B + b[0]), rig.skeleton.find_bone(D4Rig.B + b[1])])
	for i in 4 if adv else 2:
		var pair: Array = []
		for what: String in ["booster", "glare"]:
			var m := MeshInstance3D.new()
			if what == "booster":
				m.mesh = _cone_mesh()
			else:
				var q := QuadMesh.new()
				q.size = Vector2.ONE * 2.0
				m.mesh = q
			var mat := ShaderMaterial.new()
			mat.shader = load("res://shaders/d24_%s.gdshader" % what)
			mat.set_shader_parameter("core", core)
			mat.set_shader_parameter("fire", fire)
			mat.set_shader_parameter("seed", float(i) * 3.7)
			mat.render_priority = 2
			m.material_override = mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.extra_cull_margin = 3.0
			m.top_level = true
			m.visible = false
			add_child(m)
			pair.append(m)
		_cones.append(pair[0])
		_stars.append(pair[1])
	if _f("heat") > 0.0 and not plain:
		_heat = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 2.0
		_heat.mesh = q
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/d24_heat.gdshader")
		mat.render_priority = 1
		_heat.material_override = mat
		_heat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_heat.top_level = true
		_heat.visible = false
		add_child(_heat)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.72, 0.42)
	_lamp.omni_range = _f("light_far")
	_lamp.shadow_enabled = false
	_lamp.top_level = true
	_lamp.visible = false
	add_child(_lamp)
	_lines = MeshInstance3D.new()
	_lines.mesh = _im
	_lines.top_level = true
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lines.extra_cull_margin = 60.0
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	lm.vertex_color_use_as_albedo = true
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.disable_fog = true
	lm.render_priority = 1
	_lines.material_override = lm
	add_child(_lines)
	_sparks = CPUParticles3D.new()
	var s := BoxMesh.new()
	s.size = Vector3(0.012, 0.012, 0.09)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(1.0, 0.7, 0.3) * 2.0
	s.material = sm
	_sparks.mesh = s
	_sparks.amount = maxi(int(_f("sparks")), 1)
	_sparks.lifetime = 0.45
	_sparks.local_coords = false
	_sparks.top_level = true
	_sparks.spread = 24.0
	_sparks.initial_velocity_min = 5.0
	_sparks.initial_velocity_max = 14.0
	_sparks.gravity = Vector3(0, -7, 0)
	_sparks.scale_amount_min = 0.4
	_sparks.particle_flag_align_y = false
	_sparks.emitting = false
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sparks)


## An open cone, 1 m long along -Y, a little thicker behind the nozzle.
static func _cone_mesh() -> ArrayMesh:
	if _cone:
		return _cone
	var rings := [[0.0, 0.5], [0.12, 0.95], [0.35, 1.0], [0.7, 0.62], [1.0, 0.12]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 10
	for r in rings.size() - 1:
		for i in n:
			var p: Array = []
			for e: Array in [[rings[r], i], [rings[r], i + 1], [rings[r + 1], i + 1], [rings[r + 1], i]]:
				var a: float = TAU * e[1] / n
				p.append([Vector3(cos(a) * e[0][1], -e[0][0], sin(a) * e[0][1]), Vector2(float(e[1]) / n, e[0][0]), Vector3(cos(a), 0, sin(a))])
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(p[k][2])
				st.set_uv(p[k][1])
				st.add_vertex(p[k][0])
	_cone = st.commit()
	return _cone


## Where booster `i` is and which way it blows: [place, way].
func nozzle(i: int) -> Array:
	if _pack:
		var t := _pack.global_transform
		return [t * D24JetModels.nozzle(i), -t.basis.y.normalized()]
	var sk := rig.skeleton
	var a: Vector3 = (sk.global_transform * sk.get_bone_global_pose(_bones[i][0])).origin
	var b: Vector3 = (sk.global_transform * sk.get_bone_global_pose(_bones[i][1])).origin
	var d := (b - a).normalized()
	return [b + d * (0.1 if i < 2 else 0.09), d]


## which: 0 left palm, 1 right palm, 2 left sole, 3 right sole.
func burst(which: Array, much := 1.0) -> void:
	for i: int in which:
		_each[i] = maxf(_each[i], much)


func blasting() -> float:
	return maxf(maxf(_each[0], _each[1]), maxf(_each[2], _each[3]))


func clear() -> void:
	for l in _was:
		l.clear()


func _process(delta: float) -> void:
	if rig == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var most := 0.0
	var mid := Vector3.ZERO
	var blow := Vector3.ZERO
	for i in _cones.size():
		_each[i] = move_toward(_each[i], 0.0, delta * _f("burst_fade"))
		var p := maxf(power * (_f("palms") if advanced and i < 2 else 1.0), _each[i])
		var yes := p > 0.02 and rig.is_visible_in_tree()
		_cones[i].visible = yes
		_stars[i].visible = yes
		if not yes:
			_was[i].clear()
			continue
		var e := nozzle(i)
		var at: Vector3 = e[0]
		var d: Vector3 = e[1]
		way = d
		var long := _f("length") * (1.0 if advanced else 1.35) * (0.3 + 0.9 * p) * (0.92 + 0.12 * randf())
		var wide := _f("width") * (0.72 if advanced and i < 2 else 1.0 if advanced else 0.95 if D24JetModels.small() else 1.5) * (0.75 + 0.3 * p)
		var x := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
		_cones[i].global_transform = Transform3D(Basis(x * wide, -d * long, x.cross(-d).normalized() * wide), at)
		(_cones[i].material_override as ShaderMaterial).set_shader_parameter("power", p)
		_stars[i].global_transform = Transform3D(Basis.from_scale(Vector3.ONE * _f("glare") * (0.45 + 0.55 * p) * (0.7 if advanced and i < 2 else 1.0)), at + d * 0.05)
		(_stars[i].material_override as ShaderMaterial).set_shader_parameter("power", p)
		most = maxf(most, p)
		mid += at
		blow += d
		_was[i].append([at + d * 0.25, Time.get_ticks_msec() / 1000.0])
	_lamp.visible = most > 0.02 and not plain
	if most > 0.02:
		mid = _mean()
		_lamp.global_position = mid + blow.normalized() * 0.5
		_lamp.light_energy = _f("light") * most * randf_range(0.85, 1.1)
	if _heat:
		_heat.visible = most > 0.08
		if _heat.visible:
			var to := cam.global_position.direction_to(mid)
			_heat.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * _f("heat_size") * (0.6 + 0.5 * most)), mid + blow.normalized() * 0.7 - to * 0.4)
			var s := cam.global_basis.inverse() * blow.normalized()
			var mat := _heat.material_override as ShaderMaterial
			mat.set_shader_parameter("power", minf(most, 1.3) * _f("heat"))
			mat.set_shader_parameter("way", Vector2(s.x, -s.y))
	_sparks.emitting = most > 0.55 and not plain
	if _sparks.emitting:
		_sparks.global_position = mid
		_sparks.direction = blow.normalized()
	_draw_trails(cam.global_position)


func _mean() -> Vector3:
	var s := Vector3.ZERO
	var n := 0
	for c in _cones:
		if c.visible:
			s += c.global_position
			n += 1
	return s / maxf(n, 1)


## A glowing line behind every booster.
func _draw_trails(eye: Vector3) -> void:
	_im.clear_surfaces()
	var now := Time.get_ticks_msec() / 1000.0
	var long := _f("trail_seconds")
	for i in _cones.size():
		var l := _was[i]
		while not l.is_empty() and now - float(l[0][1]) > long:
			l.pop_front()
		if trail < 0.02 or l.size() < 3:
			continue
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k in l.size():
			var at: Vector3 = l[k][0]
			var d: Vector3 = (l[mini(k + 1, l.size() - 1)][0] as Vector3) - (l[maxi(k - 1, 0)][0] as Vector3)
			var side := d.cross(eye - at)
			side = side.normalized() if side.length() > 0.0001 else Vector3.UP
			var young := clampf(1.0 - (now - float(l[k][1])) / long, 0.0, 1.0)
			var c := Color(1.0, 0.3 + 0.55 * young, 0.08 + 0.6 * young * young, 1.0) * (trail * young * young * _f("trail_light"))
			var w := _f("trail_width") * (0.4 + 0.6 * young)
			_im.surface_set_color(c)
			_im.surface_add_vertex(at + side * w)
			_im.surface_set_color(c)
			_im.surface_add_vertex(at - side * w)
		_im.surface_end()


## A ring of pressed air at `at`, flat across `axis`.
func ring(at: Vector3, axis: Vector3, size: float, secs: float, colour := Color(1.0, 0.8, 0.55)) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/d24_boom.gdshader")
	mat.set_shader_parameter("colour", colour)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.top_level = true
	add_child(m)
	m.global_transform = Transform3D(Basis.looking_at(axis, Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT), at)
	var tw := m.create_tween()
	tw.tween_method(func(x: float) -> void: mat.set_shader_parameter("k", x), 0.0, 1.0, secs).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(m.queue_free)
