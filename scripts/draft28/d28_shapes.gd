class_name D28Shapes
extends RefCounted
## Draft 28: how thick everybody is: 17 round pieces (capsules) on the bones of a D4Rig, measured from his own model
## (measure(); the numbers: [d28_bodies] in data/draft4.cfg, made by scripts/tools/measure_bodies.gd). Used by D28Apart.
##   var s := D28Shapes.of(rig);  s.read(sk)  -> fills s.a, s.b (the two ends, in the space of the skeleton);  s.r (radius)

enum {HIPS, BELLY, CHEST, SHOULDERS, HEAD, L_ARM, L_FORE, L_HAND, R_ARM, R_FORE, R_HAND, L_THIGH, L_SHIN, L_FOOT, R_THIGH, R_SHIN, R_FOOT}
const NAMES := ["hips", "belly", "chest", "shoulders", "head", "l_arm", "l_fore", "l_hand", "r_arm", "r_fore", "r_hand", "l_thigh", "l_shin", "l_foot", "r_thigh", "r_shin", "r_foot"]
const N := 17
const B := D4Rig.B
## Whose bone, to which bone (limbs).
const BONES := [["Hips"], ["Spine1"], ["Spine2"], ["Spine2"], ["Head"],
	["LeftArm", "LeftForeArm"], ["LeftForeArm", "LeftHand"], ["LeftHand", "LeftHandMiddle1"], ["RightArm", "RightForeArm"], ["RightForeArm", "RightHand"], ["RightHand", "RightHandMiddle1"],
	["LeftUpLeg", "LeftLeg"], ["LeftLeg", "LeftFoot"], ["LeftFoot", "LeftToeBase"], ["RightUpLeg", "RightLeg"], ["RightLeg", "RightFoot"], ["RightFoot", "RightToeBase"]]
## Somebody without a model of his own (the boxes): [half width, middle ahead, radius] of the trunk, [low, high, ahead, radius] of the head, radii of the limbs.
const PLAIN := {"trunk": [[0.17, 0.0, 0.11], [0.17, 0.01, 0.115], [0.18, 0.0, 0.12], [0.17, -0.01, 0.1]], "head": [0.03, 0.15, 0.01, 0.09], "limbs": [0.05, 0.042, 0.03, 0.08, 0.055, 0.042]}

static var _known := {}

var a := PackedVector3Array()
var b := PackedVector3Array()
var r := PackedFloat32Array()
var _bone := PackedInt32Array()
var _from := PackedVector3Array()    # the ends, seen from the bone
var _to := PackedVector3Array()


static func of(rig: D4Rig) -> D28Shapes:
	var s := D28Shapes.new()
	s._make(rig, table(name_of(rig)))
	return s


## The name of his model.
static func name_of(rig: D4Rig) -> String:
	var c := D19Clothes.of(rig)
	if c is D25Hero and not (rig.has_meta("person") and c.kind == "person"):
		return c.kind
	return "person_%d" % int(rig.get_meta("person")) if rig.has_meta("person") else ""


static func table(named: String) -> Dictionary:
	if not _known.has(named):
		var all: Dictionary = Config.value("d28_bodies", "bodies") if Config.has_value("d28_bodies", "bodies") else {}
		_known[named] = all.get(named, PLAIN)
	return _known[named]


func _make(rig: D4Rig, t: Dictionary) -> void:
	var sk := rig.skeleton
	a.resize(N)
	b.resize(N)
	r.resize(N)
	_bone.resize(N)
	_from.resize(N)
	_to.resize(N)
	var high := heights(sk)
	for i in N:
		var bone := sk.find_bone(B + str(BONES[i][0]))
		var back := sk.get_bone_global_rest(bone).affine_inverse()
		var p := sk.get_bone_global_rest(bone).origin
		_bone[i] = bone
		if i < HEAD:
			var e: Array = t["trunk"][i]
			r[i] = e[2]
			var half := maxf(float(e[0]) - float(e[2]), 0.0)
			_from[i] = back * Vector3(half, high[i], e[1])
			_to[i] = back * Vector3(-half, high[i], e[1])
		elif i == HEAD:
			var e: Array = t["head"]
			r[i] = e[3]
			_from[i] = back * (p + Vector3(0, e[0], e[2]))
			_to[i] = back * (p + Vector3(0, e[1], e[2]))
		else:
			r[i] = t["limbs"][(i - L_ARM) % 3 + (0 if i < L_THIGH else 3)]
			var q := _far_end(sk, i)
			_from[i] = Vector3.ZERO
			_to[i] = back * q


