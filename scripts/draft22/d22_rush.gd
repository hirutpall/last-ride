class_name D22Rush
extends Node
## Draft 22: the gun taunt. In a shoot-out TAUNT (E as in the other fights, or the button): he steps out of
## his cover or to the side and calls them; for a moment everything is slow. As in the normal taunt every
## press of SHOOT now registers a counter on the next of up to four men (his "!" turns green). Then he goes
## to them, bent low and fast, one after the other, and kills each from close by with a shot in the head:
##   "hip"    the left hand holds him by the collar at arm's length, two shots from the hip, then the head
##   "ward"   his gun hand caught and turned outwards, a shot at his throat, a step, the second in the head
##   "throw"  he takes him by both shoulders; a shot in the belly, the arm over his neck, down with him, the nape
##   "chin"   ducked under his gun, a shot from below, up with him, the second in the head
## Both bodies touch where they do in the video: KILLS leads hands, gun, head and feet of both (D22Reload).
## After the last one he is behind cover near him, else back where he was; there he reloads.
## Used by D22Pistol (`rush`), D22Shootout asks `on`. The moves: CLIPS here. Numbers: [d22_rush].

signal over(kills: int)

## Poses as in D22Moves (left, right; x outwards, y up, z ahead).
const LEGS := {
	"lunge": {"thigh": [Vector3(0.24, -0.12, 1), Vector3(0.2, -0.75, -0.5)], "shin": [Vector3(0.0, -1, -0.12), Vector3(0.0, -0.3, -1)]},
	"step": {"thigh": [Vector3(0.2, -0.8, 0.62), Vector3(0.25, -0.95, -0.3)], "shin": [Vector3(0.0, -1, -0.12), Vector3(0.02, -0.75, -0.7)]},
	"deep": {"thigh": [Vector3(0.28, -0.55, 0.8), Vector3(0.3, -0.85, -0.3)], "shin": [Vector3(0.0, -1, -0.25), Vector3(0.02, -0.5, -0.9)]},
	"soft": {"thigh": [Vector3(0.3, -0.9, 0.42), Vector3(0.34, -0.95, 0.02)], "shin": [Vector3(0.0, -1, -0.3), Vector3(0.0, -0.9, -0.5)]},
	"duck": {"thigh": [Vector3(0.34, -0.38, 0.9), Vector3(0.36, -0.7, 0.1)], "shin": [Vector3(0.0, -1, -0.3), Vector3(0.02, -0.35, -0.95)]},
	"kneel": {"thigh": [Vector3(0.25, -0.98, 0.12), Vector3(0.2, -0.98, 0.05)], "shin": [Vector3(0, -0.15, -1), Vector3(0.0, -0.12, -1)]},
	"weak": {"thigh": [Vector3(0.2, -0.6, 0.8), Vector3(0.24, -0.62, 0.75)], "shin": [Vector3(0.05, -0.8, 0.35), Vector3(0.05, -0.85, 0.15)]},
	"flat": {"hip": 0.17, "thigh": [Vector3(0.2, -1, 0.04), Vector3(0.3, -0.92, 0.3)], "shin": [Vector3(0.05, -1, -0.02), Vector3(0, -0.9, -0.35)]},
	"prone": {"hip": 0.17, "thigh": [Vector3(0.22, -1, 0.02), Vector3(0.3, -1, -0.04)], "shin": [Vector3(0.05, -1, 0.0), Vector3(0.1, -1, -0.02)]},
	"knee": {"thigh": [Vector3(0.24, -0.45, 0.85), Vector3(0.2, -1, 0.0)], "shin": [Vector3(0, -1, -0.12), Vector3(0.02, -0.2, -1)]},
}
const TOPS := {
	# (sweeps bullets up from the floor with the left hand, the gun held back)
	"scoop": {"spine": Vector3(0.08, 0.3, 1), "chest": Vector3(0.14, -0.15, 1), "neck": Vector3(0, 0.6, 0.9), "arm": [Vector3(0.1, -1, 0.35), Vector3(0.3, -0.6, -0.5)], "fore": [Vector3(0.0, -1, 0.4), Vector3(0.0, -0.7, 0.4)]},
	# Player 1: the gun close before his chest, both elbows bent; how he stands and goes in a gun fight.
	"close": {"spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.42), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.3, -0.8, 0.55), Vector3(0.38, -0.75, 0.5)], "fore": [Vector3(-0.62, 0.42, 0.9), Vector3(-0.42, 0.4, 1)]},
	# Without a shot: the left hand has let go and hangs or swings, the right one keeps the gun up, the elbow bent.
	"stand": {"spine": Vector3(0, 1, 0.12), "chest": Vector3(0, 1, 0.16), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.24, -1, 0.02), Vector3(0.3, -0.95, 0.1)], "fore": [Vector3(0.05, -1, 0.26), Vector3(-0.14, 0.62, 0.9)]},
	"walk_f": {"spine": Vector3(0, 1, 0.16), "chest": Vector3(0, 1, 0.22), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.14, -1, 0.34), Vector3(0.3, -0.95, 0.1)], "fore": [Vector3(-0.05, -0.85, 0.6), Vector3(-0.14, 0.62, 0.9)]},
	"walk_m": {"spine": Vector3(0, 1, 0.16), "chest": Vector3(0, 1, 0.22), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.17, -1, 0.02), Vector3(0.3, -0.95, 0.1)], "fore": [Vector3(0.0, -1, 0.28), Vector3(-0.14, 0.62, 0.9)]},
	"walk_b": {"spine": Vector3(0, 1, 0.16), "chest": Vector3(0, 1, 0.22), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.2, -1, -0.36), Vector3(0.3, -0.95, 0.1)], "fore": [Vector3(0.05, -1, 0.02), Vector3(-0.14, 0.62, 0.9)]},
	"run_f": {"spine": Vector3(0, 1, 0.45), "chest": Vector3(0, 1, 0.55), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.2, -0.85, 0.62), Vector3(0.36, -0.9, 0.2)], "fore": [Vector3(-0.3, 0.25, 1), Vector3(-0.2, 0.6, 0.9)]},
	"run_m": {"spine": Vector3(0, 1, 0.45), "chest": Vector3(0, 1, 0.55), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.26, -1, -0.1), Vector3(0.36, -0.9, 0.16)], "fore": [Vector3(-0.12, -0.3, 1), Vector3(-0.2, 0.6, 0.9)]},
	"run_b": {"spine": Vector3(0, 1, 0.45), "chest": Vector3(0, 1, 0.55), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.32, -0.75, -0.75), Vector3(0.36, -0.9, 0.12)], "fore": [Vector3(0.05, -0.75, 0.6), Vector3(-0.2, 0.6, 0.9)]},
	"low": {"spine": Vector3(0, 1, 0.62), "chest": Vector3(0, 1, 0.8), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.3, -0.75, 0.6), Vector3(0.36, -0.75, 0.55)], "fore": [Vector3(-0.6, 0.15, 1), Vector3(-0.42, 0.12, 1)]},
	"call": {"spine": Vector3(0, 1, -0.06), "chest": Vector3(0, 1, -0.14), "neck": Vector3(0, 1, -0.12), "arm": [Vector3(0.75, -0.45, 0.45), Vector3(0.8, -0.6, 0.15)], "fore": [Vector3(0.35, 0.35, 0.9), Vector3(0.55, -0.35, 0.75)]},
	"call2": {"spine": Vector3(0, 1, -0.04), "chest": Vector3(0, 1, -0.1), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.6, -0.5, 0.55), Vector3(0.8, -0.6, 0.15)], "fore": [Vector3(-0.1, 1, 0.35), Vector3(0.55, -0.35, 0.75)]},
	"hip": {"spine": Vector3(0, 1, 0.12), "chest": Vector3(0, 1, 0.1), "neck": Vector3(0, 1, 0.15), "arm": [Vector3(0.0, -0.05, 1), Vector3(0.25, -0.9, -0.45)], "fore": [Vector3(-0.1, 0.1, 1), Vector3(-0.1, -0.02, 1)]},
	"face": {"spine": Vector3(0, 1, 0.1), "chest": Vector3(0, 1, 0.08), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.12, -0.25, 1), Vector3(0.2, -0.45, 0.8)], "fore": [Vector3(-0.1, 0.0, 1), Vector3(-0.3, 0.42, 1)]},
	"push": {"spine": Vector3(0, 1, 0.25), "chest": Vector3(0, 1, 0.3), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.0, 0.0, 1), Vector3(0.3, -0.85, 0.2)], "fore": [Vector3(0.0, 0.08, 1), Vector3(-0.2, 0.2, 1)]},
	"ward": {"spine": Vector3(0, 1, 0.22), "chest": Vector3(0, 1, 0.25), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.55, -0.15, 0.85), Vector3(0.4, -0.85, 0.2)], "fore": [Vector3(0.35, 0.75, 0.5), Vector3(-0.35, 0.25, 1)]},
	"temple": {"spine": Vector3(0, 1, 0.12), "chest": Vector3(0, 1, 0.12), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.85, -0.1, 0.5), Vector3(0.05, 0.0, 1)], "fore": [Vector3(0.55, 0.3, 0.75), Vector3(-0.12, 0.14, 1)]},
	"seize": {"spine": Vector3(0, 1, 0.35), "chest": Vector3(0, 1, 0.42), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.1, 0.0, 1), Vector3(0.4, -0.85, 0.1)], "fore": [Vector3(-0.1, 0.15, 1), Vector3(-0.3, 0.2, 1)]},
	"haul": {"spine": Vector3(0.1, 1, 0.55), "chest": Vector3(0.15, 0.9, 0.75), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.75, -0.7, 0.2), Vector3(0.5, -0.8, 0.25)], "fore": [Vector3(0.35, -0.95, 0.25), Vector3(-0.2, 0.1, 1)]},
	"down": {"spine": Vector3(0, 1, 0.32), "chest": Vector3(0, 1, 0.42), "neck": Vector3(0, 0.9, 0.55), "arm": [Vector3(0.7, -0.75, -0.1), Vector3(0.0, -0.85, 0.7)], "fore": [Vector3(0.3, -0.75, 0.55), Vector3(-0.03, -0.9, 0.62)]},
	"dive": {"spine": Vector3(0, 1, 0.75), "chest": Vector3(0, 1, 0.95), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.25, -0.55, 0.85), Vector3(0.25, -0.55, 0.85)], "fore": [Vector3(-0.4, 0.25, 1), Vector3(-0.3, 0.3, 1)]},
	"chin": {"spine": Vector3(0, 1, 0.22), "chest": Vector3(0, 1, 0.24), "neck": Vector3(0, 1, -0.05), "arm": [Vector3(0.2, -0.5, 0.85), Vector3(0.15, -0.5, 0.85)], "fore": [Vector3(-0.35, 0.9, 0.55), Vector3(-0.25, 1, 0.45)]},
	"brace": {"spine": Vector3(0, 1, 0.14), "chest": Vector3(0, 1, 0.16), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.3, -0.6, 0.7), Vector3(0.3, -0.85, -0.5)], "fore": [Vector3(-0.2, 0.5, 0.9), Vector3(-0.1, 0.0, 1)]},
	# He throws the empty gun.
	"t_back": {"spine": Vector3(0, 1, -0.08), "chest": Vector3(-0.08, 1, -0.16), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.2, -0.1, 1), Vector3(0.75, 0.45, -0.55)], "fore": [Vector3(0.0, 0.15, 1), Vector3(0.1, 1, -0.35)]},
	"t_out": {"spine": Vector3(0, 1, 0.22), "chest": Vector3(0, 1, 0.3), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(0.5, -0.75, 0.1), Vector3(0.18, 0.5, 0.9)], "fore": [Vector3(-0.1, -0.2, 1), Vector3(-0.05, 0.3, 1)]},
	"t_end": {"spine": Vector3(0, 1, 0.38), "chest": Vector3(0, 1, 0.5), "neck": Vector3(0, 1, -0.05), "arm": [Vector3(0.5, -0.8, -0.35), Vector3(-0.15, -0.35, 0.95)], "fore": [Vector3(0.0, -0.5, 0.8), Vector3(-0.4, -0.45, 0.85)]},
	"over": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(-0.08, 1, -0.05), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.55, 0.85, 0.35), Vector3(0.35, -0.85, -0.3)], "fore": [Vector3(-0.1, 1, 0.35), Vector3(-0.1, -0.1, 1)]},
	# The guards.
	"v_aim": {"spine": Vector3(0, 1, 0.06), "chest": Vector3(0, 1, 0.08), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.35, -0.9, 0.25), Vector3(0.12, -0.05, 1)], "fore": [Vector3(-0.1, -0.3, 0.9), Vector3(-0.04, 0.05, 1)]},
	"v_clinch": {"spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.35), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.45, -0.2, 0.9), Vector3(0.45, -0.2, 0.9)], "fore": [Vector3(-0.2, 0.35, 0.9), Vector3(-0.2, 0.35, 0.9)]},
	"v_sway": {"spine": Vector3(0.05, 1, 0.12), "chest": Vector3(0.1, 1, 0.1), "neck": Vector3(-0.1, 1, -0.1), "arm": [Vector3(0.6, -0.75, 0.3), Vector3(0.65, -0.75, 0.1)], "fore": [Vector3(0.0, -0.3, 0.9), Vector3(0.2, -0.5, 0.7)]},
	"v_flail": {"spine": Vector3(-0.1, 1, -0.15), "chest": Vector3(-0.2, 1, -0.2), "neck": Vector3(-0.5, 0.9, -0.5), "arm": [Vector3(0.9, 0.55, 0.3), Vector3(0.9, -0.3, -0.2)], "fore": [Vector3(0.2, 1, 0.3), Vector3(0.5, -0.6, 0.4)]},
	"v_flail2": {"spine": Vector3(0.0, 1, 0.1), "chest": Vector3(0.0, 1, 0.15), "neck": Vector3(0.1, 0.95, 0.4), "arm": [Vector3(0.6, 0.1, 0.8), Vector3(0.7, -0.7, 0.1)], "fore": [Vector3(-0.8, 0.8, 0.1), Vector3(0.2, -0.6, 0.6)]},
	"v_arch": {"spine": Vector3(0, 1, -0.35), "chest": Vector3(0, 0.95, -0.55), "neck": Vector3(0, 0.7, -0.9), "arm": [Vector3(0.7, 0.75, 0.2), Vector3(0.75, 0.6, 0.1)], "fore": [Vector3(0.15, 1, 0.15), Vector3(0.3, 1, 0.0)]},
	"v_land": {"spine": Vector3(0, 1, 0.1), "chest": Vector3(0, 1, 0.05), "neck": Vector3(0.1, 1, 0.35), "arm": [Vector3(1, 0.35, 0.25), Vector3(1, 0.5, 0.2)], "fore": [Vector3(0.6, 0.9, 0.35), Vector3(0.5, 1, 0.3)]},
	"asleep": {"spine": Vector3(0, 1, 0.02), "chest": Vector3(0, 1, 0), "neck": Vector3(0.35, 1, 0.05), "arm": [Vector3(1, -0.2, 0.0), Vector3(1, 0.4, 0.0)], "fore": [Vector3(0.8, 0.5, 0.15), Vector3(0.4, 1, 0.1)]},
	"v_face": {"spine": Vector3(0, 1, -0.02), "chest": Vector3(0, 1, -0.04), "neck": Vector3(0.45, 1, -0.05), "arm": [Vector3(1, 0.3, 0.1), Vector3(0.9, -0.5, 0.0)], "fore": [Vector3(0.1, 1, 0.15), Vector3(0.5, -0.9, 0.1)]},
	"v_stand": {"spine": Vector3(0, 1, 0.08), "chest": Vector3(0, 1, 0.1), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.3, -1, 0.2), Vector3(0.05, -0.2, 1)], "fore": [Vector3(0.0, -0.6, 0.8), Vector3(-0.05, 0.05, 1)]},
	"v_grab": {"spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.35), "neck": Vector3(0, 1, -0.3), "arm": [Vector3(0.7, -0.4, 0.5), Vector3(0.9, -0.3, 0.3)], "fore": [Vector3(0.0, 0.7, 0.7), Vector3(0.3, 0.3, 0.8)]},
	"v_belly": {"spine": Vector3(0, 1, 0.6), "chest": Vector3(0, 1, 0.75), "neck": Vector3(0, 1, 0.5), "arm": [Vector3(0.4, -0.8, 0.5), Vector3(0.5, -0.8, 0.4)], "fore": [Vector3(-0.8, -0.2, 0.5), Vector3(-0.8, -0.2, 0.5)]},
	"v_ward": {"spine": Vector3(0.1, 1, -0.02), "chest": Vector3(0.2, 1, 0.0), "neck": Vector3(0.2, 1, 0.1), "arm": [Vector3(0.5, -0.8, 0.1), Vector3(0.85, 0.05, 0.6)], "fore": [Vector3(0.2, -0.5, 0.8), Vector3(0.6, 0.6, 0.55)]},
	"v_back": {"spine": Vector3(0, 1, -0.25), "chest": Vector3(0, 1, -0.4), "neck": Vector3(0, 1, -1.0), "arm": [Vector3(0.8, -0.4, -0.1), Vector3(0.9, -0.3, -0.1)], "fore": [Vector3(0.4, 0.4, 0.5), Vector3(0.5, 0.3, 0.5)]},
	"v_bow": {"spine": Vector3(0, 0.55, 1), "chest": Vector3(0, 0.1, 1), "neck": Vector3(0, 0.2, 1), "arm": [Vector3(0.6, -0.7, 0.6), Vector3(0.6, -0.7, 0.6)], "fore": [Vector3(0.2, -0.6, 0.9), Vector3(0.2, -0.6, 0.9)]},
}
const CLIPS := {
	"gun_throw": [[0.0, "stand", "soft", [0, 0, 0]], [0.16, "t_back", "step", [-6, -34, 0]], [0.22, "t_back", "step", [-7, -36, 0]], [0.31, "t_out", "deep", [8, 14, 0]], [0.46, "t_end", "deep", [14, 30, 0]], [0.8, "stand", "soft", [0, 0, 0]]],
	# The gun hits his head: on his back, dazed, up again.
	"v_knock": [[0.0, "v_aim", "wide", [0, 0, 0]], [0.08, "v_back", "soft", [-18, 0, 4]], [0.30, "v_land", "weak", [-54, 6, 6]], [0.48, "v_land", "flat", [-86, 8, 0]], [0.60, "v_land", "flat", [-82, 8, 0]], [1.35, "asleep", "flat", [-85, 6, 0]], [1.85, "v_belly", "weak", [-34, 0, 0]], [2.2, "v_belly", "knee", [16, 0, 0]], [2.55, "v_sway", "soft", [4, 0, 0]], [2.9, "v_sway", "soft", [0, 0, 0]]],
	"scoop": [[0.0, "run_m", "r1", [8, 0, 0]], [0.2, "scoop", "lunge", [4, 0, 0]], [0.34, "scoop", "lunge", [8, 6, 0]], [0.46, "scoop", "lunge", [6, 4, 0]], [0.7, "run_m", "r3", [8, 0, 0]]],
	"fight": [[0.0, "stand", "soft", [0, 0, 0]], [0.7, "stand", "soft", [2, 4, 0]], [1.4, "stand", "soft", [0, 0, 0]], [2.1, "stand", "soft", [2, -4, 0]], [2.8, "stand", "soft", [0, 0, 0]]],
	"fight_go": [[0.0, "walk_b", "w1", [2, 0, 0]], [0.24, "walk_m", "w2", [4, 0, 0]], [0.48, "walk_f", "w3", [2, 0, 0]], [0.72, "walk_m", "w4", [4, 0, 0]], [0.96, "walk_b", "w1", [2, 0, 0]]],
	"rush": [[0.0, "run_b", "r1", [4, 4, 0]], [0.14, "run_m", "r2", [7, 0, 0]], [0.28, "run_f", "r3", [4, -4, 0]], [0.42, "run_m", "r4", [7, 0, 0]], [0.56, "run_b", "r1", [4, 4, 0]]],
	"call": [[0.0, "close", "soft", [0, 0, 0]], [0.16, "call", "soft", [-4, 0, 0]], [0.32, "call2", "soft", [-2, 0, 0]], [0.46, "call", "soft", [-4, 0, 0]], [0.6, "call2", "soft", [-2, 0, 0]], [0.78, "call", "soft", [-3, 0, 0]], [1.2, "call", "soft", [-3, 0, 0]]],
	"k_hip": [[0.0, "low", "r1", [4, 0, 0]], [0.16, "hip", "step", [6, -30, 0]], [0.36, "hip", "wide", [2, -34, 0]], [0.44, "hip", "wide", [-2, -36, 0]], [0.78, "hip", "wide", [2, -34, 0]], [0.86, "hip", "wide", [-2, -36, 0]], [1.06, "face", "step", [4, -8, 0]], [1.16, "face", "step", [2, -6, 0]], [1.24, "face", "step", [-3, -6, 0]], [1.55, "close", "soft", [2, 0, 0]]],
	"k_ward": [[0.0, "low", "r1", [4, 0, 0]], [0.17, "ward", "step", [6, -14, 0]], [0.34, "ward", "wide", [2, 10, 0]], [0.50, "temple", "wide", [2, 18, 0]], [0.58, "temple", "wide", [-3, 18, 0]], [0.82, "close", "soft", [6, 4, 0]], [0.98, "seize", "step", [8, -16, 0]], [1.18, "face", "step", [4, -10, 0]], [1.27, "face", "step", [-3, -10, 0]], [1.6, "close", "soft", [2, 0, 0]]],
	"k_throw": [[0.0, "low", "r1", [4, 0, 0]], [0.18, "brace", "wide", [4, -30, 0]], [0.46, "brace", "wide", [6, -40, 0]], [0.56, "brace", "wide", [0, -42, 0]], [0.74, "over", "wide", [-4, -30, 0]], [0.92, "haul", "deep", [12, 14, 0]], [1.12, "haul", "deep", [16, 30, 0]], [1.32, "down", "deep", [6, 26, 0]], [1.48, "down", "deep", [4, 24, 0]], [1.56, "down", "deep", [0, 24, 0]], [1.9, "close", "soft", [2, 0, 0]]],
	"k_chin": [[0.0, "low", "r1", [6, 0, 0]], [0.18, "dive", "deep", [18, 14, 0]], [0.38, "dive", "duck", [14, 18, 0]], [0.56, "chin", "duck", [0, 4, 0]], [0.66, "chin", "duck", [-3, 4, 0]], [0.90, "face", "step", [4, 0, 0]], [1.02, "face", "step", [2, 0, 0]], [1.10, "face", "step", [-3, 0, 0]], [1.45, "close", "soft", [2, 0, 0]]],
	"v_hip": [[0.0, "v_aim", "wide", [0, 0, 0]], [0.14, "v_aim", "wide", [0, 0, 0]], [0.26, "v_grab", "wide", [-10, 6, 0]], [0.38, "v_grab", "wide", [-6, 4, 0]], [0.50, "v_belly", "soft", [6, 4, 0]], [0.78, "v_belly", "soft", [2, 0, 0]], [0.90, "v_belly", "soft", [12, -4, 0]], [1.12, "v_sway", "soft", [-6, -8, 0]], [1.6, "v_sway", "soft", [-6, -8, 0]]],
	"v_ward": [[0.0, "v_aim", "wide", [0, 0, 0]], [0.13, "v_aim", "wide", [0, 0, 0]], [0.30, "v_ward", "wide", [-2, 10, 0]], [0.55, "v_ward", "wide", [-4, 14, 2]], [0.67, "v_flail", "soft", [-12, -44, 8]], [0.84, "v_flail2", "soft", [2, -30, 4]], [1.06, "v_grab", "soft", [-4, -6, 0]], [1.6, "v_grab", "soft", [-4, -6, 0]]],
	"v_throw": [[0.0, "v_aim", "wide", [0, 0, 0]], [0.12, "v_clinch", "step", [8, 0, 0]], [0.46, "v_clinch", "wide", [12, 0, 0]], [0.60, "v_belly", "soft", [12, 0, 0]], [0.76, "v_belly", "soft", [16, 0, 0]], [0.94, "v_bow", "deep", [16, 0, 0]], [1.14, "v_bow", "kneel", [26, 0, 0]], [1.34, "v_bow", "kneel", [34, 0, 0]], [1.9, "v_bow", "kneel", [34, 0, 0]]],
	"v_chin": [[0.0, "v_aim", "wide", [0, 0, 0]], [0.62, "v_aim", "wide", [2, 4, 0]], [0.76, "v_arch", "soft", [-10, 0, 0]], [0.90, "v_arch", "soft", [-6, 6, 0]], [1.04, "v_sway", "soft", [-2, 6, 0]], [1.5, "v_sway", "soft", [-2, 6, 0]]],
	# How they fall after the last shot: on the back; from the knees on the face.
	"v_die": [[0.0, "v_sway", "soft", [-6, 0, 0]], [0.10, "v_back", "soft", [-20, 0, 4]], [0.34, "v_land", "weak", [-54, 6, 6]], [0.52, "v_land", "flat", [-86, 8, 0]], [0.60, "asleep", "flat", [-84, 8, 0]], [0.72, "asleep", "flat", [-90, 8, 0]], [1.0, "asleep", "flat", [-90, 8, 0]]],
	"v_drop": [[0.0, "v_bow", "kneel", [34, 0, 0]], [0.10, "v_bow", "kneel", [38, 0, 6]], [0.30, "v_face", "kneel", [66, 0, 8]], [0.46, "v_face", "prone", [91, 0, 5]], [1.0, "v_face", "prone", [90, 0, 4]]],
}
const LOOPS := ["fight", "fight_go", "rush"]
const PACE := {"fight_go": 1.5, "rush": 4.4}
## Each kill, in seconds. me / he: [when, metres from where the guard stood back towards him, to his right].
## gun: [when, place before him (x to his left, y up from the floor, z ahead), at what it points, how much];
## left: [when, what his left hand holds, how much, pose]; his: the same for the guard's hands on Player 1 (left, right);
## shots: [when, "belly" / "head"]; fall: the clip after the last shot; loses: when his gun falls down.
const KILLS := {
	"hip": {"long": 1.5, "fall": "v_die", "shots": [[0.40, "belly"], [0.82, "belly"], [1.20, "head"]],
		"me": [[0.17, 1.02, 0.05], [0.36, 0.95, 0.05], [0.50, 0.98, 0.05], [0.90, 1.06, 0.05], [1.10, 1.30, 0.0], [1.5, 1.34, 0.0]],
		"he": [[0.17, 0.0, 0.0], [0.30, -0.08, 0.0], [0.44, -0.12, 0.0], [0.80, -0.10, 0.0], [0.92, -0.20, 0.0], [1.15, -0.36, 0.02]],
		"gun": [[0.06, Vector3(-0.24, 0.98, 0.10), "belly", 0.0], [0.22, Vector3(-0.25, 1.02, 0.18), "belly", 1.0], [0.88, Vector3(-0.25, 1.02, 0.18), "belly", 1.0], [1.08, Vector3(-0.07, 1.42, 0.46), "head", 1.0], [1.32, Vector3(-0.07, 1.42, 0.46), "head", 1.0], [1.48, Vector3(-0.1, 1.3, 0.4), "head", 0.0]],
		"left": [[0.08, "collar", 0.0, "open"], [0.18, "collar", 1.0, "clutch"], [0.92, "collar", 1.0, "clutch"], [1.04, "collar", 0.0, "open"], [1.10, "gun", 0.4, "cup"], [1.16, "gun", 1.0, "cup"], [1.34, "gun", 1.0, "cup"], [1.48, "gun", 0.0, "rest"]],
		"his": [[0.24, 0.0, 0.0], [0.34, 1.0, 0.0], [0.86, 1.0, 0.0], [0.98, 0.0, 0.0]], "his_at": "arm"},
	"ward": {"long": 1.55, "fall": "v_die", "shots": [[0.54, "neck"], [1.23, "head"]],
		"me": [[0.17, 1.05, -0.05], [0.34, 0.92, 0.0], [0.60, 0.98, 0.0], [0.82, 1.12, 0.0], [1.0, 1.10, 0.0], [1.5, 1.2, 0.0]],
		"he": [[0.17, 0.0, 0.0], [0.40, 0.0, 0.0], [0.62, -0.14, 0.05], [0.86, -0.26, 0.05], [1.05, -0.16, 0.0], [1.3, -0.18, 0.0]],
		"gun": [[0.12, Vector3(-0.2, 1.15, 0.15), "neck", 0.0], [0.36, Vector3(-0.15, 1.30, 0.39), "neck", 1.0], [0.62, Vector3(-0.15, 1.32, 0.38), "neck", 1.0], [0.80, Vector3(-0.2, 1.15, 0.30), "belly", 1.0], [1.12, Vector3(-0.13, 1.44, 0.36), "head", 1.0], [1.34, Vector3(-0.13, 1.44, 0.36), "head", 1.0], [1.52, Vector3(-0.1, 1.3, 0.35), "head", 0.0]],
		"left": [[0.06, "wrist", 0.0, "open"], [0.18, "wrist", 1.0, "clutch"], [0.60, "wrist", 1.0, "clutch"], [0.72, "wrist", 0.0, "open"], [0.88, "collar", 0.0, "open"], [1.0, "collar", 1.0, "clutch"], [1.25, "collar", 1.0, "clutch"], [1.36, "collar", 0.0, "open"], [1.4, "collar", 0.0, "rest"]],
		"his": [[0.0, 0.0, 0.0]], "his_at": "arm"},
	"throw": {"long": 1.85, "fall": "v_drop", "loses": 0.12, "shots": [[0.52, "belly"], [1.52, "nape"]],
		"me": [[0.18, 0.80, 0.02], [0.50, 0.80, 0.02], [0.72, 0.80, -0.08], [0.92, 0.95, -0.20], [1.15, 1.06, -0.28], [1.4, 1.08, -0.28], [1.9, 1.2, -0.26]],
		"he": [[0.10, 0.0, 0.0], [0.22, 0.02, 0.0], [0.50, 0.0, 0.0], [0.62, -0.06, 0.0], [0.90, 0.0, 0.0], [1.15, 0.02, -0.02], [1.5, 0.02, -0.02]],
		"gun": [[0.06, Vector3(-0.26, 0.95, 0.0), "belly", 0.0], [0.24, Vector3(-0.27, 0.98, 0.0), "belly", 1.0], [0.62, Vector3(-0.27, 0.98, 0.0), "belly", 1.0], [0.90, Vector3(-0.32, 1.0, 0.05), "belly", 0.0], [1.10, Vector3(-0.22, 1.2, 0.2), "nape", 0.0], [1.38, Vector3(-0.17, 1.22, 0.30), "nape", 1.0], [1.62, Vector3(-0.17, 1.22, 0.30), "nape", 1.0], [1.82, Vector3(-0.17, 1.22, 0.30), "nape", 0.0]],
		"left": [[0.14, "chest", 0.0, "open"], [0.26, "chest", 1.0, "open"], [0.58, "chest", 1.0, "open"], [0.72, "over", 1.0, "open"], [0.88, "nape", 1.0, "clutch"], [1.56, "nape", 1.0, "clutch"], [1.72, "nape", 0.0, "open"], [1.8, "nape", 0.0, "rest"]],
		"his": [[0.06, 0.0, 0.0], [0.17, 1.0, 1.0], [0.54, 1.0, 1.0], [0.66, 0.0, 0.0]], "his_at": "shoulders"},
	"chin": {"long": 1.4, "fall": "v_die", "shots": [[0.62, "belly"], [1.06, "head"]],
		"me": [[0.18, 1.30, -0.30], [0.40, 1.12, -0.24], [0.62, 1.10, -0.08], [0.92, 1.18, 0.0], [1.4, 1.26, 0.0]],
		"he": [[0.50, 0.0, 0.0], [0.62, 0.0, 0.0], [0.86, -0.20, 0.0], [1.1, -0.24, 0.0]],
		"gun": [[0.24, Vector3(-0.1, 0.75, 0.25), "chest", 0.0], [0.50, Vector3(-0.05, 0.98, 0.38), "chest", 1.0], [0.72, Vector3(-0.05, 1.02, 0.38), "chest", 1.0], [0.94, Vector3(-0.07, 1.42, 0.44), "head", 1.0], [1.18, Vector3(-0.07, 1.42, 0.44), "head", 1.0], [1.36, Vector3(-0.1, 1.3, 0.4), "head", 0.0]],
		"left": [[0.30, "gun", 0.0, "open"], [0.48, "gun", 1.0, "cup"], [1.20, "gun", 1.0, "cup"], [1.36, "gun", 0.0, "rest"]],
		"his": [[0.0, 0.0, 0.0]], "his_at": "arm"},
}
const ORDER := ["hip", "ward", "throw", "chin"]

