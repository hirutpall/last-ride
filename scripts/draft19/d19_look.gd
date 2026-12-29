class_name D19Look
extends Node
## Draft 19 M7: the graphics upgrade, Godot only ([d19_look] in
## data/draft4.cfg). It adds almost no triangles:
##   surface(material, kind)  bumps and spots on a plain material; the pictures
##                            come from scripts/tools/make_look_textures.gd
##   city(material)           the houses of the driving map (d18_city.gdshader)
##   paint(material)          the supercars' paint (d18_gloss.gdshader)
##   shadow(node, half, y)    a soft dark patch under a person or a vehicle
## As a node in the main scene it also sets the sky, sun, colour tone, glow,
## shadows and smooth edges, and draws stars and the city's glow at night.
## STREET LIGHTS on LOW in the pause menu switches the costly parts off: the
## numbers are [LOW, HIGH] in [d19_detail] (look_*); it changes at once.

const DIR := "res://assets/textures/look/"
## Kinds that use the pictures of another kind.
const SAME := {"stucco": "plaster", "tin": "metal", "canvas": "cloth", "rubber": "metal", "silk_plain": "cotton"}

static var _known: Array = []  # [WeakRef of a material, kind]
static var _pictures := {}
static var _blob: ShaderMaterial

var main: Node
var _env: Environment
var _sun: DirectionalLight3D
var _dome: MeshInstance3D
var _dome_mat: ShaderMaterial
var _shown := -1
var _night := -1.0


static func on() -> bool:
	return Config.has_value("d19_look", "enabled") and bool(Config.value("d19_look", "enabled"))


static func _c(key: String) -> Variant:
	return Config.value("d19_look", key)


static func _f(key: String) -> float:
	return float(_c(key))


# --- surfaces -------------------------------------------------------------------------------

## `kind` is a key of [d19_look] kinds: [metres a picture covers, bump, roughness
## (-1 = as it is), 1 = fixed to the world, 0 = moves with the thing].
static func surface(m: StandardMaterial3D, kind: String) -> StandardMaterial3D:
	if m == null or not on() or not (_c("kinds") as Dictionary).has(kind):
		return m
	if m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or m.albedo_color.a < 1.0 or m.albedo_texture:
		return m
	if m.has_meta("look"):
		return m
	m.set_meta("look", kind)
	_known.append([weakref(m), kind])
	_dress(m, kind)
	return m


static func _dress(m: StandardMaterial3D, kind: String) -> void:
	var k: Array = (_c("kinds") as Dictionary)[kind]
	var bumps := D19Detail.value("look_bumps") > 0.5
	if float(k[2]) >= 0.0:
		m.roughness = float(m.get_meta("shine", k[2]))      # (D39Lamps.shine)
	if kind == "paint":  # lacquer: a clear shiny coat, no picture
		m.metallic_specular = 0.65
		m.clearcoat_enabled = bumps
		m.clearcoat = 0.7
		m.clearcoat_roughness = 0.12
		return
	var own := k.size() > 4  # cloth: the picture sits on the mesh, on LOW too (without bumps)
	m.albedo_texture = _picture(str(SAME.get(kind, kind)) + "_a") if bumps or own else null
	m.normal_enabled = bumps
	m.normal_texture = _picture(str(SAME.get(kind, kind)) + "_n") if bumps else null
	m.normal_scale = float(k[1])
	m.uv1_triplanar = bumps and not own
	m.uv1_world_triplanar = float(k[3]) > 0.5
	m.uv1_scale = Vector3.ONE / float(k[0])
	# Draft 27: fine grain on close ground and walls (a second, much smaller picture).
	var grain: bool = bumps and not own and D27Real.on("grain") and (D27Real.v("grain_kinds") as Array).has(kind)
	if grain != m.has_meta("grain"):  # (the grain only darkens: a lighter colour makes up for it)
		var lift := float(D27Real.v("grain_lift"))
		m.albedo_color = Color(m.albedo_color * (lift if grain else 1.0 / lift), m.albedo_color.a)
		if grain:
			m.set_meta("grain", true)
		else:
			m.remove_meta("grain")
	m.detail_enabled = grain
	if grain:
		m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
		m.detail_albedo = D27Real.picture("weave_grit_grain")
		m.detail_normal = D27Real.picture("weave_grit_normal")
		m.uv2_triplanar = true
		m.uv2_world_triplanar = m.uv1_world_triplanar
		m.uv2_scale = Vector3.ONE * float(D27Real.v("grain_scale"))
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if kind in ["asphalt", "paving"] else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func _picture(named: String) -> Texture2D:
	if not _pictures.has(named):
		var photo := D27Place.picture(named)   # Draft 27
		_pictures[named] = photo if photo else load(DIR + named + ".res")
	return _pictures[named]


