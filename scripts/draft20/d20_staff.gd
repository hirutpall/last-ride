class_name D20Staff
extends RefCounted
## Draft 20: the staff moves learnt from the designer's video "Bo staff spinning
## animation" (3.6 s, looked at 25 pictures a second), for D20Moves (library "stick"):
##   flourish    the whole dance, each time he picks a stick up (D20Weapon.take)
##   taunt       the monkey of the video "Martial Arts Macaque Masters Staff Training"
##               (8 s, here a little over 5): his taunt with a stick (D7Taunt.press)
##   wheel, heli, reap, shoulder, palm    its single moves as strikes
## The stick turns the same way round all the time in the video, so a row says where it is
## by an angle (degrees) in one of three planes, seen from himself:
##   F  up and down across him: 0 = to his left, 90 = up, 180 = to his right
##   H  flat, like a helicopter: 0 = ahead, 90 = to his left, -90 = to his right
##   S  up and down along his way: 0 = ahead, 90 = up, 180 = behind
## A row: [second, pose, body turn (to his left), stick's middle, plane, angle, hands, how far he has turned over forwards]

const POSES := {
	# 0:00.0 low and wide, a hand near the ground, the stick across his back
	"f_low": {"spine": Vector3(0.05, 1, 0.55), "chest": Vector3(0.08, 1, 0.7), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.3, -1, 0.35), Vector3(0.85, -0.3, -0.55)], "fore": [Vector3(0.05, -1, 0.25), Vector3(-0.3, 0.5, -0.6)],
			"thigh": [Vector3(0.95, -0.62, 0.3), Vector3(0.62, -0.62, 0.5)], "shin": [Vector3(0.42, -1, -0.05), Vector3(0.12, -1, -0.55)]},
	# 0:00.4 tall and wide, the free arm hangs
	"f_wide": {"spine": Vector3(0, 1, 0.05), "chest": Vector3(-0.04, 1, 0.02), "neck": Vector3(0.1, 1, 0.05), "arm": [Vector3(0.42, -1, 0.05), Vector3(0.9, 0.2, 0.3)], "fore": [Vector3(0.25, -0.9, 0.35), Vector3(0.4, 0.6, 0.4)],
			"thigh": [Vector3(0.5, -1, 0.2), Vector3(0.46, -1, 0.1)], "shin": [Vector3(0.18, -1, -0.12), Vector3(0.18, -1, -0.25)]},
	# 0:00.9 the stick under the armpit, the open left hand pushes away
	"f_palm": {"spine": Vector3(-0.1, 1, 0.08), "chest": Vector3(-0.12, 1, 0.06), "neck": Vector3(0.12, 1, 0.08), "arm": [Vector3(1, -0.12, 0.7), Vector3(0.8, -0.6, -0.2)], "fore": [Vector3(0.75, 0.12, 0.8), Vector3(0.2, 0.0, 0.9)],
			"thigh": [Vector3(0.62, -0.8, 0.45), Vector3(0.5, -1, 0.05)], "shin": [Vector3(0.1, -1, -0.3), Vector3(0.25, -1, -0.3)]},
	# 0:01.5 both hands turn the stick before him, over the left knee
	"f_both": {"spine": Vector3(0, 1, 0.14), "chest": Vector3(0, 1, 0.24), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.45, -0.4, 0.9), Vector3(0.45, -0.4, 0.9)], "fore": [Vector3(-0.35, 0.1, 1), Vector3(-0.35, 0.1, 1)],
			"thigh": [Vector3(0.24, -0.72, 0.78), Vector3(0.36, -0.9, -0.4)], "shin": [Vector3(0.02, -1, -0.12), Vector3(0.12, -0.9, -0.5)]},
	# 0:02.1 as long as he is over the left leg, flat, the stick far out
	"f_reach": {"spine": Vector3(0, 0.5, 1), "chest": Vector3(0, 0.12, 1), "neck": Vector3(0, 0.45, 1), "arm": [Vector3(0.45, 0.65, -0.75), Vector3(0.12, -0.15, 1)], "fore": [Vector3(0.2, 0.7, -0.6), Vector3(0, -0.1, 1)],
			"thigh": [Vector3(0.25, -0.22, 1), Vector3(0.22, -0.8, -0.6)], "shin": [Vector3(0.02, -1, -0.1), Vector3(0.06, -0.62, -0.8)]},
	# 0:02.3 nearly on the ground, both arms out like wings
	"f_wings": {"spine": Vector3(0, 0.75, 0.7), "chest": Vector3(0, 0.55, 0.95), "neck": Vector3(0, 0.7, 0.8), "arm": [Vector3(1, 0.12, 0.05), Vector3(1, 0.1, 0.05)], "fore": [Vector3(1, 0.08, 0.1), Vector3(1, 0.05, 0.1)],
			"thigh": [Vector3(0.42, -0.1, 1), Vector3(0.55, -0.8, 0.15)], "shin": [Vector3(0.02, -1, -0.4), Vector3(0.15, -0.35, -1)]},
	# 0:02.4 bent over, the stick goes round behind his shoulders
	"f_bent": {"spine": Vector3(0, 0.62, 0.85), "chest": Vector3(0, 0.38, 1), "neck": Vector3(0, 0.9, 0.7), "arm": [Vector3(0.5, -0.75, 0.35), Vector3(0.9, 0.6, 0.0)], "fore": [Vector3(-0.3, -0.5, 0.7), Vector3(-0.4, 0.5, -0.5)],
			"thigh": [Vector3(0.5, -0.62, 0.72), Vector3(0.5, -0.85, -0.2)], "shin": [Vector3(0.1, -1, -0.3), Vector3(0.22, -0.95, -0.35)]},
	# 0:02.7 stretched up, the stick turns flat over his head, a palm before his face
	"f_high": {"hip": 1.0, "spine": Vector3(0, 1, -0.1), "chest": Vector3(0, 1, -0.18), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.4, -0.1, 0.95), Vector3(0.12, 1, 0.1)], "fore": [Vector3(-0.35, 1, 0.3), Vector3(0.0, 1, 0.05)],
			"thigh": [Vector3(0.4, -1, 0.32), Vector3(0.42, -1, -0.12)], "shin": [Vector3(0.12, -1, -0.2), Vector3(0.18, -1, -0.28)]},
	# 0:03.4 the end: a long low step, the stick slanting under his arm, the left palm at his right shoulder
	"f_end": {"spine": Vector3(0, 1, 0.12), "chest": Vector3(0.04, 1, 0.08), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(-0.1, 0.05, 1), Vector3(0.35, -1, 0.15)], "fore": [Vector3(-1, 0.4, 0.3), Vector3(0.05, -0.55, 0.9)],
			"thigh": [Vector3(0.22, -0.55, 0.95), Vector3(0.3, -0.85, -0.7)], "shin": [Vector3(0.02, -1, -0.05), Vector3(0.12, -0.72, -0.72)]},
	# --- the monkey
	# 0:00 low and wide, the stick slanting before him
	"t_wide": {"spine": Vector3(0, 1, 0.16), "chest": Vector3(0, 1, 0.26), "neck": Vector3(0, 1, 0.02), "arm": [Vector3(0.5, -0.5, 0.8), Vector3(0.5, -0.5, 0.8)], "fore": [Vector3(-0.2, 0.1, 1), Vector3(-0.2, 0.1, 1)],
			"thigh": [Vector3(0.8, -0.72, 0.42), Vector3(0.78, -0.72, 0.34)], "shin": [Vector3(0.12, -1, -0.28), Vector3(0.12, -1, -0.34)]},
	# 0:01.3 stretched, both arms up
	"t_over": {"spine": Vector3(0, 1, -0.06), "chest": Vector3(0, 1, -0.14), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.4, 1, 0.15), Vector3(0.4, 1, 0.15)], "fore": [Vector3(-0.3, 1, 0.1), Vector3(-0.3, 1, 0.1)],
			"thigh": [Vector3(0.22, -1, 0.3), Vector3(0.2, -1, -0.12)], "shin": [Vector3(0.05, -1, -0.12), Vector3(0.05, -1, -0.4)]},
	# 0:01.8 bent low, sweeping the leaves up
	"t_low": {"spine": Vector3(0, 0.75, 0.75), "chest": Vector3(0, 0.45, 1), "neck": Vector3(0, 0.8, 0.8), "arm": [Vector3(0.4, -0.8, 0.6), Vector3(0.4, -0.8, 0.6)], "fore": [Vector3(-0.1, -0.5, 1), Vector3(-0.1, -0.5, 1)],
			"thigh": [Vector3(0.5, -0.6, 0.75), Vector3(0.5, -0.8, 0.0)], "shin": [Vector3(0.1, -1, -0.3), Vector3(0.1, -0.85, -0.6)]},
	# 0:02.6 in the air, the knees up, the stick flat over his head
	"t_air": {"hip": 1.5, "spine": Vector3(0, 1, 0.05), "chest": Vector3(0, 1, -0.08), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.42, 1, 0.15), Vector3(0.42, 1, 0.15)], "fore": [Vector3(-0.3, 1, 0.1), Vector3(-0.3, 1, 0.1)],
			"thigh": [Vector3(0.5, -0.25, 0.9), Vector3(0.5, -0.4, 0.8)], "shin": [Vector3(-0.15, -1, -0.35), Vector3(-0.15, -0.9, -0.6)]},
	# 0:03.2 down on his heels, the stick rammed into the ground
	"t_slam": {"spine": Vector3(0, 1, 0.5), "chest": Vector3(0.05, 1, 0.6), "neck": Vector3(0, 1, -0.05), "arm": [Vector3(0.5, -0.9, 0.35), Vector3(0.7, -0.3, 0.6)], "fore": [Vector3(0.2, -0.8, 0.6), Vector3(0.1, 0.1, 1)],
			"thigh": [Vector3(0.75, -0.12, 0.72), Vector3(0.7, -0.3, 0.7)], "shin": [Vector3(0.0, -1, -0.42), Vector3(0.05, -0.8, -0.85)]},
	# 0:05.5 on one leg, the stick high behind him, the open hand before his chest
	"t_crane": {"spine": Vector3(0, 1, 0.04), "chest": Vector3(0.04, 1, 0.0), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.3, -0.45, 0.8), Vector3(0.5, 1, -0.05)], "fore": [Vector3(-0.35, 0.9, 0.55), Vector3(-0.2, 1, 0.1)],
			"thigh": [Vector3(0.12, -1, 0.12), Vector3(0.55, 0.15, 0.95)], "shin": [Vector3(0.0, -1, -0.2), Vector3(-0.1, -1, 0.05)]},
	# 0:07.3 the back turned, the stick across his shoulders, both arms over it
	"t_yoke": {"spine": Vector3(0, 1, 0.08), "chest": Vector3(0, 1, 0.12), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(1, -0.05, -0.2), Vector3(1, -0.05, -0.2)], "fore": [Vector3(0.6, 0.7, -0.3), Vector3(0.6, 0.7, -0.3)],
			"thigh": [Vector3(0.3, -0.95, 0.42), Vector3(0.36, -1, -0.15)], "shin": [Vector3(0.08, -1, -0.2), Vector3(0.12, -0.95, -0.4)]},
	# 0:08.2 the end: he stands there and looks at them, the stick behind his back, an arm hanging
	"t_cool": {"spine": Vector3(0.05, 1, 0.08), "chest": Vector3(0.02, 1, 0.1), "neck": Vector3(-0.06, 1, -0.02), "arm": [Vector3(0.28, -1, 0.1), Vector3(0.4, -1, -0.1)], "fore": [Vector3(0.05, -1, 0.3), Vector3(0.0, -1, 0.15)],
			"thigh": [Vector3(0.4, -1, 0.34), Vector3(0.34, -1, -0.02)], "shin": [Vector3(0.12, -1, -0.12), Vector3(0.15, -1, -0.2)]},
}

