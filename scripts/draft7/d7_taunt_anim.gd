class_name D7TauntAnim
extends RefCounted
## Draft 7 Milestone 1: the cigarette taunt animation (GDD "Taunt animation
## build sheet"). Built inside Godot, with no outside animator, from the pose
## sheet in [d7_taunt_anim] on Player 1's own skeleton (the Mixamo bones
## of D4Rig), and added to the shared animation library as
## "taunt_cigarette": 3.0 s, 30 frames a second, not looping, rotation keys
## on the spine, neck, head, arms and legs, plus the hips' height (the drop
## at the stomp). It starts and ends in the combat stance (the first frame
## of "fight_idle"), so D4Rig's 0.15 s blend joins it smoothly.
##
## How a pose is made (_solve):
##  1. Every bone is set to the stance.
##  2. The spine, neck and head turn by the pose's angles, measured from
##     Player 1's point of view (not the bones' own axes), then the legs.
##  3. Each hand is moved to its target (the mouth, a shoulder or the
##     hips, plus an offset) with a two-bone reach: the upper arm and the
##     forearm turn so the wrist lands on the target, the elbow pointing
##     the pose's way.
## Between poses the bones turn smoothly (ease in and out); the stomp pose
## ("snap": true) is reached fast so it lands with weight.
## The "events" (seconds, name) become a method track calling at(name) on
## the D7TauntProps node ("D7Taunt") under the rig's Posture node: the props,
## the sounds and the fight's markers hang on those.
##
##   D7TauntAnim.install(rig)          # once, after rig.setup()
##   rig.play(D7TauntAnim.NAME)
##
## If a pose looks wrong, change its numbers in [d7_taunt_anim]; if the
## animation is missing, check install() is called (log lines "[D7TauntAnim]").

const NAME := "taunt_cigarette"
const FPS := 30.0
const B := "mixamorig_"


## Builds the animation on `rig`'s skeleton and adds it to the shared
## library (replacing an older one when `rebuild`). Returns it.
static func install(rig: D4Rig, rebuild := false) -> Animation:
	var lib := D4Animations.library()
	if lib.has_animation(NAME) and not rebuild:
		return lib.get_animation(NAME)
	var a := build(rig.skeleton)
	if lib.has_animation(NAME):
		lib.remove_animation(NAME)
	lib.add_animation(NAME, a)
	print("[D7TauntAnim] built %s: %.2f s, %d tracks (d7_taunt_anim.gd install; poses in [d7_taunt_anim])" % [NAME, a.length, a.get_track_count()])
	return a


static func _c(key: String) -> Variant:
	return Config.value("d7_taunt_anim", key)


static func build(sk: Skeleton3D) -> Animation:
	var names: Array = _c("pose_names")
	var times: Array = _c("pose_times")
	var base := _stance(sk)
	var saved := _save(sk)
	var keys: Array = []
	for n: String in names:
		keys.append(_solve(sk, base, _c(n)))
	_restore(sk, saved)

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
		var snap: bool = (_c(names[k + 1]) as Dictionary).get("snap", false)
		var e := u * u if snap else smoothstep(0.0, 1.0, u)
		for bi: int in tracks:
			var q: Quaternion = (keys[k].rots[bi] as Quaternion).slerp(keys[k + 1].rots[bi], e)
			anim.rotation_track_insert_key(tracks[bi], time, q)
		anim.position_track_insert_key(hips_track, time, (keys[k].hips as Vector3).lerp(keys[k + 1].hips, e))
	var events := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(events, NodePath("D7Taunt"))
	for ev: Array in _c("events"):
		anim.track_insert_key(events, float(ev[0]), {"method": &"at", "args": [String(ev[1])]})
	return anim


## The combat stance: "fight_idle"'s first frame, per animated bone, and
## its hips position (as stored in the clip).
static func _stance(sk: Skeleton3D) -> Dictionary:
	var fight: Animation = D4Animations.library().get_animation("fight_idle")
	var rots := {}
	var hips := Vector3.ZERO
	for t in fight.get_track_count():
		var bi := sk.find_bone(String(fight.track_get_path(t).get_concatenated_subnames()))
		if bi < 0:
			continue
		match fight.track_get_type(t):
			Animation.TYPE_ROTATION_3D:
				rots[bi] = fight.rotation_track_interpolate(t, 0.0)
			Animation.TYPE_POSITION_3D:
				hips = fight.position_track_interpolate(t, 0.0)
	return {"rots": rots, "hips": hips}


static func _save(sk: Skeleton3D) -> Array:
	var out := []
	for i in sk.get_bone_count():
		out.append([sk.get_bone_pose_position(i), sk.get_bone_pose_rotation(i)])
	return out


static func _restore(sk: Skeleton3D, saved: Array) -> void:
	for i in saved.size():
		sk.set_bone_pose_position(i, saved[i][0])
		sk.set_bone_pose_rotation(i, saved[i][1])


