class_name D4Rig
extends Node3D
## The Draft 4 humanoid (GDD "Characters and models"): the blocky Draft 3
## look, built on the Mixamo skeleton so it plays the Mixamo animations
## (D4Animations).
##
## Each body piece (pelvis, belly, chest, head, upper arm, forearm, fist,
## thigh, shin, foot) is a box riding on a Mixamo bone. The three driver
## builds (D4Builds: Fat, Normal, Thin and tall) change the bone lengths
## (legs, torso, arms, shoulder and hip width) and the box sizes, never the
## bone names, so one animation set fits every body.
## Drivers: dark skin and a heavy moustache. Player 1 keeps the Draft 3 look.
##
##   var rig := D4Rig.new()
##   rig.build = D4Builds.Build.FAT          # before setup()
##   rig.setup(HumanoidRig.Look.DRIVER, khaki, towel, trousers)
##   rig.play("strike_jab")
##   rig.look_target = some_node             # head turns towards it
##
## The rig faces -Z like every Godot node (the Mixamo skeleton inside faces
## +Z and is turned round). Numbers: [d4_look], [d4_builds], [d4_animations].

const Look := HumanoidRig.Look
## Draft 3 piece sizes in metres (width, height, depth).
const PELVIS := HumanoidRig.PELVIS
const TORSO := HumanoidRig.TORSO
const NECK := HumanoidRig.NECK
const HEAD := HumanoidRig.HEAD
const UPPER_ARM := HumanoidRig.UPPER_ARM
const FOREARM := HumanoidRig.FOREARM
const FIST := HumanoidRig.FIST
const THIGH := HumanoidRig.THIGH
const SHIN := HumanoidRig.SHIN
const FOOT := HumanoidRig.FOOT
## The Mixamo Y Bot's hip height, ankle height and leg length, in metres.
const MIXAMO_HIP_HEIGHT := 1.0427
const ANKLE_HEIGHT := 0.086
const LEG_LENGTH := 0.889
## The Y Bot's shoulder bone length: the arm starts this far out.
const SHOULDER_START := 0.0457
const B := "mixamorig_"

## The driver's build (ignored for Player 1). Set before setup().
var build: int = D4Builds.Build.NORMAL
## The AnimationPlayer playing the Mixamo moves.
var anim: AnimationPlayer
var skeleton: Skeleton3D
## The head turns towards this (if set).
var look_target: Node3D
## How beaten up he looks: 0 = fresh, 4 = after four knockdowns. Adds a
## forward slump, a drooping head and a limp, on top of any animation.
var injury := 0
## Milestone 7: he is one strike from a knockdown and wobbles.
var wobble := false
var _wobble_t := 0.0
var _wobble_amount := 0.0
## The phone in his left hand (shown during "phone_call").
var phone: MeshInstance3D
## A node riding on each main bone, by Draft 3 joint name ("head",
## "r_wrist", "l_ankle", ...), for markers and hit points.
var joints := {}

var _posture: Node3D
var _pose: D4Pose
var _blend_time := 0.15
var _limp_dip := 0.025
var _limp_phase := 0.0
var _limp_y := 0.0
var _lean_z := 0.0  # the limp's side lean (the wobble sways on top of it)
## Every body box, for keeping the body on top of the ground.
var _pieces: Array[MeshInstance3D] = []
## Draft 19 parkour: he jumps or climbs (nothing keeps him on top of the ground,
## no shadow under his feet).
var in_air := false
## Draft 30 (D29Upright): what he plays instead of "idle" ("" = "idle" itself).
var stand_clip := ""
var stand_pace := 1.0
var foot_shift := 0.0  # Draft 28 (D28Limbs): metres his feet were put higher or lower on purpose
## Draft 19 M9: his loose falls (D19Ragdoll), once he has had one.
var ragdoll: D19Ragdoll
## His size next to a normal body (D4Builds.shape); all 1 for Player 1.
var size := {}
var _towel_color := Color(0.92, 0.92, 0.85)  # Draft 17
var _ground_lift := 0.0
var apart: D28Apart                # Draft 28: keeps him out of others (null = none)
var _last_position := Vector3.ZERO

