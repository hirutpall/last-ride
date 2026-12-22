class_name D19Blob
extends MeshInstance3D
## Draft 19 M7: the soft shadow under a person or vehicle (D19Look.shadow).
## Under a D4Rig it follows the hips and grows when he lies; it goes when the
## thing is in the air or turned over.

static var _plane: PlaneMesh

var half := Vector2(0.4, 0.4)
var ground := 0.0  # its height in the node's own frame
var strength := 0.6
var _hips := -1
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
