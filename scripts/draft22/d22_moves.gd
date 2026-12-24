class_name D22Moves
extends RefCounted
## Draft 22: how he moves in the palace (library "pal"): bent low, seen from close behind.
## Made as D21Moves: a top half and legs for every key.

const LEGS := {
	"c1": {"thigh": [Vector3(0.2, -0.45, 0.9), Vector3(0.18, -0.95, 0.12)], "shin": [Vector3(0, -0.98, -0.2), Vector3(0.02, -0.35, -0.95)]},
	"c2": {"thigh": [Vector3(0.2, -0.62, 0.78), Vector3(0.18, -0.6, 0.8)], "shin": [Vector3(0, -0.72, -0.7), Vector3(0, -0.3, -0.95)]},
	"c3": {"thigh": [Vector3(0.18, -0.95, 0.12), Vector3(0.2, -0.45, 0.9)], "shin": [Vector3(0.02, -0.35, -0.95), Vector3(0, -0.98, -0.2)]},
	"c4": {"thigh": [Vector3(0.18, -0.6, 0.8), Vector3(0.2, -0.62, 0.78)], "shin": [Vector3(0, -0.3, -0.95), Vector3(0, -0.72, -0.7)]},
	"w1": {"thigh": [Vector3(0.09, -1, 0.1), Vector3(0.09, -1, 0.1)], "shin": [Vector3(0.0, -1, -0.07), Vector3(0.0, -1, -0.07)]},
	"w2": {"thigh": [Vector3(0.32, -1, 0.14), Vector3(0.16, -1, 0.1)], "shin": [Vector3(0.12, -1, -0.12), Vector3(0.08, -1, -0.08)]},
	"hang": {"thigh": [Vector3(0.1, -1, 0.3), Vector3(0.12, -1, 0.16)], "shin": [Vector3(0.0, -1, -0.15), Vector3(0.0, -1, -0.4)]},
	"hang2": {"thigh": [Vector3(0.1, -1, 0.18), Vector3(0.12, -1, 0.3)], "shin": [Vector3(0.0, -1, -0.38), Vector3(0.0, -1, -0.18)]},
	"sky": {"thigh": [Vector3(0.4, -1, -0.05), Vector3(0.42, -1, -0.12)], "shin": [Vector3(0.12, -0.6, -0.8), Vector3(0.12, -0.7, -0.7)]},
	"squat": {"thigh": [Vector3(0.36, -0.72, 0.62), Vector3(0.36, -0.72, 0.62)], "shin": [Vector3(-0.05, -0.92, -0.42), Vector3(-0.05, -0.92, -0.42)]},
	# A guard in cover: against a wall; low with his back against a thing, the knees up.
	"back": {"thigh": [Vector3(0.14, -1, 0.3), Vector3(0.12, -1, 0.12)], "shin": [Vector3(0.02, -1, -0.06), Vector3(0.02, -1, -0.1)]},
	"sit": {"thigh": [Vector3(0.26, 0.62, 0.78), Vector3(0.36, 0.3, 0.9)], "shin": [Vector3(0.0, -0.98, 0.1), Vector3(0.02, -0.96, -0.28)]},
	"floor": {"thigh": [Vector3(0.2, 0.74, 0.66), Vector3(0.28, 0.72, 0.68)], "shin": [Vector3(0.0, -0.84, 0.54), Vector3(0.0, -0.84, 0.54)]},
	# On his belly, the legs apart.
	"prone": {"hip": 0.15, "toes": true, "thigh": [Vector3(0.3, -1, 0.0), Vector3(0.36, -1, 0.02)], "shin": [Vector3(0.12, -1, 0.0), Vector3(0.1, -1, 0.0)]},
	"low": {"thigh": [Vector3(0.3, -0.3, 0.92), Vector3(0.3, -0.72, 0.55)], "shin": [Vector3(0.0, -0.95, -0.3), Vector3(0.02, -0.35, -0.95)]},
}
const TOPS := {
	# The friends on the tower: hands together for his foot, up with him, a hand down over the edge.
	"cup": {"spine": Vector3(0, 1, 0.55), "chest": Vector3(0, 1, 0.65), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.12, -1, 0.5), Vector3(0.12, -1, 0.5)], "fore": [Vector3(-0.4, -0.55, 0.85), Vector3(-0.4, -0.55, 0.85)]},
	"throw": {"spine": Vector3(0, 1, -0.08), "chest": Vector3(0, 1, -0.12), "neck": Vector3(0, 1, -0.35), "arm": [Vector3(0.18, 1, 0.45), Vector3(0.18, 1, 0.45)], "fore": [Vector3(-0.12, 1, 0.25), Vector3(-0.12, 1, 0.25)]},
	"reach": {"spine": Vector3(0, 0.6, 1), "chest": Vector3(0, 0.3, 1), "neck": Vector3(0, 0.5, 1), "arm": [Vector3(0.45, -0.7, 0.4), Vector3(0.05, -0.75, 0.8)], "fore": [Vector3(0.1, -1, 0.3), Vector3(0.0, -1, 0.45)]},
	"pull": {"spine": Vector3(0, 1, 0.35), "chest": Vector3(0, 1, 0.3), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.3, -0.7, 0.6), Vector3(0.12, -0.45, 0.7)], "fore": [Vector3(-0.2, -0.3, 1), Vector3(-0.05, -0.35, 1)]},
	# (The hands hang down towards the feet, the head is bent a little.)
	"creep_l": {"spine": Vector3(0, 1, 0.8), "chest": Vector3(0.06, 1, 1.05), "neck": Vector3(0, 0.85, 0.65), "arm": [Vector3(0.22, -1, 0.34), Vector3(0.24, -1, 0.02)], "fore": [Vector3(-0.04, -1, 0.42), Vector3(-0.02, -1, 0.2)]},
	"creep_r": {"spine": Vector3(0, 1, 0.8), "chest": Vector3(-0.06, 1, 1.05), "neck": Vector3(0, 0.85, 0.65), "arm": [Vector3(0.24, -1, 0.02), Vector3(0.22, -1, 0.34)], "fore": [Vector3(-0.02, -1, 0.2), Vector3(-0.04, -1, 0.42)]},
	"hand": {"spine": Vector3(0.09, 1, 0.7), "chest": Vector3(0.12, 1, 0.85), "neck": Vector3(0, 0.88, 0.5), "arm": [Vector3(0.1, -0.75, 0.62), Vector3(0.22, -1, 0.15)], "fore": [Vector3(0.05, 0.25, 1), Vector3(-0.04, -1, 0.35)]},
	"flat": {"spine": Vector3(0, 1, -0.1), "chest": Vector3(0, 1, -0.1), "neck": Vector3(0.12, 1, 0.05), "arm": [Vector3(0.13, -1, -0.02), Vector3(0.13, -1, -0.02)], "fore": [Vector3(0.0, -1, 0.1), Vector3(0.0, -1, 0.1)]},
	# Under the parachute: both hands up at the lines; falling: arms and legs spread.
	"lines": {"spine": Vector3(0, 1, 0.04), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.6, 0.8, 0.2), Vector3(0.6, 0.8, 0.2)], "fore": [Vector3(-0.2, 1, 0.12), Vector3(-0.2, 1, 0.12)]},
	"sky": {"spine": Vector3(0, 1, -0.12), "chest": Vector3(0, 1, -0.22), "neck": Vector3(0, 1, -0.35), "arm": [Vector3(1, 0.25, -0.1), Vector3(1, 0.3, -0.1)], "fore": [Vector3(0.35, 1, 0.1), Vector3(0.35, 1, 0.1)]},
	"rest": {"spine": Vector3(0.03, 1, 0.65), "chest": Vector3(0.03, 1, 0.85), "neck": Vector3(0, 0.88, 0.55), "arm": [Vector3(0.22, -1, 0.25), Vector3(0.22, -1, 0.15)], "fore": [Vector3(-0.04, -1, 0.38), Vector3(-0.04, -1, 0.3)]},
}
const CLIPS := {
	"cup": [[0.0, "cup", "squat", [0, 0, 0]], [0.6, "cup", "squat", [2, 0, 0]], [1.2, "cup", "squat", [0, 0, 0]]],
	"throw": [[0.0, "cup", "squat", [0, 0, 0]], [0.13, "throw", "w1", [0, 0, 0]], [2.0, "throw", "w1", [-2, 0, 0]], [2.4, "cup", "squat", [0, 0, 0]]],
	"reach": [[0.0, "reach", "low", [0, 0, 0]], [0.7, "reach", "low", [3, 0, 0]], [1.4, "reach", "low", [0, 0, 0]]],
	"pull": [[0.0, "reach", "low", [0, 0, 0]], [0.35, "pull", "low", [-8, 0, 0]], [2.0, "pull", "low", [-8, 0, 0]], [2.4, "reach", "low", [0, 0, 0]]],
	"creep": [[0.0, "creep_r", "c1", [0, 0, 0]], [0.2, "creep_r", "c2", [2, 0, 0]], [0.4, "creep_l", "c3", [0, 0, 0]], [0.6, "creep_l", "c4", [2, 0, 0]], [0.8, "creep_r", "c1", [0, 0, 0]]],
	"low": [[0.0, "rest", "low", [0, 0, 0]], [0.9, "rest", "low", [2, 2, 0]], [1.8, "rest", "low", [0, 0, 0]]],
	# In cover, the wall on his left ("_r" = on his right): waiting and going, a hand on it;
	# before high things upright with his back to them, stepping to his left ("_r" = right).
	"cover": [[0.0, "hand", "low", [0, 0, 0]], [1.0, "hand", "low", [2, 1, 0]], [2.0, "hand", "low", [0, 0, 0]]],
	"cover_go": [[0.0, "hand", "c1", [0, 0, 0]], [0.2, "hand", "c2", [2, 0, 0]], [0.4, "hand", "c3", [0, 0, 0]], [0.6, "hand", "c4", [2, 0, 0]], [0.8, "hand", "c1", [0, 0, 0]]],
	"hang": [[0.0, "lines", "hang", [0, 0, 0]], [1.3, "lines", "hang2", [0, 0, 0]], [2.6, "lines", "hang", [0, 0, 0]]],
	"sky": [[0.0, "sky", "sky", [0, 0, 0]], [0.4, "sky", "sky", [2, 2, 0]], [0.8, "sky", "sky", [0, 0, 0]]],
	"tall": [[0.0, "flat", "w1", [0, 0, 0]], [1.2, "flat", "w1", [1, 2, 0]], [2.4, "flat", "w1", [0, 0, 0]]],
	"tall_go": [[0.0, "flat", "w1", [0, 0, 0]], [0.28, "flat", "w2", [0, 0, 0]], [0.56, "flat", "w1", [0, 0, 0]]],
}
const PACE := {"creep": 2.1, "low": 1.0, "cover_go": 2.1, "tall_go": 1.1, "aim_go": 1.3, "shield_go": 0.8}

