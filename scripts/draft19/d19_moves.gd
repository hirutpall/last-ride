class_name D19Moves
extends RefCounted
## Draft 19 parkour: every parkour move, made here key by key from the
## designer's videos (no Mixamo clips for them). A move is a row of
## [seconds, pose, turn] in CLIPS:
##   pose  a key of POSES: where every limb points, in his own frame (x = his
##         left, y = up, z = ahead); arms and legs are [left, right] with the
##         right one's x mirrored; "-x" = pose x with left and right changed
##   turn  the whole body round its hips in degrees: [forward flip, turn left,
##         cartwheel to his right,
##         round his own long axis (if there is a fourth number)]
## In a pose: "spine" = the lower back, "chest" = the upper back (without it: a bit
## rounder than the lower), "neck"; "hip" = the hips' height in metres; without
## it the lowest limb is on the ground.
## Made by itself: the chest turns against the hips after the arms and legs, the
## shoulders rise with the arms, wrists and toes bend, the hands come a little
## after the arms and the head a little before (LAG).
## "sprint" is the Mixamo run with a longer stride and more lean.
##   D19Moves.give(rig); rig.play("pk/vault")

const B := D4Rig.B
const LIB := "pk"
const STEP := 0.04  # seconds between two keys of a finished clip
## Parts of a move (of its whole length) a bone is late.
const LAG := {"Hips": 0.0, "Spine": -0.015, "Spine1": -0.005, "Spine2": 0.01, "Neck": -0.03, "Shoulder": 0.0, "Arm": 0.015, "ForeArm": 0.04, "Hand": 0.06, "UpLeg": 0.0, "Leg": 0.015, "Foot": 0.03, "ToeBase": 0.03}

