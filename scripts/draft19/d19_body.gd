class_name D19Body
extends RefCounted
## Draft 19 parkour: more joints on a D4Rig body. The skeleton has these bones
## already; here they get a piece of their own, so that the body bends in more
## places: waist, shoulders, elbows, knees, toes, fingers and thumbs; and muscles
## (D19Muscles).
##   D19Body.add(rig)   # after his clothes are on; once only


static func add(rig: D4Rig, muscles := true) -> void:
	if rig.has_meta("more_joints"):
		return
	rig.set_meta("more_joints", true)
	var on := {}  # bone -> its first piece
	for p in rig._pieces:
		var bone := (p.get_parent() as BoneAttachment3D).bone_name.trim_prefix(D4Rig.B)
		if not on.has(bone):
			on[bone] = [p]
		else:
			(on[bone] as Array).append(p)
	var looks := {}
	var sizes := {}
	for bone: String in on:
		looks[bone] = (on[bone][0] as MeshInstance3D).material_override
		var first: MeshInstance3D = on[bone][0]
		sizes[bone] = first.get_meta("box") if first.has_meta("box") else (first.mesh as BoxMesh).size
	var look := func(bone: String) -> Material: return looks[bone]
	var size := func(bone: String) -> Vector3: return sizes[bone]
	if D25Hero.hero(rig):  # Draft 25: one skin with real hands; no boxes to add
		rig._attach("Spine", "waist")
		for side: String in ["Left", "Right"]:
			rig._attach(side + "Shoulder", ("l_" if side == "Left" else "r_") + "blade")
			rig._attach(side + "ToeBase", ("l_" if side == "Left" else "r_") + "toes")
		if muscles:
			D19Muscles.make(rig, look, size)
		return
	# The waist turns between the pelvis and the belly.
	var cloth := D19Clothes.of(rig) != null  # (one skin over all of it: no pieces for its joints)
	var waist := rig._attach("Spine", "waist")
	var belly: Vector3 = size.call("Spine1")
	if not cloth:
		rig._box(waist, Vector3(belly.x * 0.96, 0.15, belly.z * 0.96), Vector3(0, rig._rest("Spine").y + 0.03, 0), look.call("Spine1"))
	for side: String in ["Left", "Right"]:
		var lr := "l_" if side == "Left" else "r_"
		var arm: Vector3 = size.call(side + "Arm")
		var leg: Vector3 = size.call(side + "Leg")
		var thigh: Vector3 = size.call(side + "UpLeg")
		# The shoulder rises with the arm.
		var blade := rig._attach(side + "Shoulder", lr + "blade")
		var from := rig._rest(side + "Shoulder")
		var to := rig._rest(side + "Arm")
		if not cloth:
			rig._box(blade, Vector3(0.15, 0.13, 0.17), from.lerp(to, 0.68) + Vector3(0, -0.02, 0.06), look.call("Spine2"))
			_ball(rig, rig.joints[lr + "shoulder"], to, arm.x * 0.62, look.call(side + "Arm"))
			_ball(rig, rig.joints[lr + "elbow"], rig._rest(side + "ForeArm"), arm.x * 0.54, look.call(side + "ForeArm"))
			_ball(rig, rig.joints[lr + "knee"], rig._rest(side + "Leg"), maxf(leg.x, thigh.x) * 0.55, look.call(side + "Leg"))
			_ball(rig, rig.joints[lr + "hip"], rig._rest(side + "UpLeg"), thigh.x * 0.58, look.call(side + "UpLeg"))
		_hand(rig, side, lr, on[side + "Hand"][0])
		if (on[side + "Foot"] as Array).size() == 1:
			_foot(rig, side, lr, on[side + "Foot"][0])
	_join(rig)
	if muscles:
		D19Muscles.make(rig, look, size)


## All pieces of a bone in one mesh: far fewer things to draw.
static func _join(rig: D4Rig) -> void:
	var bones := {}
	for p in rig._pieces:
		if p.visible and p.layers != 0 and p != rig.phone and p.get_child_count() == 0:
			if not bones.has(p.get_parent()):
				bones[p.get_parent()] = {}
			var by: Dictionary = bones[p.get_parent()]
			if not by.has(p.material_override):
				by[p.material_override] = []
			(by[p.material_override] as Array).append(p)
	for bone: BoneAttachment3D in bones:
		var mesh := ArrayMesh.new()
		for m: Material in bones[bone]:
			var st := SurfaceTool.new()
			for p: MeshInstance3D in bones[bone][m]:
				st.append_from(p.mesh, 0, p.transform)
				rig._pieces.erase(p)
				p.queue_free()
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, m)
		var one := MeshInstance3D.new()
		one.mesh = mesh
		bone.add_child(one)
		rig._pieces.append(one)


static func _ball(rig: D4Rig, at: BoneAttachment3D, where: Vector3, radius: float, material: Material) -> void:
	var piece := rig._box(at, Vector3.ONE * radius * 2.0, where, material)
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 8
	m.rings = 4
	piece.mesh = m


## A palm, bent fingers and a thumb in place of the fist block.
static func _hand(rig: D4Rig, side: String, lr: String, fist: MeshInstance3D) -> void:
	var wrist := rig._rest(side + "Hand")
	var out := (wrist - rig._rest(side + "ForeArm")).normalized()
	var skin := fist.material_override
	fist.mesh = rig._mesh(Vector3(0.05, 0.095, 0.095))
	var rest := rig.skeleton.get_bone_global_rest(rig.skeleton.find_bone(D4Rig.B + side + "Hand"))
	var x := Vector3.UP
	var frame := Basis(x, out, x.cross(out))
	fist.transform = rest.affine_inverse() * Transform3D(frame, wrist + out * 0.05)
	for i in 4:
		var z := (i - 1.5) * 0.024
		rig._box(rig.joints[lr + "wrist"], Vector3(0.026, 0.055, 0.021), wrist + out * 0.115 + Vector3(0, -0.006, z), skin, frame)
		rig._box(rig.joints[lr + "wrist"], Vector3(0.024, 0.045, 0.02), wrist + out * 0.145 + Vector3(0, -0.026, z), skin, frame * Basis(Vector3.BACK, 0.7 * signf(frame.y.x)))
	rig._box(rig.joints[lr + "wrist"], Vector3(0.028, 0.065, 0.026), wrist + out * 0.07 + Vector3(0, -0.012, 0.062), skin, frame * Basis(Vector3.RIGHT, 0.6 * signf(frame.z.z)))


## The front of the shoe bends at the toes.
static func _foot(rig: D4Rig, side: String, lr: String, shoe: MeshInstance3D) -> void:
	var s := (shoe.mesh as BoxMesh).size
	var ankle := rig._rest(side + "Foot")
	var back := ankle.z + 0.05 - s.z / 2.0
	var front := back + s.z + 0.015
	var hinge := rig._rest(side + "ToeBase").z
	var y := ankle.y - 0.065
	var rest := rig.skeleton.get_bone_global_rest(rig.skeleton.find_bone(D4Rig.B + side + "Foot"))
	shoe.mesh = rig._mesh(Vector3(s.x, s.y, hinge - back + 0.01))
	shoe.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(ankle.x, y, (back + hinge) / 2.0))
	var toes := rig._attach(side + "ToeBase", lr + "toes")
	rig._box(toes, Vector3(s.x * 0.97, s.y * 0.8, front - hinge + 0.02), Vector3(ankle.x, y - s.y * 0.1, (hinge + front) / 2.0 - 0.01), shoe.material_override)
