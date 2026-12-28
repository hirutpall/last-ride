class_name D35Drops
extends GPUParticles3D
## Draft 35: raindrops close to the camera that one can see through: they bend and blur what is behind them (shaders/d35_drop.gdshader).
## Only on HIGH (pause menu > STREET LIGHTS), never on LOW. The far rain stays as it is. EnvRain.streaks() hangs one under every rain
## (the yard's and the one in the fights); it falls when that one falls. Numbers: [d35_drops]; enabled = false: none.

static func on() -> bool:
	return Config.has_value("d35_drops", "enabled") and bool(Config.value("d35_drops", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d35_drops", key))


static func under(rain: GPUParticles3D) -> void:
	if not on():
		return
	var d := D35Drops.new()
	d.name = "NearDrops"
	rain.add_child(d)


func _init() -> void:
	top_level = true
	amount = int(f("many"))
	amount_ratio = 0.0
	lifetime = f("lifetime")
	fixed_fps = 30
	interpolate = true
	local_coords = false
	emitting = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Config.value("d35_drops", "box")
	proc.direction = Vector3(float(Config.value("env_rain", "wind")), -1.0, 0.0).normalized()
	proc.spread = 0.0
	proc.initial_velocity_min = f("speed") * 0.85
	proc.initial_velocity_max = f("speed") * 1.1
	proc.gravity = Vector3.ZERO
	proc.particle_flag_align_y = true
	process_material = proc
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d35_drop.gdshader")
	for k: String in ["warp", "blur", "shine", "alpha"]:
		m.set_shader_parameter(k, f(k))
	m.set_shader_parameter("size", Config.value("d35_drops", "size"))
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.material = m
	draw_pass_1 = q
	visibility_aabb = AABB(Vector3(-8, -8, -8), Vector3(16, 16, 16))


func _process(_delta: float) -> void:
	var rain := get_parent() as GPUParticles3D
	var falls := rain.emitting and rain.amount_ratio > 0.02 and not D19Detail.low()
	visible = falls
	emitting = falls
	if not falls:
		return
	amount_ratio = rain.amount_ratio
	var cam := get_viewport().get_camera_3d()
	if cam:
		var ahead := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
		global_position = cam.global_position + ahead * f("ahead") + Vector3.UP * f("above")
