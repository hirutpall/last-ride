class_name D23Rush
extends Node3D
## Draft 23: speed and weight for the events, as in the rooftop parkour (D19Parkour._step_blur, D19RunCam):
##   step()    every frame: the sides rush and stretch, the picture smears with the camera, speed lines, dark
##             corners, wisps behind hands and feet (shaders/d23_rush.gdshader, D19Trail)
##   hit()     a blow: jolt, the camera is pushed down and springs back, a ring runs out, time stops for a moment
##   puff(), skid(), chips(), wave()   dust, a trail of dust, bits of stone or wood, the bent air
## Numbers: [d23_rush]; [low, high] where a phone needs less. Coordinates: those of the event (D23Film).

var jolt := 0.0
var dip := 0.0
var punch := 0.0
var speed := 0.0        # of Player 1 (m/s), for tests
var hits := 0
var _dip_v := 0.0
var _ring := 0.0
var _rush := 0.0
var _moving := 0.0
var _swing := Vector2.ZERO
var _was_cam := Basis()
var _freeze := 0.0
var _blur: ColorRect
var _trail: D19Trail
var _puffs: Array[CPUParticles3D] = []
var _next := 0
var _skid: CPUParticles3D
var _bits := {}
var _lamp: OmniLight3D   # a little cold light goes with him, or he would be lost in the dark


static func _f(key: String) -> float:
	var v: Variant = Config.value("d23_rush", key)
	return float(v[0 if D19Detail.low() else 1]) if v is Array else float(v)


static func on() -> bool:
	return bool(Config.value("d23_rush", "enabled"))


func make(rig: D4Rig) -> void:
	_lamp = OmniLight3D.new()
	_lamp.omni_range = 5.0
	_lamp.light_color = Color(0.66, 0.74, 0.88)
	_lamp.light_energy = _f("with_him")
	add_child(_lamp)
	if D19Detail.value("parkour_blur") > 0.0 and on():
		var layer := CanvasLayer.new()
		layer.layer = -1  # under everything that is written
		add_child(layer)
		_blur = ColorRect.new()
		_blur.set_anchors_preset(Control.PRESET_FULL_RECT)
		_blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/d23_rush.gdshader")
		m.set_shader_parameter("edges", _f("edges"))
		m.set_shader_parameter("tint", Color(0.6, 0.66, 0.74))
		_blur.material = m
		layer.add_child(_blur)
		_trail = D19Trail.make(rig, self)
	var c: Color = Config.value("d23_rush", "dust_color")
	for i in 5:
		var e := D23Place._puffs(int(_f("dust")), 1.1, 0.3, c, 2.6)
		e.one_shot = true
		e.explosiveness = 0.96
		e.spread = 88.0
		e.gravity = Vector3(0, 0.25, 0)
		e.damping_min = 2.5
		e.damping_max = 5.0
		e.local_coords = false
		e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_grow(e)
		add_child(e)
		_puffs.append(e)
	_skid = D23Place._puffs(int(_f("skid")), 0.9, 0.24, c, 1.3)
	_skid.local_coords = false
	_skid.gravity = Vector3(0, 0.4, 0)
	_skid.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_skid.emission_sphere_radius = 0.18
	_grow(_skid)
	add_child(_skid)
	for k: String in ["stone", "wood"]:
		_bits[k] = _make_bits(Color(0.2, 0.19, 0.17) if k == "stone" else Color(0.13, 0.065, 0.035), Vector3(0.1, 0.07, 0.09) if k == "stone" else Vector3(0.04, 0.03, 0.26))


## Dust spreads and thins out.
static func _grow(e: CPUParticles3D) -> void:
	var c := Curve.new()
	c.add_point(Vector2(0, 0.35))
	c.add_point(Vector2(0.3, 0.8))
	c.add_point(Vector2(1, 1.0))
	e.scale_amount_curve = c
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	e.color_ramp = g
	for q: Mesh in [e.mesh]:
		((q as QuadMesh).material as StandardMaterial3D).vertex_color_use_as_albedo = true


func _make_bits(c: Color, size: Vector3) -> CPUParticles3D:
	var box := BoxMesh.new()
	box.size = size
	box.material = D18Shapes.material(c, 1.0)
	var e := CPUParticles3D.new()
	e.mesh = box
	e.amount = maxi(int(_f("bits")), 1)
	e.one_shot = true
	e.explosiveness = 0.97
	e.lifetime = 1.1
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	e.emission_sphere_radius = 0.3
	e.direction = Vector3.UP
	e.spread = 62.0
	e.angular_velocity_min = -600.0
	e.angular_velocity_max = 600.0
	e.particle_flag_rotate_y = true
	e.scale_amount_min = 0.4
	e.scale_amount_max = 1.7
	e.gravity = Vector3(0, -13, 0)
	e.emitting = false
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(e)
	return e


func puff(at: Vector3, big := 1.0) -> void:
	if _f("dust") < 1.0:
		return
	var e := _puffs[_next]
	_next = (_next + 1) % _puffs.size()
	e.position = at + Vector3(0, 0.08, 0)
	e.emission_sphere_radius = 0.3 * maxf(big, 0.7)
	e.color.a = (Config.value("d23_rush", "dust_color") as Color).a * clampf(big * 0.8, 0.0, 1.0)  # a step is only a breath of dust
	e.scale_amount_min = 0.7 * big
	e.scale_amount_max = 2.1 * big
	e.initial_velocity_min = 0.8 * big
	e.initial_velocity_max = 3.4 * big
	e.restart()