const ONE := [0.0, 0.2, 0.0]  # the right hand in the middle, the left one free
const BOTH := [0.07, -0.09, 0.85]
const G := D20Moves.G
const STAND_SWAY := 9.0  # degrees to each side
const PICK := 0.36  # seconds of bending down for it before the dance

const DANCE := [
	[0.0, "f_low", 0, Vector3(-0.12, 0.3, -0.17), "F", 17, ONE], [0.12, "f_low", 0, Vector3(-0.28, 0.36, -0.06), "F", 41, ONE], [0.2, "f_low", 4, Vector3(-0.42, 0.34, 0.15), "F", 88, ONE],
	[0.28, "f_wide", 10, Vector3(-0.08, 0.25, 0.4), "F", 133, ONE], [0.32, "f_wide", 12, Vector3(0.06, 0.4, 0.42), "F", 192, ONE], [0.36, "f_wide", 8, Vector3(0.06, 0.66, 0.36), "F", 280, ONE], [0.4, "f_wide", 2, Vector3(-0.18, 0.86, 0.2), "F", 378, ONE],
	[0.44, "f_wide", 0, Vector3(-0.36, 0.82, 0.16), "F", 425, ONE], [0.48, "f_wide", 0, Vector3(-0.35, 0.82, 0.16), "F", 470, ONE], [0.52, "f_wide", 0, Vector3(-0.28, 0.86, 0.18), "F", 510, ONE], [0.56, "f_wide", 0, Vector3(-0.32, 0.82, 0.18), "F", 557, ONE],
	[0.6, "f_wide", 0, Vector3(-0.5, 0.64, 0.16), "F", 640, ONE], [0.64, "f_wide", 0, Vector3(-0.66, 0.5, 0.12), "F", 705, ONE], [0.68, "f_wide", 0, Vector3(-0.7, 0.47, 0.12), "F", 737, ONE], [0.72, "f_wide", 0, Vector3(-0.69, 0.47, 0.12), "F", 770, ONE],
	[0.76, "f_wide", -2, Vector3(-0.64, 0.47, 0.1), "F", 798, ONE], [0.8, "f_palm", -4, Vector3(-0.55, 0.42, 0.04), "F", 840, [0.05, 0.2, 0.0]], [0.84, "f_palm", -6, Vector3(-0.4, 0.34, -0.06), "F", 862, [0.12, 0.2, 0.0]], [0.88, "f_palm", -7, Vector3(-0.26, 0.24, -0.14), "F", 898, [0.24, 0.2, 0.0]],
	[0.95, "f_palm", -8, Vector3(-0.18, 0.2, -0.17), "F", 920, [0.3, 0.2, 0.0]], [1.04, "f_palm", -8, Vector3(-0.18, 0.2, -0.17), "F", 896, [0.3, 0.2, 0.0]], [1.1, "f_palm", -2, Vector3(-0.24, 0.26, -0.14), "F", 876, [0.24, 0.2, 0.0]], [1.16, "f_wide", 30, Vector3(-0.42, 0.44, 0.08), "F", 846, [0.04, 0.2, 0.0]],
	[1.2, "f_both", 105, Vector3(-0.36, 0.42, 0.38), "F", 928, ONE], [1.24, "f_both", 160, Vector3(-0.2, 0.14, 0.42), "F", 1017, BOTH], [1.28, "f_both", 178, Vector3(-0.04, 0.16, 0.42), "F", 1060, BOTH], [1.32, "f_both", 183, Vector3(0, 0.22, 0.42), "F", 1087, BOTH], [1.36, "f_both", 184, Vector3(0, 0.32, 0.42), "F", 1110, BOTH],
	[1.4, "f_both", 182, Vector3(0, 0.5, 0.42), "F", 1155, BOTH], [1.44, "f_both", 178, Vector3(0, 0.7, 0.36), "F", 1195, BOTH], [1.48, "f_both", 168, Vector3(-0.02, 0.76, 0.34), "F", 1245, BOTH], [1.52, "f_both", 150, Vector3(0, 0.66, 0.42), "F", 1300, BOTH], [1.56, "f_both", 130, Vector3(0, 0.5, 0.48), "F", 1378, BOTH],
	[1.6, "f_both", 118, Vector3(0, 0.38, 0.5), "F", 1470, BOTH], [1.64, "f_both", 112, Vector3(0, 0.34, 0.5), "F", 1560, BOTH], [1.68, "f_both", 112, Vector3(0, 0.38, 0.48), "F", 1638, BOTH], [1.72, "f_both", 114, Vector3(0, 0.45, 0.46), "F", 1685, BOTH], [1.76, "f_both", 122, Vector3(0, 0.42, 0.47), "F", 1720, BOTH],
	[1.84, "f_both", 162, Vector3(0, 0.3, 0.46), "F", 1755, BOTH], [1.88, "f_both", 182, Vector3(0, 0.25, 0.42), "F", 1795, BOTH], [1.92, "f_both", 192, Vector3(0, 0.3, 0.42), "F", 1835, BOTH], [1.96, "f_both", 203, Vector3(0.03, 0.35, 0.42), "F", 1888, BOTH], [2.0, "f_both", 222, Vector3(0.0, 0.34, 0.46), "F", 1982, ONE],
	[2.04, "f_reach", 246, Vector3(-0.08, 0.24, 0.55), "H", -65, [-0.1, 0.2, 0.0]], [2.1, "f_reach", 266, Vector3(-0.1, 0.06, 0.98), "H", -8, [-0.36, 0.2, 0.0]], [2.16, "f_reach", 288, Vector3(-0.14, 0.02, 1.0), "H", -12, [-0.36, 0.2, 0.0]], [2.2, "f_wings", 322, Vector3(-0.62, 0.08, 0.72), "H", -52, [-0.32, 0.2, 0.0]],
	[2.24, "f_wings", 352, Vector3(-0.92, 0.16, 0.34), "H", -82, [-0.28, 0.2, 0.0]], [2.28, "f_wings", 382, Vector3(-0.84, 0.26, 0.14), "H", -100, [-0.2, 0.2, 0.0]], [2.32, "f_bent", 402, Vector3(-0.46, 0.5, 0.12), "H", -140, ONE], [2.36, "f_bent", 410, Vector3(-0.26, 0.56, 0.02), "H", -210, ONE], [2.4, "f_bent", 412, Vector3(-0.24, 0.54, -0.04), "H", -285, ONE],
	[2.44, "f_bent", 412, Vector3(-0.26, 0.52, -0.04), "H", -350, ONE], [2.48, "f_bent", 410, Vector3(-0.32, 0.5, 0.0), "H", -410, ONE], [2.52, "f_bent", 404, Vector3(-0.4, 0.5, 0.04), "H", -470, ONE], [2.56, "f_wide", 394, Vector3(-0.44, 0.62, 0.06), "H", -540, ONE], [2.6, "f_high", 384, Vector3(-0.28, 0.92, 0.06), "H", -610, ONE],
	[2.64, "f_high", 378, Vector3(-0.2, 0.99, 0.06), "H", -678, ONE], [2.68, "f_high", 374, Vector3(-0.18, 1.0, 0.06), "H", -746, ONE], [2.72, "f_high", 371, Vector3(-0.17, 1.0, 0.06), "H", -814, ONE], [2.76, "f_high", 369, Vector3(-0.17, 1.0, 0.07), "H", -882, ONE], [2.8, "f_high", 367, Vector3(-0.17, 0.99, 0.07), "H", -950, ONE],
	[2.84, "f_high", 366, Vector3(-0.18, 0.98, 0.08), "H", -1014, ONE], [2.88, "f_high", 365, Vector3(-0.18, 0.97, 0.08), "H", -1076, ONE], [2.92, "f_high", 364, Vector3(-0.18, 0.96, 0.09), "H", -1138, ONE], [2.96, "f_high", 363, Vector3(-0.18, 0.95, 0.1), "H", -1200, ONE],
	[3.0, "f_high", 362, Vector3(-0.18, 0.94, 0.12), "H", -1258, ONE], [3.05, "f_high", 361, Vector3(-0.19, 0.92, 0.14), "S", 160, ONE], [3.1, "f_high", 360, Vector3(-0.2, 0.9, 0.18), "S", 128, ONE], [3.16, "f_end", 360, Vector3(-0.2, 0.82, 0.26), "S", 84, ONE],
	[3.2, "f_end", 360, Vector3(-0.2, 0.68, 0.34), "S", 24, ONE], [3.24, "f_end", 360, Vector3(-0.22, 0.46, 0.32), "S", -18, [0.04, 0.2, 0.0]], [3.3, "f_end", 360, Vector3(-0.25, 0.27, 0.16), "S", -36, [0.12, 0.2, 0.0]], [3.36, "f_end", 360, Vector3(-0.26, 0.25, 0.12), "S", -32, [0.14, 0.2, 0.0]],
	[3.72, "f_end", 360, Vector3(-0.26, 0.24, 0.12), "S", -33, [0.14, 0.2, 0.0]],
]
## Seconds of the dance (after PICK) at which the stick swishes, and how deep.
const SWISH := [[0.26, 1.0], [0.42, 1.1], [0.6, 1.0], [0.78, 1.1], [1.2, 0.95], [1.42, 1.1], [1.58, 1.15], [1.76, 1.1], [2.1, 0.8], [2.38, 0.95], [2.6, 1.1], [2.72, 1.15], [2.84, 1.15], [2.96, 1.1], [3.2, 0.85]]

