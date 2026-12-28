extends SceneTree
## Draft 27, step 7: people of the street who sit in the traffic, as still meshes without a
## skeleton, placed for the seats of the auto (front -Z, wheels on y = 0):
##   sitter_drive_<model>.res  hands on the handlebar;  sitter_ride_<model>.res  on the bench
##   jam_scooter.res           a motorbike with its rider, very light, for the traffic jam
##   Godot --path . --script res://scripts/tools/make_riders.gd        (needs a window)
## After make_people_meshes.gd and make_real_models.gd. Used by D27Traffic.sitter, jam_mesh.

const OUT := "res://assets/models/real/"
const WHO := {"drive": [0, 1, 3], "ride": [2, 5, 4]}


func _initialize() -> void:
	await process_frame
	var config: Node = root.get_node("Config")
	var people: GDScript = load("res://scripts/draft27/d27_people.gd")
	var rig_script: GDScript = load("res://scripts/draft4/d4_rig.gd")
	var traffic: GDScript = load("res://scripts/draft27/d27_traffic.gd")      # (by path: the autoloads are not there yet)
	config.override("d27_real", "people", true)
	var looks: Array = config.value("d27_people", "street")
	var first: ArrayMesh
	var bar := Node3D.new()      # where the vehicle would be
	root.add_child(bar)
	for what: String in WHO:
		for model: int in WHO[what]:
			var at := 0
			while looks[at][0] != model:
				at += 1
			var rig: Node3D = rig_script.new()
			rig.setup(0, Color.WHITE)
			root.add_child(rig)
			people.dress(rig, at)
			rig.scale = Vector3.ONE
			var seat := Node3D.new()
			seat.position = Vector3(0, 1.4, -0.5 if what == "drive" else 0.55)
			root.add_child(seat)
			rig.reparent(seat, false)
			rig.sit(what)
			rig.position = Vector3(0, float(config.value("d4_seated", "hip_height")) - rig.seated_hip_height(), 0)
			if what == "drive":      # Draft 30.2: his hands on the bar (D29Bar)
				traffic.call("hold_bar", rig, bar, "auto")
			for i in 20:
				await process_frame
			var mi: MeshInstance3D = rig.find_child("Person", true, false)
			mi.mesh = load("res://assets/models/people/person_%d_low.res" % model)
			await process_frame
			var baked := await _bake(rig, mi)
			var st := SurfaceTool.new()
			st.append_from(baked, 0, mi.global_transform)
			var m := _light(st, 0)
			print("OUT sitter %s %d: %d triangles, %s, %s" % [what, model, m.surface_get_array_index_len(0) / 3, m.get_aabb(), error_string(ResourceSaver.save(m, OUT + "sitter_%s_%d.res" % [what, model], ResourceSaver.FLAG_COMPRESS))])
			if first == null:      # the same one on the seat of the motorbike
				seat.position = Vector3(0, 1.44, 0.18)
				traffic.call("hold_bar", rig, bar, "motorbike")
				for i in 20:
					await process_frame
				var on_bike := SurfaceTool.new()
				on_bike.append_from(await _bake(rig, mi), 0, mi.global_transform)
				first = _light(on_bike, 0)
			seat.queue_free()
	# the motorbike of the jam: the parked one, made light, and its rider
	var bike := SurfaceTool.new()
	bike.append_from(load(OUT + "bike_red_low_bike.res"), 0, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO))
	var both := _light(bike, 300)
	var man := SurfaceTool.new()
	man.append_from(first, 0, Transform3D.IDENTITY)
	var b := _light(man, 450)
	both.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.surface_get_arrays(0))
	print("OUT jam scooter: %d + %d triangles, %s" % [both.surface_get_array_index_len(0) / 3, both.surface_get_array_index_len(1) / 3, error_string(ResourceSaver.save(both, OUT + "jam_scooter.res", ResourceSaver.FLAG_COMPRESS))])
	quit()


## With the modifiers of the skeleton (the hands on the bar): they are only there while it is being updated.
func _bake(rig: Node3D, mi: MeshInstance3D) -> ArrayMesh:
	var got: Array[ArrayMesh] = []
	var sk: Skeleton3D = rig.get("skeleton")
	var take := func() -> void:
		if got.is_empty():
			got.append(mi.bake_mesh_from_current_skeleton_pose())
	sk.skeleton_updated.connect(take)
	while got.is_empty():
		await process_frame
	sk.skeleton_updated.disconnect(take)
	return got[0]


## With lighter versions for far away, or (most > 0) only the lightest that still has `most` triangles.
func _light(st: SurfaceTool, most: int) -> ArrayMesh:
	st.index()
	var a := st.commit_to_arrays()
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 80.0, [])
	if most == 0:
		return im.get_mesh()
	var best: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for l in im.get_surface_lod_count(0):
		if im.get_surface_lod_indices(0, l).size() / 3 < most:
			break
		best = im.get_surface_lod_indices(0, l)
	a[Mesh.ARRAY_INDEX] = best
	a[Mesh.ARRAY_TANGENT] = null
	var small := SurfaceTool.new()
	small.create_from_arrays(a)
	small.optimize_indices_for_cache()
	var out := ArrayMesh.new()
	var arrays := small.commit_to_arrays()
	arrays = _used(arrays)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## Only the corners which are still used.
func _used(a: Array) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in a[Mesh.ARRAY_INDEX]:
		if a[Mesh.ARRAY_COLOR] != null:
			st.set_color(a[Mesh.ARRAY_COLOR][i])
		st.set_uv(a[Mesh.ARRAY_TEX_UV][i])
		st.set_normal(a[Mesh.ARRAY_NORMAL][i])
		st.add_vertex(a[Mesh.ARRAY_VERTEX][i])
	st.index()
	return st.commit_to_arrays()
