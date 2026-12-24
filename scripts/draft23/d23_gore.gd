class_name D23Gore
extends Node3D
## Draft 23: a bullet through the head: in at the eye, out at the back in a burst of blood, a pool under him.
## Set off by D23Escape (step "stop"). Only with GORE and "Blood and gore" on (D22Wounds.allowed). Everything of it
## is under this node: tidy() takes it away when a step begins. Numbers: [d23_gore].

var _drops: Array[CPUParticles3D] = []


static func _f(key: String) -> float:
	return float(Config.value("d23_gore", key))


static func on() -> bool:
	return Config.has_value("d23_gore", "enabled") and bool(Config.value("d23_gore", "enabled")) and D22Wounds.allowed()



func tidy() -> void:
	_drops.clear()
	for c in get_children():
		c.queue_free()


## In slow motion the blood is slowed less than the world, or nothing would be seen of it.
func _process(_delta: float) -> void:
	var quick := clampf(_f("pace") / maxf(Engine.time_scale, 0.02), 1.0, 6.0)
	for e in _drops:
		if is_instance_valid(e):
			e.speed_scale = quick


## eye, back: where it goes in and comes out; way: how it flies (all as D23Escape sees it); floor_: height of the floor.
func headshot(rig: D4Rig, eye: Vector3, back: Vector3, way: Vector3, floor_: float) -> void:
	if not on():
		return
	D22Wounds.jet(rig, to_global(eye), (global_basis * -way).normalized())
	var n := _f("burst")
	_burst(back, way, int(n), 34.0, 1.6, 8.0, 0.011, 1.0, 0.9)
	_burst(back, way, int(n * 0.35), 24.0, 1.0, 5.5, 0.03, 1.5, 0.9)
	_burst(back, way, int(n * 0.14), 40.0, 0.4, 2.2, 0.075, 1.6, 0.34)  # a red cloud right behind the head
	_spots(back, way, floor_)


func _burst(at: Vector3, way: Vector3, n: int, spread: float, slow: float, fast: float, size: float, long: float, alpha: float) -> void:
	var e := CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = size
	m.height = size * 2.6
	m.radial_segments = 6
	m.rings = 3
	var s := StandardMaterial3D.new()
	var c: Color = Config.value("d23_gore", "colour")
	s.albedo_color = Color(c, alpha)
	s.roughness = 0.2
	if alpha < 0.5:
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = s
	e.mesh = m
	e.amount = maxi(n, 1)
	e.lifetime = 1.1
	e.one_shot = true
	e.explosiveness = 0.96
	e.local_coords = false
	e.particle_flag_align_y = true
	e.direction = (way + Vector3.UP * 0.22).normalized()
	e.spread = spread
	e.initial_velocity_min = slow
	e.initial_velocity_max = fast
	e.gravity = Vector3(0, -9.8, 0)
	e.scale_amount_min = 0.4
	e.scale_amount_max = long
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.position = at
	add_child(e)
	e.emitting = true
	_drops.append(e)


## Spots on the floor behind him, and later the pool under his head.
func _spots(back: Vector3, way: Vector3, floor_: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Config.value("d23_gore", "pool_colour")
	mat.roughness = 0.12
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var flat := Vector3(way.x, 0, way.z).normalized()
	var side := flat.cross(Vector3.UP)
	for i in int(_f("spots")):
		var far := rng.randf_range(0.5, 3.4)
		var m := _blot(rng, mat, rng.randf_range(0.03, 0.15))
		m.position = Vector3(back.x, floor_ + 0.012 + i * 0.0004, back.z) + flat * far + side * rng.randf_range(-0.35, 0.35) * far
		m.visible = false
		var tw := m.create_tween()
		tw.tween_interval(0.12 + far * 0.1)
		tw.tween_callback(m.show)
	var pool := _blot(rng, mat, _f("pool"))
	pool.position = Vector3(back.x, floor_ + 0.022, back.z) + flat * 1.45
	pool.scale = Vector3.ONE * 0.01
	var tw2 := pool.create_tween()
	tw2.tween_interval(0.5)
	tw2.tween_property(pool, "scale", Vector3.ONE, _f("pool_seconds")).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## A flat, uneven spot.
func _blot(rng: RandomNumberGenerator, mat: Material, r: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var a := rng.randf() * TAU
	var b := rng.randf() * TAU
	var rim := func(k: int) -> Vector3:
		var w := TAU * k / 20.0
		return Vector3(cos(w), 0, sin(w)) * r * (1.0 + 0.2 * sin(w * 3.0 + a) + 0.1 * sin(w * 5.0 + b))
	for k in 20:
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(rim.call(k))
		st.add_vertex(rim.call(k + 1))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m