func skid(at: Vector3, yes: bool) -> void:
	_skid.position = at + Vector3(0, 0.07, 0)
	_skid.emitting = yes and _f("skid") >= 1.0


func chips(at: Vector3, kind := "stone", power := 1.0, down := false) -> void:
	var e: CPUParticles3D = _bits[kind]
	e.position = at
	e.direction = Vector3.DOWN if down else Vector3.UP
	e.initial_velocity_min = 1.2 * power
	e.initial_velocity_max = 5.5 * power
	e.restart()


## power: 0.3 a step on the wall, 1 a hard landing, 2 the chandelier.
func hit(power: float) -> void:
	hits += 1
	jolt = maxf(jolt, power)
	_dip_v -= power * _f("push")
	punch = maxf(punch, minf(power, 1.6))
	_ring = maxf(_ring, minf(power, 1.5))
	if power >= 0.7:
		_freeze = maxf(_freeze, _f("freeze") * minf(power, 2.0))
		D17GameSpeed.slow("d23_hit", 0.05)


## The bent air of D20Quake.
func wave(at: Vector3, radius: float) -> void:
	if _blur == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/d20_warp.gdshader")
	var far := maxf(get_viewport().get_camera_3d().position.distance_to(at), 1.0)  # (small on the screen = weak, or it looks like a ball of glass)
	mat.set_shader_parameter("strength", _f("wave") * minf(0.35 * pow(radius / far, 2.0), 1.0))
	mat.set_shader_parameter("split", 0.04)
	mat.render_priority = -1
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * radius * 2.0
	m.mesh = q
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = radius
	m.position = at
	add_child(m)
	var tw := m.create_tween()
	tw.tween_method(func(x: float) -> void: mat.set_shader_parameter("k", x), 0.2, 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(m.queue_free)


## Over his shoulder, on the side of the camera.
func light(at: Vector3, cam: Vector3) -> void:
	_lamp.position = at + Vector3(0, 2.1, 0) + ((cam - at) * Vector3(1, 0, 1)).limit_length(1.5) + Vector3(0.7, 0, 0)


## A step begins (again), or the event is over.
func tidy() -> void:
	_freeze = 0.0
	D17GameSpeed.clear("d23_hit")
	skid(Vector3.ZERO, false)
	if _trail:
		_trail.clear()


func _exit_tree() -> void:
	D17GameSpeed.clear("d23_hit")


func hide_all() -> void:
	tidy()
	if _blur:
		_blur.visible = false


## rush, move: 0 .. 1, how fast it is now and whether he does a move; cut: another shot has begun.
func step(delta: float, real: float, cam: Camera3D, rush: float, move: float, cut: bool) -> void:
	if _freeze > 0.0:
		_freeze -= real
		if _freeze <= 0.0:
			D17GameSpeed.clear("d23_hit")
	jolt = move_toward(jolt, 0.0, real * 2.2)
	punch = move_toward(punch, 0.0, real * 2.8)
	_ring = move_toward(_ring, 0.0, real * 3.0)
	var dt := minf(real, 0.04)
	_dip_v += (-dip * 150.0 - _dip_v * 14.0) * dt
	dip = clampf(dip + _dip_v * dt, -0.4, 0.25)
	if cut:
		_rush = rush
		_moving = move
	_rush = move_toward(_rush, rush, real * 4.0)
	_moving = move_toward(_moving, move, real * 6.0)
	if _blur == null:
		return
	_trail.on = _moving * _f("trail")
	_trail.step(delta, cam.global_position)
	var ahead := cam.global_basis.inverse() * -_was_cam.z
	_was_cam = cam.global_basis
	var to := Vector2.ZERO
	if ahead.z < -0.9 and not cut:
		var high := 2.0 * tan(deg_to_rad(cam.fov) / 2.0)
		to = Vector2(ahead.x / (high * 16.0 / 9.0), -ahead.y / high) * minf(0.0167 / maxf(real, 0.004), 1.5)
	to = (to * _f("move_blur") * (0.7 + 0.9 * _moving)).limit_length(0.05)
	_swing = Vector2.ZERO if cut else _swing.lerp(to, 1.0 - exp(-22.0 * real))
	var big := minf(_ring, 1.0)
	_blur.visible = true
	var m := _blur.material as ShaderMaterial
	m.set_shader_parameter("strength", maxf(_rush, _f("always")) * _f("blur") * (1.0 + 0.7 * _moving) + _ring * 0.06)
	m.set_shader_parameter("clear", _f("clear") - 0.18 * _moving - 0.08 * big)
	m.set_shader_parameter("streaks", maxf(_rush - 0.25, 0.0) * _f("streaks") * (0.5 + 0.5 * _moving))
	m.set_shader_parameter("swing", _swing)
	m.set_shader_parameter("warp", (0.35 * _rush + 0.65 * _moving) * _f("warp") + 0.05 * big)
	m.set_shader_parameter("ripple", big)
	m.set_shader_parameter("ripple_power", _f("ripple") * maxf(_ring, 0.4))
