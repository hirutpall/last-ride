class_name HumanoidRig
extends Node3D
## A jointed placeholder humanoid (Draft 3 GDD "Characters and models").
##
## Built in code from simple boxes, but every limb is a separate piece on its
## own joint, so punches, kicks, rolls and falls read as body movement:
##
##   Body (pelvis pivot) > Hips > Spine > Neck > Head
##                                      > L/R Shoulder > Elbow > Wrist (fist)
##                              > L/R Hip > Knee > Ankle (foot)
##
## The joints are animated by an AnimationPlayer filled from
## HumanoidAnimations (placeholder poses). Swap in a real model later by
## keeping the same animation names.
##
##   rig.setup(HumanoidRig.Look.DRIVER, shirt_colour, has_towel)
##   rig.play("punch_1")
##   rig.look_target = some_node   # head turns towards it
##
## The neck is never animated: it is reserved for turning the head towards
## `look_target` ("Head and neck: turns toward the target").

enum Look { PLAYER, DRIVER }

## The pieces' sizes in metres (width, height, depth).
const PELVIS := Vector3(0.34, 0.16, 0.22)
const TORSO := Vector3(0.42, 0.48, 0.24)
const NECK := Vector3(0.1, 0.07, 0.1)
const HEAD := Vector3(0.21, 0.24, 0.23)
const UPPER_ARM := Vector3(0.11, 0.3, 0.11)
const FOREARM := Vector3(0.095, 0.27, 0.095)
const FIST := Vector3(0.1, 0.11, 0.11)
const THIGH := Vector3(0.15, 0.4, 0.15)
const SHIN := Vector3(0.12, 0.41, 0.12)
const FOOT := Vector3(0.11, 0.06, 0.26)

## Every animated joint, by name.
var joints := {}
## Every joint's node path from this rig (for animation tracks).
var joint_paths := {}
## The AnimationPlayer playing the placeholder animations.
var anim: AnimationPlayer
## The head turns towards this (if set).
var look_target: Node3D
## Animations that must not blend in or out (their rotation ends a full turn).
var no_blend := ["dodge_roll"]

var body: Node3D
var phone: MeshInstance3D
## How beaten up he looks: 0 = fresh, 4 = after four knockdowns. Adds a
## forward slump, a drooping head and a limp, on top of any animation.
var injury := 0
var _neck: Node3D
## Un-animated joints used for the injury look: `_posture` sits above the
## whole body (limp dip), `_slump` between the hips and the spine.
var _posture: Node3D
var _slump: Node3D
var _slump_deg := 6.0
var _droop_deg := 5.0
var _limp_dip := 0.025
var _limp_phase := 0.0
var _last_position := Vector3.ZERO
var _blend_time := 0.12
var _head_limit := deg_to_rad(70.0)
var _head_speed := 8.0
var _hip_height := 0.98

static var _mesh_cache := {}
static var _material_cache := {}


## Builds the body. Call once, before adding the rig to the scene or right
## after. `look` picks the outfit; drivers can wear a towel. `trousers`
## overrides the trouser colour (drivers: each has his own).
func setup(look: Look, shirt: Color, towel := false, trouser_color := Color(0, 0, 0, 0)) -> void:
	_hip_height = Config.value("humanoid", "hip_height")
	_blend_time = Config.value("humanoid", "blend_time")
	_head_limit = deg_to_rad(Config.value("humanoid", "head_turn_limit"))
	_head_speed = Config.value("humanoid", "head_turn_speed")
	_slump_deg = Config.value("knockdowns", "slump_per_knockdown")
	_droop_deg = Config.value("knockdowns", "head_droop_per_knockdown")
	_limp_dip = Config.value("knockdowns", "limp_dip_per_knockdown")
	var skin: Color = Config.value("humanoid", "skin_color")
	var trousers: Color
	var feet: Color
	if look == Look.PLAYER:
		trousers = Config.value("humanoid", "player_trouser_color")
		feet = Config.value("humanoid", "player_shoe_color")
	else:
		trousers = Config.value("humanoid", "driver_trouser_colors")[0]
		feet = Config.value("humanoid", "driver_sandal_color")
	if trouser_color.a > 0.0:
		trousers = trouser_color
	_build(look, skin, shirt, trousers, feet, towel)
	_build_animations()


