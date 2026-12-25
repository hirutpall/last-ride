class_name D27Hotel
extends Node3D
## Draft 27: "The Grand Mysuru", the realistic hotel of the opening, with its forecourt,
## fountain, gardens and doorman ([d27_real] hotel, [d27_hotel] in data/draft4.cfg).
## road_builder.gd puts it on the left of the road and leaves its own houses, kerb, trees
## and bikes out there (RoadBuilder._plot). It stays when the opening is over (the auto
## drives past it) and is removed free_after metres further on.
## hotel = false: D18Hotel, the old street, the old cars and D18Opening, exactly as before.
##
## Its own space: + x towards the road, the glass doors at x = 0, z along the road (- z =
## the way the auto drives), the lobby floor 0.90 high, the steps from x = 2.6 to 4.6.
## Models and pictures: scripts/tools/make_real_models.gd (hotel, car_*, doorman, h_*).

const PARTS := ["tower", "tower_clear", "outside", "outside_clear", "inside", "inside_clear", "glass_clear", "water", "water_clear", "green"]
const FLOOR := 0.9
const STEPS := Vector2(2.6, 4.6)

static var now: D27Hotel  # the one that stands

var _looks := {}  # (kept here, not static: the pictures go when the hotel goes)
var _spray: Node3D
var _t := 0.0


static func on() -> bool:
	return D27Real.on("hotel") and Config.has_value("d18_opening", "enabled") and bool(Config.value("d18_opening", "enabled"))


static func v(key: String) -> Variant:
	return Config.value("d27_hotel", key)


## Metres along the road of the middle of the doors.
static func at() -> float:
	return float(Config.value("d18_opening" if Config.has_value("d18_opening", "office_at") else "d16_intro", "office_at"))


## Does the stretch d0..d1 of the left side touch the plot?
static func touches(d0: float, d1: float) -> bool:
	return on() and d1 > at() - float(v("half")) and d0 < at() + float(v("half"))


static func build() -> D27Hotel:
	var h := D27Hotel.new()
	h.name = "GrandMysuru"
	h.position = Track.point(at(), float(v("front")), 0.02)
	return h


func _ready() -> void:
	now = self
	for part: String in PARTS:
		var mi := piece("hotel", part)
		add_child(mi)
		if part.begins_with("inside"):
			mi.visibility_range_end = float((v("inside_far") as Array)[_i()])
		if part == "water_clear":
			_spray = mi
	var man := Node3D.new()
	man.name = "Doorman"
	man.position = v("doorman_at")
	man.rotation.y = float(v("doorman_turn"))
	add_child(man)
	for part: String in ["body", "head", "hair"]:
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh("doorman", part)
		mi.material_override = _man(part)
		mi.visibility_range_end = float((v("doorman_far") as Array)[_i()])
		man.add_child(mi)
	if float((v("probe") as Array)[_i()]) > 0.0:
		var p := ReflectionProbe.new()  # paint, glass and marble show the forecourt; one picture
		p.update_mode = ReflectionProbe.UPDATE_ONCE
		p.size = v("probe_size")
		p.position = v("probe_at")
		p.max_distance = 120.0
		p.intensity = float((v("probe") as Array)[_i()])
		add_child(p)


func _exit_tree() -> void:
	if now == self:
		now = null


func _process(delta: float) -> void:
	_t += delta
	if _spray:  # the water never stands quite still
		_spray.scale.y = 1.0 + 0.012 * sin(_t * 9.0) + 0.01 * sin(_t * 14.3)
	var cam := get_viewport().get_camera_3d()
	if cam and global_position.z - cam.global_position.z > float(v("free_after")):
		queue_free()


static func _i() -> int:
	return 0 if D19Detail.low() else 1


## The height of the ground at x (its own space) for somebody walking out of the doors.
static func ground(x: float) -> float:
	return FLOOR * clampf((STEPS.y - x) / (STEPS.y - STEPS.x), 0.0, 1.0) + 0.02


static func _mesh(tag: String, part: String) -> Mesh:
	return load(D27Real.PARTS + tag + ("_low" if D19Detail.low() else "") + "_" + part + ".res")


