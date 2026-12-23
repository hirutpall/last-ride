class_name D20Moves
extends RefCounted
## Draft 20: the stick moves, made key by key from the designer's stick fight
## video (a long staff, SIFU style). The body is made by D19Moves (same way of
## writing poses); a stick move also says where the stick is.
## A key of CLIPS: [seconds, pose, turn, stick, way, hands]
##   pose, turn  as in D19Moves (turn: [forward, to his left, cartwheel])
##   stick       the stick's middle, metres from the hips (x = his left, y = up,
##               z = ahead; it turns with him, but does not lean with him)
##   way         where the stick's tip points
##   hands       [right hand, left hand (metres from the middle towards the tip),
##               how much the left hand holds on (0 = one hand)]
## HITS: clip name -> [second of the blow, how far away (m), seconds from the
## press to the blow (0 = the usual [d4_freeflow] windup)].
##   D20Moves.give(rig); rig.play("stick/smash")

const LIB := "stick"
const PLACE := "StickPlace"  # two empty nodes in the skeleton, moved by the clips
const HANDS := "StickHands"
const LOOPS := ["idle", "hold"]
const V := Vector3.ZERO

const POSES := {
	# On guard: left foot ahead, knees soft.
	"g": {"spine": Vector3(0, 1, 0.12), "chest": Vector3(0, 1, 0.2), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.5, -0.8, 0.45), Vector3(0.6, -0.9, 0.1)], "fore": [Vector3(-0.1, 0.1, 1), Vector3(-0.1, -0.1, 1)],
			"thigh": [Vector3(0.2, -1, 0.55), Vector3(0.28, -1, -0.12)], "shin": [Vector3(0.02, -1, -0.22), Vector3(0.05, -1, -0.5)]},
	# Deep and long over the left leg (0:07.3, 0:11.8).
	"bow": {"spine": Vector3(0, 1, 0.5), "chest": Vector3(0, 1, 0.62), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.4, -0.4, 0.9), Vector3(0.4, -0.5, 0.8)], "fore": [Vector3(-0.1, 0, 1), Vector3(-0.1, 0, 1)],
			"thigh": [Vector3(0.18, -0.55, 0.9), Vector3(0.2, -0.8, -0.62)], "shin": [Vector3(0, -1, 0.02), Vector3(0.08, -0.62, -0.72)]},
	# The same over the right leg.
	"bowr": {"spine": Vector3(0, 1, 0.42), "chest": Vector3(0, 1, 0.52), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.4, -0.5, 0.8), Vector3(0.4, -0.4, 0.9)], "fore": [Vector3(-0.1, 0, 1), Vector3(-0.1, 0, 1)],
			"thigh": [Vector3(0.2, -0.85, -0.58), Vector3(0.18, -0.6, 0.85)], "shin": [Vector3(0.08, -0.66, -0.7), Vector3(0, -1, 0.0)]},
	# Weight back, wound up.
	"back": {"spine": Vector3(0, 1, -0.12), "chest": Vector3(0, 1, -0.16), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.5, 0.2, 0.8), Vector3(0.9, -0.1, -0.2)], "fore": [Vector3(-0.3, 0.6, 0.6), Vector3(0, 0.8, 0.4)],
			"thigh": [Vector3(0.12, -0.9, 0.62), Vector3(0.3, -0.85, 0.12)], "shin": [Vector3(0, -1, -0.1), Vector3(0.05, -0.9, -0.62)]},
	# Tall, on his toes, arms over his head.
	"tall": {"hip": 1.02, "spine": Vector3(0, 1, -0.16), "chest": Vector3(0, 1, -0.24), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.35, 1, 0.25), Vector3(0.35, 1, 0.1)], "fore": [Vector3(-0.2, 0.8, -0.5), Vector3(-0.2, 0.8, -0.6)],
			"thigh": [Vector3(0.1, -0.75, 0.75), Vector3(0.1, -1, 0.0)], "shin": [Vector3(0, -1, -0.55), Vector3(0, -1, -0.15)]},
	# Down on the right knee, bent over the blow (0:05.1, 0:11.3).
	"kneel": {"spine": Vector3(0, 1, 0.75), "chest": Vector3(0, 1, 0.95), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.3, -0.6, 0.8), Vector3(0.3, -0.65, 0.75)], "fore": [Vector3(-0.1, -0.3, 1), Vector3(-0.1, -0.35, 1)],
			"thigh": [Vector3(0.28, -0.2, 1), Vector3(0.18, -1, -0.02)], "shin": [Vector3(0, -1, -0.05), Vector3(0, -0.12, -1)]},
	# Low on the left leg, the right one out: round he goes (0:02.0, 0:09.7).
	"low": {"spine": Vector3(0, 1, 0.55), "chest": Vector3(0, 1, 0.72), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.6, -0.5, 0.7), Vector3(0.5, -0.7, 0.7)], "fore": [Vector3(0, -0.2, 1), Vector3(0, -0.4, 1)],
			"thigh": [Vector3(0.35, -0.12, 0.92), Vector3(0.84, -0.52, 0.05)], "shin": [Vector3(0.02, -1, -0.5), Vector3(0.8, -0.56, 0.0)]},
	# The knee up, then the push kick, leaning back (0:08.0, 0:08.2).
	"cock": {"spine": Vector3(0, 1, -0.05), "chest": Vector3(0, 1, 0.05), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.5, -0.7, 0.5), Vector3(0.5, -0.7, 0.5)], "fore": [Vector3(-0.1, 0.2, 1), Vector3(-0.1, 0.2, 1)],
			"thigh": [Vector3(0.08, -1, -0.02), Vector3(0.05, 0.25, 1)], "shin": [Vector3(0, -1, -0.16), Vector3(0, -1, 0.1)]},
	"kick": {"spine": Vector3(0, 1, -0.5), "chest": Vector3(0, 1, -0.45), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.6, -0.6, 0.6), Vector3(0.6, -0.6, 0.6)], "fore": [Vector3(-0.1, 0.4, 1), Vector3(-0.1, 0.4, 1)],
			"thigh": [Vector3(0.1, -1, 0.1), Vector3(0.03, 0.12, 1)], "shin": [Vector3(0, -1, -0.2), Vector3(0, 0.1, 1)]},
	# Turning on one foot, straight as a post (0:07.1).
	"turn": {"spine": Vector3(0, 1, 0.05), "chest": Vector3(0, 1, 0.08), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.7, 0.3, 0.7), Vector3(0.7, 0.3, 0.7)], "fore": [Vector3(-0.2, 0.5, 0.8), Vector3(-0.2, 0.5, 0.8)],
			"thigh": [Vector3(0.12, -1, 0.1), Vector3(0.22, -0.9, 0.35)], "shin": [Vector3(0, -1, -0.12), Vector3(0, -0.8, -0.75)]},
	# Under the stick, both hands wide, leaning away (0:00.5).
	"block": {"spine": Vector3(0, 1, -0.22), "chest": Vector3(0, 1, -0.3), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.7, 0.2, 0.8), Vector3(0.7, 0.2, 0.8)], "fore": [Vector3(0, 0.8, 0.6), Vector3(0, 0.8, 0.6)],
			"thigh": [Vector3(0.18, -0.8, 0.72), Vector3(0.3, -0.85, 0.05)], "shin": [Vector3(0, -1, -0.1), Vector3(0.05, -0.85, -0.7)]},
	"pick": {"spine": Vector3(0, 0.6, 0.9), "chest": Vector3(0, 0.35, 1), "neck": Vector3(0, 0.9, 0.6), "arm": [Vector3(0.5, -0.8, -0.2), Vector3(0.2, -1, 0.35)], "fore": [Vector3(0.1, -0.7, 0.4), Vector3(0, -1, 0.3)],
			"thigh": [Vector3(0.18, -0.5, 0.95), Vector3(0.18, -0.85, 0.3)], "shin": [Vector3(0, -1, -0.5), Vector3(0, -0.75, -0.95)]},
}