static var _lib: AnimationLibrary

var pistol: D22Pistol
var watch: D22Watch
var walk: D22Walk
var on := false
var phase := ""           # "call", "go", "back"
var men: Array[D22Sentry] = []
var countered: Array[D22Sentry] = []
var kills := 0
var wait := 0.0           # until it is ready again
var fixed := ""           # the test arena: only this kill
var _since := 0.0         # real seconds since the press
var _yaw := 0.0
var _button: TouchButton
var _text: Label
var _turn := 0
var _now: D22Sentry       # the one he is at
var solo := false         # a take down with the gun (D22Take), no taunt
var dashing := false      # the power up: out of cover, the kill, back (nobody notices him so long: D22Watch.can_be_seen)
var _last := ""           # the last take down, so that the next is another one


static func _f(key: String) -> float:
	return float(Config.value("d22_rush", key))


static func allowed() -> bool:
	return Config.has_value("d22_rush", "enabled") and bool(Config.value("d22_rush", "enabled"))


## Player 1 stands calm: his legs closer together than in the pose ([d22_player] legs_close; 1 = as made).
static func close(legs: Dictionary, least := 0.0) -> Dictionary:
	var k := maxf(float(Config.value("d22_player", "legs_close")), least)
	var out := legs.duplicate()
	if legs.has("hip"):   # (on the floor)
		return out
	out["thigh"] = (legs["thigh"] as Array).map(func(v: Vector3) -> Vector3: return Vector3(v.x * k, v.y, v.z)) if legs["thigh"] is Array else Vector3(legs["thigh"].x * k, legs["thigh"].y, legs["thigh"].z)
	return out


