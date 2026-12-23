class_name D20Hurt
extends RefCounted
## Draft 21 fixes: a man flinches where he is hit ([d20_hurt]): head thrown back, to a side or
## up, a cave in the chest, doubled over from a blow in the belly, bent round his ribs, a leg
## struck away. Clips made by D19Moves (library "hurt"), seen from the man hit (he faces the
## blow). Which one: D20Contact.BLOWS, by the move that hit him.
##   D4Driver plays D20Hurt.clip(rig, move, usual) instead of hit_head / hit_body / hit_heavy.

const LEGS := {"thigh": [Vector3(0.2, -0.95, 0.5), Vector3(0.28, -0.95, -0.25)], "shin": [Vector3(0.02, -1, -0.2), Vector3(0.06, -0.95, -0.55)]}
const BACK_LEGS := {"thigh": [Vector3(0.18, -0.9, 0.62), Vector3(0.3, -0.85, -0.6)], "shin": [Vector3(0.0, -1, 0.0), Vector3(0.08, -0.85, -0.6)]}
const POSES := {
	"g": {"spine": Vector3(0, 1, 0.1), "chest": Vector3(0, 1, 0.16), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.4, -0.85, 0.5), Vector3(0.45, -0.85, 0.3)], "fore": [Vector3(-0.25, 0.65, 0.8), Vector3(-0.3, 0.75, 0.7)]},
	"back": {"spine": Vector3(0, 1, -0.2), "chest": Vector3(0, 1, -0.36), "neck": Vector3(0, 0.75, -0.75), "arm": [Vector3(0.7, -0.55, 0.45), Vector3(0.75, -0.5, 0.3)], "fore": [Vector3(0.1, 0.15, 1), Vector3(0.15, 0.3, 0.9)], "legs": 1},
	"up": {"hip": 1.0, "spine": Vector3(0, 1, -0.28), "chest": Vector3(0, 1, -0.5), "neck": Vector3(0, 0.35, -1), "arm": [Vector3(0.95, -0.2, 0.25), Vector3(0.95, -0.15, 0.1)], "fore": [Vector3(0.5, 0.0, 0.7), Vector3(0.6, 0.1, 0.5)], "legs": 1},
	"left": {"spine": Vector3(0.14, 1, -0.05), "chest": Vector3(0.3, 1, -0.06), "neck": Vector3(0.85, 0.75, -0.1), "arm": [Vector3(0.8, -0.6, 0.0), Vector3(0.25, -0.7, 0.7)], "fore": [Vector3(0.5, -0.3, 0.6), Vector3(-0.5, 0.35, 0.8)]},
	"down": {"spine": Vector3(0, 1, 0.35), "chest": Vector3(0, 1, 0.6), "neck": Vector3(0, 0.6, 1), "arm": [Vector3(0.6, -0.75, 0.3), Vector3(0.65, -0.7, 0.2)], "fore": [Vector3(0.0, -0.4, 0.9), Vector3(0.05, -0.3, 0.9)],
			"thigh": [Vector3(0.24, -0.72, 0.75), Vector3(0.3, -0.85, 0.1)], "shin": [Vector3(0.02, -1, -0.45), Vector3(0.06, -0.75, -0.85)]},
	"chest": {"spine": Vector3(0, 1, -0.05), "chest": Vector3(0, 1, 0.42), "neck": Vector3(0, 0.8, 0.85), "arm": [Vector3(0.5, -0.35, 0.95), Vector3(0.55, -0.4, 0.9)], "fore": [Vector3(0.1, -0.1, 1), Vector3(0.1, 0.0, 1)], "legs": 1},
	"belly": {"spine": Vector3(0, 1, 0.75), "chest": Vector3(0, 0.75, 1), "neck": Vector3(0, 0.75, 0.75), "arm": [Vector3(0.45, -0.85, 0.35), Vector3(0.5, -0.85, 0.3)], "fore": [Vector3(-0.75, -0.25, 0.55), Vector3(-0.7, -0.35, 0.6)],
			"thigh": [Vector3(0.2, -0.75, 0.75), Vector3(0.26, -0.9, 0.2)], "shin": [Vector3(0.0, -1, -0.4), Vector3(0.05, -0.85, -0.7)]},
	"side_l": {"spine": Vector3(0.34, 1, 0.12), "chest": Vector3(0.62, 1, 0.22), "neck": Vector3(0.1, 1, 0.3), "arm": [Vector3(0.12, -1, 0.2), Vector3(0.95, -0.2, 0.35)], "fore": [Vector3(-0.6, 0.1, 0.7), Vector3(0.2, 0.4, 0.8)]},
	"leg_l": {"spine": Vector3(-0.2, 1, 0.42), "chest": Vector3(-0.3, 1, 0.45), "neck": Vector3(0.1, 1, 0.1), "arm": [Vector3(0.95, 0.05, 0.3), Vector3(0.85, -0.45, 0.3)], "fore": [Vector3(0.6, 0.3, 0.5), Vector3(0.3, -0.4, 0.8)],
			"thigh": [Vector3(0.3, -0.9, -0.5), Vector3(0.35, -0.6, 0.8)], "shin": [Vector3(0.1, -0.3, -1), Vector3(0.0, -1, -0.35)]},
}
## [second, pose ("-" = the other way round), turn]
const CLIPS := {
	"back": [[0.0, "g", [0, 0, 0]], [0.07, "back", [-10, 6, 0]], [0.2, "back", [-13, 8, 0]], [0.45, "g", [-3, 3, 0]], [0.62, "g", [0, 0, 0]]],
	"up": [[0.0, "g", [0, 0, 0]], [0.08, "up", [-12, -6, 0]], [0.26, "up", [-17, -8, 0]], [0.52, "g", [-4, 0, 0]], [0.72, "g", [0, 0, 0]]],
	"left": [[0.0, "g", [0, 0, 0]], [0.07, "left", [0, 34, 0]], [0.2, "left", [2, 48, 0]], [0.46, "g", [0, 14, 0]], [0.64, "g", [0, 0, 0]]],
	"right": [[0.0, "g", [0, 0, 0]], [0.07, "-left", [0, -34, 0]], [0.2, "-left", [2, -48, 0]], [0.46, "g", [0, -14, 0]], [0.64, "g", [0, 0, 0]]],
	"down": [[0.0, "g", [0, 0, 0]], [0.08, "down", [6, 0, 0]], [0.24, "down", [9, 0, 0]], [0.52, "g", [4, 0, 0]], [0.7, "g", [0, 0, 0]]],
	"chest": [[0.0, "g", [0, 0, 0]], [0.08, "chest", [-6, 0, 0]], [0.24, "chest", [-3, 0, 0]], [0.5, "g", [4, 0, 0]], [0.68, "g", [0, 0, 0]]],
	"belly": [[0.0, "g", [0, 0, 0]], [0.08, "belly", [4, 0, 0]], [0.32, "belly", [8, 0, 0]], [0.58, "g", [8, 0, 0]], [0.76, "g", [0, 0, 0]]],
	"side_l": [[0.0, "g", [0, 0, 0]], [0.08, "side_l", [0, -16, 0]], [0.26, "side_l", [4, -22, 0]], [0.52, "g", [2, -6, 0]], [0.7, "g", [0, 0, 0]]],
	"side_r": [[0.0, "g", [0, 0, 0]], [0.08, "-side_l", [0, 16, 0]], [0.26, "-side_l", [4, 22, 0]], [0.52, "g", [2, 6, 0]], [0.7, "g", [0, 0, 0]]],
	"leg_l": [[0.0, "g", [0, 0, 0]], [0.08, "leg_l", [4, 14, 0]], [0.28, "leg_l", [8, 18, 0]], [0.56, "g", [4, 4, 0]], [0.76, "g", [0, 0, 0]]],
	"leg_r": [[0.0, "g", [0, 0, 0]], [0.08, "-leg_l", [4, -14, 0]], [0.28, "-leg_l", [8, -18, 0]], [0.56, "g", [4, -4, 0]], [0.76, "g", [0, 0, 0]]],
}