const G := [Vector3(-0.02, 0.2, 0.34), Vector3(0.42, 0.4, 0.8), [-0.32, 0.18, 1.0]]  # the stick on guard
const CLIPS := {
	"idle": [[0.0, "g", [0, 0, 0]] + G, [0.8, "g", [2, 3, 0], Vector3(-0.02, 0.17, 0.35), Vector3(0.46, 0.34, 0.8), [-0.32, 0.18, 1.0]], [1.6, "g", [0, 0, 0]] + G],
	# From over the right shoulder down across him.
	"slash": [[0.0, "g", [0, 0, 0]] + G, [0.17, "back", [0, -34, 0], Vector3(-0.2, 0.62, -0.02), Vector3(-0.25, 0.75, -0.65), [-0.4, 0.05, 1.0]], [0.4, "bow", [0, 14, 0], Vector3(0.0, 0.36, 0.52), Vector3(-0.12, 0.12, 1), [-0.5, -0.1, 1.0]],
			[0.53, "bow", [4, 40, 0], Vector3(0.2, 0.1, 0.42), Vector3(0.55, -0.5, 0.62), [-0.5, -0.1, 1.0]], [0.72, "bow", [2, 34, 0], Vector3(0.22, 0.08, 0.36), Vector3(0.7, -0.45, 0.45), [-0.45, 0.0, 1.0]], [1.05, "g", [0, 0, 0]] + G],
	# 0:05.5, 0:11.0: the low end comes up under the chin.
	"rise": [[0.0, "g", [0, 0, 0]] + G, [0.18, "low", [0, 26, 0], Vector3(0.08, 0.05, 0.22), Vector3(0.15, -0.85, -0.5), [-0.3, 0.2, 1.0]], [0.31, "bowr", [0, 8, 0], Vector3(0.0, 0.16, 0.46), Vector3(0.05, -0.55, 0.85), [-0.4, 0.05, 1.0]],
			[0.4, "bowr", [-4, -4, 0], Vector3(-0.02, 0.4, 0.52), Vector3(0, 0.4, 0.92), [-0.45, -0.02, 1.0]], [0.53, "turn", [-8, -12, 0], Vector3(-0.03, 0.62, 0.36), Vector3(0.05, 1, 0.12), [-0.4, 0.0, 1.0]],
			[0.7, "turn", [-6, -12, 0], Vector3(-0.03, 0.6, 0.34), Vector3(0.0, 1, -0.1), [-0.4, 0.0, 1.0]], [1.05, "g", [0, 0, 0]] + G],
	# 0:07.6: flat across, from his left to his right.
	"side": [[0.0, "g", [0, 0, 0]] + G, [0.18, "back", [0, 46, 0], Vector3(0.14, 0.34, 0.24), Vector3(0.8, 0.1, -0.5), [-0.35, 0.1, 1.0]], [0.4, "bowr", [0, -8, 0], Vector3(0.0, 0.34, 0.52), Vector3(0.12, 0.05, 1), [-0.45, -0.05, 1.0]],
			[0.53, "bowr", [0, -46, 0], Vector3(-0.08, 0.32, 0.48), Vector3(-0.45, 0.0, 0.85), [-0.45, -0.05, 1.0]], [0.72, "bowr", [0, -50, 0], Vector3(-0.1, 0.3, 0.44), Vector3(-0.6, -0.05, 0.75), [-0.42, 0.0, 1.0]], [1.05, "g", [0, 0, 0]] + G],
	# 0:08.0: over the stick with the sole of his foot.
	"kick": [[0.0, "g", [0, 0, 0]] + G, [0.22, "cock", [0, 0, 0], Vector3(0.0, 0.42, 0.36), Vector3(0.8, 0.5, 0.1), [-0.3, 0.3, 1.0]], [0.4, "kick", [0, 0, 0], Vector3(0.0, 0.36, 0.3), Vector3(0.8, 0.55, 0.05), [-0.3, 0.3, 1.0]],
			[0.5, "kick", [0, 0, 0], Vector3(0.0, 0.36, 0.3), Vector3(0.8, 0.55, 0.05), [-0.3, 0.3, 1.0]], [0.66, "cock", [0, 0, 0], Vector3(0.0, 0.36, 0.34), Vector3(0.75, 0.55, 0.2), [-0.3, 0.3, 1.0]], [1.0, "g", [0, 0, 0]] + G],
	# 0:14.2: a short jab, the stick upright, its top into the face.
	"jab": [[0.0, "g", [0, 0, 0]] + G, [0.2, "back", [0, -18, 0], Vector3(-0.1, 0.36, 0.16), Vector3(0.1, 0.85, -0.35), [-0.3, 0.12, 1.0]], [0.4, "bow", [0, 10, 0], Vector3(0.0, 0.42, 0.56), Vector3(0, 0.72, 0.6), [-0.3, 0.12, 1.0]],
			[0.52, "bow", [0, 12, 0], Vector3(0.0, 0.44, 0.58), Vector3(0, 0.66, 0.68), [-0.3, 0.12, 1.0]], [0.7, "g", [0, 6, 0], Vector3(0.0, 0.32, 0.42), Vector3(0.1, 0.7, 0.6), [-0.3, 0.15, 1.0]], [1.0, "g", [0, 0, 0]] + G],
	# 0:01.9, 0:06.7, 0:09.7: once round, low; it takes the legs away.
	"low": [[0.0, "g", [0, 0, 0]] + G, [0.16, "low", [0, 80, 0], Vector3(-0.1, 0.02, 0.4), Vector3(-0.2, -0.45, 0.85), [-0.5, -0.2, 1.0]], [0.34, "low", [0, 215, 0], Vector3(-0.12, -0.05, 0.52), Vector3(-0.3, -0.38, 0.88), [-0.55, -0.25, 0.6]],
			[0.5, "low", [0, 350, 0], Vector3(-0.08, -0.05, 0.56), Vector3(-0.05, -0.36, 0.93), [-0.55, -0.25, 0.6]], [0.62, "low", [0, 408, 0], Vector3(0.0, 0.0, 0.5), Vector3(0.2, -0.3, 0.92), [-0.5, -0.2, 1.0]],
			[0.8, "bow", [0, 396, 0], Vector3(0.05, 0.1, 0.42), Vector3(0.4, -0.2, 0.85), [-0.42, 0.0, 1.0]], [1.15, "g", [0, 360, 0]] + G],
	# 0:07.1: a full turn, the stick flat at head height.
	"spin": [[0.0, "g", [0, 0, 0]] + G, [0.16, "turn", [0, -70, 0], Vector3(0.05, 0.42, 0.34), Vector3(0.55, 0.1, 0.75), [-0.4, 0.0, 1.0]], [0.34, "turn", [0, -210, 0], Vector3(0.05, 0.52, 0.44), Vector3(0.35, 0.06, 0.92), [-0.48, -0.1, 0.8]],
			[0.5, "bowr", [0, -352, 0], Vector3(0.0, 0.52, 0.54), Vector3(0.05, 0.08, 1), [-0.5, -0.15, 0.8]], [0.62, "bowr", [0, -402, 0], Vector3(-0.05, 0.42, 0.5), Vector3(-0.3, 0.0, 0.95), [-0.45, -0.05, 1.0]],
			[0.8, "bowr", [0, -396, 0], Vector3(-0.06, 0.32, 0.42), Vector3(-0.3, 0.05, 0.92), [-0.4, 0.05, 1.0]], [1.15, "g", [0, -360, 0]] + G],
	# 0:11.8: everything behind one long low thrust.
	"thrust": [[0.0, "g", [0, 0, 0]] + G, [0.2, "back", [0, -30, 0], Vector3(-0.2, 0.14, -0.02), Vector3(0.1, 0.05, 1), [-0.25, 0.3, 1.0]], [0.4, "bow", [6, 6, 0], Vector3(-0.02, 0.1, 0.86), Vector3(0, -0.12, 1), [-0.62, -0.1, 0.5]],
			[0.54, "bow", [8, 6, 0], Vector3(-0.02, 0.08, 0.9), Vector3(0, -0.14, 1), [-0.65, -0.15, 0.0]], [0.76, "bow", [2, 0, 0], Vector3(-0.05, 0.12, 0.5), Vector3(0.1, 0.0, 1), [-0.4, 0.1, 1.0]], [1.1, "g", [0, 0, 0]] + G],
	# 0:05.0, 0:11.3: the big one, from behind his back down onto one knee.
	"smash": [[0.0, "g", [0, 0, 0]] + G, [0.16, "low", [0, -10, 0], Vector3(-0.05, 0.1, 0.3), Vector3(0.2, 0.7, 0.6), [-0.4, 0.0, 1.0]], [0.32, "tall", [-4, -6, 0], Vector3(0.0, 0.92, 0.02), Vector3(0, 0.4, -0.92), [-0.4, -0.05, 1.0]],
			[0.52, "bow", [6, 0, 0], Vector3(0.0, 0.46, 0.62), Vector3(0, 0.12, 1), [-0.5, -0.2, 1.0]], [0.6, "kneel", [4, 0, 0], Vector3(0.0, 0.12, 0.66), Vector3(0, -0.28, 0.95), [-0.5, -0.2, 1.0]],
			[0.95, "kneel", [2, 0, 0], Vector3(0.0, 0.12, 0.64), Vector3(0, -0.26, 0.95), [-0.5, -0.2, 1.0]], [1.35, "g", [0, 0, 0]] + G],
	"block": [[0.0, "g", [0, 0, 0]] + G, [0.12, "block", [0, 0, 0], Vector3(0.0, 0.53, 0.36), Vector3(0.95, 0.22, 0.05), [-0.33, 0.33, 1.0]], [0.7, "block", [2, 0, 0], Vector3(0.0, 0.52, 0.36), Vector3(0.95, 0.2, 0.05), [-0.33, 0.33, 1.0]], [1.0, "g", [0, 0, 0]] + G],
	"hold": [[0.0, "block", [0, 0, 0], Vector3(0.0, 0.53, 0.36), Vector3(0.95, 0.22, 0.05), [-0.33, 0.33, 1.0]], [0.5, "block", [2, 2, 0], Vector3(0.0, 0.51, 0.36), Vector3(0.95, 0.18, 0.05), [-0.33, 0.33, 1.0]], [1.0, "block", [0, 0, 0], Vector3(0.0, 0.53, 0.36), Vector3(0.95, 0.22, 0.05), [-0.33, 0.33, 1.0]]],
	# The blow meets the wood: it is driven back at him, he gives and pushes it off.
	"blocked": [[0.0, "block", [0, 0, 0], Vector3(0.0, 0.52, 0.36), Vector3(0.95, 0.2, 0.05), [-0.33, 0.33, 1.0]], [0.07, "back", [-9, -8, 0], Vector3(0.0, 0.56, 0.22), Vector3(0.95, 0.02, -0.1), [-0.36, 0.36, 1.0]], [0.28, "bow", [0, 6, 0], Vector3(0.0, 0.48, 0.5), Vector3(0.9, 0.4, 0.1), [-0.36, 0.36, 1.0]],
			[0.6, "g", [0, 0, 0]] + G],
	# 0:11.5: up from the ground, a turn of the stick, on guard.
	"take": [[0.0, "g", [0, 0, 0], Vector3(-0.22, -0.45, 0.4), Vector3(0.3, -0.05, 0.95), [-0.1, 0.2, 0.0]], [0.18, "pick", [0, 0, 0], Vector3(-0.22, -0.3, 0.5), Vector3(0.3, -0.05, 0.95), [-0.1, 0.2, 0.0]], [0.36, "g", [0, -8, 0], Vector3(-0.28, 0.12, 0.34), Vector3(0.1, 0.95, 0.3), [0.0, 0.2, 0.0]],
			[0.46, "g", [0, -6, 0], Vector3(-0.28, 0.2, 0.36), Vector3(0.0, 0.1, -1), [0.0, 0.2, 0.0]], [0.56, "g", [0, -4, 0], Vector3(-0.26, 0.22, 0.36), Vector3(0.0, -0.95, 0.3), [0.0, 0.2, 0.0]], [0.68, "g", [0, 0, 0], Vector3(-0.16, 0.22, 0.36), Vector3(0.2, -0.1, 0.95), [-0.1, 0.2, 0.0]], [0.85, "g", [0, 0, 0]] + G],
}
const HITS := {
	"slash": [0.4, 1.0, 0.0], "rise": [0.4, 0.95, 0.0], "side": [0.4, 1.0, 0.0], "kick": [0.4, 0.85, 0.0], "jab": [0.4, 0.85, 0.0],
	"low": [0.5, 1.05, 0.29], "spin": [0.5, 1.05, 0.29], "thrust": [0.4, 1.15, 0.0], "smash": [0.52, 1.0, 0.33],
}
## The ordinary walk and run, with the stick carried: [middle, way, hands].
const CARRY := {
	"walk": [Vector3(-0.1, 0.12, 0.3), Vector3(0.5, 0.35, 0.8), [-0.28, 0.2, 1.0]],
	"run": [Vector3(-0.3, 0.0, 0.12), Vector3(0.12, 0.22, 1), [0.0, 0.2, 0.0]],
}

