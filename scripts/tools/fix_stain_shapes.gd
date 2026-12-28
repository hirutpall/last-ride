extends SceneTree
## Draft 33: the blood and dust of Player 1's clothes ("_joints_blood_0" ..) had their bends (elbow, knee) kept as whole places but
## were marked as if they were distances (blend_shape_mode 1): every bent arm threw the stain through the air above him, a red wave
## at the top of the screen in fights. The same meshes again, marked right (as the suit itself):
##   godot --headless --path . --script res://scripts/tools/fix_stain_shapes.gd

func _initialize() -> void:
	for f in DirAccess.get_files_at("res://assets/models"):
		if not (f.contains("_joints_blood_") or f.contains("_joints_dust_")) or not f.ends_with(".res"):
			continue
		var from: ArrayMesh = load("res://assets/models/" + f)
		if from.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED:
			print("%s: right already" % f)
			continue
		var out := ArrayMesh.new()
		out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
		for i in from.get_blend_shape_count():
			out.add_blend_shape(from.get_blend_shape_name(i))
		for s in from.get_surface_count():
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, from.surface_get_arrays(s), from.surface_get_blend_shape_arrays(s), {},
					Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			out.surface_set_name(s, from.surface_get_name(s))
		for m in from.get_meta_list():
			out.set_meta(m, from.get_meta(m))
		out.custom_aabb = from.custom_aabb
		print("%s: %s" % [f, error_string(ResourceSaver.save(out, "res://assets/models/" + f, ResourceSaver.FLAG_COMPRESS))])
	quit()
