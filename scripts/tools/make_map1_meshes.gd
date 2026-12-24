extends SceneTree
## Draft 26: the stops of the first map made in Blender (C:/game DeV/LAST RIDE/blender_map1,
## export1.py [low], export2.py [low], export3.py, export4.py [low], export5.py [low]), turned into Godot meshes and light pictures.
##   Godot --headless --path . --script res://scripts/tools/make_map1_meshes.gd [-- mallige mallige_low]
## In: ../blender_map1/export/vastra[_low].json + .bin + _inside.png + _outside.png
## Out: assets/models/map1/vastra[_low]_<part>.res, assets/textures/map1/vastra[_low]_inside/_outside.res

const OUT := "res://assets/models/map1/"
const PICS := "res://assets/textures/map1/"


func _initialize() -> void:
	var from := ProjectSettings.globalize_path("res://").path_join("../blender_map1/export").simplify_path() + "/"
	for tag: String in ["vastra", "vastra_low", "mallige", "mallige_low", "cheers", "cheers_low", "raju", "raju_low", "toilet", "toilet_low"] if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args():
		for p: String in ["_inside", "_outside"]:
			var im := Image.load_from_file(from + tag + p + ".png")
			im.convert(Image.FORMAT_RGB8)
			im.generate_mipmaps()
			var t := PortableCompressedTexture2D.new()
			t.keep_compressed_buffer = true  # (else nothing is saved)
			t.create_from_image(im, PortableCompressedTexture2D.COMPRESSION_MODE_BASIS_UNIVERSAL)
			print("%s%s %s: %s" % [tag, p, im.get_size(), error_string(ResourceSaver.save(t, PICS + tag + p + ".res"))])
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + tag + ".json"))
		var raw := FileAccess.get_file_as_bytes(from + tag + ".bin")
		var all := 0
		for part: String in d.parts:
			var m := ArrayMesh.new()
			for s: Dictionary in d.parts[part]:
				var bytes := func(k: String) -> PackedByteArray: return raw.slice(int(s[k][0]), int(s[k][0]) + int(s[k][1]))
				var a := []
				a.resize(Mesh.ARRAY_MAX)
				a[Mesh.ARRAY_VERTEX] = bytes.call("pos").to_vector3_array()
				a[Mesh.ARRAY_NORMAL] = bytes.call("nor").to_vector3_array()
				a[Mesh.ARRAY_TEX_UV] = bytes.call("uv").to_vector2_array()
				a[Mesh.ARRAY_COLOR] = bytes.call("col").to_color_array()
				a[Mesh.ARRAY_INDEX] = bytes.call("tri").to_int32_array()
				all += a[Mesh.ARRAY_INDEX].size() / 3
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				m.surface_set_name(m.get_surface_count() - 1, s.kind)
			var e := ResourceSaver.save(m, OUT + tag + "_" + part + ".res", ResourceSaver.FLAG_COMPRESS)
			if e != OK:
				push_error(part + ": " + error_string(e))
		print("%s: %d triangles (vastra: one curtain; the shop has three. mallige, cheers: with what he buys)" % [tag, all])
	quit()