## Step 5, with the pistol (D22Pistol, D22Shield, D22Shootout). "aim": both hands on it (guards, Arjun),
## "one": only the right hand (Player 1), once for each of PITCHES (clips aim0 .. aim4, he points down .. up); "shield": his left arm round the guard,
## the pistol over that one's shoulder; "duck": a guard behind cover.
const PITCHES := [-36.0, -18.0, 0.0, 18.0, 36.0]
const GUN_TOPS := {
	"aim": {"spine": Vector3(0, 1, 0.12), "chest": Vector3(0, 1, 0.14), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(-0.16, -0.12, 1), Vector3(0.0, -0.1, 1)], "fore": [Vector3(-0.55, 0.06, 1), Vector3(0.02, 0.03, 1)]},
	"one": {"spine": Vector3(0, 1, 0.06), "chest": Vector3(0, 1, 0.08), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.2, -1, -0.04), Vector3(0.0, -0.1, 1)], "fore": [Vector3(0.02, -1, 0.28), Vector3(0.02, 0.03, 1)]},
	"ready": {"spine": Vector3(0, 1, 0.35), "chest": Vector3(0, 1, 0.45), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.12, -0.65, 0.75), Vector3(0.12, -0.65, 0.75)], "fore": [Vector3(-0.42, 0.1, 1), Vector3(-0.2, 0.08, 1)]},
	"wall": {"spine": Vector3(0, 1, -0.1), "chest": Vector3(0, 1, -0.1), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.14, -0.9, 0.42), Vector3(0.2, -0.95, 0.26)], "fore": [Vector3(-0.6, 0.6, 0.6), Vector3(-0.2, 0.95, 0.45)]},
	"tucked": {"spine": Vector3(0, 1, -0.14), "chest": Vector3(0, 1, -0.06), "neck": Vector3(0, 1, 0.14), "arm": [Vector3(0.16, -0.85, 0.5), Vector3(0.2, -0.9, 0.35)], "fore": [Vector3(-0.55, 0.25, 0.8), Vector3(-0.25, 0.4, 0.9)]},
	# A guard on his belly (his up is then ahead, his front the floor): propped on the elbows, aiming; the head down.
	"prone": {"spine": Vector3(0, 1, -0.22), "chest": Vector3(0, 1, -0.5), "neck": Vector3(0, 1, -0.62), "arm": [Vector3(0.12, 0.72, 0.7), Vector3(0.05, 0.75, 0.66)], "fore": [Vector3(-0.42, 1, -0.05), Vector3(-0.04, 1, 0.0)]},
	"prone_low": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, -0.12), "neck": Vector3(0, 1, -0.2), "arm": [Vector3(0.75, 0.55, 0.25), Vector3(0.6, 0.6, 0.25)], "fore": [Vector3(-0.6, 1, 0.0), Vector3(-0.35, 1, 0.0)]},
	"prone_up": {"spine": Vector3(0, 1, -0.3), "chest": Vector3(0.1, 1, -0.75), "neck": Vector3(0.1, 0.7, -1.0), "arm": [Vector3(0.9, 0.4, 0.3), Vector3(0.8, 0.5, 0.3)], "fore": [Vector3(0.3, 1, 0.2), Vector3(0.2, 1, 0.1)]},
	"prone_end": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0.3, 1, 0.05), "arm": [Vector3(1, 0.35, 0.1), Vector3(0.7, 0.8, 0.1)], "fore": [Vector3(0.2, 1, 0.0), Vector3(0.1, 1, 0.0)]},
	"over": {"spine": Vector3(0, 1, 0.65), "chest": Vector3(0, 1, 0.85), "neck": Vector3(0, 0.88, 0.5), "arm": [Vector3(0.22, -1, 0.25), Vector3(0.05, 0.75, 0.8)], "fore": [Vector3(-0.04, -1, 0.38), Vector3(-0.05, 0.12, 1)]},
	"grip": {"spine": Vector3(0, 1, -0.02), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0.12, 1, 0.12), "arm": [Vector3(0.1, 0.05, 1), Vector3(0.36, 0.16, 1)], "fore": [Vector3(-1, 0.1, 0.3), Vector3(0.0, 0.1, 1)]},
	"held": {"spine": Vector3(0, 1, -0.12), "chest": Vector3(0, 1, -0.18), "neck": Vector3(-0.1, 1, -0.12), "arm": [Vector3(0.45, -0.25, 0.9), Vector3(0.4, -1, 0.12)], "fore": [Vector3(-0.45, 1, -0.15), Vector3(0.05, -1, 0.3)]},
	"hurt": {"spine": Vector3(0, 1, 0.4), "chest": Vector3(0.12, 1, 0.55), "neck": Vector3(0, 1, 0.5), "arm": [Vector3(0.2, -0.7, 0.45), Vector3(0.5, -1, 0.1)], "fore": [Vector3(-0.9, -0.05, 0.5), Vector3(0, -1, 0.4)]},
}
const GUN_CLIPS := {
	"aim": [[0.0, "aim", "wide", [0, 0, 0]], [1.0, "aim", "wide", [1, 0, 0]], [2.0, "aim", "wide", [0, 0, 0]]],
	"one": [[0.0, "one", "wide", [0, 0, 0]], [1.0, "one", "wide", [1, 0, 0]], [2.0, "one", "wide", [0, 0, 0]]],
	"aim_go": [[0.0, "one", "w1", [2, 0, 0]], [0.28, "one", "w2", [2, 0, 0]], [0.56, "one", "w3", [2, 0, 0]], [0.84, "one", "w4", [2, 0, 0]], [1.12, "one", "w1", [2, 0, 0]]],
	"duck": [[0.0, "ready", "low", [0, 0, 0]], [0.8, "ready", "low", [2, 3, 0]], [1.6, "ready", "low", [0, 0, 0]]],
	# A guard in cover, his back to it, the gun up before his chest: upright, crouched (once for each height).
	"wall": [[0.0, "wall", "back", [-2, 0, 0]], [1.1, "wall", "back", [-1, 2, 0]], [2.2, "wall", "back", [-2, 0, 0]]],
	"crouch": [[0.0, "wall", "sit", [0, 0, 0]], [1.0, "wall", "sit", [2, 1, 0]], [2.0, "wall", "sit", [0, 0, 0]]],
	"prone": [[0.0, "prone", "prone", [90, 0, 0]], [0.9, "prone", "prone", [90, 2, 0]], [1.8, "prone", "prone", [90, 0, 0]]],
	"prone_low": [[0.0, "prone_low", "prone", [90, 0, 0]], [0.9, "prone_low", "prone", [90, -2, 0]], [1.8, "prone_low", "prone", [90, 0, 0]]],
	"prone_dead": [[0.0, "prone", "prone", [90, 0, 0]], [0.1, "prone_up", "prone", [88, 4, 0]], [0.34, "prone_end", "prone", [91, 6, 3]], [0.9, "prone_end", "prone", [90, 6, 2]]],
	"cover_blind": [[0.0, "over", "low", [0, 0, 0]], [0.5, "over", "low", [1, 0, 0]], [1.0, "over", "low", [0, 0, 0]]],
	"shield": [[0.0, "grip", "wide", [0, 0, 0]], [0.8, "grip", "wide", [-1, 2, 0]], [1.6, "grip", "wide", [0, 0, 0]]],
	"shield_go": [[0.0, "grip", "w1", [0, 0, 0]], [0.28, "grip", "w2", [0, 0, 1]], [0.56, "grip", "w3", [0, 0, 0]], [0.84, "grip", "w4", [0, 0, -1]], [1.12, "grip", "w1", [0, 0, 0]]],
	"shielded": [[0.0, "held", "wide", [-6, 0, 0]], [0.4, "held", "wide", [-7, 4, 0]], [0.8, "held", "wide", [-6, 0, 1]], [1.2, "held", "wide", [-7, -4, 0]], [1.6, "held", "wide", [-6, 0, 0]]],
	"shielded_go": [[0.0, "held", "w1", [-6, 0, 0]], [0.28, "held", "w2", [-6, 2, 0]], [0.56, "held", "w3", [-6, 0, 0]], [0.84, "held", "w4", [-6, -2, 0]], [1.12, "held", "w1", [-6, 0, 0]]],
	"hurt": [[0.0, "aim", "wide", [-6, 0, 0]], [0.12, "hurt", "wide", [8, 14, 0]], [0.5, "hurt", "wide", [6, 8, 0]], [0.8, "ready", "wide", [0, 0, 0]]],
}

