class_name D19Loose
extends SkeletonModifier3D
## Draft 19 parkour: weight. After the animation every limb end hangs on a damped
## spring: it stays behind when the body jumps off, swings on when it stops and
## drops when he lands. Strong springs near the body, soft ones at the hands.
## amount 0 = off (nothing is worked out).

## [bone, the bone at its end, springs per second (radians), how much weight].
const PARTS := [["Spine1", "Spine2", 30.0, 0.35], ["Spine2", "Neck", 27.0, 0.45], ["Neck", "Head", 22.0, 0.7],
		["LeftArm", "LeftForeArm", 21.0, 1.0], ["RightArm", "RightForeArm", 21.0, 1.0], ["LeftForeArm", "LeftHand", 17.0, 1.15], ["RightForeArm", "RightHand", 17.0, 1.15],
		["LeftLeg", "LeftFoot", 32.0, 0.6], ["RightLeg", "RightFoot", 32.0, 0.6]]
const DAMP := 0.52  # 1 = no swinging on
const MOST := 0.6  # radians a limb may be away from the animation

var rig: D4Rig
var amount := 0.0
var look := 0.0  # 0..1: he looks back over his right shoulder
var _x: Array[Vector3] = []
var _v: Array[Vector3] = []
var _ids := []
var _was := Vector3.ZERO
var _speed := Vector3.ZERO
var _push := Vector3.ZERO
var _fresh := true


static func of(r: D4Rig) -> D19Loose:
	var l := r.skeleton.get_node_or_null("Loose") as D19Loose
	if l == null:
		l = D19Loose.new()
		l.name = "Loose"
		l.rig = r
		for p: Array in PARTS:
			l._ids.append([r.skeleton.find_bone(D4Rig.B + p[0]), r.skeleton.find_bone(D4Rig.B + p[1])])
			l._x.append(Vector3.ZERO)
			l._v.append(Vector3.ZERO)
		r.skeleton.add_child(l)
	return l


func start() -> void:
	look = 0.0
	_fresh = true


func _process_modification_with_delta(delta: float) -> void:
	if amount <= 0.0 or delta <= 0.0:
		_fresh = true
		return
	var sk := get_skeleton()
	var frame := sk.global_basis.orthonormalized()
	var here := sk.global_transform * sk.get_bone_global_pose(0).origin
	var dt := minf(delta, 0.05)
	var speed := (here - _was) / delta
	if _fresh or speed.length() > 25.0:
		speed = Vector3.ZERO
		_speed = Vector3.ZERO
		_push = Vector3.ZERO
	var push := ((speed - _speed) / delta).limit_length(45.0)
	_push = _push.lerp(push, 1.0 - exp(-30.0 * delta))
	_speed = speed
	_was = here
	for i in PARTS.size():
		var bone: int = _ids[i][0]
		var pose := sk.get_bone_global_pose(bone)
		var now := frame * (sk.get_bone_global_pose(_ids[i][1]).origin - pose.origin)
		var long := now.length()
		if _fresh:
			_x[i] = now
			_v[i] = Vector3.ZERO
			continue
		var w: float = PARTS[i][2]
		var left := dt
		while left > 0.0:  # small steps, or it shakes at a low frame rate
			var h := minf(left, 0.012)
			left -= h
			_v[i] += ((now - _x[i]) * w * w - _v[i] * 2.0 * DAMP * w - _push * float(PARTS[i][3])) * h
			_x[i] += _v[i] * h
		_x[i] = _x[i].normalized() * long
		var a := now.normalized()
		var b := _x[i].normalized()
		var off := a.angle_to(b)
		if off < 0.002:
			continue
		var axis := a.cross(b)
		if axis.length() < 0.0001:
			continue
		if off > MOST:
			b = a.rotated(axis.normalized(), MOST)
			_x[i] = b * long
			off = MOST
		var turn := Quaternion((frame.inverse() * axis).normalized(), off * amount)
		var parent := sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.get_rotation_quaternion()
		sk.set_bone_pose_rotation(bone, (parent.inverse() * turn * pose.basis.get_rotation_quaternion()).normalized())
	if look > 0.01:
		var y := frame.inverse() * Vector3.UP
		for e: Array in [["Spine2", -0.45], ["Neck", -1.15]]:
			var bone := sk.find_bone(D4Rig.B + e[0])
			var turned := Quaternion(y.normalized(), float(e[1]) * smoothstep(0.0, 1.0, look)) * sk.get_bone_global_pose(bone).basis.get_rotation_quaternion()
			sk.set_bone_pose_rotation(bone, (sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.get_rotation_quaternion().inverse() * turned).normalized())
	_fresh = false