## Where limb piece `i` ends, standing. The skeleton has no fingers: a hand goes on from the forearm to its bent fingers.
static func _far_end(sk: Skeleton3D, i: int) -> Vector3:
	if i in [L_HAND, R_HAND]:
		var p := sk.get_bone_global_rest(sk.find_bone(B + str(BONES[i][0]))).origin
		return p + sk.get_bone_global_rest(sk.find_bone(B + str(BONES[i - 1][0]))).origin.direction_to(p) * 0.115
	return sk.get_bone_global_rest(sk.find_bone(B + str(BONES[i][1]))).origin


## How high the four slices of the trunk are, standing.
static func heights(sk: Skeleton3D) -> Array:
	var y := func(n: String) -> float: return sk.get_bone_global_rest(sk.find_bone(B + n)).origin.y
	return [y.call("Hips") - 0.02, (y.call("Spine") + y.call("Spine2")) / 2.0, y.call("Spine2") + 0.05, y.call("Neck") - 0.07]


func read(sk: Skeleton3D) -> void:
	var last := -1
	var t := Transform3D()
	for i in N:
		if _bone[i] != last:
			last = _bone[i]
			t = sk.get_bone_global_pose(last)
		a[i] = t * _from[i]
		b[i] = t * _to[i]


## Everybody's pieces as they are right now, in the world: [ends, other ends, radii].
static func now(rig: D4Rig) -> Array:
	var m := rig.skeleton.get_node_or_null("Apart") as D28Apart
	if m and m.active and m.stamp >= Engine.get_process_frames() - 1 and m.fin_a.size() == N:
		m.follow()
		return [m.fin_a, m.fin_b, m.rad]
	var frame := Engine.get_process_frames()
	if rig.has_meta("shapes_now") and int(rig.get_meta("shapes_at")) == frame:
		return rig.get_meta("shapes_now")
	var s: D28Shapes = rig.get_meta("shapes") if rig.has_meta("shapes") else null
	if s == null or str(rig.get_meta("shapes_of", "-")) != name_of(rig):
		s = D28Shapes.of(rig)
		rig.set_meta("shapes", s)
		rig.set_meta("shapes_of", name_of(rig))
	s.read(rig.skeleton)
	var t := rig.skeleton.global_transform
	var big := t.basis.get_scale().x
	var thick := s.r.duplicate()
	for i in N:
		thick[i] *= big
	var out := [t * s.a, t * s.b, thick]
	rig.set_meta("shapes_now", out)
	rig.set_meta("shapes_at", frame)
	return out


## The place on his skin or cloth nearest to `p`, and which way is out: [place, out]. Pieces `from` .. `to` - 1.
static func skin(rig: D4Rig, p: Vector3, from := 0, to := 5) -> Array:
	var s := now(rig)
	var least := INF
	var out := [p, Vector3.UP]
	for i in range(from, to):
		var c := Geometry3D.get_closest_point_to_segment(p, s[0][i], s[1][i])
		var d: float = p.distance_to(c) - s[2][i]
		if d < least:
			least = d
			var n := c.direction_to(p) if p.distance_to(c) > 0.005 else Vector3.UP
			out = [c + n * float(s[2][i]), n]
	return out


