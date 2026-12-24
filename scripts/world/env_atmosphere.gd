extends Node3D
## Draft 9 M5: the atmosphere, matched to the reference photos (a bright,
## humid, hazy Bengaluru day): sky colours, a warmer sun, soft distance haze,
## a touch more colour and contrast, warmer ambient light, and a few black
## kites circling high over the shops. It only changes the scene's existing
## WorldEnvironment and Sun (found by name next to the Road node); the camera
## and everything else are untouched. Numbers in [env_atmosphere].

var _kites: Array = []  # [node, centre, radius, height, speed, angle]


func _ready() -> void:
	var scene := get_parent().get_parent()
	var world := scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	var sun := scene.get_node_or_null("Sun") as DirectionalLight3D
	if world and world.environment:
		_set_environment(world.environment)
	if sun:
		sun.light_color = _c("sun_color")
		sun.light_energy = _f("sun_energy")
		sun.rotation.x = deg_to_rad(-_f("sun_elevation"))
		if Config.has_value("env_atmosphere", "sun_disc") and not bool(Config.value("env_atmosphere", "sun_disc")):
			sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY  # Draft 11: hidden by clouds
		if Config.has_value("env_atmosphere", "shadow_opacity"):
			sun.shadow_opacity = _f("shadow_opacity")
	_make_kites()


func _c(key: String) -> Color:
	return Config.value("env_atmosphere", key)


func _f(key: String) -> float:
	return float(Config.value("env_atmosphere", key))


func _set_environment(env: Environment) -> void:
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial if env.sky else null
	if sky_mat:
		sky_mat.sky_top_color = _c("sky_top")
		sky_mat.sky_horizon_color = _c("sky_horizon")
		sky_mat.sky_curve = _f("sky_curve")
		sky_mat.ground_horizon_color = _c("sky_horizon")
		sky_mat.ground_bottom_color = _c("ground_bottom")
		sky_mat.sun_angle_max = 20.0
		if Config.has_value("env_atmosphere", "cloud_cover") and _f("cloud_cover") > 0.0:
			_make_clouds(sky_mat)  # Draft 11
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = _c("ambient_tint")
	env.ambient_light_sky_contribution = _f("ambient_sky_share")
	env.ambient_light_energy = _f("ambient_energy")
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = _f("exposure")
	env.fog_enabled = true
	env.fog_light_color = _c("haze_color")
	env.fog_density = _f("haze_density")
	env.fog_sky_affect = _f("haze_sky_affect")
	env.fog_height = _f("haze_height")
	env.fog_height_density = _f("haze_height_density")
	env.adjustment_enabled = true
	env.adjustment_saturation = _f("saturation")
	env.adjustment_contrast = _f("contrast")


## Draft 11: an overcast cloud layer painted on the sky (one noise texture,
## made once at load). cloud_cover 0..1 sets how much of the sky it covers.
func _make_clouds(sky_mat: ProceduralSkyMaterial) -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.004 * _f("cloud_scale")
	noise.fractal_octaves = 4
	var ramp := Gradient.new()
	var cover := clampf(_f("cloud_cover"), 0.0, 1.0)
	ramp.set_color(0, Color(_c("cloud_dark"), cover))
	ramp.set_color(1, Color(_c("cloud_color"), cover))
	ramp.add_point(0.5, Color(_c("cloud_color").lerp(_c("cloud_dark"), 0.5), cover * 0.9))
	var tex := NoiseTexture2D.new()
	tex.width = 512
	tex.height = 256
	tex.seamless = true
	tex.noise = noise
	tex.color_ramp = ramp
	sky_mat.sky_cover = tex
	sky_mat.sky_cover_modulate = Color.WHITE


## Black kites: flat dark wings in a slow, wide circle high above the road.
func _make_kites() -> void:
	var shops: Array = Config.value("road", "shop_positions")
	var count := int(_f("kites"))
	var mesh := _kite_mesh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in count:
		var node := MeshInstance3D.new()
		node.name = "Kite%d" % (i + 1)
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var centre := Track.point(float(shops[i % shops.size()]) + rng.randf_range(-30.0, 30.0), rng.randf_range(0.0, 20.0))
		_kites.append([node, centre, rng.randf_range(12.0, 25.0), rng.randf_range(14.0, 24.0),
				rng.randf_range(0.12, 0.22) * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf() * TAU])