static func give(rig: D4Rig) -> void:
	if _lib == null:
		_lib = AnimationLibrary.new()
		for k: String in CLIPS:
			var keys := []
			for e: Array in CLIPS[k]:
				var pose := (TOPS[e[1]] as Dictionary).duplicate()
				var legs: Dictionary = LEGS[e[2]] if LEGS.has(e[2]) else D20Capture.LEGS[e[2]]
				var his := k.begins_with("v_")   # (a guard)
				pose.merge(legs if his else close(legs))
				var named := "rush_%s_%s%s" % [e[1], e[2], "" if his else "_me"]
				D19Moves.extra[named] = pose
				keys.append([e[0], named, e[3]])
			_lib.add_animation(k, D19Moves._clip(rig, keys, k in LOOPS))
	D4Animations.more["rush"] = _lib
	if not rig.anim.has_animation_library("rush"):
		rig.anim.add_animation_library("rush", _lib)


## How he stands, walks and runs while they shoot at him (D22Walk).
static func stance(clip: String) -> String:
	return {"idle": "rush/fight", "walk": "rush/fight_go", "hg/run": "rush/rush", "d35/jog": "rush/rush", "pk/sprint": "rush/rush"}.get(clip, clip)


func begin(p: D22Pistol) -> void:
	pistol = p
	watch = p.watch
	walk = p.walk
	give(walk.rig)
	_button = walk._button(str(Config.value("d22_rush", "text")), 140.0, Color(0.5, 0.2, 0.55), Vector2(-440, -535), press)
	_text = _button.find_children("*", "Label", true, false)[0]
	_button.visible = false