## A mesh of the hotel or of a car; its surfaces carry the names of their materials.
func piece(tag: String, part: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part.to_pascal_case()
	var mesh := _mesh(tag, part) as ArrayMesh
	mi.mesh = mesh
	for i in mesh.get_surface_count():
		mi.set_surface_override_material(i, look(mesh.surface_get_name(i), tag == "hotel" and part.get_slice("_", 0) in ["outside", "inside"]))
	if part.ends_with("_clear"):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## `shaded`: with the pictures of corner shade and lamp light which Blender worked out.
func look(kind: String, shaded: bool) -> StandardMaterial3D:
	shaded = shaded and not kind in ["metal", "letter", "glow", "glow_soft"]
	var key := kind + (" shaded" if shaded else "")
	if _looks.has(key):
		return _looks[key]
	var m := StandardMaterial3D.new()
	_looks[key] = m
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if D19Detail.low() else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var tile := "grain" if kind in ["metal", "letter", "plain"] else kind
	if not kind in ["paint", "cglass", "glass", "spray", "water", "glow", "glow_soft"]:
		m.albedo_texture = D27Real.picture("h_%s_color" % tile)
		m.normal_enabled = true
		m.normal_texture = D27Real.picture("h_%s_normal" % tile)
		var orm := D27Real.picture("h_%s_orm" % tile)
		m.roughness_texture = orm
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.roughness = 1.0
		if not shaded:
			m.ao_enabled = true
			m.ao_texture = orm
			m.ao_light_affect = 0.4
	if shaded:
		m.ao_enabled = true
		m.ao_on_uv2 = true
		m.ao_texture = D27Real.picture("hotel_shade")
		m.ao_light_affect = 0.35
		m.emission_enabled = true
		m.emission = Color.BLACK
		m.emission_on_uv2 = true
		m.emission_texture = D27Real.picture("hotel_lamps")
		m.emission_energy_multiplier = float(v("lamps"))
	match kind:
		"metal":
			m.metallic = 1.0
			m.roughness = 0.62
		"letter":
			m.metallic = 1.0
			m.roughness = 0.6
			m.emission_enabled = true
			m.emission = v("letter_glow")
			m.emission_energy_multiplier = 0.12
		"plain":
			m.metallic_specular = 0.35
		"pane":
			m.metallic = 0.35
			m.metallic_specular = 0.9
		"hedge", "lawn", "bark":
			m.metallic_specular = 0.2
		"frond":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.4
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.backlight_enabled = true
			m.backlight = Color(0.16, 0.2, 0.05)
			m.metallic_specular = 0.25
		"glow", "glow_soft":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color.WHITE * (1.15 if kind == "glow" else 0.75)
		"glass":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(0.5, 0.6, 0.62, 0.1)
			m.roughness = 0.04
			m.metallic_specular = 0.9
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"spray":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(1, 1, 1, 0.32)
			m.roughness = 0.1
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"water":
			m.roughness = 0.05
			m.metallic_specular = 0.8
		"paint":
			m.metallic = 0.25
			m.roughness = 0.34
			m.metallic_specular = 0.6
			m.clearcoat_enabled = true
			m.clearcoat = 1.0
			m.clearcoat_roughness = 0.04
		"cglass":
			m.roughness = 0.04
			m.metallic_specular = 0.9
		"carbon":
			m.clearcoat_enabled = true
			m.clearcoat = 0.6
			m.clearcoat_roughness = 0.1
	return m


func _man(part: String) -> StandardMaterial3D:
	var m: StandardMaterial3D
	if part == "hair":
		m = D27Real.look("hero_hair").duplicate()
		m.albedo_color = Color(0.75, 0.72, 0.7)
		return m
	m = StandardMaterial3D.new()
	var orm := D27Real.picture("doorman_%s_orm" % part)
	m.albedo_texture = D27Real.picture("doorman_%s_color" % part)
	m.normal_enabled = true
	m.normal_texture = D27Real.picture("doorman_%s_normal" % part)
	m.roughness_texture = orm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0
	m.metallic_texture = orm
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.ao_enabled = true
	m.ao_texture = orm
	m.ao_light_affect = 0.35
	return m


## The dark patch a car throws on the ground right under it.
func car_shade() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Shade"
	var q := PlaneMesh.new()
	q.size = Vector2(3.2, 5.8)
	mi.mesh = q
	if not _looks.has("car_shade"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = D27Real.picture("car_shade")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_looks["car_shade"] = m
	mi.material_override = _looks["car_shade"]
	mi.position.y = 0.014
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
