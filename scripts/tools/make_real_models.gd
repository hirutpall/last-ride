extends SceneTree
## Draft 27 (realism upgrade): the pieces made in C:/game DeV/LAST RIDE/blender_real, turned into
## Godot meshes (with tangents and lighter versions for far away) and compressed pictures.
##   Godot --headless --path . --script res://scripts/tools/make_real_models.gd [-- meshes | pictures | <tag>]
## In: ../blender_real/export/<tag>.json + .bin + .png
## Out: assets/models/real/<tag>_<part>.res, assets/textures/real/<name>[_low].res
## Player 1's head itself: scripts/tools/make_hero_meshes.gd -- hero_head_real

const OUT := "res://assets/models/real/"
const PICS := "res://assets/textures/real/"
const MESHES := ["raju", "raju_low", "rstore", "rstore_low", "bike_red", "bike_red_low", "tree", "tree_low", "kit",
		"doorman", "doorman_low", "hotel", "hotel_low", "car_yellow", "car_yellow_low", "car_red", "car_red_low", "car_blue", "car_blue_low", "car_black", "car_black_low",
		"traffic_auto", "traffic_auto_low", "traffic_hatch", "traffic_hatch_low", "traffic_sedan", "traffic_sedan_low", "traffic_suv", "traffic_suv_low", "traffic_bus", "traffic_bus_low", "traffic_lorry", "traffic_lorry_low", "traffic_motorbike", "traffic_motorbike_low", "traffic_scooter", "traffic_scooter_low", "traffic_jeep", "traffic_jeep_low", "traffic_truck", "traffic_truck_low"]