## The way he runs to him ([] = none): on his own floor, no long way round, no wall between him and its first step
## or between its last step and the man (the grid takes the nearest free cell, that may be behind a wall).
func _path(g: D22Sentry) -> Array:
	var l := walk.level()
	if g.level != l or absf(g.position.y - walk.at.y) > 0.9:
		return []
	var far := walk.at.distance_to(g.position)
	var up := Vector3.UP * 0.9
	if far <= 1.9:
		return [[l, g.position]] if watch.ray(walk.at + up, g.position + up).is_empty() else []
	if D41Gap.on() and far < D41Gap.f("far") and D41Gap.open(walk, walk.at, g.position):      # Draft 41: on another roof
		return [[l, g.position]] if watch.ray(walk.at + up, g.position + up).is_empty() and D41Gap.can(walk, g) else []
	var way := watch.way(l, walk.at, g.level, g.position)
	if D41Gap.on() and not way.is_empty() and (way[-1][1] as Vector3).distance_to(g.position) > 1.6:
		return []
	if way.is_empty() or D22Routes.length(way) > far * _f("round_most") + 1.5 or way.any(func(e: Array) -> bool: return e[0] != l):
		return []
	if not watch.ray(walk.at + up, way[0][1] + up).is_empty() or not watch.ray(way[-1][1] + up, g.position + up).is_empty():
		return []
	way.append([l, g.position])
	return way