## Cover of so many metres: for each its own clips "cover0" .. , bent so far that the head stays
## under it; the lowest first.
const HEIGHTS := [0.8, 0.95, 1.1, 1.3]
const UNDER := 0.05

static var _lib: AnimationLibrary


## The cover clip for a thing `high` metres high.
static func cover_clip(high: float, going: bool) -> String:
	var n := 0
	for i in HEIGHTS.size():
		if high >= HEIGHTS[i] - 0.02:
			n = i
	return "pal/cover%s%d" % ["_go" if going else "", n]


## A guard crouched with his back to a thing `high` metres high.
static func crouch_clip(high: float) -> String:
	return "pal/crouch" + cover_clip(high, false).right(1)


## The top of his head over the ground in a pose.
static func head(rig: D4Rig, named: String) -> float:
	var rot := D19Moves._pose(rig, named)
	var p := D19Moves._places(rig, rot, Quaternion.IDENTITY)
	var h := p[rig.skeleton.find_bone(D19Moves.B + "Head")]
	return D19Moves._ground(rig, rot, Quaternion.IDENTITY) + (h * Vector3(0, 0.2, 0)).y + 0.05


## Bends back and neck until the head is under `high`.
static func _bent(rig: D4Rig, top: String, legs: String, high: float, n: int) -> String:
	var named := "pal_%s_%s_%d" % [top, legs, n]
	var back := top == "tucked"  # (a guard with his back to it leans back on it, the chin down)
	var a := 0.0
	var b := 1.0
	for i in 9:
		var k := (a + b) / 2 if i < 8 else b
		var pose := ((TOPS[top] if TOPS.has(top) else GUN_TOPS[top]) as Dictionary).duplicate()
		pose.merge(D22Rush.close(LEGS[legs], 0.35) if legs == "low" else LEGS[legs])
		pose["spine"] = (pose["spine"] as Vector3).normalized().lerp((Vector3(0, 0.35, -1) if back else Vector3(0.08, 0.12, 1)).normalized(), k)
		pose["chest"] = (pose["chest"] as Vector3).normalized().lerp((Vector3(0, 0.6, -1) if back else Vector3(0.08, -0.2, 1)).normalized(), k)
		pose["neck"] = Vector3(0, 0.88, 0.5).normalized().lerp((Vector3(0, 0.55, 1) if back else Vector3(0, -0.15, 1)).normalized(), k)
		D19Moves.extra[named] = pose
		D19Moves._poses.erase(named)
		if head(rig, named) > high - UNDER:
			a = k
		else:
			b = k
	return named


