class_name D15FinisherAnim
extends RefCounted
## Draft 15: the Level 2 finisher clips, built inside Godot from pose sheets
## in data/draft4.cfg with the Draft 7 taunt's solver (D7TauntAnim._solve:
## spine, head, legs, knees, hips, and two-bone hand reaches). Each section
## [<clip>_anim] has pose_names, pose_times and one pose per name (offsets
## from the combat stance, same keys as [d7_taunt_anim]). The clips go into
## the shared animation library, so Player 1 and any driver can play them.
##
##   D15FinisherAnim.install(rig)     # once, after rig.setup()
##
## If a pose looks wrong, change its numbers and run the preview
## (scenes/test/finisher_preview.tscn, F6) or the game again.

const CLIPS := ["fin_power_punch", "fin_break_hands", "fin_break_hands_victim", "fin_throw"]
const FPS := 30.0
const B := "mixamorig_"


static func install(rig: D4Rig, rebuild := false) -> void:
	var lib := D4Animations.library()
	for clip: String in CLIPS:
		var section := clip + "_anim"
		if not Config.has_value(section, "pose_names"):
			continue
		if lib.has_animation(clip) and not rebuild:
			continue
		var a := build(rig.skeleton, section)
		if lib.has_animation(clip):
			lib.remove_animation(clip)
		lib.add_animation(clip, a)
		print("[D15FinisherAnim] built %s: %.2f s (d15_finisher_anim.gd install; poses in [%s])" % [clip, a.length, section])


static func build(sk: Skeleton3D, section: String) -> Animation:
	var names: Array = Config.value(section, "pose_names")
	var times: Array = Config.value(section, "pose_times")
	var poses: Array = []
	for n: String in names:
		poses.append(Config.value(section, n))
	var base := D7TauntAnim._stance(sk)
	var saved := D7TauntAnim._save(sk)
	var keys: Array = []
	for p: Dictionary in poses:
		keys.append(D7TauntAnim._solve(sk, base, p))
	D7TauntAnim._restore(sk, saved)

	var anim := Animation.new()
	var length := float(times[-1])
	anim.length = length
	anim.loop_mode = Animation.LOOP_NONE
	var tracks := {}
	for bi: int in base.rots:
		var t := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(t, NodePath("Skeleton3D:" + sk.get_bone_name(bi)))
		tracks[bi] = t
	var hips_track := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(hips_track, NodePath("Skeleton3D:" + B + "Hips"))
	var frames := int(round(length * FPS))
	for f in frames + 1:
		var time := minf(f / FPS, length)
		var k := 0
		while k < times.size() - 2 and time > float(times[k + 1]):
			k += 1
		var span := float(times[k + 1]) - float(times[k])
		var u := clampf((time - float(times[k])) / span, 0.0, 1.0) if span > 0.0 else 1.0
		var snap: bool = (poses[k + 1] as Dictionary).get("snap", false)
		var e := u * u if snap else smoothstep(0.0, 1.0, u)
		for bi: int in tracks:
			var q: Quaternion = (keys[k].rots[bi] as Quaternion).slerp(keys[k + 1].rots[bi], e)
			anim.rotation_track_insert_key(tracks[bi], time, q)
		anim.position_track_insert_key(hips_track, time, (keys[k].hips as Vector3).lerp(keys[k + 1].hips, e))
	return anim