static var _mesh_cache := {}
static var _material_cache := {}


## Builds the body. `look` picks the outfit; drivers can wear a towel and
## each has his own trouser colour.
func setup(look: Look, shirt: Color, towel := false, trouser_color := Color(0, 0, 0, 0)) -> void:
	_blend_time = Config.value("d4_animations", "blend_time")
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
		skin = Config.value("d4_look", "driver_skin_color")
	if trouser_color.a > 0.0:
		trousers = trouser_color
	_towel_color = Color(0.92, 0.92, 0.85)
	if look == Look.DRIVER and _d17_uniform():
		# Draft 17: every driver in khaki shirt and trousers, each with his own
		# towel colour (picked by his old trouser colour: A..F).
		var idx: int = (Config.value("humanoid", "driver_trouser_colors") as Array).find(trousers)
		var towels: Array = Config.value("d17_drivers", "towel_colors")
		_towel_color = towels[maxi(idx, 0) % towels.size()]
		shirt = Config.value("d17_drivers", "shirt")
		trousers = Config.value("d17_drivers", "trousers")
		towel = bool(Config.value("d17_drivers", "all_towels")) or towel
	var s := {"width": 1.0, "torso_width": 1.0, "depth": 1.0, "limbs": 1.0,
			"leg_length": 1.0, "torso_length": 1.0, "arm_length": 1.0}
	if look == Look.DRIVER:
		s = D4Builds.shape(D4Builds.Build.NORMAL if D27Cast.on() else build)  # (Draft 27: the real body has its own size)
	size = s
	_build_skeleton(s)
	_build_body(look, s, skin, shirt, trousers, feet, towel)
	if D19Clothes.on():  # Draft 19: cloth over the boxes, for everybody
		var worn := {"shirt": shirt, "trousers": trousers}
		if towel:
			worn.towel = _towel_color
		D19Clothes.outfit(self, "shirt", worn)
	_build_animations()
	if look == Look.DRIVER:  # Draft 27: a real body
		D27Cast.driver(self, maxi((Config.value("humanoid", "driver_trouser_colors") as Array).find(trouser_color), 0))


## Plays a move by name (see D4Animations.LIST). `speed` scales its playback.
## `from` (seconds into the clip) starts it part-way, and restarts it even
## if it is already playing (e.g. a second hit reaction).
static var _missed := {}


func play(anim_name: String, speed := 1.0, from := -1.0) -> void:
	if not anim.has_animation(anim_name):
		if not _missed.has(anim_name):  # (once: every line of it costs time)
			_missed[anim_name] = true
			push_warning("D4Rig: no animation '%s'" % anim_name)
		return
	if ragdoll and ragdoll.keeps(anim_name):
		return  # he lies as he fell
	if anim_name == "idle" and stand_clip != "":
		anim.play(stand_clip, _blend_time, speed * stand_pace)
	else:
		anim.play(anim_name, _blend_time, speed)
	if from >= 0.0:
		anim.seek(from, true)
	phone.visible = anim_name == "phone_call"


## Length of a move in seconds (at speed 1).
func length_of(anim_name: String) -> float:
	return anim.get_animation(anim_name).length if anim.has_animation(anim_name) else 0.0


func current() -> String:
	var now := anim.current_animation
	return "idle" if stand_clip != "" and now == stand_clip else now


func _ready() -> void:
	D19Look.shadow(self, Vector2(0.42, 0.42))  # Draft 19 M7
	add_to_group(D28Gaze.RIGS)
	D28Apart.of(self)  # Draft 28: nobody inside somebody else
	if anim and anim.current_animation == "":
		play("idle")