## An enemy's cuts with what he holds in his right hand (D20Enemy): no stick marks.
const ARMED_POSES := {
	# (his weapon meets the stick before his face, he gives way)
	"parry": {"spine": Vector3(0, 1, -0.12), "chest": Vector3(0.05, 1, -0.22), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.5, 0.05, 0.85), Vector3(0.35, 0.25, 0.9)], "fore": [Vector3(-0.45, 0.75, 0.4), Vector3(-0.6, 0.7, 0.25)],
			"thigh": [Vector3(0.24, -0.8, 0.7), Vector3(0.34, -0.85, -0.5)], "shin": [Vector3(0.02, -1, -0.25), Vector3(0.1, -0.85, -0.6)]},
	"guard": {"spine": Vector3(0, 1, 0.1), "chest": Vector3(0, 1, 0.15), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.45, -0.7, 0.55), Vector3(0.6, -0.7, 0.2)], "fore": [Vector3(-0.2, 0.7, 0.8), Vector3(-0.1, 0.5, 0.9)],
			"thigh": [Vector3(0.2, -1, 0.5), Vector3(0.28, -1, -0.15)], "shin": [Vector3(0.02, -1, -0.2), Vector3(0.05, -1, -0.5)]},
	"up": {"spine": Vector3(0, 1, -0.14), "chest": Vector3(0, 1, -0.2), "neck": Vector3(0, 1, 0.25), "arm": [Vector3(0.4, -0.3, 0.9), Vector3(0.45, 0.9, -0.05)], "fore": [Vector3(-0.2, 0.4, 0.9), Vector3(-0.1, 0.6, -0.7)],
			"thigh": [Vector3(0.12, -0.9, 0.6), Vector3(0.3, -0.9, 0.1)], "shin": [Vector3(0, -1, -0.1), Vector3(0.05, -0.9, -0.6)]},
	"down": {"spine": Vector3(0, 1, 0.4), "chest": Vector3(-0.05, 1, 0.5), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.6, -0.7, -0.3), Vector3(0.1, -0.35, 1)], "fore": [Vector3(0.1, -0.3, 0.6), Vector3(-0.15, -0.35, 1)],
			"thigh": [Vector3(0.18, -0.6, 0.85), Vector3(0.2, -0.85, -0.55)], "shin": [Vector3(0, -1, 0.0), Vector3(0.08, -0.65, -0.7)]},
	"wide": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0.05, 1, -0.05), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.3, -0.4, 0.9), Vector3(1, 0.1, -0.35)], "fore": [Vector3(-0.3, 0.3, 0.9), Vector3(0.6, 0.5, -0.3)],
			"thigh": [Vector3(0.18, -0.95, 0.5), Vector3(0.3, -0.9, 0.0)], "shin": [Vector3(0, -1, -0.1), Vector3(0.05, -1, -0.5)]},
	"across": {"spine": Vector3(0, 1, 0.28), "chest": Vector3(0, 1, 0.34), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.7, -0.6, -0.2), Vector3(-0.25, -0.05, 1)], "fore": [Vector3(0.1, 0, 0.8), Vector3(-0.8, 0.0, 0.6)],
			"thigh": [Vector3(0.18, -0.7, 0.75), Vector3(0.2, -0.9, -0.5)], "shin": [Vector3(0, -1, 0.0), Vector3(0.08, -0.75, -0.65)]},
}
const ARMED_CLIPS := {
	"parry": [[0.0, "parry", [0, 8, 0]], [0.1, "parry", [0, 14, 0]], [0.26, "parry", [0, 10, 0]], [0.62, "guard", [0, 0, 0]]],
	"chop": [[0.0, "guard", [0, 0, 0]], [0.24, "up", [0, -14, 0]], [0.32, "up", [0, -16, 0]], [0.42, "down", [0, 12, 0]], [0.56, "down", [0, 16, 0]], [0.95, "guard", [0, 0, 0]]],
	"cut": [[0.0, "guard", [0, 0, 0]], [0.22, "wide", [0, -34, 0]], [0.31, "wide", [0, -38, 0]], [0.42, "across", [0, 20, 0]], [0.54, "across", [0, 36, 0]], [0.92, "guard", [0, 0, 0]]],
}

