extends SceneTree
## Draft 33: the light figures of the school (scripts/draft33/d33_crowd.gd), like make_gauhati_crowd.gd, with more moves and their own light:
##   assets/models/people/school_<model>[_low].res          the figure; UV2.x = number of the corner; meta "clips": name -> [first row, rows, seconds]
##   assets/models/people/school_<model>[_low]_moves.res    where each corner is; ..._turns.res  how it is turned (its normal)
##   Godot --path . --script res://scripts/tools/make_school_crowd.gd [-- 22 23 ...]        (needs a window)

const PEOPLE := "res://assets/models/people/"
const CLIPS := [["walk", "walk", 12], ["talk", "sc/chat", 12], ["write", "sc/write", 6], ["hear", "sc/hear", 6], ["hand", "sc/hand", 2], ["pray", "sc/pray", 2], ["teach", "sc/teach", 10], ["ride", "seat/sit_ride", 1]]


func _initialize() -> void:
	await process_frame
	await process_frame
	var config: Node = root.get_node("Config")
	var people: GDScript = load("res://scripts/draft27/d27_people.gd")
	var rig_script: GDScript = load("res://scripts/draft4/d4_rig.gd")
	var looks: Array = config.value("d27_people", "school")
	var only := OS.get_cmdline_user_args()
	var done := {}
	for at in looks.size():
		var model: int = looks[at][0]
		if done.has(model) or not only.is_empty() and str(model) not in only:
			continue
		done[model] = true
		var rig: Node3D = rig_script.new()
		rig.setup(0, Color.WHITE)
		root.add_child(rig)
		people.dress(rig, at, "school")
		rig.scale = Vector3.ONE
		var mi: MeshInstance3D = rig.find_child("Person", true, false)
		mi.mesh = load(PEOPLE + "person_%d_low.res" % model)
		load("res://scripts/draft22/d22_doings.gd").give(rig)
		load("res://scripts/draft33/d33_poses.gd").give(rig)
		rig.sit("ride")
		var v_rows: Array = []
		var n_rows: Array = []
		var clips := {}
		var arrays: Array = []
		for c: Array in CLIPS:
			var name_: String = c[1]
			var walk: Array = people.walk_of(rig)
			if name_ == "walk":
				name_ = walk[0]
			var long: float = rig.length_of(name_)
			clips[c[0]] = [v_rows.size(), c[2], long]
			rig.play(name_, 0.0, 0.0)
			for i in 40:                  # (until nothing of the move before is left in it)
				await process_frame
			for k in c[2]:
				rig.anim.seek(long * k / c[2], true)
				for i in 4:
					await process_frame
				var a := mi.bake_mesh_from_current_skeleton_pose().surface_get_arrays(0)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				for i in v.size():
					v[i] = mi.global_transform * v[i]
					n[i] = (mi.global_basis * n[i]).normalized()
				v_rows.append(v)
				n_rows.append(n)
				if c[0] == "talk" and k == 0:
					arrays = a
					arrays[Mesh.ARRAY_VERTEX] = v
					arrays[Mesh.ARRAY_NORMAL] = n
		clips["seat"] = rig.seated_hip_height()
		rig.queue_free()
		arrays[Mesh.ARRAY_TANGENT] = null
		arrays[Mesh.ARRAY_BONES] = null
		arrays[Mesh.ARRAY_WEIGHTS] = null
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		im.generate_lods(25.0, 60.0, [])
		var whole := _size(arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_INDEX])
		for want: Array in [["", 2600], ["_low", 1250]]:
			var best: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for l in im.get_surface_lod_count(0):
				var q := im.get_surface_lod_indices(0, l)
				if (whole.size - _size(arrays[Mesh.ARRAY_VERTEX], q).size).length() > 0.045 or best.size() / 3 <= want[1]:
					break
				best = q
			_save(model, want[0], best, arrays, v_rows, n_rows, clips)
	quit()


func _save(model: int, end: String, best: PackedInt32Array, arrays: Array, v_rows: Array, n_rows: Array, clips: Dictionary) -> void:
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
		v.append(arrays[Mesh.ARRAY_VERTEX][i])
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
	m.set_meta("clips", clips)
	var place := Image.create_empty(order.size(), v_rows.size(), false, Image.FORMAT_RGBAH)
	var turn := Image.create_empty(order.size(), v_rows.size(), false, Image.FORMAT_RGBA8)
	for y in v_rows.size():
		for x in order.size():
			var p: Vector3 = v_rows[y][order[x]]
			var q: Vector3 = n_rows[y][order[x]]
			place.set_pixel(x, y, Color(p.x, p.y, p.z, 1.0))
			turn.set_pixel(x, y, Color(q.x * 0.5 + 0.5, q.y * 0.5 + 0.5, q.z * 0.5 + 0.5, 1.0))
	var file := PEOPLE + "school_%d%s" % [model, end]
	print("OUT %s: %d triangles, %d corners, %d rows, %s %s %s" % [file, index.size() / 3, order.size(), v_rows.size(), error_string(ResourceSaver.save(m, file + ".res", ResourceSaver.FLAG_COMPRESS)),
		error_string(ResourceSaver.save(ImageTexture.create_from_image(place), file + "_moves.res", ResourceSaver.FLAG_COMPRESS)), error_string(ResourceSaver.save(ImageTexture.create_from_image(turn), file + "_turns.res", ResourceSaver.FLAG_COMPRESS))])


static func _size(v: PackedVector3Array, index: PackedInt32Array) -> AABB:
	var b := AABB(v[index[0]], Vector3.ZERO)
	for i in index:
		b = b.expand(v[i])
	return b