static var _lib: AnimationLibrary
## For tests: how often each was played.
static var counts := {}


static func on() -> bool:
	return Config.has_value("d20_hurt", "enabled") and bool(Config.value("d20_hurt", "enabled"))


static func give(rig: D4Rig) -> void:
	if _lib == null:
		for p: String in POSES:
			var pose: Dictionary = (POSES[p] as Dictionary).duplicate()
			if not pose.has("thigh"):
				pose.merge(BACK_LEGS if pose.has("legs") else LEGS)
			pose.erase("legs")
			D19Moves.extra["hu_" + p] = pose
		_lib = AnimationLibrary.new()
		for k: String in CLIPS:
			_lib.add_animation(k, D19Moves._clip(rig, (CLIPS[k] as Array).map(func(e: Array) -> Array:
				var n: String = e[1]
				return [e[0], ("-hu_" + n.substr(1)) if n.begins_with("-") else "hu_" + n, e[2]]), false))
		D4Animations.more["hurt"] = _lib
	if not rig.anim.has_animation_library("hurt"):
		rig.anim.add_animation_library("hurt", _lib)


## The flinch for `move` ("usual" if there is none for it).
static func clip(rig: D4Rig, move: String, usual: String) -> String:
	if not on():
		return usual
	var kind := ""
	if move.begins_with("hurt/"):
		kind = move.get_slice("/", 1)
	elif D20Contact.BLOWS.has(move):
		kind = D20Contact.BLOWS[move][2]
	elif usual == "hit_head":
		kind = ["back", "left", "right"].pick_random()
	elif usual == "hit_body":
		kind = ["belly", "chest"].pick_random()
	if not CLIPS.has(kind):
		return usual
	give(rig)
	counts[kind] = int(counts.get(kind, 0)) + 1
	return "hurt/" + kind