const WIDE := [0.28, -0.28, 1.0]
const MONKEY_PACE := 0.6  # seconds here for one of the video
const SLAM := 3.15 * MONKEY_PACE  # when the stick goes into the ground
const MONKEY := [
	[0.0, "t_wide", 0, Vector3(0, 0.2, 0.42), "F", 128, WIDE], [0.45, "t_wide", 0, Vector3(-0.02, 0.3, 0.42), "F", 143, WIDE], [0.67, "t_wide", 6, Vector3(0, 0.38, 0.42), "F", 115, WIDE], [0.79, "t_wide", 4, Vector3(0, 0.44, 0.42), "F", 95, WIDE], [0.9, "t_wide", 4, Vector3(0, 0.54, 0.4), "F", 116, WIDE],
	[1.01, "t_over", 30, Vector3(0, 0.82, 0.28), "F", 157, WIDE], [1.12, "t_over", 58, Vector3(0, 0.86, 0.22), "F", 215, BOTH], [1.24, "t_over", 74, Vector3(0, 0.95, 0.12), "F", 290, BOTH], [1.35, "t_over", 58, Vector3(0, 0.98, 0.1), "F", 358, BOTH], [1.46, "t_wide", 14, Vector3(0, 0.72, 0.36), "F", 430, BOTH], [1.57, "t_wide", 0, Vector3(0, 0.34, 0.44), "F", 498, BOTH],
	[1.69, "t_low", 22, Vector3(0, 0.08, 0.5), "F", 575, BOTH], [1.8, "t_low", 74, Vector3(0, -0.04, 0.52), "F", 648, BOTH], [1.91, "t_low", 125, Vector3(0, 0.02, 0.5), "F", 698, BOTH], [2.02, "f_both", 176, Vector3(0, 0.26, 0.42), "F", 760, BOTH], [2.13, "f_both", 222, Vector3(0, 0.42, 0.42), "F", 826, BOTH], [2.25, "f_both", 274, Vector3(0, 0.62, 0.34), "F", 880, WIDE],
	[2.36, "t_over", 318, Vector3(0, 0.92, 0.14), "F", 900, WIDE], [2.47, "t_air", 346, Vector3(0, 0.96, 0.08), "F", 905, WIDE], [2.58, "t_air", 358, Vector3(0, 0.97, 0.06), "F", 904, WIDE], [2.7, "t_air", 362, Vector3(0, 0.97, 0.05), "F", 912, WIDE], [2.81, "t_air", 362, Vector3(-0.05, 0.92, 0.1), "F", 940, BOTH],
	[2.92, "t_over", 360, Vector3(-0.2, 0.76, 0.24), "F", 966, BOTH], [3.03, "t_wide", 360, Vector3(-0.4, 0.52, 0.32), "F", 984, ONE], [3.15, "t_slam", 360, Vector3(-0.46, 0.38, 0.34), "F", 990, ONE], [3.6, "t_slam", 360, Vector3(-0.46, 0.38, 0.34), "F", 990, ONE],
	[3.71, "t_wide", 358, Vector3(-0.3, 0.38, 0.36), "F", 1030, ONE], [3.82, "t_wide", 352, Vector3(-0.05, 0.26, 0.44), "F", 1090, BOTH], [3.93, "t_wide", 346, Vector3(-0.16, 0.34, 0.42), "F", 1170, BOTH], [4.04, "t_wide", 348, Vector3(-0.18, 0.42, 0.42), "F", 1250, BOTH], [4.16, "t_wide", 356, Vector3(-0.06, 0.4, 0.44), "F", 1335, BOTH],
	[4.27, "t_wide", 366, Vector3(0.1, 0.34, 0.44), "F", 1418, BOTH], [4.38, "t_wide", 374, Vector3(0.18, 0.4, 0.42), "F", 1500, BOTH], [4.49, "t_wide", 372, Vector3(0.14, 0.44, 0.42), "F", 1582, BOTH], [4.61, "t_wide", 362, Vector3(0, 0.36, 0.44), "F", 1668, BOTH], [4.72, "t_wide", 352, Vector3(-0.14, 0.3, 0.44), "F", 1750, BOTH],
	[4.83, "t_wide", 346, Vector3(-0.18, 0.36, 0.42), "F", 1832, BOTH], [4.94, "t_wide", 350, Vector3(-0.1, 0.4, 0.42), "F", 1910, BOTH], [5.06, "t_wide", 358, Vector3(0, 0.44, 0.42), "F", 1990, BOTH], [5.17, "f_both", 364, Vector3(0.0, 0.56, 0.4), "F", 2070, BOTH], [5.28, "t_over", 362, Vector3(-0.1, 0.8, 0.22), "F", 2170, ONE],
	[5.39, "t_crane", 360, Vector3(-0.22, 0.95, 0.04), "F", 2262, ONE], [5.51, "t_crane", 360, Vector3(-0.24, 0.96, 0.02), "F", 2296, ONE], [5.66, "t_crane", 361, Vector3(-0.24, 0.95, 0.02), "F", 2304, ONE], [5.75, "f_both", 380, Vector3(-0.12, 0.62, 0.36), "F", 2368, ONE], [5.84, "f_both", 410, Vector3(0, 0.42, 0.42), "F", 2446, BOTH],
	[5.96, "f_both", 446, Vector3(0, 0.36, 0.44), "F", 2530, BOTH], [6.07, "f_both", 474, Vector3(0, 0.42, 0.44), "F", 2612, BOTH], [6.18, "f_both", 496, Vector3(0, 0.5, 0.42), "F", 2696, BOTH], [6.29, "f_both", 514, Vector3(0, 0.46, 0.44), "F", 2780, BOTH], [6.4, "f_both", 528, Vector3(0, 0.4, 0.44), "F", 2864, BOTH], [6.52, "f_both", 540, Vector3(0, 0.56, 0.4), "F", 2960, BOTH],
	[6.63, "t_over", 548, Vector3(0, 0.86, 0.1), "F", 3052, WIDE], [6.76, "t_yoke", 558, Vector3(0, 0.6, -0.14), "H", -90, [0.44, -0.44, 1.0]], [7.0, "t_yoke", 586, Vector3(0, 0.53, -0.17), "H", -90, [0.46, -0.46, 1.0]], [7.36, "t_yoke", 640, Vector3(0, 0.53, -0.17), "H", -90, [0.46, -0.46, 1.0]],
	[7.5, "f_wide", 676, Vector3(-0.42, 0.56, 0.02), "H", -120, ONE], [7.62, "f_bent", 704, Vector3(-0.46, 0.32, 0.34), "H", -62, ONE], [7.75, "f_both", 722, Vector3(-0.2, 0.14, 0.5), "H", -14, ONE], [7.87, "f_both", 728, Vector3(-0.34, 0.12, 0.36), "H", -70, ONE], [7.98, "t_cool", 724, Vector3(-0.38, 0.1, 0.06), "W", Vector3(-0.75, -0.62, 0.2), [0.12, 0.2, 0.0]],
	[8.12, "t_cool", 720, Vector3(-0.08, 0.14, -0.2), "W", Vector3(-0.62, -0.74, 0.12), [0.3, 0.2, 0.0]], [8.95, "t_cool", 720, Vector3(-0.07, 0.14, -0.2), "W", Vector3(-0.61, -0.75, 0.12), [0.3, 0.2, 0.0]],
]

