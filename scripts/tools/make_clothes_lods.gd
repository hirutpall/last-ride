extends SceneTree
## Draft 20: the fine clothes once more with lighter versions inside, which Godot shows by
## itself when a man is small on the screen. Near they are the same meshes.
##   Godot --headless --path . --script res://scripts/tools/make_clothes_lods.gd
## In: assets/models/<name>.res   Out: assets/models/<name>_lod.res (D19Clothes._model)

func _initialize() -> void:
	for k: String in ["suit", "shirt", "tucked", "kurta", "shorts"]:
		var from: ArrayMesh = load("res://assets/models/%s.res" % k)
		var im := ImporterMesh.from_mesh(from)
		im.generate_lods(25.0, 60.0, [])
		var to := im.get_mesh()
		to.resource_name = from.resource_name
		to.custom_aabb = from.custom_aabb
		for i in from.get_surface_count():
			var list := []
			for l in im.get_surface_lod_count(i):
				list.append(im.get_surface_lod_indices(i, l).size() / 3)
			print("%s %s: %d triangles, lighter: %s, same names %s, folds %d of %d" % [k, from.surface_get_name(i), from.surface_get_array_index_len(i) / 3, list, to.surface_get_name(i) == from.surface_get_name(i), to.get_blend_shape_count(), from.get_blend_shape_count()])
		ResourceSaver.save(to, "res://assets/models/%s_lod.res" % k, ResourceSaver.FLAG_COMPRESS)
	quit()
