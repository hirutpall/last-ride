class_name D27Real
extends RefCounted
## Draft 27, the realism upgrade, step 1: one test slice ([d27_real] in data/draft4.cfg).
## New looks made from photo-based material: Player 1's head and hair ("hero"), Raju
## ("raju"), the front of Raju Stores ("shop"), one parked bike ("bike") and one tree
## ("tree") beside it. Every one has its own switch; false = the look from before.
##   D27Real.on("shop")
##   D27Real.piece("rstore", "outside", "rstore_outside")   # one mesh with its skin
## Files: scripts/tools/make_real_models.gd (from C:/game DeV/LAST RIDE/blender_real).

const PARTS := "res://assets/models/real/"
const PICS := "res://assets/textures/real/"

static var _looks := {}
static var charcoal := false      # Draft 29.8: in Gauhati Player 1 wears the suit in charcoal (D29Scene)


static func on(what: String) -> bool:
	return Config.has_value("d27_real", "enabled") and bool(Config.value("d27_real", "enabled")) and bool(Config.value("d27_real", what))


static func v(key: String) -> Variant:
	return Config.value("d27_real", key)


static func picture(n: String, light := false) -> Texture2D:
	return load(PICS + n + ("_low" if light or D19Detail.low() else "") + ".res")


## `skin`: the name of its pictures (<skin>_color, _normal, _orm), or "labels", "sweets",
## "tree_leaves", "hero_hair" (one picture only).
static func piece(tag: String, part: String, skin: String, far := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part.to_pascal_case()
	mi.mesh = load(PARTS + tag + ("_low" if D19Detail.low() else "") + "_" + part + ".res")
	mi.material_override = look(skin)
	mi.visibility_range_end = far
	return mi


static func look(skin: String) -> StandardMaterial3D:
	var key := skin + ("_low" if D19Detail.low() else "")
	if _looks.has(key):
		return _looks[key]
	var m := StandardMaterial3D.new()
	_looks[key] = m
	match skin:
		"labels", "sweets":
			m.albedo_texture = picture(skin)
			m.vertex_color_use_as_albedo = true  # (the shade between the goods)
			m.albedo_color = v("goods_tint")
			m.roughness = 0.42 if skin == "labels" else 0.16
		"tree_leaves", "hero_hair":
			m.albedo_texture = picture(skin)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.43
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 0.7
			m.metallic_specular = 0.2
			if skin == "tree_leaves":
				m.albedo_color = v("leaf_tint")
				m.backlight_enabled = true  # (the sun shines through the leaves)
				m.backlight = v("leaf_light")
		_:
			var parked := skin.begins_with("parked_")  # (the light bike with its own light pictures, on HIGH too)
			var same := "trim" if skin == "trim_wall" else "tree" if skin == "parked_tree" else "bike_red" if parked else skin
			m.albedo_texture = picture((skin.trim_prefix("parked_") if parked else same) + "_color", parked)
			m.normal_enabled = true
			m.normal_texture = picture(same + "_normal", parked)
			var orm := picture(same + "_orm", parked)
			m.ao_enabled = true
			m.ao_texture = orm
			m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.ao_light_affect = float(v("corners"))
			m.roughness_texture = orm
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			m.metallic = 1.0
			if skin.begins_with("raju"):
				m.albedo_color = v("raju_tint")
			if skin == "rstore_inside":
				m.albedo_color = v("room_tint")
			if skin == "trim_wall":
				m.vertex_color_use_as_albedo = true  # (the colour of the house)
				m.vertex_color_is_srgb = true
			if skin == "rstore_inside" and on("baked"):  # the bulb's light, worked out in Blender
				m.emission_enabled = true
				m.emission = Color.BLACK
				m.emission_texture = picture("rstore_inside_light")
				m.emission_energy_multiplier = float(v("baked_light"))
			m.metallic_texture = orm
			m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	return m


## The cloth of Player 1's outfits ([d27_real] cloths): folds and crease shadows from the
## picture of the whole outfit, threads from a small tile on the second set of places.
static func cloth(kind: String, outfit: String) -> StandardMaterial3D:
	var name_ := "outfit_suit" if "suit" in outfit else "outfit_casual"
	var key := "%s %s%s%s" % [name_, kind, "_low" if D19Detail.low() else "", " town" if charcoal else ""]
	if _looks.has(key):
		return _looks[key]
	var c: Dictionary = (v("cloths") as Dictionary)[kind]
	var m := StandardMaterial3D.new()
	_looks[key] = m
	m.albedo_texture = picture(name_ + "_color")
	m.albedo_color = v("suit_tint_gauhati" if charcoal else "suit_tint") if kind in ["wool", "satin"] else Color.WHITE
	m.normal_enabled = true
	m.normal_texture = picture(name_ + "_normal")
	m.normal_scale = float(v("folds"))
	m.roughness_texture = picture(name_ + "_rough")
	m.roughness = float(c.get("rough", 1.0))
	m.metallic_specular = float(c.get("shine", 0.35))
	m.metallic = float(c.get("metal", 0.0))
	m.cull_mode = BaseMaterial3D.CULL_DISABLED  # (the inside of the open jacket)
	if c.has("weave"):
		m.detail_enabled = true
		m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
		m.detail_albedo = picture("weave_%s_grain" % c.weave)
		m.detail_normal = picture("weave_%s_normal" % c.weave)
		m.uv2_scale = Vector3.ONE * float(c.get("tiles", 35.0))
	if float(c.get("rim", 0.0)) > 0.0:
		m.rim_enabled = true
		m.rim = c.rim
		m.rim_tint = 0.5
	if c.has("streak"):  # silk: the shine is drawn out along the threads
		m.anisotropy_enabled = true
		m.anisotropy = c.streak
	if c.has("through"):  # a thin shirt lets some light through
		m.backlight_enabled = true
		m.backlight = Color.WHITE * float(c.through)
	return m


## One mirror ball for the place in front of the shop: shoes, bike and metal show the
## street. Its picture is taken once ([d27_real] probe = [LOW, HIGH], 0 = none).
static func mirror(to: Node3D) -> void:
	if not on("shop") or float((v("probe") as Array)[0 if D19Detail.low() else 1]) <= 0.0:
		return
	var p := ReflectionProbe.new()
	p.name = "Mirror"
	p.update_mode = ReflectionProbe.UPDATE_ONCE
	p.size = v("probe_size")
	p.position = v("probe_at")
	p.max_distance = 60.0
	p.intensity = float((v("probe") as Array)[0 if D19Detail.low() else 1])
	to.add_child(p)


## The bike and the tree beside Raju's shop (`to` = the shop, + x = the road).
static func beside(to: Node3D) -> void:
	if on("bike"):
		var bike := piece("bike_red", "bike", "bike_red", float(D19Detail.value("real_far")))
		bike.position = v("bike_at")
		bike.rotation = Vector3(0, deg_to_rad(float(v("bike_turn"))), 0)
		to.add_child(bike)
	if on("tree"):
		for p: Array in [["wood", "tree"], ["leaves", "tree_leaves"]]:
			var t := piece("tree", p[0], p[1])
			t.position = v("tree_at")
			t.scale = Vector3.ONE * float(v("tree_size"))
			t.rotation.y = deg_to_rad(float(v("tree_turn")))
			to.add_child(t)
