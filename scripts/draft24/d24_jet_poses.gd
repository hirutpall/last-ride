class_name D24JetPoses
extends RefCounted
## Draft 24: how he holds himself in the air (library "jet"), after the flying in the Iron Man films: head first with the
## arms swept back along the body, upright with the palms down, braking with the arms wide and the feet ahead, down on
## one knee and a fist. With the big jetpack he holds on to its two handles. Made as D22Moves (D19Moves._clip); which
## way up he is, D24Jet turns him itself.

const POSES := {
	"fly1": {"hip": 1.0, "toes": true, "spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, -0.1), "neck": Vector3(0, 1, -0.85), "arm": [Vector3(0.52, -1, -0.24), Vector3(0.52, -1, -0.24)], "fore": [Vector3(0.36, -1, -0.12), Vector3(0.36, -1, -0.12)],
			"thigh": [Vector3(0.08, -1, -0.04), Vector3(0.08, -1, 0.02)], "shin": [Vector3(0, -1, -0.06), Vector3(0, -1, -0.14)]},
	"fly2": {"hip": 1.0, "toes": true, "spine": Vector3(0.015, 1, 0.01), "chest": Vector3(0.02, 1, -0.08), "neck": Vector3(0, 1, -0.8), "arm": [Vector3(0.56, -1, -0.2), Vector3(0.49, -1, -0.27)], "fore": [Vector3(0.38, -1, -0.09), Vector3(0.33, -1, -0.14)],
			"thigh": [Vector3(0.09, -1, 0.02), Vector3(0.07, -1, -0.05)], "shin": [Vector3(0, -1, -0.15), Vector3(0, -1, -0.05)]},
	"dart": {"hip": 1.0, "toes": true, "spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, -0.04), "neck": Vector3(0, 1, -0.6), "arm": [Vector3(0.2, -1, 0.0), Vector3(0.2, -1, 0.0)], "fore": [Vector3(0.06, -1, 0.05), Vector3(0.06, -1, 0.05)],
			"thigh": [Vector3(0.04, -1, 0.0), Vector3(0.04, -1, 0.0)], "shin": [Vector3(0, -1, -0.03), Vector3(0, -1, -0.03)]},
	"skim": {"hip": 1.0, "toes": true, "spine": Vector3(0.05, 1, 0.0), "chest": Vector3(0.1, 1, -0.05), "neck": Vector3(0, 1, -0.8), "arm": [Vector3(0.5, -1, -0.22), Vector3(0.75, 0.05, 0.8)], "fore": [Vector3(0.36, -1, -0.12), Vector3(0.25, 0.1, 1)],
			"thigh": [Vector3(0.1, -1, -0.02), Vector3(0.08, -1, 0.1)], "shin": [Vector3(0, -1, -0.1), Vector3(0, -1, -0.3)]},
	"hover1": {"hip": 1.0, "spine": Vector3(0, 1, 0.02), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.62, -0.9, 0.0), Vector3(0.62, -0.9, 0.0)], "fore": [Vector3(0.42, -1, 0.16), Vector3(0.42, -1, 0.16)],
			"thigh": [Vector3(0.16, -1, 0.16), Vector3(0.14, -1, -0.05)], "shin": [Vector3(0, -1, -0.24), Vector3(0, -1, -0.16)]},
	"hover2": {"hip": 1.0, "spine": Vector3(0.02, 1, 0.03), "chest": Vector3(0.03, 1, 0.02), "neck": Vector3(-0.02, 1, 0.1), "arm": [Vector3(0.7, -0.85, 0.05), Vector3(0.58, -0.92, -0.04)], "fore": [Vector3(0.46, -1, 0.1), Vector3(0.38, -1, 0.2)],
			"thigh": [Vector3(0.15, -1, 0.1), Vector3(0.16, -1, 0.02)], "shin": [Vector3(0, -1, -0.18), Vector3(0, -1, -0.24)]},
	"rise": {"hip": 1.0, "spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, -0.05), "neck": Vector3(0, 1, -0.3), "arm": [Vector3(0.36, -1, 0.0), Vector3(0.36, -1, 0.0)], "fore": [Vector3(0.24, -1, 0.05), Vector3(0.24, -1, 0.05)],
			"thigh": [Vector3(0.08, -1, 0.0), Vector3(0.08, -1, 0.04)], "shin": [Vector3(0, -1, -0.04), Vector3(0, -1, -0.12)]},
	"brake1": {"hip": 1.0, "spine": Vector3(0, 1, -0.25), "chest": Vector3(0, 1, -0.12), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(1, -0.12, 0.5), Vector3(1, -0.12, 0.5)], "fore": [Vector3(0.7, 0.05, 0.75), Vector3(0.7, 0.05, 0.75)],
			"thigh": [Vector3(0.18, -0.85, 0.6), Vector3(0.18, -0.95, 0.4)], "shin": [Vector3(0, -1, 0.12), Vector3(0, -1, 0.0)]},
	"brake2": {"hip": 1.0, "spine": Vector3(0, 1, -0.2), "chest": Vector3(0.03, 1, -0.08), "neck": Vector3(0, 1, 0.26), "arm": [Vector3(1, -0.05, 0.45), Vector3(1, -0.2, 0.5)], "fore": [Vector3(0.75, 0.1, 0.7), Vector3(0.68, 0.0, 0.75)],
			"thigh": [Vector3(0.18, -0.9, 0.5), Vector3(0.18, -0.88, 0.5)], "shin": [Vector3(0, -1, 0.05), Vector3(0, -1, 0.08)]},
	"ball": {"hip": 1.0, "spine": Vector3(0, 1, 0.55), "chest": Vector3(0, 1, 0.9), "neck": Vector3(0, 1, 0.7), "arm": [Vector3(0.45, -0.75, 0.6), Vector3(0.45, -0.75, 0.6)], "fore": [Vector3(-0.1, -0.85, 0.6), Vector3(-0.1, -0.85, 0.6)],
			"thigh": [Vector3(0.12, 0.35, 1), Vector3(0.12, 0.35, 1)], "shin": [Vector3(0, -1, -0.45), Vector3(0, -1, -0.45)]},
	"star": {"hip": 1.0, "spine": Vector3(0, 1, -0.2), "chest": Vector3(0, 1, -0.3), "neck": Vector3(0, 1, -0.3), "arm": [Vector3(1, 0.25, 0.0), Vector3(1, 0.25, 0.0)], "fore": [Vector3(1, 0.2, 0.2), Vector3(1, 0.2, 0.2)],
			"thigh": [Vector3(0.4, -1, 0.0), Vector3(0.4, -1, 0.0)], "shin": [Vector3(0.1, -1, -0.25), Vector3(0.1, -1, -0.25)]},
	"plant": {"hip": 0.72, "spine": Vector3(0, 1, 0.35), "chest": Vector3(0, 1, 0.4), "neck": Vector3(0, 1, -0.2), "arm": [Vector3(0.9, -0.3, -0.3), Vector3(0.9, -0.3, -0.3)], "fore": [Vector3(0.6, -0.8, 0.0), Vector3(0.6, -0.8, 0.0)],
			"thigh": [Vector3(0.25, -0.5, 0.85), Vector3(0.25, -0.62, 0.75)], "shin": [Vector3(0, -1, -0.62), Vector3(0, -1, -0.5)]},
	"load": {"spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.32), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.6, -0.9, -0.2), Vector3(0.6, -0.9, -0.2)], "fore": [Vector3(0.35, -1, 0.1), Vector3(0.35, -1, 0.1)],
			"thigh": [Vector3(0.2, -0.85, 0.55), Vector3(0.2, -0.85, 0.5)], "shin": [Vector3(0, -1, -0.45), Vector3(0, -1, -0.42)]},
	# Down on one knee, the right fist in the ground, the left arm thrown back.
	"slam": {"spine": Vector3(0.05, 1, 0.75), "chest": Vector3(-0.1, 0.8, 1), "neck": Vector3(0, 1, 0.25), "arm": [Vector3(1, 0.25, -0.65), Vector3(0.12, -1, 0.35)], "fore": [Vector3(0.75, 0.45, -0.6), Vector3(-0.06, -1, 0.12)],
			"thigh": [Vector3(0.4, -0.2, 1), Vector3(0.22, -1, -0.12)], "shin": [Vector3(0.05, -1, -0.12), Vector3(0, -0.12, -1)]},
	"slam2": {"spine": Vector3(0.05, 1, 0.62), "chest": Vector3(-0.1, 0.9, 0.8), "neck": Vector3(0, 1, -0.05), "arm": [Vector3(0.9, 0.0, -0.6), Vector3(0.12, -1, 0.35)], "fore": [Vector3(0.7, 0.2, -0.5), Vector3(-0.06, -1, 0.12)],
			"thigh": [Vector3(0.4, -0.2, 1), Vector3(0.22, -1, -0.12)], "shin": [Vector3(0.05, -1, -0.12), Vector3(0, -0.12, -1)]},
	"stand": {"spine": Vector3(0, 1, 0.03), "chest": Vector3(0, 1, 0.04), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.3, -1, 0.0), Vector3(0.3, -1, 0.0)], "fore": [Vector3(0.12, -1, 0.2), Vector3(0.12, -1, 0.2)],
			"thigh": [Vector3(0.14, -1, 0.08), Vector3(0.14, -1, -0.04)], "shin": [Vector3(0, -1, -0.06), Vector3(0, -1, -0.08)]},
	# With the big jetpack: a hand on each handle, the legs hang.
	"pack1": {"hip": 1.0, "spine": Vector3(0, 1, 0.05), "chest": Vector3(0, 1, 0.06), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.42, -1, 0.05), Vector3(0.42, -1, 0.05)], "fore": [Vector3(0.05, -0.12, 1), Vector3(0.05, -0.12, 1)],
			"thigh": [Vector3(0.13, -1, 0.22), Vector3(0.12, -1, 0.06)], "shin": [Vector3(0, -1, -0.32), Vector3(0, -1, -0.4)]},
	"pack2": {"hip": 1.0, "spine": Vector3(0.02, 1, 0.06), "chest": Vector3(0.02, 1, 0.08), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.44, -1, 0.02), Vector3(0.4, -1, 0.08)], "fore": [Vector3(0.05, -0.08, 1), Vector3(0.05, -0.15, 1)],
			"thigh": [Vector3(0.13, -1, 0.1), Vector3(0.13, -1, 0.2)], "shin": [Vector3(0, -1, -0.4), Vector3(0, -1, -0.28)]},
	"packfly": {"hip": 1.0, "spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, -0.05), "neck": Vector3(0, 1, -0.7), "arm": [Vector3(0.42, -1, 0.1), Vector3(0.42, -1, 0.1)], "fore": [Vector3(0.05, 0.1, 1), Vector3(0.05, 0.1, 1)],
			"thigh": [Vector3(0.1, -1, 0.0), Vector3(0.1, -1, -0.08)], "shin": [Vector3(0, -1, -0.22), Vector3(0, -1, -0.12)]},
	# Flat on the ground after the fall.
	"splat": {"hip": 0.12, "toes": true, "spine": Vector3(0.12, 1, 0.0), "chest": Vector3(-0.15, 1, 0.0), "neck": Vector3(0.6, 1, 0.0), "arm": [Vector3(1, 0.55, 0.0), Vector3(1, -0.35, 0.0)], "fore": [Vector3(0.1, 1, 0.0), Vector3(0.6, -0.9, 0.0)],
			"thigh": [Vector3(0.55, -1, 0.0), Vector3(0.75, -0.6, 0.0)], "shin": [Vector3(-0.35, -1, 0.0), Vector3(-0.5, -1, 0.0)]},
}

