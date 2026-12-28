class_name D33Poses
extends RefCounted
## Draft 33: what the people of the school do (clips of the library "sc"): write, listen, hand up (seated), pray (hands folded before the
## chest), teach, and Player 1's throw at the basket. Used by scripts/tools/make_school_crowd.gd (the light figures), D33Talk, D33Hoops.
##   D33Poses.give(rig); rig.play("sc/pray")

const TOPS := {
	"write1": {"spine": Vector3(0, 1, 0.16), "chest": Vector3(0, 1, 0.22), "neck": Vector3(0.02, 0.86, 0.5), "arm": [Vector3(0.3, -0.72, 0.62), Vector3(0.26, -0.7, 0.66)], "fore": [Vector3(-0.5, 0.05, 0.86), Vector3(-0.32, 0.06, 0.95)]},
	"write2": {"spine": Vector3(0, 1, 0.16), "chest": Vector3(0.02, 1, 0.24), "neck": Vector3(-0.03, 0.84, 0.54), "arm": [Vector3(0.3, -0.72, 0.62), Vector3(0.3, -0.7, 0.64)], "fore": [Vector3(-0.5, 0.05, 0.86), Vector3(-0.2, 0.06, 0.97)]},
	"hear1": {"spine": Vector3(0, 1, 0.05), "chest": Vector3(0, 1, 0.08), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.26, -0.78, 0.55), Vector3(0.26, -0.78, 0.55)], "fore": [Vector3(-0.55, 0.06, 0.82), Vector3(-0.6, 0.1, 0.8)]},
	"hear2": {"spine": Vector3(0, 1, 0.05), "chest": Vector3(0.03, 1, 0.08), "neck": Vector3(0.12, 1, 0.06), "arm": [Vector3(0.26, -0.78, 0.55), Vector3(0.26, -0.78, 0.55)], "fore": [Vector3(-0.55, 0.06, 0.82), Vector3(-0.6, 0.1, 0.8)]},
	"hand1": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(-0.06, 1, 0.0), "neck": Vector3(0, 1, 0.02), "arm": [Vector3(0.26, -0.78, 0.55), Vector3(0.3, 0.92, 0.2)], "fore": [Vector3(-0.55, 0.06, 0.82), Vector3(-0.05, 1, 0.08)]},
	"hand2": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(-0.04, 1, 0.0), "neck": Vector3(0, 1, 0.02), "arm": [Vector3(0.26, -0.78, 0.55), Vector3(0.36, 0.9, 0.24)], "fore": [Vector3(-0.55, 0.06, 0.82), Vector3(-0.14, 1, 0.12)]},
	"pray1": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, 0.02), "neck": Vector3(0, 0.95, 0.24), "arm": [Vector3(0.24, -0.9, 0.3), Vector3(0.24, -0.9, 0.3)], "fore": [Vector3(-0.98, 0.62, 0.5), Vector3(-0.98, 0.62, 0.5)]},
	"pray2": {"spine": Vector3(0, 1, 0.01), "chest": Vector3(0, 1, 0.04), "neck": Vector3(0, 0.93, 0.29), "arm": [Vector3(0.24, -0.9, 0.31), Vector3(0.24, -0.9, 0.31)], "fore": [Vector3(-0.98, 0.64, 0.5), Vector3(-0.98, 0.64, 0.5)]},
	"teach1": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(-0.04, 1, 0.0), "neck": Vector3(0.1, 1, 0.04), "arm": [Vector3(0.26, -1, 0.12), Vector3(0.62, -0.1, 0.12)], "fore": [Vector3(-0.3, -0.3, 0.9), Vector3(0.7, 0.62, 0.1)]},
	"teach2": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, 0.02), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.26, -1, 0.16), Vector3(0.4, -0.8, 0.35)], "fore": [Vector3(-0.2, 0.2, 0.95), Vector3(0.4, 0.3, 0.9)]},
	"hear3": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0, 1, 0.04), "arm": [Vector3(0.16, -1, 0.02), Vector3(0.16, -1, 0.03)], "fore": [Vector3(0.0, -1, 0.16), Vector3(0.0, -1, 0.18)]},
	"chat1": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0.02, 1, 0.01), "neck": Vector3(0.05, 1, 0.05), "arm": [Vector3(0.16, -1, 0.02), Vector3(0.2, -1, 0.14)], "fore": [Vector3(0.0, -1, 0.16), Vector3(-0.12, 0.05, 1)]},
	"chat2": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(-0.02, 1, 0.01), "neck": Vector3(-0.04, 1, 0.06), "arm": [Vector3(0.18, -1, 0.1), Vector3(0.22, -1, 0.12)], "fore": [Vector3(-0.1, -0.2, 1), Vector3(0.12, 0.1, 1)]},
	"ball1": {"spine": Vector3(0, 1, 0.04), "chest": Vector3(0, 1, 0.06), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.34, -0.62, 0.62), Vector3(0.3, -0.62, 0.62)], "fore": [Vector3(-0.42, 0.55, 0.75), Vector3(-0.36, 0.55, 0.75)]},
	"ball2": {"spine": Vector3(0, 1, 0.1), "chest": Vector3(0, 1, 0.12), "neck": Vector3(0, 1, -0.06), "arm": [Vector3(0.34, -0.72, 0.5), Vector3(0.3, -0.72, 0.5)], "fore": [Vector3(-0.42, 0.3, 0.85), Vector3(-0.36, 0.3, 0.85)]},
	"ball3": {"spine": Vector3(0, 1, -0.02), "chest": Vector3(0, 1, -0.02), "neck": Vector3(0, 1, -0.1), "arm": [Vector3(0.3, 0.62, 0.66), Vector3(0.24, 0.7, 0.62)], "fore": [Vector3(-0.38, 0.92, -0.05), Vector3(-0.3, 0.95, -0.1)]},
	"ball4": {"spine": Vector3(0, 1, 0.02), "chest": Vector3(0, 1, 0.03), "neck": Vector3(0, 1, -0.08), "arm": [Vector3(0.4, 0.4, 0.75), Vector3(0.14, 0.86, 0.5)], "fore": [Vector3(-0.1, 0.7, 0.7), Vector3(-0.04, 0.92, 0.36)]},
}
const CLIPS := {
	"write": [[0.0, "write1", "seat", [0, 0, 0]], [0.8, "write2", "seat", [1, 1, 0]], [1.6, "write1", "seat", [0, 0, 0]], [2.4, "write2", "seat", [1, -1, 0]], [3.2, "write1", "seat", [0, 0, 0]]],
	"hear": [[0.0, "hear1", "seat", [0, 0, 0]], [1.4, "hear2", "seat", [0, 3, 0]], [2.8, "hear1", "seat", [0, -2, 0]], [4.0, "hear1", "seat", [0, 0, 0]]],
	"hand": [[0.0, "hand1", "seat", [0, 0, 0]], [0.6, "hand2", "seat", [0, 2, 0]], [1.2, "hand1", "seat", [0, 0, 0]]],
	"pray": [[0.0, "pray1", "calm", [0, 0, 0]], [1.8, "pray2", "calm", [1, 0, 0]], [3.6, "pray1", "calm", [0, 0, 0]]],
	"teach": [[0.0, "teach2", "calm", [0, 0, 0]], [0.8, "teach1", "calm", [0, -6, 0]], [2.0, "teach1", "calm", [0, -8, 0]], [2.8, "teach2", "calm", [0, 0, 0]], [3.8, "teach2", "calm", [1, 4, 0]], [4.8, "teach2", "calm", [0, 0, 0]]],
	"chat": [[0.0, "hear3", "calm", [0, 0, 0]], [0.8, "chat1", "calm", [0, 3, 0]], [1.5, "chat2", "calm", [0, 0, 0]], [2.3, "chat1", "calm", [1, -2, 0]], [3.2, "hear3", "calm", [0, 0, 0]], [4.4, "hear3", "calm", [0, 3, 0]], [5.2, "hear3", "calm", [0, 0, 0]]],
	"hold": [[0.0, "ball1", "calm", [0, 0, 0]], [0.9, "ball1", "calm", [1, 0, 0]], [1.8, "ball1", "calm", [0, 0, 0]]],
	"throw": [[0.0, "ball1", "stand", [0, 0, 0]], [0.16, "ball2", "crouch", [4, 0, 0]], [0.36, "ball3", "stand", [-2, 0, 0]], [0.46, "ball4", "stand", [2, 0, 0]], [0.8, "ball4", "stand", [2, 0, 0]], [1.15, "ball1", "stand", [0, 0, 0]]],
}

const CALM := {"thigh": [Vector3(0.05, -1, 0.02), Vector3(0.06, -1, 0.0)], "shin": [Vector3(0.01, -1, -0.03), Vector3(0.01, -1, -0.05)]}      # upright, feet close

static var _lib: AnimationLibrary


static func give(rig: D4Rig) -> void:
	if _lib == null:
		_lib = AnimationLibrary.new()
		for k: String in CLIPS:
			var keys := []
			for e: Array in CLIPS[k]:
				var pose := (TOPS[e[1]] as Dictionary).duplicate()
				pose.merge(CALM if e[2] == "calm" else D21Moves.LEGS[e[2]] if D21Moves.LEGS.has(e[2]) else D20Capture.LEGS[e[2]])
				var named := "sc_%s_%s" % [e[1], e[2]]
				D19Moves.extra[named] = pose
				keys.append([e[0], named, e[3]])
			_lib.add_animation(k, D19Moves._clip(rig, keys, k != "throw"))
	D4Animations.more["sc"] = _lib
	if not rig.anim.has_animation_library("sc"):
		rig.anim.add_animation_library("sc", _lib)