func _process(delta: float) -> void:
	# Head look and the injury slump / droop are applied on the skeleton by
	# D4Pose, after the animation.
	_pose.look_target = look_target
	_pose.injury = injury
	# Limp while moving, once beaten up.
	var moved := global_position - _last_position
	moved.y = 0.0
	_last_position = global_position
	if ragdoll and (ragdoll.holds() or ragdoll.state == "back"):
		_limp_y = 0.0
		_ground_lift = 0.0
		_posture.transform = Transform3D.IDENTITY
		return
	var speed := moved.length() / delta if delta > 0.0 else 0.0
	if injury > 0 and speed > 0.3:
		_limp_phase += speed * delta * PI  # about one limp per step
		_limp_y = -_limp_dip * injury * absf(sin(_limp_phase))
		_lean_z = deg_to_rad(2.0 * injury) * sin(_limp_phase) * 0.5
	else:
		_limp_y = lerpf(_limp_y, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		_lean_z = lerpf(_lean_z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
	_posture.rotation.z = _lean_z
	# Keep the body on top of the ground: lift it by however far the lowest
	# box has sunk (measured without the lift and the limp dip).
	var sunk := -(_lowest_point() - _posture.position.y)
	if apart and apart.in_heap and not in_air:      # Draft 41: from the clip, not from the limbs the others pushed aside
		_ground_lift = move_toward(_ground_lift, maxf(_posture.position.y - apart.low(), 0.0), delta * 0.8)
	else:
		_ground_lift = 0.0 if in_air else maxf(sunk, 0.0)
	if ragdoll and ragdoll.settle > 0.0:  # (he has just got up: no jump in height)
		ragdoll.settle -= delta
		_ground_lift *= 1.0 - clampf(ragdoll.settle / 0.3, 0.0, 1.0)
	_posture.position.y = _limp_y + _ground_lift
	# The wobble (Milestone 7): a slow sway, eased in and out.
	_wobble_amount = move_toward(_wobble_amount, 1.0 if wobble else 0.0, delta * 3.0)
	if _wobble_amount > 0.0:
		_wobble_t += delta
		var ang := deg_to_rad(float(Config.value("d4_cues", "wobble_angle"))) * _wobble_amount
		var w := TAU * float(Config.value("d4_cues", "wobble_rate")) * _wobble_t
		# (Draft 17 fix: set on top of the limp lean, not added up every frame,
		# which grew the sway to about 25 degrees at 60 fps.)
		_posture.rotation.z = _lean_z + ang * sin(w)
		_posture.rotation.x = ang * 0.5 * sin(w * 0.5)
	else:
		_posture.rotation.x = 0.0


# --- skeleton ---------------------------------------------------------------

## The Mixamo skeleton, with bone lengths fitted to the build.
func _build_skeleton(s: Dictionary) -> void:
	_posture = Node3D.new()
	_posture.name = "Posture"
	add_child(_posture)
	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	skeleton.rotation.y = PI  # Mixamo faces +Z; Godot nodes face -Z
	_posture.add_child(skeleton)

	var legs: float = s.leg_length
	var tl: float = s.torso_length
	var arms: float = s.arm_length
	var torso_half: float = TORSO.x * s.width * s.torso_width / 2.0
	var arm_thick: float = UPPER_ARM.x * s.limbs
	var hip_height := MIXAMO_HIP_HEIGHT + LEG_LENGTH * (legs - 1.0)
	for b: Array in D4Animations.bones():
		var i := skeleton.add_bone(b[0])
		if b[1] != "":
			skeleton.set_bone_parent(i, skeleton.find_bone(b[1]))
		var rest: Transform3D = b[2]
		var bone: String = String(b[0]).trim_prefix(B)
		match bone:
			"Hips":
				rest.origin.y = hip_height
			"Spine", "Spine1", "Spine2", "Neck":
				rest.origin *= tl
			"LeftLeg", "RightLeg", "LeftFoot", "RightFoot":
				rest.origin *= legs
			"LeftForeArm", "RightForeArm", "LeftHand", "RightHand":
				rest.origin *= arms
			"LeftUpLeg", "RightUpLeg":
				rest.origin.x = signf(rest.origin.x) * 0.1 * s.width
			"LeftArm", "RightArm":
				# Shoulders at the edge of the box torso, like Draft 3.
				rest.origin = rest.origin.normalized() * (torso_half + arm_thick / 2.0 - 0.02 - SHOULDER_START)
		skeleton.set_bone_rest(i, rest)
	skeleton.reset_bone_poses()
	# The hips' animated height scales with the legs (Mixamo keys are for Y Bot).
	skeleton.motion_scale = hip_height / MIXAMO_HIP_HEIGHT

	_pose = D4Pose.new()
	_pose.name = "Pose"
	skeleton.add_child(_pose)


func _rest(bone: String) -> Vector3:
	return skeleton.get_bone_global_rest(skeleton.find_bone(B + bone)).origin


## A node following `bone`; body pieces ride on these.
func _attach(bone: String, joint_name := "") -> BoneAttachment3D:
	var att := BoneAttachment3D.new()
	att.name = bone
	att.bone_name = B + bone
	skeleton.add_child(att)
	if joint_name != "":
		joints[joint_name] = att
	return att


# --- body pieces --------------------------------------------------------------

func _build_body(look: Look, s: Dictionary, skin: Color, shirt: Color, trousers: Color, feet: Color, towel: bool) -> void:
	var w: float = s.width
	var dp: float = s.depth
	var lb: float = s.limbs
	var tw: float = w * s.torso_width
	var shirt_m := _material(shirt)
	var skin_m := _material(skin)
	var trouser_m := _material(trousers)
	var feet_m := _material(feet)
	var dark_m := _material(Color(0.08, 0.06, 0.05) if look == Look.DRIVER else Color(0.12, 0.08, 0.06))

	# Pelvis, belly (lower torso) and chest. Skeleton space: +Z is the front.
	var hips := _attach("Hips", "hips")
	joints["body"] = hips
	var hip_y := _rest("Hips").y
	var spine_y := _rest("Spine").y
	var mid_y := _rest("Spine2").y
	var neck_y := _rest("Neck").y
	var depth: float = TORSO.z * dp
	var front := depth / 2.0
	_box(hips, Vector3(PELVIS.x * w, spine_y - hip_y + 0.12, PELVIS.z * dp), Vector3(0, (hip_y - 0.08 + spine_y + 0.04) / 2.0, 0), trouser_m)
	var belly := _attach("Spine1", "spine")
	_box(belly, Vector3(TORSO.x * tw * 0.97, mid_y - spine_y + 0.04, depth * 0.97), Vector3(0, (spine_y + mid_y) / 2.0, 0), shirt_m)
	if dp > 1.2:
		# Fat build: a rounded belly at the front of the lower shirt.
		_box(belly, Vector3(TORSO.x * tw * 0.8, (mid_y - spine_y) * 0.9, 0.08), Vector3(0, (spine_y + mid_y) / 2.0 - 0.03, front + 0.03), shirt_m)
	var chest := _attach("Spine2", "chest")
	_box(chest, Vector3(TORSO.x * tw, neck_y - mid_y + 0.03, depth), Vector3(0, (mid_y + neck_y) / 2.0, 0), shirt_m)
	if look == Look.DRIVER:
		# A pocket and a collar so the shirt reads as a shirt.
		_box(chest, Vector3(0.1, 0.08, 0.02), Vector3(0.1 * tw, neck_y - 0.12, front + 0.005), _material(shirt.darkened(0.25)))
		_box(chest, Vector3(0.24 * tw, 0.05, 0.05), Vector3(0, neck_y - 0.01, front - 0.02), _material(shirt.darkened(0.2)))
	if towel:
		# Checked towel over the left shoulder, hanging down the chest.
		var towel_m := _material(_towel_color)
		var tx := 0.15 * tw
		_box(chest, Vector3(0.12, 0.04, depth + 0.04), Vector3(tx, neck_y + 0.02, 0), towel_m)
		_box(chest, Vector3(0.12, 0.3, 0.03), Vector3(tx, neck_y - 0.13, front + 0.015), towel_m)
		_box(chest, Vector3(0.12, 0.03, 0.035), Vector3(tx, neck_y - 0.21, front + 0.015), _material(_towel_color.darkened(0.35) if _d17_uniform() else Color(0.7, 0.2, 0.2)))

	# Neck and head, with the face on the front.
	var neck := _attach("Neck", "neck")
	var head_at := _rest("Head")
	_limb(neck, _rest("Neck"), head_at + Vector3(0, 0.02, 0), NECK.x * maxf(lb, 1.0), NECK.z * maxf(lb, 1.0), skin_m)
	var head := _attach("Head", "head")
	var hy := head_at.y - 0.02  # the bottom of the head box
	var hz := head_at.z - 0.01
	_box(head, HEAD, Vector3(0, hy + HEAD.y / 2.0, hz), skin_m)
	_box(head, Vector3(0.05, 0.07, 0.06), Vector3(0, hy + 0.1, hz + 0.13), skin_m)  # nose
	for side in [-1, 1]:
		_box(head, Vector3(0.04, 0.03, 0.02), Vector3(side * 0.05, hy + 0.15, hz + 0.115), dark_m)  # eyes
	_box(head, Vector3(0.23, 0.06, 0.25), Vector3(0, hy + HEAD.y, hz - 0.01), dark_m)  # hair
	if look == Look.DRIVER:
		# Heavy moustache: a thick bar under the nose with drooping ends.
		var mw: float = Config.value("d4_look", "moustache_width")
		var mt: float = Config.value("d4_look", "moustache_thickness")
		var droop: float = Config.value("d4_look", "moustache_droop")
		var my := hy + 0.065
		_box(head, Vector3(mw, mt, 0.035), Vector3(0, my, hz + 0.125), dark_m)
		for side in [-1, 1]:
			_box(head, Vector3(0.03, droop, 0.03), Vector3(side * (mw / 2.0 - 0.012), my - droop / 2.0, hz + 0.125), dark_m)

	for side: String in ["Left", "Right"]:
		var lr := "l_" if side == "Left" else "r_"
		# Arms: short shirt sleeve over the upper arm, bare forearm, fist.
		var upper := _attach(side + "Arm", lr + "shoulder")
		_limb(upper, _rest(side + "Arm"), _rest(side + "ForeArm"), UPPER_ARM.x * lb, UPPER_ARM.z * lb, shirt_m, 0.03)
		var fore := _attach(side + "ForeArm", lr + "elbow")
		_limb(fore, _rest(side + "ForeArm"), _rest(side + "Hand"), FOREARM.x * lb, FOREARM.z * lb, skin_m, 0.02)
		var hand := _attach(side + "Hand", lr + "wrist")
		var dir := (_rest(side + "Hand") - _rest(side + "ForeArm")).normalized()
		var wrist := _rest(side + "Hand")
		_limb(hand, wrist, wrist + dir * FIST.y, FIST.x * maxf(lb, 1.0), FIST.z * maxf(lb, 1.0), skin_m)
		if side == "Left":  # the Mixamo phone call holds it to the left ear
			phone = _box(hand, Vector3(0.13, 0.015, 0.07), wrist + dir * 0.07 + Vector3(0, -0.065, 0), dark_m)
			phone.visible = false
		# Legs: thigh, shin, foot (bare foot on a sandal, or a shoe).
		var thigh := _attach(side + "UpLeg", lr + "hip")
		_limb(thigh, _rest(side + "UpLeg") + Vector3(0, 0.04, 0), _rest(side + "Leg"), THIGH.x * lb, THIGH.z * lb, trouser_m)
		var shin := _attach(side + "Leg", lr + "knee")
		_limb(shin, _rest(side + "Leg"), _rest(side + "Foot") + Vector3(0, -0.03, 0), SHIN.x * lb, SHIN.z * lb, trouser_m)
		var foot := _attach(side + "Foot", lr + "ankle")
		var ankle := _rest(side + "Foot")
		var fz := ankle.z + 0.05
		if look == Look.DRIVER:
			_box(foot, Vector3(0.1, 0.05, 0.23), Vector3(ankle.x, ankle.y - 0.05, fz), skin_m)
			_box(foot, Vector3(0.12, 0.02, 0.27), Vector3(ankle.x, ankle.y - 0.085, fz), feet_m)
			_box(foot, Vector3(0.11, 0.02, 0.03), Vector3(ankle.x, ankle.y - 0.03, fz + 0.05), feet_m)
		else:
			_box(foot, FOOT, Vector3(ankle.x, ankle.y - 0.065, fz), feet_m)


## A box of `size` centred at `at` (skeleton space, rest pose), riding on
## the bone that `parent` follows.
func _box(parent: BoneAttachment3D, size: Vector3, at: Vector3, material: Material, basis := Basis.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(size)
	mi.material_override = material
	var bone_rest := skeleton.get_bone_global_rest(skeleton.find_bone(parent.bone_name))
	mi.transform = bone_rest.affine_inverse() * Transform3D(basis, at)
	_pieces.append(mi)
	parent.add_child(mi)
	return mi


## A box from `a` to `b` (skeleton space, rest pose), `extend` metres longer
## at both ends so joints don't show gaps when they bend.
func _limb(parent: BoneAttachment3D, a: Vector3, b: Vector3, thick_x: float, thick_z: float, material: Material, extend := 0.0) -> MeshInstance3D:
	var y := (b - a).normalized()
	var z := Vector3.BACK.slide(y)  # +Z, the front
	if z.length() < 0.5:
		z = Vector3.UP.slide(y)
	z = z.normalized()
	var x := y.cross(z).normalized()
	z = x.cross(y)
	return _box(parent, Vector3(thick_x, a.distance_to(b) + extend * 2.0, thick_z), (a + b) / 2.0, material, Basis(x, y, z))


func _mesh(size: Vector3) -> BoxMesh:
	var key := "%s" % size
	if not _mesh_cache.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		_mesh_cache[key] = mesh
	return _mesh_cache[key]


func _material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _material_cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		if not color.is_equal_approx(Config.value("humanoid", "skin_color")):
			D19Look.surface(m, "cloth")  # Draft 19 M7
		_material_cache[key] = m
	return _material_cache[key]


func _build_animations() -> void:
	anim = AnimationPlayer.new()
	anim.name = "AnimationPlayer"
	add_child(anim)
	anim.root_node = anim.get_path_to(_posture)
	anim.add_animation_library("", D4Animations.library())


## How far the lowest body box is below this rig's feet level (metres;
## negative = sunk into the ground). The Mixamo poses are made for a slimmer
## body, so lying, crouching or kicking can push our boxes into the ground.
func _lowest_point() -> float:
	var low := INF
	for p in _pieces:
		if p.visible:
			low = minf(low, (p.global_transform * p.get_aabb()).position.y)
	return low - global_position.y - foot_shift


# --- seated in the auto -------------------------------------------------------

## Sits him in the auto: `kind` "drive" (hands on the handlebar) or "ride"
## (the passenger, hands on his thighs). Draft 4 has no Mixamo sitting
## clip, so the pose is made here from "idle"'s first frame with the legs
## and arms turned to point where [d4_seated] says. Place the rig with
## seated_hip_height() so his hips rest on the seat.
func sit(kind: String) -> void:
	var clip := "seat/sit_" + kind
	if not anim.has_animation(clip):
		if not anim.has_animation_library("seat"):
			anim.add_animation_library("seat", AnimationLibrary.new())
		anim.get_animation_library("seat").add_animation("sit_" + kind, _seated_clip(kind))
	play(clip)


## Height of his hips above the rig's origin when seated (metres).
func seated_hip_height() -> float:
	var idle := anim.get_animation("idle")
	for t in idle.get_track_count():
		if idle.track_get_type(t) == Animation.TYPE_POSITION_3D and String(idle.track_get_path(t)).ends_with(B + "Hips"):
			return (idle.track_get_key_value(t, 0) as Vector3).y * skeleton.motion_scale
	return MIXAMO_HIP_HEIGHT * skeleton.motion_scale


func _seated_clip(kind: String) -> Animation:
	var idle := anim.get_animation("idle")
	var real := kind == "drive" and D27Traffic.on()  # Draft 27: his hands reach the realistic handlebar
	var c := func(k: String) -> Vector3: return Config.value("d30_bar" if k.begins_with("steer_") or k.begins_with("spread_") else "d27_traffic" if real and k in ["drive_upper_arm", "drive_forearm"] else "d4_seated", k)
	# Every bone's rotation in idle's first frame.
	var rot := {}
	for t in idle.get_track_count():
		if idle.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			rot[String(idle.track_get_path(t)).get_slice(":", 1)] = idle.track_get_key_value(t, 0)
	if kind in ["steer", "spread"]:      # Draft 30.2 (D29Bar): straight from the rest pose, "idle" stands askew
		for bone: String in rot:
			rot[bone] = skeleton.get_bone_rest(skeleton.find_bone(bone)).basis.get_rotation_quaternion()
	# Where each limb bone should point, in his own frame (x = his left,
	# y = up, z = forward); the numbers are for his left side.
	# Sit up straight first (the legs and arms are aimed after, so they hang
	# off the straightened body).
	_aim_bone(rot, B + "Hips", B + "Spine", c.call(kind + "_spine").normalized())
	_aim_bone(rot, B + "Spine", B + "Spine1", c.call(kind + "_spine").normalized())
	_aim_bone(rot, B + "Spine1", B + "Spine2", c.call(kind + "_spine").normalized())
	var aims := [["UpLeg", "Leg", c.call("thigh")], ["Leg", "Foot", c.call("shin")],
			["Foot", "ToeBase", c.call("foot")],
			["Arm", "ForeArm", c.call(kind + "_upper_arm")], ["ForeArm", "Hand", c.call(kind + "_forearm")]]
	for side in ["Left", "Right"]:
		for a: Array in aims:
			var aim: Vector3 = a[2]
			if side == "Right":
				aim.x = -aim.x
			_aim_bone(rot, B + side + a[0], B + side + a[1], aim.normalized())
	var out := Animation.new()
	out.length = 1.0
	out.loop_mode = Animation.LOOP_LINEAR
	for t in idle.get_track_count():
		var type := idle.track_get_type(t)
		if type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_POSITION_3D:
			continue
		var path := idle.track_get_path(t)
		var bone := String(path).get_slice(":", 1)
		var value: Variant = idle.track_get_key_value(t, 0)
		if type == Animation.TYPE_ROTATION_3D:
			value = rot[bone]
		elif bone == B + "Hips":
			value = Vector3(0.0, (value as Vector3).y, 0.0)  # straight above his feet
		var n := out.add_track(type)
		out.track_set_path(n, path)
		out.track_insert_key(n, 0.0, value)
	return out


## Turns `bone` (in `rot`, bone name -> local rotation) so the way to its
## child `toward` points along `aim` (in the skeleton's frame).
func _aim_bone(rot: Dictionary, bone: String, toward: String, aim: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var child := skeleton.find_bone(toward)
	if i < 0 or child < 0:
		return
	var parent := Basis.IDENTITY
	var p := skeleton.get_bone_parent(i)
	while p >= 0:
		parent = Basis(rot.get(skeleton.get_bone_name(p), skeleton.get_bone_rest(p).basis.get_rotation_quaternion())) * parent
		p = skeleton.get_bone_parent(p)
	var local: Quaternion = rot.get(bone, skeleton.get_bone_rest(i).basis.get_rotation_quaternion())
	var bone_basis := parent * Basis(local)
	var now := (bone_basis * skeleton.get_bone_rest(child).origin).normalized()
	var turn := Quaternion(now, aim)
	rot[bone] = (parent.inverse() * Basis(turn) * bone_basis).get_rotation_quaternion()


## Draft 17 ([d17_drivers]): the khaki uniform and coloured towels.
static func _d17_uniform() -> bool:
	return Config.has_value("d17_drivers", "enabled") and bool(Config.value("d17_drivers", "enabled"))
