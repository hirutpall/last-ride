class_name D19Trail
extends MeshInstance3D
## Draft 19 parkour: thin wisps of air behind the player's hands and feet while he
## does a move ([d19_parkour] trails). D19Parkour gives him one; `on` fades it.

const JOINTS := ["l_wrist", "r_wrist", "l_ankle", "r_ankle"]
const LONG := 0.16  # seconds a wisp lasts
const WIDE := 0.035

var on := 0.0
var _rig: D4Rig
var _points := [[], [], [], []]  # [place, time]
var _clock := 0.0
var _im := ImmediateMesh.new()


static func make(rig: D4Rig, parent: Node3D) -> D19Trail:
	var t := D19Trail.new()
	t._rig = rig
	t.mesh = t._im
	t.top_level = true
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	t.material_override = m
	parent.add_child(t)
	return t


func clear() -> void:
	for l: Array in _points:
		l.clear()
	_im.clear_surfaces()


func step(delta: float, cam: Vector3) -> void:
	_clock += delta
	global_transform = Transform3D(Basis(), _rig.global_position)
	_im.clear_surfaces()
	for i in JOINTS.size():
		if not _rig.joints.has(JOINTS[i]):
			continue
		var l: Array = _points[i]
		l.push_front([(_rig.joints[JOINTS[i]] as Node3D).global_position, _clock])
		while l.size() > 2 and _clock - float(l[-1][1]) > LONG:
			l.pop_back()
		if on < 0.03 or l.size() < 3:
			continue
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k in l.size():
			var at: Vector3 = l[k][0]
			var way: Vector3 = (l[maxi(k - 1, 0)][0] as Vector3) - (l[mini(k + 1, l.size() - 1)][0] as Vector3)
			var side := way.cross(cam - at).normalized() * WIDE * (1.0 - float(k) / l.size())
			_im.surface_set_color(Color(0.85, 0.92, 1.0, 0.16 * on * (1.0 - (_clock - float(l[k][1])) / LONG)))
			_im.surface_add_vertex(at + side - global_position)
			_im.surface_set_color(Color(0.85, 0.92, 1.0, 0.0))
			_im.surface_add_vertex(at - side - global_position)
		_im.surface_end()