const TAUNT_SWISH := [[0.6, 0.85], [0.78, 1.0], [1.0, 0.8], [1.3, 1.0], [1.78, 0.75], [2.3, 1.1], [2.5, 1.15], [2.7, 1.1], [2.9, 1.15], [3.1, 1.0], [3.5, 1.05], [3.68, 1.1], [3.86, 1.1], [4.5, 0.85], [4.7, 0.95]]

const STRIKES := {
	# 0:01.5: the stick wheels before him, twice over the top, the second time into the head.
	"wheel": [[0.0, "g", 0, G[0], "W", G[1], G[2]], [0.08, "f_both", 6, Vector3(0.02, 0.34, 0.42), "S", -45, BOTH], [0.15, "f_both", 10, Vector3(0.04, 0.4, 0.42), "S", -130, BOTH], [0.21, "f_both", 10, Vector3(0.02, 0.5, 0.42), "S", -215, BOTH], [0.27, "f_both", 6, Vector3(0.0, 0.56, 0.42), "S", -290, BOTH],
			[0.34, "bow", 2, Vector3(0.0, 0.52, 0.5), "S", -340, [-0.3, -0.08, 0.9]], [0.4, "bow", 0, Vector3(0.0, 0.42, 0.58), "S", -363, [-0.45, -0.15, 1.0]], [0.52, "bow", 0, Vector3(0.0, 0.22, 0.54), "S", -398, [-0.45, -0.15, 1.0]], [0.7, "bow", 0, Vector3(0.0, 0.16, 0.48), "S", -396, [-0.42, -0.05, 1.0]], [1.05, "g", 0, G[0], "S", -334, G[2]]],
	# 0:02.0 to 0:02.3: long and low, one hand at the end of the stick, all the way round, arms like wings.
	"reap": [[0.0, "g", 0, G[0], "W", G[1], G[2]], [0.13, "f_both", -46, Vector3(-0.12, 0.2, 0.3), "H", -70, [-0.3, 0.1, 0.6]], [0.24, "f_reach", 60, Vector3(-0.2, 0.0, 0.8), "H", -40, [-0.36, 0.2, 0.0]], [0.34, "f_wings", 170, Vector3(-0.72, -0.02, 0.62), "H", -46, [-0.34, 0.2, 0.0]], [0.42, "f_wings", 270, Vector3(-0.66, -0.05, 0.66), "H", -40, [-0.36, 0.2, 0.0]],
			[0.5, "f_reach", 350, Vector3(-0.2, -0.12, 0.96), "H", -6, [-0.38, 0.2, 0.0]], [0.6, "f_reach", 400, Vector3(0.0, -0.04, 0.9), "H", 14, [-0.36, 0.2, 0.0]], [0.8, "f_bent", 388, Vector3(-0.05, 0.2, 0.44), "H", 20, [-0.3, 0.1, 0.8]], [1.15, "g", 360, G[0], "W", G[1], G[2]]],
	# 0:02.6 to 0:03.3: two turns flat over his head, then down past it on to him, into the long step.
	"heli": [[0.0, "g", 0, G[0], "W", G[1], G[2]], [0.09, "f_wide", -10, Vector3(-0.28, 0.62, 0.2), "H", -40, ONE], [0.15, "f_high", -14, Vector3(-0.2, 0.96, 0.08), "H", -125, ONE], [0.2, "f_high", -14, Vector3(-0.18, 1.0, 0.07), "H", -210, ONE], [0.25, "f_high", -12, Vector3(-0.18, 1.0, 0.07), "H", -295, ONE], [0.3, "f_high", -10, Vector3(-0.18, 1.0, 0.07), "H", -380, ONE],
			[0.35, "f_high", -8, Vector3(-0.18, 0.98, 0.08), "H", -465, ONE], [0.4, "f_high", -6, Vector3(-0.18, 0.95, 0.12), "H", -530, [-0.1, -0.3, 0.6]], [0.45, "tall", -3, Vector3(-0.08, 0.86, 0.24), "S", 120, [-0.3, -0.05, 1.0]], [0.52, "bow", 0, Vector3(0.0, 0.5, 0.6), "S", 8, [-0.5, -0.2, 1.0]], [0.6, "f_end", 0, Vector3(-0.12, 0.12, 0.5), "S", -40, [-0.36, -0.1, 0.6]],
			[0.95, "f_end", 0, Vector3(-0.18, 0.16, 0.36), "S", -34, [-0.2, 0.0, 0.0]], [1.35, "g", 0, G[0], "W", G[1], G[2]]],
	# 0:02.4: bent low, once round behind his shoulders, and out of it flat across the head.
	"shoulder": [[0.0, "g", 0, G[0], "W", G[1], G[2]], [0.1, "f_bent", 24, Vector3(-0.3, 0.52, 0.12), "H", -60, ONE], [0.17, "f_bent", 34, Vector3(-0.25, 0.55, 0.0), "H", -140, ONE], [0.24, "f_bent", 36, Vector3(-0.24, 0.55, -0.02), "H", -220, ONE], [0.31, "f_bent", 26, Vector3(-0.3, 0.5, 0.1), "H", -290, ONE],
			[0.4, "bowr", 2, Vector3(-0.06, 0.42, 0.6), "H", -356, [-0.4, -0.05, 0.8]], [0.52, "bowr", -34, Vector3(-0.1, 0.36, 0.52), "H", -398, [-0.42, 0.0, 0.9]], [0.7, "bowr", -36, Vector3(-0.1, 0.32, 0.46), "H", -400, [-0.4, 0.0, 1.0]], [1.05, "g", 0, G[0], "W", G[1], G[2]]],
	# The sword and spear video, 0:03.0: over in the air, and the stick comes down with him.
	"flip": [[0.0, "g", 0, G[0], "W", G[1], G[2]], [0.09, "t_low", 0, Vector3(0, 0.3, 0.42), "S", 40, BOTH], [0.19, "t_air", 0, Vector3(0, 0.55, 0.45), "S", 60, BOTH, 50], [0.27, "t_air", 0, Vector3(0, -0.2, 0.68), "S", -10, BOTH, 125], [0.35, "t_air", 0, Vector3(0, -0.36, -0.7), "S", -122, BOTH, 235],
			[0.42, "t_air", 0, Vector3(0, 0.6, -0.36), "S", -212, BOTH, 325], [0.47, "f_reach", 0, Vector3(0, 0.72, 0.36), "S", -292, [-0.3, -0.05, 1.0], 352], [0.52, "bow", 0, Vector3(0.0, 0.32, 0.62), "S", -368, [-0.5, -0.2, 1.0], 360], [0.62, "f_end", 0, Vector3(-0.06, 0.08, 0.5), "S", -402, [-0.36, -0.1, 0.8], 360],
			[0.9, "f_end", 0, Vector3(-0.1, 0.12, 0.44), "S", -396, [-0.3, 0.0, 0.6], 360], [1.3, "g", 0, G[0], "S", -334, G[2], 360]],
	# 0:00.9: tucked under his arm, the open hand measures him, and the stick shoots out past it.
	"palm": [[0.0, "g", 0, G[0], "W", G[1], G[2]], [0.18, "f_palm", -42, Vector3(-0.26, 0.2, -0.14), "H", 40, [0.22, 0.2, 0.0]], [0.27, "f_palm", -40, Vector3(-0.26, 0.21, -0.12), "H", 38, [0.2, 0.2, 0.0]], [0.4, "bow", 12, Vector3(-0.1, 0.32, 0.98), "H", -8, [-0.62, 0.2, 0.0]], [0.52, "bow", 14, Vector3(-0.1, 0.3, 1.0), "H", -10, [-0.62, 0.2, 0.0]],
			[0.74, "f_both", 4, Vector3(-0.05, 0.22, 0.5), "H", 6, [-0.4, 0.05, 0.8]], [1.08, "g", 0, G[0], "W", G[1], G[2]]],
}
const HITS := {"wheel": [0.4, 1.0, 0.0], "reap": [0.5, 1.15, 0.29], "heli": [0.52, 1.0, 0.36], "shoulder": [0.4, 1.0, 0.0], "palm": [0.4, 1.2, 0.0], "flip": [0.52, 1.0, 0.34]}