## The player sees him: in the picture, and nothing between the camera (or his own eyes) and him.
func _seen(g: D22Sentry) -> bool:
	var at := g.position + Vector3.UP * 1.35
	var cam := walk.cam
	if not g.shown or cam.is_position_behind(at) or not cam.get_viewport().get_visible_rect().has_point(cam.unproject_position(at)):
		return false
	var eye := walk.at + Vector3.UP * 1.55
	for p: Vector3 in [at, g.position + Vector3.UP * 1.7, g.position + Vector3.UP * 0.8]:
		if watch.ray(cam.position, p).is_empty() or watch.ray(eye, p).is_empty():
			return true
	return false


## Whom he can reach: only those one sees, the nearest first, at most four.
func _reachable() -> Array[D22Sentry]:
	var out: Array[D22Sentry] = []
	if watch.shootout == null:
		return out
	var list: Array = []
	for m: D22Shootout.Man in watch.shootout.men:
		var g := m.g
		if is_instance_valid(g) and g.alive() and not g.held and g.rig and g.position.distance_to(walk.at) < _f("far"):
			if _seen(g) and not _path(g).is_empty():
				list.append([walk.at.distance_to(g.position), g])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in list.slice(0, int(_f("most"))):
		out.append(e[1])
	return out


func ready() -> bool:
	return allowed() and not on and wait <= 0.0 and watch.shootout != null and pistol.has and not pistol.thrown and not walk.busy and not walk.scoped and not walk.flying and walk.ui.visible and not (pistol.shield and pistol.shield.guard) and (walk.cover.on or walk.body.is_on_floor())


func press() -> void:
	if on:
		counter()
		return
	if not ready():
		return
	var list := _reachable()
	if list.is_empty():
		watch.sniper.say(str(Config.value("d22_rush", "nobody")))
		return
	_run(list)


## The next man without a counter gets one. True: it was for the taunt.
func counter() -> bool:
	if not on:
		return false
	if phase != "call" or _since < _f("counter_from"):
		return true
	for g in men:
		if g not in countered and is_instance_valid(g) and g.alive():
			countered.append(g)
			g._show("!", Color(0.25, 1.0, 0.35), 1.7)
			AudioCues.play("choice_tick", 1.3 + countered.size() * 0.2)
			walk.jolt(0.05, 1.0)
			return true
	return true


func _process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	var real := delta / maxf(Engine.time_scale, 0.05)
	_since += real
	wait = maxf(wait - delta, 0.0)
	_button.visible = watch.shootout != null and pistol.has and not pistol.thrown or on
	if _button.visible:
		_text.text = str(Config.value("d22_rush", "text_counter" if on and phase == "call" else "text")) + ("\n%d" % ceili(wait) if wait > 0.0 else "")
		_button.modulate.a = 1.0 if on and phase == "call" or ready() else 0.35
	if on or solo:
		walk.yaw = lerp_angle(walk.yaw, _yaw, 1.0 - exp(-_f("camera_speed") * real))
		walk.pitch = lerpf(walk.pitch, deg_to_rad(_f("camera_tilt")), 1.0 - exp(-4.0 * real))
		walk._untouched = 0.0
		for g in men:  # whoever waits right before the camera is not drawn
			if is_instance_valid(g) and g.shown:
				g.visible = g == _now or not g.alive() or g.position.distance_to(walk.cam.position - Vector3.UP * 1.4) > 1.6


func _unhandled_key_input(event: InputEvent) -> void:
	if walk and walk.keyboard and event.is_action_pressed("taunt", false, true) and watch.shootout:
		press()
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if on:
		Engine.time_scale = 1.0


func _stopped() -> bool:
	return not is_inside_tree() or watch.sniper._down


## The camera looks at both from the side of his gun.
func _look(way: Vector3, side: float) -> void:
	var round_ := deg_to_rad(_f("camera_round")) * side
	var mid := walk.at + Vector3.UP * 1.4
	if (on or solo) and side != 0.0 and not watch.ray(mid, mid - way.rotated(Vector3.UP, round_) * _f("camera_far")).is_empty() and watch.ray(mid, mid - way.rotated(Vector3.UP, -round_) * _f("camera_far")).is_empty():
		round_ = -round_  # (a wall on that side)
	_yaw = atan2(-way.x, -way.z) + round_


func _run(list: Array[D22Sentry]) -> void:
	on = true
	if watch.first:
		watch.first.done("taunt")
	phase = "call"
	_since = 0.0
	kills = 0
	men = list
	countered.clear()
	pistol._unlock()
	if pistol.aiming:
		pistol._stop()
	pistol._home = Vector3.INF
	D22Reload.of(walk.rig).stop()
	walk.running = false
	walk.busy = true
	walk.rig.anim.speed_scale = 1.0
	var home := walk.at
	var was := {"at": walk.at, "normal": walk.cover.normal} if walk.cover.on else {}
	for g in men:
		g.held = true
		g.show_him(true)
		give(g.rig)
		D22Reload.of(g.rig).stop()
		D22Doings.hold(g.rig, "")
		g.rig.anim.speed_scale = 1.0
	print("[D22Rush] taunt at %s against %d (d22_rush.gd _run; [d22_rush])" % [walk.at.snapped(Vector3.ONE * 0.1), men.size()])
	AudioCues.play("dash_whoosh", 0.8)
	await _step_out(men[0])
	await _call()
	if not _stopped():
		phase = "go"
		watch.sniper.say("")
		for g in men:
			if g not in countered:
				g.held = false
				g._icon.visible = false
		var left := countered.duplicate()
		while not left.is_empty() and not _stopped():
			left.sort_custom(func(a: D22Sentry, b: D22Sentry) -> bool: return a.position.distance_to(walk.at) < b.position.distance_to(walk.at))
			var g: D22Sentry = left.pop_front()
			if is_instance_valid(g) and g.alive() and await _reach(g):
				var c := choose(g)  # (with room for both, so that nobody goes into a wall)
				if c.is_empty():
					await _shoot_him(g)
				else:
					await kill(g, c["how"], c["way"], c["push"])
				_turn += 1
			elif is_instance_valid(g):
				g.held = false
		if not _stopped():
			phase = "back"
			if bool(Config.value("d22_rush", "cover_after")):
				await _hide(home, was)
			else:
				stay()
	_end()


