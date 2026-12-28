class_name D20Cut
extends RefCounted
## Draft 20 step 4: a head, an arm or a leg comes off, together with the cloth round it.
## The body's own part is drawn together to nothing at the joint; the piece is a copy of
## the cloth in which everything but this part is drawn together there. Never with gore off.
##   var piece := D20Cut.sever(rig, "LeftArm", scene)     bones: Head, LeftArm, RightArm, LeftForeArm, LeftLeg ...

const B := D4Rig.B
const SMALL := 0.0015

static var _red: StandardMaterial3D
static var _stump: SphereMesh


static func sever(rig: D4Rig, part: String, into: Node) -> Node3D:
	AudioCues.gore()
	var sk := rig.skeleton
	var top := sk.find_bone(B + part)
	var with := {}
	for i in sk.get_bone_count():
		var b := i
		while b >= 0 and b != top:
			b = sk.get_bone_parent(b)
		if b == top:
			with[i] = true
	var at := sk.global_transform * sk.get_bone_global_pose(top)
	var piece := Node3D.new()
	piece.name = "Cut" + part
	into.add_child(piece)
	piece.global_position = at.origin
	# What rides on the bones (head, hands, bare arms), with its blood.
	for p: MeshInstance3D in rig._pieces.duplicate():
		if not is_instance_valid(p):
			continue
		var bone := p.get_parent() as BoneAttachment3D
		if bone == null or not with.has(sk.find_bone(bone.bone_name)):
			continue
		if p.layers != 0 and p.is_visible_in_tree():
			var c := p.duplicate(0) as MeshInstance3D
			piece.add_child(c)
			c.global_transform = p.global_transform
			c.material_overlay = null  # (not the glow he had)
	for i: int in with:
		for c in sk.get_children():
			if c is BoneAttachment3D and c.bone_idx == i or (c is BoneAttachment3D and c.bone_name == sk.get_bone_name(i)):
				c.visible = false
	var clothes := D19Clothes.of(rig)
	if clothes is D25Hero:  # Draft 27: one skin over all of him: every part of it, with this limb only
		var one := _alone(sk, top, with, piece)
		for from: MeshInstance3D in clothes.skins():
			var c := MeshInstance3D.new()
			c.mesh = from.mesh
			c.skin = from.skin
			for i in from.mesh.get_surface_count():
				c.set_surface_override_material(i, from.get_surface_override_material(i))
			c.extra_cull_margin = 0.6
			one.add_child(c)
			c.skeleton = NodePath("..")
	elif clothes and clothes.suit and part != "Head":
		var one := _alone(sk, top, with, piece)
		var from := clothes.suit
		var c := MeshInstance3D.new()
		c.mesh = load(D19Clothes.DIR + clothes.kind + "_low.res") if ResourceLoader.exists(D19Clothes.DIR + clothes.kind + "_low.res") else from.mesh
		c.skin = from.skin
		var looks := {}
		for i in from.mesh.get_surface_count():
			looks[(from.mesh as ArrayMesh).surface_get_name(i)] = from.get_surface_override_material(i)
		for i in c.mesh.get_surface_count():
			c.set_surface_override_material(i, looks.get((c.mesh as ArrayMesh).surface_get_name(i), from.get_surface_override_material(0)))
		c.extra_cull_margin = 0.6
		one.add_child(c)
		c.skeleton = NodePath("..")
	var along := _shut(rig, part)
	_red_end(piece, at.origin, along, _wide(part))
	return piece


## The bones of the part as they are now; all others drawn together at its joint.
static func _alone(sk: Skeleton3D, top: int, with: Dictionary, piece: Node3D) -> Skeleton3D:
	var one := Skeleton3D.new()  # (no parents: every bone is put where it is in the world)
	var point := Transform3D(Basis.from_scale(Vector3.ONE * SMALL), sk.get_bone_global_pose(top).origin)
	for i in sk.get_bone_count():
		one.add_bone(sk.get_bone_name(i))
		one.set_bone_pose(i, sk.get_bone_global_pose(i) if with.has(i) else point)
	piece.add_child(one)
	one.global_transform = sk.global_transform
	return one


static func _wide(part: String) -> float:
	return {"Head": 0.075, "LeftArm": 0.075, "RightArm": 0.075, "LeftLeg": 0.075, "RightLeg": 0.075, "Spine1": 0.17}.get(part, 0.055)


## Draft 27: this part of a real body is gone (a burst head); true if he has one.
static func gone(rig: D4Rig, part: String) -> bool:
	if not D19Clothes.of(rig) is D25Hero:
		return false
	_shut(rig, part)
	return true


## The part shrinks to nothing at its joint, with a red end there. Back: which way it pointed.
static func _shut(rig: D4Rig, part: String) -> Vector3:
	var sk := rig.skeleton
	var top := sk.find_bone(B + part)
	var at := sk.global_transform * sk.get_bone_global_pose(top)
	sk.set_bone_pose_scale(top, Vector3.ONE * SMALL)
	var wide := _wide(part)
	var along := (at.origin - (sk.global_transform * sk.get_bone_global_pose(sk.get_bone_parent(top))).origin).normalized()
	var holder: BoneAttachment3D = null
	for c in sk.get_children():
		if c is BoneAttachment3D and c.bone_name == sk.get_bone_name(sk.get_bone_parent(top)):
			holder = c
	if holder == null:  # (nothing rides on this bone yet)
		holder = BoneAttachment3D.new()
		sk.add_child(holder)
		holder.bone_name = sk.get_bone_name(sk.get_bone_parent(top))
		holder.global_transform = sk.global_transform * sk.get_bone_global_pose(sk.get_bone_parent(top))
	_red_end(holder, at.origin, along, wide)
	return along


static func _red_end(on: Node3D, at: Vector3, along: Vector3, wide: float) -> void:
	if _red == null:
		_red = StandardMaterial3D.new()
		_red.albedo_color = Config.value("d20_finish", "wound_color")
		_red.roughness = 0.35
		_stump = SphereMesh.new()
		_stump.radius = 1.0
		_stump.height = 2.0
		_stump.radial_segments = 10
		_stump.rings = 5
		_stump.material = _red
	var m := MeshInstance3D.new()
	m.mesh = _stump
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(m)
	m.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, along)) * Basis.from_scale(Vector3(wide, wide * 0.4, wide)), at)
