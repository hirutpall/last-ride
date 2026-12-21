class_name D7Spring
extends SkeletonModifier3D
## Draft 7 Milestone 6: the springy hit offset on one character's skeleton
## (D7BodyReact adds it, last, so it bends the final pose). A kick tips the
## bones in [d7_body_react] bones (name -> weight) about the axis across the
## blow, by `degrees` times each weight, and a damped spring brings them back
## (settle seconds, damping: below 1 it overshoots a little).
## Idle (no offset left) it does nothing.

const B := "mixamorig_"

var angle := 0.0     # degrees
var speed := 0.0     # degrees a second
var axis := Vector3.RIGHT  # skeleton space
var _bones := {}     # bone index -> weight


func kick(blow_dir: Vector3, degrees: float) -> void:
	# A blow travelling along +Z tips the top of the body along +Z: about +X.
	axis = Vector3.UP.cross(blow_dir).normalized()
	if axis.length() < 0.5:
		axis = Vector3.RIGHT
	angle = degrees  # snaps over, then springs back
	speed = 0.0
	if _bones.is_empty():
		var sk := get_skeleton()
		var weights: Dictionary = Config.value("d7_body_react", "bones")
		for bone: String in weights:
			var i := sk.find_bone(B + bone)
			if i >= 0:
				_bones[i] = float(weights[bone])
	active = true


## Let go now (another enemy took this one's place).
func release() -> void:
	angle = 0.0
	speed = 0.0


func _process_modification_with_delta(delta: float) -> void:
	if absf(angle) < 0.05 and absf(speed) < 1.0:
		angle = 0.0
		speed = 0.0
		return
	# Damped spring: w from the settle time, damping ratio z.
	var w := TAU / maxf(float(Config.value("d7_body_react", "settle")), 0.05)
	var z := float(Config.value("d7_body_react", "damping"))
	# Draft 17 fix: small fixed steps (a long frame, e.g. 1/20 s on a phone,
	# made the spring blow up and swing the body left and right for good),
	# and a hard limit.
	var left := minf(delta, 0.1)
	while left > 0.0:
		var dt := minf(left, 1.0 / 240.0)
		speed += (-w * w * angle - 2.0 * z * w * speed) * dt
		angle += speed * dt
		left -= dt
	var limit := float(Config.value("d7_body_react", "kick_knockdown")) * 1.5
	if not is_finite(angle) or not is_finite(speed):
		angle = 0.0
		speed = 0.0
	angle = clampf(angle, -limit, limit)
	var sk := get_skeleton()
	if sk == null:
		return
	# Parents first (the bones come in skeleton order), each about its own joint.
	for i: int in _bones:
		var turn := Basis(axis, deg_to_rad(angle * float(_bones[i])))
		var g := sk.get_bone_global_pose(i).basis
		var p := sk.get_bone_parent(i)
		var parent := sk.get_bone_global_pose(p).basis if p >= 0 else Basis.IDENTITY
		sk.set_bone_pose_rotation(i, (parent.inverse() * (turn * g)).get_rotation_quaternion())
