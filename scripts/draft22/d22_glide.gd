class_name D22Glide
extends Camera3D
## Draft 22: one camera glides over to another instead of a cut.
##   D22Glide.fly(parent, from_where, to_camera, seconds)

var _from: Transform3D
var _to: Camera3D
var _k := 0.0
var _secs := 0.4
var _fov := 50.0


static func fly(parent: Node, from: Transform3D, to: Camera3D, secs: float) -> void:
	var g := D22Glide.new()
	g.top_level = true
	g._from = from
	g._to = to
	g._secs = secs
	g.environment = to.environment
	g.near = to.near
	g.far = to.far
	g._fov = parent.get_viewport().get_camera_3d().fov if parent.get_viewport().get_camera_3d() else to.fov
	g.fov = g._fov
	parent.add_child(g)
	g.global_transform = from
	g.make_current()


func _process(delta: float) -> void:
	_k += delta / maxf(Engine.time_scale, 0.05) / _secs
	if not is_instance_valid(_to):
		queue_free()
		return
	if _k >= 1.0:
		_to.make_current()
		queue_free()
		return
	var k := smoothstep(0.0, 1.0, _k)
	global_transform = _from.interpolate_with(_to.global_transform, k)
	fov = lerpf(_fov, _to.fov, k)