## name -> [what it is, side in pixels HIGH, LOW, file for LOW ("" = the same picture made smaller)]
## what: color, cut (colour with holes), rgba, normal, data
const PICTURES := {
	"trim_color": ["color", 2048, 1024, ""], "trim_normal": ["normal", 2048, 1024, ""], "trim_orm": ["data", 1024, 512, ""],
	"rstore_inside_light": ["color", 512, 256, "rstore_low_inside_light"], "bike_black_color": ["color", 1024, 512, "bike_black_low_color"], "bike_blue_color": ["color", 1024, 512, "bike_blue_low_color"],
	"outfit_suit_color": ["color", 2048, 512, ""], "outfit_suit_normal": ["normal", 2048, 512, ""], "outfit_suit_tension": ["normal", 1024, 256, ""], "outfit_suit_rough": ["data", 512, 256, ""],
	"outfit_casual_color": ["color", 1024, 512, ""], "outfit_casual_normal": ["normal", 1024, 512, ""], "outfit_casual_rough": ["data", 512, 256, ""],
	"weave_wool_normal": ["normal", 256, 128, ""], "weave_wool_grain": ["rgba", 256, 128, ""],
	"weave_cotton_normal": ["normal", 256, 128, ""], "weave_cotton_grain": ["rgba", 256, 128, ""],
	"weave_silk_normal": ["normal", 256, 128, ""], "weave_silk_grain": ["rgba", 256, 128, ""],
	"weave_denim_normal": ["normal", 256, 128, ""], "weave_denim_grain": ["rgba", 256, 128, ""],
	"weave_knit_normal": ["normal", 256, 128, ""], "weave_knit_grain": ["rgba", 256, 128, ""],
	"weave_leather_normal": ["normal", 256, 128, ""], "weave_leather_grain": ["rgba", 256, 128, ""],
	"weave_grit_normal": ["normal", 256, 128, ""], "weave_grit_grain": ["rgba", 256, 128, ""],
	"hero_skin": ["color", 2048, 1024, ""], "hero_skin_normal": ["normal", 1024, 512, ""], "hero_skin_rough": ["data", 512, 256, ""],
	# the four friends
	"friend_0_skin": ["color", 1024, 512, ""], "friend_0_skin_normal": ["normal", 1024, 512, ""], "friend_0_skin_rough": ["data", 512, 256, ""], "friend_0_suit_color": ["color", 1024, 512, ""],
	"friend_1_skin": ["color", 1024, 512, ""], "friend_1_skin_normal": ["normal", 1024, 512, ""], "friend_1_skin_rough": ["data", 512, 256, ""], "friend_1_suit_color": ["color", 1024, 512, ""],
	"friend_2_skin": ["color", 1024, 512, ""], "friend_2_skin_normal": ["normal", 1024, 512, ""], "friend_2_skin_rough": ["data", 512, 256, ""], "friend_2_suit_color": ["color", 1024, 512, ""],
	"friend_3_skin": ["color", 1024, 512, ""], "friend_3_skin_normal": ["normal", 1024, 512, ""], "friend_3_skin_rough": ["data", 512, 256, ""], "friend_3_suit_color": ["color", 1024, 512, ""],
	# the men in suits (D27Cast)
	"friend_4_skin": ["color", 1024, 512, ""], "friend_4_skin_normal": ["normal", 1024, 512, ""], "friend_4_skin_rough": ["data", 512, 256, ""], "friend_4_suit_color": ["color", 1024, 512, ""],
	"friend_5_skin": ["color", 1024, 512, ""], "friend_5_skin_normal": ["normal", 1024, 512, ""], "friend_5_skin_rough": ["data", 512, 256, ""], "friend_5_suit_color": ["color", 1024, 512, ""],
	"friend_6_skin": ["color", 1024, 512, ""], "friend_6_skin_normal": ["normal", 1024, 512, ""], "friend_6_skin_rough": ["data", 512, 256, ""], "friend_6_suit_color": ["color", 1024, 512, ""],
	"friend_7_skin": ["color", 1024, 512, ""], "friend_7_skin_normal": ["normal", 1024, 512, ""], "friend_7_skin_rough": ["data", 512, 256, ""], "friend_7_suit_color": ["color", 1024, 512, ""],
	"friend_8_skin": ["color", 1024, 512, ""], "friend_8_skin_normal": ["normal", 1024, 512, ""], "friend_8_skin_rough": ["data", 512, 256, ""], "friend_8_suit_color": ["color", 1024, 512, ""],
	"street_signs": ["color", 1024, 512, ""], "tree_far": ["cut", 1024, 512, ""],  # (make_street_pictures.gd)
	# the street (blender_real/road_tiles.py)
	"w_asphalt_color": ["rgba", 1024, 512, ""], "w_asphalt_normal": ["normal", 1024, 512, ""], "w_dirt_color": ["rgba", 1024, 512, ""], "w_dirt_normal": ["normal", 1024, 512, ""],
	"w_paver_color": ["rgba", 1024, 512, ""], "w_paver_normal": ["normal", 1024, 512, ""], "w_kerb_color": ["rgba", 512, 256, ""], "w_noise": ["rgba", 512, 256, ""], "w_damage": ["rgba", 1024, 1024, ""],
	"hero_strands": ["cut", 1024, 512, ""], "hero_hair": ["cut", 1024, 512, ""], "hero_eyes": ["color", 256, 128, ""],
	"raju_body_color": ["color", 1024, 512, "raju_low_body_color"], "raju_body_normal": ["normal", 1024, 512, "raju_low_body_normal"], "raju_body_orm": ["data", 512, 256, "raju_low_body_orm"],
	"raju_head_color": ["color", 1024, 512, "raju_low_head_color"], "raju_head_normal": ["normal", 1024, 512, "raju_low_head_normal"], "raju_head_orm": ["data", 512, 256, "raju_low_head_orm"],
	"rstore_outside_color": ["color", 2048, 1024, "rstore_low_outside_color"], "rstore_outside_normal": ["normal", 2048, 1024, "rstore_low_outside_normal"], "rstore_outside_orm": ["data", 1024, 512, "rstore_low_outside_orm"],
	"rstore_inside_color": ["color", 1024, 512, "rstore_low_inside_color"], "rstore_inside_normal": ["normal", 1024, 512, "rstore_low_inside_normal"], "rstore_inside_orm": ["data", 512, 256, "rstore_low_inside_orm"],
	"labels": ["color", 1024, 512, ""], "sweets": ["color", 512, 256, ""],
	"bike_red_color": ["color", 1024, 512, "bike_red_low_color"], "bike_red_normal": ["normal", 512, 512, "bike_red_low_normal"], "bike_red_orm": ["data", 512, 256, "bike_red_low_orm"],
	"tree_color": ["color", 512, 256, "tree_low_color"], "tree_normal": ["normal", 512, 256, "tree_low_normal"], "tree_orm": ["data", 256, 128, "tree_low_orm"], "tree_leaves": ["cut", 1024, 512, ""],
	# the hotel of the opening, its cars and the doorman (h_ = tiles which many pieces share)
	"h_stone_color": ["color", 1024, 512, ""], "h_stone_normal": ["normal", 1024, 512, ""], "h_stone_orm": ["data", 512, 256, ""],
	"h_marble_color": ["color", 1024, 512, ""], "h_marble_normal": ["normal", 1024, 512, ""], "h_marble_orm": ["data", 512, 256, ""],
	"h_granite_color": ["color", 1024, 512, ""], "h_granite_normal": ["normal", 1024, 512, ""], "h_granite_orm": ["data", 512, 256, ""],
	"h_wood_color": ["color", 1024, 512, ""], "h_wood_normal": ["normal", 1024, 512, ""], "h_wood_orm": ["data", 512, 256, ""],
	"h_pane_color": ["color", 1024, 512, ""], "h_pane_normal": ["normal", 1024, 512, ""], "h_pane_orm": ["data", 512, 256, ""],
	"h_carpet_color": ["color", 512, 256, ""], "h_carpet_normal": ["normal", 512, 256, ""], "h_carpet_orm": ["data", 256, 128, ""],
	"h_grain_color": ["color", 512, 256, ""], "h_grain_normal": ["normal", 512, 256, ""], "h_grain_orm": ["data", 256, 128, ""],
	"h_hedge_color": ["color", 512, 256, ""], "h_hedge_normal": ["normal", 512, 256, ""], "h_hedge_orm": ["data", 256, 128, ""],
	"h_lawn_color": ["color", 512, 256, ""], "h_lawn_normal": ["normal", 512, 256, ""], "h_lawn_orm": ["data", 256, 128, ""],
	"h_bark_color": ["color", 512, 256, ""], "h_bark_normal": ["normal", 512, 256, ""], "h_bark_orm": ["data", 256, 128, ""],
	"h_carbon_color": ["color", 128, 64, ""], "h_carbon_normal": ["normal", 128, 64, ""], "h_carbon_orm": ["data", 128, 64, ""],
	"h_tread_color": ["color", 128, 64, ""], "h_tread_normal": ["normal", 128, 64, ""], "h_tread_orm": ["data", 128, 64, ""],
	"h_frond_color": ["cut", 1024, 512, ""], "h_frond_normal": ["normal", 512, 256, ""], "h_frond_orm": ["data", 512, 256, ""], "car_shade": ["rgba", 128, 64, ""],
	"hotel_shade": ["data", 2048, 1024, "hotel_low_shade"], "hotel_lamps": ["color", 1024, 512, "hotel_low_lamps"],
	# grey photo grain of all places (blender_real/place_tiles.py)
	"p_a": ["rgba", 1024, 512, ""], "p_b": ["rgba", 1024, 512, ""],
	"p_plaster": ["color", 512, 256, ""], "p_plaster_normal": ["normal", 512, 256, ""],
	"p_brick": ["color", 512, 256, ""], "p_brick_normal": ["normal", 512, 256, ""],
	"p_paving": ["color", 512, 256, ""], "p_paving_normal": ["normal", 512, 256, ""],
	"p_asphalt": ["color", 512, 256, ""], "p_asphalt_normal": ["normal", 512, 256, ""],
	"p_dirt": ["color", 512, 256, ""], "p_dirt_normal": ["normal", 512, 256, ""],
	"p_metal": ["color", 512, 256, ""], "p_metal_normal": ["normal", 512, 256, ""],
	# the traffic (blender_real/traffic_make.py): alpha = how much of the paint's own colour shows
	"traffic_signs": ["color", 1024, 512, ""],
	"traffic_auto_color": ["rgba", 1024, 512, "traffic_auto_low_color"], "traffic_auto_normal": ["normal", 1024, 256, ""], "traffic_auto_orm": ["data", 512, 256, "traffic_auto_low_orm"],
	"traffic_hatch_color": ["rgba", 1024, 512, "traffic_hatch_low_color"], "traffic_hatch_normal": ["normal", 1024, 256, ""], "traffic_hatch_orm": ["data", 512, 256, "traffic_hatch_low_orm"],
	"traffic_sedan_color": ["rgba", 1024, 512, "traffic_sedan_low_color"], "traffic_sedan_normal": ["normal", 1024, 256, ""], "traffic_sedan_orm": ["data", 512, 256, "traffic_sedan_low_orm"],
	"traffic_suv_color": ["rgba", 1024, 512, "traffic_suv_low_color"], "traffic_suv_normal": ["normal", 1024, 256, ""], "traffic_suv_orm": ["data", 512, 256, "traffic_suv_low_orm"],
	"traffic_bus_color": ["rgba", 1024, 512, "traffic_bus_low_color"], "traffic_bus_normal": ["normal", 1024, 256, ""], "traffic_bus_orm": ["data", 512, 256, "traffic_bus_low_orm"],
	"traffic_lorry_color": ["rgba", 1024, 512, "traffic_lorry_low_color"], "traffic_lorry_normal": ["normal", 1024, 256, ""], "traffic_lorry_orm": ["data", 512, 256, "traffic_lorry_low_orm"],
	"traffic_truck_color": ["rgba", 1024, 512, "traffic_truck_low_color"], "traffic_truck_normal": ["normal", 1024, 256, ""], "traffic_truck_orm": ["data", 512, 256, "traffic_truck_low_orm"],
	"traffic_motorbike_color": ["rgba", 1024, 512, "traffic_motorbike_low_color"], "traffic_motorbike_normal": ["normal", 1024, 256, ""], "traffic_motorbike_orm": ["data", 512, 256, "traffic_motorbike_low_orm"],
	"traffic_scooter_color": ["rgba", 1024, 512, "traffic_scooter_low_color"], "traffic_scooter_normal": ["normal", 1024, 256, ""], "traffic_scooter_orm": ["data", 512, 256, "traffic_scooter_low_orm"],
	"traffic_jeep_color": ["rgba", 1024, 512, "traffic_jeep_low_color"], "traffic_jeep_normal": ["normal", 1024, 256, ""], "traffic_jeep_orm": ["data", 512, 256, "traffic_jeep_low_orm"],
	"doorman_body_color": ["color", 1024, 512, "doorman_low_body_color"], "doorman_body_normal": ["normal", 1024, 512, "doorman_low_body_normal"], "doorman_body_orm": ["data", 512, 256, "doorman_low_body_orm"],
	"doorman_head_color": ["color", 1024, 512, "doorman_low_head_color"], "doorman_head_normal": ["normal", 1024, 512, "doorman_low_head_normal"], "doorman_head_orm": ["data", 512, 256, "doorman_low_head_orm"],
}