static func _legs(named: String) -> Dictionary:
	return LEGS[named] if named in ["low", "back", "prone"] else D20Capture.LEGS[named]


## The arms (and a little of the back) turned up by so many degrees.
static func _raised(top: Dictionary, deg: float) -> Dictionary:
	var out := top.duplicate()
	var a := -deg_to_rad(deg)
	for k: String in ["arm", "fore"]:  # (an arm that hangs down stays down)
		out[k] = (top[k] as Array).map(func(v: Vector3) -> Vector3: return v if v.y < -0.9 else v.rotated(Vector3.RIGHT, a))
	for k: String in ["chest", "neck"]:
		out[k] = (top[k] as Vector3).rotated(Vector3.RIGHT, a * 0.35)
	return out


static func _gun_clips(rig: D4Rig) -> void:
	for k: String in GUN_CLIPS:
		if k in ["cover_blind", "crouch"]:
			for n in HEIGHTS.size():
				var down := k == "crouch" and n < 3  # behind a lower thing he sits down against it
				_lib.add_animation(k + str(n), D19Moves._clip(rig, (GUN_CLIPS[k] as Array).map(func(e: Array) -> Array: return [e[0], _bent(rig, "tucked" if down else e[1], "floor" if down else e[2], HEIGHTS[n], n), e[3]]), true))
			continue
		for n in (PITCHES.size() if k in ["aim", "one"] else 1):
			var keys := []
			for e: Array in GUN_CLIPS[k]:
				var pose := (GUN_TOPS[e[1]] as Dictionary).duplicate()
				if k in ["aim", "one"]:
					pose = _raised(pose, PITCHES[n] + 6.0)
				pose.merge(D22Rush.close(_legs(e[2])) if k == "one" else _legs(e[2]))
				var named := "gun_%s_%s_%d" % [e[1], e[2], n if k in ["aim", "one"] else 9]
				D19Moves.extra[named] = pose
				keys.append([e[0], named, e[3]])
			_lib.add_animation(k + (str(n) if k in ["aim", "one"] else ""), D19Moves._clip(rig, keys, k not in ["hurt", "prone_dead"]))