const CLIPS := {
	"fly": [[0.0, "fly1", [0, 0, 0]], [0.22, "fly2", [1, 0, 1]], [0.4, "fly1", [-1, 0, -1]], [0.6, "fly2", [0, 0, -1]], [0.8, "fly1", [0, 0, 0]]],
	"dart": [[0.0, "dart", [0, 0, 0]], [0.5, "dart", [0, 0, 0]]],
	"skim": [[0.0, "skim", [0, 0, 0]], [0.3, "skim", [1, 1, 1]], [0.6, "skim", [0, 0, 0]]],
	"hover": [[0.0, "hover1", [0, 0, 0]], [0.55, "hover2", [2, 1, 2]], [1.1, "hover1", [0, -1, -2]], [1.6, "hover1", [0, 0, 0]]],
	"rise": [[0.0, "rise", [0, 0, 0]], [0.3, "rise", [1, 1, 0]], [0.6, "rise", [0, 0, 0]]],
	"brake": [[0.0, "brake1", [0, 0, 0]], [0.25, "brake2", [0, 0, 1]], [0.5, "brake1", [0, 0, 0]]],
	"ball": [[0.0, "ball", [0, 0, 0]], [0.5, "ball", [0, 0, 0]]],
	"star": [[0.0, "star", [0, 0, 0]], [0.5, "star", [0, 0, 0]]],
	"plant": [[0.0, "plant", [0, 0, 0]], [0.5, "plant", [0, 0, 0]]],
	"load": [[0.0, "stand", [0, 0, 0]], [0.28, "load", [0, 0, 0]], [0.6, "load", [2, 0, 0]]],
	"slam": [[0.0, "slam", [0, 0, 0]], [0.1, "slam", [3, 0, 0]], [0.55, "slam2", [0, 0, 0]], [0.95, "stand", [0, 0, 0]], [1.05, "stand", [0, 0, 0]]],
	"pack": [[0.0, "pack1", [0, 0, 0]], [0.6, "pack2", [2, 0, 1]], [1.2, "pack1", [0, 0, -1]], [1.7, "pack1", [0, 0, 0]]],
	"packfly": [[0.0, "packfly", [0, 0, 0]], [0.35, "packfly", [2, 1, 1]], [0.7, "packfly", [0, 0, 0]]],
	"splat": [[0.0, "splat", [90, 0, 0]], [0.5, "splat", [90, 0, 0]]],
}
const LOOPS := ["fly", "dart", "skim", "hover", "rise", "brake", "ball", "star", "plant", "pack", "packfly"]

static var _lib: AnimationLibrary


static func give(rig: D4Rig) -> void:
	if _lib == null:
		_lib = AnimationLibrary.new()
		for k: String in POSES:
			D19Moves.extra["jt_" + k] = POSES[k]
		for k: String in CLIPS:
			_lib.add_animation(k, D19Moves._clip(rig, (CLIPS[k] as Array).map(func(e: Array) -> Array: return [e[0], "jt_" + str(e[1]), e[2]]), k in LOOPS))
	if not rig.anim.has_animation_library("jet"):
		rig.anim.add_animation_library("jet", _lib)
