class_name D5Reach
extends SkeletonModifier3D
## Runs on a D5Rig's skeleton after the animation (and after D4Pose) and
## bends the body on top of the clip, in this order:
##  - `crouch`: metres to lower the hips; each leg then bends at the knee
##    (towards `knee_hint`) so the feet stay where the clip put them;
##  - `lean`: bone name -> degrees to tip that bone forward (+) or back (-)
##    about the body's left-right axis (e.g. the puller bending over);
##  - `hand_targets`: "Left" / "Right" -> a world position the wrist reaches
##    for, with a two-bone bend of the upper arm and forearm (the elbow bends
##    towards `elbow_hint`). A target out of reach gets the arm pointing
##    straight at it.
## Hints are in the body's own frame (+X = his left, +Y up, +Z his front)
## for his left side, mirrored for the right. Used by D5Drag.

const B := "mixamorig_"

var crouch := 0.0
var lean := {}
var hand_targets := {}
var elbow_hint := Vector3(0.4, -0.4, -0.2)
var knee_hint := Vector3(0.1, 0.0, 1.0)
## Draft 6 (D6Combo): bone name -> degrees to tip that bone sideways (about
## the body's front-back axis; + tips towards his right): the head slips.
var side_lean := {}
## Draft 6: "Left" / "Right" -> 0..1, how far the hand reach is blended in
## over the clip's arm (missing: fully).
var hand_weight := {}


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if crouch > 0.0:
		_crouch(sk)
	for bone: String in side_lean:
		var j := sk.find_bone(B + bone)
		if j >= 0:
			_turn_global(sk, j, Basis(Vector3.BACK, deg_to_rad(float(side_lean[bone]))))
	for bone: String in lean:
		var i := sk.find_bone(B + bone)
		if i >= 0:
			_turn_global(sk, i, Basis(Vector3.RIGHT, deg_to_rad(float(lean[bone]))))
	var to_skel := sk.global_transform.affine_inverse()
	for side: String in hand_targets:
		var target: Variant = hand_targets[side]
		if target != null:
			var w := float(hand_weight.get(side, 1.0))
			if w <= 0.0:
				continue
			var ua := sk.find_bone(B + side + "Arm")
			var fa := sk.find_bone(B + side + "ForeArm")
			var keep := [sk.get_bone_pose_rotation(ua), sk.get_bone_pose_rotation(fa)] if ua >= 0 and fa >= 0 else []
			_reach(sk, side + "Arm", side + "ForeArm", side + "Hand", to_skel * (target as Vector3),
					_side_hint(elbow_hint, side))
			if w < 1.0 and keep.size() == 2:
				# blend: part of the way from the clip's arm to the reach
				sk.set_bone_pose_rotation(ua, (keep[0] as Quaternion).slerp(sk.get_bone_pose_rotation(ua), w))
				sk.set_bone_pose_rotation(fa, (keep[1] as Quaternion).slerp(sk.get_bone_pose_rotation(fa), w))


## Hips down by `crouch`, knees bent so the feet stay planted.
func _crouch(sk: Skeleton3D) -> void:
	var hips := sk.find_bone(B + "Hips")
	if hips < 0:
		return
	var feet := {}
	var flat := {}
	for side in ["Left", "Right"]:
		var f := sk.find_bone(B + side + "Foot")
		if f >= 0:
			feet[side] = sk.get_bone_global_pose(f).origin
			flat[side] = sk.get_bone_global_pose(f).basis
	sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + Vector3.DOWN * crouch)
	for side: String in feet:
		_reach(sk, side + "UpLeg", side + "Leg", side + "Foot", feet[side], _side_hint(knee_hint, side))
		# Keep the foot turned as the clip had it (flat on the ground): the
		# bent knee would otherwise tip the toes into the floor.
		var f := sk.find_bone(B + side + "Foot")
		var parent := sk.get_bone_global_pose(sk.get_bone_parent(f)).basis
		sk.set_bone_pose_rotation(f, (parent.inverse() * (flat[side] as Basis)).get_rotation_quaternion())


func _side_hint(hint: Vector3, side: String) -> Vector3:
	return Vector3(-hint.x, hint.y, hint.z) if side == "Right" else hint


## Rotates bone `i` by `turn` in skeleton space (keeps its children with it).
func _turn_global(sk: Skeleton3D, i: int, turn: Basis) -> void:
	var g := sk.get_bone_global_pose(i).basis
	var p := sk.get_bone_parent(i)
	var parent := sk.get_bone_global_pose(p).basis if p >= 0 else Basis.IDENTITY
	var local := parent.inverse() * (turn * g)
	sk.set_bone_pose_rotation(i, local.get_rotation_quaternion())


## Two-bone reach: `upper` and `middle` bones turned so the `end` bone's
## joint lands on `t` (skeleton space), the middle joint bending towards
## `hint`.
func _reach(sk: Skeleton3D, upper: String, middle: String, end: String, t: Vector3, hint: Vector3) -> void:
	var u := sk.find_bone(B + upper)
	var m := sk.find_bone(B + middle)
	var e := sk.find_bone(B + end)
	if u < 0 or m < 0 or e < 0:
		return
	var a := sk.get_bone_global_pose(u).origin
	var b := sk.get_bone_global_pose(m).origin
	var c := sk.get_bone_global_pose(e).origin
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	var to_t := t - a
	var d := clampf(to_t.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.001)
	var n := to_t.normalized()
	var bend := hint - n * hint.dot(n)
	if bend.length() < 0.001:
		bend = Vector3.DOWN - n * Vector3.DOWN.dot(n)
	bend = bend.normalized()
	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var joint := a + n * (l1 * cos_a) + bend * (l1 * sqrt(1.0 - cos_a * cos_a))
	# Upper bone: from pointing at the old middle joint to the new one.
	_turn_global(sk, u, Basis(_arc((b - a).normalized(), (joint - a).normalized())))
	# Middle bone: from the new joint, point it at the target.
	var j2 := sk.get_bone_global_pose(m).origin
	var c2 := sk.get_bone_global_pose(e).origin
	_turn_global(sk, m, Basis(_arc((c2 - j2).normalized(), (a + n * d - j2).normalized())))


## The shortest turn taking direction `from` to `to`.
func _arc(from: Vector3, to: Vector3) -> Quaternion:
	if from.dot(to) > 0.99999:
		return Quaternion.IDENTITY
	if from.dot(to) < -0.99999:
		var axis := from.cross(Vector3.UP)
		if axis.length() < 0.001:
			axis = from.cross(Vector3.RIGHT)
		return Quaternion(axis.normalized(), PI)
	return Quaternion(from, to)
