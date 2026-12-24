class_name D23Moves10
extends RefCounted
## Draft 23: ten parkour moves learned from the designer's video "100 Parkour Moves", 6:08 to 6:51, joint by joint
## (library "ten"). The times in the notes are seconds of the video; a turn is [forward flip, turn left, cartwheel,
## round his own length] as in D19Moves. D23Track lays the way of the body for each of them: hands stay where they
## hold, everything else falls as a body falls.
##   trapdoor, diveroll, giant, swing180, vortex, gainer, dashbomb, rollbomb, koala

const POSES := {
	"clockleft": {"hip": 1.0, "spine": Vector3(0.02, 1, -0.08), "chest": Vector3(-0.1, 1, -0.2), "neck": Vector3(-0.1, 1, -0.75), "arm": [Vector3(0.95, 0.1, -0.25), Vector3(-0.12, 1, 0.12)], "fore": [Vector3(0.7, -0.5, 0.1), Vector3(-0.2, 1, 0.05)],
			"thigh": [Vector3(0.16, -1, 0.25), Vector3(0.2, -1, -0.15)], "shin": [Vector3(0, -1, -0.75), Vector3(0.05, -1, -0.2)]},
	"clockturn": {"hip": 1.0, "spine": Vector3(0.05, 1, 0.0), "chest": Vector3(0.12, 1, -0.08), "neck": Vector3(0, 1, -0.6), "arm": [Vector3(0.7, -0.5, 0.4), Vector3(0.05, 1, 0.12)], "fore": [Vector3(-0.6, 0.3, 0.7), Vector3(0.0, 1, 0.05)],
			"thigh": [Vector3(0.1, -1, 0.1), Vector3(0.12, -1, -0.2)], "shin": [Vector3(0, -1, -0.35), Vector3(0, -1, -0.5)]},
	"clockright": {"hip": 1.0, "spine": Vector3(0, 1, -0.1), "chest": Vector3(0.08, 1, -0.22), "neck": Vector3(0.1, 1, -0.75), "arm": [Vector3(1, 0.25, -0.2), Vector3(0.28, 1, 0.12)], "fore": [Vector3(0.8, 0.5, 0.1), Vector3(0.24, 1, 0.05)],
			"thigh": [Vector3(0.24, -1, -0.15), Vector3(0.16, -1, 0.2)], "shin": [Vector3(0.05, -1, -0.25), Vector3(0, -1, -0.7)]},
	# --- lying in the air on his back: head and chest up, both arms straight down to his feet, the pistol in them
	"feetaim": {"hip": 1.0, "spine": Vector3(0, 1, 0.34), "chest": Vector3(0, 0.95, 0.62), "neck": Vector3(0, 0.7, 0.9), "arm": [Vector3(-0.12, -1, 0.42), Vector3(-0.1, -1, 0.42)], "fore": [Vector3(-0.16, -1, 0.3), Vector3(-0.12, -1, 0.3)],
			"thigh": [Vector3(0.2, -1, 0.06), Vector3(0.16, -1, 0.02)], "shin": [Vector3(0.04, -1, -0.12), Vector3(0.02, -1, -0.04)]},
	"feetkick": {"hip": 1.0, "spine": Vector3(0, 1, 0.24), "chest": Vector3(0, 1, 0.48), "neck": Vector3(0, 0.8, 0.9), "arm": [Vector3(-0.1, -0.85, 0.75), Vector3(-0.08, -0.85, 0.75)], "fore": [Vector3(-0.16, -0.7, 0.85), Vector3(-0.12, -0.7, 0.85)],
			"thigh": [Vector3(0.22, -1, 0.12), Vector3(0.18, -1, 0.04)], "shin": [Vector3(0.04, -1, -0.2), Vector3(0.02, -1, -0.06)]},
	"airroll": {"hip": 1.0, "spine": Vector3(0, 1, 0.12), "chest": Vector3(0.12, 1, 0.15), "neck": Vector3(0.1, 1, 0.3), "arm": [Vector3(0.35, -0.6, 0.7), Vector3(0.35, -0.7, 0.6)], "fore": [Vector3(-0.5, 0.1, 0.8), Vector3(-0.45, 0.0, 0.8)],
			"thigh": [Vector3(0.14, -1, 0.1), Vector3(0.12, -1, -0.1)], "shin": [Vector3(0, -1, -0.3), Vector3(0, -1, -0.45)]},
	# --- on a bar
	"gtuck": {"hip": 1.0, "spine": Vector3(0, 1, 0.25), "chest": Vector3(0, 1, 0.2), "neck": Vector3(0, 1, 0.35), "arm": [Vector3(0.18, 1, 0.3), Vector3(0.18, 1, 0.3)], "fore": [Vector3(-0.05, 1, 0.1), Vector3(-0.05, 1, 0.1)],
			"thigh": [Vector3(0.14, 0.35, 1), Vector3(0.12, 0.25, 1)], "shin": [Vector3(0, -1, -0.25), Vector3(0, -1, -0.35)]},
	"gball": {"hip": 1.0, "spine": Vector3(0, 0.95, 0.5), "chest": Vector3(0, 0.9, 0.6), "neck": Vector3(0, 0.8, 0.7), "arm": [Vector3(0.35, 0.8, 0.8), Vector3(0.35, 0.8, 0.8)], "fore": [Vector3(-0.1, 1, 0.3), Vector3(-0.1, 1, 0.3)],
			"thigh": [Vector3(0.14, 0.85, 0.6), Vector3(0.12, 0.75, 0.7)], "shin": [Vector3(0, -0.55, 0.6), Vector3(0, -0.65, 0.5)]},
	"gpress": {"hip": 1.0, "spine": Vector3(0, 1, 0.05), "chest": Vector3(0, 1, 0.1), "neck": Vector3(0, 1, -0.15), "arm": [Vector3(0.75, 0.1, 0.65), Vector3(0.75, 0.1, 0.65)], "fore": [Vector3(-0.35, 1, 0.1), Vector3(-0.35, 1, 0.1)],
			"thigh": [Vector3(0.16, -0.85, 0.6), Vector3(0.1, -0.95, 0.4)], "shin": [Vector3(0, -0.4, -1), Vector3(0, -0.55, -0.9)]},
	"ghand": {"hip": 1.0, "spine": Vector3(0, 1, -0.06), "chest": Vector3(0, 1, -0.1), "neck": Vector3(0, 1, -0.55), "arm": [Vector3(0.16, 1, 0.06), Vector3(0.16, 1, 0.06)], "fore": [Vector3(-0.04, 1, 0.04), Vector3(-0.04, 1, 0.04)],
			"thigh": [Vector3(0.18, -1, 0.42), Vector3(0.1, -1, 0.25)], "shin": [Vector3(0, -0.45, -1), Vector3(0, -0.7, -0.8)]},
	"gfall": {"hip": 1.0, "spine": Vector3(0, 1, 0.04), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.16, 1, 0.12), Vector3(0.16, 1, 0.12)], "fore": [Vector3(-0.04, 1, 0.05), Vector3(-0.04, 1, 0.05)],
			"thigh": [Vector3(0.2, -1, 0.12), Vector3(0.12, -1, -0.02)], "shin": [Vector3(0, -0.35, -1), Vector3(0, -0.5, -0.9)]},
	"glong": {"hip": 1.0, "spine": Vector3(0, 1, -0.08), "chest": Vector3(0, 1, -0.12), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.16, 1, 0.02), Vector3(0.16, 1, 0.02)], "fore": [Vector3(-0.04, 1, 0.0), Vector3(-0.04, 1, 0.0)],
			"thigh": [Vector3(0.12, -1, -0.12), Vector3(0.08, -1, -0.02)], "shin": [Vector3(0, -1, -0.35), Vector3(0, -1, -0.2)]},
	"gflat": {"hip": 1.0, "spine": Vector3(0, 1, 0.1), "chest": Vector3(0, 1, 0.05), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.18, 1, 0.12), Vector3(0.18, 1, 0.12)], "fore": [Vector3(-0.05, 1, 0.05), Vector3(-0.05, 1, 0.05)],
			"thigh": [Vector3(0.14, -0.75, 0.7), Vector3(0.12, -0.9, 0.5)], "shin": [Vector3(0, -1, -0.3), Vector3(0, -1, -0.5)]},
	"lturn": {"hip": 1.0, "spine": Vector3(-0.1, 1, 0.35), "chest": Vector3(-0.2, 1, 0.45), "neck": Vector3(0.2, 1, 0.3), "arm": [Vector3(0.8, 0.45, 0.4), Vector3(0.6, -0.5, 0.7)], "fore": [Vector3(0.2, 0.5, 0.8), Vector3(0.0, -0.5, 0.8)],
			"thigh": [Vector3(0.2, -0.2, 1), Vector3(0.2, -0.35, 0.95)], "shin": [Vector3(0, -1, -0.5), Vector3(0, -1, -0.7)]},
	"lover": {"hip": 1.0, "spine": Vector3(0, 0.95, 0.5), "chest": Vector3(0, 0.8, 0.75), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.3, -0.45, 0.9), Vector3(0.3, -0.45, 0.9)], "fore": [Vector3(0.0, -0.55, 0.85), Vector3(0.0, -0.55, 0.85)],
			"thigh": [Vector3(0.45, -0.55, 0.85), Vector3(0.3, -0.75, 0.6)], "shin": [Vector3(0.05, -0.7, -0.8), Vector3(0, -0.6, -0.95)]},
	"lfall": {"hip": 1.0, "spine": Vector3(0, 1, 0.25), "chest": Vector3(0, 1, 0.3), "neck": Vector3(0, 1, 0.25), "arm": [Vector3(0.25, 0.75, 0.85), Vector3(0.25, 0.75, 0.85)], "fore": [Vector3(-0.05, 0.9, 0.5), Vector3(-0.05, 0.9, 0.5)],
			"thigh": [Vector3(0.35, -1, 0.35), Vector3(0.2, -1, 0.1)], "shin": [Vector3(0, -0.8, -0.65), Vector3(0, -0.8, -0.7)]},
	# --- on his hands
	"palmlean": {"spine": Vector3(-0.1, 1, 0.5), "chest": Vector3(-0.15, 0.9, 0.7), "neck": Vector3(0, 1, 0.4), "arm": [Vector3(0.25, -0.8, 0.55), Vector3(0.85, -0.45, -0.1)], "fore": [Vector3(0.0, -1, 0.2), Vector3(0.5, -0.8, 0.3)],
			"thigh": [Vector3(0.12, -0.8, 0.55), Vector3(0.1, -1, -0.2)], "shin": [Vector3(0, -1, -0.5), Vector3(0, -1, -0.5)], "hip": 0.95},
	"palmtuck": {"hip": 1.0, "spine": Vector3(0, 0.42, 1), "chest": Vector3(0, 0.02, 1), "neck": Vector3(0, 0.1, 1), "arm": [Vector3(0.16, -1, -0.12), Vector3(0.16, -1, -0.12)], "fore": [Vector3(-0.08, -1, 0.05), Vector3(-0.08, -1, 0.05)],
			"thigh": [Vector3(0.3, -0.42, 0.95), Vector3(0.26, -0.3, 1)], "shin": [Vector3(-0.1, -0.12, -1), Vector3(-0.08, -0.02, -1)]},
	"palmone": {"hip": 1.0, "spine": Vector3(0.05, 0.42, 1), "chest": Vector3(0.05, 0.05, 1), "neck": Vector3(0, 0.05, 1), "arm": [Vector3(0.12, -1, -0.1), Vector3(0.75, -0.35, -0.65)], "fore": [Vector3(-0.08, -1, 0.05), Vector3(0.35, -0.5, -0.4)],
			"thigh": [Vector3(0.3, -0.35, 0.95), Vector3(0.26, -0.25, 1)], "shin": [Vector3(-0.1, -0.05, -1), Vector3(-0.08, 0.05, -1)]},
	"palmoff": {"hip": 0.98, "spine": Vector3(0.12, 1, 0.3), "chest": Vector3(0.2, 1, 0.35), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.45, -0.95, -0.25), Vector3(0.35, 1, 0.35)], "fore": [Vector3(0.15, -1, 0.1), Vector3(0.05, 0.9, 0.5)],
			"thigh": [Vector3(0.2, -0.75, 0.65), Vector3(0.14, -0.55, 0.9)], "shin": [Vector3(0, -1, -0.55), Vector3(0, -1, -0.1)]},
	# --- the dive with a turn
	"dvarm": {"hip": 1.0, "spine": Vector3(0.1, 1, 0.12), "chest": Vector3(0.25, 1, 0.15), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.35, 0.3, 0.95), Vector3(0.55, 1, -0.1)], "fore": [Vector3(-0.3, 0.4, 0.8), Vector3(0.2, 1, 0.15)],
			"thigh": [Vector3(0.12, -1, 0.3), Vector3(0.3, -1, -0.35)], "shin": [Vector3(0, -1, -0.2), Vector3(0.05, -1, -0.3)]},
	"dvflat": {"hip": 1.0, "spine": Vector3(0, 1, 0.05), "chest": Vector3(0, 1, 0.1), "neck": Vector3(0, 1, 0.15), "arm": [Vector3(0.75, 0.75, 0.3), Vector3(0.6, 0.5, 0.75)], "fore": [Vector3(0.0, 0.9, 0.55), Vector3(-0.35, 0.6, 0.7)],
			"thigh": [Vector3(0.25, -1, 0.35), Vector3(0.12, -1, -0.15)], "shin": [Vector3(0, -1, -0.55), Vector3(0, -1, -0.3)]},
	"dvhand": {"spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.35), "neck": Vector3(0, 0.6, 0.9), "arm": [Vector3(0.3, 1, 0.35), Vector3(0.3, 1, 0.35)], "fore": [Vector3(-0.05, 1, 0.15), Vector3(-0.05, 1, 0.15)],
			"thigh": [Vector3(0.14, -1, 0.15), Vector3(0.12, -0.7, 0.8)], "shin": [Vector3(0, -1, -0.35), Vector3(0, -0.9, -0.7)]},
	# --- in the air
	"kback": {"spine": Vector3(0, 1, 0.1), "chest": Vector3(-0.1, 1, -0.05), "neck": Vector3(-0.45, 1, -0.2), "arm": [Vector3(0.45, -0.5, 0.75), Vector3(0.6, -0.2, -0.4)], "fore": [Vector3(0.1, 0.3, 1), Vector3(0.4, 0.2, -0.6)],
			"thigh": [Vector3(0.14, -0.8, 0.65), Vector3(0.16, -0.85, 0.5)], "shin": [Vector3(0, -1, -0.65), Vector3(0, -1, -0.75)]},
	"karch": {"hip": 1.0, "spine": Vector3(0, 1, -0.3), "chest": Vector3(0, 1, -0.62), "neck": Vector3(0, 0.7, -1), "arm": [Vector3(0.3, 1, -0.45), Vector3(0.3, 1, -0.45)], "fore": [Vector3(-0.05, 1, -0.25), Vector3(-0.05, 1, -0.25)],
			"thigh": [Vector3(0.12, -1, -0.1), Vector3(0.2, -1, 0.05)], "shin": [Vector3(0, -1, -0.5), Vector3(0, -1, -0.35)]},
	"kwhip": {"hip": 1.0, "spine": Vector3(0, 1, 0.1), "chest": Vector3(0, 1, 0.1), "neck": Vector3(0, 1, -0.2), "arm": [Vector3(0.35, 0.75, 0.6), Vector3(0.35, 0.35, 0.85)], "fore": [Vector3(-0.35, 0.7, 0.6), Vector3(-0.4, 0.2, 0.85)],
			"thigh": [Vector3(0.3, -0.6, 0.85), Vector3(0.2, -1, 0.15)], "shin": [Vector3(0, -1, 0.05), Vector3(0, -1, -0.45)]},
	"koala": {"hip": 1.0, "spine": Vector3(0, 1, 0.12), "chest": Vector3(0, 1, 0.2), "neck": Vector3(0.35, 1, 0.1), "arm": [Vector3(0.5, 0.15, 0.75), Vector3(0.5, -0.35, 0.75)], "fore": [Vector3(-0.8, 0.1, 0.45), Vector3(-0.8, -0.15, 0.45)],
			"thigh": [Vector3(0.6, -0.75, 0.65), Vector3(0.6, -0.75, 0.6)], "shin": [Vector3(-0.55, -0.9, 0.15), Vector3(-0.5, -0.95, 0.1)]},
	"kswing": {"hip": 1.0, "spine": Vector3(0.1, 1, 0.1), "chest": Vector3(0.1, 1, 0.12), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.5, 0.8, 0.5), Vector3(0.45, 0.3, 0.8)], "fore": [Vector3(0.0, 0.9, 0.4), Vector3(-0.4, 0.4, 0.7)],
			"thigh": [Vector3(0.5, -0.9, 0.3), Vector3(0.15, -0.7, 0.75)], "shin": [Vector3(0.1, -1, -0.2), Vector3(0, -1, -0.6)]},
	"tkick": {"hip": 1.0, "spine": Vector3(0, 1, -0.1), "chest": Vector3(0, 1, -0.05), "neck": Vector3(0, 1, 0.25), "arm": [Vector3(0.6, 0.85, 0.3), Vector3(0.7, 0.75, 0.1)], "fore": [Vector3(0.1, 1, 0.3), Vector3(0.2, 1, 0.1)],
			"thigh": [Vector3(0.14, 0.1, 1), Vector3(0.16, -0.85, 0.55)], "shin": [Vector3(0, -0.75, 0.6), Vector3(0, -1, -0.05)]},
	"tflat": {"hip": 1.0, "spine": Vector3(0, 1, -0.12), "chest": Vector3(0, 1, -0.2), "neck": Vector3(0, 1, -0.1), "arm": [Vector3(0.95, 0.75, 0.1), Vector3(0.95, 0.6, 0.0)], "fore": [Vector3(0.6, 1, 0.25), Vector3(0.7, 0.8, 0.15)],
			"thigh": [Vector3(0.14, -0.85, 0.5), Vector3(0.12, -0.9, 0.4)], "shin": [Vector3(0, -1, 0.0), Vector3(0, -1, -0.15)]},
	"tbend": {"hip": 1.0, "spine": Vector3(0.1, 1, 0.05), "chest": Vector3(0.15, 1, 0.1), "neck": Vector3(0.1, 1, 0.3), "arm": [Vector3(1, 0.1, 0.35), Vector3(0.6, 0.9, 0.35)], "fore": [Vector3(0.8, -0.2, 0.6), Vector3(0.25, 1, 0.3)],
			"thigh": [Vector3(0.16, -1, 0.2), Vector3(0.12, -1, 0.05)], "shin": [Vector3(0, -0.25, -1), Vector3(0, -0.45, -0.9)]},
	"tvee": {"hip": 1.0, "spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, 0.05), "neck": Vector3(0, 0.9, 0.55), "arm": [Vector3(0.75, 0.9, 0.1), Vector3(0.75, 0.9, 0.1)], "fore": [Vector3(0.45, 1, 0.1), Vector3(0.45, 1, 0.1)],
			"thigh": [Vector3(0.2, -1, 0.2), Vector3(0.14, -1, 0.1)], "shin": [Vector3(0, -1, -0.15), Vector3(0, -1, -0.3)]},
	"tsweep": {"spine": Vector3(0.1, 1, 0.55), "chest": Vector3(0.3, 0.9, 0.7), "neck": Vector3(0.1, 1, 0.35), "arm": [Vector3(0.75, -0.6, 0.35), Vector3(0.1, 0.75, 0.75)], "fore": [Vector3(0.5, -0.7, 0.4), Vector3(-0.25, 0.7, 0.75)],
			"thigh": [Vector3(0.3, -0.35, 1), Vector3(0.25, -0.5, 0.9)], "shin": [Vector3(0, -1, -0.7), Vector3(0, -1, -0.9)]},
	"vlay": {"hip": 1.0, "spine": Vector3(0.05, 1, 0.02), "chest": Vector3(0.12, 1, 0.05), "neck": Vector3(0.1, 1, 0.2), "arm": [Vector3(0.45, -0.75, 0.5), Vector3(0.9, 0.55, -0.25)], "fore": [Vector3(-0.1, -0.5, 0.85), Vector3(0.7, 0.75, 0.1)],
			"thigh": [Vector3(0.16, -1, 0.1), Vector3(0.22, -1, -0.15)], "shin": [Vector3(0, -1, -0.05), Vector3(0.03, -1, -0.2)]},
	"kgup": {"hip": 1.0, "spine": Vector3(0, 1, 0.35), "chest": Vector3(0, 0.95, 0.55), "neck": Vector3(0, 1, 0.15), "arm": [Vector3(0.25, -0.95, 0.35), Vector3(0.25, -0.95, 0.35)], "fore": [Vector3(0.0, -1, 0.1), Vector3(0.0, -1, 0.1)],
			"thigh": [Vector3(0.2, 0.25, 1), Vector3(0.2, 0.15, 1)], "shin": [Vector3(0, -0.85, -0.6), Vector3(0, -0.85, -0.7)]},
	"kgrab": {"hip": 1.0, "spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.25), "neck": Vector3(0, 0.75, -0.75), "arm": [Vector3(0.3, -0.7, 0.75), Vector3(0.3, -0.7, 0.75)], "fore": [Vector3(-0.1, -0.1, 1), Vector3(-0.1, -0.1, 1)],
			"thigh": [Vector3(0.16, 0.65, 0.85), Vector3(0.12, 0.55, 0.9)], "shin": [Vector3(0, -0.85, 0.15), Vector3(0, -0.9, 0.0)]},
	"dsit": {"hip": 1.0, "spine": Vector3(0, 1, -0.05), "chest": Vector3(0, 1, 0.1), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.3, -0.9, -0.55), Vector3(0.3, -0.9, -0.55)], "fore": [Vector3(0.05, -1, -0.12), Vector3(0.05, -1, -0.12)],
			"thigh": [Vector3(0.14, 0.12, 1), Vector3(0.1, 0.05, 1)], "shin": [Vector3(0, 0.0, 1), Vector3(0, 0.06, 1)]},
	"dstep": {"hip": 1.0, "spine": Vector3(0, 1, 0.05), "chest": Vector3(0, 1, 0.12), "neck": Vector3(0, 1, 0.15), "arm": [Vector3(0.6, -0.6, 0.55), Vector3(0.7, -0.6, -0.4)], "fore": [Vector3(0.1, 0.2, 0.9), Vector3(0.4, -0.7, 0.2)],
			"thigh": [Vector3(0.12, 0.25, 1), Vector3(0.12, -0.35, 0.9)], "shin": [Vector3(0, -1, 0.1), Vector3(0, -1, -0.5)]},
	"wings": {"hip": 1.0, "spine": Vector3(0, 1, 0.25), "chest": Vector3(0, 1, 0.4), "neck": Vector3(0, 1, 0.4), "arm": [Vector3(1, 0.2, 0.05), Vector3(1, 0.15, 0.1)], "fore": [Vector3(0.95, 0.2, 0.3), Vector3(0.95, 0.1, 0.35)],
			"thigh": [Vector3(0.14, -0.9, 0.55), Vector3(0.16, -0.8, 0.7)], "shin": [Vector3(0, -1, -0.2), Vector3(0, -1, -0.35)]},
}