var _dir := ""


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	_dir = ProjectSettings.globalize_path("res://").path_join("../blender_real/export").simplify_path() + "/"
	for n: String in PICTURES:
		if only.is_empty() or "pictures" in only or Array(only).any(func(o: String) -> bool: return n.begins_with(o)):
			var p: Array = PICTURES[n]
			_picture(n, n, p[0], p[1])
			_picture(p[3] if p[3] != "" else n, n + "_low", p[0], p[2])
	for tag: String in MESHES:
		if only.is_empty() or "meshes" in only or tag.trim_suffix("_low") in only:
			_mesh(tag)
	quit()


func _picture(file: String, to: String, what: String, side: int) -> void:
	var im := Image.load_from_file(_dir + file + ".png")
	if im == null:
		push_error("no picture " + file)
		return
	im.convert(Image.FORMAT_RGBA8 if what in ["cut", "rgba"] else Image.FORMAT_RGB8)
	if im.get_width() != side:
		im.resize(side, side * im.get_height() / im.get_width(), Image.INTERPOLATE_LANCZOS)
	if what == "cut":
		im = _cut(im)
	else:
		im.generate_mipmaps(what == "normal")
	var t := PortableCompressedTexture2D.new()
	t.keep_compressed_buffer = true  # (else nothing is saved)
	t.create_from_image(im, PortableCompressedTexture2D.COMPRESSION_MODE_BASIS_UNIVERSAL, what == "normal")
	print("%s: %d, %s" % [to, side, error_string(ResourceSaver.save(t, PICS + to + ".res"))])