const POSES := {
	# --- running, jumping off, landing
	"push": {"hip": 0.96, "spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.42), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.35, -0.75, -0.75), Vector3(0.35, -0.7, 0.7)], "fore": [Vector3(0.05, -0.75, 0.55), Vector3(-0.35, 0.45, 0.85)],
			"thigh": [Vector3(0.04, -0.3, 1), Vector3(0.05, -1, -0.55)], "shin": [Vector3(0, -1, -0.45), Vector3(0, -1, -0.75)]},
	"dip": {"spine": Vector3(0, 1, 0.42), "chest": Vector3(0, 1, 0.6), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.3, -0.7, -0.95), Vector3(0.3, -0.75, -0.8)], "fore": [Vector3(0.05, -0.9, -0.1), Vector3(0.05, -0.9, 0.1)],
			"thigh": [Vector3(0.05, -0.75, 0.8), Vector3(0.05, -0.95, -0.35)], "shin": [Vector3(0, -1, -0.65), Vector3(0, -0.6, -1)]},
	"drive": {"hip": 1.0, "spine": Vector3(0, 1, 0.22), "chest": Vector3(0, 1, 0.38), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.75, -0.75, -0.35), Vector3(0.4, -0.25, 1)], "fore": [Vector3(0.45, -0.75, 0.35), Vector3(-0.45, 0.7, 0.6)],
			"thigh": [Vector3(0.06, 0.1, 1), Vector3(0.05, -1, -0.42)], "shin": [Vector3(0, -1, -0.12), Vector3(0, -1, -0.5)]},
	"float": {"hip": 1.0, "spine": Vector3(0, 1, 0.28), "chest": Vector3(0, 1, 0.5), "neck": Vector3(0, 1, 0.35), "arm": [Vector3(1, 0.05, -0.2), Vector3(0.85, -0.3, 0.45)], "fore": [Vector3(0.75, 0.45, 0.25), Vector3(0.5, -0.1, 0.8)],
			"thigh": [Vector3(0.12, 0.0, 1), Vector3(0.14, -0.75, 0.45)], "shin": [Vector3(0, -1, -0.3), Vector3(0, -0.75, -0.9)]},
	"reach": {"hip": 0.98, "spine": Vector3(0, 1, 0.38), "chest": Vector3(0, 1, 0.62), "neck": Vector3(0, 1, 0.45), "arm": [Vector3(1, 0.0, 0.25), Vector3(1, -0.15, 0.35)], "fore": [Vector3(0.6, -0.1, 0.75), Vector3(0.55, -0.2, 0.8)],
			"thigh": [Vector3(0.1, -0.7, 0.85), Vector3(0.12, -0.55, 0.95)], "shin": [Vector3(0, -1, 0.05), Vector3(0, -1, -0.2)]},
	"land": {"spine": Vector3(0, 1, 0.75), "chest": Vector3(0, 0.85, 1), "neck": Vector3(0, 1, 0.55), "arm": [Vector3(0.65, -0.85, 0.3), Vector3(0.7, -0.75, 0.1)], "fore": [Vector3(0.3, -0.75, 0.75), Vector3(0.3, -0.8, 0.6)],
			"thigh": [Vector3(0.16, -0.35, 1), Vector3(0.18, -0.6, 0.9)], "shin": [Vector3(0, -1, -0.65), Vector3(0, -1, -0.95)]},
	"stagger": {"spine": Vector3(0, 0.95, 0.85), "chest": Vector3(0, 0.75, 1), "neck": Vector3(0, 1, 0.7), "arm": [Vector3(0.5, -0.9, 0.35), Vector3(0.55, -0.7, -0.65)], "fore": [Vector3(0.1, -0.7, 0.75), Vector3(0.2, -0.95, 0.1)],
			"thigh": [Vector3(0.08, -0.95, -0.15), Vector3(0.08, -0.45, 1)], "shin": [Vector3(0, -0.75, -0.95), Vector3(0, -1, -0.5)]},
	"up": {"hip": 0.98, "spine": Vector3(0, 1, 0.2), "chest": Vector3(0.05, 1, 0.12), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.45, -0.6, -0.5), Vector3(0.3, 0.7, 0.75)], "fore": [Vector3(0.1, -0.6, 0.5), Vector3(-0.1, 1, 0.35)],
			"thigh": [Vector3(0.05, -1, -0.3), Vector3(0.06, -0.15, 1)], "shin": [Vector3(0, -1, -0.35), Vector3(0, -1, -0.5)]},
	"tuck": {"hip": 1.0, "spine": Vector3(0, 0.75, 0.8), "chest": Vector3(0, 0.25, 1), "neck": Vector3(0, -0.15, 1), "arm": [Vector3(0.4, -0.75, 0.6), Vector3(0.4, -0.8, 0.45)], "fore": [Vector3(-0.1, -0.75, 0.6), Vector3(-0.1, -0.7, 0.7)],
			"thigh": [Vector3(0.14, 0.3, 1), Vector3(0.14, 0.12, 1)], "shin": [Vector3(0, -1, -0.5), Vector3(0, -1, -0.65)]},
	"unfold": {"hip": 1.0, "spine": Vector3(0, 0.9, 0.55), "chest": Vector3(0, 0.6, 0.9), "neck": Vector3(0, 0.6, 0.9), "arm": [Vector3(0.75, -0.7, 0.2), Vector3(0.75, -0.6, 0.35)], "fore": [Vector3(0.2, -0.8, 0.55), Vector3(0.2, -0.6, 0.75)],
			"thigh": [Vector3(0.12, -0.55, 0.85), Vector3(0.12, 0.1, 1)], "shin": [Vector3(0, -1, 0.1), Vector3(0, -0.9, -0.6)]},
	"open": {"hip": 1.0, "spine": Vector3(0, 1, 0.45), "chest": Vector3(0, 0.9, 0.75), "neck": Vector3(0, 1, 0.55), "arm": [Vector3(0.9, -0.45, 0.1), Vector3(0.9, -0.35, 0.2)], "fore": [Vector3(0.55, -0.45, 0.65), Vector3(0.55, -0.35, 0.7)],
			"thigh": [Vector3(0.12, -0.75, 0.8), Vector3(0.12, -0.85, 0.6)], "shin": [Vector3(0, -1, -0.3), Vector3(0, -1, -0.5)]},
	# --- the held poses of the slow motion
	"star": {"hip": 1.0, "spine": Vector3(-0.1, 1, 0.2), "chest": Vector3(-0.25, 1, 0.35), "neck": Vector3(0.1, 1, 0.45), "arm": [Vector3(0.8, -0.4, 0.55), Vector3(0.4, -0.85, 0.45)], "fore": [Vector3(-0.2, -0.6, 0.8), Vector3(-0.35, 0.1, 1)],
			"thigh": [Vector3(0.95, -0.4, 0.2), Vector3(0.35, -0.85, 0.45)], "shin": [Vector3(0.95, -0.45, -0.05), Vector3(0.1, -0.9, -0.65)]},
	"kneekick": {"hip": 1.0, "spine": Vector3(0.15, 1, -0.08), "chest": Vector3(0.2, 1, 0.15), "neck": Vector3(0, 1, 0.35), "arm": [Vector3(1, 0.0, -0.15), Vector3(0.55, -0.6, 0.7)], "fore": [Vector3(0.85, 0.35, 0.3), Vector3(-0.7, 0.3, 0.75)],
			"thigh": [Vector3(0.15, 0.3, 1), Vector3(0.2, -0.45, 0.85)], "shin": [Vector3(0.05, 0.12, 1), Vector3(0, -1, -0.6)]},
	"highkick": {"hip": 1.0, "spine": Vector3(0.1, 1, -0.35), "chest": Vector3(0.12, 1, -0.45), "neck": Vector3(0, 1, 0.35), "arm": [Vector3(0.75, 0.25, 0.6), Vector3(0.65, -0.4, -0.55)], "fore": [Vector3(0.15, 0.95, 0.35), Vector3(0.3, 0.1, 0.8)],
			"thigh": [Vector3(0.12, -1, -0.2), Vector3(0.1, 0.95, 0.8)], "shin": [Vector3(0, -1, -0.4), Vector3(0.05, 1, 0.5)]},
	"split": {"hip": 1.0, "spine": Vector3(0, 1, 0.35), "chest": Vector3(0, 0.9, 0.7), "neck": Vector3(0, 1, 0.4), "arm": [Vector3(1, -0.15, 0.1), Vector3(1, 0.05, 0.1)], "fore": [Vector3(0.75, -0.2, 0.6), Vector3(0.75, 0.25, 0.55)],
			"thigh": [Vector3(0.1, -0.1, 1), Vector3(0.1, -0.2, -1)], "shin": [Vector3(0, -0.2, 1), Vector3(0, 0.15, -1)]},
	# --- the vault (obstacle video 0:03): bends down sideways, a hand low on the box,
	# --- the legs pass at his left, he sits through and comes down on one leg
	"vdip": {"hip": 0.92, "spine": Vector3(-0.25, 1, 0.65), "chest": Vector3(-0.5, 0.65, 1), "neck": Vector3(-0.1, 0.8, 0.8), "arm": [Vector3(0.55, -0.55, -0.75), Vector3(0.15, -0.75, 0.8)], "fore": [Vector3(0.3, -0.7, 0.1), Vector3(0.0, -0.95, 0.45)],
			"thigh": [Vector3(0.12, -1, -0.3), Vector3(0.05, -0.75, 0.35)], "shin": [Vector3(0.05, -1, -0.45), Vector3(0, -0.6, -1)]},
	"vswing": {"hip": 1.0, "spine": Vector3(-0.6, 0.6, 0.65), "chest": Vector3(-0.85, 0.4, 0.7), "neck": Vector3(-0.35, 0.65, 0.95), "arm": [Vector3(0.75, 0.35, -0.45), Vector3(0.12, -1, 0.1)], "fore": [Vector3(0.15, 0.65, 0.45), Vector3(0.0, -1, 0.05)],
			"thigh": [Vector3(0.95, -0.15, 0.25), Vector3(-0.8, -0.35, 0.45)], "shin": [Vector3(0.75, -0.35, -0.6), Vector3(-0.55, -0.45, -0.75)]},
	"vsit": {"hip": 1.0, "spine": Vector3(-0.45, 1, -0.1), "chest": Vector3(-0.4, 1, 0.22), "neck": Vector3(0, 1, 0.45), "arm": [Vector3(0.65, 0.55, 0.35), Vector3(0.25, -0.95, -0.45)], "fore": [Vector3(-0.35, 0.8, 0.45), Vector3(0.05, -1, -0.15)],
			"thigh": [Vector3(0.6, 0.15, 0.85), Vector3(-0.4, 0.0, 0.95)], "shin": [Vector3(0.55, -0.5, 0.45), Vector3(-0.4, -0.75, 0.2)]},
	# --- Draft 22: a slide over it on the seat: the left palm on it, the legs shoot out ahead, he slides across and drops off
	"slup": {"hip": 1.0, "spine": Vector3(0.12, 1, 0.05), "chest": Vector3(0.12, 1, 0.3), "neck": Vector3(0, 1, 0.35), "arm": [Vector3(0.45, -0.8, 0.5), Vector3(0.6, -0.15, 0.5)], "fore": [Vector3(0.1, -1, 0.15), Vector3(-0.05, 0.35, 0.95)],
			"thigh": [Vector3(0.2, 0.25, 1), Vector3(0.1, -0.35, 1)], "shin": [Vector3(0, -0.7, 0.7), Vector3(0, -0.9, -0.3)]},
	"slsit": {"hip": 0.5, "spine": Vector3(0.22, 1, -0.55), "chest": Vector3(0.18, 1, -0.28), "neck": Vector3(-0.05, 1, 0.35), "arm": [Vector3(0.5, -0.85, -0.45), Vector3(0.7, -0.05, 0.6)], "fore": [Vector3(0.1, -1, -0.1), Vector3(-0.05, 0.5, 0.85)],
			"thigh": [Vector3(0.15, 0.12, 1), Vector3(0.12, 0.5, 1)], "shin": [Vector3(0, -0.02, 1), Vector3(0, -0.7, 0.75)]},
	"sldrop": {"hip": 0.84, "spine": Vector3(0, 1, 0.12), "chest": Vector3(0, 1, 0.4), "neck": Vector3(0, 1, 0.4), "arm": [Vector3(0.6, -0.6, -0.7), Vector3(0.75, -0.3, 0.45)], "fore": [Vector3(0.3, -0.9, -0.2), Vector3(0.15, 0.2, 0.95)],
			"thigh": [Vector3(0.12, -0.6, 0.85), Vector3(0.1, -0.3, 1)], "shin": [Vector3(0, -1, 0.3), Vector3(0, -1, -0.15)]},
	"vdrop": {"hip": 0.98, "spine": Vector3(-0.12, 1, 0.2), "chest": Vector3(-0.1, 1, 0.45), "neck": Vector3(0, 1, 0.45), "arm": [Vector3(0.75, -0.35, 0.45), Vector3(0.65, -0.75, -0.35)], "fore": [Vector3(0.2, -0.35, 0.85), Vector3(0.3, -0.8, 0.35)],
			"thigh": [Vector3(0.4, -0.05, 0.95), Vector3(0.05, -0.9, 0.4)], "shin": [Vector3(0.05, -1, -0.25), Vector3(0, -1, -0.1)]},
	"absorb": {"spine": Vector3(0, 1, 0.6), "chest": Vector3(0.05, 0.85, 0.95), "neck": Vector3(0, 1, 0.55), "arm": [Vector3(0.55, -0.85, 0.35), Vector3(0.55, -0.8, -0.45)], "fore": [Vector3(0.2, -0.75, 0.7), Vector3(0.3, -0.9, 0.3)],
			"thigh": [Vector3(0.12, -0.75, 0.25), Vector3(0.08, -0.6, 0.9)], "shin": [Vector3(0, -0.5, -1), Vector3(0, -1, -0.8)]},
	# --- the low jump: one knee over, the other leg folded to the side
	"hurdle": {"hip": 1.0, "spine": Vector3(0, 1, 0.55), "chest": Vector3(0, 0.85, 0.8), "neck": Vector3(0, 1, 0.55), "arm": [Vector3(0.45, -0.75, -0.7), Vector3(0.35, -0.45, 0.95)], "fore": [Vector3(0.25, -0.85, 0.1), Vector3(-0.35, -0.05, 1)],
			"thigh": [Vector3(0.05, 0.0, 1), Vector3(0.7, -0.45, 0.15)], "shin": [Vector3(0, -0.7, 0.55), Vector3(0.35, -0.35, -0.95)]},
	"hurdle2": {"hip": 0.98, "spine": Vector3(0, 1, 0.45), "chest": Vector3(0, 0.9, 0.7), "neck": Vector3(0, 1, 0.45), "arm": [Vector3(0.45, -0.8, 0.15), Vector3(0.45, -0.8, 0.1)], "fore": [Vector3(0.0, -0.45, 0.9), Vector3(0.0, -0.45, 0.9)],
			"thigh": [Vector3(0.05, -0.9, 0.35), Vector3(0.35, -0.1, 0.9)], "shin": [Vector3(0, -1, -0.05), Vector3(0.0, -0.75, -0.75)]},
	# --- rolling over the wall (Reference 1, 0:05.6): dive, a ball on its side, one hand down
	"rdive": {"hip": 0.98, "spine": Vector3(-0.3, 1, 0.55), "chest": Vector3(-0.45, 0.7, 0.9), "neck": Vector3(-0.1, 0.8, 0.7), "arm": [Vector3(0.7, -0.2, 0.65), Vector3(0.35, -0.6, 0.85)], "fore": [Vector3(0.2, -0.7, 0.7), Vector3(0.1, -0.9, 0.4)],
			"thigh": [Vector3(0.1, -0.8, 0.45), Vector3(0.05, -1, 0.1)], "shin": [Vector3(0, -0.7, -0.95), Vector3(0, -0.8, -0.85)]},
	"rball": {"hip": 1.0, "spine": Vector3(-0.1, 0.8, 0.75), "chest": Vector3(-0.2, 0.35, 1), "neck": Vector3(0, 0.4, 1), "arm": [Vector3(0.7, -0.5, 0.65), Vector3(0.8, 0.45, 0.45)], "fore": [Vector3(-0.3, -0.65, 0.7), Vector3(0.7, 0.8, 0.2)],
			"thigh": [Vector3(0.1, 0.25, 1), Vector3(0.1, 0.0, 1)], "shin": [Vector3(0, -0.95, -0.4), Vector3(0, -1, -0.65)]},
	"rlegs": {"hip": 1.0, "spine": Vector3(-0.1, 0.95, 0.5), "chest": Vector3(-0.15, 0.7, 0.85), "neck": Vector3(0, 0.6, 0.9), "arm": [Vector3(0.75, -0.55, 0.3), Vector3(0.6, 0.75, 0.3)], "fore": [Vector3(0.1, -0.7, 0.65), Vector3(0.35, 1, 0.15)],
			"thigh": [Vector3(0.1, -0.85, 0.65), Vector3(0.12, -0.35, 1)], "shin": [Vector3(0, -1, -0.1), Vector3(0, -1, -0.35)]},
	# --- the roll on the ground (Reference 1, 0:06.4)
	"fold": {"spine": Vector3(0, 0.25, 1), "chest": Vector3(-0.1, -0.45, 1), "neck": Vector3(0, -0.9, 0.5), "arm": [Vector3(0.45, -0.95, 0.35), Vector3(0.35, -0.95, 0.1)], "fore": [Vector3(-0.1, -0.9, 0.35), Vector3(-0.25, -0.8, 0.3)],
			"thigh": [Vector3(0.14, -0.85, 0.5), Vector3(0.14, -0.95, 0.25)], "shin": [Vector3(0, -1, -0.35), Vector3(0, -0.9, -0.55)]},
	"ball": {"spine": Vector3(0, 0.8, 0.85), "chest": Vector3(-0.1, 0.2, 1), "neck": Vector3(0, -0.45, 1), "arm": [Vector3(0.55, -0.4, 0.9), Vector3(0.25, -0.75, 0.75)], "fore": [Vector3(-0.35, -0.3, 0.85), Vector3(-0.45, -0.45, 0.7)],
			"thigh": [Vector3(0.22, 0.15, 1), Vector3(0.2, 0.42, 0.9)], "shin": [Vector3(0, -0.95, -0.1), Vector3(0, -1, -0.6)]},
	"sit": {"spine": Vector3(-0.15, 1, 0.35), "chest": Vector3(-0.1, 0.9, 0.7), "neck": Vector3(0, 1, 0.45), "arm": [Vector3(0.7, -0.75, -0.2), Vector3(0.7, -0.25, 0.75)], "fore": [Vector3(0.3, -1, 0.0), Vector3(0.1, 0.35, 0.95)],
			"thigh": [Vector3(0.45, 0.05, 0.9), Vector3(0.2, 0.25, 1)], "shin": [Vector3(-0.55, -0.55, -0.6), Vector3(0, -1, -0.45)]},
	"low": {"spine": Vector3(0, 1, 0.75), "chest": Vector3(0.05, 0.8, 1), "neck": Vector3(0, 1, 0.65), "arm": [Vector3(0.7, -0.85, 0.1), Vector3(0.7, -0.8, -0.3)], "fore": [Vector3(0.35, -0.9, 0.35), Vector3(0.4, -0.85, 0.25)],
			"thigh": [Vector3(0.15, -0.1, 1), Vector3(0.14, -0.95, 0.15)], "shin": [Vector3(0, -1, -0.5), Vector3(0, -0.45, -1)]},
	# --- up on a box and off (obstacle video 0:16.6)
	"climbon": {"hip": 1.0, "spine": Vector3(0, 1, 0.4), "chest": Vector3(0, 0.95, 0.65), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.85, -0.3, -0.35), Vector3(0.7, -0.15, 0.65)], "fore": [Vector3(0.6, -0.5, 0.4), Vector3(0.1, 0.35, 0.9)],
			"thigh": [Vector3(0.12, 0.4, 0.95), Vector3(0.08, -1, -0.1)], "shin": [Vector3(0, -1, -0.2), Vector3(0, -1, -0.7)]},
	"perch": {"spine": Vector3(0, 0.95, 0.75), "chest": Vector3(0, 0.75, 1), "neck": Vector3(0, 1, 0.5), "arm": [Vector3(0.85, -0.6, 0.25), Vector3(0.75, -0.25, 0.7)], "fore": [Vector3(0.5, -0.6, 0.6), Vector3(0.35, -0.1, 0.95)],
			"thigh": [Vector3(0.2, 0.2, 1), Vector3(0.25, -0.1, 1)], "shin": [Vector3(0, -1, -0.55), Vector3(0, -0.9, -0.85)]},
	"stepoff": {"hip": 0.98, "spine": Vector3(0, 1, 0.2), "chest": Vector3(0, 1, 0.42), "neck": Vector3(0, 1, 0.55), "arm": [Vector3(0.75, -0.55, -0.3), Vector3(0.65, -0.35, 0.65)], "fore": [Vector3(0.45, -0.7, 0.4), Vector3(0.1, -0.1, 1)],
			"thigh": [Vector3(0.08, -0.6, 0.15), Vector3(0.08, -0.25, 1)], "shin": [Vector3(0, -0.75, -0.9), Vector3(0, -0.85, 0.35)]},
	# --- on a wall (climb video 2): close to it, one arm and one knee after the other
	"wall1": {"hip": 1.0, "spine": Vector3(0, 1, 0.1), "chest": Vector3(0, 1, 0.02), "neck": Vector3(0, 1, -0.45), "arm": [Vector3(0.45, 0.65, 0.75), Vector3(0.5, -0.5, 0.65)], "fore": [Vector3(0, 0.95, 0.5), Vector3(0.05, 0.65, 0.8)],
			"thigh": [Vector3(0.1, 0.25, 1), Vector3(0.08, -1, 0.0)], "shin": [Vector3(0, -1, 0.35), Vector3(0, -1, -0.45)]},
	"hang": {"hip": 1.0, "spine": Vector3(0, 1, 0.12), "chest": Vector3(0, 1, -0.05), "neck": Vector3(0, 1, -0.35), "arm": [Vector3(0.22, 1, 0.3), Vector3(0.22, 1, 0.3)], "fore": [Vector3(-0.05, 1, 0.12), Vector3(-0.05, 1, 0.12)],
			"thigh": [Vector3(0.16, -0.75, 0.6), Vector3(0.1, -1, 0.15)], "shin": [Vector3(0.03, -1, -0.15), Vector3(0, -1, -0.3)]},
	"slam": {"hip": 1.0, "spine": Vector3(0, 1, 0.25), "chest": Vector3(0, 1, 0.05), "neck": Vector3(0, 1, -0.1), "arm": [Vector3(0.35, 1, 0.45), Vector3(0.35, 1, 0.45)], "fore": [Vector3(-0.1, 1, 0.2), Vector3(-0.1, 1, 0.2)],
			"thigh": [Vector3(0.18, -0.1, 1), Vector3(0.14, -0.7, 0.7)], "shin": [Vector3(0, -1, 0.0), Vector3(0, -1, -0.25)]},
	"pull": {"hip": 1.0, "spine": Vector3(-0.12, 1, 0.2), "chest": Vector3(-0.15, 1, 0.3), "neck": Vector3(0, 1, 0), "arm": [Vector3(0.85, 0.15, 0.4), Vector3(0.6, -0.45, 0.55)], "fore": [Vector3(-0.35, 0.65, 0.55), Vector3(-0.1, 0.85, 0.45)],
			"thigh": [Vector3(0.65, 0.05, 0.75), Vector3(0.08, -1, 0.05)], "shin": [Vector3(-0.1, -1, 0.05), Vector3(0, -1, -0.45)]},
	"press": {"hip": 1.0, "spine": Vector3(-0.1, 0.85, 0.7), "chest": Vector3(-0.1, 0.65, 0.95), "neck": Vector3(0, 1, 0.55), "arm": [Vector3(0.6, -0.75, -0.1), Vector3(0.35, -1, 0.15)], "fore": [Vector3(-0.15, -0.9, 0.45), Vector3(0, -1, 0.25)],
			"thigh": [Vector3(0.6, 0.15, 0.85), Vector3(0.06, -1, -0.2)], "shin": [Vector3(-0.1, -1, -0.35), Vector3(0, -1, -0.45)]},
	"squat": {"hip": 0.56, "spine": Vector3(0, 1, 0.65), "chest": Vector3(0, 0.8, 0.95), "neck": Vector3(0, 1, 0.15), "arm": [Vector3(0.35, -0.9, 0.45), Vector3(0.35, -0.8, 0.6)], "fore": [Vector3(0, -0.85, 0.5), Vector3(-0.05, -0.7, 0.7)],
			"thigh": [Vector3(0.25, 0.2, 1), Vector3(0.2, -0.25, 1)], "shin": [Vector3(0, -1, -0.5), Vector3(0, -0.95, -0.75)]},
	"rise": {"spine": Vector3(0, 1, 0.22), "chest": Vector3(0, 1, 0.25), "neck": Vector3(0, 1, -0.1), "arm": [Vector3(0.45, -0.75, 0.55), Vector3(0.35, -1, 0.15)], "fore": [Vector3(0, 0.45, 0.9), Vector3(0.05, -0.8, 0.55)],
			"thigh": [Vector3(0.1, -0.9, 0.5), Vector3(0.1, -1, 0.12)], "shin": [Vector3(0, -1, -0.45), Vector3(0, -1, -0.2)]},
	"coil": {"spine": Vector3(0, 1, 0.45), "chest": Vector3(0, 1, 0.35), "neck": Vector3(0, 1, -0.55), "arm": [Vector3(0.35, 0.45, 0.85), Vector3(0.4, -0.95, -0.35)], "fore": [Vector3(0, 0.95, 0.35), Vector3(0.05, -0.85, 0.45)],
			"thigh": [Vector3(0.14, -0.7, 0.75), Vector3(0.12, -0.8, 0.6)], "shin": [Vector3(0, -1, -0.75), Vector3(0, -1, -0.65)]},
	"onehand": {"hip": 1.0, "spine": Vector3(-0.08, 1, 0.05), "chest": Vector3(-0.18, 1, -0.02), "neck": Vector3(0.1, 1, -0.45), "arm": [Vector3(0.15, 1, 0.22), Vector3(0.5, 0.25, 0.85)], "fore": [Vector3(0, 1, 0.12), Vector3(0.05, 0.95, 0.45)],
			"thigh": [Vector3(0.08, -1, 0.05), Vector3(0.12, -0.85, 0.5)], "shin": [Vector3(0, -1, -0.35), Vector3(0, -0.9, -0.7)]},
	"stretch": {"hip": 1.0, "spine": Vector3(0, 1, 0.06), "chest": Vector3(0, 1, -0.05), "neck": Vector3(0, 1, -0.4), "arm": [Vector3(0.2, 1, 0.3), Vector3(0.25, 0.8, 0.6)], "fore": [Vector3(0, 1, 0.15), Vector3(0, 1, 0.3)],
			"thigh": [Vector3(0.05, -1, -0.05), Vector3(0.08, -0.7, 0.7)], "shin": [Vector3(0, -1, -0.4), Vector3(0, -1, -0.55)]},
	"shim": {"hip": 1.0, "spine": Vector3(0.1, 1, 0.1), "chest": Vector3(0.18, 1, 0), "neck": Vector3(0.4, 1, -0.25), "arm": [Vector3(0.7, 1, 0.3), Vector3(0.1, 1, 0.3)], "fore": [Vector3(0.1, 1, 0.12), Vector3(-0.25, 1, 0.12)],
			"thigh": [Vector3(0.6, -0.8, 0.5), Vector3(-0.05, -1, 0.2)], "shin": [Vector3(0.05, -1, -0.2), Vector3(-0.2, -1, -0.35)]},
	"windup": {"hip": 1.0, "spine": Vector3(-0.25, 1, 0.2), "chest": Vector3(-0.2, 1, 0.12), "neck": Vector3(0.65, 1, -0.1), "arm": [Vector3(0.45, 0.8, 0.55), Vector3(0.6, 0.45, 0.6)], "fore": [Vector3(-0.1, 1, 0.3), Vector3(-0.15, 1, 0.3)],
			"thigh": [Vector3(-0.15, -0.6, 0.85), Vector3(0.65, -0.35, 0.8)], "shin": [Vector3(-0.35, -1, 0.0), Vector3(0.1, -1, -0.1)]},
	"fling": {"hip": 1.0, "spine": Vector3(0.45, 1, 0.08), "chest": Vector3(0.75, 1, 0.05), "neck": Vector3(0.7, 1, -0.2), "arm": [Vector3(0.75, 1, 0.3), Vector3(0.8, -0.1, 0.4)], "fore": [Vector3(0.45, 1, 0.15), Vector3(0.45, 0.55, 0.55)],
			"thigh": [Vector3(0.35, -0.55, 0.85), Vector3(0.7, -0.9, 0.0)], "shin": [Vector3(0.05, -1, -0.4), Vector3(0.55, -0.9, -0.65)]},
	"swing": {"hip": 1.0, "spine": Vector3(-0.3, 1, 0.12), "chest": Vector3(-0.12, 1, 0), "neck": Vector3(0, 1, -0.35), "arm": [Vector3(0.1, 1, 0.3), Vector3(0.42, 1, 0.3)], "fore": [Vector3(-0.15, 1, 0.12), Vector3(0.05, 1, 0.12)],
			"thigh": [Vector3(0.6, -0.8, 0.45), Vector3(-0.35, -0.9, 0.35)], "shin": [Vector3(0.55, -0.9, -0.25), Vector3(-0.5, -0.9, -0.3)]},
	"pipe": {"hip": 1.0, "spine": Vector3(0.06, 1, 0.15), "chest": Vector3(0.12, 1, 0.02), "neck": Vector3(0, 1, -0.35), "arm": [Vector3(0.1, 1, 0.45), Vector3(0.45, -0.15, 0.85)], "fore": [Vector3(-0.25, 1, 0.2), Vector3(-0.6, 0.6, 0.5)],
			"thigh": [Vector3(0.45, -0.7, 0.65), Vector3(0.5, 0.15, 0.8)], "shin": [Vector3(-0.35, -1, 0.0), Vector3(-0.4, -1, 0.05)]},
	# --- from the anime video: the flat dive over a box, lying over an edge, a hand on the ground
	"super": {"hip": 1.0, "spine": Vector3(0, 1, -0.05), "chest": Vector3(0, 1, -0.2), "neck": Vector3(0, 1, -0.5), "arm": [Vector3(0.3, 1, 0.45), Vector3(0.3, 1, 0.55)], "fore": [Vector3(0.05, 1, 0.3), Vector3(0.05, 1, 0.35)],
			"thigh": [Vector3(0.12, -1, -0.1), Vector3(0.14, -1, 0.2)], "shin": [Vector3(0, -1, -0.3), Vector3(0, -1, -0.6)]},
	"press2": {"hip": 1.0, "spine": Vector3(0, 0.95, 0.4), "chest": Vector3(0, 0.8, 0.7), "neck": Vector3(0, 1, -0.1), "arm": [Vector3(0.3, -0.45, 1), Vector3(0.3, -0.45, 1)], "fore": [Vector3(0.0, -0.6, 1), Vector3(0.0, -0.6, 1)],
			"thigh": [Vector3(0.22, 0.05, 1), Vector3(0.22, -0.1, 1)], "shin": [Vector3(0, -1, -0.35), Vector3(0, -1, -0.45)]},
	"through": {"hip": 1.0, "spine": Vector3(0, 1, 0.25), "chest": Vector3(0, 0.95, 0.6), "neck": Vector3(0, 1, 0.4), "arm": [Vector3(0.6, -0.85, -0.35), Vector3(0.6, -0.8, -0.5)], "fore": [Vector3(0.3, -0.9, 0.2), Vector3(0.3, -0.9, 0.1)],
			"thigh": [Vector3(0.12, 0.05, 1), Vector3(0.12, -0.55, 0.8)], "shin": [Vector3(0, -0.8, 0.5), Vector3(0, -1, -0.35)]},
	"lie": {"spine": Vector3(0, 1, 0.12), "chest": Vector3(0, 1, 0.25), "neck": Vector3(0, 1, 0.35), "arm": [Vector3(0.35, -0.8, 0.55), Vector3(0.3, -0.7, 0.65)], "fore": [Vector3(-0.6, 0.35, 0.7), Vector3(-0.6, 0.2, 0.75)],
			"thigh": [Vector3(0.1, -1, 0.35), Vector3(0.08, -1, 0.1)], "shin": [Vector3(0, -1, -0.35), Vector3(0, -1, -0.2)]},
	"touch": {"spine": Vector3(-0.15, 0.9, 0.9), "chest": Vector3(-0.3, 0.45, 1), "neck": Vector3(0, 0.9, 0.8), "arm": [Vector3(0.8, 0.1, -0.7), Vector3(0.25, -1, 0.45)], "fore": [Vector3(0.6, 0.25, -0.5), Vector3(0.0, -1, 0.2)],
			"thigh": [Vector3(0.3, 0.05, 1), Vector3(0.25, -0.55, 0.75)], "shin": [Vector3(0, -1, -0.45), Vector3(0, -0.35, -1)]},
	# --- weight, from the 3D video: sinking before a jump, shot out in one line, hands first,
	# --- the belly on the edge with a leg hooked up, three points on the ground
	"load": {"spine": Vector3(0, 0.9, 0.85), "chest": Vector3(0, 0.7, 1), "neck": Vector3(0, 1, 0.45), "arm": [Vector3(0.4, -0.35, -1), Vector3(0.4, -0.45, -1)], "fore": [Vector3(0.15, -0.6, -0.75), Vector3(0.15, -0.65, -0.65)],
			"thigh": [Vector3(0.12, -0.5, 1), Vector3(0.12, -0.75, 0.6)], "shin": [Vector3(0, -1, -0.75), Vector3(0, -0.7, -1)]},
	"shot": {"hip": 1.02, "spine": Vector3(0, 1, 0.5), "chest": Vector3(0, 1, 0.5), "neck": Vector3(0, 1, 0.25), "arm": [Vector3(0.3, 0.75, 1), Vector3(0.35, 0.6, 1)], "fore": [Vector3(0.05, 0.6, 1), Vector3(0.05, 0.5, 1)],
			"thigh": [Vector3(0.06, -1, -0.35), Vector3(0.06, -1, -0.65)], "shin": [Vector3(0, -1, -0.5), Vector3(0, -1, -0.8)]},
	"catch": {"spine": Vector3(0, 1, 0.15), "chest": Vector3(0, 0.95, 0.45), "neck": Vector3(0, 0.75, 0.9), "arm": [Vector3(0.45, 0.8, 0.7), Vector3(0.45, 0.8, 0.7)], "fore": [Vector3(-0.1, 1, 0.35), Vector3(-0.1, 1, 0.35)],
			"thigh": [Vector3(0.1, -1, 0.25), Vector3(0.1, -0.9, 0.55)], "shin": [Vector3(0, -1, -0.4), Vector3(0, -1, -0.7)]},
	"sag": {"hip": 1.0, "spine": Vector3(0.03, 1, 0.05), "chest": Vector3(0, 1, -0.1), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.16, 1, 0.2), Vector3(0.16, 1, 0.2)], "fore": [Vector3(-0.03, 1, 0.08), Vector3(-0.03, 1, 0.08)],
			"thigh": [Vector3(0.1, -1, 0.1), Vector3(0.1, -1, 0.3)], "shin": [Vector3(0, -1, -0.1), Vector3(0, -1, -0.45)]},
	"belly": {"hip": 1.0, "spine": Vector3(-0.15, 0.55, 0.95), "chest": Vector3(-0.2, 0.05, 1), "neck": Vector3(0, 0.15, 1), "arm": [Vector3(0.85, -0.4, 0.35), Vector3(0.75, -0.5, 0.45)], "fore": [Vector3(-0.15, -1, 0.35), Vector3(-0.1, -1, 0.35)],
			"thigh": [Vector3(1, 0.25, 0.35), Vector3(0.08, -1, -0.15)], "shin": [Vector3(0.35, -0.65, 0.1), Vector3(0, -1, -0.45)]},
	"hero": {"spine": Vector3(-0.3, 0.85, 0.85), "chest": Vector3(-0.45, 0.4, 1), "neck": Vector3(0.2, 0.9, 0.7), "arm": [Vector3(1, 0.55, -0.45), Vector3(0.2, -1, 0.35)], "fore": [Vector3(0.9, 0.45, -0.35), Vector3(0.0, -1, 0.1)],
			"thigh": [Vector3(1, -0.5, -0.1), Vector3(0.25, 0.0, 1)], "shin": [Vector3(1, -0.6, -0.15), Vector3(0, -1, -0.4)]},
	# --- anime, the first four seconds: legs out over a crate, round on one hand, a foot on the wall
	"sidev": {"hip": 1.0, "spine": Vector3(0.35, 0.45, 1), "chest": Vector3(0.45, 0.15, 1), "neck": Vector3(0, 0.55, 1), "arm": [Vector3(0.3, -1, 0.25), Vector3(1, 0.1, -0.2)], "fore": [Vector3(0.0, -1, 0.1), Vector3(0.8, 0.2, 0.4)],
			"thigh": [Vector3(-0.75, -0.35, -0.35), Vector3(1, 0.05, -0.25)], "shin": [Vector3(-0.75, -0.4, -0.55), Vector3(1, -0.15, -0.4)]},
	"boxc": {"hip": 0.75, "spine": Vector3(0.2, 0.6, 1), "chest": Vector3(0.3, 0.3, 1), "neck": Vector3(0, 0.7, 1), "arm": [Vector3(0.3, -1, 0.3), Vector3(0.9, 0.75, -0.2)], "fore": [Vector3(0.0, -1, 0.1), Vector3(0.75, 0.75, 0.2)],
			"thigh": [Vector3(0.3, 0.25, 1), Vector3(0.4, 0.1, 1)], "shin": [Vector3(0, -1, -0.65), Vector3(0.05, -1, -0.75)]},
	"spinup": {"hip": 0.95, "spine": Vector3(0.3, 0.7, 0.8), "chest": Vector3(0.35, 0.35, 1), "neck": Vector3(0, 0.3, 1), "arm": [Vector3(0.35, -1, 0.1), Vector3(0.45, 1, 0.1)], "fore": [Vector3(0.1, -1, 0.15), Vector3(0.15, 1, 0.25)],
			"thigh": [Vector3(0.2, 0.45, 1), Vector3(0.3, 0.2, 1)], "shin": [Vector3(0, -0.8, -0.8), Vector3(0.1, -0.9, -0.7)]},
	"spinhigh": {"toes": true, "hip": 1.0, "spine": Vector3(0.7, 0.5, 0.6), "chest": Vector3(0.6, 0.35, 0.8), "neck": Vector3(0, 0.5, 1), "arm": [Vector3(0.25, -1, 0.2), Vector3(0.25, 1, -0.05)], "fore": [Vector3(0.05, -1, 0.1), Vector3(0.1, 1, 0.05)],
			"thigh": [Vector3(-1, 0.0, -0.12), Vector3(1, 0.04, -0.12)], "shin": [Vector3(-1, 0.0, -0.12), Vector3(1, 0.04, -0.12)]},
	"spinlow": {"toes": true, "hip": 1.0, "spine": Vector3(0.6, 0.2, 0.8), "chest": Vector3(0.45, 0.0, 1), "neck": Vector3(0, -0.6, 1), "arm": [Vector3(0.1, -1, 0.4), Vector3(0.35, 1, -0.35)], "fore": [Vector3(0.0, -1, 0.2), Vector3(0.2, 1, -0.1)],
			"thigh": [Vector3(-1, 0.0, -0.12), Vector3(1, 0.04, -0.12)], "shin": [Vector3(-1, 0.0, -0.12), Vector3(1, 0.04, -0.12)]},
	"spindrop": {"hip": 1.0, "spine": Vector3(0, 0.4, 1), "chest": Vector3(0, -0.05, 1), "neck": Vector3(0, -0.7, 0.8), "arm": [Vector3(0.45, -0.8, 0.6), Vector3(0.45, -0.7, 0.7)], "fore": [Vector3(-0.2, -1, 0.35), Vector3(-0.2, -1, 0.35)],
			"thigh": [Vector3(0.25, 0.45, 1), Vector3(0.25, 0.3, 1)], "shin": [Vector3(0, -1, -0.8), Vector3(0, -1, -0.8)]},
	"spinflat": {"toes": true, "hip": 1.0, "spine": Vector3(0.7, 0.3, 0.7), "chest": Vector3(0.6, 0.15, 0.9), "neck": Vector3(0, 0.3, 1), "arm": [Vector3(0.3, -1, 0.25), Vector3(0.8, 0.6, -0.2)], "fore": [Vector3(0.0, -1, 0.1), Vector3(0.6, 0.8, 0.1)],
			"thigh": [Vector3(-1, 0.0, -0.12), Vector3(1, 0.04, -0.12)], "shin": [Vector3(-1, 0.0, -0.12), Vector3(1, 0.04, -0.12)]},
	"clock": {"toes": true, "hip": 1.0, "spine": Vector3(0, 1, 0.02), "chest": Vector3(0, 1, 0.05), "neck": Vector3(0, 1, 0.25), "arm": [Vector3(1, 0.75, -0.05), Vector3(1, 0.75, -0.05)], "fore": [Vector3(0.6, 1, 0.3), Vector3(0.6, 1, 0.3)],
			"thigh": [Vector3(0.04, -1, 0.05), Vector3(0.04, -1, 0.05)], "shin": [Vector3(0.0, -1, 0.0), Vector3(0.0, -1, 0.0)]},
	"spinwrap": {"hip": 0.95, "spine": Vector3(0.1, 0.8, 0.7), "chest": Vector3(0.15, 0.5, 1), "neck": Vector3(0, 0.3, 1), "arm": [Vector3(0.45, 1, 0.35), Vector3(0.35, -0.35, 1)], "fore": [Vector3(-0.9, 0.35, 0.5), Vector3(-0.8, -0.2, 0.6)],
			"thigh": [Vector3(0.2, 0.3, 1), Vector3(0.25, 0.0, 1)], "shin": [Vector3(0, -1, -0.7), Vector3(0, -1, -0.75)]},
	"spinout": {"spine": Vector3(0, 1, 0.5), "chest": Vector3(-0.1, 1, 0.65), "neck": Vector3(0, 0.9, 0.7), "arm": [Vector3(1, 0.1, 0.45), Vector3(0.6, -0.8, -0.5)], "fore": [Vector3(0.7, 0.15, 0.7), Vector3(0.1, -0.6, 0.8)],
			"thigh": [Vector3(0.1, -0.45, 1), Vector3(0.1, -1, 0.0)], "shin": [Vector3(0, -1, -0.25), Vector3(0, -1, -0.7)]},
	"wallfoot": {"hip": 1.0, "spine": Vector3(-0.35, 1, 0.45), "chest": Vector3(-0.35, 0.95, 0.6), "neck": Vector3(-0.2, 1, 0.1), "arm": [Vector3(0.9, 0.35, -0.3), Vector3(0.75, -0.45, 0.5)], "fore": [Vector3(0.75, 0.6, 0.25), Vector3(0.3, 0.2, 0.9)],
			"thigh": [Vector3(0.95, -0.5, 0.3), Vector3(0.1, -0.05, 1)], "shin": [Vector3(0.45, -1, -0.35), Vector3(0, -1, -0.7)]},
	"flyup": {"hip": 1.0, "spine": Vector3(-0.15, 1, 0.1), "chest": Vector3(-0.1, 1, -0.05), "neck": Vector3(0, 1, -0.4), "arm": [Vector3(0.25, 1, 0.35), Vector3(0.3, 1, 0.45)], "fore": [Vector3(0.0, 1, 0.25), Vector3(0.0, 1, 0.3)],
			"thigh": [Vector3(0.55, -1, 0.1), Vector3(0.1, -0.45, 1)], "shin": [Vector3(0.3, -1, -0.35), Vector3(0, -1, -0.85)]},
	"brace": {"spine": Vector3(0, 1, 0.55), "chest": Vector3(0, 0.95, 0.8), "neck": Vector3(0, 0.7, 1), "arm": [Vector3(1, -0.1, 0.25), Vector3(1, 0.0, 0.1)], "fore": [Vector3(0.75, -0.4, 0.5), Vector3(0.8, -0.35, 0.4)],
			"thigh": [Vector3(0.45, -0.35, 1), Vector3(0.45, -0.5, 0.95)], "shin": [Vector3(0.05, -1, -0.7), Vector3(0.05, -1, -0.85)]},
	# --- into the hotel's pool, and in it (y = towards his head, he lies in the water)
	"pencil": {"toes": true, "hip": 1.0, "spine": Vector3(0, 1, 0), "chest": Vector3(0, 1, 0), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.2, -1, 0.0), Vector3(0.2, -1, 0.0)], "fore": [Vector3(-0.08, -1, 0.06), Vector3(-0.08, -1, 0.06)],
			"thigh": [Vector3(0.0, -1, 0.0), Vector3(0.0, -1, 0.0)], "shin": [Vector3(0, -1, 0), Vector3(0, -1, 0)]},
	"glide": {"toes": true, "hip": 1.0, "spine": Vector3(0, 1, 0.02), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0, 1, -0.25), "arm": [Vector3(0.12, 1, 0.06), Vector3(0.12, 1, 0.06)], "fore": [Vector3(-0.12, 1, 0.04), Vector3(-0.12, 1, 0.04)],
			"thigh": [Vector3(0.05, -1, 0.02), Vector3(0.05, -1, 0.02)], "shin": [Vector3(0, -1, -0.04), Vector3(0, -1, -0.04)]},
	"strokeout": {"toes": true, "hip": 1.0, "spine": Vector3(0, 1, -0.04), "chest": Vector3(0, 1, -0.1), "neck": Vector3(0, 1, -0.5), "arm": [Vector3(1, 0.35, 0.15), Vector3(1, 0.35, 0.15)], "fore": [Vector3(0.7, 0.2, 0.6), Vector3(0.7, 0.2, 0.6)],
			"thigh": [Vector3(0.05, -1, 0.02), Vector3(0.05, -1, 0.02)], "shin": [Vector3(0, -1, -0.04), Vector3(0, -1, -0.04)]},
	"strokein": {"hip": 1.0, "spine": Vector3(0, 1, 0.05), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0, 1, -0.55), "arm": [Vector3(0.5, -0.8, 0.35), Vector3(0.5, -0.8, 0.35)], "fore": [Vector3(-0.35, 0.25, 0.9), Vector3(-0.35, 0.25, 0.9)],
			"thigh": [Vector3(0.35, -0.8, 0.5), Vector3(0.35, -0.8, 0.5)], "shin": [Vector3(0.15, -0.5, -0.9), Vector3(0.15, -0.5, -0.9)]},
	"frog": {"hip": 1.0, "spine": Vector3(0, 1, 0.08), "chest": Vector3(0, 1, 0.05), "neck": Vector3(0, 1, -0.3), "arm": [Vector3(0.3, 0.55, 0.65), Vector3(0.3, 0.55, 0.65)], "fore": [Vector3(-0.15, 1, 0.25), Vector3(-0.15, 1, 0.25)],
			"thigh": [Vector3(0.8, -0.7, 0.35), Vector3(0.8, -0.7, 0.35)], "shin": [Vector3(0.55, -0.85, -0.35), Vector3(0.55, -0.85, -0.35)]},
	"amazed": {"spine": Vector3(0, 1, -0.16), "chest": Vector3(0, 1, -0.2), "neck": Vector3(0, 1, -0.1), "arm": [Vector3(0.9, 0.55, 0.35), Vector3(0.75, 0.7, 0.4)], "fore": [Vector3(0.25, 1, 0.2), Vector3(0.1, 1, 0.1)],
			"thigh": [Vector3(0.16, -1, 0.25), Vector3(0.16, -1, -0.2)], "shin": [Vector3(0, -1, -0.2), Vector3(0, -1, -0.25)]},
	"headgrab": {"spine": Vector3(0, 1, 0.08), "chest": Vector3(0, 1, 0.12), "neck": Vector3(0, 1, 0.15), "arm": [Vector3(0.95, 0.35, 0.3), Vector3(0.95, 0.35, 0.3)], "fore": [Vector3(-0.8, 0.75, -0.1), Vector3(-0.8, 0.75, -0.1)],
			"thigh": [Vector3(0.16, -1, 0.15), Vector3(0.16, -1, -0.1)], "shin": [Vector3(0, -1, -0.15), Vector3(0, -1, -0.15)]},
	# --- people in the street (D19Street): waving at an auto, giving up, a fist
	"calla": {"spine": Vector3(0.04, 1, 0.08), "chest": Vector3(0.12, 1, 0.1), "neck": Vector3(0, 1, 0.06), "arm": [Vector3(0.22, -1, 0.05), Vector3(0.55, 0.9, 0.35)], "fore": [Vector3(0.05, -1, 0.3), Vector3(0.6, 1, 0.25)],
			"thigh": [Vector3(0.12, -1, 0.12), Vector3(0.12, -1, -0.05)], "shin": [Vector3(0, -1, -0.08), Vector3(0, -1, -0.08)]},
	"callb": {"spine": Vector3(0.02, 1, 0.12), "chest": Vector3(0.08, 1, 0.16), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.25, -1, 0.1), Vector3(0.6, 0.75, 0.5)], "fore": [Vector3(0.05, -1, 0.35), Vector3(-0.45, 1, 0.4)],
			"thigh": [Vector3(0.12, -1, 0.16), Vector3(0.12, -1, -0.08)], "shin": [Vector3(0, -1, -0.12), Vector3(0, -1, -0.12)]},
	"giveup": {"spine": Vector3(0, 1, -0.02), "chest": Vector3(0, 1, 0.04), "neck": Vector3(0.12, 1, 0.1), "arm": [Vector3(0.6, -1, 0.15), Vector3(0.6, -1, 0.15)], "fore": [Vector3(0.7, 0.1, 0.75), Vector3(0.7, 0.1, 0.75)],
			"thigh": [Vector3(0.12, -1, 0.08), Vector3(0.12, -1, -0.05)], "shin": [Vector3(0, -1, -0.06), Vector3(0, -1, -0.06)]},
	"fist": {"spine": Vector3(0, 1, 0.2), "chest": Vector3(0.1, 1, 0.28), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.4, -1, -0.15), Vector3(0.5, 0.35, 0.85)], "fore": [Vector3(0.1, -0.9, 0.5), Vector3(-0.1, 1, 0.3)],
			"thigh": [Vector3(0.14, -1, 0.35), Vector3(0.12, -1, -0.25)], "shin": [Vector3(0, -1, -0.15), Vector3(0, -1, -0.2)]},
	# --- glass, the edge, weapons, the enemy
	"cover": {"hip": 1.0, "spine": Vector3(-0.1, 1, 0.45), "chest": Vector3(-0.15, 0.75, 0.9), "neck": Vector3(0, 0.35, 1), "arm": [Vector3(0.45, 0.25, 1), Vector3(0.4, 0.05, 1)], "fore": [Vector3(-0.85, 0.75, 0.1), Vector3(-0.8, 0.5, 0.15)],
			"thigh": [Vector3(0.12, 0.2, 1), Vector3(0.12, -0.45, 0.75)], "shin": [Vector3(0, -1, -0.45), Vector3(0, -0.6, -1)]},
	"peer": {"spine": Vector3(0, 1, 0.75), "chest": Vector3(0, 0.75, 1), "neck": Vector3(0, 0.3, 1), "arm": [Vector3(0.45, -1, 0.75), Vector3(0.45, -1, 0.75)], "fore": [Vector3(0, -0.75, 0.75), Vector3(0, -0.75, 0.75)],
			"thigh": [Vector3(0.1, -1, 0.2), Vector3(0.1, -1, -0.3)], "shin": [Vector3(0, -1, -0.05), Vector3(0, -1, -0.15)]},
	"glance": {"spine": Vector3(0, 1, 0.05), "neck": Vector3(-1, 1, -0.2), "arm": [Vector3(0.3, -1, 0.1), Vector3(0.5, -0.4, 0.7)], "fore": [Vector3(0, -1, 0.35), Vector3(0.3, 0.2, 1)],
			"thigh": [Vector3(0.12, -1, 0.1), Vector3(0.12, -1, -0.1)], "shin": [Vector3(0, -1, -0.05), Vector3(0, -1, -0.1)]},
	"bend": {"spine": Vector3(-0.1, 0.6, 0.9), "chest": Vector3(-0.15, 0.1, 1), "neck": Vector3(0, 0.2, 1), "arm": [Vector3(0.4, -0.8, 0.2), Vector3(0.1, -1, 0.45)], "fore": [Vector3(-0.1, -0.7, 0.7), Vector3(0, -1, 0.25)],
			"thigh": [Vector3(0.15, -0.55, 1), Vector3(0.15, -0.9, 0.35)], "shin": [Vector3(0, -1, -0.55), Vector3(0, -0.8, -0.9)]},
	"armed": {"spine": Vector3(0, 1, 0.18), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.45, -1, 0.25), Vector3(0.6, -0.45, 0.35)], "fore": [Vector3(0, -0.3, 1), Vector3(0.15, 0.6, 0.9)],
			"thigh": [Vector3(0.18, -1, 0.4), Vector3(0.2, -1, -0.2)], "shin": [Vector3(0, -1, -0.2), Vector3(0, -1, -0.35)]},
	"seized": {"spine": Vector3(0, 1, -0.3), "neck": Vector3(0, 1, -0.4), "arm": [Vector3(1, 0.2, -0.2), Vector3(1, 0.2, -0.2)], "fore": [Vector3(0.6, 0.7, 0.4), Vector3(0.6, 0.7, 0.4)],
			"thigh": [Vector3(0.12, -0.8, 0.7), Vector3(0.12, -1, 0.1)], "shin": [Vector3(0, -1, -0.1), Vector3(0, -1, -0.3)]},
	"flail": {"hip": 1.0, "spine": Vector3(0, 1, -0.2), "chest": Vector3(0.1, 1, 0.1), "neck": Vector3(0, 1, -0.3), "arm": [Vector3(1, 0.7, 0.3), Vector3(0.9, -0.2, 0.7)], "fore": [Vector3(0.5, 1, 0.4), Vector3(0.7, 0.8, 0.3)],
			"thigh": [Vector3(0.25, -0.4, 1), Vector3(0.3, -1, -0.4)], "shin": [Vector3(0, -1, -0.2), Vector3(0, -0.7, -1)]},
	"heave": {"spine": Vector3(0, 1, 0.5), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.2, 0.25, 1), Vector3(0.2, 0.25, 1)], "fore": [Vector3(0, 0.2, 1), Vector3(0, 0.2, 1)],
			"thigh": [Vector3(0.12, -0.7, 0.9), Vector3(0.12, -1, -0.6)], "shin": [Vector3(0, -1, -0.3), Vector3(0, -1, -0.5)]},
	"grabbing": {"spine": Vector3(0, 1, 0.25), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.35, -0.35, 1), Vector3(0.35, -0.35, 1)], "fore": [Vector3(-0.15, 0.15, 1), Vector3(-0.15, 0.15, 1)],
			"thigh": [Vector3(0.12, -1, 0.5), Vector3(0.12, -1, -0.2)], "shin": [Vector3(0, -1, -0.2), Vector3(0, -1, -0.45)]},
}

