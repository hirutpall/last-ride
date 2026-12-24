class_name D26Look
extends SkeletonModifier3D
## Draft 26: he stands up straight and looks at somebody (on top of his clip, which lets
## his head hang). Used while the shopkeeper of stop 1 greets him (D26Vastra.change)
## and the flower seller of stop 2 speaks to him (D26Mallige.sell);
## [d26_vastra] look_*. Eases in and out by itself.
##   var l := D26Look.at(rig, keeper); ...; l.done()

var _who: Node3D  # a D4Rig (his face) or any place (the flower seller's head)
var _on := true
var _w := 0.0


static func at(rig: D4Rig, who: Node3D) -> D26Look:
	var l := D26Look.new()
	l.name = "Look"
	l._who = who
	rig.skeleton.add_child(l)
	D22Reload.before_clothes(l)
	return l


static func head(rig: D4Rig) -> Vector3:
	return (rig.skeleton.global_transform * rig.skeleton.get_bone_global_pose(rig.skeleton.find_bone(D4Rig.B + "Head"))).origin + Vector3.UP * 0.08


func done() -> void:
	_on = false


func _process(delta: float) -> void:
	_w = move_toward(_w, 1.0 if _on else 0.0, delta / float(Config.value("d26_vastra", "look_time")))
	if not _on and _w <= 0.0:
		queue_free()


func _process_modification() -> void:
	var s := get_skeleton()
	if s == null or not is_instance_valid(_who):
		return
	var w := smoothstep(0.0, 1.0, _w)
	# The back and the neck upright: each part turned from where it points to where it should.
	var chain := ["Spine", "Spine1", "Spine2", "Neck"]
	var up := (s.global_basis.inverse() * Vector3.UP).normalized()
	for i in chain.size():
		var b := s.find_bone(D4Rig.B + chain[i])
		var next := s.find_bone(D4Rig.B + (chain[i + 1] if i < 3 else "Head"))
		var way := (s.get_bone_global_pose(next).origin - s.get_bone_global_pose(b).origin).normalized()
		_turn(s, b, way, up, w * float(Config.value("d26_vastra", "look_straight")))
	# The head: his face (+ z of the rest pose) towards the other one's face.
	var h := s.find_bone(D4Rig.B + "Head")
	var pose := s.get_bone_global_pose(h)
	var turned := pose.basis.orthonormalized() * s.get_bone_global_rest(h).basis.orthonormalized().inverse()
	var to := (s.global_transform.affine_inverse() * (head(_who as D4Rig) if _who is D4Rig else _who.global_position) - pose.origin - up * 0.08).normalized()
	var side := up.cross(to).normalized()
	var want := Basis(side, to.cross(side), to)
	var q := turned.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), w)
	pose.basis = Basis(q) * s.get_bone_global_rest(h).basis
	s.set_bone_global_pose(h, pose)


func _turn(s: Skeleton3D, b: int, from: Vector3, to: Vector3, w: float) -> void:
	var pose := s.get_bone_global_pose(b)
	pose.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(from, to), w)) * pose.basis
	s.set_bone_global_pose(b, pose)
