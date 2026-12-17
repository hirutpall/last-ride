class_name HumanoidAnimations
extends RefCounted
## Placeholder animations for HumanoidRig (Draft 3 GDD "Animations needed").
##
## Each animation is a few key poses; Godot's AnimationPlayer blends smoothly
## between them. A pose lists joint angles in degrees (x = swing forwards /
## backwards, y = twist, z = sideways). Joints not listed in a pose stand
## straight. Two extra keys move the whole body:
##   "body"      rotation of the whole body around the pelvis (falls, rolls)
##   "body_pos"  offset of the pelvis in metres (crouching, lying down)
## Signs: shoulder / hip +x = limb forwards; elbow +x = bend; knee -x = bend;
## spine -x = lean forwards; body +x = fall on the back, -x = on the face.
##
## Timing that the game sets (finisher 2 s, call 2 s, get-up 1 s) is authored
## at those lengths; the fight scales playback if the data file changes them.

## Every animation, in showcase order, with who uses it (GDD table).
const LIST := [
	["idle", "Drivers / Player 1: standing"],
	["walk", "All: walking"],
	["run", "Player 1: run"],
	["fight_idle", "All: fighting stance"],
	["circle", "Drivers: circling, waiting for a free attack slot"],
	["lunge", "Player 1: lunge to a target"],
	["punch_1", "Player 1: strike 1 (right jab)"],
	["punch_2", "Player 1: strike 2 (left hook)"],
	["punch_3", "Player 1: strike 3 (uppercut)"],
	["kick", "Player 1: strike 4 (front kick)"],
	["counter", "Player 1: counter (block, then retaliate)"],
	["dodge_roll", "Player 1: dodge roll"],
	["hit_light", "All: light hit reaction"],
	["hit_heavy", "All: heavy hit reaction"],
	["attack_windup", "Drivers: attack wind-up (counter icon shows)"],
	["attack_strike", "Drivers: attack strike"],
	["lunge_back", "Driver A: lunge back at Player 1"],
	["phone_call", "Driver A: the phone call"],
	["wobble", "Drivers: one strike from a knockdown"],
	["knockdown", "Drivers: knockdown fall"],
	["lying", "Drivers: lying on the ground"],
	["getup", "Drivers: getting up (1 s)"],
	["finisher", "Player 1: the finisher (2 s)"],
	["finisher_react", "Drivers: finisher reaction (2 s)"],
	["stunned", "Drivers: stunned during a finisher"],
	["defeated", "Player 1: defeated"],
	["sit_ride", "Player 1: sitting in the auto as a passenger"],
	["sit_drive", "Driver: sitting in the auto, hands on the handlebar"],
]

const JOINTS := ["body", "hips", "spine", "head",
	"l_shoulder", "l_elbow", "l_wrist", "r_shoulder", "r_elbow", "r_wrist",
	"l_hip", "l_knee", "l_ankle", "r_hip", "r_knee", "r_ankle"]


static func V(x: float, y := 0.0, z := 0.0) -> Vector3:
	return Vector3(x, y, z)


## `base` with some joints changed.
static func P(base: Dictionary, changes: Dictionary) -> Dictionary:
	return base.merged(changes, true)


## The same pose for the other side of the body.
static func M(pose: Dictionary) -> Dictionary:
	var out := {}
	for key: String in pose:
		var v: Vector3 = pose[key]
		var other := key
		if key.begins_with("l_"):
			other = "r_" + key.substr(2)
		elif key.begins_with("r_"):
			other = "l_" + key.substr(2)
		out[other] = V(-v.x, v.y, v.z) if key == "body_pos" else V(v.x, -v.y, -v.z)
	return out