const LOOPS := ["swim", "shimmy", "pipe", "hang", "fall", "armed", "peek", "seized", "holding"]
const CLIPS := {
	# Obstacle video 0:06.8: a knee drives up, the arms wheel, the legs come forward.
	"leap": [[0.0, "load", [6, 0, 0]], [0.12, "shot", [14, 0, 0]], [0.24, "drive", [6, 0, 0]], [0.38, "drive", [4, 4, 0]], [0.6, "float", [2, 0, 0]], [0.84, "reach", [-3, 0, 0]], [1.0, "land", [0, 0, 0]]],
	# Reference 1, 0:00.7: one leg swings up sideways, the head goes low, then round.
	"sideflip": [[0.0, "load", [0, 0, 0]], [0.12, "up", [0, 0, -14]], [0.26, "star", [6, 0, -66]], [0.44, "star", [6, 0, -124]], [0.58, "star", [6, 0, -168]], [0.74, "tuck", [6, 0, -255]], [0.88, "open", [4, 0, -330]], [1.0, "land", [0, 0, -360]]],
	# Reference 1, 0:07.4: an arm throws him over, a loose ball, one leg opens first.
	"frontflip": [[0.0, "load", [0, 0, 0]], [0.13, "up", [14, 0, 0]], [0.28, "tuck", [80, 0, 0]], [0.45, "tuck", [165, 0, 4]], [0.62, "unfold", [245, 0, 4]], [0.78, "open", [312, 0, 0]], [0.9, "reach", [344, 0, 0]], [1.0, "land", [360, 0, 0]]],
	# Slow mo, 0:01.1: he turns to look back, one knee up, the other leg kicked.
	"spinkick": [[0.0, "load", [0, -10, 0]], [0.12, "up", [0, 30, 0]], [0.26, "kneekick", [-6, 130, 0]], [0.42, "kneekick", [-10, 178, 0]], [0.6, "kneekick", [-8, 212, 0]], [0.76, "float", [-2, 295, 0]], [0.89, "reach", [0, 348, 0]], [1.0, "land", [0, 360, 0]]],
	# Slow mo, 0:05.3: one leg straight up over his head, then a flat split round.
	"splitkick": [[0.0, "load", [0, 0, 0]], [0.1, "up", [-4, 0, 0]], [0.24, "highkick", [-14, 8, 0]], [0.44, "highkick", [-18, 18, 0]], [0.6, "split", [16, 80, -40]], [0.73, "split", [18, 185, -34]], [0.87, "open", [8, 315, -8]], [1.0, "land", [0, 360, 0]]],
	"vault": [[0.0, "push", [0, 0, 0]], [0.16, "vdip", [0, -6, 0]], [0.36, "vswing", [0, -14, 6]], [0.56, "vsit", [0, -10, 0]], [0.74, "vdrop", [0, -4, 0]], [0.88, "absorb", [0, 0, 0]], [1.0, "push", [4, 0, 0]]],
	"slide": [[0.0, "push", [4, 0, 0]], [0.12, "drive", [0, 0, 0]], [0.24, "slup", [-4, -12, 4]], [0.36, "slsit", [-4, -24, 8]], [0.6, "slsit", [-2, -18, 5]], [0.78, "sldrop", [2, -6, 0]], [0.93, "absorb", [3, 0, 0]], [1.0, "push", [4, 0, 0]]],
	"hurdle": [[0.0, "dip", [0, 0, 0]], [0.2, "drive", [4, 0, 0]], [0.45, "hurdle", [4, 0, 0]], [0.68, "hurdle2", [2, 0, 0]], [0.86, "-absorb", [0, 0, 0]], [1.0, "-push", [2, 0, 0]]],
	# Both hands on it, the knees through between the arms (no turn: the designer did not want it).
	"kong": [[0.0, "push", [4, 0, 0]], [0.16, "shot", [26, 0, 0]], [0.32, "press2", [44, 0, 0]], [0.5, "through", [16, 0, 0]], [0.7, "reach", [-4, 0, 0]], [0.88, "absorb", [0, 0, 0]], [1.0, "push", [4, 0, 0]]],
	# Anime, 0:00.6 to 0:01.4: a hand on the crate, the legs fly out, a crouch on it, round on that hand, small under the beam.
	# One hand on the crate, both legs shoot out ahead, level with the ground; lying in the air he rolls
	# clockwise (seen from behind) round his own length: the arms are one line, like the hand of a clock,
	# the upper hand comes down on the crate while the lower one goes up. Then the feet come down.
	"boxspin": [[0.0, "push", [4, 0, 0, 0]], [0.08, "boxc", [-12, 0, 0, 20]], [0.16, "clock", [-78, 0, 0, 82]], [0.28, "clock", [-88, 0, 0, 55]], [0.48, "clock", [-90, 0, 0, -90]], [0.62, "clock", [-88, 0, 0, -205]], [0.74, "clock", [-78, 0, 0, -310]], [0.83, "land", [-42, 0, 0, -360]], [0.92, "spinout", [-8, 0, 0, -360]], [1.0, "push", [4, 0, 0, -360]]],
	# 0:01.8 to 0:03: to the wall on the left, off it, up, off it again, the hands reach the edge.
	"towall": [[0.0, "push", [4, 0, 0]], [0.3, "drive", [0, 14, -8]], [0.7, "wallfoot", [6, 10, 12]], [1.0, "wallfoot", [4, 0, 16]]],
	"offwall": [[0.0, "wallfoot", [4, 0, 16]], [0.3, "shot", [12, -18, 10]], [0.65, "tuck", [8, -8, 4]], [1.0, "squat", [6, 0, 0]]],
	"upwall": [[0.0, "squat", [6, 0, 0]], [0.24, "load", [4, 14, 0]], [0.5, "shot", [-4, 20, -10]], [0.78, "wallfoot", [-4, 0, 14]], [1.0, "wallfoot", [-6, -14, 18]]],
	# From the wall at his left to the one at his right (Draft 22, the tower): offwall and upwall in one, the other leg lands.
	"wallwall": [[0.0, "wallfoot", [-6, -14, 18]], [0.2, "shot", [4, -18, 10]], [0.48, "-shot", [-4, -20, 10]], [0.76, "-wallfoot", [-4, 0, -14]], [1.0, "-wallfoot", [-6, 14, -18]]],
	"toedge": [[0.0, "wallfoot", [-6, -14, 18]], [0.35, "flyup", [-6, -10, 16]], [0.75, "flyup", [-6, 0, 14]], [1.0, "hang", [0, 0, 14]]],
	# 0:02.9 to 0:04.2: the legs swing up to the right, lying along the edge, a roll, up on a hand.
	"logup": [[0.0, "hang", [0, 0, 14]], [0.22, "pull", [0, 0, -14]], [0.45, "pull", [0, 0, -52]], [0.7, "lie", [0, 0, -84, 0]], [1.0, "lie", [0, 0, -90, 70]]],
	"logroll": [[0.0, "lie", [0, 0, -90, 70]], [0.35, "lie", [0, 0, -90, 200]], [0.62, "lie", [0, 0, -84, 320]], [0.82, "sit", [-14, 0, -30, 360]], [1.0, "low", [0, 0, -6, 360]]],
	"situp": [[0.0, "low", [0, 0, -6]], [0.3, "touch", [4, 0, 0]], [0.65, "stagger", [2, 0, 0]], [1.0, "push", [4, 0, 0]]],
	# The shed gives way: he braces, then arms and legs row.
	"impact": [[0.0, "land", [0, 0, 0]], [0.5, "brace", [0, 0, 0]], [1.0, "brace", [3, 0, 3]]],
	"plunge": [[0.0, "brace", [3, 0, 3]], [0.2, "flail", [8, 0, 5]], [0.42, "-flail", [2, -8, -6]], [0.64, "flail", [10, 6, 5]], [0.84, "float", [2, 0, 0]], [1.0, "land", [0, 0, 0]]],
	# The hotel's pool: through the glass, then 44 m down: arms and legs row, then he makes himself
	# straight and pointed: feet first into the water.
	"crashout": [[0.0, "load", [0, 0, 0]], [0.22, "drive", [4, 0, 0]], [0.5, "cover", [12, -8, 0]], [1.0, "cover", [16, -8, 0]]],
	"pencil": [[0.0, "cover", [16, -8, 0]], [0.12, "flail", [14, 0, 6]], [0.24, "-flail", [6, 6, -7]], [0.36, "flail", [12, -5, 6]], [0.48, "-flail", [4, 0, -5]], [0.6, "flail", [6, 0, 3]], [0.72, "pencil", [2, 0, 0]], [1.0, "pencil", [0, 0, 0]]],
	"pencilflip": [[0.0, "cover", [16, -8, 0]], [0.12, "open", [40, 0, 0]], [0.24, "tuck", [130, 0, 0]], [0.38, "tuck", [250, 0, 0]], [0.5, "open", [330, 0, 0]], [0.6, "flail", [366, 0, 4]], [0.72, "pencil", [362, 0, 0]], [1.0, "pencil", [360, 0, 0]]],
	# Deep down, the water stops him and he turns level.
	"dunk": [[0.0, "pencil", [0, 0, 0]], [0.32, "pencil", [4, 0, 3]], [0.56, "tuck", [34, 0, 0]], [0.78, "frog", [66, 0, 0]], [1.0, "glide", [76, 0, 0]]],
	"swim": [[0.0, "glide", [76, 0, 0]], [0.24, "strokeout", [72, 0, 3]], [0.46, "strokein", [66, 0, 0]], [0.66, "frog", [70, 0, -3]], [0.82, "glide", [77, 0, 0]], [1.0, "glide", [76, 0, 0]]],
	"woah": [[0.0, "rise", [0, 0, 0]], [0.18, "amazed", [-5, 0, 0]], [0.5, "amazed", [-3, 4, 2]], [0.8, "amazed", [-5, -3, 0]], [1.1, "headgrab", [2, 0, 0]], [1.6, "headgrab", [-2, 5, 0]], [2.1, "headgrab", [0, 0, 0]]],
	# Reference 1, 0:06.4: hands, shoulder, back, up over one hip.
	"roll": [[0.0, "land", [0, 0, 0]], [0.13, "fold", [28, 0, 6]], [0.27, "ball", [105, 8, 20]], [0.42, "ball", [185, 10, 26]], [0.56, "ball", [262, 8, 20]], [0.69, "sit", [332, 4, 8]], [0.83, "low", [358, 0, 2]], [1.0, "push", [362, 0, 0]]],
	# 3D video, 0:09: deep down, the arms back, then everything at once.
	"gather": [[0.0, "push", [0, 0, 0]], [0.6, "load", [4, 0, 0]], [1.0, "load", [10, 0, 0]]],
	# 3D video, 0:10.9: flat through the air, the hands come first, over the shoulders and up.
	"fly": [[0.0, "load", [14, 0, 0]], [0.14, "shot", [30, 0, 0]], [0.36, "super", [66, 0, 0]], [0.62, "super", [88, 0, 0]], [0.84, "super", [112, 0, 0]], [1.0, "catch", [138, 0, 4]]],
	"rollout": [[0.0, "catch", [138, 0, 4]], [0.18, "ball", [178, 8, 20]], [0.38, "ball", [256, 10, 24]], [0.56, "sit", [328, 4, 10]], [0.76, "low", [356, 0, 2]], [1.0, "push", [364, 0, 0]]],
	# 3D video, 0:19.9: three points on the ground, a leg far out, the free arm behind him.
	"hero": [[0.0, "land", [0, 0, 0]], [0.26, "hero", [4, 0, 0]], [0.55, "hero", [0, 0, 0]], [0.8, "low", [0, 0, 0]], [1.0, "push", [3, 0, 0]]],
	"recover": [[0.0, "land", [0, 0, 0]], [0.28, "touch", [4, 0, 0]], [0.62, "stagger", [2, 0, 0]], [1.0, "push", [3, 0, 0]]],
	# Anime, 0:12.1: flat over the box, both hands on it, the legs pulled through under him.
	"dive": [[0.0, "push", [8, 0, 0]], [0.17, "super", [52, 0, 0]], [0.36, "super", [82, 0, 0]], [0.54, "press2", [58, 0, 0]], [0.72, "through", [8, 0, 0]], [0.88, "absorb", [0, 0, 0]], [1.0, "push", [4, 0, 0]]],
	# Anime, 0:18.5: off the edge backwards, a leg kicks him round.
	"gainer": [[0.0, "load", [0, 0, 0]], [0.12, "up", [-12, 0, 0]], [0.28, "highkick", [-68, 0, 0]], [0.46, "tuck", [-168, 0, 0]], [0.62, "unfold", [-246, 0, 0]], [0.8, "open", [-318, 0, 0]], [0.91, "reach", [-348, 0, 0]], [1.0, "land", [-360, 0, 0]]],
	# Anime, 0:02.9: up, and lying over the edge like a log, on his feet out of it.
	"rollup": [[0.0, "hang", [0, 0, 0]], [0.16, "slam", [0, 0, 0]], [0.34, "pull", [0, 0, 16]], [0.5, "lie", [0, 0, 72, -40]], [0.66, "lie", [0, 0, 90, -190]], [0.8, "lie", [0, 0, 62, -320]], [0.91, "low", [0, 0, 12, -360]], [1.0, "push", [4, 0, 0, -360]]],
	"stepon": [[0.0, "dip", [0, 0, 0]], [0.2, "climbon", [0, 0, 0]], [0.4, "perch", [0, -8, 0]], [0.54, "perch", [2, -8, 0]], [0.72, "stepoff", [0, 0, 0]], [0.88, "absorb", [0, 0, 0]], [1.0, "push", [3, 0, 0]]],
	"wallrun": [[0.0, "dip", [0, 0, 0]], [0.22, "wall1", [-8, 0, 0]], [0.5, "-wall1", [-8, 0, 0]], [0.78, "onehand", [-3, 0, 0]], [1.0, "slam", [0, 0, 0]]],
	"grab": [[0.0, "slam", [0, 0, 0]], [0.28, "sag", [-9, 0, 2]], [0.65, "hang", [7, 0, -2]], [1.0, "hang", [0, 0, 0]]],
	"walljump": [[0.0, "load", [0, 0, 0]], [0.2, "shot", [0, 0, 0]], [0.55, "stretch", [-3, 0, 0]], [0.85, "slam", [-6, 0, 0]], [1.0, "slam", [0, 0, 0]]],
	"hang": [[0.0, "hang", [0, 0, 0]], [0.6, "hang", [2, 0, 2]], [1.2, "-hang", [0, 0, 0]], [1.8, "hang", [2, 0, -2]], [2.4, "hang", [0, 0, 0]]],
	# Climb 2, 0:01.2: a knee swings out and up, one elbow over, then the other.
	# 3D video, 0:05.9: he hangs long, heaves, sinks back a little, gets his belly on the
	# edge, hooks a leg up beside him and only then stands up.
	"mantle": [[0.0, "hang", [0, 0, 0]], [0.1, "sag", [3, 0, 0]], [0.27, "pull", [0, 0, 5]], [0.38, "slam", [0, 0, -3]], [0.56, "pull", [0, 0, 6]], [0.7, "belly", [0, 0, 5]], [0.82, "press", [0, 0, 3]], [0.91, "squat", [0, 0, 0]], [1.0, "rise", [0, 0, 0]]],
	# Climb 2, 0:02.2: one arm goes up first, a small hop, the other hand follows.
	"ledgeleap": [[0.0, "rise", [0, 0, 0]], [0.26, "coil", [0, 0, 0]], [0.5, "onehand", [0, 0, 0]], [0.72, "onehand", [-2, 0, 2]], [0.88, "slam", [-4, 0, 0]], [1.0, "slam", [0, 0, 0]]],
	"sideleap": [[0.0, "hang", [0, 0, 0]], [0.3, "windup", [0, 0, 7]], [0.48, "fling", [0, 0, -6]], [0.72, "fling", [0, 0, -4]], [1.0, "swing", [0, 0, 6]]],
	"swing": [[0.0, "swing", [0, 0, 6]], [0.35, "hang", [0, 0, -9]], [0.7, "hang", [0, 0, 4]], [1.0, "hang", [0, 0, 0]]],
	"shimmy": [[0.0, "hang", [0, 0, 0]], [0.18, "shim", [0, 0, -3]], [0.38, "-shim", [0, 0, 3]], [0.5, "hang", [0, 0, 0]]],
	"pipe": [[0.0, "pipe", [0, 0, 3]], [0.32, "-pipe", [0, 0, -3]], [0.64, "pipe", [0, 0, 3]]],
	"crash": [[0.0, "load", [0, 0, 0]], [0.14, "drive", [4, 0, 0]], [0.34, "cover", [12, -10, 0]], [0.62, "cover", [8, -14, 0]], [0.84, "reach", [0, 0, 0]], [1.0, "land", [0, 0, 0]]],
	"peek": [[0.0, "peer", [0, 0, 0]], [0.8, "peer", [2, 3, 0]], [1.3, "glance", [0, 0, 0]], [2.0, "glance", [0, 0, 0]], [2.5, "peer", [0, 0, 0]]],
	"pickup": [[0.0, "rise", [0, 0, 0]], [0.45, "bend", [0, 0, 0]], [0.65, "bend", [0, 0, 0]], [1.2, "armed", [0, 0, 0]]],
	"armed": [[0.0, "armed", [0, 0, 0]], [0.6, "armed", [2.5, 3, 0]], [1.2, "armed", [0, 0, 0]]],
	"seized": [[0.0, "seized", [0, 0, 0]], [0.25, "-seized", [0, 6, 4]], [0.5, "seized", [0, -6, -4]], [0.75, "-seized", [0, 0, 0]], [1.0, "seized", [0, 0, 0]]],
	"holding": [[0.0, "grabbing", [0, 0, 0]], [0.4, "grabbing", [4, 0, 0]], [0.8, "grabbing", [0, 0, 0]]],
	"heave": [[0.0, "grabbing", [0, 0, 0]], [0.25, "grabbing", [-8, 0, 0]], [0.5, "heave", [6, 0, 0]], [1.0, "heave", [0, 0, 0]]],
	"slip": [[0.0, "push", [0, 0, 0]], [0.3, "-flail", [14, 0, 0]], [0.7, "flail", [38, 0, 8]], [1.0, "-flail", [62, 0, 12]]],
	"fall": [[0.0, "flail", [62, 0, 0]], [0.35, "-flail", [152, 30, 0]], [0.7, "flail", [242, 60, 0]], [1.05, "-flail", [332, 90, 0]], [1.4, "flail", [422, 120, 0]]],
}

