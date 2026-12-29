extends SceneTree
## The buildings upgrade: ../blender_buildings/export/kit37.json (kit37.py) -> assets/models/kit37.res = {piece: ArrayMesh}.
##   Godot --headless --path . --script res://scripts/tools/make_kit37.gd

func _initialize() -> void:
	var from := ProjectSettings.globalize_path("res://").path_join("../blender_buildings/export/kit37.json").simplify_path()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from))
	var all := MeshLibrary.new()
	var n := 0
	for piece: String in d:
		var v: Array = d[piece]["v"]
		var no: Array = d[piece]["n"]
		var co: Array = d[piece]["c"]
		var tri: Array = d[piece]["i"]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var colors := PackedColorArray()
		var index := PackedInt32Array()
		for i in v.size() / 3:
			points.append(Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2]))
			normals.append(Vector3(no[i * 3], no[i * 3 + 1], no[i * 3 + 2]))
			colors.append(Color(co[i * 4], co[i * 4 + 1], co[i * 4 + 2], co[i * 4 + 3]))
		for i in tri.size() / 3:      # (Godot sees the front the other way round)
			for k: int in [0, 2, 1]:
				index.append(int(tri[i * 3 + k]))
		a[Mesh.ARRAY_VERTEX] = points
		a[Mesh.ARRAY_NORMAL] = normals
		a[Mesh.ARRAY_COLOR] = colors
		a[Mesh.ARRAY_INDEX] = index
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		all.create_item(n)
		all.set_item_name(n, piece)
		all.set_item_mesh(n, m)
		n += 1
	print("%d pieces: %s" % [n, error_string(ResourceSaver.save(all, "res://assets/models/kit37.res", ResourceSaver.FLAG_COMPRESS))])
	quit()