const CLIPS := {
	# 367.4 - 369.3: legs thrown up in front, flat on his back in the air, a half turn, head down, over, arms a V.
	"trapdoor": [[0.0, "load", [0, 0, 0, 0]], [0.06, "tkick", [-20, 0, 0, 0]], [0.15, "tkick", [-55, 0, 0, 0]], [0.24, "tflat", [-84, 0, 0, 0]], [0.37, "tflat", [-97, 0, 0, 6]], [0.48, "tbend", [-120, 0, 0, 62]], [0.57, "tbend", [-155, 0, 0, 126]], [0.65, "tbend", [-190, 0, 0, 180]], [0.72, "tuck", [-232, 0, 0, 222]], [0.81, "tvee", [-286, 0, 0, 296]], [0.89, "tvee", [-328, 0, 0, 345]], [1.0, "land", [-360, 0, 0, 360]]],
	# Deep into the knees with the weight of the fall, a hand on the ground, and out of it into the run.
	"sink": [[0.0, "land", [2, 0, 0]], [0.24, "low", [12, -6, 0]], [0.46, "touch", [14, -8, 0]], [0.74, "drive", [12, 0, 0]], [1.0, "push", [6, 0, 0]]],
	# After the needle: the shot while he lies in the air, head first, feet behind him; once round to the right like the hand of a clock.
	"clockshot": [[0.0, "load", [6, 0, 0, 0]], [0.09, "shot", [26, 0, 0, 0]], [0.19, "clockleft", [54, 0, 0, 0]], [0.245, "clockleft", [64, 0, 0, 0]], [0.32, "clockleft", [76, 0, 0, 34]], [0.42, "clockturn", [84, 0, 0, 170]], [0.52, "clockright", [86, 0, 0, 318]], [0.6, "clockright", [88, 0, 0, 360]], [0.7, "clockright", [93, 0, 0, 364]], [0.84, "dvhand", [112, 0, 0, 360]], [1.0, "dvhand", [140, 0, 0, 360]]],
	# 373.25 - 374.7: a shoulder drops, the other arm goes over, once round his own length lying in the air, hands, neck, back, up.
	"diveroll": [[0.0, "push", [6, 0, 0, 0]], [0.08, "dvarm", [34, 0, 0, 40]], [0.17, "dvarm", [70, 0, 0, 125]], [0.25, "dvflat", [86, 0, 0, 205]], [0.33, "-dvflat", [92, 0, 0, 290]], [0.41, "super", [108, 0, 0, 348]], [0.48, "dvhand", [140, 0, 0, 360]], [0.56, "dvhand", [178, 4, 0, 360]], [0.64, "ball", [222, 8, 10, 360]], [0.73, "ball", [276, 8, 14, 360]], [0.82, "sit", [330, 4, 6, 360]], [0.9, "low", [354, 0, 0, 360]], [1.0, "push", [364, 0, 0, 360]]],
	# 376.73, 375.40 - 376.67: knees to the bar, feet over it, pressed out to a handstand with bent knees, down the other side on long arms.
	"giant": [[0.0, "glong", [34, 0, 0]], [0.09, "glong", [4, 0, 0]], [0.18, "gtuck", [-22, 0, 0]], [0.25, "gball", [-82, 0, 0]], [0.31, "gball", [-134, 0, 0]], [0.37, "gpress", [-170, 0, 0]], [0.46, "gpress", [-181, 0, 0]], [0.55, "ghand", [-190, 0, 0]], [0.62, "ghand", [-208, 0, 0]], [0.68, "gfall", [-238, 0, 0]], [0.74, "gfall", [-274, 0, 0]], [0.8, "gfall", [-314, 0, 0]], [0.87, "glong", [-352, 0, 0]], [0.93, "gflat", [-382, 0, 0]], [1.0, "gflat", [-418, 0, 0]]],
	"tobar": [[0.0, "push", [6, 0, 0]], [0.14, "load", [4, 0, 0]], [0.36, "shot", [2, 0, 0]], [0.68, "glong", [14, 0, 0]], [1.0, "glong", [36, 0, 0]]],
	"offbar": [[0.0, "gflat", [-58, 0, 0]], [0.3, "wings", [-34, 0, 0]], [0.65, "reach", [-12, 0, 0]], [1.0, "land", [0, 0, 0]]],
	# 379.85 - 381.30: off one bar lying flat, half round, over the next one, caught with his face to it, down behind it.
	"swing180": [[0.0, "glong", [40, 0, 0, 0]], [0.11, "glong", [22, 0, 0, 0]], [0.19, "glong", [-2, 0, 0, 0]], [0.27, "gflat", [-38, 0, 0, 0]], [0.35, "gflat", [-68, 0, 0, 0]], [0.42, "gflat", [-90, 0, 0, 0]], [0.5, "lturn", [-84, 0, 0, 62]], [0.58, "lturn", [-66, 0, 0, 128]], [0.67, "lover", [-52, 0, 0, 180]], [0.75, "lover", [-46, 0, 0, 180]], [0.84, "lfall", [-50, 0, 0, 180]], [0.93, "lfall", [-38, 0, 0, 180]], [1.0, "lfall", [-26, 0, 0, 180]]],
	"dropturn": [[0.0, "lfall", [-26, 0, 0, 180]], [0.17, "tuck", [-14, 0, 0, 250]], [0.36, "wings", [-4, 0, 0, 345]], [0.5, "land", [2, 0, 0, 360]], [0.68, "low", [12, 0, 0, 360]], [0.86, "drive", [12, 0, 0, 360]], [1.0, "push", [6, 0, 0, 360]]],
	# 390.0 - 391.7: an arm throws him round his own length while he lies in the air, then small, head down, over.
	# head first out along the way he flies (steep while he still rises); rolls onto his back, curls up, fires past his
	# feet (0.5), lies flatter and flatter, rolls on the same way where the curve turns down (1.4 .. 1.8)
	"turnshot": [[0.0, "jl_soar", [4, 0, 0, 0]], [0.1, "super", [34, 0, 0, 0]], [0.19, "super", [54, 0, 0, 20]], [0.28, "airroll", [56, 0, 0, 100]], [0.36, "airroll", [56, 0, 0, 168]], [0.43, "feetaim", [64, 0, 0, 180]], [0.49, "feetaim", [65, 0, 0, 180]], [0.53, "feetkick", [61, 0, 0, 180]], [0.64, "feetaim", [66, 0, 0, 180]], [1.0, "feetaim", [73, 0, 0, 180]], [1.38, "feetaim", [82, 0, 0, 183]], [1.52, "airroll", [82, 0, 0, 260]], [1.66, "vlay", [87, 0, 0, 340]], [1.8, "vlay", [90, 0, 0, 360]]],
	# out of lying in the air head first down onto his hands, for a roll
	"divein": [[0.0, "vlay", [90, 0, 0, 0]], [0.45, "super", [104, 0, 0, 0]], [1.0, "dvhand", [138, 0, 0, 0]]],
	"vortex2": [[0.0, "vlay", [90, 0, 0, 0]], [0.1, "vlay", [87, 0, 0, 90]], [0.2, "vlay", [88, 0, 0, 200]], [0.29, "vlay", [95, 0, 0, 290]], [0.37, "vlay", [108, 0, 0, 350]], [0.45, "tuck", [138, 0, 0, 360]], [0.55, "tuck", [182, 0, 0, 360]], [0.64, "tuck", [220, 0, 0, 360]], [0.73, "unfold", [270, 0, 0, 360]], [0.82, "open", [316, 0, 0, 360]], [0.91, "wings", [348, 0, 0, 360]], [1.0, "wings", [366, 0, 0, 360]]],
	# from his back up to his feet
	"backup": [[0.0, "jl_onback2", [-88, 0, 0]], [0.3, "jl_floor", [-14, 0, 0]], [0.62, "low", [16, 0, 0]], [1.0, "push", [4, 0, 0]]],
	"vortex": [[0.0, "-jl_soar", [10, 0, 0, 0]], [0.06, "vlay", [26, 0, 0, 40]], [0.12, "vlay", [64, 0, 0, 115]], [0.2, "vlay", [88, 0, 0, 200]], [0.29, "vlay", [95, 0, 0, 290]], [0.37, "vlay", [108, 0, 0, 350]], [0.45, "tuck", [138, 0, 0, 360]], [0.55, "tuck", [182, 0, 0, 360]], [0.64, "tuck", [220, 0, 0, 360]], [0.73, "unfold", [270, 0, 0, 360]], [0.82, "open", [316, 0, 0, 360]], [0.91, "wings", [348, 0, 0, 360]], [1.0, "wings", [366, 0, 0, 360]]],
	# 396.5 - 399.1: both hands on the wall, the knees through, upright over it; the head goes back, knees held, over backwards.
	"gainer": [[0.0, "push", [6, 0, 0]], [0.06, "shot", [26, 0, 0]], [0.11, "press2", [36, 0, 0]], [0.18, "kgup", [16, 0, 0]], [0.24, "kgup", [-2, 0, 0]], [0.32, "kgrab", [-26, 0, 0]], [0.42, "kgrab", [-84, 0, 0]], [0.51, "kgrab", [-130, 0, 0]], [0.6, "kgrab", [-184, 0, 0]], [0.68, "tuck", [-240, 0, 0]], [0.76, "unfold", [-288, 0, 0]], [0.85, "open", [-324, 0, 0]], [0.93, "reach", [-347, 0, 0]], [1.0, "land", [-360, 0, 0]]],
	# 400.1 - 401.7: legs first over it, both hands push behind him, then small and once over forwards, arms wide.
	"dashbomb": [[0.0, "push", [4, 0, 0]], [0.08, "dstep", [-6, 0, 0]], [0.17, "dstep", [-16, 0, 0]], [0.26, "dsit", [-20, 0, 0]], [0.36, "dsit", [-14, 0, 0]], [0.43, "kgup", [10, 0, 0]], [0.5, "tuck", [70, 0, 0]], [0.58, "tuck", [140, 0, 0]], [0.67, "tuck", [212, 0, 0]], [0.76, "unfold", [284, 0, 0]], [0.84, "wings", [330, 0, 0]], [0.93, "wings", [352, 0, 0]], [1.0, "land", [360, 0, 0]]],
	# 405.3 - 406.45: over the top on his shoulders and back, feet under him on the edge, and small once more forwards.
	"rollbomb": [[0.0, "push", [6, 0, 0]], [0.08, "super", [58, 0, 0]], [0.15, "dvhand", [122, 0, 0]], [0.23, "ball", [196, 6, 8]], [0.32, "ball", [272, 6, 10]], [0.41, "low", [350, 0, 0]], [0.48, "load", [372, 0, 0]], [0.56, "tuck", [434, 0, 0]], [0.65, "tuck", [520, 0, 0]], [0.74, "tuck", [606, 0, 0]], [0.83, "unfold", [662, 0, 0]], [0.92, "reach", [702, 0, 0]], [1.0, "land", [720, 0, 0]]],
	# 407.9 - 410.9: his back to the pole, thrown backwards at it, the legs whip over, head down hugging it, sliding; round and down.
	"koala": [[0.0, "push", [2, 0, 0]], [0.08, "load", [2, 90, 0]], [0.15, "kback", [-4, 180, 0]], [0.23, "karch", [-42, 180, 0]], [0.31, "karch", [-92, 180, 0]], [0.38, "kwhip", [-142, 180, 0]], [0.45, "koala", [-180, 180, 0]], [0.6, "koala", [-184, 184, 0]], [0.76, "koala", [-180, 178, 0]], [0.84, "kswing", [-180, 180, 56]], [0.92, "kswing", [-180, 180, 132]], [1.0, "land", [-180, 180, 180]]],
}

