extends SceneTree
## Draft 27, step 5: two pictures for the street, photographed in Godot itself:
##   street_signs.png  painted shop signs, 2 x 7 (words: [d27_street] signs in data/draft4.cfg)
##   tree_far.png      the realistic tree from two sides, for trees far away
##   Godot --path . --script res://scripts/tools/make_street_pictures.gd      (needs a window)
## Out: ../blender_real/export. Then: make_real_models.gd -- street_signs tree_far

const TREE := 11.9  # metres across one picture of the tree


func _initialize() -> void:
	var out := ProjectSettings.globalize_path("res://").path_join("../blender_real/export").simplify_path() + "/"
	await process_frame
	var config: Node = root.get_node("Config")
	# --- signs
	var v := _view(Vector2i(1024, 1022))
	var signs: Array = config.value("d27_street", "signs")
	var fonts := []
	for key: String in ["kannada_fonts", "latin_fonts"]:
		var f := SystemFont.new()
		f.font_names = config.value("env_shops", key)
		f.font_weight = 700
		fonts.append(f)
	for i in 14:
		var s: Array = signs[i]
		var cell := ColorRect.new()
		cell.color = s[2]
		cell.position = Vector2(i % 2 * 512, i / 2 * 146)
		cell.size = Vector2(512, 146)
		v.add_child(cell)
		var frame := ReferenceRect.new()
		frame.editor_only = false
		frame.border_color = s[3]
		frame.border_width = 5.0
		frame.position = Vector2(7, 7)
		frame.size = Vector2(498, 132)
		cell.add_child(frame)
		for k in 2:
			var l := Label.new()
			l.text = s[k]
			l.add_theme_font_override("font", fonts[k])
			l.add_theme_color_override("font_color", s[3])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var big := 58 if k == 0 else 38
			while (fonts[k] as Font).get_string_size(s[k], 0, -1, big).x > 460.0:
				big -= 2
			l.add_theme_font_size_override("font_size", big)
			l.position = Vector2(0, 2 if k == 0 else 82)
			l.size = Vector2(512, 86 if k == 0 else 50)
			cell.add_child(l)
	for p: Array in [["Plaster007", 1.5], ["Asphalt031", 1.9]]:  # weather
		var dirt := TextureRect.new()
		var im := Image.load_from_file(out + "../../undone_draft27_real_surfaces/textures_cc0/%s/%s_1K-JPG_Color.jpg" % [p[0], p[0]])
		dirt.texture = ImageTexture.create_from_image(im)
		dirt.size = Vector2(1024, 1022)
		dirt.modulate = Color(p[1], p[1], p[1])
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
		dirt.material = m
		v.add_child(dirt)
	await _shoot(v, out + "street_signs.png")
	# --- the tree from two sides
	v = _view(Vector2i(2048, 1024))
	v.own_world_3d = true
	var real: GDScript = load("res://scripts/draft27/d27_real.gd")
	for i in 2:
		var tree := Node3D.new()
		tree.position.x = i * TREE
		tree.rotation.y = i * PI / 2.0
		v.add_child(tree)
		for p: Array in [["wood", "tree"], ["leaves", "tree_leaves"]]:
			var mi := MeshInstance3D.new()
			mi.mesh = load("res://assets/models/real/tree_%s.res" % p[0])
			var m: StandardMaterial3D = real.look(p[1]).duplicate()
			m.albedo_color = Color.WHITE  # (the tint comes when it is drawn)
			mi.material_override = m
			tree.add_child(mi)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62, 25, 0)
	sun.light_energy = 0.75
	v.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.55
	v.add_child(world)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.keep_aspect = Camera3D.KEEP_HEIGHT
	c.size = TREE
	c.position = Vector3(TREE / 2.0, TREE / 2.0 - 0.1, 30)
	c.far = 60
	v.add_child(c)
	c.make_current()
	await _shoot(v, out + "tree_far.png", true)
	quit()


func _view(size: Vector2i) -> SubViewport:
	var v := SubViewport.new()
	v.size = size
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.msaa_3d = Viewport.MSAA_4X
	root.add_child(v)
	return v


func _shoot(v: SubViewport, to: String, cut := false) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	if cut:
		im.fix_alpha_edges()
	print("OUT ", to.get_file(), " ", im.get_size(), " ", error_string(im.save_png(to)))
	v.queue_free()