## The people in the street (D19Street): their own small set "st", made without the parkour ones.
const STREET := "st"
const STREET_LOOPS := ["hail", "fist"]
const STREET_CLIPS := {
	"hail": [[0.0, "calla", [0, 0, 0]], [0.24, "callb", [2, 0, 0]], [0.48, "calla", [0, 0, 0]], [0.74, "callb", [3, 3, 0]], [1.0, "calla", [0, 0, 0]]],
	"giveup": [[0.0, "calla", [0, 0, 0]], [0.35, "giveup", [0, 0, 0]], [0.8, "giveup", [-2, 4, 0]], [1.3, "rise", [0, 0, 0]]],
	# He throws himself out of the way: flat through the air, over the shoulders, up again.
	"jumpclear": [[0.0, "load", [6, 0, 0]], [0.12, "shot", [30, 0, 0]], [0.3, "super", [66, 0, 0]], [0.5, "super", [90, 0, 0]], [0.64, "catch", [138, 0, 4]], [0.78, "ball", [215, 9, 22]], [0.92, "ball", [270, 10, 22]], [1.08, "sit", [330, 4, 10]], [1.4, "low", [356, 0, 2]], [1.9, "rise", [360, 0, 0]]],
	"hopback": [[0.0, "rise", [0, 0, 0]], [0.12, "amazed", [-9, 0, 0]], [0.45, "amazed", [-6, 0, 3]], [0.8, "amazed", [-3, 0, 0]], [1.2, "giveup", [0, 0, 0]], [1.6, "rise", [0, 0, 0]]],
	"headgrab": [[0.0, "rise", [0, 0, 0]], [0.3, "headgrab", [4, 0, 0]], [1.0, "headgrab", [-3, 6, 0]], [1.8, "headgrab", [3, -6, 0]], [2.6, "headgrab", [0, 0, 0]]],
	"fist": [[0.0, "fist", [3, 0, 0]], [0.2, "calla", [-2, 0, 0]], [0.4, "fist", [4, 3, 0]], [0.6, "calla", [-2, 0, 0]], [0.8, "fist", [3, 0, 0]]],
}
static var _street: AnimationLibrary