## One pose: {rots: {bone: Quaternion}, hips: Vector3 (clip units)}.
static func _solve(sk: Skeleton3D, base: Dictionary, pose: Dictionary) -> Dictionary:
	var hips := sk.find_bone(B + "Hips")
	var head := sk.find_bone(B + "Head")
	for bi: int in base.rots:
		sk.set_bone_pose_rotation(bi, base.rots[bi])
	var ms := sk.motion_scale
	sk.set_bone_pose_position(hips, (base.hips as Vector3) * ms + (pose.get("hips", Vector3.ZERO) as Vector3))
	var head_stance := sk.get_bone_global_pose(head)

	# The body: spine (shared over three bones), neck and head.
	var spine: Vector3 = pose.get("spine", Vector3.ZERO)
	for b in ["Spine", "Spine1", "Spine2"]:
		_turn(sk, b, _euler(spine / 3.0))
	var look: Vector3 = pose.get("head", Vector3.ZERO)
	_turn(sk, "Neck", _euler(look * 0.4))
	_turn(sk, "Head", _euler(look * 0.6))

	# The legs: lift (thigh forward), spread (outward), knee bend, foot twist.
	for side in ["Right", "Left"]:
		var lr := "r_" if side == "Right" else "l_"
		var out := -1.0 if side == "Right" else 1.0  # outward is his right for the right leg
		var leg: Vector3 = pose.get(lr + "leg", Vector3.ZERO)
		if leg != Vector3.ZERO:
			_turn(sk, side + "UpLeg", Basis(Vector3.RIGHT, deg_to_rad(-leg.x)) * Basis(Vector3.BACK, deg_to_rad(out * leg.y)) * Basis(Vector3.UP, deg_to_rad(out * leg.z)))
		var knee := float(pose.get(lr + "knee", 0.0))
		if knee != 0.0:
			_turn(sk, side + "Leg", Basis(Vector3.RIGHT, deg_to_rad(knee)))
	var twist := float(pose.get("r_foot", 0.0))
	if twist != 0.0:
		_turn(sk, "RightFoot", Basis(Vector3.UP, deg_to_rad(-twist)))

	# The hands.
	for side in ["Right", "Left"]:
		var lr := "r_" if side == "Right" else "l_"
		var hand: Variant = pose.get(lr + "hand", "guard")
		if hand is Array:
			var target := _target(sk, hand[0], hand[1], head_stance)
			var pole: Vector3 = pose.get(lr + "elbow", Vector3.DOWN)
			_reach(sk, side, target, pole)

	var rots := {}
	for bi: int in base.rots:
		rots[bi] = sk.get_bone_pose_rotation(bi)
	return {"rots": rots, "hips": sk.get_bone_pose_position(hips) / ms}


## Angles (degrees, Player 1's view: bend forward, turn left, lean right)
## as a turn in skeleton space (+X his left, +Y up, +Z forward).
static func _euler(deg: Vector3) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(deg.x), deg_to_rad(deg.y), deg_to_rad(deg.z)))


## Turns `bone` by `turn` (skeleton space) about its own joint.
static func _turn(sk: Skeleton3D, bone: String, turn: Basis) -> void:
	var bi := sk.find_bone(B + bone)
	var g := sk.get_bone_global_pose(bi)
	_set_global_basis(sk, bi, turn * g.basis)


static func _set_global_basis(sk: Skeleton3D, bi: int, basis: Basis) -> void:
	var parent := sk.get_bone_parent(bi)
	var pb := sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(bi, (pb.inverse() * basis).orthonormalized().get_rotation_quaternion())


## Where a hand should go: `offset` from `from` (skeleton space).
static func _target(sk: Skeleton3D, from: String, offset: Vector3, head_stance: Transform3D) -> Vector3:
	match from:
		"mouth":
			# The mouth and the offset both turn with the head.
			var h := sk.get_bone_global_pose(sk.find_bone(B + "Head"))
			var mouth: Vector3 = _c("mouth")
			var turned := h.basis * head_stance.basis.inverse()
			return h * mouth + turned * offset
		"r_shoulder":
			return sk.get_bone_global_pose(sk.find_bone(B + "RightArm")).origin + offset
		"l_shoulder":
			return sk.get_bone_global_pose(sk.find_bone(B + "LeftArm")).origin + offset
		"hips":
			return sk.get_bone_global_pose(sk.find_bone(B + "Hips")).origin + offset
	push_warning("D7TauntAnim: unknown hand target '%s' ([d7_taunt_anim])" % from)
	return sk.get_bone_global_pose(sk.find_bone(B + "Hips")).origin + offset


## Two-bone reach: the wrist of `side` goes to `target`, the elbow towards
## `pole` (skeleton space).
static func _reach(sk: Skeleton3D, side: String, target: Vector3, pole: Vector3) -> void:
	var arm := sk.find_bone(B + side + "Arm")
	var fore := sk.find_bone(B + side + "ForeArm")
	var hand := sk.find_bone(B + side + "Hand")
	var s := sk.get_bone_global_pose(arm).origin
	var a := sk.get_bone_rest(fore).origin.length()
	var b := sk.get_bone_rest(hand).origin.length()
	var to := target - s
	var d := clampf(to.length(), 0.05, (a + b) * 0.999)
	var dir := to.normalized()
	var cos_a := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var side_dir := pole - dir * pole.dot(dir)
	if side_dir.length() < 0.001:
		side_dir = Vector3.DOWN - dir * dir.y
	side_dir = side_dir.normalized()
	var elbow := s + dir * a * cos_a + side_dir * a * sqrt(1.0 - cos_a * cos_a)
	_aim(sk, arm, sk.get_bone_global_pose(fore).origin - s, elbow - s)
	var e := sk.get_bone_global_pose(fore).origin
	_aim(sk, fore, sk.get_bone_global_pose(hand).origin - e, s + dir * d - e)


## Turns bone `bi` so its direction `from` points along `to`.
static func _aim(sk: Skeleton3D, bi: int, from: Vector3, to: Vector3) -> void:
	if from.length() < 0.0001 or to.length() < 0.0001:
		return
	var q := Quaternion(from.normalized(), to.normalized())
	_set_global_basis(sk, bi, Basis(q) * sk.get_bone_global_pose(bi).basis)