## Plays a placeholder animation (see HumanoidAnimations for the names).
## `speed` scales its playback (e.g. to fit a time from the data file).
func play(anim_name: String, speed := 1.0) -> void:
	if not anim.has_animation(anim_name):
		push_warning("HumanoidRig: no animation '%s'" % anim_name)
		return
	var blend := _blend_time
	if no_blend.has(anim_name) or no_blend.has(anim.current_animation):
		blend = 0.0
	anim.play(anim_name, blend, speed)
	phone.visible = anim_name == "phone_call"


## Length of an animation in seconds (at speed 1).
func length_of(anim_name: String) -> float:
	return anim.get_animation(anim_name).length if anim.has_animation(anim_name) else 0.0


func current() -> String:
	return anim.current_animation


func _process(delta: float) -> void:
	# Head and neck turn towards the target, within a limit.
	var want := 0.0
	if look_target and is_instance_valid(look_target):
		var local := to_local(look_target.global_position)
		if Vector2(local.x, local.z).length() > 0.05:
			want = clampf(atan2(-local.x, -local.z), -_head_limit, _head_limit)
	_neck.rotation.y = lerp_angle(_neck.rotation.y, want, clampf(_head_speed * delta, 0.0, 1.0))

	# Injury look: slump forward, head droops, and a limp while moving.
	_slump.rotation.x = deg_to_rad(-_slump_deg * injury)
	_neck.rotation.x = deg_to_rad(-_droop_deg * injury)
	var moved := global_position - _last_position
	moved.y = 0.0
	_last_position = global_position
	var speed := moved.length() / delta if delta > 0.0 else 0.0
	if injury > 0 and speed > 0.3:
		_limp_phase += speed * delta * PI  # about one limp per step
		var dip := absf(sin(_limp_phase))
		_posture.position.y = -_limp_dip * injury * dip
		_posture.rotation.z = deg_to_rad(2.0 * injury) * sin(_limp_phase) * 0.5
	else:
		_posture.position.y = lerpf(_posture.position.y, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		_posture.rotation.z = lerpf(_posture.rotation.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))


# --- building the body ------------------------------------------------------