static var _lib: AnimationLibrary
static var _poses := {}
static var _strides := [0.0, 0.0]  # seconds in "sprint" with the left / right knee ahead


## Makes the moves once, a few a frame (`tree` = the scene tree to wait on).
static func prepare(rig: D4Rig, tree: SceneTree) -> void:
	if _lib:
		return
	var lib := AnimationLibrary.new()
	var sprint := _sprint(rig)
	lib.add_animation("sprint", sprint)
	_find_strides(rig, sprint)
	for k: String in CLIPS:
		if not is_instance_valid(rig):  # (Draft 28: skipped on, his scene is gone; the next one makes them)
			return
		lib.add_animation(k, _clip(rig, CLIPS[k], k in LOOPS))
		await tree.process_frame
		if k in ["sideleap", "shimmy", "swing", "vault", "hurdle", "stepon", "leap", "boxspin", "towall", "offwall", "upwall", "wallwall", "toedge", "logup", "logroll", "situp"] and is_instance_valid(rig):  # and with left and right changed
			lib.add_animation(k + "_r", _clip(rig, CLIPS[k].map(_other_way), k in LOOPS))
			await tree.process_frame
	_lib = lib


static func _other_way(key: Array) -> Array:
	var pose := str(key[1])
	return [key[0], pose.trim_prefix("-") if pose.begins_with("-") else "-" + pose, [key[2][0], -float(key[2][1]), -float(key[2][2])] + ([-float(key[2][3])] if (key[2] as Array).size() > 3 else [])]