static func on() -> bool:
	return Config.has_value("d20_staff", "enabled") and bool(Config.value("d20_staff", "enabled"))


static func _way(plane: String, a: Variant) -> Vector3:
	if plane == "W":  # written as a direction
		return a
	var r := deg_to_rad(float(a))
	match plane:
		"F":
			return Vector3(cos(r), sin(r), 0.06)
		"H":
			return Vector3(sin(r), 0.03, cos(r))
	return Vector3(0.05, sin(r), cos(r))


static func _keys(rows: Array, late := 0.0) -> Array:
	return rows.map(func(r: Array) -> Array: return [float(r[0]) + late, r[1], [r[7] if r.size() > 7 else 0, r[2], 0], r[3], _way(r[4], r[5]), r[6]])


## All of them as D20Moves writes its clips.
static func clips() -> Dictionary:
	var out := {}
	for k: String in STRIKES:
		out[k] = _keys(STRIKES[k])
	# (Designer: he does not turn round in this one. He stands in one place and looks at
	# them; what was a turn in the video is a small sway of the body here.)
	var dance := _keys(DANCE.map(func(r: Array) -> Array: return [r[0], r[1], STAND_SWAY * sin(deg_to_rad(float(r[2])))] + r.slice(3)), PICK)
	out["flourish"] = [[0.0, "g", [0, 0, 0], Vector3(-0.22, -0.45, 0.4), Vector3(0.3, -0.05, 0.95), [-0.1, 0.2, 0.0]], [0.16, "pick", [0, 0, 0], Vector3(-0.22, -0.3, 0.5), Vector3(0.3, -0.05, 0.95), [-0.1, 0.2, 0.0]],
			[0.26, "f_low", [0, 0, 0], Vector3(-0.42, 0.1, 0.16), Vector3(0.2, 0.4, -0.7), [0.0, 0.2, 0.0]]] + dance
	out.merge(_thrown())
	out["taunt"] = _keys(MONKEY.map(func(r: Array) -> Array: return [float(r[0]) * MONKEY_PACE] + r.slice(1)))
	return out


