class_name D27Swing
extends SpringBoneSimulator3D
## Draft 27: the hem of Player 1's jacket and his tie swing by themselves: short chains of
## bones, no cloth physics ([d27_real] swing, hem, tie). The bones come with the mesh
## (meta "extra", blender_real/outfit_make.py); his legs push the hem away.
##   D27Swing.bones(skeleton, mesh)    # D25Hero._hang: the bones are there before the skin
##   D27Swing.put(rig, mesh, "suit")   # D25Hero.put

const CHAINS := [["HemL1", "HemL2", "hem"], ["HemR1", "HemR2", "hem"], ["HemB1", "HemB2", "hem"], ["HemBL1", "HemBL2", "hem"], ["HemBR1", "HemBR2", "hem"], ["Tie1", "Tie3", "tie"]]

var rig: D4Rig


static func bones(sk: Skeleton3D, mesh: Mesh) -> void:
	if mesh == null or not mesh.has_meta("extra"):
		return
	var extra: Dictionary = mesh.get_meta("extra")
	for n: String in extra:
		var i := sk.find_bone(D19Clothes.B + n)
		if i < 0:
			i = sk.add_bone(D19Clothes.B + n)
			sk.set_bone_parent(i, sk.find_bone(D19Clothes.B + str(extra[n][0])))
		var at := Vector3(extra[n][1][0], extra[n][1][1], extra[n][1][2])
		sk.set_bone_rest(i, sk.get_bone_global_rest(sk.get_bone_parent(i)).affine_inverse() * Transform3D(Basis(), at))
		sk.reset_bone_pose(i)


## `tie_only`: the vertex shader moves the hem (D28Flow).
static func put(r: D4Rig, mesh: Mesh, _outfit: String, tie_only := false) -> void:
	var old := r.skeleton.get_node_or_null("Swing")
	if old:
		r.skeleton.remove_child(old)
		old.queue_free()
	if not mesh.has_meta("extra") or not bool(D27Real.v("swing")):
		return
	var s := D27Swing.new()
	s.name = "Swing"
	s.rig = r
	r.skeleton.add_child(s)
	var chains := CHAINS.filter(func(c: Array) -> bool: return (mesh.get_meta("extra") as Dictionary).has(c[0]) and not (tie_only and c[2] == "hem"))
	s.setting_count = chains.size()
	for i in chains.size():
		var k: Dictionary = D27Real.v(chains[i][2])
		if chains[i][2] == "hem" and D28Jacket.on() and (mesh.get_meta("extra") as Dictionary).has("Coat"):  # Draft 28: the tails of the suit
			k = Config.value("d28_jacket", "hem")
		s.set_root_bone_name(i, D19Clothes.B + chains[i][0])
		s.set_end_bone_name(i, D19Clothes.B + chains[i][1])
		s.set_extend_end_bone(i, true)
		s.set_end_bone_length(i, float(k["end"]))
		s.set_stiffness(i, float(k["stiff"]))
		s.set_drag(i, float(k["drag"]))
		s.set_gravity(i, float(k["weight"]))
		s.set_radius(i, float(k["thick"]))
		s.set_enable_all_child_collisions(i, true)
	for leg: String in ["LeftUpLeg", "RightUpLeg"]:
		var c := SpringBoneCollisionCapsule3D.new()
		c.radius = float(D27Real.v("thigh"))
		c.height = 0.5
		s.add_child(c)
		c.bone_name = D19Clothes.B + leg
		c.position_offset = Vector3(0, -0.2, 0)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var near := cam != null and is_instance_valid(rig) and cam.global_position.distance_squared_to(rig.global_position) < pow(float(D27Real.v("swing_far")), 2.0)
	if active != near:
		active = near
