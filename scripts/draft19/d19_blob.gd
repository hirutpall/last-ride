class_name D19Blob
extends MeshInstance3D
## Draft 19 M7: the soft shadow under a person or vehicle (D19Look.shadow).
## Under a D4Rig it follows the hips and grows when he lies; it goes when the
## thing is in the air or turned over.

const WIDE := 1.9  # with feet the square is so much bigger than the soft spot

static var _plane: PlaneMesh

var half := Vector2(0.4, 0.4)
var ground := 0.0  # its height in the node's own frame
var strength := 0.6
var _hips := -1
var _feet: Array[int] = []
var _rig: D4Rig


func _ready() -> void:
	if _plane == null:
		_plane = PlaneMesh.new()
		_plane.size = Vector2(2, 2)
	mesh = _plane
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig = get_parent() as D4Rig
	if _rig:
		_hips = _rig.skeleton.find_bone(D4Rig.B + "Hips")
		if Config.has_value("d19_look", "feet") and float(Config.value("d19_look", "feet")) > 0.0:
			_feet = [_rig.skeleton.find_bone(D4Rig.B + "LeftFoot"), _rig.skeleton.find_bone(D4Rig.B + "RightFoot")]
			set_instance_shader_parameter("wide", WIDE)
			set_instance_shader_parameter("foot_size", float(Config.value("d19_look", "feet_size")))
	position.y = ground + 0.035
	scale = Vector3(half.x, 1, half.y)
	set_instance_shader_parameter("strength", strength)


func _process(_delta: float) -> void:
	var body := get_parent() as Node3D
	if _rig == null:
		visible = body.global_basis.y.normalized().y > 0.85
		return
	if _rig.in_air or _rig.current().begins_with("seat/"):
		visible = false
		return
	visible = true
	var at := _rig.skeleton.global_transform * _rig.skeleton.get_bone_global_pose(_hips).origin
	var local := body.to_local(at)
	var low := 1.0 - smoothstep(0.35, 0.8, local.y)  # 1 = he lies or crawls
	position = Vector3(local.x, ground + 0.035, local.z)
	scale = Vector3(half.x * (1.0 + 0.9 * low), 1, half.y * (1.0 + 0.9 * low))
	if _feet.is_empty():
		return
	# Under each foot that stands: a small dark spot, so that he does not seem to float.
	scale *= Vector3(WIDE, 1, WIDE)
	var dark := float(Config.value("d19_look", "feet"))
	var spots := Vector4()
	var grip := Vector2()
	for i in 2:
		var pose := _rig.skeleton.global_transform * _rig.skeleton.get_bone_global_pose(_feet[i])
		var f := body.to_local(pose.origin)
		var toe := body.global_basis.inverse() * pose.basis.y
		toe.y = 0.0
		f += toe.limit_length(0.1)  # (the middle of the shoe, not the ankle)
		spots[i * 2] = f.x - position.x
		spots[i * 2 + 1] = f.z - position.z
		grip[i] = dark * (1.0 - smoothstep(0.13, 0.4, f.y - ground))
	set_instance_shader_parameter("spots", spots)
	set_instance_shader_parameter("grip", grip)
	set_instance_shader_parameter("metres", Vector2(scale.x, scale.z))
