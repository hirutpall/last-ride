class_name D18Stand
extends RefCounted
## Draft 18: an upright, relaxed standing pose for the cinematics (the old
## "idle" clip is hunched). Made from the walk: the pose half-way between two
## opposite steps is a straight, even stance; the chest breathes a little.
##
##   D18Stand.play(rig)

const CLIP := "d18_stand"


static func play(rig: D4Rig) -> void:
	if not rig.anim.has_animation(CLIP):
		_make(rig)
	rig.play(CLIP)


static func _make(rig: D4Rig) -> void:
	var walk := rig.anim.get_animation("walk")
	var out := Animation.new()
	out.length = 3.0
	out.loop_mode = Animation.LOOP_LINEAR
	for t in walk.get_track_count():
		var kind := walk.track_get_type(t)
		if kind != Animation.TYPE_ROTATION_3D and kind != Animation.TYPE_POSITION_3D:
			continue
		var n := out.add_track(kind)
		out.track_set_path(n, walk.track_get_path(t))
		var half := walk.length / 2.0
		if kind == Animation.TYPE_POSITION_3D:
			out.position_track_insert_key(n, 0.0, walk.position_track_interpolate(t, 0.0).lerp(walk.position_track_interpolate(t, half), 0.5))
			continue
		var q := walk.rotation_track_interpolate(t, 0.0).slerp(walk.rotation_track_interpolate(t, half), 0.5)
		var bone := walk.track_get_path(t).get_concatenated_subnames()
		var sk := rig.find_children("*", "Skeleton3D", true, false)
		if not sk.is_empty() and (bone.to_lower().contains("leg") or bone.to_lower().contains("foot")):
			var b := (sk[0] as Skeleton3D).find_bone(bone)
			if b >= 0:  # straighter legs, feet under him
				q = q.slerp((sk[0] as Skeleton3D).get_bone_rest(b).basis.get_rotation_quaternion(), 0.8)
		out.rotation_track_insert_key(n, 0.0, q)
		if str(walk.track_get_path(t)).to_lower().contains("chest"):
			out.rotation_track_insert_key(n, 1.5, q * Quaternion(Vector3.RIGHT, deg_to_rad(-2.0)))
			out.rotation_track_insert_key(n, 3.0, q)
	var lib := rig.anim.get_animation_library("")
	if lib.is_local_to_scene() or not lib.has_animation(CLIP):
		lib.add_animation(CLIP, out)
