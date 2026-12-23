class_name D20Quake
extends Node3D
## Draft 21 fixes: the mini boss's red shock punch when it lands ([d20_quake]): a huge
## shockwave where the fist meets Player 1, the ground cracks open under him, stones and dust
## jump up, and he flies metres through the air, falls on his back and gets up again.
## Made by D20Boss (blows "quake" and "quake2"); it stays as long as the cracks are seen.

var _t := 0.0
var _mat: StandardMaterial3D
var _glow: StandardMaterial3D

## For tests.
static var counts := {"landed": 0, "flown": 0.0}


static func f(key: String) -> float:
	return float(Config.value("d20_quake", key))


static func strike(boss: D20Boss, p: D4Player, s: Node) -> void:
	counts.landed += 1
	var way := p.global_position - boss.global_position
	way.y = 0.0
	way = way.normalized() if way.length() > 0.05 else -boss.global_basis.z
	var hand := D20BossCounter._wrist(boss.rig, "r_wrist" if boss.blow == "quake" else "l_wrist")
	var me := D20Quake.new()
	s.add_child(me)
	var ground := Vector3(p.global_position.x, 0.0, p.global_position.z)
	me.global_position = ground
	me._crack()
	me._stones()
	me._waves(s, hand.lerp(p.global_position + Vector3.UP * 1.25, 0.6), ground, way)
	var feel: D20Feel = s.weapon._feel() if s.weapon else null
	if feel:
		feel.slam(ground)
	s.camera.shake(f("shake"))
	AudioCues.play("pool_boom", 0.7)
	AudioCues.play("heavy_hit", 0.7)
	AudioCues.play("pk_land_heavy", 0.6)
	AudioCues.play("fin_bone_crack", 0.5)
	if p.state != D4Player.State.HIT:
		return  # (beaten, or nothing moves him: a taunt, Rage)
	me._fly(p, s, way)


func _fly(p: D4Player, s: Node, way: Vector3) -> void:
	p.state = D4Player.State.FREE
	p.start_execute("boss/blown")
	p._execute_length = INF
	p._face(-way)
	D17GameSpeed.slow("d20_quake", f("slow"))
	var from := p.global_position
	var far := 0.0
	var best := way
	for i in 9:  # where there is most room, not far from the line of the punch
		var turned := way.rotated(Vector3.UP, 0.18 * ceilf(i / 2.0) * (1.0 if i % 2 else -1.0))
		var room := 0.0
		while room < f("fly_far") and s.roof.clear(from + turned * (room + 0.5)):
			room += 0.25
		if room > far + 0.3:
			far = room
			best = turned
	way = best
	p._face(-way)
	counts.flown = far
	var time := f("fly_seconds")
	var t := 0.0
	while t < time:
		await get_tree().physics_frame
		if not is_instance_valid(p) or p.state != D4Player.State.EXECUTE:
			D17GameSpeed.clear("d20_quake")
			if is_instance_valid(p) and p.is_inside_tree():
				p.global_position.y = 0.0
			return
		t += get_physics_process_delta_time()
		if t > 0.1:
			D17GameSpeed.clear("d20_quake")
		var k := clampf(t / time, 0.0, 1.0)
		p.global_position = from + way * far * k + Vector3.UP * f("fly_high") * 4.0 * k * (1.0 - k)
	p.global_position = from + way * far
	AudioCues.play("knockdown")
	s.camera.shake(0.3)
	if s.weapon and s.weapon._feel():
		s.weapon._feel().slam(p.global_position)
	p.rig.play("boss/lying", 1.0, 0.0)
	await _pass(f("lie_seconds"))
	if not is_instance_valid(p) or p.state != D4Player.State.EXECUTE:
		return
	p.rig.play("get_up", p.rig.length_of("get_up") / f("up_seconds"), 0.0)
	await _pass(f("up_seconds"))
	if is_instance_valid(p) and p.state == D4Player.State.EXECUTE:
		p._execute_length = 0.0


func _pass(seconds: float) -> void:
	var t := 0.0
	while t < seconds and is_inside_tree():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()


## The air itself: a wave that bends the whole picture (shaders/d20_warp.gdshader).
func _warp(at: Vector3) -> void:
	if f("warp_strength") <= 0.0:
		return
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/d20_warp.gdshader")
	mat.set_shader_parameter("strength", f("warp_strength"))
	mat.set_shader_parameter("split", f("warp_split"))
	mat.render_priority = -1
	var m := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * f("warp_radius") * 2.0
	m.mesh = quad
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.ignore_occlusion_culling = true
	m.extra_cull_margin = f("warp_radius")
	add_child(m)
	m.global_position = at
	var tw := m.create_tween()
	tw.tween_method(func(x: float) -> void: mat.set_shader_parameter("k", x), 0.04, 1.0, f("warp_seconds")).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(m.queue_free)