func _end() -> void:
	Engine.time_scale = 1.0
	_now = null
	for g in men:
		if is_instance_valid(g) and g.shown:
			g.visible = true
		if is_instance_valid(g) and g.alive() and g.held:
			g.held = false
			g._icon.visible = false
	D22Reload.of(walk.rig).let_go()
	walk.far_view = 0.0
	wait = _f("wait")
	on = false
	phase = ""
	print("[D22Rush] over: %d of %d, cover %s" % [kills, men.size(), walk.cover.on])
	if not watch.sniper._down:
		walk._after()
		if kills > 0:
			pistol.gain(int(D22Pistol._f("taunt_bullets")))
		if pistol.spare > 0 and pistol.loaded < int(D22Pistol._f("magazine")):
			pistol.reload()
	over.emit(kills)


# --- the taunt ---------------------------------------------------------------------------------------------------

## Out of tall cover round its end, behind a low one he stands up, in the open a step to the side.
func _step_out(first: D22Sentry) -> void:
	var way := (first.position - walk.at)
	way.y = 0.0
	way = way.normalized()
	_look(way, 0.6)
	walk.far_view = _f("camera_far")
	if walk.cover.on:
		if walk.cover.tall:
			await pistol._pop_out()
			pistol._home = Vector3.INF
			walk.busy = true
	else:
		var r := way.cross(Vector3.UP)
		for s: float in [1.0, -1.0]:
			var p := walk.at + r * s * _f("side_step")
			if walk._fits(p) and walk._floor(p, 0.4, 0.4) > -INF and walk._room(walk.at, r * s, _f("side_step")) >= _f("side_step") - 0.05:
				walk.rig.play("rush/rush", 1.3)
				await walk._glide(p, 0.16, 0.0)
				break
	walk.cover.leave()
	walk._face(way)


func _call() -> void:
	walk.rig.play("rush/call", 1.0 / _f("slow") * 0.9, 0.0)
	AudioCues.play("grab_grunt", 0.9)
	Engine.time_scale = _f("slow")
	_since = 0.0
	for g in men:
		g._show("!", Color(1.0, 0.7, 0.1), 1.3)
		g.rig.play(D22Moves.aim_clip(0.0))
	watch.sniper.say(str(Config.value("d22_rush", "hint")))
	while _since < _f("counter_until") and not _stopped():
		for g in men:
			g._face(g._to(walk.at), get_process_delta_time() / Engine.time_scale, 10.0)
		if countered.size() >= men.size() and _since > 0.7:
			break
		await get_tree().process_frame
	Engine.time_scale = 1.0
	walk.rig.anim.speed_scale = 1.0


## No room for a kill close by: one shot in the head from where he is.
func _shoot_him(g: D22Sentry) -> void:
	_now = g
	var way := ((g.position - walk.at) * Vector3(1, 0, 1)).normalized()
	if way == Vector3.ZERO:
		way = walk.facing
	_look(way, 1.0)
	walk._face(way)
	walk.rig.play("rush/fight", 1.0, 0.1)
	var me := D22Reload.of(walk.rig)
	var t := 0.0
	var fired := false
	while t < 0.75 and not _stopped() and is_instance_valid(g):
		await get_tree().process_frame
		if _stopped() or not is_instance_valid(g):
			break
		t += get_process_delta_time()
		me.fire = true
		me.aim_at = watch.to_global(D22Pistol.head(g))
		if t > 0.32 and not fired:
			fired = true
			_bang(g, "head", way)
			_dies(g, "v_die")
	me.fire = false
	me.aim_at = Vector3.INF


# --- to the next man ---------------------------------------------------------------------------------------------------

## Runs along points [[level, place] ..] and stops `short` metres before the end.
func _go(way: Array, short: float, clip := "rush/rush") -> void:
	var speed := clampf((walk.at.distance_to(way[0][1]) + D22Routes.length(way)) / _f("run_seconds"), _f("speed"), _f("speed_most"))
	walk.rig.play(clip)
	walk.rig.anim.speed_scale = minf(speed / float(PACE["rush"]) * 0.8, 2.0)
	AudioCues.play("dash_whoosh", 1.1)
	var pts: Array[Vector3] = []
	for e: Array in way:
		pts.append(e[1])
	var steps := 0.0
	while not pts.is_empty() and not _stopped():
		var last := pts.size() == 1
		var to := pts[0] - walk.at
		var far := to.length() - (short if last else 0.0)
		if far < 0.03:
			pts.pop_front()
			continue
		var go := minf(speed * get_physics_process_delta_time(), far)
		var flat := Vector3(to.x, 0, to.z)
		if flat.length() > 0.02:
			walk.facing = flat.normalized()
			_yaw = lerp_angle(_yaw, atan2(-flat.x, -flat.z), 0.12)  # the camera comes after him
			walk.rig.rotation.y = lerp_angle(walk.rig.rotation.y, atan2(-flat.x, -flat.z), 0.35)
		walk.at += to.normalized() * go
		walk.rig.position = walk.at
		steps -= go
		if steps < 0.0:
			steps = 1.5
			D22Walk.step_sound(1.2)
		await get_tree().physics_frame
	walk.rig.anim.speed_scale = 1.0


func _reach(g: D22Sentry) -> bool:
	var to := g.position - walk.at
	var far := Vector2(to.x, to.z).length()
	_look(Vector3(to.x, 0, to.z).normalized(), 1.0 if _turn % 2 == 0 else -1.0)
	var way := _path(g)
	if way.is_empty():
		print("[D22Rush] no clear way to %s (d22_rush.gd _path; [d22_rush] round_most)" % g.name)
		return false
	if far > 1.9 and not await D41Gap.over(walk, g, 1.7):
		await _go(way, 1.7)
	return not _stopped()


# --- the kills -----------------------------------------------------------------------------------------------------------------

## Both on their ways, both clips, hands and gun where they belong, the shots; he falls dead.
## `along`: the way from Player 1 to the man (else as they stand); both go `push` metres that way (walls).
func _off_the_walls(p: Vector3) -> Vector3:
	var off := Vector3.UP * watch.global_position.y
	return walk.out_of_walls(p + off).limit_length(0.12)


func kill(g: D22Sentry, how: String, along := Vector3.ZERO, push := 0.0) -> void:
	_now = g
	var k: Dictionary = KILLS[how]
	var way := g.position - walk.at
	way.y = 0.0
	way = way.normalized() if way.length() > 0.05 else walk.facing
	if along != Vector3.ZERO:
		way = along
	var right := way.cross(Vector3.UP)
	var side := 1.0 if _turn % 2 == 0 else -1.0
	if solo:  # the camera is over his right shoulder: from this side he does not hide the man
		side = 1.0
	_look(way, side)
	walk.facing = way
	g._icon.visible = false
	var his_turn := g.rotation.y
	if not solo:
		g.rotation.y = atan2(way.x, way.z)
	walk.rig.play("rush/k_" + how, 1.0, 0.1)
	g.rig.play("rush/v_" + how, 1.0, 0.08)
	AudioCues.play("dash_whoosh", 1.35)
	var from := g.position
	var stood := from
	var off := walk.at - stood
	var me := D22Reload.of(walk.rig)
	var he := D22Reload.of(g.rig)
	var mine: Array = [[0.0, -off.dot(way), off.dot(right)]] + k["me"]
	var t := 0.0
	var fired := 0
	var grabbed := false
	var lost := false
	var shots: Array = k["shots"]
	var turn_from := walk.rig.rotation.y
	var gun := g.rig.find_child("Pistol", true, false) as Node3D
	while t < float(k["long"]) and not _stopped() and is_instance_valid(g):
		await get_tree().process_frame
		if _stopped() or not is_instance_valid(g):
			break
		t += get_process_delta_time()
		if solo and g.alive():  # he is pulled round
			g.rotation.y = lerp_angle(his_turn, atan2(way.x, way.z), smoothstep(0.0, 0.2, t))
		stood = from + way * push * smoothstep(0.05, 0.45, t)
		var y := walk.at.y
		walk.at = stood - way * D22Reload._num(mine, t, 1) + right * D22Reload._num(mine, t, 2)
		walk.at.y = y
		walk.rig.position = walk.at
		walk.rig.rotation.y = lerp_angle(turn_from, atan2(-way.x, -way.z), smoothstep(0.0, 0.14, t))
		if g.alive():
			g.position = stood - way * D22Reload._num(k["he"], t, 1) + right * D22Reload._num(k["he"], t, 2)
			_his_hands(g, he, k, t)
			from += _off_the_walls(walk.at) + _off_the_walls(g.position)  # (both, so that the hands stay on him)
		me.look_at_place(watch.to_global(D22Pistol.head(g)), smoothstep(0.05, 0.2, t) * (1.0 - smoothstep(float(k["long"]) - 0.2, float(k["long"]), t)))
		_my_gun(g, me, k["gun"], t)
		var held := _my_left(g, me, k["left"], t)
		if held and not grabbed:
			grabbed = true
			AudioCues.play("fin_grab", 1.2)
			walk.jolt(0.08, 1.5)
			he.hit(way, 9.0)
		if k.has("loses") and t > float(k["loses"]) and not lost and gun:
			lost = true
			gun.visible = false
			he._gun = gun as MeshInstance3D
			he._let_fall(gun.mesh, gun.global_transform, right * -1.2 + Vector3.UP * 0.8, Vector3(3, 6, 2), 8.0)
		if fired < shots.size() and t >= float(shots[fired][0]):
			fired += 1
			_bang(g, str(shots[fired - 1][1]), way)
			if fired == shots.size():
				he.let_go()
				_dies(g, str(k["fall"]))
	if on:
		Engine.time_scale = 1.0
	me.let_go()
	D22Hands.pose(walk.rig, 0, "rest")
	if is_instance_valid(g):
		he.let_go()