## Lacquer for bright colours, plain rubber or plastic for black and grey ones.
static func vehicle_kind(color: Color) -> String:
	return "rubber" if color.get_luminance() < 0.09 and color.s < 0.5 else "paint"


## The windowed houses: plaster, window frames, shops at street level.
static func city(m: ShaderMaterial) -> void:
	if on():
		_known.append([weakref(m), "city"])
		_dress_city(m)


static func _dress_city(m: ShaderMaterial) -> void:
	m.set_shader_parameter("look", 1.0)
	m.set_shader_parameter("bumps", D19Detail.value("look_bumps"))
	m.set_shader_parameter("plaster_a", _picture("plaster_a"))
	m.set_shader_parameter("plaster_n", _picture("plaster_n"))


static func paint(m: ShaderMaterial) -> void:
	if on():
		m.set_shader_parameter("look", 1.0)


static func _refresh() -> void:
	_pictures.clear()   # (LOW has smaller ones)
	D27Place.refresh()
	for e: Array in _known.duplicate():
		var m: Material = (e[0] as WeakRef).get_ref()
		if m == null:
			_known.erase(e)
		elif e[1] == "city":
			_dress_city(m)
		else:
			_dress(m, e[1])


# --- soft shadows on the ground -----------------------------------------------------------------

## Two triangles under `node`; D19Blob keeps them flat on its ground.
static func shadow(node: Node3D, half: Vector2, y := 0.0, strength := -1.0) -> void:
	if not on() or node.has_node("Blob"):
		return
	if _blob == null:
		_blob = ShaderMaterial.new()
		_blob.shader = load("res://shaders/d19_blob.gdshader")
	var b := D19Blob.new()
	b.name = "Blob"
	b.half = half
	b.ground = y
	b.strength = strength if strength >= 0.0 else _f("blob")
	b.material_override = _blob
	node.add_child(b)


# --- the scene -------------------------------------------------------------------------------------

func setup(m: Node) -> void:
	main = m
	process_mode = Node.PROCESS_MODE_ALWAYS  # a change shows behind the pause menu
	var world := main.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_env = world.environment if world else null
	_sun = main.get_node_or_null("Sun") as DirectionalLight3D
	if _sun:
		_sun.light_color = _c("sun_color")
		_sun.light_energy = _f("sun_energy")
		_sun.shadow_opacity = _f("shadow_opacity")
		_sun.shadow_blur = _f("shadow_blur")
		_sun.directional_shadow_max_distance = _f("shadow_distance")
		_sun.directional_shadow_fade_start = 0.7
		if Config.has_value("d27_real", "sun_parts"):  # (four pictures of every shadow a frame are too much for a phone)
			var q := maxi(0, D18StreetLights.LEVELS.find(D18StreetLights.level()))
			_sun.directional_shadow_mode = int((D27Real.v("sun_parts") as Array)[q]) as DirectionalLight3D.ShadowMode
			_sun.directional_shadow_max_distance = float((D27Real.v("sun_far") as Array)[q])
	if _env:
		_env.fog_light_color = _c("haze_color")
		_env.adjustment_contrast = _f("contrast")
		_env.adjustment_color_correction = _tone()
		D39Grade.street(_env, 0.0)
		var sky := _env.sky.sky_material as ProceduralSkyMaterial if _env.sky else null
		if sky:
			sky.sky_cover = _clouds()
	if D27Real.on("light"):
		_strong()
	_make_dome()
	var auto := main.get("auto") as Node3D
	if auto:
		shadow(auto, Vector2(0.95, 1.75))
	_apply()


## Draft 27: stronger light ([d27_real] light): more sun, less light from everywhere, a film
## tone (ACES). Worked out from the settings, not from the scene, whose environment
## outlives a restart. Rain (EnvAtmosphere) and nightfall (D18Night) start from here.
func _strong() -> void:
	if _sun:
		_sun.light_energy = _f("sun_energy") * float(D27Real.v("light_sun"))
	if _env and bool(Config.value("env_atmosphere", "enabled")):
		_env.tonemap_mode = Environment.TONE_MAPPER_ACES
		_env.ambient_light_energy = float(Config.value("env_atmosphere", "ambient_energy")) * float(D27Real.v("light_around"))
		_env.tonemap_exposure = float(Config.value("env_atmosphere", "exposure")) * float(D27Real.v("light_exposure"))