static var _lib: AnimationLibrary


static func give(rig: D4Rig) -> void:
	if _lib == null:
		_lib = AnimationLibrary.new()
		D19Moves.loose = 1.9
		for k: String in POSES:
			D19Moves.extra["ten_" + k] = POSES[k]
		for k: String in CLIPS:
			var keys := (CLIPS[k] as Array).map(func(e: Array) -> Array:
				var bare := str(e[1]).trim_prefix("-")
				return [e[0], ("-" if str(e[1]).begins_with("-") else "") + ("ten_" if POSES.has(bare) else "") + bare, e[2]])
			_lib.add_animation(k, D19Moves._clip(rig, keys, false))
		D19Moves.loose = 1.0
	if not rig.anim.has_animation_library("ten"):
		rig.anim.add_animation_library("ten", _lib)


## Where his hands are, seen from the point he stands on, at the part u (0 .. 1) of a clip.
static func hands(rig: D4Rig, clip: String, u: float) -> Vector3:
	var a := rig.anim.get_animation(clip)
	var sk := rig.skeleton
	rig.anim.play(clip, 0.0, 0.0)
	rig.anim.seek(u * a.length, true)
	var mid := Vector3.ZERO
	for side: String in ["Left", "Right"]:
		var b := sk.get_bone_global_pose(sk.find_bone(D4Rig.B + side + "Hand"))
		var f := sk.get_bone_global_pose(sk.find_bone(D4Rig.B + side + "ForeArm"))
		mid += (b.origin + (b.origin - f.origin).normalized() * 0.07) * 0.5  # the palm
	return (rig.get_parent() as Node3D).to_local(sk.global_transform * mid)