## A take down with the gun: one of the four, by where he stands to the man ([d22_takedown] gun_front,
## gun_side, gun_behind) and by the room there is. {} = no room, D22Take takes him by the neck.
func choose(g: D22Sentry) -> Dictionary:
	if not allowed() or not pistol.has or pistol.thrown or g is D22SniperMan:
		return {}
	var to := (g.position - walk.at) * Vector3(1, 0, 1)
	if to.length() < 0.05 or not watch.ray(walk.at + Vector3.UP * 0.35, g.position + Vector3.UP * 0.35).is_empty():
		return {}  # (over a low thing)
	to = to.normalized()
	var ahead := g.ahead().dot(-to)
	var place := "front" if ahead > 0.5 else "behind" if ahead < -0.5 else "side"
	var list: Array = (Config.value("d22_takedown", "gun_" + place) as Array).duplicate()
	list.shuffle()
	if list.has(_last):  # not the same twice
		list.erase(_last)
		list.append(_last)
	if fixed != "":
		list = [fixed]
	var others := ORDER.filter(func(h: String) -> bool: return h not in list) if fixed == "" else []
	for i in 10:  # first those for this place, all ways round; then the others, before he takes him by the neck
		var way := to.rotated(Vector3.UP, deg_to_rad([0.0, 25.0, -25.0, 50.0, -50.0][i % 5]))
		if i == 5:
			list = others
		var back := _room(g.position, way)
		var mine := _room(g.position, -way)
		for how: String in list:
			var k: Dictionary = KILLS[how]
			var far := 0.0
			for e: Array in k["me"]:
				far = maxf(far, float(e[1]))
			var least := far + 0.3 - mine                                  # so far he must go that way at least
			var most := back - (0.45 if k["fall"] == "v_drop" else 0.36 + float(Config.value("d22_takedown", "gun_lies")))
			if least <= most and least < 0.8 and most > -0.8:
				_last = how
				return {"how": how, "way": way, "push": clampf(0.0, least, most), "place": place}
	return {}


## So many metres are free that way, with floor under them (3.4 at most).
func _room(p: Vector3, way: Vector3) -> float:
	var out := 3.4
	for h: float in [0.35, 1.2]:
		var hit := watch.ray(p + Vector3.UP * h, p + Vector3.UP * h + way * out)
		if not hit.is_empty():
			out = minf(out, ((hit["position"] - p) as Vector3 * Vector3(1, 0, 1)).length())
	for o in watch.guards:  # (nobody falls into another one)
		var to := (o.position - p) * Vector3(1, 0, 1)
		if o.alive() and absf(o.position.y - p.y) < 1.0 and to.length() > 0.05 and to.length() < out + 0.4 and to.normalized().dot(way) > 0.0 and absf(to.cross(way).y) < 0.5:
			out = minf(out, to.dot(way) - 0.4)
	var d := 0.6
	while d < out:
		var q := p + way * d
		if watch.ray(q + Vector3.UP * 0.3, q - Vector3.UP * 0.35).is_empty():
			return d - 0.3
		d += 0.4
	return out


## D22Take: a quick step to him, then the kill.
func take(g: D22Sentry, c: Dictionary) -> void:
	solo = true
	men = [g]
	give(g.rig)
	pistol._home = Vector3.INF
	D22Reload.of(g.rig).stop()
	D22Doings.hold(g.rig, "")
	var gun := g.rig.find_child("Pistol", true, false) as Node3D
	if gun:
		gun.visible = true
	print("[D22Rush] take down %s from %s, push %.2f (d22_rush.gd take; [d22_takedown] gun_*)" % [c["how"], c["place"], c["push"]])
	await kill(g, c["how"], c["way"], c["push"])
	_turn += 1
	_now = null
	solo = false


## The power up of a headshot (D22Take): out of cover to the man, the kill, into the nearest cover or
## back to where he was. False: no way to him.
func dash(g: D22Sentry) -> bool:
	pistol._unlock()
	if pistol.aiming:
		pistol._stop()
	pistol._home = Vector3.INF
	pistol._soon = -1.0
	D22Reload.of(walk.rig).stop()
	var home := walk.at
	var was := {"at": walk.at, "normal": walk.cover.normal} if walk.cover.on else {}
	solo = true
	dashing = true
	give(walk.rig)
	AudioCues.play("dash_whoosh", 0.8)
	await _step_out(g)
	var there := not _stopped() and await _reach(g)
	var leapt := D41Gap.on() and D41Gap.open(walk, home, walk.at)
	if there and not _stopped():
		var c := choose(g)
		if c.is_empty():  # (no room: the arm round his neck)
			solo = false
			await watch.take._choke(g, false)
			g.put_down()
			g.rig.play("hg/asleep")
		else:
			await take(g, c)
			watch.hear(g.position, float(Config.value("d22_takedown", "gun_heard")))
	if not _stopped():
		solo = true  # (the gun stays in his hand)
		if leapt:      # (his cover is on the other roof)
			stay()
		else:
			await _hide(home, was)
	solo = false
	dashing = false
	walk.far_view = 0.0
	D22Reload.of(walk.rig).let_go()
	walk.rig.anim.speed_scale = 1.0
	return there


## His gun goes to its places and points at the man.
func _my_gun(g: D22Sentry, me: D22Reload, keys: Array, t: float) -> void:
	var i := D22Reload._key(keys, t)
	var n := mini(i + 1, keys.size() - 1)
	var w := D22Reload._num(keys, t, 3)
	if w <= 0.001:
		me.point(pistol._gun, Transform3D(), 0.0)
		return
	var p := D22Reload._at(keys, t, 1)
	var at := walk.rig.global_transform * Vector3(-p.x, p.y, -p.z)  # (the rig looks along -z)
	var to := _spot_on(g, keys[i][2]).lerp(_spot_on(g, keys[n][2]), smoothstep(keys[i][0], keys[n][0], t))
	me.point(pistol._gun, Transform3D(Basis.looking_at(at.direction_to(to), Vector3.UP), at), w)


## His left hand. True while it holds the man.
func _my_left(g: D22Sentry, me: D22Reload, keys: Array, t: float) -> bool:
	var i := D22Reload._key(keys, t)
	var n := mini(i + 1, keys.size() - 1)
	var a := _hold_at(g, keys[i][1])
	var b := _hold_at(g, keys[n][1])
	var x := smoothstep(keys[i][0], keys[n][0], t)
	var w := clampf(D22Reload._num(keys, t, 2), 0.0, 1.0)
	me.hold_on(a[0].lerp(b[0], x), w, a[1].lerp(b[1], x), a[2].lerp(b[2], x))
	D22Hands.pose(walk.rig, 0, str(keys[n if x > 0.6 else i][3]))
	return w > 0.9 and str(keys[i][1]) != "gun"


## [where his palm lies (world), where the fingers point, where the palm looks]
func _hold_at(g: D22Sentry, what: String) -> Array[Vector3]:
	var ahead := -walk.rig.global_basis.z
	var left := -walk.rig.global_basis.x
	match what:
		"gun":  # his own, with both hands
			var m := pistol._gun.global_transform
			return [m * Vector3(-0.04, -0.055, -0.03), m.basis * Vector3(0.35, 0.1, -0.9), m.basis * Vector3(0.9, 0.1, 0.35)]
		"wrist":  # just before the hand that holds the gun
			var wrist := (g.rig.joints["r_wrist"] as Node3D).global_position
			var elbow := (g.rig.joints["r_elbow"] as Node3D).global_position
			var along := wrist.direction_to(elbow)
			return [wrist + along * 0.05 - ahead * 0.03, (ahead * 0.5 + Vector3.UP * 0.75).slide(along), ahead * 0.5 + left * 0.8]
		"over":  # high over his shoulder, on its way down
			return [walk.rig.global_position + Vector3.UP * 1.95 + ahead * 0.42 + left * 0.2, Vector3.UP * 0.7 + ahead * 0.7, ahead * 0.7 - Vector3.UP * 0.7]
		"nape":
			var n := _bone(g, "Neck")
			var up := n.basis.y.normalized()
			var back := -n.basis.z.normalized()
			return [n.origin + up * 0.03 + back * 0.09, ahead * 0.8 - left * 0.5, -back]
		"chest":  # the flat hand keeps him off
			var b := _bone(g, "Spine2")
			var face := b.basis.z.normalized()
			return [b.origin + b.basis.y.normalized() * 0.08 + face * 0.16, Vector3.UP * 0.9 + ahead * 0.2, -face]
	var c := _bone(g, "Spine2")  # the collar
	var out := c.basis.z.normalized()
	return [c.origin + c.basis.y.normalized() * 0.15 + out * 0.15 - left * 0.03, ahead * 0.6 + Vector3.UP * 0.5 - left * 0.45, -out - left * 0.15]