static var _lib: AnimationLibrary
static var _armed: AnimationLibrary


static func give_armed(rig: D4Rig) -> void:
	if _armed == null:
		for p: String in ARMED_POSES:
			D19Moves.extra["ar_" + p] = ARMED_POSES[p]
		_armed = AnimationLibrary.new()
		for k: String in ARMED_CLIPS:
			var clip := D19Moves._clip(rig, (ARMED_CLIPS[k] as Array).map(func(e: Array) -> Array: return [e[0], "ar_" + str(e[1]), e[2]]), false)
			clip.set_meta("hit_time", 0.42)
			_armed.add_animation(k, clip)
	D4Animations.more["arm"] = _armed
	if not rig.anim.has_animation_library("arm"):
		rig.anim.add_animation_library("arm", _armed)


static func give(rig: D4Rig) -> void:
	for n: String in [PLACE, HANDS]:
		if not rig.skeleton.has_node(n):
			var mark := Node3D.new()
			mark.name = n
			rig.skeleton.add_child(mark)
	if _lib == null:
		_make(rig)
	D4Animations.more[LIB] = _lib
	if not rig.anim.has_animation_library(LIB):
		rig.anim.add_animation_library(LIB, _lib)


static func _make(rig: D4Rig) -> void:
	for p: String in POSES:
		D19Moves.extra["st_" + p] = POSES[p]
	for p: String in D20Staff.POSES:
		D19Moves.extra["st_" + p] = D20Staff.POSES[p]
	_lib = AnimationLibrary.new()
	var all := CLIPS.merged(D20Staff.clips())
	var hits := HITS.merged(D20Staff.HITS)
	for k: String in all:
		var keys: Array = all[k]
		var clip := D19Moves._clip(rig, keys.map(func(e: Array) -> Array: return [e[0], "st_" + str(e[1]), e[2]]), k in LOOPS)
		if not k in LOOPS:
			D20Staff.fluid(rig, clip, keys, k)
		_add_stick(rig, clip, keys, k in LOOPS)
		if hits.has(k):
			clip.set_meta("hit_time", hits[k][0])
			clip.set_meta("reach", hits[k][1])
			clip.set_meta("windup", hits[k][2])
		_lib.add_animation(k, clip)
	for k: String in CARRY:
		var clip := rig.anim.get_animation(k).duplicate(true) as Animation
		var c: Array = CARRY[k]
		_add_stick(rig, clip, [[0.0, "", [0, 0, 0]] + c, [clip.length, "", [0, 0, 0]] + c], true)
		_lib.add_animation(k, clip)