func _build(look: Look, skin: Color, shirt: Color, trousers: Color, feet: Color, towel: bool) -> void:
	var shirt_m := _material(shirt)
	var skin_m := _material(skin)
	var trouser_m := _material(trousers)
	var feet_m := _material(feet)
	var dark_m := _material(Color(0.12, 0.08, 0.06))

	_posture = Node3D.new()
	_posture.name = "Posture"
	add_child(_posture)
	body = _joint("body", _posture, Vector3(0, _hip_height, 0))
	var hips := _joint("hips", body, Vector3.ZERO)
	_piece(hips, PELVIS, Vector3(0, 0, 0), trouser_m)

	_slump = Node3D.new()
	_slump.name = "Slump"
	_slump.position = Vector3(0, 0.06, 0)
	hips.add_child(_slump)
	var spine := _joint("spine", _slump, Vector3.ZERO)
	_piece(spine, TORSO, Vector3(0, TORSO.y / 2.0, 0), shirt_m)
	if look == Look.DRIVER:
		# A pocket and a collar so the shirt reads as a shirt.
		_piece(spine, Vector3(0.1, 0.08, 0.02), Vector3(-0.1, 0.35, -0.125), _material(shirt.darkened(0.25)))
		_piece(spine, Vector3(0.24, 0.05, 0.05), Vector3(0, 0.46, -0.1), _material(shirt.darkened(0.2)))
	if towel:
		# Checked towel over the left shoulder, hanging down the chest.
		var towel_m := _material(Color(0.92, 0.92, 0.85))
		_piece(spine, Vector3(0.12, 0.04, 0.28), Vector3(-0.15, 0.49, 0), towel_m)
		_piece(spine, Vector3(0.12, 0.3, 0.03), Vector3(-0.15, 0.34, -0.135), towel_m)
		_piece(spine, Vector3(0.12, 0.03, 0.035), Vector3(-0.15, 0.26, -0.135), _material(Color(0.7, 0.2, 0.2)))

	_neck = Node3D.new()
	_neck.name = "Neck"
	_neck.position = Vector3(0, TORSO.y, 0)
	spine.add_child(_neck)
	_piece(_neck, NECK, Vector3(0, NECK.y / 2.0, 0), skin_m)
	var head := _joint("head", _neck, Vector3(0, NECK.y, 0))
	_piece(head, HEAD, Vector3(0, HEAD.y / 2.0, 0), skin_m)
	# Face: nose (shows which way he faces), eyes, hair; drivers get a moustache.
	_piece(head, Vector3(0.05, 0.07, 0.06), Vector3(0, 0.1, -0.13), skin_m)
	_piece(head, Vector3(0.04, 0.03, 0.02), Vector3(-0.05, 0.15, -0.115), dark_m)
	_piece(head, Vector3(0.04, 0.03, 0.02), Vector3(0.05, 0.15, -0.115), dark_m)
	_piece(head, Vector3(0.23, 0.06, 0.25), Vector3(0, HEAD.y, 0.01), dark_m)
	if look == Look.DRIVER:
		_piece(head, Vector3(0.12, 0.025, 0.02), Vector3(0, 0.07, -0.12), dark_m)

	for side in [-1, 1]:
		var s := "l_" if side < 0 else "r_"
		# Arms: short shirt sleeve over the upper arm, bare forearm, fist.
		var shoulder := _joint(s + "shoulder", spine, Vector3(side * (TORSO.x / 2.0 + UPPER_ARM.x / 2.0), TORSO.y - 0.06, 0))
		_piece(shoulder, UPPER_ARM, Vector3(0, -UPPER_ARM.y / 2.0, 0), shirt_m)
		var elbow := _joint(s + "elbow", shoulder, Vector3(0, -UPPER_ARM.y, 0))
		_piece(elbow, FOREARM, Vector3(0, -FOREARM.y / 2.0, 0), skin_m)
		var wrist := _joint(s + "wrist", elbow, Vector3(0, -FOREARM.y, 0))
		_piece(wrist, FIST, Vector3(0, -FIST.y / 2.0, 0), skin_m)
		_piece(wrist, Vector3(0.025, 0.06, 0.04), Vector3(side * -0.06, -0.05, -0.03), skin_m)  # thumb
		if side > 0:
			phone = _piece(wrist, Vector3(0.07, 0.13, 0.015), Vector3(0, -0.07, -0.065), dark_m)
			phone.visible = false
		# Legs: thigh, knee, shin, ankle, foot (sandal or shoe).
		var hip := _joint(s + "hip", hips, Vector3(side * 0.1, -0.04, 0))
		_piece(hip, THIGH, Vector3(0, -THIGH.y / 2.0, 0), trouser_m)
		var knee := _joint(s + "knee", hip, Vector3(0, -THIGH.y, 0))
		_piece(knee, SHIN, Vector3(0, -SHIN.y / 2.0, 0), trouser_m)
		var ankle := _joint(s + "ankle", knee, Vector3(0, -SHIN.y, 0))
		if look == Look.DRIVER:
			# Bare foot on a thin sandal sole, with a strap.
			_piece(ankle, Vector3(0.1, 0.05, 0.23), Vector3(0, -0.035, -0.05), skin_m)
			_piece(ankle, Vector3(0.12, 0.02, 0.27), Vector3(0, -0.07, -0.05), feet_m)
			_piece(ankle, Vector3(0.11, 0.02, 0.03), Vector3(0, -0.02, -0.1), feet_m)
		else:
			_piece(ankle, FOOT, Vector3(0, -0.05, -0.05), feet_m)


func _joint(joint_name: String, parent: Node3D, at: Vector3) -> Node3D:
	var j := Node3D.new()
	j.name = joint_name.to_pascal_case()
	j.position = at
	parent.add_child(j)
	joints[joint_name] = j
	return j


func _piece(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var key := "%s" % size
	if not _mesh_cache.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		_mesh_cache[key] = mesh
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh_cache[key]
	mi.material_override = material
	mi.position = at
	parent.add_child(mi)
	return mi


func _material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _material_cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		_material_cache[key] = m
	return _material_cache[key]


func _build_animations() -> void:
	for joint_name: String in joints:
		joint_paths[joint_name] = NodePath(String(get_path_to(joints[joint_name])))
	anim = AnimationPlayer.new()
	anim.name = "AnimationPlayer"
	add_child(anim)
	anim.root_node = anim.get_path_to(self)
	anim.add_animation_library("", HumanoidAnimations.library(joint_paths, Vector3(0, _hip_height, 0)))


func _ready() -> void:
	if anim and anim.current_animation == "":
		play("idle")