func _bone(g: D22Sentry, named: String) -> Transform3D:
	var s := g.rig.skeleton
	return s.global_transform * s.get_bone_global_pose(s.find_bone(D4Rig.B + named))


## What he aims at (world).
func _spot_on(g: D22Sentry, what: String) -> Vector3:
	match what:
		"head":
			return watch.to_global(D22Pistol.head(g)) + Vector3.UP * 0.04
		"neck":
			return _bone(g, "Head").origin
		"nape":
			return _bone(g, "Head").origin + _bone(g, "Head").basis.y.normalized() * 0.08
		"chest":
			return _bone(g, "Spine2").origin + Vector3.UP * 0.06
	return _bone(g, "Spine1").origin


## The guard's hands on Player 1.
func _his_hands(g: D22Sentry, he: D22Reload, k: Dictionary, t: float) -> void:
	var keys: Array = k["his"]
	var l := D22Reload._num(keys, t, 1)
	var r := D22Reload._num(keys, t, 2)
	if l <= 0.0 and r <= 0.0:
		he.let_go()
		return
	if k["his_at"] == "shoulders":
		var s := walk.rig.skeleton
		var up := Vector3.UP * 0.02 + walk.rig.global_basis.z * -0.09
		var mine := func(b: String) -> Vector3: return s.global_transform * s.get_bone_global_pose(s.find_bone(D4Rig.B + b)).origin
		he.hold_on(mine.call("RightArm") + up, l)
		he.hold_right(mine.call("LeftArm") + up, r)
		D22Hands.pose(g.rig, 0, "clutch")
		D22Hands.pose(g.rig, 1, "clutch")
	else:  # he takes hold of the arm at his collar
		he.hold_on((walk.rig.joints["l_wrist"] as Node3D).global_position + walk.rig.global_basis.z * 0.06 - Vector3.UP * 0.03, l)
		D22Hands.pose(g.rig, 0, "clutch" if l > 0.5 else "open")


## The last shot: he drops and stays there.
func _dies(g: D22Sentry, fall: String) -> void:
	pistol._hurt.erase(g)
	if watch.story and on:
		watch.story.he_shot(g)
	print("[D22Rush] %s dead (d22_rush.gd _dies)" % g.name)
	g.put_down()
	g.rig.play("rush/" + fall, 1.0, 0.07)
	D22Hands.pose(g.rig, 0, "rest")
	if on:
		pistol.ammo_to_him(g)
		g.arm(false)
	if fall == "v_drop":  # (his head lies where it was, so his hips go back)
		create_tween().tween_property(g, "position", g.position + g.basis.z * 0.42, 0.42)
	await get_tree().create_timer(0.48).timeout
	if is_instance_valid(g):
		AudioCues.play("knockdown", 0.7)
		walk.jolt(0.12, 2.0)


func _bang(g: D22Sentry, where: String, way: Vector3) -> void:
	var m := pistol._gun.global_transform
	var at := watch.to_local(m * Vector3(0, 0.045, -0.36))
	var to := watch.to_local(_spot_on(g, where))
	pistol.flash = D22Pistol._f("flash_seconds")
	pistol.recoil.kick()
	AudioCues.play("sc_blowoff_1", 2.1)
	AudioCues.play("hit_cloth", 0.7)
	pistol.trace(at, to, Color(1.0, 0.85, 0.5, 0.35), 0.35)
	pistol.puff(at, at.direction_to(to), Color(1.0, 0.8, 0.4), 8, 0.09, 2.5, true)
	walk.jolt(0.1, 2.0)
	pistol._blood(to)
	D22Wounds.hit(g.rig, {"head": "head", "nape": "head", "chest": "chest"}.get(where, "chest" if where == "neck" else "belly"), watch.to_global(to), way)
	D22Wounds.pool(g, 2.2)
	D22Reload.of(g.rig).hit(way, 26.0 if where in ["head", "neck"] else 13.0)
	if where in ["head", "nape"]:
		kills += 1
		_slow()


## A breath of slow motion at the shot in the head.
func _slow() -> void:
	var was := Engine.time_scale
	Engine.time_scale = minf(_f("shot_slow"), was)
	await get_tree().create_timer(_f("shot_slow_seconds"), true, false, true).timeout
	if not on:  # (the showcase)
		Engine.time_scale = was
	elif phase == "go":
		Engine.time_scale = 1.0


# --- and away ----------------------------------------------------------------------------------------------------------------------

## Cover near him now that hides him from those who are left; else where he came from.
## After the last one he stands where he is, ready; no run into cover.
func stay() -> void:
	var y := walk._floor(walk.at, 0.8, 1.2)
	if y > -INF:
		walk.at.y = y
	walk.rig.position = walk.at
	walk.rig.play("idle", 1.0, 0.15)
	var they := _others()
	if they != Vector3.INF:
		_yaw = atan2(walk.at.x - they.x, walk.at.z - they.z)


func _hide(home: Vector3, was: Dictionary, wish := {}) -> void:
	var c := wish if not wish.is_empty() else _cover()
	if c.is_empty():
		c = was
	var to: Vector3 = c.get("at", home)
	var d := to - walk.at
	if Vector2(d.x, d.z).length() > 0.3:
		var way := watch.way(walk.level(), walk.at, clampi(roundi(to.y / D22Plan.STORY), 0, 2), to)
		if way.is_empty() and not watch.ray(walk.at + Vector3.UP * 0.7, to + Vector3.UP * 0.7).is_empty():
			return
		way.append([walk.level(), to])
		_look(Vector3(d.x, 0, d.z).normalized(), 0.0)
		await _go(way, 0.0)
	if _stopped():
		return
	walk.at = to
	walk.rig.position = to
	if c.is_empty():
		return
	walk.cover._enter(c)
	walk.cover._turn(0.1)
	walk.cover._thud()
	var they := _others()
	var see: Vector3 = they - to if they != Vector3.INF else -(c["normal"] as Vector3)
	_yaw = atan2(-see.x, -see.z)


## The middle of the men who are left (INF: nobody).
func _others() -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	if watch.shootout:
		for m: D22Shootout.Man in watch.shootout.men:
			if is_instance_valid(m.g) and m.g.alive() and not m.g.held:
				sum += m.g.position
				n += 1
	if watch.shootout == null and dashing:  # (nobody shoots: those who are about)
		for g in watch.nearest(walk.at, 15.0).slice(0, 2):
			sum += g.position
			n += 1
	return sum / n if n > 0 else Vector3.INF


func _cover() -> Dictionary:
	var l := walk.level()
	var here := walk.at
	var they := _others()
	var best := {}
	var least := INF
	var c := Vector2i(floori(here.x / 8.0), floori(here.z / 8.0))
	for x in range(-1, 2):
		for z in range(-1, 2):
			for e: Array in walk.palace.covers[l].get(c + Vector2i(x, z), []):
				var r: Rect2 = e[0]
				if minf(r.size.x, r.size.y) > 40.0:
					continue
				for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
					var p := Vector3(clampf(here.x, r.position.x + 0.3, maxf(r.end.x - 0.3, r.position.x + 0.3)), here.y, clampf(here.z, r.position.y + 0.3, maxf(r.end.y - 0.3, r.position.y + 0.3)))
					if n.x != 0.0:
						p.x = r.get_center().x + n.x * (r.size.x / 2 + D22Cover.OFF)
					else:
						p.z = r.get_center().y + n.z * (r.size.y / 2 + D22Cover.OFF)
					var far := p.distance_to(here)
					if far > _f("cover_near"):
						continue
					var worth := far
					if they != Vector3.INF:  # the cover is to be between them
						worth += 4.0 * (1.0 + n.dot(Vector3(they.x - p.x, 0, they.z - p.z).normalized()))
					if worth >= least or not walk._fits(p + n * 0.03) or walk._floor(p, 0.5, 0.5) == -INF:
						continue
					if walk._ray(p + Vector3.UP * 0.6, p + Vector3.UP * 0.6 - n * 0.8).is_empty():
						continue
					if far > 1.0 and watch.way(l, here, l, p).is_empty():
						continue
					least = worth
					best = {"at": p, "normal": n}
	return best