## The clip in which he points `pitch` (radians) up.
static func aim_clip(pitch: float, one := false) -> String:
	return ("pal/one%d" if one else "pal/aim%d") % clampi(roundi((rad_to_deg(pitch) - PITCHES[0]) / 18.0), 0, PITCHES.size() - 1)


static func give(rig: D4Rig) -> void:
	if _lib == null:
		_lib = AnimationLibrary.new()
		for k: String in CLIPS:
			var keys := []
			if k.begins_with("cover"):
				for n in HEIGHTS.size():
					var low := []
					for e: Array in CLIPS[k]:
						low.append([e[0], _bent(rig, e[1], e[2], HEIGHTS[n], n), e[3]])
					_lib.add_animation(k + str(n), D19Moves._clip(rig, low, true))
					_lib.add_animation("%s%d_r" % [k, n], D19Moves._clip(rig, low.map(D19Moves._other_way), true))
				continue
			for e: Array in CLIPS[k]:
				var pose := (TOPS[e[1]] as Dictionary).duplicate()
				pose.merge(D22Rush.close(LEGS[e[2]], 0.35) if k in ["low", "creep"] else LEGS[e[2]])
				var named := "pal_%s" % k + "_%s_%s" % [e[1], e[2]]
				D19Moves.extra[named] = pose
				keys.append([e[0], named, e[3]])
			_lib.add_animation(k, D19Moves._clip(rig, keys, true))
			if k.begins_with("tall"):
				_lib.add_animation(k + "_r", D19Moves._clip(rig, keys.map(D19Moves._other_way), true))
		_gun_clips(rig)
	D4Animations.more["pal"] = _lib
	if not rig.anim.has_animation_library("pal"):
		rig.anim.add_animation_library("pal", _lib)
