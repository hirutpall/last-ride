class_name D19Muscles
extends SkeletonModifier3D
## Draft 19 parkour: muscles under his clothes that work with the joints, the last
## thing done to the skeleton each frame. Every muscle is a rounded shape on its
## bone; 0 = loose and long, 1 = tense, short and thick:
##   biceps  bent elbow; triceps  arm pressed straight; deltoid  arm lifted
##   forearm  a hand that holds on; chest, back  arms pushing / pulling
##   neck  shoulders up; thigh, hamstring  bent knee; calf  on his toes; seat
## A hard landing or a jolt makes them shake a little (D19Loose works out the jolt).
##   D19Muscles.of(rig).amount = 1.0   # 0 = off

const B := D4Rig.B
const QUICK := 11.0  # how fast a muscle tenses (a second)
const THICK := 0.34  # how much thicker when tense
const SHAKE := 0.0009

var rig: D4Rig
var amount := 0.0
## [name, side 0/1, node, its middle, its size, where it slides to when tense, tension]
var _all := []
var _id := {}
var _shake := Vector3.ZERO
var _shake_v := Vector3.ZERO
var _clock := 0.0


static func of(r: D4Rig) -> D19Muscles:
	return r.skeleton.get_node_or_null("Muscles") as D19Muscles


## `look`: bone name -> material, `size`: bone name -> its box.
static func make(r: D4Rig, look: Callable, size: Callable) -> void:
	var m := D19Muscles.new()
	m.name = "Muscles"
	m.rig = r
	r.skeleton.add_child(m)
	if D19Clothes.of(r):
		D19Clothes.of(r)._muscles = true
	for i in 2:
		var side: String = ["Left", "Right"][i]
		var x := 1.0 if i == 0 else -1.0
		var lr: String = ["l_", "r_"][i]
		for part: String in ["Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot", "ToeBase", "Shoulder"]:
			m._id[part + str(i)] = r.skeleton.find_bone(B + side + part)
		var arm := r._rest(side + "Arm")
		var elbow := r._rest(side + "ForeArm")
		var hand := r._rest(side + "Hand")
		var hip := r._rest(side + "UpLeg")
		var knee := r._rest(side + "Leg")
		var foot := r._rest(side + "Foot")
		var a: Vector3 = size.call(side + "Arm")
		var f: Vector3 = size.call(side + "ForeArm")
		var t: Vector3 = size.call(side + "UpLeg")
		var s: Vector3 = size.call(side + "Leg")
		var c: Vector3 = size.call("Spine2")
		var up := arm.distance_to(elbow)
		var low := elbow.distance_to(hand)
		var th := hip.distance_to(knee)
		var sh := knee.distance_to(foot)
		var sleeve: Material = look.call(side + "Arm")
		var leg: Material = look.call(side + "UpLeg")
		m._add("biceps", i, lr + "shoulder", arm.lerp(elbow, 0.56) + Vector3(0, 0.004, a.z * 0.3), Vector3(up * 0.62, a.x * 0.82, a.z * 0.75), Vector3(-x * up * 0.09, 0, a.z * 0.1), sleeve)
		m._add("triceps", i, lr + "shoulder", arm.lerp(elbow, 0.5) + Vector3(0, -0.004, -a.z * 0.3), Vector3(up * 0.7, a.x * 0.85, a.z * 0.7), Vector3(-x * up * 0.05, 0, -a.z * 0.08), sleeve)
		m._add("deltoid", i, lr + "shoulder", arm + Vector3(x * 0.03, a.x * 0.2, 0), Vector3(0.165, a.x * 1.2, a.z * 1.32), Vector3(-x * 0.015, 0.012, 0), sleeve)
		m._add("forearm", i, lr + "elbow", elbow.lerp(hand, 0.27), Vector3(low * 0.6, f.x * 1.28, f.z * 1.3), Vector3(-x * low * 0.03, 0, 0), look.call(side + "ForeArm"))
		m._add("chest", i, "chest", Vector3(x * c.x * 0.25, r._rest("Spine2").y + 0.095, c.z * 0.4), Vector3(c.x * 0.4, 0.125, c.z * 0.3), Vector3(-x * 0.012, 0.008, 0.012), look.call("Spine2"))
		m._add("back", i, "chest", Vector3(x * c.x * 0.33, r._rest("Spine2").y + 0.05, -c.z * 0.3), Vector3(c.x * 0.42, 0.25, c.z * 0.48), Vector3(x * 0.02, 0.012, -0.012), look.call("Spine2"))
		m._add("neck", i, "chest", Vector3(x * 0.085, r._rest("Neck").y + 0.0, -0.04), Vector3(0.17, 0.09, 0.13), Vector3(-x * 0.01, 0.028, 0), look.call("Spine2"))
		m._add("thigh", i, lr + "hip", hip.lerp(knee, 0.47) + Vector3(x * 0.006, 0, t.z * 0.24), Vector3(t.x * 1.02, th * 0.72, t.z * 0.78), Vector3(0, th * 0.05, t.z * 0.07), leg)
		m._add("hamstring", i, lr + "hip", hip.lerp(knee, 0.5) + Vector3(0, 0, -t.z * 0.26), Vector3(t.x * 0.92, th * 0.66, t.z * 0.66), Vector3(0, th * 0.03, -t.z * 0.08), leg)
		m._add("seat", i, "hips", Vector3(x * 0.075, hip.y + 0.01, -0.085), Vector3(0.155, 0.17, 0.12), Vector3(0, 0.012, -0.01), leg)
		m._add("calf", i, lr + "knee", knee.lerp(foot, 0.3) + Vector3(x * 0.004, 0, -s.z * 0.3), Vector3(s.x * 0.98, sh * 0.5, s.z * 0.82), Vector3(0, sh * 0.05, -s.z * 0.07), look.call(side + "Leg"))