## The throwing taunt (D20Taunt): "whirl" three seconds, before him and then over his head;
## "fling" once round himself and it leaves his hands (FLING s); "raise" the hand up for it;
## "caught" it goes on turning over his head and comes down.
const FLING := 0.46
static func _thrown() -> Dictionary:
	var spin := [[0.0, "g", 0, G[0], "W", G[1], G[2]]]
	for i in 10:
		spin.append([0.2 + 0.1 * i, "f_both", 6 + 6 * sin(i * 1.3), Vector3(0.05 * sin(i * 0.9), 0.36 + 0.02 * i, 0.44), "S", -45 - 85 * i, BOTH])
	for i in 24:
		var t := 1.24 + 0.077 * i
		spin.append([minf(t, 3.0), "f_wide" if i == 0 else "f_high", -10 + 8 * sin(i * 0.5), Vector3(-0.28, 0.62, 0.2) if i == 0 else Vector3(-0.18, 1.0, 0.07), "H", -40 - 85 * i, ONE])
	return {"whirl": _keys(spin),
			"fling": _keys([[0.0, "f_high", 0, Vector3(-0.18, 1.0, 0.07), "H", 25, ONE], [0.09, "f_high", 60, Vector3(-0.3, 0.9, 0.1), "H", -40, ONE], [0.19, "f_wings", 160, Vector3(-0.68, 0.15, 0.5), "H", -60, [-0.4, 0.2, 0.0]], [0.29, "f_wings", 255, Vector3(-0.7, 0.18, 0.56), "H", -52, [-0.4, 0.2, 0.0]],
				[0.38, "bow", 330, Vector3(-0.3, 0.34, 0.8), "H", -25, [-0.4, 0.2, 0.0]], [FLING, "bow", 368, Vector3(0.0, 0.36, 0.95), "H", 0, [-0.4, 0.2, 0.0]], [0.62, "bow", 384, Vector3(0.12, 0.3, 0.9), "H", 10, [-0.4, 0.2, 0.0]], [0.95, "g", 360, G[0], "W", G[1], [-0.1, 0.2, 0.0]]]),
			"raise": _keys([[0.0, "g", 0, G[0], "W", G[1], [-0.1, 0.2, 0.0]], [0.16, "f_high", 0, Vector3(-0.2, 1.02, 0.12), "H", 30, ONE], [0.7, "f_high", 0, Vector3(-0.2, 1.04, 0.12), "H", 30, ONE]]),
			"caught": _keys([[0.0, "f_high", 0, Vector3(-0.2, 1.02, 0.1), "H", 30, ONE], [0.07, "f_high", -6, Vector3(-0.18, 1.0, 0.07), "H", -55, ONE], [0.14, "f_high", -8, Vector3(-0.18, 1.0, 0.07), "H", -140, ONE], [0.21, "f_high", -6, Vector3(-0.18, 1.0, 0.07), "H", -225, ONE], [0.28, "f_high", -4, Vector3(-0.18, 0.98, 0.08), "H", -310, ONE],
				[0.36, "tall", 0, Vector3(-0.1, 0.8, 0.26), "H", -385, [-0.2, 0.0, 0.6]], [0.5, "f_end", 0, Vector3(-0.12, 0.12, 0.45), "S", -40, [-0.3, -0.1, 0.6]], [0.85, "g", 0, G[0], "W", G[1], G[2]]])}