## The two marks: where the stick's middle is and which way it points, and where
## on it the hands are.
static func _add_stick(rig: D4Rig, clip: Animation, keys: Array, loop: bool) -> void:
	var sk := String(rig.anim.get_node(rig.anim.root_node).get_path_to(rig.skeleton))
	var place := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(place, NodePath(sk + "/" + PLACE))
	var way := clip.add_track(Animation.TYPE_ROTATION_3D)
	clip.track_set_path(way, NodePath(sk + "/" + PLACE))
	var hands := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(hands, NodePath(sk + "/" + HANDS))
	var hips := -1
	for t in clip.get_track_count():
		if clip.track_get_type(t) == Animation.TYPE_POSITION_3D and String(clip.track_get_path(t)).ends_with(D4Rig.B + "Hips"):
			hips = t
	var times := keys.map(func(k: Array) -> float: return float(k[0]))
	var ways := _ways(keys)
	var n := maxi(ceili(clip.length / (D19Moves.STEP * 0.4)), 2)  # (finer than the body: its fast end draws round arcs)
	for j in n + 1:
		var t := clip.length * j / n
		var f := D19Moves._find(times, t, loop)
		var i: int = f[0]
		var w: float = f[1]
		var a := maxi(i - 1, 0)
		var d := mini(i + 2, keys.size() - 1)
		var turn := lerpf(keys[i][2][1], keys[i + 1][2][1], w)
		if i > 0 or i + 2 < keys.size():
			turn = cubic_interpolate_in_time(keys[i][2][1], keys[i + 1][2][1], keys[a][2][1], keys[d][2][1], w, f[3], f[2], f[4])
		var yaw := Basis(Vector3.UP, deg_to_rad(turn))
		var mid := (keys[i][3] as Vector3).cubic_interpolate_in_time(keys[i + 1][3], keys[a][3], keys[d][3], w, f[3], f[2], f[4])
		var q := (ways[i] as Quaternion).slerp(ways[i + 1], w).slerp((ways[i] as Quaternion).spherical_cubic_interpolate_in_time(ways[i + 1], ways[a], ways[d], w, f[3], f[2], f[4]).normalized(), 0.6)
		var hip := (clip.position_track_interpolate(hips, t) as Vector3) * rig.skeleton.motion_scale if hips >= 0 else Vector3.UP
		clip.position_track_insert_key(place, t, hip + yaw * mid)
		clip.rotation_track_insert_key(way, t, (yaw.get_rotation_quaternion() * q).normalized())
		var ha: Array = keys[i][5]
		var hb: Array = keys[i + 1][5]
		clip.position_track_insert_key(hands, t, Vector3(ha[0], ha[1], ha[2]).lerp(Vector3(hb[0], hb[1], hb[2]), w))


## Each key's direction as a turn of the stick (its tip is +z), the shortest way
## from the one before, so that it never spins round itself.
static func _ways(keys: Array) -> Array:
	var out := []
	var q := Quaternion.IDENTITY
	var was := Vector3.BACK
	for k: Array in keys:
		var to := (k[4] as Vector3).normalized()
		if was.dot(to) < 0.9999:
			q = (Quaternion(was, to) * q).normalized() if was.dot(to) > -0.999 else (Quaternion(Vector3.RIGHT, PI) * q).normalized()
		was = to
		if not out.is_empty() and q.dot(out[-1]) < 0.0:
			q = -q
		out.append(q)
	return out