func _add(what: String, i: int, joint: String, at: Vector3, size: Vector3, slide: Vector3, material: Material) -> void:
	if D19Clothes.of(rig):  # nothing to see but the cloth it pushes (D19Clothes.flex)
		_all.append([what, i, null, Transform3D.IDENTITY, size, slide, 0.0, Basis.IDENTITY])
		return
	var piece := rig._box(rig.joints[joint], size, at, material)
	rig._pieces.erase(piece)
	piece.mesh = _shape()
	piece.basis = piece.basis.scaled_local(size)
	var bone := (rig.joints[joint] as BoneAttachment3D).bone_name
	var back := rig.skeleton.get_bone_global_rest(rig.skeleton.find_bone(bone)).basis.inverse()
	_all.append([what, i, piece, piece.transform, size, back * slide, 0.0, back])


static func _shape() -> Mesh:
	if not D4Rig._mesh_cache.has("muscle"):
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 10
		s.rings = 5
		D4Rig._mesh_cache["muscle"] = s
	return D4Rig._mesh_cache["muscle"]


func _process_modification_with_delta(delta: float) -> void:
	if amount <= 0.0 or delta <= 0.0:
		return
	var sk := get_skeleton()
	var dt := minf(delta, 0.05)
	var loose := sk.get_node_or_null("Loose") as D19Loose
	var grip := sk.get_node_or_null("Grip") as D19Grip
	var push := loose._push if loose else Vector3.ZERO
	_shake_v += (-push * 9.0 - _shake * 900.0 - _shake_v * 16.0) * dt
	_shake = (_shake + _shake_v * dt).limit_length(1.0)
	var jolt := clampf(push.length() / 45.0, 0.0, 1.0)
	var t := []
	for i in 2:
		t.append(_tension(sk, i, float(grip._w[i]) if grip else 0.0, jolt))
	var cloth := D19Clothes.of(rig)
	var soft := 1.0 - exp(-QUICK * dt)
	_clock += dt
	for m: Array in _all:
		m[6] = lerpf(m[6], float((t[m[1]] as Dictionary)[m[0]]), soft)
		var w: float = m[6]
		var size: Vector3 = m[4]
		# Holding his whole weight they tremble.
		if grip and str(m[0]) in ["biceps", "triceps", "forearm", "back", "deltoid"]:
			w += 0.07 * sin(_clock * 46.0 + size.x * 90.0) * float(grip._w[m[1]]) * w
		if cloth:
			var tremble := _shake.length() * 0.35 * sin(_clock * 38.0 + size.y * 50.0) * (1.0 - 0.5 * w)
			cloth.flex(m[0], m[1], w + tremble)
			continue
		# Short and thick along its longest side; as much muscle as before.
		var fat := 1.0 + THICK * w
		var along := size.max_axis_index()
		var grow := Vector3(fat, fat, fat)
		grow[along] = 1.0 - 0.16 * w
		var rest: Transform3D = m[3]
		var node: MeshInstance3D = m[2]
		var bone_frame := (sk.global_basis * sk.get_bone_global_pose(sk.find_bone((node.get_parent() as BoneAttachment3D).bone_name)).basis).orthonormalized()
		node.transform = Transform3D(rest.basis.scaled_local(grow), rest.origin + (m[5] as Vector3) * w + (bone_frame.inverse() * _shake) * SHAKE * 14.0 * (1.0 - 0.5 * w))


