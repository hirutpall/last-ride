class_name D21Moves
extends RefCounted
## Draft 21: the moves of the hangar (library "hg"): sneaking, sitting tied, the arm round the
## neck, the guards' rounds. Made as in D20Capture: a top half and legs for every key.
##   D21Moves.give(rig); rig.play("hg/sneak")

const LEGS := {
	"s1": {"thigh": [Vector3(0.14, -0.72, 0.7), Vector3(0.14, -0.95, -0.1)], "shin": [Vector3(0, -1, -0.3), Vector3(0.02, -0.62, -0.85)]},
	"s2": {"thigh": [Vector3(0.14, -0.88, 0.42), Vector3(0.14, -0.8, 0.5)], "shin": [Vector3(0, -0.9, -0.55), Vector3(0, -0.6, -0.9)]},
	"s3": {"thigh": [Vector3(0.14, -0.95, -0.1), Vector3(0.14, -0.72, 0.7)], "shin": [Vector3(0.02, -0.62, -0.85), Vector3(0, -1, -0.3)]},
	"s4": {"thigh": [Vector3(0.14, -0.8, 0.5), Vector3(0.14, -0.88, 0.42)], "shin": [Vector3(0, -0.6, -0.9), Vector3(0, -0.9, -0.55)]},
	"crouch": {"thigh": [Vector3(0.24, -0.72, 0.68), Vector3(0.26, -0.85, 0.3)], "shin": [Vector3(0.0, -0.92, -0.45), Vector3(0.02, -0.75, -0.75)]},
	"seat": {"hip": 0.56, "thigh": [Vector3(0.16, -0.06, 1), Vector3(0.16, -0.06, 1)], "shin": [Vector3(0.02, -1, -0.12), Vector3(0.02, -1, -0.12)]},
	"kneel": {"thigh": [Vector3(0.25, -0.45, 0.9), Vector3(0.2, -0.98, 0.05)], "shin": [Vector3(0, -1, -0.12), Vector3(0.0, -0.12, -1)]},
	"weak": {"thigh": [Vector3(0.2, -0.6, 0.8), Vector3(0.24, -0.62, 0.75)], "shin": [Vector3(0.05, -0.8, 0.35), Vector3(0.05, -0.85, 0.15)]},
	"flat": {"hip": 0.17, "thigh": [Vector3(0.2, -1, 0.04), Vector3(0.3, -0.92, 0.3)], "shin": [Vector3(0.05, -1, -0.02), Vector3(0, -0.9, -0.35)]},
}
const TOPS := {
	"sneak_l": {"spine": Vector3(0, 1, 0.5), "chest": Vector3(0.05, 1, 0.62), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.35, -0.8, 0.5), Vector3(0.4, -0.85, -0.1)], "fore": [Vector3(-0.1, 0.05, 1), Vector3(-0.1, -0.2, 0.9)]},
	"sneak_r": {"spine": Vector3(0, 1, 0.5), "chest": Vector3(-0.05, 1, 0.62), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.4, -0.85, -0.1), Vector3(0.35, -0.8, 0.5)], "fore": [Vector3(-0.1, -0.2, 0.9), Vector3(-0.1, 0.05, 1)]},
	"tied": {"spine": Vector3(0, 1, 0.06), "chest": Vector3(0, 1, 0.12), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.3, -0.85, -0.5), Vector3(0.3, -0.85, -0.5)], "fore": [Vector3(-0.55, -0.7, -0.25), Vector3(-0.55, -0.7, -0.25)]},
	"out_cold": {"spine": Vector3(0, 1, 0.25), "chest": Vector3(0.05, 1, 0.4), "neck": Vector3(0.1, 0.55, 1), "arm": [Vector3(0.3, -0.85, -0.5), Vector3(0.3, -0.85, -0.5)], "fore": [Vector3(-0.55, -0.7, -0.25), Vector3(-0.55, -0.7, -0.25)]},
	"strain": {"spine": Vector3(0.12, 1, 0.22), "chest": Vector3(0.2, 1, 0.3), "neck": Vector3(-0.1, 1, 0.1), "arm": [Vector3(0.45, -0.8, -0.5), Vector3(0.2, -0.85, -0.6)], "fore": [Vector3(-0.6, -0.55, -0.35), Vector3(-0.45, -0.75, -0.35)]},
	"free": {"spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.4), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.5, -0.7, 0.5), Vector3(0.5, -0.7, 0.5)], "fore": [Vector3(-0.5, 0.2, 0.8), Vector3(-0.5, 0.1, 0.8)]},
	"choke": {"spine": Vector3(0, 1, -0.1), "chest": Vector3(0, 1, -0.05), "neck": Vector3(-0.2, 1, 0.1), "arm": [Vector3(0.12, 0.12, 1), Vector3(0.12, 0.22, 1)], "fore": [Vector3(-0.75, 0.35, 0.35), Vector3(-1, 0.1, 0.25)]},
	"choke_low": {"spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.4), "neck": Vector3(-0.1, 1, 0.2), "arm": [Vector3(0.15, -0.3, 1), Vector3(0.12, -0.2, 1)], "fore": [Vector3(-0.6, 0.1, 0.5), Vector3(-0.9, 0.0, 0.35)]},
	"held": {"spine": Vector3(0, 1, -0.2), "chest": Vector3(0, 1, -0.3), "neck": Vector3(0, 1, -0.2), "arm": [Vector3(0.45, -0.25, 0.9), Vector3(0.45, -0.25, 0.9)], "fore": [Vector3(-0.45, 1, -0.15), Vector3(-0.45, 1, -0.15)]},
	"limp": {"spine": Vector3(0, 1, -0.35), "chest": Vector3(0, 1, -0.4), "neck": Vector3(0.3, 0.9, 0.35), "arm": [Vector3(0.3, -1, 0.1), Vector3(0.3, -1, 0.1)], "fore": [Vector3(0.05, -1, 0.2), Vector3(0.05, -1, 0.2)]},
	"asleep": {"spine": Vector3(0, 1, 0.02), "chest": Vector3(0, 1, 0), "neck": Vector3(0.35, 1, 0.05), "arm": [Vector3(1, -0.2, 0.0), Vector3(1, 0.4, 0.0)], "fore": [Vector3(0.8, 0.5, 0.15), Vector3(0.4, 1, 0.1)]},
	"use": {"spine": Vector3(0, 1, 0.15), "chest": Vector3(0, 1, 0.2), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.2, -0.5, 0.8), Vector3(0.05, -0.1, 1)], "fore": [Vector3(-0.2, 0.2, 1), Vector3(-0.1, 0.1, 1)]},
	"wind": {"spine": Vector3(0, 1, 0.1), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0, 1, 0.15), "arm": [Vector3(0.2, -0.1, 1), Vector3(0.8, 0.2, -0.7)], "fore": [Vector3(-0.1, 0.2, 1), Vector3(0.2, 0.9, -0.1)]},
	"toss": {"spine": Vector3(0, 1, 0.45), "chest": Vector3(0.05, 1, 0.55), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.5, -0.7, -0.2), Vector3(0.0, 0.1, 1)], "fore": [Vector3(0, -0.4, 0.8), Vector3(0, -0.05, 1)]},
	"round_l": {"spine": Vector3(0, 1, 0.02), "chest": Vector3(0, 1, 0.03), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.22, -1, 0.35), Vector3(0.2, -0.9, 0.3)], "fore": [Vector3(0, -0.85, 0.5), Vector3(-0.35, -0.35, 0.9)]},
	"round_r": {"spine": Vector3(0, 1, 0.02), "chest": Vector3(0, 1, 0.03), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.22, -1, -0.35), Vector3(0.2, -0.92, 0.22)], "fore": [Vector3(0.05, -1, 0.05), Vector3(-0.35, -0.38, 0.9)]},
	"look_l": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0.12, 1, 0.05), "arm": [Vector3(0.22, -1, 0.05), Vector3(0.2, -0.92, 0.25)], "fore": [Vector3(0.0, -1, 0.25), Vector3(-0.35, -0.38, 0.9)]},
	"wheel": {"spine": Vector3(0, 1, -0.05), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.15, -0.45, 0.9), Vector3(0.15, -0.45, 0.9)], "fore": [Vector3(-0.1, 0.3, 1), Vector3(-0.1, 0.3, 1)]},
}
## [second, top, legs, turn]; legs from here or from D20Capture.LEGS, tops too.
const CLIPS := {
	"sneak": [[0.0, "sneak_r", "s1", [0, 0, 0]], [0.24, "sneak_r", "s2", [2, 0, 0]], [0.48, "sneak_l", "s3", [0, 0, 0]], [0.72, "sneak_l", "s4", [2, 0, 0]], [0.96, "sneak_r", "s1", [0, 0, 0]]],
	"wait": [[0.0, "sneak_l", "crouch", [0, 0, 0]], [0.7, "sneak_l", "crouch", [3, 2, 0]], [1.4, "sneak_l", "crouch", [0, 0, 0]]],
	"run": [[0.0, "sneak_r", "r1", [4, 0, 0]], [0.14, "sneak_r", "r2", [4, 0, 0]], [0.28, "sneak_l", "r3", [4, 0, 0]], [0.42, "sneak_l", "r4", [4, 0, 0]], [0.56, "sneak_r", "r1", [4, 0, 0]]],
	"out": [[0.0, "out_cold", "seat", [0, 0, 0]], [0.9, "out_cold", "seat", [2, 0, 1]], [1.8, "out_cold", "seat", [0, 0, 0]]],
	"tied": [[0.0, "tied", "seat", [0, 0, 0]], [0.8, "tied", "seat", [2, 2, 0]], [1.6, "tied", "seat", [0, 0, 0]]],
	"wakes": [[0.0, "out_cold", "seat", [0, 0, 0]], [0.5, "out_cold", "seat", [0, 6, 0]], [1.1, "tied", "seat", [0, -4, 0]], [1.6, "tied", "seat", [0, 0, 0]]],
	"strain": [[0.0, "tied", "seat", [0, 0, 0]], [0.09, "strain", "seat", [2, 5, 0]], [0.2, "tied", "seat", [0, 0, 0]], [0.3, "tied", "seat", [0, 0, 0]]],
	"free": [[0.0, "strain", "seat", [0, 0, 0]], [0.25, "free", "seat", [0, 0, 0]], [0.6, "free", "seat", [10, 0, 0]], [0.95, "sneak_l", "crouch", [6, 0, 0]], [1.3, "sneak_l", "crouch", [0, 0, 0]]],
	"choke": [[0.0, "use", "crouch", [0, 0, 0]], [0.18, "choke", "wide", [-4, 0, 0]], [0.6, "choke", "wide", [-8, 5, 0]], [1.0, "choke", "wide", [-7, -5, 0]], [1.4, "choke", "wide", [-8, 3, 0]], [1.8, "choke_low", "crouch", [0, 0, 0]], [2.15, "choke_low", "kneel", [16, 0, 0]], [2.5, "sneak_l", "crouch", [0, 0, 0]]],
	"choked": [[0.0, "round_l", "stand", [0, 0, 0]], [0.18, "held", "wide", [-8, 0, 0]], [0.6, "held", "wide", [-12, 6, 0]], [1.0, "held", "crouch", [-11, -6, 0]], [1.4, "limp", "crouch", [-12, 3, 0]], [1.8, "limp", "weak", [-34, 0, 0]], [2.15, "asleep", "flat", [-84, 0, 0]], [2.5, "asleep", "flat", [-90, 0, 0]]],
	"asleep": [[0.0, "asleep", "flat", [-90, 0, 0]], [0.5, "asleep", "flat", [-90, 0, 0]]],
	"use": [[0.0, "sneak_l", "crouch", [0, 0, 0]], [0.25, "use", "stand", [0, 0, 0]], [0.8, "use", "stand", [4, 0, 0]], [1.1, "sneak_l", "crouch", [0, 0, 0]]],
	"toss": [[0.0, "sneak_l", "crouch", [0, 0, 0]], [0.16, "wind", "crouch", [-4, -24, 0]], [0.3, "toss", "crouch", [4, 24, 0]], [0.6, "sneak_l", "crouch", [0, 0, 0]]],
	"round": [[0.0, "round_r", "w1", [0, 0, 0]], [0.28, "round_r", "w2", [0, 0, 1]], [0.56, "round_l", "w3", [0, 0, 0]], [0.84, "round_l", "w4", [0, 0, -1]], [1.12, "round_r", "w1", [0, 0, 0]]],
	"watch": [[0.0, "look_l", "stand", [0, 0, 0]], [0.8, "look_l", "stand", [0, 3, 0]], [1.6, "look_l", "stand", [0, 0, 0]]],
	"search": [[0.0, "ready", "w1", [2, 0, 0]], [0.28, "ready", "w2", [2, 0, 0]], [0.56, "ready", "w3", [2, 0, 0]], [0.84, "ready", "w4", [2, 0, 0]], [1.12, "ready", "w1", [2, 0, 0]]],
	"alert": [[0.0, "ready", "wide", [0, 0, 0]], [0.8, "ready", "wide", [2, 0, 0]], [1.6, "ready", "wide", [0, 0, 0]]],
	"drive": [[0.0, "wheel", "seat", [0, 0, 0]], [0.3, "wheel", "seat", [1, 0, 2]], [0.6, "wheel", "seat", [0, 0, 0]]],
}
const LOOPS := ["sneak", "wait", "run", "out", "tied", "round", "watch", "search", "alert", "drive", "asleep"]
## Metres a second at which the feet stand still on the ground.
const PACE := {"sneak": 1.7, "run": 4.4, "round": 1.3, "search": 1.3}

static var _lib: AnimationLibrary


static func give(rig: D4Rig) -> void:
	if _lib == null:
		_lib = AnimationLibrary.new()
		for k: String in CLIPS:
			var keys := []
			for e: Array in CLIPS[k]:
				var pose := ((TOPS[e[1]] if TOPS.has(e[1]) else D20Capture.TOPS[e[1]]) as Dictionary).duplicate()
				pose.merge(LEGS[e[2]] if LEGS.has(e[2]) else D20Capture.LEGS[e[2]])
				var named := "hg_%s_%s" % [e[1], e[2]]
				D19Moves.extra[named] = pose
				keys.append([e[0], named, e[3]])
			_lib.add_animation(k, D19Moves._clip(rig, keys, k in LOOPS))
	D4Animations.more["hg"] = _lib
	if not rig.anim.has_animation_library("hg"):
		rig.anim.add_animation_library("hg", _lib)