## Smaller versions whose holes keep their share: else hair and leaves get thin far away.
func _cut(im: Image) -> Image:
	var want := _share(im, 1.0)
	var data := im.get_data()
	var small := im.duplicate() as Image
	while small.get_width() > 1:
		small.resize(maxi(small.get_width() / 2, 1), maxi(small.get_height() / 2, 1), Image.INTERPOLATE_BILINEAR)
		var lo := 1.0
		var hi := 6.0
		for k in 8:
			var mid := (lo + hi) / 2.0
			if _share(small, mid) < want:
				lo = mid
			else:
				hi = mid
		var b := small.get_data()
		for i in range(3, b.size(), 4):
			b[i] = mini(255, int(b[i] * hi))
		data.append_array(b)
	return Image.create_from_data(im.get_width(), im.get_height(), true, Image.FORMAT_RGBA8, data)


func _share(im: Image, by: float) -> float:
	var b := im.get_data()
	var n := 0
	for i in range(3, b.size(), 4):
		if b[i] * by > 110.0:
			n += 1
	return float(n) / (b.size() / 4)


func _mesh(tag: String) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_dir + tag + ".json"))
	var raw := FileAccess.get_file_as_bytes(_dir + tag + ".bin")
	if (d.parts.values()[0] as Dictionary).has("col"):
		_building(tag, d.parts, raw)
		return
	for part: String in d.parts:
		var s: Dictionary = d.parts[part]
		var bytes := func(k: String) -> PackedByteArray: return raw.slice(int(s[k][0]), int(s[k][0]) + int(s[k][1]))
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = bytes.call("pos").to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = bytes.call("nor").to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = bytes.call("uv").to_vector2_array()
		a[Mesh.ARRAY_INDEX] = bytes.call("tri").to_int32_array()
		if s.has("shade"):
			var c := PackedColorArray()
			for g: float in bytes.call("shade").to_float32_array():
				c.append(Color(g, g, g))
			a[Mesh.ARRAY_COLOR] = c
		if s.has("mark"):  # (the traffic: lamps, wheels, prints; middle of its wheel)
			a[Mesh.ARRAY_COLOR] = bytes.call("mark").to_color_array()
			a[Mesh.ARRAY_TEX_UV2] = bytes.call("uv2").to_vector2_array()
		var st := SurfaceTool.new()
		st.create_from_arrays(a)
		st.generate_tangents()
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, null, part)
		if not part in ["leaves", "seller_hair"]:  # (cards would fall apart)
			im.generate_lods(25.0, 60.0, [])
		var lods := []
		for l in im.get_surface_lod_count(0):
			lods.append(im.get_surface_lod_indices(0, l).size() / 3)
		var e := ResourceSaver.save(im.get_mesh(), OUT + tag + "_" + part + ".res", ResourceSaver.FLAG_COMPRESS)
		print("%s %s: %d triangles, far away %s, %s" % [tag, part, a[Mesh.ARRAY_INDEX].size() / 3, lods, error_string(e)])