static func give_street(rig: D4Rig) -> void:
	if _street == null:
		_street = AnimationLibrary.new()
		for k: String in STREET_CLIPS:
			_street.add_animation(k, _clip(rig, STREET_CLIPS[k], k in STREET_LOOPS))
	if not rig.anim.has_animation_library(STREET):
		rig.anim.add_animation_library(STREET, _street)


static func give(rig: D4Rig) -> void:
	if not rig.anim.has_animation_library(LIB):
		rig.anim.add_animation_library(LIB, _lib)


## How high above his feet his hands are when he hangs.
static func reach(rig: D4Rig) -> float:
	return _places(rig, _pose(rig, "hang"), Quaternion.IDENTITY)[rig.skeleton.find_bone(B + "LeftHand")].origin.y + 1.0 * rig.skeleton.motion_scale


## Where the run goes on after a move that ends with this knee ahead (0 = left).
static func stride(knee: int) -> float:
	return _strides[knee]


static func _find_strides(rig: D4Rig, run: Animation) -> void:
	var sk := rig.skeleton
	for i in 2:
		var bone: String = B + ["LeftUpLeg", "RightUpLeg"][i]
		var best := -INF
		for t in run.get_track_count():
			if run.track_get_type(t) == Animation.TYPE_ROTATION_3D and String(run.track_get_path(t)).ends_with(bone):
				for n in run.track_get_key_count(t):
					var at := run.track_get_key_time(t, n)
					var knee: Vector3 = (run.track_get_key_value(t, n) as Quaternion) * sk.get_bone_rest(sk.find_bone(B + ["LeftLeg", "RightLeg"][i])).origin
					if knee.z > best and at < run.length - 0.01:
						best = knee.z
						_strides[i] = at