## Every animation as {name: [length, loops, [[time, pose], ...]]}.
static func definitions() -> Dictionary:
	var stand := {"l_shoulder": V(0, 0, -5), "r_shoulder": V(0, 0, 5), "l_elbow": V(8), "r_elbow": V(8)}
	var guard := {"body_pos": V(0, -0.05, 0), "hips": V(0, 10, 0), "spine": V(-8, -10, 0), "head": V(5),
		"l_shoulder": V(45, 0, -18), "l_elbow": V(115), "r_shoulder": V(35, 0, 18), "r_elbow": V(120),
		"l_hip": V(18, 0, -4), "l_knee": V(-22), "l_ankle": V(4), "r_hip": V(-8, 0, 4), "r_knee": V(-18), "r_ankle": V(10)}

	var walk_a := {"l_hip": V(25), "l_knee": V(-8), "r_hip": V(-22), "r_knee": V(-35), "r_ankle": V(15),
		"l_shoulder": V(-18, 0, -5), "r_shoulder": V(20, 0, 5), "l_elbow": V(10), "r_elbow": V(25), "body_pos": V(0, -0.02, 0)}
	var walk_pass := {"l_hip": V(-5), "l_knee": V(-5), "r_hip": V(15), "r_knee": V(-50), "r_ankle": V(10),
		"l_shoulder": V(0, 0, -5), "r_shoulder": V(0, 0, 5), "l_elbow": V(15), "r_elbow": V(15), "body_pos": V(0, 0.01, 0)}
	var run_a := {"spine": V(-15), "head": V(8), "body_pos": V(0, -0.03, 0),
		"l_hip": V(50), "l_knee": V(-25), "r_hip": V(-35), "r_knee": V(-90), "r_ankle": V(20),
		"l_shoulder": V(-40, 0, -8), "r_shoulder": V(45, 0, 8), "l_elbow": V(80), "r_elbow": V(95)}
	var run_pass := {"spine": V(-15), "head": V(8), "body_pos": V(0, 0.04, 0),
		"l_hip": V(-5), "l_knee": V(-20), "r_hip": V(20), "r_knee": V(-100),
		"l_shoulder": V(0, 0, -8), "r_shoulder": V(0, 0, 8), "l_elbow": V(90), "r_elbow": V(90)}

	var lunge := {"spine": V(-30), "head": V(15), "body_pos": V(0, -0.18, 0),
		"l_hip": V(65), "l_knee": V(-70), "l_ankle": V(10), "r_hip": V(-35), "r_knee": V(-15), "r_ankle": V(25),
		"l_shoulder": V(70, 0, -15), "l_elbow": V(60), "r_shoulder": V(30, 0, 25), "r_elbow": V(110)}
	var jab_back := P(guard, {"hips": V(0, 25, 0), "r_shoulder": V(30, 0, 25), "r_elbow": V(135)})
	var jab := P(guard, {"hips": V(0, -25, 0), "spine": V(-12, -15, 0), "r_shoulder": V(88, 0, 8), "r_elbow": V(5),
		"l_hip": V(25), "r_hip": V(-15), "body_pos": V(0, -0.08, 0)})
	var hook_back := P(guard, {"hips": V(0, -20, 0), "l_shoulder": V(40, 0, -50), "l_elbow": V(90)})
	var hook := P(guard, {"hips": V(0, 40, 0), "spine": V(-10, 20, 0), "l_shoulder": V(85, 0, -25), "l_elbow": V(95)})
	var upper_low := P(guard, {"body_pos": V(0, -0.15, 0), "spine": V(-25, 15, 0), "r_shoulder": V(0, 0, 15), "r_elbow": V(100),
		"l_hip": V(35), "l_knee": V(-45), "r_hip": V(10), "r_knee": V(-40)})
	var upper := P(guard, {"body_pos": V(0, 0.02, 0), "hips": V(0, -20, 0), "spine": V(5, -20, 0), "head": V(-10),
		"r_shoulder": V(150, 0, 10), "r_elbow": V(70)})
	var kick_chamber := P(guard, {"r_hip": V(75), "r_knee": V(-100), "spine": V(5), "body_pos": V(0, 0.02, 0)})
	var kick := P(guard, {"r_hip": V(90), "r_knee": V(-5), "r_ankle": V(-20), "spine": V(18), "l_knee": V(-15)})
	var block := P(guard, {"l_shoulder": V(80, 0, -10), "l_elbow": V(100), "spine": V(5), "hips": V(0, 20, 0)})
	var tuck := {"body_pos": V(0, -0.45, 0), "body": V(-30), "spine": V(-60), "head": V(-30),
		"l_hip": V(110), "r_hip": V(110), "l_knee": V(-140), "r_knee": V(-140),
		"l_shoulder": V(60, 0, -10), "r_shoulder": V(60, 0, 10), "l_elbow": V(120), "r_elbow": V(120)}

	var hit_light := P(guard, {"spine": V(12, 8, 0), "head": V(-20, 10, 0), "body_pos": V(0, -0.06, 0),
		"l_shoulder": V(30, 0, -30), "r_shoulder": V(20, 0, 35), "l_elbow": V(70), "r_elbow": V(70)})
	var hit_heavy := {"spine": V(25, -15, 0), "head": V(-30, -15, 0), "body": V(8), "body_pos": V(0, -0.08, 0),
		"l_shoulder": V(-20, 0, -50), "r_shoulder": V(-10, 0, 55), "l_elbow": V(30), "r_elbow": V(40),
		"l_hip": V(25), "l_knee": V(-30), "r_hip": V(-20), "r_knee": V(-20)}
	var windup := P(guard, {"hips": V(0, 35, 0), "spine": V(8, 25, 0), "head": V(0, -25, 0), "body_pos": V(0, -0.06, 0),
		"r_shoulder": V(-20, 0, 75), "r_elbow": V(100), "l_shoulder": V(60, 0, -20), "l_hip": V(20), "r_hip": V(-20)})
	var swing := P(guard, {"hips": V(0, -35, 0), "spine": V(-22, -30, 0), "head": V(10), "body_pos": V(0, -0.1, 0),
		"r_shoulder": V(85, 0, -5), "r_elbow": V(15), "l_hip": V(35), "l_knee": V(-35), "r_hip": V(-25)})
	var call := P(stand, {"r_shoulder": V(25, 0, 40), "r_elbow": V(155), "head": V(0, 0, 12), "spine": V(0, -10, 0)})
	var wobble := P(guard, {"body": V(0, 0, 8), "spine": V(-18, 0, 6), "head": V(20, 0, 10), "body_pos": V(0, -0.1, 0),
		"l_knee": V(-35), "r_knee": V(-30), "l_shoulder": V(20, 0, -25), "r_shoulder": V(15, 0, 25), "l_elbow": V(60), "r_elbow": V(60)})
	var falling := {"body": V(35), "body_pos": V(0, -0.2, 0.1), "spine": V(-20), "head": V(-25),
		"l_shoulder": V(-60, 0, -40), "r_shoulder": V(-50, 0, 45), "l_hip": V(40), "r_hip": V(25), "l_knee": V(-40), "r_knee": V(-30)}
	var lie := {"body": V(90), "body_pos": V(0, -0.78, 0), "spine": V(-5), "head": V(-10, 0, 15),
		"l_shoulder": V(0, 0, -80), "r_shoulder": V(0, 0, 75), "l_elbow": V(20), "r_elbow": V(30),
		"l_hip": V(10, 0, -10), "r_hip": V(25, 0, 8), "l_knee": V(-20), "r_knee": V(-40)}
	var sit := {"body_pos": V(0, -0.76, 0), "spine": V(-15), "l_hip": V(85), "r_hip": V(75), "l_knee": V(-60), "r_knee": V(-30),
		"l_shoulder": V(-35, 0, -20), "r_shoulder": V(-35, 0, 20), "l_elbow": V(10), "r_elbow": V(10)}
	var crouch := {"body_pos": V(0, -0.45, 0), "spine": V(-35), "l_hip": V(100), "r_hip": V(60), "l_knee": V(-130), "r_knee": V(-90),
		"l_ankle": V(30), "r_ankle": V(30), "l_shoulder": V(40, 0, -15), "r_shoulder": V(30, 0, 15), "l_elbow": V(60), "r_elbow": V(60)}
	var body_blow := P(guard, {"hips": V(0, 30, 0), "spine": V(-25, 25, 0), "l_shoulder": V(70, 0, -10), "l_elbow": V(30), "body_pos": V(0, -0.12, 0)})
	var taunt := P(stand, {"spine": V(5), "head": V(-10), "l_shoulder": V(0, 0, -10), "r_shoulder": V(0, 0, 10)})
	var doubled := {"spine": V(-50), "head": V(-20), "body_pos": V(0, -0.12, 0), "l_shoulder": V(50, 0, -10), "r_shoulder": V(50, 0, 10),
		"l_elbow": V(90), "r_elbow": V(90), "l_hip": V(25), "r_hip": V(25), "l_knee": V(-30), "r_knee": V(-30)}
	var snapped := {"spine": V(20), "head": V(-35), "body": V(5), "body_pos": V(0, 0.02, 0),
		"l_shoulder": V(-30, 0, -50), "r_shoulder": V(-30, 0, 50)}
	var dazed := P(stand, {"spine": V(-10, 0, 5), "head": V(15, 20, 10), "body": V(0, 0, 4), "body_pos": V(0, -0.03, 0),
		"l_shoulder": V(10, 0, -10), "r_shoulder": V(10, 0, 10), "l_elbow": V(30), "r_elbow": V(30), "l_knee": V(-15), "r_knee": V(-15)})
	var kneel := {"body_pos": V(0, -0.42, 0), "spine": V(-25), "head": V(25), "l_knee": V(-90), "r_knee": V(-90),
		"l_shoulder": V(10, 0, -5), "r_shoulder": V(10, 0, 5)}
	var face_down := {"body": V(-90), "body_pos": V(0, -0.78, 0), "head": V(30, 0, 10),
		"l_shoulder": V(160, 0, -20), "r_shoulder": V(120, 0, 30), "l_elbow": V(20), "r_elbow": V(40), "l_hip": V(5), "r_hip": V(10), "r_knee": V(-20)}

	# Seated in the auto: pelvis on the seat (the rig stands that much lower),
	# thighs level, shins down.
	var seated := {"body_pos": V(0, -0.42, 0), "spine": V(4), "l_hip": V(88, 0, -6), "r_hip": V(88, 0, 6),
		"l_knee": V(-88), "r_knee": V(-88), "l_ankle": V(0), "r_ankle": V(0)}
	var ride := P(seated, {"l_shoulder": V(30, 0, -12), "r_shoulder": V(30, 0, 12), "l_elbow": V(55), "r_elbow": V(55)})
	var drive := P(seated, {"spine": V(-6), "head": V(4), "l_shoulder": V(62, 0, -14), "r_shoulder": V(62, 0, 14),
		"l_elbow": V(35), "r_elbow": V(35)})

	return {
		"sit_ride": [3.0, true, [[0.0, ride], [1.5, P(ride, {"head": V(-4, 12, 0), "body_pos": V(0, -0.425, 0)})]]],
		"sit_drive": [1.6, true, [[0.0, drive], [0.8, P(drive, {"body_pos": V(0, -0.425, 0), "spine": V(-8), "l_elbow": V(38)})]]],
		"idle": [2.0, true, [[0.0, stand], [1.0, P(stand, {"spine": V(-2), "head": V(-3), "body_pos": V(0, -0.01, 0),
				"l_shoulder": V(2, 0, -6), "r_shoulder": V(2, 0, 6)})]]],
		"walk": [1.0, true, [[0.0, walk_a], [0.25, walk_pass], [0.5, M(walk_a)], [0.75, M(walk_pass)]]],
		"run": [0.6, true, [[0.0, run_a], [0.15, run_pass], [0.3, M(run_a)], [0.45, M(run_pass)]]],
		"fight_idle": [1.0, true, [[0.0, guard], [0.5, P(guard, {"body_pos": V(0, -0.08, 0), "l_knee": V(-30), "r_knee": V(-26),
				"l_hip": V(22, 0, -4), "r_hip": V(-4, 0, 4)})]]],
		"circle": [1.0, true, [[0.0, guard], [0.25, P(guard, {"l_hip": V(18, 0, -18), "l_knee": V(-35), "body_pos": V(0, -0.03, 0)})],
				[0.5, guard], [0.75, P(guard, {"r_hip": V(-8, 0, 15), "r_knee": V(-35), "body_pos": V(0, -0.06, 0)})]]],
		"lunge": [0.4, false, [[0.0, guard], [0.15, lunge], [0.4, guard]]],
		"punch_1": [0.4, false, [[0.0, guard], [0.1, jab_back], [0.2, jab], [0.4, guard]]],
		"punch_2": [0.45, false, [[0.0, guard], [0.12, hook_back], [0.24, hook], [0.45, guard]]],
		"punch_3": [0.5, false, [[0.0, guard], [0.15, upper_low], [0.28, upper], [0.5, guard]]],
		"kick": [0.55, false, [[0.0, guard], [0.15, kick_chamber], [0.28, kick], [0.42, kick_chamber], [0.55, guard]]],
		"counter": [0.6, false, [[0.0, guard], [0.1, block], [0.25, block], [0.38, jab], [0.6, guard]]],
		"dodge_roll": [0.55, false, [[0.0, guard], [0.1, tuck], [0.25, P(tuck, {"body": V(-180), "body_pos": V(0, -0.5, 0)})],
				[0.4, P(tuck, {"body": V(-330)})], [0.55, P(guard, {"body": V(-360)})]]],
		"hit_light": [0.35, false, [[0.0, guard], [0.08, hit_light], [0.35, guard]]],
		"hit_heavy": [0.7, false, [[0.0, guard], [0.1, hit_heavy], [0.35, P(hit_heavy, {"spine": V(15, -5, 0)})], [0.7, guard]]],
		"attack_windup": [0.6, false, [[0.0, guard], [0.6, windup]]],
		"attack_strike": [0.4, false, [[0.0, windup], [0.13, swing], [0.4, guard]]],
		"lunge_back": [0.5, false, [[0.0, guard], [0.25, P(lunge, {"r_shoulder": V(-20, 0, 75), "r_elbow": V(100)})], [0.5, windup]]],
		"phone_call": [2.0, false, [[0.0, stand], [0.35, call], [0.8, P(call, {"l_shoulder": V(45, 0, -25), "l_elbow": V(70), "head": V(5, 0, 12)})],
				[1.2, P(call, {"l_shoulder": V(25, 0, -15), "l_elbow": V(40)})],
				[1.6, P(call, {"l_shoulder": V(50, 0, -30), "l_elbow": V(80), "head": V(-5, 0, 8)})], [2.0, call]]],
		"wobble": [1.2, true, [[0.0, wobble], [0.6, M(wobble)]]],
		"knockdown": [0.8, false, [[0.0, hit_heavy], [0.3, falling], [0.8, lie]]],
		"lying": [2.0, true, [[0.0, lie], [1.0, P(lie, {"spine": V(-8)})]]],
		"getup": [1.0, false, [[0.0, lie], [0.35, sit], [0.7, crouch], [1.0, guard]]],
		"finisher": [2.0, false, [[0.0, guard], [0.2, upper_low], [0.45, body_blow], [0.75, upper], [1.0, kick_chamber],
				[1.25, kick], [1.55, P(guard, {"body_pos": V(0, -0.12, 0), "spine": V(-10)})], [1.8, taunt], [2.0, guard]]],
		"finisher_react": [2.0, false, [[0.0, guard], [0.45, doubled], [0.75, snapped], [1.0, wobble], [1.25, falling],
				[1.7, lie], [2.0, lie]]],
		"stunned": [1.5, true, [[0.0, dazed], [0.75, M(dazed)]]],
		"defeated": [1.4, false, [[0.0, hit_heavy], [0.5, kneel], [1.4, face_down]]],
	}


