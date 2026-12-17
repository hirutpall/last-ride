extends SceneTree
## Draft 4: turns the Mixamo .fbx files into one AnimationLibrary that every
## Draft 4 body (Fat, Normal, Thin, Player 1) plays. Run it after adding or
## replacing a Mixamo file:
##
##   Godot_v4.8-stable_win64_console.exe --headless --path . --script res://scripts/tools/import_mixamo.gd
##
## For every `<move>.fbx` in [d4_animations] source_folder it:
##  - keeps only the body bones (finger bones are dropped: the fists are boxes);
##  - points every track at "Skeleton3D:<bone>", the D4Rig's skeleton;
##  - takes the sliding out of the hips ("in place"): the game moves bodies
##    itself. How far the move slid is kept as the "root_motion" metadata;
##  - loops the moves listed in `loop`;
##  - keeps the moves in `strikes` on the spot (Player 1 glides in), and
##    finds each one's contact moment (the hand, foot,
##    elbow or knee furthest forward of the hips) and stores it as
##    "hit_time" metadata, unless [d4_animations] hit_time_overrides sets it.
## The skeleton (bone names, parents, rest poses) comes from
## ybot_reference.fbx and is stored in the library's "bones" metadata.

const REFERENCE := "ybot_reference.fbx"
const FINGERS := ["Thumb", "Index", "Middle", "Ring", "Pinky"]
## Bones whose forward reach marks a strike's contact moment.
const EFFECTORS := ["mixamorig_LeftHand", "mixamorig_RightHand", "mixamorig_LeftForeArm",
		"mixamorig_RightForeArm", "mixamorig_LeftFoot", "mixamorig_RightFoot",
		"mixamorig_LeftLeg", "mixamorig_RightLeg"]


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var cfg := root.get_node("Config")
	var folder: String = cfg.value("d4_animations", "source_folder")
	var out_path: String = cfg.value("d4_animations", "library")
	var loops: Array = cfg.value("d4_animations", "loop")
	var strikes: Array = cfg.value("d4_animations", "strikes")
	var overrides: Dictionary = cfg.value("d4_animations", "hit_time_overrides")

	# The skeleton, without fingers.
	var ref: Node = load(folder + REFERENCE).instantiate()
	var sk: Skeleton3D = ref.find_children("*", "Skeleton3D", true, false)[0]
	var bones := []  # [name, parent name, rest Transform3D]
	var keep := {}
	for i in sk.get_bone_count():
		var bone_name := sk.get_bone_name(i)
		if _is_finger(bone_name):
			continue
		var parent := sk.get_bone_parent(i)
		bones.append([bone_name, sk.get_bone_name(parent) if parent >= 0 else "", sk.get_bone_rest(i)])
		keep[bone_name] = true
	ref.free()

	var lib := AnimationLibrary.new()
	lib.set_meta("bones", bones)
	var names := []
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".fbx") or file == REFERENCE:
			continue
		var move := file.get_basename()
		var scene: Node = load(folder + file).instantiate()
		var players := scene.find_children("*", "AnimationPlayer", true, false)
		if players.is_empty():
			push_warning("import_mixamo: no animation in " + file)
			scene.free()
			continue
		var player: AnimationPlayer = players[0]
		var source := player.get_animation(player.get_animation_list()[-1])
		var a := _convert(source, keep)
		if strikes.has(move):
			_hold_hips(a)
		scene.free()
		a.loop_mode = Animation.LOOP_LINEAR if loops.has(move) else Animation.LOOP_NONE
		if strikes.has(move):
			a.set_meta("hit_time", float(overrides[move]) if overrides.has(move) else _hit_time(a, bones))
			a.set_meta("reach", _reach(a, bones, a.get_meta("hit_time")))
		lib.add_animation(move, a)
		names.append(move)
		print("%-20s %5.2f s  %s  slide %s%s" % [move, a.length, "loops" if a.loop_mode else "     ",
				a.get_meta("root_motion"), "  hit at %.2f s, reach %.2f m" % [a.get_meta("hit_time"), a.get_meta("reach")] if a.has_meta("hit_time") else ""])
	var err := ResourceSaver.save(lib, out_path)
	print("saved %d animations to %s (%s)" % [names.size(), out_path, error_string(err)])
	quit()


