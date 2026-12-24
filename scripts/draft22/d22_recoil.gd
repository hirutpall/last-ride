class_name D22Recoil
extends SkeletonModifier3D
## Draft 22: the tiny kick of a shot. After the animation his right arm and hand jump up by a few degrees
## and come straight back; D22Walk's camera nods with them (`nod`). Set off by D22Pistol._fire (`kick`).
## Numbers: [d22_pistol] recoil_*.

var rig: D4Rig
var _t := 1.0  # 0 = just shot .. 1 = over


static func of(r: D4Rig) -> D22Recoil:
	var m := r.skeleton.get_node_or_null("Recoil") as D22Recoil
	if m == null:
		m = D22Recoil.new()
		m.name = "Recoil"
		m.rig = r
		m.active = false
		r.skeleton.add_child(m)
		D22Reload.before_clothes(m)
	return m


func kick() -> void:
	_t = 0.0
	active = true


## 0 .. 1: up at once, softly down.
func much() -> float:
	return smoothstep(0.0, 0.15, _t) * (1.0 - smoothstep(0.15, 1.0, _t)) if _t < 1.0 else 0.0


## How far the camera looks up (radians).
func nod() -> float:
	return deg_to_rad(D22Pistol._f("recoil_camera")) * much()


## Every frame, in real seconds (also in slow motion it stays short).
func step(real: float) -> void:
	if active:
		_t += real / maxf(D22Pistol._f("recoil_seconds"), 0.01)
		active = _t < 1.0


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	var k := much()
	for e: Array in [["RightArm", "recoil_arm"], ["RightHand", "recoil_hand"]]:
		var i := sk.find_bone(D4Rig.B + str(e[0]))
		if i < 0:
			continue
		var t := sk.get_bone_global_pose(i)
		t.basis = Basis(Vector3.RIGHT, -deg_to_rad(D22Pistol._f(e[1])) * k) * t.basis
		sk.set_bone_global_pose(i, t)