func _waves(s: Node, at: Vector3, ground: Vector3, way: Vector3) -> void:
	_warp(at)
	var red: Color = Config.value("d20_quake", "wave_color")
	var l2: Variant = s.power_l2
	if l2 == null:
		return
	var r := f("wave_radius")
	l2._ring(at, Basis(Quaternion(Vector3.UP, way)), r * 0.5, 3.0, 0.5, red)
	l2._ring(at, Basis(Quaternion(Vector3.UP, way)), r * 0.25, 3.5, 0.3)
	l2._ring(ground + Vector3.UP * 0.1, Basis.IDENTITY, r, 3.0, 0.75, red)
	l2._ring(ground + Vector3.UP * 0.45, Basis.IDENTITY, r * 0.7, 3.5, 0.5)


## Jagged lines out from the middle, with side branches, wide in the middle.
func _crack() -> void:
	var dark := SurfaceTool.new()
	var hot := SurfaceTool.new()
	dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	hot.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(f("cracks"))
	for i in n:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / n
		_branch(dark, hot, Vector2.ZERO, a, f("crack_long") * randf_range(0.6, 1.0), f("crack_wide"), 0)
	_mat = _paint(Color(0.012, 0.012, 0.016, 0.96))
	_glow = _paint(Config.value("d20_quake", "glow_color"))
	for e: Array in [[dark, _mat, 0.014], [hot, _glow, 0.018]]:
		var m := MeshInstance3D.new()
		m.mesh = (e[0] as SurfaceTool).commit()
		m.material_override = e[1]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position.y = e[2]
		add_child(m)


func _paint(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _branch(dark: SurfaceTool, hot: SurfaceTool, from: Vector2, angle: float, long: float, wide: float, depth: int) -> void:
	var steps := 6 if depth == 0 else 3
	var at := from
	for i in steps:
		var k0 := float(i) / steps
		var k1 := float(i + 1) / steps
		var to := at + Vector2.from_angle(angle + randf_range(-0.55, 0.55)) * long / steps
		_strip(dark, at, to, wide * (1.0 - k0), wide * (1.0 - k1))
		_strip(hot, at, to, wide * 0.35 * (1.0 - k0), wide * 0.35 * (1.0 - k1))
		if depth == 0 and i in [1, 3] :
			_branch(dark, hot, to, angle + (0.8 if randf() < 0.5 else -0.8), long * 0.4, wide * 0.55 * (1.0 - k1), 1)
		at = to


func _strip(st: SurfaceTool, a: Vector2, b: Vector2, wa: float, wb: float) -> void:
	var n := (b - a).orthogonal().normalized() * 0.5
	var c := [a + n * wa, a - n * wa, b + n * wb, b - n * wb]
	for i: int in [0, 1, 2, 2, 1, 3]:
		st.add_vertex(Vector3(c[i].x, 0, c[i].y))


func _stones() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.11, 0.07, 0.09)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.32, 0.38)
	m.roughness = 1.0
	box.material = m
	var c := CPUParticles3D.new()
	c.mesh = box
	c.amount = int(f("stones"))
	c.one_shot = true
	c.explosiveness = 0.95
	c.lifetime = 1.0
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = 0.7
	c.direction = Vector3.UP
	c.spread = 38.0
	c.initial_velocity_min = 2.5
	c.initial_velocity_max = 6.0
	c.angular_velocity_min = -500.0
	c.angular_velocity_max = 500.0
	c.particle_flag_rotate_y = true
	c.scale_amount_min = 0.5
	c.scale_amount_max = 1.6
	c.gravity = Vector3(0, -12, 0)
	add_child(c)
	c.emitting = true


func _process(delta: float) -> void:
	_t += delta
	var stay := f("crack_stays")
	if _mat:
		_mat.albedo_color.a = 0.96 * clampf((stay + 2.0 - _t) / 2.0, 0.0, 1.0)
		_glow.albedo_color.a = clampf(1.0 - _t / 1.6, 0.0, 1.0)
	if _t > stay + 2.0 and _t > 8.0:
		queue_free()


func _exit_tree() -> void:
	D17GameSpeed.clear("d20_quake")
