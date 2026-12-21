extends SceneTree
## Draft 15: adds (or replaces) only the Mixamo moves named on the command
## line in the shared library, leaving every other move exactly as it is
## (import_mixamo.gd rebuilds them all). Same conversion as import_mixamo.gd:
## body bones only, tracks pointed at "Skeleton3D:<bone>", only the hips
## move, and the hips' sliding taken out (kept as "root_motion" metadata).
##
##   Godot_v4.8-stable_win64_console.exe --headless --path . --script res://scripts/tools/add_mixamo_clips.gd -- l2_power_up l2_spell_punch l2_punch_death


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var cfg := root.get_node("Config")
	var folder: String = cfg.value("d4_animations", "source_folder")
	var out_path: String = cfg.value("d4_animations", "library")
	var lib: AnimationLibrary = load(out_path)
	var keep := {}
	for b: Array in lib.get_meta("bones"):
		keep[String(b[0])] = true
	for move: String in OS.get_cmdline_user_args():
		var scene: Node = load(folder + move + ".fbx").instantiate()
		var players := scene.find_children("*", "AnimationPlayer", true, false)
		if players.is_empty():
			push_warning("add_mixamo_clips: no animation in " + move)
			scene.free()
			continue
		var player: AnimationPlayer = players[0]
		var a := _convert(player.get_animation(player.get_animation_list()[-1]), keep)
		scene.free()
		a.loop_mode = Animation.LOOP_NONE
		if lib.has_animation(move):
			lib.remove_animation(move)
		lib.add_animation(move, a)
		print("%-20s %5.2f s  slide %s  tracks %d" % [move, a.length, a.get_meta("root_motion"), a.get_track_count()])
	var err := ResourceSaver.save(lib, out_path)
	print("saved %d animations to %s (%s)" % [lib.get_animation_list().size(), out_path, error_string(err)])
	quit()


## As import_mixamo.gd _convert.
func _convert(source: Animation, keep: Dictionary) -> Animation:
	var a: Animation = source.duplicate(true)
	for t in range(a.get_track_count() - 1, -1, -1):
		var bone := String(a.track_get_path(t).get_concatenated_subnames())
		if not keep.has(bone) or a.track_get_type(t) == Animation.TYPE_SCALE_3D:
			a.remove_track(t)
			continue
		a.track_set_path(t, NodePath("Skeleton3D:" + bone))
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D and bone != "mixamorig_Hips":
			a.remove_track(t)
	a.set_meta("root_motion", Vector3.ZERO)
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		var n := a.track_get_key_count(t)
		var first: Vector3 = a.track_get_key_value(t, 0)
		var drift: Vector3 = a.track_get_key_value(t, n - 1) - first
		drift.y = 0.0
		for k in n:
			var f := a.track_get_key_time(t, k) / maxf(a.length, 0.001)
			a.track_set_key_value(t, k, a.track_get_key_value(t, k) - drift * f)
		a.set_meta("root_motion", drift.snapped(Vector3.ONE * 0.01))
	return a