# --- fluid ----------------------------------------------------------------------------------------------

## The body goes with the stick (his chest turns to where its tip is and leans with it, his
## head stays on them), and no limb jumps from pose to pose: every one glides, over
## [d20_staff] glide seconds in the long dances, over glide_strikes in a blow.
static func fluid(rig: D4Rig, clip: Animation, keys: Array, name: String) -> void:
	if not on():
		return
	var long_one := name in ["flourish", "taunt", "whirl"]
	var glide := float(Config.value("d20_staff", "glide" if long_one else "glide_strikes")) / D19Moves.STEP
	var sway := float(Config.value("d20_staff", "sway")) * (1.0 if long_one or STRIKES.has(name) else 0.5)
	var times := keys.map(func(k: Array) -> float: return float(k[0]))
	var part := {}
	var n := 0
	for t in clip.get_track_count():
		var bone := String(clip.track_get_path(t)).get_slice(":", 1).trim_prefix(D4Rig.B)
		if clip.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			part[bone] = t
			n = maxi(n, clip.track_get_key_count(t))
		elif bone == "Hips":
			part["place"] = t
	var tables := {}
	for bone: String in part:
		if bone == "place":
			continue
		var t: int = part[bone]
		var list := []
		for j in n:
			list.append(clip.track_get_key_value(t, mini(j, clip.track_get_key_count(t) - 1)))
		var share: float = {"Spine": 0.3, "Spine1": 0.35, "Spine2": 0.35, "Neck": -0.75}.get(bone, 0.0)
		if share != 0.0:
			for j in n:
				var s := clip.length * j / (n - 1)
				var f := D19Moves._find(times, s, false)
				var way := (keys[f[0]][4] as Vector3).normalized().lerp((keys[f[0] + 1][4] as Vector3).normalized(), f[1])
				var mid := (keys[f[0]][3] as Vector3).lerp(keys[f[0] + 1][3], f[1])
				var k := sway * share * smoothstep(0.0, 0.15, minf(s, clip.length - s))
				list[j] = ((list[j] as Quaternion) * Quaternion(Vector3.UP, deg_to_rad(k * (way.x + mid.x * 1.2))) * Quaternion(Vector3.RIGHT, deg_to_rad(-k * 0.55 * way.y))).normalized()
		tables[bone] = _soft(list, glide) if bone != "Hips" else list
	var ups := []
	for j in n:
		ups.append((clip.track_get_key_value(part["place"], j) as Vector3).y)
	var high := []
	for j in n:
		high.append(_mean(ups, j, glide))
	for bone: String in tables:
		var t: int = part[bone]
		while clip.track_get_key_count(t) > 0:
			clip.track_remove_key(t, 0)
		for j in n:
			clip.rotation_track_insert_key(t, clip.length * j / (n - 1), tables[bone][j])
	# His feet stay on the ground (a hand's breadth over it he is jumping).
	var scale: float = rig.skeleton.motion_scale
	for j in n:
		var rot := {}
		for bone: String in tables:
			rot[D4Rig.B + bone] = tables[bone][j]
		var on_ground := D19Moves._ground(rig, rot, Quaternion.IDENTITY)
		clip.track_set_key_value(part["place"], j, Vector3(0, (on_ground + maxf(float(high[j]) * scale - on_ground - 0.06, 0.0)) / scale, 0))


## Each of them the weighted mean of the ones around it.
static func _soft(list: Array, wide: float) -> Array:
	if wide <= 0.05:
		return list
	var out := []
	var far := ceili(wide * 2.5)
	for j in list.size():
		var q: Quaternion = list[j]
		var sum := Vector4.ZERO
		var reach := mini(far, mini(j, list.size() - 1 - j))  # (the first and the last stay)
		for k in range(-reach, reach + 1):
			var o: Quaternion = list[j + k]
			var w := exp(-0.5 * k * k / (wide * wide)) * (1.0 if o.dot(q) >= 0.0 else -1.0)
			sum += Vector4(o.x, o.y, o.z, o.w) * w
		out.append(Quaternion(sum.x, sum.y, sum.z, sum.w).normalized())
	return out


static func _mean(list: Array, j: int, wide: float) -> float:
	var reach := mini(ceili(wide * 2.5), mini(j, list.size() - 1 - j))
	var sum := 0.0
	var all := 0.0
	for k in range(-reach, reach + 1):
		var w := exp(-0.5 * k * k / maxf(wide * wide, 0.01))
		sum += float(list[j + k]) * w
		all += w
	return sum / all
