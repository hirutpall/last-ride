class_name D19Grip
extends SkeletonModifier3D
## Draft 19 parkour: puts the hands exactly on a ledge, a wall or a box, after
## the animation. `holds` = [left place, right place, left weight, right
## weight], places in the frame of the rig's parent; [] = hands free.

const B := D4Rig.B

var rig: D4Rig
var holds := []
var _w := [0.0, 0.0]
var _at := [Vector3.ZERO, Vector3.ZERO]


static func of(r: D4Rig) -> D19Grip:
	var g := r.skeleton.get_node_or_null("Grip") as D19Grip
	if g == null:
		g = D19Grip.new()
		g.name = "Grip"
		g.rig = r
		r.skeleton.add_child(g)
	return g


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	for i in 2:
		var want := 0.0
		if not holds.is_empty() and holds[i] != null:
			want = float(holds[i + 2])
			_at[i] = holds[i]
		_w[i] = move_toward(_w[i], want, delta * 12.0)
		if _w[i] > 0.01:
			_put(sk, i, sk.to_local((rig.get_parent() as Node3D).to_global(_at[i])))


func _put(sk: Skeleton3D, i: int, target: Vector3) -> void:
	var s: String = ["Left", "Right"][i]
	var arm := sk.find_bone(B + s + "Arm")
	var fore := sk.find_bone(B + s + "ForeArm")
	var hand := sk.find_bone(B + s + "Hand")
	var from := sk.get_bone_global_pose(arm).origin
	var a := sk.get_bone_rest(fore).origin.length()
	var b := sk.get_bone_rest(hand).origin.length()
	var way := from.direction_to(target)
	var d := clampf(from.distance_to(target), absf(a - b) + 0.02, a + b - 0.01)
	var elbow_now := sk.get_bone_global_pose(fore).origin
	var out := (elbow_now - from).slide(way)
	out = out.normalized() if out.length() > 0.01 else Vector3(1.0 if i == 0 else -1.0, -0.3, 0).slide(way).normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	_aim(sk, arm, fore, from + way * along + out * sqrt(maxf(a * a - along * along, 0.0)), _w[i])
	_aim(sk, fore, hand, from + way * d, _w[i])


func _aim(sk: Skeleton3D, bone: int, child: int, to: Vector3, w: float) -> void:
	var here := sk.get_bone_global_pose(bone)
	var turned := Quaternion(here.origin.direction_to(sk.get_bone_global_pose(child).origin), here.origin.direction_to(to)) * here.basis.get_rotation_quaternion()
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp((parent.inverse() * turned).normalized(), w))