## How hard each muscle of one side works, 0..1.
func _tension(sk: Skeleton3D, i: int, hold: float, jolt: float) -> Dictionary:
	var at := func(part: String) -> Vector3: return sk.get_bone_global_pose(_id[part + str(i)]).origin
	var arm: Vector3 = at.call("Arm")
	var elbow: Vector3 = at.call("ForeArm")
	var hand: Vector3 = at.call("Hand")
	var hip: Vector3 = at.call("UpLeg")
	var knee: Vector3 = at.call("Leg")
	var foot: Vector3 = at.call("Foot")
	var toes: Vector3 = at.call("ToeBase")
	var chest := sk.get_bone_global_pose(sk.find_bone(B + "Spine2")).basis.orthonormalized()
	var upper := arm.direction_to(elbow)
	var bent := clampf((upper.angle_to(elbow.direction_to(hand)) - 0.25) / 1.7, 0.0, 1.0)
	var raised := clampf(upper.dot(chest.y) * 0.5 + 0.55, 0.0, 1.0)
	var forward := clampf(upper.dot(chest.z), 0.0, 1.0)
	var thigh := hip.direction_to(knee)
	var fold := clampf((thigh.angle_to(knee.direction_to(foot)) - 0.2) / 1.7, 0.0, 1.0)
	var tiptoe := clampf((foot.direction_to(toes).dot(knee.direction_to(foot)) - 0.25) / 0.6, 0.0, 1.0)
	return {"biceps": clampf(bent * 0.85 + hold * bent * 0.6, 0.0, 1.0), "triceps": clampf((1.0 - bent) * (0.35 + hold * 0.75), 0.0, 1.0),
			"deltoid": clampf(raised * 0.9 + hold * 0.25, 0.0, 1.0), "forearm": clampf(0.2 + hold * 0.9 + bent * 0.3, 0.0, 1.0),
			"chest": clampf(forward * 0.8 + hold * 0.3, 0.0, 1.0), "back": clampf(raised * 0.4 + hold * (0.4 + bent * 0.4), 0.0, 1.0),
			"neck": clampf(raised * 0.75 + hold * 0.35 + jolt * 0.3, 0.0, 1.0), "thigh": clampf(fold * 0.75 + jolt * 0.6, 0.0, 1.0),
			"hamstring": clampf(fold * 0.6 + clampf(-thigh.z, 0.0, 1.0) * 0.6, 0.0, 1.0), "seat": clampf(clampf(-thigh.z, 0.0, 1.0) * 0.9 + jolt * 0.4 + fold * 0.2, 0.0, 1.0),
			"calf": clampf(tiptoe * 0.9 + jolt * 0.5, 0.0, 1.0)}
