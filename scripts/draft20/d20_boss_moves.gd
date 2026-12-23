class_name D20BossMoves
extends RefCounted
## Draft 20 step 6: the mini boss's own moves (library "boss") and the paired moves of the quick
## time event (library "qte"), made key by key as in D20Moves.give_armed.
##   D20BossMoves.give(rig); rig.play("boss/leap")
## Arms are [left, right], + = outward; a key is [second, pose, [forward lean, turn to his left, roll]].

const LOW_L := {"thigh": [Vector3(0.2, -0.5, 0.95), Vector3(0.24, -0.75, -0.72)], "shin": [Vector3(0, -1, 0.02), Vector3(0.08, -0.55, -0.78)]}
const STAND := {"thigh": [Vector3(0.24, -1, 0.42), Vector3(0.3, -1, -0.2)], "shin": [Vector3(0.02, -1, -0.2), Vector3(0.05, -1, -0.48)]}

const POSES := {
	# --- the duel ---
	"guard": [{"spine": Vector3(0, 1, 0.12), "chest": Vector3(0, 1, 0.18), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.6, -0.7, 0.55), Vector3(0.6, -0.8, 0.25)], "fore": [Vector3(-0.35, 0.45, 0.9), Vector3(-0.2, 0.6, 0.8)]}, STAND],
	"breath": [{"spine": Vector3(0, 1, 0.42), "chest": Vector3(0, 1, 0.55), "neck": Vector3(0, 0.95, 0.4), "arm": [Vector3(0.4, -0.95, 0.35), Vector3(0.45, -1, 0.15)], "fore": [Vector3(-0.1, -0.35, 1), Vector3(-0.05, -0.6, 0.8)]}, STAND],
	"open": [{"spine": Vector3(0, 1, -0.12), "chest": Vector3(0, 1, -0.24), "neck": Vector3(0, 1, 0.22), "arm": [Vector3(1, 0.3, -0.35), Vector3(1, 0.3, -0.35)], "fore": [Vector3(0.35, 0.9, -0.1), Vector3(0.35, 0.9, -0.1)]}, STAND],
	"crossed": [{"spine": Vector3(0, 1, 0.45), "chest": Vector3(0, 1, 0.55), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(-0.15, -0.45, 1), Vector3(-0.15, -0.35, 1)], "fore": [Vector3(-0.8, -0.25, 0.6), Vector3(-0.8, -0.15, 0.6)]}, LOW_L],
	"high": [{"spine": Vector3(0, 1, -0.16), "chest": Vector3(0, 1, -0.26), "neck": Vector3(0, 1, 0.26), "arm": [Vector3(0.45, 1, 0.0), Vector3(0.45, 1, 0.0)], "fore": [Vector3(-0.1, 0.6, -0.75), Vector3(-0.1, 0.6, -0.75)]}, STAND],
	"leap": [{"hip": 1.5, "spine": Vector3(0, 1, -0.12), "chest": Vector3(0, 1, -0.24), "neck": Vector3(0, 1, 0.4), "arm": [Vector3(0.45, 1, 0.0), Vector3(0.45, 1, 0.0)], "fore": [Vector3(-0.1, 0.5, -0.85), Vector3(-0.1, 0.5, -0.85)],
			"thigh": [Vector3(0.2, -0.25, 1), Vector3(0.25, -0.8, 0.4)], "shin": [Vector3(0, -0.9, -0.5), Vector3(0, -0.35, -1)]}, {}],
	"smash": [{"spine": Vector3(0, 1, 0.65), "chest": Vector3(0, 1, 0.85), "neck": Vector3(0, 1, 0.25), "arm": [Vector3(0.2, -0.45, 1), Vector3(0.2, -0.45, 1)], "fore": [Vector3(-0.05, -0.55, 1), Vector3(-0.05, -0.55, 1)]}, LOW_L],
	"tee": [{"spine": Vector3(0, 1, 0.1), "chest": Vector3(0, 1, 0.14), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(1, 0.05, 0.25), Vector3(1, 0.05, 0.25)], "fore": [Vector3(1, 0.05, 0.35), Vector3(1, 0.05, 0.35)]}, STAND],
	"squat": [{"spine": Vector3(0, 1, 0.5), "chest": Vector3(0, 1, 0.6), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.8, -0.5, -0.5), Vector3(0.8, -0.5, -0.5)], "fore": [Vector3(0.5, -0.2, -0.6), Vector3(0.5, -0.2, -0.6)],
			"thigh": [Vector3(0.4, -0.5, 0.8), Vector3(0.4, -0.6, 0.55)], "shin": [Vector3(0, -0.8, -0.55), Vector3(0, -0.7, -0.75)]}, {}],
	"left_up": [{"spine": Vector3(0, 1, -0.08), "chest": Vector3(0, 1, -0.15), "neck": Vector3(0, 1, 0.15), "arm": [Vector3(1, 0.15, -0.35), Vector3(0.4, -0.6, 0.7)], "fore": [Vector3(0.5, 0.6, -0.3), Vector3(-0.3, 0.5, 0.8)]}, STAND],
	"left_over": [{"spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.36), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(-0.25, -0.05, 1), Vector3(0.7, -0.6, -0.2)], "fore": [Vector3(-0.8, 0.0, 0.6), Vector3(0.1, 0, 0.8)]}, LOW_L],
	"right_up": [{"spine": Vector3(0, 1, -0.08), "chest": Vector3(0, 1, -0.15), "neck": Vector3(0, 1, 0.15), "arm": [Vector3(0.4, -0.5, 0.8), Vector3(0.95, 0.2, -0.5)], "fore": [Vector3(-0.3, 0.5, 0.8), Vector3(0.35, 0.6, -0.35)]}, STAND],
	"right_over": [{"spine": Vector3(0, 1, 0.32), "chest": Vector3(0, 1, 0.4), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.7, -0.6, -0.3), Vector3(-0.2, 0.0, 1)], "fore": [Vector3(0.1, 0, 0.8), Vector3(-0.75, 0.05, 0.65)]}, LOW_L],
	# --- he turns a blow round; the shock punch (D20BossCounter, D20Quake) ---
	"stop_arm": [{"spine": Vector3(0, 1, 0.14), "chest": Vector3(0, 1, 0.16), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.05, 0.12, 1), Vector3(0.6, -0.55, -0.5)], "fore": [Vector3(-0.1, 0.45, 1), Vector3(-0.1, 0.5, 0.9)]}, STAND],
	"wrench": [{"spine": Vector3(0.1, 1, 0.3), "chest": Vector3(0.12, 1, 0.36), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.6, -0.35, 0.8), Vector3(0.8, -0.25, -0.85)], "fore": [Vector3(0.4, -0.25, 1), Vector3(-0.1, 0.55, 0.75)]}, LOW_L],
	"drive": [{"spine": Vector3(0, 1, 0.42), "chest": Vector3(0, 1, 0.52), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.6, -0.7, -0.45), Vector3(-0.02, 0.06, 1)], "fore": [Vector3(-0.1, 0.35, 0.9), Vector3(-0.02, 0.05, 1)]}, LOW_L],
	"face": [{"spine": Vector3(0, 1, 0.24), "chest": Vector3(0, 1, 0.3), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.6, -0.7, -0.45), Vector3(-0.05, 0.3, 1)], "fore": [Vector3(-0.1, 0.35, 0.9), Vector3(-0.05, 0.26, 1)]}, STAND],
	"reach": [{"spine": Vector3(0, 1, 0.28), "chest": Vector3(0, 1, 0.34), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.5, -0.75, 0.3), Vector3(0.05, 0.08, 1)], "fore": [Vector3(-0.2, 0.4, 0.9), Vector3(0.0, 0.12, 1)]}, LOW_L],
	"pulled": [{"spine": Vector3(-0.15, 1, 0.4), "chest": Vector3(-0.25, 1, 0.5), "neck": Vector3(0, 0.85, 0.5), "arm": [Vector3(0.9, -0.35, 0.1), Vector3(0.15, -0.35, 1)], "fore": [Vector3(0.5, 0.0, 0.7), Vector3(0.3, -0.35, 1)]}, LOW_L],
	# --- the quick time event ---
	"bend": [{"spine": Vector3(0, 0.62, -0.8), "chest": Vector3(0, 0.12, -1), "neck": Vector3(0, 0.25, -1), "arm": [Vector3(0.95, -0.55, -0.35), Vector3(0.95, -0.4, -0.5)], "fore": [Vector3(0.6, -0.8, -0.2), Vector3(0.7, -0.6, -0.4)],
			"thigh": [Vector3(0.24, -0.62, 0.8), Vector3(0.3, -0.7, 0.62)], "shin": [Vector3(0.0, -0.8, -0.62), Vector3(0.02, -0.7, -0.75)]}, {}],
	"take": [{"spine": Vector3(0, 1, 0.22), "chest": Vector3(0, 1, 0.3), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.12, 0.05, 1), Vector3(0.12, 0.05, 1)], "fore": [Vector3(-0.2, 0.28, 1), Vector3(-0.2, 0.28, 1)]}, STAND],
	"cocked": [{"spine": Vector3(0, 1, 0.05), "chest": Vector3(0, 1, 0.08), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.1, 0.0, 1), Vector3(0.75, -0.25, -0.85)], "fore": [Vector3(-0.15, 0.25, 1), Vector3(-0.1, 0.55, 0.75)]}, STAND],
	"hit": [{"spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.4), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.15, -0.05, 1), Vector3(-0.02, 0.05, 1)], "fore": [Vector3(-0.25, 0.3, 0.9), Vector3(-0.08, 0.15, 1)]}, LOW_L],
	"caught": [{"spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.42), "neck": Vector3(0, 0.9, 0.5), "arm": [Vector3(0.5, -0.9, 0.35), Vector3(0.5, -0.9, 0.35)], "fore": [Vector3(0.1, -0.35, 0.9), Vector3(0.1, -0.35, 0.9)]}, STAND],
	"snapped": [{"spine": Vector3(0.1, 1, 0.0), "chest": Vector3(0.2, 1, -0.05), "neck": Vector3(0.5, 0.8, -0.5), "arm": [Vector3(0.7, -0.8, 0.2), Vector3(0.7, -0.8, 0.1)], "fore": [Vector3(0.3, -0.5, 0.7), Vector3(0.3, -0.5, 0.7)]}, STAND],
	"snapped2": [{"spine": Vector3(-0.1, 1, 0.05), "chest": Vector3(-0.2, 1, 0.0), "neck": Vector3(-0.5, 0.8, -0.35), "arm": [Vector3(0.7, -0.8, 0.2), Vector3(0.7, -0.8, 0.1)], "fore": [Vector3(0.3, -0.5, 0.7), Vector3(0.3, -0.5, 0.7)]}, STAND],
	"pull1": [{"spine": Vector3(0, 1, 0.38), "chest": Vector3(0, 1, 0.45), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.45, -0.8, 0.5), Vector3(0.18, -0.35, -1)], "fore": [Vector3(-0.1, 0.1, 1), Vector3(-0.1, 0.1, -1)],
			"thigh": [Vector3(0.12, -0.75, 0.65), Vector3(0.14, -0.9, -0.45)], "shin": [Vector3(0, -1, -0.05), Vector3(0.02, -0.75, -0.7)]}, {}],
	"pull2": [{"spine": Vector3(0, 1, 0.38), "chest": Vector3(0, 1, 0.45), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.45, -0.95, -0.2), Vector3(0.18, -0.35, -1)], "fore": [Vector3(-0.05, -0.4, 0.8), Vector3(-0.1, 0.1, -1)],
			"thigh": [Vector3(0.12, -0.9, -0.45), Vector3(0.14, -0.75, 0.65)], "shin": [Vector3(0.02, -0.75, -0.7), Vector3(0, -1, -0.05)]}, {}],
	"drag1": [{"spine": Vector3(0, 0.75, 0.8), "chest": Vector3(0, 0.45, 1), "neck": Vector3(0, 0.25, 1), "arm": [Vector3(0.15, -0.15, 1), Vector3(0.35, -0.4, 0.8)], "fore": [Vector3(-0.2, 0.35, 1), Vector3(-0.25, 0.25, 0.9)],
			"thigh": [Vector3(0.18, -0.6, 0.75), Vector3(0.2, -0.95, -0.25)], "shin": [Vector3(0, -0.9, -0.45), Vector3(0.05, -0.6, -0.85)]}, {}],
	"drag2": [{"spine": Vector3(0.05, 0.75, 0.8), "chest": Vector3(0.05, 0.45, 1), "neck": Vector3(0.1, 0.2, 1), "arm": [Vector3(0.15, -0.15, 1), Vector3(0.35, -0.4, 0.8)], "fore": [Vector3(-0.2, 0.35, 1), Vector3(-0.25, 0.25, 0.9)],
			"thigh": [Vector3(0.2, -0.95, -0.25), Vector3(0.18, -0.6, 0.75)], "shin": [Vector3(0.05, -0.6, -0.85), Vector3(0, -0.9, -0.45)]}, {}],
	"collar": [{"spine": Vector3(0, 1, 0.24), "chest": Vector3(0, 1, 0.3), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.1, -0.3, 1), Vector3(0.1, -0.3, 1)], "fore": [Vector3(-0.2, 0.12, 1), Vector3(-0.2, 0.12, 1)]}, LOW_L],
	"collar2": [{"spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.38), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.1, -0.34, 1), Vector3(0.1, -0.34, 1)], "fore": [Vector3(-0.2, 0.16, 1), Vector3(-0.2, 0.16, 1)]}, LOW_L],
	"given": [{"spine": Vector3(0, 1, -0.3), "chest": Vector3(0, 1, -0.4), "neck": Vector3(0.1, 0.95, -0.35), "arm": [Vector3(0.45, -0.75, 0.6), Vector3(0.6, -1, 0.05)], "fore": [Vector3(-0.4, 0.3, 0.9), Vector3(0.1, -0.8, 0.35)],
			"thigh": [Vector3(0.24, -0.8, 0.6), Vector3(0.26, -0.85, 0.45)], "shin": [Vector3(0.0, -0.95, -0.4), Vector3(0.02, -0.9, -0.55)]}, {}],
	"belt": [{"spine": Vector3(0, 1, -0.2), "chest": Vector3(0, 1, -0.28), "neck": Vector3(-0.1, 1, 0.1), "arm": [Vector3(0.45, -0.75, 0.6), Vector3(0.55, -0.85, -0.55)], "fore": [Vector3(-0.4, 0.3, 0.9), Vector3(-0.4, -0.75, 0.1)],
			"thigh": [Vector3(0.24, -0.8, 0.6), Vector3(0.26, -0.85, 0.45)], "shin": [Vector3(0.0, -0.95, -0.4), Vector3(0.02, -0.9, -0.55)]}, {}],
	"stab": [{"spine": Vector3(0, 1, -0.16), "chest": Vector3(-0.05, 1, -0.2), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.45, -0.7, 0.65), Vector3(0.8, 0.75, 0.15)], "fore": [Vector3(-0.4, 0.35, 0.9), Vector3(0.05, 1, 0.3)],
			"thigh": [Vector3(0.24, -0.8, 0.6), Vector3(0.26, -0.85, 0.45)], "shin": [Vector3(0.0, -0.95, -0.4), Vector3(0.02, -0.9, -0.55)]}, {}],
	"catch": [{"spine": Vector3(0, 1, 0.18), "chest": Vector3(0, 1, 0.22), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.12, 0.2, 1), Vector3(0.15, 0.5, 1)], "fore": [Vector3(-0.1, -0.05, 1), Vector3(-0.1, 0.55, 1)]}, LOW_L],
	"heave1": [{"spine": Vector3(0, 1, 0.45), "chest": Vector3(0, 1, 0.55), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.2, -0.75, 0.75), Vector3(0.2, -0.75, 0.75)], "fore": [Vector3(-0.1, -0.35, 1), Vector3(-0.1, -0.35, 1)],
			"thigh": [Vector3(0.3, -0.55, 0.8), Vector3(0.3, -0.7, 0.4)], "shin": [Vector3(0, -0.85, -0.5), Vector3(0.02, -0.75, -0.7)]}, {}],
	"heave2": [{"spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.38), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.15, 0.35, 1), Vector3(0.15, 0.35, 1)], "fore": [Vector3(0.0, 0.45, 1), Vector3(0.0, 0.45, 1)]}, LOW_L],
	"look": [{"spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.42), "neck": Vector3(0, 0.85, 0.75), "arm": [Vector3(0.35, -0.95, 0.35), Vector3(0.35, -0.95, 0.35)], "fore": [Vector3(0.0, -0.6, 0.8), Vector3(0.0, -0.6, 0.8)]}, STAND],
	"flown": [{"hip": 0.95, "spine": Vector3(0, 1, -0.3), "chest": Vector3(0, 0.9, -0.45), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(1, 0.5, 0.2), Vector3(0.9, 0.7, 0.1)], "fore": [Vector3(0.6, 0.9, 0.3), Vector3(0.5, 0.7, 0.6)],
			"thigh": [Vector3(0.25, -0.45, 0.9), Vector3(0.3, -0.8, 0.3)], "shin": [Vector3(0, -0.8, 0.1), Vector3(0, -0.7, -0.7)]}, {}],
	"flown2": [{"hip": 0.95, "spine": Vector3(0, 1, -0.25), "chest": Vector3(0, 0.9, -0.35), "neck": Vector3(0, 1, 0.35), "arm": [Vector3(0.9, 0.8, -0.2), Vector3(1, 0.3, 0.4)], "fore": [Vector3(0.3, 0.8, 0.5), Vector3(0.6, 0.9, 0.0)],
			"thigh": [Vector3(0.3, -0.8, 0.3), Vector3(0.25, -0.45, 0.9)], "shin": [Vector3(0, -0.7, -0.7), Vector3(0, -0.8, 0.1)]}, {}],
	"lies": [{"hip": 0.18, "spine": Vector3(0, 1, 0.02), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0.35, 1, 0.05), "arm": [Vector3(1, 0.1, 0.0), Vector3(1, 0.5, 0.0)], "fore": [Vector3(0.9, 0.4, 0.15), Vector3(0.4, 1, 0.1)],
			"thigh": [Vector3(0.3, -1, 0.05), Vector3(0.35, -0.9, 0.3)], "shin": [Vector3(0.05, -1, -0.02), Vector3(0, -0.9, -0.35)]}, {}],
}

const CLIPS := {
	"boss": {
		"idle": [[0.0, "guard", [0, 0, 0]], [0.7, "guard", [4, 5, 0]], [1.4, "guard", [0, 0, 0]]],
		"tired": [[0.0, "breath", [0, 0, 0]], [0.55, "breath", [9, 3, 0]], [1.1, "breath", [0, 0, 0]]],
		"draw": [[0.0, "guard", [0, 0, 0]], [0.35, "crossed", [0, 0, 0]], [0.75, "open", [-4, 0, 0]], [1.5, "open", [-6, 0, 0]], [2.0, "guard", [0, 0, 0]]],
		# red: both blades from above, out of the air
		"leap": [[0.0, "guard", [0, 0, 0]], [0.3, "squat", [0, 0, 0]], [0.62, "squat", [6, 0, 0]], [0.84, "leap", [-8, 0, 0]], [1.0, "smash", [8, 0, 0]], [1.35, "smash", [10, 0, 0]], [1.9, "guard", [0, 0, 0]]],
		# red: round and round, both arms out
		"whirl": [[0.0, "guard", [0, 0, 0]], [0.3, "crossed", [0, -60, 0]], [0.55, "crossed", [0, -75, 0]], [0.75, "tee", [4, 90, 0]], [0.95, "tee", [6, 330, 0]], [1.1, "tee", [6, 500, 0]], [1.3, "tee", [4, 700, 0]], [1.8, "guard", [0, 720, 0]]],
		# counterable: the arms wide, then together
		"cross": [[0.0, "guard", [0, 0, 0]], [0.34, "open", [-4, 0, 0]], [0.55, "open", [-6, 0, 0]], [0.7, "crossed", [6, 0, 0]], [0.9, "crossed", [8, 0, 0]], [1.3, "guard", [0, 0, 0]]],
		"right": [[0.0, "guard", [0, 0, 0]], [0.26, "right_up", [0, -30, 0]], [0.36, "right_up", [0, -34, 0]], [0.46, "right_over", [0, 16, 0]], [0.6, "right_over", [0, 34, 0]], [0.95, "guard", [0, 0, 0]]],
		"left": [[0.0, "guard", [0, 0, 0]], [0.26, "left_up", [0, 30, 0]], [0.36, "left_up", [0, 34, 0]], [0.46, "left_over", [0, -16, 0]], [0.6, "left_over", [0, -34, 0]], [0.95, "guard", [0, 0, 0]]],
		# red, bare hands: everything behind the right fist
		"haymaker": [[0.0, "guard", [0, 0, 0]], [0.35, "right_up", [4, -48, 0]], [0.8, "right_up", [6, -62, 0]], [1.0, "right_over", [8, 26, 0]], [1.3, "right_over", [10, 60, 0]], [1.8, "guard", [0, 0, 0]]],
		# he catches Player 1's arm, wrenches the weapon away and strikes (D20BossCounter)
		"turn": [[0.0, "guard", [0, 0, 0]], [0.06, "stop_arm", [0, 0, 0]], [0.34, "stop_arm", [3, 0, 0]], [0.5, "wrench", [6, -26, 0]], [0.66, "wrench", [6, -44, 0]], [0.86, "face", [6, 22, 0]], [1.05, "face", [8, 30, 0]], [1.45, "guard", [0, 0, 0]]],
		"turned": [[0.0, "reach", [0, 0, 0]], [0.34, "reach", [4, 0, 0]], [0.5, "pulled", [6, 14, -6]], [0.8, "pulled", [4, 18, -6]], [0.86, "snapped", [-12, 0, 0]], [1.02, "snapped", [-22, -12, 0]], [1.25, "breath", [2, 0, 0]], [1.5, "guard", [0, 0, 0]]],
		# red, two of them: all his weight behind the fist, first the right, then the left
		"quake": [[0.0, "guard", [0, 0, 0]], [0.32, "cocked", [6, -46, 0]], [0.82, "cocked", [12, -62, 0]], [1.0, "drive", [12, 24, 0]], [1.28, "drive", [14, 34, 0]], [1.7, "guard", [0, 0, 0]]],
		"quake2": [[0.0, "drive", [14, 34, 0]], [0.3, "-cocked", [6, 46, 0]], [0.62, "-cocked", [12, 62, 0]], [0.8, "-drive", [12, -24, 0]], [1.1, "-drive", [14, -34, 0]], [1.55, "guard", [0, 0, 0]]],
		# Player 1, thrown through the air by it
		"blown": [[0.0, "snapped", [-10, 0, 0]], [0.12, "flown", [-32, 0, 0]], [0.34, "flown2", [-62, 0, 0]], [0.55, "flown", [-82, 0, 0]], [0.66, "lies", [-90, 0, 0]], [1.2, "lies", [-90, 0, 0]]],
		"lying": [[0.0, "lies", [-90, 0, 0]], [0.5, "lies", [-90, 0, 0]]],
	},
	"qte": {
		"swing": [[0.0, "guard", [0, 0, 0]], [0.32, "right_up", [2, -44, 0]], [0.6, "right_up", [4, -52, 0]], [0.78, "right_over", [4, 12, 0]], [0.95, "right_over", [6, 58, 0]], [1.5, "breath", [0, 20, 0]]],
		"back": [[0.0, "breath", [0, 20, 0]], [0.32, "left_up", [2, 44, 0]], [0.6, "left_up", [4, 52, 0]], [0.78, "left_over", [4, -12, 0]], [0.95, "left_over", [6, -50, 0]], [1.5, "breath", [0, 0, 0]]],
		"bend": [[0.0, "guard", [0, 0, 0]], [0.2, "bend", [0, 0, 0]], [0.55, "bend", [-6, 0, 0]], [0.95, "guard", [0, 0, 0]]],
		"beat": [[0.0, "guard", [0, 0, 0]], [0.2, "take", [0, 0, 0]], [0.45, "take", [6, 0, 0]], [0.62, "cocked", [0, -22, 0]], [0.72, "hit", [4, 18, 0]], [0.84, "cocked", [0, -22, 0]], [0.94, "hit", [4, 18, 0]], [1.06, "cocked", [0, -22, 0]], [1.16, "hit", [4, 18, 0]],
				[1.28, "cocked", [0, -22, 0]], [1.38, "hit", [4, 18, 0]], [1.72, "cocked", [-4, -40, 0]], [1.86, "hit", [8, 26, 0]], [2.2, "hit", [8, 30, 0]], [2.6, "take", [0, 0, 0]]],
		"beaten": [[0.0, "breath", [0, 0, 0]], [0.2, "caught", [0, 0, 0]], [0.45, "caught", [8, 0, 0]], [0.7, "caught", [6, 0, 0]], [0.76, "snapped", [-10, 0, 0]], [0.9, "caught", [0, 0, 0]], [0.98, "snapped2", [-10, 0, 0]], [1.12, "caught", [0, 0, 0]], [1.2, "snapped", [-12, 0, 0]],
				[1.34, "caught", [0, 0, 0]], [1.42, "snapped2", [-12, 0, 0]], [1.7, "caught", [4, 0, 0]], [1.92, "snapped", [-22, 14, 0]], [2.3, "caught", [4, 6, 0]], [2.6, "breath", [0, 0, 0]]],
		"drag": [[0.0, "pull1", [0, 0, 0]], [0.36, "pull2", [2, 0, 0]], [0.72, "pull1", [0, 0, 0]]],
		"dragged": [[0.0, "drag1", [0, 0, 0]], [0.36, "drag2", [4, 6, 2]], [0.72, "drag1", [0, 0, 0]]],
		"hold": [[0.0, "collar", [0, 0, 0]], [0.6, "collar2", [2, 0, 0]], [1.2, "collar", [0, 0, 0]]],
		"held": [[0.0, "given", [0, 0, 0]], [0.6, "given", [-4, 2, 0]], [1.2, "given", [0, 0, 0]]],
		"knife": [[0.0, "given", [0, 0, 0]], [0.3, "belt", [0, 8, 0]], [0.6, "belt", [0, 10, 0]], [0.95, "stab", [0, -4, 0]], [1.12, "stab", [4, -2, 0]], [1.4, "stab", [2, -4, 0]], [2.6, "stab", [0, -8, 0]]],
		"catch": [[0.0, "guard", [0, 0, 0]], [0.16, "catch", [0, 0, 0]], [0.6, "catch", [4, 0, 0]], [1.6, "catch", [2, 4, 0]]],
		"heave": [[0.0, "collar", [0, 0, 0]], [0.34, "heave1", [6, 0, 0]], [0.5, "heave1", [8, 0, 0]], [0.74, "heave2", [6, 0, 0]], [0.95, "heave2", [10, 0, 0]], [1.6, "look", [4, 0, 0]], [2.6, "look", [6, 0, 0]]],
		"look": [[0.0, "look", [4, 0, 0]], [0.8, "look", [7, 0, 0]], [1.6, "look", [4, 0, 0]]],
		"thrown": [[0.0, "flown", [0, 0, 0]], [0.18, "flown2", [0, 0, 0]], [0.36, "flown", [0, 0, 0]]],
		"lies": [[0.0, "lies", [-90, 0, 0]], [0.5, "lies", [-90, 0, 0]]],
	},
}
## The second at which a blow lands.
const HITS := {"leap": 1.0, "whirl": 1.0, "cross": 0.7, "right": 0.46, "left": 0.46, "haymaker": 1.0, "quake": 1.0, "quake2": 0.8, "swing": 0.78, "back": 0.78}
const LOOPS := ["idle", "tired", "drag", "dragged", "hold", "held", "look", "thrown"]
## The blows of "qte/beat".
const BEATS := [0.72, 0.94, 1.16, 1.38, 1.86]

static var _libs := {}


static func give(rig: D4Rig) -> void:
	D20Moves.give_armed(rig)
	for lib: String in CLIPS:
		if not _libs.has(lib):
			for p: String in POSES:
				var pose := (POSES[p][0] as Dictionary).duplicate()
				pose.merge(POSES[p][1])
				D19Moves.extra["bo_" + p] = pose
			var out := AnimationLibrary.new()
			for k: String in CLIPS[lib]:
				var clip := D19Moves._clip(rig, (CLIPS[lib][k] as Array).map(func(e: Array) -> Array: return [e[0], ("-bo_" + str(e[1]).substr(1)) if str(e[1]).begins_with("-") else "bo_" + str(e[1]), e[2]]), k in LOOPS)
				if HITS.has(k):
					clip.set_meta("hit_time", HITS[k])
				out.add_animation(k, clip)
			_libs[lib] = out
		D4Animations.more[lib] = _libs[lib]
		if not rig.anim.has_animation_library(lib):
			rig.anim.add_animation_library(lib, _libs[lib])