func _process(delta: float) -> void:
	for k: Array in _kites:
		k[5] += k[4] * delta
		var a: float = k[5]
		var node: Node3D = k[0]
		node.position = k[1] + Vector3(cos(a) * k[2], k[3] + sin(a * 3.0) * 0.8, sin(a) * k[2])
		# Face along the circle, banked into the turn.
		node.rotation = Vector3(0.0, -a + (0.0 if k[4] > 0.0 else PI), 0.35 * signf(k[4]))


func _kite_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span := 1.1
	# Two swept wings and a forked tail, flat; both faces drawn.
	var tris := [
		[Vector3(0, 0, -0.25), Vector3(-span, 0.05, 0.1), Vector3(0, 0, 0.15)],
		[Vector3(0, 0, -0.25), Vector3(0, 0, 0.15), Vector3(span, 0.05, 0.1)],
		[Vector3(0, 0, 0.1), Vector3(-0.12, 0, 0.5), Vector3(0.12, 0, 0.5)],
	]
	for t: Array in tris:
		for v in [t[0], t[1], t[2], t[0], t[2], t[1]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _c("kite_color")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.surface_set_material(0, mat)
	return mesh


# --- Draft 12: the rain blend ([env_rain]) ------------------------------------
# env_rain.gd calls set_rain(0..1) on its ramp. The dry values are what this
# script set in _ready (the Draft 11 look); the wet end comes from [env_rain].
# The Environment and sky material live in main.tscn and may be the same
# objects after a restart, so the dry values are put back when this node
# leaves the tree (as well as being set again in _ready).

var grey := 0.0  # Draft 26: the sky is at least this far towards rain (D26Toilet)
var _dry := {}
var _env: Environment
var _sky: ProceduralSkyMaterial
var _sun: DirectionalLight3D


var _wet_now := 0.0


func set_rain(t: float) -> void:
	_wet_now = t
	if _dry.is_empty():
		var scene := get_parent().get_parent()
		var world := scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
		_env = world.environment if world else null
		_sky = _env.sky.sky_material as ProceduralSkyMaterial if _env and _env.sky else null
		_sun = scene.get_node_or_null("Sun") as DirectionalLight3D
		if _env:
			_dry["fog"] = _env.fog_density
			_dry["sat"] = _env.adjustment_saturation
		if _sky:
			_dry["top"] = _sky.sky_top_color
			_dry["hor"] = _sky.sky_horizon_color
			_dry["cloud"] = _sky.sky_cover_modulate
		if _sun:
			_dry["sun"] = _sun.light_energy
			_dry["shadow"] = _sun.shadow_opacity
		_dry["set"] = true
	t = clampf(maxf(t, grey), 0.0, 1.0)
	var r := func(key: String) -> Variant: return Config.value("env_rain", key)
	if _env:
		_env.fog_density = _dry.fog * lerpf(1.0, float(r.call("fog_mult")), t)
		_env.adjustment_saturation = _dry.sat * lerpf(1.0, float(r.call("saturation_mult")), t)
	if _sky:
		_sky.sky_top_color = (_dry.top as Color).lerp(r.call("sky_top"), t)
		_sky.sky_horizon_color = (_dry.hor as Color).lerp(r.call("sky_horizon"), t)
		_sky.ground_horizon_color = _sky.sky_horizon_color
		_sky.sky_cover_modulate = (_dry.cloud as Color).lerp(r.call("cloud_modulate"), t)
	if _sun:
		_sun.light_energy = _dry.sun * lerpf(1.0, float(r.call("sun_mult")), t)
		_sun.shadow_opacity = maxf(0.0, _dry.shadow - float(r.call("shadow_softer")) * t)


## Draft 26: the sky turns grey before the rain (D26Toilet._turn_grey).
func set_grey(t: float) -> void:
	grey = t
	set_rain(_wet_now)


func _exit_tree() -> void:
	grey = 0.0
	if not _dry.is_empty():
		set_rain(0.0)  # back to dry (a restart must never keep a wet sky)