## From the mesh in its T-pose (tools only: slow).
static func measure(rig: D4Rig) -> Dictionary:
	var sk := rig.skeleton
	var high := heights(sk)
	var got := {}
	for i in N:
		got[i] = []
	for m: Node in sk.get_children():
		var mi := m as MeshInstance3D
		if mi == null or mi.skin == null or not mi.mesh is ArrayMesh:
			continue
		var is_head := mi.mesh.get_surface_count() > 0 and D19Clothes.of(rig) is D25Hero and mi == (D19Clothes.of(rig) as D25Hero).head
		for s in mi.mesh.get_surface_count():
			var what := (mi.mesh as ArrayMesh).surface_get_name(s)
			if what in ["hair", "metal", "strands", "eyes"]:
				continue
			var arrays := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if arrays[Mesh.ARRAY_BONES] == null:
				continue
			var ids: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var ws: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var n := ids.size() / v.size()
			for k in v.size():
				var best := 0
				for j in n:
					if ws[k * n + j] > ws[k * n + best]:
						best = j
				var bone := mi.skin.get_bind_bone(ids[k * n + best])
				var called := sk.get_bone_name(bone).trim_prefix(B)
				var p := v[k]
				if called.begins_with("Hem") or called.begins_with("Coat") and p.y < high[0]:
					continue
				if called in ["Hips", "Spine", "Spine1", "Spine2", "LeftShoulder", "RightShoulder", "Coat", "PanelL", "PanelR"] or (called in ["LeftUpLeg", "RightUpLeg"] and p.y > high[0] - 0.06):
					for i in HEAD:
						if absf(p.y - high[i]) < 0.045:
							got[i].append(p)
				elif called == "Head" and (is_head or not D19Clothes.of(rig) is D25Hero or what == "body"):
					got[HEAD].append(p)
				else:
					for i in range(L_ARM, N):
						if called == BONES[i][0] or i in [L_HAND, R_HAND] and called.begins_with(BONES[i][0]):
							got[i].append(p)
	var out := {"trunk": [], "head": [], "limbs": []}
	for i in HEAD:
		var x := []
		var z := []
		for p: Vector3 in got[i]:
			x.append(absf(p.x))
			if absf(p.x) < 0.1:
				z.append(p.z)
		x.sort()
		z.sort()
		if z.size() < 6:      # (a bare belly, an open collar: nothing of the model there)
			out["trunk"].append(PLAIN["trunk"][i])
			continue
		var wide: float = x[int(x.size() * 0.93)]
		var front: float = z[int(z.size() * 0.95)]
		var back: float = z[int(z.size() * 0.05)]
		out["trunk"].append([snappedf(maxf(wide, 0.13), 0.001), snappedf((front + back) / 2.0, 0.001), snappedf(maxf((front - back) / 2.0, 0.1), 0.001)])
	var hp := sk.get_bone_global_rest(sk.find_bone(B + "Head")).origin
	var hx := []
	var hy := []
	var hz := []
	for p: Vector3 in got[HEAD]:
		hx.append(absf(p.x))
		hy.append(p.y - hp.y)
		hz.append(p.z - hp.z)
	for l: Array in [hx, hy, hz]:
		l.sort()
	if hx.is_empty():
		return {}
	var rad: float = clampf((hx[int(hx.size() * 0.97)] + (hz[int(hz.size() * 0.995)] - hz[0]) / 2.0) / 2.0, 0.075, 0.095)
	out["head"] = [snappedf(hy[int(hy.size() * 0.03)] + rad, 0.001), snappedf(maxf(hy[-1] - rad, 0.1), 0.001), snappedf(clampf((hz[int(hz.size() * 0.995)] + hz[0]) / 2.0, 0.0, 0.04), 0.001), snappedf(rad, 0.001)]
	for i: int in [L_ARM, L_FORE, L_HAND, L_THIGH, L_SHIN, L_FOOT]:
		var from := sk.get_bone_global_rest(sk.find_bone(B + str(BONES[i][0]))).origin
		var to := _far_end(sk, i)
		var d := []
		for p: Vector3 in got[i]:
			var at := (p - from).dot((to - from).normalized()) / from.distance_to(to)
			if at > 0.1 and at < 0.9:
				d.append(absf(p.y - lerpf(from.y, to.y, at)) if i == L_HAND else p.distance_to(from.lerp(to, at)))
		d.sort()
		out["limbs"].append(snappedf(minf(d[int(d.size() * 0.5)], [0.075, 0.05, 0.03, 0.11, 0.075, 0.05][out["limbs"].size()]), 0.001) if d.size() > 3 else PLAIN["limbs"][out["limbs"].size()])
	return out