func _is_finger(bone_name: String) -> bool:
	for f: String in FINGERS:
		if bone_name.contains("Hand" + f):
			return true
	return false


## A copy of `source` with body-bone tracks only, pointed at the D4Rig
## skeleton, and the hips' sliding taken out.
func _convert(source: Animation, keep: Dictionary) -> Animation:
	var a: Animation = source.duplicate(true)
	for t in range(a.get_track_count() - 1, -1, -1):
		var bone := String(a.track_get_path(t).get_concatenated_subnames())
		if not keep.has(bone) or a.track_get_type(t) == Animation.TYPE_SCALE_3D:
			a.remove_track(t)
			continue
		a.track_set_path(t, NodePath("Skeleton3D:" + bone))
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D and bone != "mixamorig_Hips":
			a.remove_track(t)  # only the hips move; other bones keep their rest length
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


## The moment a hand, foot, elbow or knee reaches furthest forward of the
## hips (+Z, the way Mixamo characters face), compared with where it
## started. Measured from the hips, so a move that steps forward doesn't
## fool it. Sampled every 1/60 s. [d4_animations] hit_time_overrides wins.
func _hit_time(a: Animation, bones: Array) -> float:
	var best := -INF
	var best_t := 0.0
	var t := 0.0
	var start := {}
	while t <= a.length:
		var pose := _global_pose(a, bones, t)
		var hips: Vector3 = pose["mixamorig_Hips"].origin
		for e: String in EFFECTORS:
			var ahead: float = pose[e].origin.z - hips.z
			if t == 0.0:
				start[e] = ahead
			var reach: float = ahead - start[e]
			if reach > best:
				best = reach
				best_t = t
		t += 1.0 / 60.0
	return snappedf(best_t, 0.01)


## Every bone's pose in skeleton space at time `t` (forward kinematics).
func _global_pose(a: Animation, bones: Array, t: float) -> Dictionary:
	var tracks := {}
	for i in a.get_track_count():
		tracks[[String(a.track_get_path(i).get_concatenated_subnames()), a.track_get_type(i)]] = i
	var out := {}
	for b: Array in bones:
		var rest: Transform3D = b[2]
		var pos := rest.origin
		var rot := rest.basis.get_rotation_quaternion()
		var pk := [b[0], Animation.TYPE_POSITION_3D]
		var rk := [b[0], Animation.TYPE_ROTATION_3D]
		if tracks.has(pk):
			pos = a.position_track_interpolate(tracks[pk], t)
		if tracks.has(rk):
			rot = a.rotation_track_interpolate(tracks[rk], t)
		var local := Transform3D(Basis(rot), pos)
		out[b[0]] = out[b[1]] * local if b[1] != "" else local
	return out


## Strikes stay on the spot: the hips keep their starting place across the
## ground (they still rise and dip). Player 1's glide does the stepping in,
## so a clip's own step forward would put him inside his target. How far
## the hips stepped forward is kept as "step_in" metadata.
func _hold_hips(a: Animation) -> void:
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		var first: Vector3 = a.track_get_key_value(t, 0)
		var step := 0.0
		for k in a.track_get_key_count(t):
			var v: Vector3 = a.track_get_key_value(t, k)
			step = maxf(step, v.z - first.z)
			a.track_set_key_value(t, k, Vector3(first.x, v.y, first.z))
		a.set_meta("step_in", snappedf(step, 0.01))


## How far ahead of the hips (metres) the furthest hand, foot, elbow or
## knee is at time `t`: where the blow lands. Player 1 stops this far (plus
## a gap for the target's body) from his target.
func _reach(a: Animation, bones: Array, t: float) -> float:
	var pose := _global_pose(a, bones, t)
	var hips: Vector3 = pose["mixamorig_Hips"].origin
	var best := 0.0
	for e: String in EFFECTORS:
		best = maxf(best, pose[e].origin.z - hips.z)
	return snappedf(best, 0.01)
