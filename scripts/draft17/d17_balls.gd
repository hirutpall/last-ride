class_name D17Balls
extends Node3D
## Draft 17: the Ball Buster's bone animation. Two balls, drawn through the
## body like the X-ray bones, travel from the victim's crotch up his spine and
## neck to his mouth in `time` real seconds (the slow-mo does not stretch it),
## following his bones as he bends; then `arrived` fires.
##   D17Balls.run(parent, rig, time, size, colour, shown)

signal arrived

var _rig: D4Rig
var _time := 1.2
var _t := 0.0
var _balls: Array[MeshInstance3D] = []


static func run(parent: Node, rig: D4Rig, time: float, size: float, color: Color, shown: bool) -> D17Balls:
	var b := D17Balls.new()
	b._rig = rig
	b._time = maxf(time, 0.05)
	parent.add_child(b)
	for i in 2 if shown else 0:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = size
		s.height = size * 2.0
		s.radial_segments = 12
		s.rings = 6
		m.mesh = s
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.no_depth_test = true
		mat.render_priority = 4
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(m)
		b._balls.append(m)
	return b


## The way up now: crotch, belly, chest, neck, mouth (world points).
func _path() -> Array[Vector3]:
	var j := _rig.joints
	var front := _rig.skeleton.global_basis.z.normalized()
	var head := j["head"] as Node3D
	var out: Array[Vector3] = [(j["hips"] as Node3D).global_position + Vector3.DOWN * 0.1 + front * 0.06]
	for n in ["hips", "spine", "chest", "neck"]:
		if j.has(n):
			out.append((j[n] as Node3D).global_position)
	out.append(head.global_position + head.global_basis.y.normalized() * 0.05 + head.global_basis.z.normalized() * 0.1)
	return out


func _process(delta: float) -> void:
	if not is_instance_valid(_rig):
		queue_free()
		return
	_t += delta / maxf(Engine.time_scale, 0.01)
	var k := clampf(_t / _time, 0.0, 1.0)
	var path := _path()
	var side := _rig.skeleton.global_basis.x.normalized()
	for i in _balls.size():
		# The second one a little behind the first; both squeeze into line.
		var u := clampf(k * 1.12 - 0.12 * i, 0.0, 1.0) * (path.size() - 1)
		var n := mini(int(u), path.size() - 2)
		var apart := (0.045 if i == 0 else -0.045) * (1.0 - 0.6 * k)
		_balls[i].global_position = path[n].lerp(path[n + 1], u - n) + side * (apart + 0.012 * sin(_t * 22.0 + i * 2.0))
	if k >= 1.0:
		arrived.emit()
		queue_free()
