class_name D27Trees
extends RefCounted
## Draft 27, step 5: the photo tree everywhere in the street and round the fight yard
## ([d27_real] trees, numbers in [d27_street]; false = the round green trees).
## Near: the real model (HIGH: full, then the light one). Far: one picture that turns to the
## camera; all far trees together are one drawing (shaders/d27_far_tree.gdshader).
##   trees.add(d, side, small)      # RoadBuilder._big_tree, _add_tree
##   trees.flush(road)              # once, at the end of RoadBuilder._ready

var _all := []  # [Transform3D, colour number]


static func on() -> bool:
	return D27Real.on("trees") and ResourceLoader.exists(D27Real.PICS + "tree_far.res")


static func _pair(key: String) -> float:
	return float((Config.value("d27_street", key) as Array)[0 if D19Detail.low() else 1])


func add(d: float, side: float, small := false) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = hash(Vector2(snappedf(d, 0.01), snappedf(side, 0.01)))
	var span: Array = Config.value("d27_street", "tree_small" if small else "tree_size")
	var big := own.randf_range(span[0], span[1])
	var turn := Basis(Vector3.UP, own.randf() * TAU).scaled(Vector3(big, big * own.randf_range(0.9, 1.1), big))
	_all.append([Transform3D(turn, Track.point(d, side, -0.02)), own.randi() % (Config.value("d27_street", "leaf_tints") as Array).size()])


func flush(road: Node3D) -> void:
	if _all.is_empty():
		return
	var holder := Node3D.new()
	holder.name = "Trees"
	holder.add_to_group("d27_kit")  # (D19Look._thin leaves their distances alone)
	road.add_child(holder)
	var tints: Array = Config.value("d27_street", "leaf_tints")
	var near := _pair("tree_near")
	var far := _pair("tree_far")
	var leaves := []
	for t: Color in tints:
		var m := D27Real.look("tree_leaves").duplicate() as StandardMaterial3D
		m.albedo_color = Color(m.albedo_color.r * t.r, m.albedo_color.g * t.g, m.albedo_color.b * t.b)
		leaves.append(m)
	var middle := Vector3(0, 4.3, 0)
	var box := AABB(middle - Vector3(6, 4.4, 6), Vector3(12, 8.8, 12))  # (the same for wood and leaves: they change together)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.center_offset = Vector3(0, 0.5 - 0.1 / 11.9, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = _all.size()
	var base: Color = D27Real.v("leaf_tint")
	for i in _all.size():
		var at: Transform3D = _all[i][0]
		var t: Color = tints[_all[i][1]]
		mm.set_instance_transform(i, at)
		mm.set_instance_color(i, Color(t.r * base.r, t.g * base.g, t.b * base.b).srgb_to_linear())
		for step: Array in [["tree", 0.0, near], ["tree_low", near, far]]:
			if step[2] <= step[1]:
				continue
			for p: String in ["wood", "leaves"]:
				var mi := MeshInstance3D.new()
				mi.mesh = load(D27Real.PARTS + "%s_%s.res" % [step[0], p])
				mi.material_override = D27Real.look("tree" if step[0] == "tree" else "parked_tree") if p == "wood" else leaves[_all[i][1]]
				mi.transform = at
				mi.custom_aabb = box
				mi.visibility_range_begin = step[1]
				mi.visibility_range_end = step[2]
				if step[0] == "tree_low" and near > 0.0:
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				holder.add_child(mi)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d27_far_tree.gdshader")
	m.set_shader_parameter("picture", D27Real.picture("tree_far"))
	m.set_shader_parameter("from", far)
	m.set_shader_parameter("middle", middle)
	m.set_shader_parameter("light", Config.value("d27_street", "far_light"))
	var all := MultiMeshInstance3D.new()
	all.name = "FarTrees"
	all.multimesh = mm
	all.material_override = m
	all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	all.extra_cull_margin = 14.0
	holder.add_child(all)
	_all.clear()