## Shadows a little cool, light a little warm; middle greys stay as they are.
func _tone() -> GradientTexture1D:
	var g := Gradient.new()
	var points: Array = _c("tone")
	g.offsets = PackedFloat32Array(points.map(func(p: Array) -> float: return p[0]))
	g.colors = PackedColorArray(points.map(func(p: Array) -> Color: return p[1]))
	var t := GradientTexture1D.new()
	t.width = 256
	t.gradient = g
	return t


## Clouds with edges and bellies (Draft 11's were one soft grey).
func _clouds() -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.seed = 4
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.0065
	n.fractal_octaves = 6
	n.fractal_gain = 0.52
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 45.0
	n.domain_warp_frequency = 0.006
	var g := Gradient.new()
	var list: Array = _c("clouds")
	g.offsets = PackedFloat32Array(list.map(func(p: Array) -> float: return p[0]))
	g.colors = PackedColorArray(list.map(func(p: Array) -> Color: return p[1]))
	var t := NoiseTexture2D.new()
	t.width = 1024
	t.height = 512
	t.seamless = true
	t.noise = n
	t.color_ramp = g
	return t


## Stars, a moon and the city's glow low in the sky; only drawn at night.
func _make_dome() -> void:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 24
	s.rings = 12
	_dome_mat = ShaderMaterial.new()
	_dome_mat.shader = load("res://shaders/d19_night_sky.gdshader")
	_dome_mat.set_shader_parameter("city_glow", _c("city_glow"))
	_dome_mat.set_shader_parameter("stars", _f("stars"))
	_dome = MeshInstance3D.new()
	_dome.mesh = s
	_dome.material_override = _dome_mat
	_dome.custom_aabb = AABB(Vector3.ONE * -90000.0, Vector3.ONE * 180000.0)
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dome.visible = false
	add_child(_dome)


func _process(_delta: float) -> void:
	var low := int(D19Detail.low())
	if low != _shown:
		if _shown >= 0:
			_refresh()
		_apply()
	var falls: Node = main.get("night")
	var t := float(falls.night) if is_instance_valid(falls) else 0.0
	if t != _night:
		_night = t
		D27Traffic.night(t)
		_dome.visible = t > 0.35
		_dome_mat.set_shader_parameter("night", smoothstep(0.35, 1.0, t))
		_glow()


func _apply() -> void:
	_shown = int(D19Detail.low())
	var edges := [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
	get_viewport().msaa_3d = edges[clampi(int(D19Detail.value("look_edges")), 0, 2)]
	RenderingServer.directional_soft_shadow_filter_set_quality(int(D19Detail.value("look_soft_shadows")) as RenderingServer.ShadowQuality)
	_glow()
	_thin()


## The day's road on LOW: the traffic jam behind the wall is thinner and throws
## no shadow; the roadside is only drawn up to `look_sight` m (0 = all of it).
func _thin() -> void:
	var road := main.get_node_or_null("Road")
	if road == null:
		return
	var part := D19Detail.value("look_jam")
	var sight := D19Detail.value("look_sight")
	for n: Node in road.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		var path := str(road.get_path_to(g))
		if g.get_parent().is_in_group("d27_kit"):  # Draft 27: they have their own distances
			continue
		if g is MultiMeshInstance3D and path.begins_with("TrafficJam"):
			var mm := (g as MultiMeshInstance3D).multimesh
			mm.visible_instance_count = -1 if part >= 1.0 else int(mm.instance_count * part)
			if not g.has_meta("shadow"):
				g.set_meta("shadow", g.cast_shadow)
			g.cast_shadow = g.get_meta("shadow") if part >= 1.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif not path.begins_with("EnvSkyline") and g.get_aabb().size.z < 500.0 and (g.get_aabb().size.y > 0.3 or path.contains("kerb")):
			# (measured from the middle of a piece, so half its length is added)
			g.visibility_range_end = sight + g.get_aabb().size.z / 2.0 if sight > 0.0 else 0.0


func _glow() -> void:
	if _env == null:
		return
	_env.glow_enabled = D19Detail.value("look_glow") > 0.5
	_env.glow_intensity = lerpf(_f("glow_day"), _f("glow_night"), maxf(_night, 0.0))
	_env.glow_strength = 1.0
	_env.glow_bloom = 0.0
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	_env.glow_hdr_threshold = _f("glow_from")


func _exit_tree() -> void:  # (the environment and the window outlive a restart)
	if _env:
		_env.glow_enabled = false
		_env.adjustment_color_correction = null
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
