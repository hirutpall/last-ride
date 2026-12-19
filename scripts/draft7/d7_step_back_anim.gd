class_name D7StepBackAnim
extends RefCounted
## Draft 7 designer change: the fighters' guarded footwork, built in code like
## the cigarette taunt (D7TauntAnim's pose solver) and added to the shared
## animation library as two short loops, both with the fists up in guard
## (the fight stance) and the chin down:
##  - "step_back_guard" ([d7_step_back]): moving backwards facing Player 1
##    (going back to his ring, retreating): the rear (right) foot reaches
##    back, then the front foot slides back after it.
##  - "step_in_guard" ([d7_step_in]): walking towards Player 1: the front
##    (left) foot reaches forward, then the rear foot slides up after it.
## D4Driver._animate plays them instead of the Mixamo "step_back" and "walk";
## their speed follows how fast he moves (metres_per_loop).
##
##   D7StepBackAnim.install(rig)   # once (D7Taunt.setup does it)
##
## If a pose looks wrong, change its numbers in the cfg section; if a clip is
## missing, look for the "[D7StepBackAnim]" log lines.

const NAME := "step_back_guard"
const IN_NAME := "step_in_guard"
const FPS := 30.0


## Builds both loops on `rig`'s skeleton and adds them to the shared library
## (replacing older ones when `rebuild`). Returns the step back.
static func install(rig: D4Rig, rebuild := false) -> Animation:
	_install_one(rig, IN_NAME, "d7_step_in", rebuild)
	return _install_one(rig, NAME, "d7_step_back", rebuild)


static func _install_one(rig: D4Rig, clip: String, section: String, rebuild: bool) -> Animation:
	var lib := D4Animations.library()
	if lib.has_animation(clip) and not rebuild:
		return lib.get_animation(clip)
	var a := build(rig.skeleton, section)
	if lib.has_animation(clip):
		lib.remove_animation(clip)
	lib.add_animation(clip, a)
	print("[D7StepBackAnim] built %s: %.2f s loop, %d tracks (d7_step_back_anim.gd install; poses in [%s])" % [clip, a.length, a.get_track_count(), section])
	return a


static func build(sk: Skeleton3D, section := "d7_step_back") -> Animation:
	var names: Array = Config.value(section, "pose_names")
	var times: Array = Config.value(section, "pose_times")
	var base := D7TauntAnim._stance(sk)
	var saved := D7TauntAnim._save(sk)
	var keys: Array = []
	for n: String in names:
		keys.append(D7TauntAnim._solve(sk, base, Config.value(section, n)))
	D7TauntAnim._restore(sk, saved)

	var anim := Animation.new()
	var length := float(times[-1])
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR
	var tracks := {}
	for bi: int in base.rots:
		var t := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(t, NodePath("Skeleton3D:" + sk.get_bone_name(bi)))
		tracks[bi] = t
	var hips_track := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(hips_track, NodePath("Skeleton3D:" + D7TauntAnim.B + "Hips"))
	var frames := int(round(length * FPS))
	for f in frames + 1:
		var time := minf(f / FPS, length)
		var k := 0
		while k < times.size() - 2 and time > float(times[k + 1]):
			k += 1
		var span := float(times[k + 1]) - float(times[k])
		var u := clampf((time - float(times[k])) / span, 0.0, 1.0) if span > 0.0 else 1.0
		var e := smoothstep(0.0, 1.0, u)
		for bi: int in tracks:
			anim.rotation_track_insert_key(tracks[bi], time, (keys[k].rots[bi] as Quaternion).slerp(keys[k + 1].rots[bi], e))
		anim.position_track_insert_key(hips_track, time, (keys[k].hips as Vector3).lerp(keys[k + 1].hips, e))
	return anim
