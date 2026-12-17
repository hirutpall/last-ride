class_name D4Pose
extends SkeletonModifier3D
## Runs after the animation each frame on a D4Rig's skeleton and adds:
##  - the head turning towards `look_target` ("Head and neck: turns toward
##    the target"), within a limit;
##  - the injury look: a forward slump and a drooping head per knockdown.
## Numbers: [humanoid] head_turn_limit / head_turn_speed and
## [knockdowns] slump_per_knockdown / head_droop_per_knockdown.

var look_target: Node3D
var injury := 0

var _yaw := 0.0
var _limit := deg_to_rad(70.0)
var _speed := 8.0
var _slump := deg_to_rad(6.0)
var _droop := deg_to_rad(5.0)
var _neck := -1
var _spine := -1


func _ready() -> void:
	_limit = deg_to_rad(Config.value("humanoid", "head_turn_limit"))
	_speed = Config.value("humanoid", "head_turn_speed")
	_slump = deg_to_rad(Config.value("knockdowns", "slump_per_knockdown"))
	_droop = deg_to_rad(Config.value("knockdowns", "head_droop_per_knockdown"))


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if _neck < 0:
		_neck = sk.find_bone("mixamorig_Neck")
		_spine = sk.find_bone("mixamorig_Spine1")
	var want := 0.0
	if look_target and is_instance_valid(look_target):
		# The skeleton faces +Z.
		var local := sk.to_local(look_target.global_position)
		if Vector2(local.x, local.z).length() > 0.05:
			want = clampf(atan2(local.x, local.z), -_limit, _limit)
	_yaw = lerp_angle(_yaw, want, clampf(_speed * delta, 0.0, 1.0))
	if injury > 0:
		# Bending about +X tips the bone's top towards +Z, the front.
		var spine_rot := sk.get_bone_pose_rotation(_spine)
		sk.set_bone_pose_rotation(_spine, spine_rot * Quaternion(Vector3.RIGHT, _slump * injury))
	if absf(_yaw) > 0.001 or injury > 0:
		var neck_rot := sk.get_bone_pose_rotation(_neck)
		sk.set_bone_pose_rotation(_neck, neck_rot * Quaternion(Vector3.UP, _yaw) * Quaternion(Vector3.RIGHT, _droop * injury))