# --- making a clip ----------------------------------------------------------------------------------

## How far the limbs come after the body (1 = LAG as it is; D23Moves10 takes more).
static var loose := 1.0


static func _clip(rig: D4Rig, keys: Array, loop: bool) -> Animation:
	var idle := rig.anim.get_animation("idle")
	var out := Animation.new()
	var length := float((keys[-1] as Array)[0])
	out.length = length
	out.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tracks := {}
	var lag := {}
	var hips := -1
	for t in idle.get_track_count():
		var type := idle.track_get_type(t)
		var bone := String(idle.track_get_path(t)).get_slice(":", 1)
		if type == Animation.TYPE_ROTATION_3D or (type == Animation.TYPE_POSITION_3D and bone == B + "Hips"):
			var n := out.add_track(type)
			out.track_set_path(n, idle.track_get_path(t))
			if type == Animation.TYPE_ROTATION_3D:
				tracks[bone] = n
				lag[bone] = float(LAG.get(bone.trim_prefix(B).trim_prefix("Left").trim_prefix("Right"), 0.0)) * minf(length, 1.0) * loose
			else:
				hips = n
	var poses := keys.map(func(k: Array) -> Dictionary: return _pose(rig, k[1]))
	var turns := keys.map(func(k: Array) -> Vector3: return Vector3(k[2][0], k[2][1], k[2][2]))
	var spins := keys.map(func(k: Array) -> float: return deg_to_rad(float(k[2][3])) if (k[2] as Array).size() > 3 else 0.0)
	var times := keys.map(func(k: Array) -> float: return float(k[0]))
	var heights := keys.map(func(k: Array) -> float: return float((_def(str(k[1]).trim_prefix("-")) as Dictionary).get("hip", -1.0)))
	var moving := {}  # what never moves needs one key only
	for bone: String in tracks:
		moving[bone] = false
		for p: Dictionary in poses:
			if absf((p[bone] as Quaternion).dot(poses[0][bone])) < 0.99999:
				moving[bone] = true
	var count := maxi(ceili(length / STEP), 2)
	for j in count + 1:
		var t := length * j / count
		var f := _find(times, t, loop)
		var i: int = f[0]
		var w: float = f[1]
		var turn := (turns[i] as Vector3).cubic_interpolate_in_time(turns[i + 1], _turn(turns, i - 1, loop), _turn(turns, i + 2, loop), w, f[3], f[2], f[4])
		var q := Quaternion(Vector3.UP, deg_to_rad(turn.y)) * Quaternion(Vector3.BACK, deg_to_rad(turn.z)) * Quaternion(Vector3.RIGHT, deg_to_rad(turn.x))
		if spins[i] != 0.0 or spins[i + 1] != 0.0:
			q *= Quaternion(Vector3.UP, lerpf(spins[i], spins[i + 1], w))
		var rot := {}
		for bone: String in tracks:
			if moving[bone]:
				# (At both ends every limb is where the pose has it.)
				var late: float = lag[bone] * (1.0 if loop else clampf(minf(t, length - t) / (0.15 * length), 0.0, 1.0))
				rot[bone] = _bone(poses, times, bone, t - late, loop)
			else:
				rot[bone] = poses[0][bone]
		# On the ground his lowest limb touches it, whatever way up he is.
		var y0: float = heights[i]
		var y1: float = heights[i + 1]
		var y := lerpf(y0, y1, smoothstep(0.0, 1.0, w))
		if y0 < 0.0 or y1 < 0.0:
			var on_ground := _ground(rig, rot, q)
			y = on_ground if y0 < 0.0 and y1 < 0.0 else lerpf(on_ground if y0 < 0.0 else y0, on_ground if y1 < 0.0 else y1, smoothstep(0.0, 1.0, w))
		for bone: String in tracks:
			if moving[bone] or bone == B + "Hips" or j == 0:
				out.rotation_track_insert_key(tracks[bone], t, ((q * (rot[bone] as Quaternion)) if bone == B + "Hips" else rot[bone]).normalized())
		out.position_track_insert_key(hips, t, Vector3(0, y / rig.skeleton.motion_scale, 0))
	return out


