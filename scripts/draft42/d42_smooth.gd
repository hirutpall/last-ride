class_name D42Smooth
## Draft 42 ([d42_smooth]): no lag when a finisher begins.
##   warm   the effects of the finishers are drawn once, tiny, when a fight begins, and their materials are kept: a new shader is built when
##          it is first drawn (0.2 s on the PC), and again if nobody has kept it.

static var _kept: Array = []


static func on(part: String) -> bool:
	return Config.has_value("d42_smooth", part) and bool(Config.value("d42_smooth", "enabled")) and bool(Config.value("d42_smooth", part))


## `mats`: materials of effects; drawn as specks before the camera for some frames.
static func warm(host: Node, mats: Array) -> void:
	if not on("warm") or DisplayServer.get_name() == "headless":
		return
	_kept.append_array(mats)
	while _kept.size() > 40:
		_kept.pop_front()
	await host.get_tree().create_timer(0.5).timeout
	if not is_instance_valid(host) or not host.is_inside_tree():
		return
	var cam := host.get_viewport().get_camera_3d()
	if cam == null:
		return
	var specks: Array = []
	for m: Material in mats:
		for mesh: PrimitiveMesh in [TorusMesh.new(), BoxMesh.new()]:
			var s := MeshInstance3D.new()
			s.mesh = mesh
			s.material_override = m
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cam.add_child(s)
			s.position = Vector3(0.0, 0.0, -1.5)
			s.scale = Vector3.ONE * 0.0015
			specks.append(s)
	for i in 4:
		await host.get_tree().process_frame
		if not is_instance_valid(host) or not host.is_inside_tree():
			return
	for s: Variant in specks:
		if is_instance_valid(s):
			s.queue_free()
