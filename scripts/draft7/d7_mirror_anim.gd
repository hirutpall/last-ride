class_name D7MirrorAnim
extends RefCounted
## Draft 7 Milestone 5: a left-handed copy of the counter-strike
## ("counter_strike" punches with the right fist), so the fist sparks can
## alternate left and right on the fist that really strikes (D7FistSparks).
## Built by mirroring the clip: the Left and Right bone tracks swap, each
## rotation is mirrored across the body's centre (x, -y, -z, w: the Mixamo
## left and right bones are mirror images) and positions flip sideways (-x).
##
##   D7MirrorAnim.install(rig)   # once (D7FistSparks.watch does it)
##
## If the left counter-strike looks twisted, check the "[D7MirrorAnim]" log
## line; [d7_sparks] mirror = false falls back to right-only punches.

const SOURCE := "counter_strike"
const NAME := "counter_strike_left"


static func install(rig: D4Rig, rebuild := false) -> Animation:
	var lib := D4Animations.library()
	if lib.has_animation(NAME) and not rebuild:
		return lib.get_animation(NAME)
	if not lib.has_animation(SOURCE):
		push_warning("D7MirrorAnim: no '%s' clip to mirror (d7_mirror_anim.gd install)" % SOURCE)
		return null
	var a := mirror(lib.get_animation(SOURCE))
	if lib.has_animation(NAME):
		lib.remove_animation(NAME)
	lib.add_animation(NAME, a)
	print("[D7MirrorAnim] built %s from %s: %.2f s, %d tracks (d7_mirror_anim.gd install)" % [NAME, SOURCE, a.length, a.get_track_count()])
	return a


static func mirror(src: Animation) -> Animation:
	var a := src.duplicate(true) as Animation
	for t in a.get_track_count():
		var path := String(a.track_get_path(t))
		if path.contains("Left"):
			path = path.replace("Left", "Right")
		elif path.contains("Right"):
			path = path.replace("Right", "Left")
		a.track_set_path(t, NodePath(path))
		match a.track_get_type(t):
			Animation.TYPE_ROTATION_3D:
				for k in a.track_get_key_count(t):
					var q: Quaternion = a.track_get_key_value(t, k)
					a.track_set_key_value(t, k, Quaternion(q.x, -q.y, -q.z, q.w))
			Animation.TYPE_POSITION_3D:
				for k in a.track_get_key_count(t):
					var p: Vector3 = a.track_get_key_value(t, k)
					a.track_set_key_value(t, k, Vector3(-p.x, p.y, p.z))
	return a