## Which two keys `t` is between: [first, how far 0..1, and from the first key the
## times of the one before, the second and the one after].
static func _find(times: Array, t: float, loop: bool) -> Array:
	var last := times.size() - 1
	var length: float = times[last]
	t = fposmod(t, length) if loop and (t < 0.0 or t > length) else clampf(t, 0.0, length)
	var i := 0
	while i < last - 1 and t > float(times[i + 1]):
		i += 1
	var from: float = times[i]
	var long: float = float(times[i + 1]) - from
	var before: float = float(times[i - 1]) - from if i > 0 else (float(times[last - 1]) - length if loop else -long)
	var after: float = float(times[i + 2]) - from if i + 2 <= last else (long + float(times[1]) if loop else long * 2.0)
	return [i, (t - from) / long, before, long, after]


static func _turn(turns: Array, i: int, loop: bool) -> Vector3:
	var last := turns.size() - 1
	if i < 0:
		return (turns[last - 1] as Vector3) - (turns[last] as Vector3) + (turns[0] as Vector3) if loop else turns[0]
	if i > last:
		return (turns[1] as Vector3) - (turns[0] as Vector3) + (turns[last] as Vector3) if loop else turns[last]
	return turns[i]


## A bone at a time: it flows through the poses and never stops at one.
static func _bone(poses: Array, times: Array, bone: String, t: float, loop: bool) -> Quaternion:
	var f := _find(times, t, loop)
	var i: int = f[0]
	var last := poses.size() - 1
	var b: Quaternion = poses[i][bone]
	var c: Quaternion = poses[i + 1][bone]
	var a: Quaternion = poses[i - 1][bone] if i > 0 else (poses[last - 1][bone] if loop else b)
	var d: Quaternion = poses[i + 2][bone] if i + 2 <= last else (poses[1][bone] if loop else c)
	if a.dot(b) < 0.0:
		a = -a
	if b.dot(c) < 0.0:
		c = -c
	if c.dot(d) < 0.0:
		d = -d
	var w: float = f[1]
	return b.slerp(c, w).slerp(b.spherical_cubic_interpolate_in_time(c, a, d, w, f[3], f[2], f[4]).normalized(), 0.8).normalized()


## Draft 20 (D20Moves): poses made elsewhere, by name.
static var extra := {}


static func _def(named: String) -> Dictionary:
	return extra[named] if extra.has(named) else POSES[named]


static func _pose(rig: D4Rig, named: String) -> Dictionary:
	if _poses.has(named):
		return _poses[named]
	var swap := named.begins_with("-")
	var p: Dictionary = _def(named.trim_prefix("-"))
	var rot := {}
	var idle := rig.anim.get_animation("idle")
	for t in idle.get_track_count():
		if idle.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			rot[String(idle.track_get_path(t)).get_slice(":", 1)] = idle.track_get_key_value(t, 0)
	rot[B + "Hips"] = Quaternion.IDENTITY  # (straight, or he leans in every flip)
	for bone: String in ["Spine", "Spine1", "Spine2", "LeftToeBase", "RightToeBase"]:
		rot[B + bone] = rig.skeleton.get_bone_rest(rig.skeleton.find_bone(B + bone)).basis.get_rotation_quaternion()
	var flip := Vector3(-1.0 if swap else 1.0, 1, 1)
	var low := ((p.spine as Vector3) * flip).normalized()
	var high := ((p.get("chest", (p.spine as Vector3) + Vector3(0, 0, 0.12)) as Vector3) * flip).normalized()
	rig._aim_bone(rot, B + "Hips", B + "Spine", Vector3.UP.slerp(low, 0.55).normalized())
	rig._aim_bone(rot, B + "Spine", B + "Spine1", low)
	rig._aim_bone(rot, B + "Spine1", B + "Spine2", low.slerp(high, 0.55).normalized())
	rig._aim_bone(rot, B + "Spine2", B + "Neck", high)
	# The chest turns with the arms and against the legs.
	var ahead := func(limb: Array) -> float:
		var l := (limb[1 if swap else 0] as Vector3).normalized().z
		var r := (limb[0 if swap else 1] as Vector3).normalized().z
		return r - l  # + = his right side ahead: he turns to his left
	var hips_turn := deg_to_rad(clampf(float(ahead.call(p.thigh)) * 9.0, -14.0, 14.0))
	var chest_turn := deg_to_rad(clampf(float(ahead.call(p.arm)) * 15.0, -26.0, 26.0))
	rot[B + "Hips"] = (Quaternion(Vector3.UP, hips_turn) * (rot[B + "Hips"] as Quaternion)).normalized()
	for bone: String in ["Spine1", "Spine2"]:
		rot[B + bone] = ((rot[B + bone] as Quaternion) * Quaternion(Vector3.UP, (chest_turn - hips_turn) * 0.5)).normalized()
	rig._aim_bone(rot, B + "Neck", B + "Head", ((p.neck as Vector3) * flip).normalized())
	for i in 2:
		var side: String = ["Left", "Right"][i]
		var k := 1 - i if swap else i
		var mirror := Vector3(1.0 if i == 0 else -1.0, 1, 1)
		var shin: Vector3 = (p.shin[k] as Vector3).normalized()
		var arm: Vector3 = (p.arm[k] as Vector3).normalized()
		# The shoulder goes with the arm: up, forward and back.
		rig._aim_bone(rot, B + side + "Shoulder", B + side + "Arm", (Vector3(1.0, clampf(arm.y * 0.6, -0.16, 0.6), -0.15 + arm.z * 0.5) * mirror).normalized())
		# The foot stands square on the shin, pointed when the leg trails in the air.
		var foot := shin.cross(Vector3.RIGHT).normalized()
		if foot.z < 0.0 and shin.y < -0.3:
			foot = -foot
		var trails := clampf(-shin.z, 0.0, 1.0)
		foot = (foot + shin * ((0.35 + trails * 0.6) if p.has("hip") else trails * 0.25)).normalized()
		if p.has("toes"):  # the leg one straight line, down to the toes
			foot = (shin.normalized() + Vector3.BACK * 0.12).normalized()
		# Who stands or walks has the whole sole on the ground, not only the heel ([d20_feet]):
		# from the ankle to the toes it goes down, as in the standing body.
		var flat := 0.0
		if not p.has("hip") and Config.has_value("d20_feet", "enabled") and bool(Config.value("d20_feet", "enabled")):
			flat = (1.0 - smoothstep(0.5, 0.85, -shin.z)) * (1.0 - smoothstep(0.25, 0.6, shin.z)) * smoothstep(0.4, 0.7, -shin.y)
			var sole := rig._rest("LeftToeBase") - rig._rest("LeftFoot")
			foot = foot.slerp(Vector3(0.12 * sole.z, sole.y, absf(sole.z)).normalized(), flat).normalized()
		var fore: Vector3 = (p.fore[k] as Vector3).normalized()
		for a: Array in [["Arm", "ForeArm", arm], ["ForeArm", "Hand", fore], ["UpLeg", "Leg", p.thigh[k]], ["Leg", "Foot", shin], ["Foot", "ToeBase", foot]]:
			rig._aim_bone(rot, B + side + str(a[0]), B + side + str(a[1]), ((a[2] as Vector3) * mirror).normalized())
		# On the ground with the heel up the toes stay flat.
		if not p.has("hip") and trails > 0.3:
			rot[B + side + "ToeBase"] = ((rot[B + side + "ToeBase"] as Quaternion) * Quaternion(Vector3.RIGHT, -trails * 0.6 * (1.0 - flat))).normalized()
	_poses[named] = rot
	return rot


## Every bone's place, the hips at 0.
static func _places(rig: D4Rig, rot: Dictionary, turn: Quaternion) -> Array[Transform3D]:
	var sk := rig.skeleton
	var out: Array[Transform3D] = []
	for i in sk.get_bone_count():
		var bone := sk.get_bone_name(i)
		var parent := sk.get_bone_parent(i)
		var q := (rot.get(bone, sk.get_bone_rest(i).basis.get_rotation_quaternion()) as Quaternion).normalized()
		if parent < 0:
			out.append(Transform3D(Basis(turn * q), Vector3.ZERO))
		else:
			out.append(out[parent] * Transform3D(Basis(q), sk.get_bone_rest(i).origin))
	return out


static func _ground(rig: D4Rig, rot: Dictionary, turn: Quaternion) -> float:
	var sk := rig.skeleton
	var places := _places(rig, rot, turn)
	var low := INF
	for e: Array in [["Head", 0.13], ["Spine2", 0.16], ["Spine", 0.16], ["Hips", 0.15], ["LeftFoot", 0.09], ["RightFoot", 0.09], ["LeftToeBase", 0.03], ["RightToeBase", 0.03], ["LeftLeg", 0.07], ["RightLeg", 0.07],
			["LeftHand", 0.06], ["RightHand", 0.06], ["LeftForeArm", 0.06], ["RightForeArm", 0.06]]:
		low = minf(low, places[sk.find_bone(B + str(e[0]))].origin.y - float(e[1]))
	return -low


## The Mixamo run with every limb swinging further out and the back leaning.
static func _sprint(rig: D4Rig) -> Animation:
	var run := rig.anim.get_animation("run")
	var out := run.duplicate(true) as Animation
	var more: Dictionary = {"Arm": 1.3, "UpLeg": 1.25, "Leg": 1.12}
	for t in out.get_track_count():
		if out.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := String(out.track_get_path(t)).get_slice(":", 1).trim_prefix(B)
		var n := out.track_get_key_count(t)
		if bone in ["Spine", "Spine1"]:
			for k in n:
				out.track_set_key_value(t, k, (out.track_get_key_value(t, k) as Quaternion) * Quaternion(Vector3.RIGHT, deg_to_rad(6.0)))
		for part: String in more:
			if bone != "Left" + part and bone != "Right" + part:
				continue
			var first: Quaternion = out.track_get_key_value(t, 0)
			var sum := Vector4.ZERO
			for k in n:
				var q: Quaternion = out.track_get_key_value(t, k)
				if q.dot(first) < 0.0:
					q = -q
				sum += Vector4(q.x, q.y, q.z, q.w)
			var mean := Quaternion(sum.x, sum.y, sum.z, sum.w).normalized()
			for k in n:
				var away := (mean.inverse() * (out.track_get_key_value(t, k) as Quaternion)).normalized()
				if away.w < 0.0:
					away = -away
				var angle := away.get_angle()
				if angle > 0.001:
					out.track_set_key_value(t, k, (mean * Quaternion(away.get_axis().normalized(), angle * float(more[part]))).normalized())
	return out