## Builds the AnimationLibrary for a rig. `paths` maps joint name -> node
## path from the rig; `body_rest` is the pelvis position when standing.
static func library(paths: Dictionary, body_rest: Vector3) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var defs := definitions()
	for anim_name: String in defs:
		var def: Array = defs[anim_name]
		var length: float = def[0]
		var loops: bool = def[1]
		var keys: Array = (def[2] as Array).duplicate()
		if loops:
			keys.append([length, keys[0][1]])  # loop back smoothly to the first pose
		var a := Animation.new()
		a.length = length
		a.loop_mode = Animation.LOOP_LINEAR if loops else Animation.LOOP_NONE
		for joint: String in JOINTS:
			_add_track(a, NodePath(String(paths[joint]) + ":rotation"), keys, joint, Vector3.ZERO, true)
		_add_track(a, NodePath(String(paths["body"]) + ":position"), keys, "body_pos", body_rest, false)
		lib.add_animation(anim_name, a)
	return lib


static func _add_track(a: Animation, path: NodePath, keys: Array, key: String, rest: Vector3, degrees: bool) -> void:
	var t := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t, path)
	a.track_set_interpolation_type(t, Animation.INTERPOLATION_CUBIC)
	for k: Array in keys:
		var pose: Dictionary = k[1]
		var v: Vector3 = pose.get(key, Vector3.ZERO)
		if degrees:
			v = Vector3(deg_to_rad(v.x), deg_to_rad(v.y), deg_to_rad(v.z))
		a.track_insert_key(t, k[0], rest + v)