## The hotel and the cars: "<object>.<surface>" -> one mesh for each object, its surfaces
## named after what they are made of (D27Hotel gives them their looks). Glass, water drops
## and lamps throw no shadow: their own mesh, "<object>_clear".
func _building(tag: String, parts: Dictionary, raw: PackedByteArray) -> void:
	var made := {}
	for n: String in parts:
		var s: Dictionary = parts[n]
		var kind := n.get_slice(".", 1)
		var to := n.get_slice(".", 0) + ("_clear" if kind in ["glass", "spray", "glow", "glow_soft"] else "")
		if tag.begins_with("car_") and not to.begins_with("wheel"):
			to = "body" + ("_clear" if to.ends_with("_clear") else "")
		var bytes := func(k: String) -> PackedByteArray: return raw.slice(int(s[k][0]), int(s[k][0]) + int(s[k][1]))
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = bytes.call("pos").to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = bytes.call("nor").to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = bytes.call("uv").to_vector2_array()
		a[Mesh.ARRAY_COLOR] = bytes.call("col").to_color_array()
		if s.has("uv2"):
			a[Mesh.ARRAY_TEX_UV2] = bytes.call("uv2").to_vector2_array()
		a[Mesh.ARRAY_INDEX] = bytes.call("tri").to_int32_array()
		var st := SurfaceTool.new()
		st.create_from_arrays(a)
		st.generate_tangents()
		if not made.has(to):
			made[to] = [ImporterMesh.new(), 0]
		(made[to][0] as ImporterMesh).add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, null, kind)
		made[to][1] += a[Mesh.ARRAY_INDEX].size() / 3
	for to: String in made:
		var im: ImporterMesh = made[to][0]
		if tag.begins_with("car_"):
			im.generate_lods(25.0, 60.0, [])
		print("%s %s: %d triangles, %s" % [tag, to, made[to][1], error_string(ResourceSaver.save(im.get_mesh(), OUT + tag + "_" + to + ".res", ResourceSaver.FLAG_COMPRESS))])
