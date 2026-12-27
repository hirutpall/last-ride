extends SceneTree
## Draft 29.1: the people one sees further away in Gauhati (scripts/draft29/d29_crowd.gd), and the black autos:
##   assets/models/people/crowd_<model>.res        one still figure of about a thousand triangles; UV2.x = number of the corner
##   assets/models/people/crowd_<model>_moves.res  where each corner is: one column a corner, rows = STEPS pictures of a walk, one standing, STEPS of a talk
##   assets/textures/gauhati/auto_black.res        the picture of the auto, its green turned to black
##   Godot --path . --script res://scripts/tools/make_gauhati_crowd.gd        (needs a window)

const PEOPLE := "res://assets/models/people/"
const STEPS := 12


func _initialize() -> void:
	await process_frame
	await process_frame
	if not "people" in OS.get_cmdline_user_args():
		_auto()
	var config: Node = root.get_node("Config")
	var people: GDScript = load("res://scripts/draft27/d27_people.gd")
	var rig_script: GDScript = load("res://scripts/draft4/d4_rig.gd")
	var looks: Array = config.value("d27_people", "street")
	for model in 8:
		var at := 0
		while looks[at][0] != model:
			at += 1
		var rig: Node3D = rig_script.new()
		rig.setup(0, Color.WHITE)
		root.add_child(rig)
		people.dress(rig, at)
		rig.scale = Vector3.ONE
		var mi: MeshInstance3D = rig.find_child("Person", true, false)
		mi.mesh = load(PEOPLE + "person_%d_low.res" % model)
		var rows: Array = []
		var arrays: Array = []
		var long: float = rig.length_of("walk")
		load("res://scripts/draft22/d22_doings.gd").give(rig)
		var talk: float = rig.length_of("do/talk")
		rig.play("walk", 0.0, 0.0)
		for k in STEPS * 2 + 1:
			if k >= STEPS:      # (upright, his eyes on the other; one standing: he listens)
				if k == STEPS:
					rig.play("do/talk", 0.0, 0.0)
				rig.anim.seek(talk * 0.92 if k == STEPS else talk * (k - STEPS - 1) / STEPS, true)
			else:
				rig.anim.seek(long * k / STEPS, true)
			for i in 4:
				await process_frame
			var baked := mi.bake_mesh_from_current_skeleton_pose()
			var a := baked.surface_get_arrays(0)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in v.size():
				v[i] = mi.global_transform * v[i]
			rows.append(v)
			if k == STEPS:
				a[Mesh.ARRAY_VERTEX] = v
				arrays = a
		rig.queue_free()
		arrays[Mesh.ARRAY_TANGENT] = null
		arrays[Mesh.ARRAY_BONES] = null
		arrays[Mesh.ARRAY_WEIGHTS] = null
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		im.generate_lods(25.0, 60.0, [])
		var best: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var whole := _size(arrays[Mesh.ARRAY_VERTEX], best)
		var said := ""
		for l in im.get_surface_lod_count(0):
			var q := im.get_surface_lod_indices(0, l)
			var lost := (whole.size - _size(arrays[Mesh.ARRAY_VERTEX], q).size).length()
			said += " %d (%.3f)" % [q.size() / 3, lost]
			if lost > 0.045:      # (feet or head are gone)
				break
			best = q
		print("OUT  lods", said)
		# Only the corners that are left.
		var new := {}
		var order := PackedInt32Array()
		var index := PackedInt32Array()
		for i in best:
			if not new.has(i):
				new[i] = order.size()
				order.append(i)
			index.append(new[i])
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var c := PackedColorArray()
		for i in order:
			v.append(rows[STEPS][i])
			n.append(arrays[Mesh.ARRAY_NORMAL][i])
			uv.append(arrays[Mesh.ARRAY_TEX_UV][i])
			uv2.append(Vector2(uv2.size(), 0))
			c.append(arrays[Mesh.ARRAY_COLOR][i])
		out[Mesh.ARRAY_VERTEX] = v
		out[Mesh.ARRAY_NORMAL] = n
		out[Mesh.ARRAY_TEX_UV] = uv
		out[Mesh.ARRAY_TEX_UV2] = uv2
		out[Mesh.ARRAY_COLOR] = c
		out[Mesh.ARRAY_INDEX] = index
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		m.set_meta("cycle", long)
		m.set_meta("talk", talk)
		var pic := Image.create_empty(order.size(), STEPS * 2 + 1, false, Image.FORMAT_RGBAF)
		for y in STEPS * 2 + 1:
			for x in order.size():
				var p: Vector3 = rows[y][order[x]]
				pic.set_pixel(x, y, Color(p.x, p.y, p.z, 1.0))
		print("OUT crowd %d: %d triangles, %d corners, walk %.2f s, %s, %s %s" % [model, index.size() / 3, order.size(), long, m.get_aabb(), error_string(ResourceSaver.save(m, PEOPLE + "crowd_%d.res" % model, ResourceSaver.FLAG_COMPRESS)), error_string(ResourceSaver.save(ImageTexture.create_from_image(pic), PEOPLE + "crowd_%d_moves.res" % model, ResourceSaver.FLAG_COMPRESS))])
	quit()


static func _size(v: PackedVector3Array, index: PackedInt32Array) -> AABB:
	var b := AABB(v[index[0]], Vector3.ZERO)
	for i in index:
		b = b.expand(v[i])
	return b


func _auto() -> void:
	var real: GDScript = load("res://scripts/draft27/d27_real.gd")
	var im: Image = (real.picture("traffic_auto_color") as Texture2D).get_image()
	if im.is_compressed():
		im.decompress()
	im.clear_mipmaps()
	im.convert(Image.FORMAT_RGB8)
	var many := 0
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			var k := smoothstep(0.18, 0.22, c.h) * (1.0 - smoothstep(0.5, 0.55, c.h)) * smoothstep(0.05, 0.1, c.s)
			if k > 0.0:
				many += 1
				var g := c.get_luminance() * 0.34 + 0.012
				im.set_pixel(x, y, c.lerp(Color(g, g, g * 1.04), k))
	if OS.get_cmdline_user_args().size() > 0:
		im.save_png(OS.get_cmdline_user_args()[0].path_join("auto_black.png"))
	im.generate_mipmaps()
	var t := PortableCompressedTexture2D.new()
	t.keep_compressed_buffer = true
	t.create_from_image(im, PortableCompressedTexture2D.COMPRESSION_MODE_BASIS_UNIVERSAL)
	print("OUT auto %s, %d%% changed, %s" % [im.get_size(), 100 * many / (im.get_width() * im.get_height()), error_string(ResourceSaver.save(t, "res://assets/textures/gauhati/auto_black.res"))])
