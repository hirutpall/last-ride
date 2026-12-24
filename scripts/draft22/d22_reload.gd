class_name D22Reload
extends SkeletonModifier3D
## Draft 22: reloading, seen on both hands. It lies over whatever clip he plays (standing, ducking, walking):
## the gun moves along keys before his chest, the right hand holds it, the left one goes to real places on it.
## "player": the flip reload of Player 1's pistol (upright, new magazine from the hip, a flip of the wrist throws
## the empty one out, in from below, slide pulled from above, low, one-handed look into the chamber).
## "pistol", "smg", "rifle", "bolt": friends and guards; Player 1's rifle too.
##   D22Reload.of(rig).start("smg", gun, 2.6)     stop()     signal over
## The fingers: D22Hands. In a fight at arm's length D22Rush leads both hands, the gun and the head from here
## (hold_on, hold_right, point, look_at_place, hit). Numbers: [d22_reload].

signal over

const B := D4Rig.B

## Every move runs in the seconds of the video it was learnt from ("from" .. "to"); how long it takes in the game
## is in [d22_reload]. Places are metres from the neck: x to his left, y up, z ahead.
## gun: [second, place, where the muzzle points, where its top points]
## left / right: [second, where, contact point of the palm, where the fingers point, where the palm looks]
##   "gun" / "part" (moves with the slide, handle or bolt): in the gun's space (x right, y up, -z muzzle);
##   "well": the new magazine so far (m) out of the gun; "body": from the neck; "pouch", "knee", "free", "grip".
## hand / rhand: [second, pose of D22Hands]. part: [second, how far back 0 .. 1]. does: [second, what happens].
## slip: [second, how far the gun hops up out of the hand (minus: the hand holds it higher up), its nose up (degrees)].
## pace: [share of the whole, second of the video] where some of it is to be slower.
## head: [second, down, to his left] (degrees). elbow: [second, left elbow lifted outwards 0 .. 1].
const CUP := [Vector3(-0.012, -0.098, -0.02), Vector3(0.72, 0.12, -0.68), Vector3(0.12, 1, 0.12)]  # for a shot: his left palm round the right hand from below
const FORE := ["gun", Vector3(-0.01, 0.0, -0.27), Vector3(0.55, 0.12, -0.8), Vector3(0.25, 1, 0)]
const MOVES := {
	"player": {"from": 0.05, "to": 4.95,
		"gun": [[0.45, Vector3(-0.10, -0.10, 0.40), Vector3(0.02, 0.96, 0.28), Vector3(0, 0.3, -0.95)], [0.56, Vector3(-0.10, -0.09, 0.40), Vector3(0.02, 0.97, 0.24), Vector3(0, 0.25, -0.97)],
			[0.60, Vector3(-0.10, -0.09, 0.45), Vector3(0.03, 0.62, 0.8), Vector3(0.5, 0.55, -0.5)], [0.65, Vector3(-0.09, -0.08, 0.50), Vector3(0.05, 0.12, 1), Vector3(0.95, 0.25, 0)], [0.70, Vector3(-0.09, -0.09, 0.50), Vector3(0.05, 0.06, 1), Vector3(0.95, 0.3, 0)],
			[0.75, Vector3(-0.08, -0.08, 0.45), Vector3(0, 0.3, 0.95), Vector3(0.6, 0.6, -0.2)], [0.80, Vector3(-0.07, -0.08, 0.39), Vector3(0, 0.68, 0.74), Vector3(-0.35, 0.65, -0.6)], [0.91, Vector3(-0.05, -0.05, 0.32), Vector3(0, 0.66, 0.75), Vector3(-0.42, 0.7, -0.6)],
			[1.06, Vector3(-0.04, -0.05, 0.3), Vector3(0, 0.62, 0.78), Vector3(-0.42, 0.72, -0.55)], [1.48, Vector3(-0.03, -0.08, 0.29), Vector3(0, 0.54, 0.84), Vector3(-0.35, 0.76, -0.45)], [1.74, Vector3(-0.02, -0.11, 0.29), Vector3(0, 0.5, 0.86), Vector3(-0.3, 0.75, -0.4)],
			[1.81, Vector3(-0.02, -0.075, 0.285), Vector3(0, 0.54, 0.84), Vector3(-0.28, 0.75, -0.42)], [1.94, Vector3(-0.02, -0.13, 0.31), Vector3(0, 0.36, 0.93), Vector3(-0.15, 0.9, -0.3)], [2.12, Vector3(-0.03, -0.19, 0.33), Vector3(0, 0.22, 0.97), Vector3(0, 1, -0.2)],
			[2.24, Vector3(-0.03, -0.15, 0.33), Vector3(0.05, 0.2, 0.97), Vector3(0, 1, -0.2)], [2.33, Vector3(-0.03, -0.13, 0.35), Vector3(0.1, 0.05, 1), Vector3(-0.05, 1, 0)], [2.47, Vector3(-0.02, -0.14, 0.35), Vector3(0.12, -0.02, 1), Vector3(0, 1, 0)],
			[2.64, Vector3(-0.02, -0.16, 0.36), Vector3(0.12, -0.02, 1), Vector3(0, 1, 0)], [2.74, Vector3(-0.03, -0.17, 0.32), Vector3(0.1, -0.02, 1), Vector3(0, 1, 0)], [2.90, Vector3(-0.04, -0.19, 0.30), Vector3(0.08, 0, 1), Vector3(0, 1, 0)],
			[2.97, Vector3(-0.07, -0.20, 0.37), Vector3(0, 0.02, 1), Vector3(0, 1, 0)], [3.06, Vector3(-0.09, -0.22, 0.38), Vector3(0, 0, 1), Vector3(0, 1, 0)], [3.15, Vector3(-0.11, -0.28, 0.40), Vector3(0, -0.08, 1), Vector3(0, 1, 0)],
			[3.32, Vector3(-0.14, -0.40, 0.41), Vector3(0, -0.5, 0.87), Vector3(0, 0.87, 0.5)], [3.41, Vector3(-0.14, -0.33, 0.43), Vector3(0, -0.3, 0.95), Vector3(0, 0.95, 0.3)], [3.52, Vector3(-0.14, -0.20, 0.42), Vector3(0, 0.25, 0.97), Vector3(0, 0.97, -0.25)],
			[3.64, Vector3(-0.13, -0.07, 0.38), Vector3(0, 0.90, 0.42), Vector3(-0.05, 0.4, -0.9)], [3.74, Vector3(-0.13, -0.04, 0.35), Vector3(0, 0.95, 0.3), Vector3(-0.15, 0.3, -0.95)], [3.85, Vector3(-0.13, -0.08, 0.32), Vector3(0, 0.95, 0.32), Vector3(-0.15, 0.3, -0.95)],
			[3.99, Vector3(-0.12, -0.16, 0.30), Vector3(0.05, 0.68, 0.74), Vector3(-0.12, 0.74, -0.66)], [4.14, Vector3(-0.11, -0.19, 0.30), Vector3(0.05, 0.58, 0.8), Vector3(-0.12, 0.8, -0.58)], [4.32, Vector3(-0.11, -0.18, 0.30), Vector3(0.05, 0.6, 0.8), Vector3(-0.12, 0.8, -0.6)],
			[4.43, Vector3(-0.12, -0.08, 0.33), Vector3(0, 0.93, 0.36), Vector3(-0.05, 0.36, -0.93)], [4.52, Vector3(-0.13, -0.06, 0.35), Vector3(0, 0.94, 0.32), Vector3(0, 0.32, -0.94)],
			[4.66, Vector3(-0.12, -0.20, 0.37), Vector3(0, 0.35, 0.93), Vector3(0, 0.93, -0.35)], [4.78, Vector3(-0.09, -0.29, 0.37), Vector3(0, 0, 1), Vector3(0, 1, 0)]],
		"left": [[0.05, "free"], [0.18, "pouch"], [0.24, "pouch"], [0.45, "body", Vector3(0.09, -0.38, 0.28), Vector3(-0.2, 0.45, 0.88), Vector3(-1, 0, -0.1)], [0.62, "body", Vector3(0.08, -0.37, 0.31), Vector3(-0.2, 0.5, 0.85), Vector3(-1, 0, -0.1)], [0.75, "body", Vector3(0.05, -0.33, 0.36), Vector3(-0.15, 0.8, 0.6), Vector3(-1, 0, 0)],
			[0.91, "well", 0.17], [1.06, "well", 0.115], [1.48, "well", 0.06], [1.72, "well", 0.014], [1.80, "well", 0.0], [1.87, "well", 0.0],
			[2.03, "gun", Vector3(-0.04, -0.055, -0.03), Vector3(0.35, 0.1, -0.9), Vector3(0.9, 0.1, 0.35)], [2.18, "gun", Vector3(-0.04, -0.055, -0.03), Vector3(0.35, 0.1, -0.9), Vector3(0.9, 0.1, 0.35)], [2.29, "gun", Vector3(-0.06, 0.12, -0.05), Vector3(0.6, 0.6, -0.4), Vector3(0.6, -0.8, 0)],
			[2.38, "part", Vector3(0.0, 0.066, 0.0), Vector3(1, -0.1, -0.15), Vector3(-0.1, -1, 0)], [2.62, "part", Vector3(0.0, 0.066, 0.0), Vector3(1, -0.1, 0.0), Vector3(-0.1, -1, 0)], [2.91, "part", Vector3(0.0, 0.066, 0.0), Vector3(1, -0.1, 0.1), Vector3(-0.1, -1, 0)],
			[2.99, "body", Vector3(0.17, -0.02, 0.17), Vector3(-0.55, 0.75, 0.3), Vector3(-0.3, -0.5, 0.8)], [3.07, "body", Vector3(0.22, -0.06, 0.20), Vector3(-0.35, 0.8, 0.45), Vector3(-0.5, -0.4, 0.75)], [3.17, "body", Vector3(0.21, -0.36, 0.26), Vector3(-0.2, -0.5, 0.8), Vector3(-0.3, -0.8, -0.4)], [3.30, "knee"], [4.50, "knee"],
			[4.72, "gun", Vector3(-0.04, -0.07, -0.02), Vector3(0.35, 0.1, -0.9), Vector3(0.9, 0.1, 0.35)], [4.82, "gun", Vector3(-0.04, -0.06, -0.02), Vector3(0.35, 0.1, -0.9), Vector3(0.9, 0.1, 0.35)], [4.95, "free"]],
		"hand": [[0.05, "rest"], [0.24, "hold"], [1.86, "open"], [2.0, "cup"], [2.22, "open"], [2.37, "over"], [2.93, "open"], [3.2, "rest"], [4.6, "open"], [4.72, "cup"]],
		"rhand": [[0.05, "grip"], [3.58, "loose"], [3.84, "check"], [4.38, "loose"], [4.50, "grip"]],
		"slip": [[3.52, 0.0, 0.0], [3.66, 0.055, 14.0], [3.76, 0.03, 4.0], [3.88, -0.05, 0.0], [4.34, -0.05, 0.0], [4.44, 0.04, 8.0], [4.53, 0.0, 0.0]],
		"pace": [[0.0, 0.05], [0.53, 3.1], [1.0, 4.95]],
		"elbow": [[2.28, 0.0], [2.42, 1.0], [2.90, 1.0], [3.10, 0.0]],
		"head": [[0.45, 26, 2], [0.62, 28, 2], [0.95, 32, 4], [1.80, 35, 4], [2.12, 26, 3], [2.33, 18, 0], [2.90, 22, 0], [3.15, 26, 0], [3.40, 30, -3], [3.64, 12, -4], [3.82, 10, -6], [4.05, 25, -7], [4.32, 25, -7], [4.48, 8, 0], [4.66, 0, 26], [4.80, 3, 30]],
		"part": [[0.0, 0.0], [2.64, 0.0], [2.72, 1.0], [2.92, 1.0], [2.96, 0.0], [3.90, 0.0], [3.98, 0.8], [4.31, 0.8], [4.36, 0.0]],
		"does": [[0.24, "new"], [0.585, "flip"], [1.80, "in"], [2.71, "back"], [2.95, "shut"], [3.60, "hop"], [3.86, "catch"], [3.97, "back"], [4.35, "shut"], [4.51, "catch"]]},
	"pistol": {"from": 0.8, "to": 2.18,
		"gun": [[0.86, Vector3(-0.06, -0.08, 0.42), Vector3(0.05, 0, 1), Vector3(0, 1, 0)], [0.97, Vector3(-0.05, -0.08, 0.38), Vector3(0.75, 0.0, 0.7), Vector3(-0.3, 0.95, 0.1)], [1.05, Vector3(-0.05, -0.08, 0.37), Vector3(0.75, 0.05, 0.7), Vector3(-0.3, 0.95, 0.1)],
			[1.15, Vector3(-0.05, -0.09, 0.37), Vector3(0.6, 0.45, 0.7), Vector3(-0.4, 0.85, -0.2)], [1.26, Vector3(-0.05, -0.10, 0.37), Vector3(0.6, 0.42, 0.7), Vector3(-0.35, 0.85, -0.2)], [1.37, Vector3(-0.06, -0.12, 0.38), Vector3(0.7, 0.12, 0.7), Vector3(-0.1, 1, 0)],
			[1.47, Vector3(-0.06, -0.13, 0.37), Vector3(0.82, 0.24, 0.52), Vector3(-0.2, 0.96, -0.1)], [1.66, Vector3(-0.06, -0.13, 0.37), Vector3(0.80, 0.27, 0.52), Vector3(-0.2, 0.96, -0.1)], [1.78, Vector3(-0.05, -0.12, 0.36), Vector3(0.78, 0.4, 0.5), Vector3(-0.3, 0.9, -0.2)],
			[1.83, Vector3(-0.05, -0.095, 0.36), Vector3(0.76, 0.42, 0.5), Vector3(-0.3, 0.9, -0.2)], [1.95, Vector3(-0.05, -0.11, 0.37), Vector3(0.6, 0.12, 0.8), Vector3(-0.1, 1, 0)], [2.06, Vector3(-0.06, -0.08, 0.41), Vector3(0.05, 0.0, 1), Vector3(0, 1, 0)]],
		"left": [[0.80, "free"], [0.86, "gun", Vector3(-0.04, -0.055, -0.03), Vector3(0.35, 0.1, -0.9), Vector3(0.9, 0.1, 0.35)], [0.97, "gun", Vector3(-0.05, -0.09, -0.02), Vector3(0.35, 0.1, -0.9), Vector3(0.9, 0.1, 0.35)], [1.10, "body", Vector3(0.13, -0.34, 0.28), Vector3(-0.2, -0.2, 0.9), Vector3(-0.8, 0.3, 0)],
			[1.24, "pouch"], [1.34, "pouch"], [1.52, "body", Vector3(0.13, -0.32, 0.32), Vector3(-0.5, 0.3, 0.8), Vector3(-0.6, 0.0, -0.6)], [1.66, "well", 0.17], [1.72, "well", 0.115], [1.80, "well", 0.0], [1.86, "well", 0.0],
			[1.96, "gun", Vector3(-0.04, -0.055, -0.03), Vector3(0.35, 0.1, -0.9), Vector3(0.9, 0.1, 0.35)], [2.10, "gun", Vector3(-0.04, -0.055, -0.03), Vector3(0.35, 0.1, -0.9), Vector3(0.9, 0.1, 0.35)], [2.18, "free"]],
		"hand": [[0.80, "cup"], [1.0, "open"], [1.30, "hold"], [1.84, "open"], [1.95, "cup"]],
		"head": [[0.86, 2, 0], [1.05, 10, 4], [1.40, 16, 6], [1.75, 18, 6], [1.95, 8, 2], [2.10, 0, 0]],
		"part": [[0.0, 1.0], [2.01, 1.0], [2.04, 0.0]],
		"does": [[1.13, "drop"], [1.30, "new"], [1.80, "in"], [2.03, "shut"]]},
	"smg": {"from": 2.9, "to": 5.75,
		"gun": [[3.0, Vector3(-0.08, -0.17, 0.27), Vector3(0.1, 0.05, 1), Vector3(0, 1, 0)], [3.25, Vector3(-0.08, -0.17, 0.28), Vector3(0.1, 0.06, 1), Vector3(0, 1, 0)], [3.42, Vector3(-0.08, -0.165, 0.25), Vector3(0.12, 0.18, 1), Vector3(0, 1, -0.1)],
			[3.58, Vector3(-0.08, -0.17, 0.26), Vector3(0.34, 0.45, 1), Vector3(-0.28, 1, -0.4)], [4.12, Vector3(-0.08, -0.18, 0.26), Vector3(0.34, 0.43, 1), Vector3(-0.28, 1, -0.4)], [4.21, Vector3(-0.09, -0.155, 0.26), Vector3(0.30, 0.52, 1), Vector3(-0.38, 1, -0.45)],
			[4.38, Vector3(-0.08, -0.175, 0.26), Vector3(0.34, 0.44, 1), Vector3(-0.28, 1, -0.4)], [4.74, Vector3(-0.08, -0.18, 0.26), Vector3(0.34, 0.44, 1), Vector3(-0.28, 1, -0.4)], [4.86, Vector3(-0.08, -0.155, 0.26), Vector3(0.34, 0.47, 1), Vector3(-0.28, 1, -0.4)],
			[5.10, Vector3(-0.08, -0.17, 0.26), Vector3(0.34, 0.44, 1), Vector3(-0.28, 1, -0.4)], [5.20, Vector3(-0.08, -0.215, 0.27), Vector3(0.28, 0.3, 1), Vector3(-0.1, 1, -0.3)], [5.36, Vector3(-0.08, -0.17, 0.27), Vector3(0.1, 0.05, 1), Vector3(0, 1, 0)], [5.6, Vector3(-0.08, -0.17, 0.27), Vector3(0.1, 0.05, 1), Vector3(0, 1, 0)]],
		"left": [[2.9, "free"], [2.98, "fore"], [3.06, "fore"], [3.18, "gun", Vector3(-0.13, 0.08, -0.30), Vector3(0.3, 0.8, -0.4), Vector3(1, 0, 0)], [3.27, "part", Vector3(-0.055, 0.075, -0.29), Vector3(0.15, 0.95, -0.2), Vector3(1, 0, 0.1)], [3.42, "part", Vector3(-0.055, 0.075, -0.29), Vector3(0.15, 0.95, -0.1), Vector3(1, 0, 0.1)],
			[3.52, "gun", Vector3(-0.15, 0.15, -0.20), Vector3(0.1, 0.95, -0.1), Vector3(1, 0, 0.2)], [3.70, "body", Vector3(0.20, -0.32, 0.22), Vector3(0, -0.6, 0.7), Vector3(-0.8, 0, 0)], [3.80, "pouch"], [3.88, "pouch"], [4.04, "body", Vector3(0.20, -0.30, 0.36), Vector3(-0.8, 0.1, 0.6), Vector3(-0.3, 0.3, -0.9)],
			[4.14, "gun", Vector3(-0.055, -0.15, -0.10), Vector3(0.85, 0.35, -0.4), Vector3(0.3, 0, 0.95)], [4.24, "gun", Vector3(-0.20, -0.16, -0.18), Vector3(0.7, 0.5, -0.4), Vector3(0.5, 0, 0.85)], [4.40, "body", Vector3(0.17, -0.34, 0.36), Vector3(-0.5, 0.6, 0.5), Vector3(-0.8, 0, -0.5)],
			[4.54, "well", 0.17], [4.66, "well", 0.10], [4.82, "well", 0.0], [4.92, "well", 0.0], [5.0, "gun", Vector3(-0.17, -0.08, -0.12), Vector3(0.8, 0.3, -0.4), Vector3(0.3, 0.8, 0)], [5.09, "gun", Vector3(-0.13, 0.22, -0.20), Vector3(0.75, 0.6, -0.2), Vector3(0.5, -0.8, 0)],
			[5.165, "part", Vector3(-0.045, 0.09, -0.29), Vector3(0.85, 0.05, -0.3), Vector3(0.1, -1, 0)], [5.24, "gun", Vector3(-0.15, -0.07, -0.22), Vector3(0.7, -0.4, -0.4), Vector3(0.3, -0.5, 0.6)], [5.42, "fore"], [5.66, "fore"], [5.75, "free"]],
		"hand": [[2.9, "cup"], [3.1, "open"], [3.25, "over"], [3.47, "open"], [3.84, "hold"], [4.90, "open"], [5.36, "cup"]],
		"elbow": [[3.05, 0.0], [3.25, 0.4], [3.48, 0.4], [3.7, 0.0], [5.0, 0.0], [5.12, 0.8], [5.2, 0.8], [5.34, 0.0]],
		"head": [[3.0, 4, 0], [3.3, 6, 6], [3.6, 12, 8], [4.2, 20, 8], [4.8, 20, 8], [5.1, 8, 6], [5.4, 2, 0]],
		"part": [[0.0, 0.0], [3.29, 0.0], [3.41, 1.0], [5.155, 1.0], [5.18, 0.0]],
		"does": [[3.40, "back"], [3.84, "new"], [4.17, "rip"], [4.82, "in"], [5.165, "shut"]]},
	"rifle": {"from": 0.0, "to": 1.0,
		"gun": [[0.05, Vector3(-0.12, -0.15, 0.20), Vector3(0.05, 0.05, 1), Vector3(0.12, 1, 0)], [0.17, Vector3(-0.12, -0.15, 0.18), Vector3(0.05, 0.08, 1), Vector3(0.2, 1, 0)], [0.28, Vector3(-0.11, -0.17, 0.20), Vector3(0.12, 0.2, 1), Vector3(-0.08, 1, -0.2)], [0.36, Vector3(-0.11, -0.17, 0.20), Vector3(0.12, 0.22, 1), Vector3(-0.1, 1, -0.2)], [0.67, Vector3(-0.11, -0.18, 0.20), Vector3(0.12, 0.2, 1), Vector3(-0.08, 1, -0.2)],
			[0.705, Vector3(-0.11, -0.155, 0.20), Vector3(0.12, 0.23, 1), Vector3(-0.08, 1, -0.2)], [0.82, Vector3(-0.12, -0.15, 0.20), Vector3(0.05, 0.05, 1), Vector3(0.16, 1, 0)], [0.95, Vector3(-0.12, -0.15, 0.21), Vector3(0.05, 0.05, 1), Vector3(0.1, 1, 0)]],
		"left": [[0.0, "free"], [0.05, "fore"], [0.22, "fore"], [0.30, "gun", Vector3(-0.03, -0.15, -0.14), Vector3(0.3, 0.75, -0.5), Vector3(0.9, 0, 0.3)], [0.345, "gun", Vector3(-0.03, -0.16, -0.14), Vector3(0.3, 0.75, -0.5), Vector3(0.9, 0, 0.3)], [0.40, "gun", Vector3(-0.09, -0.26, -0.12), Vector3(0.2, -0.3, -0.8), Vector3(0.8, 0.3, 0.3)], [0.46, "pouch"], [0.50, "pouch"],
			[0.59, "body", Vector3(0.12, -0.36, 0.30), Vector3(-0.3, 0.5, 0.8), Vector3(-0.9, 0, -0.2)], [0.64, "well", 0.12], [0.70, "well", 0.0], [0.735, "well", 0.0], [0.81, "fore"], [0.96, "fore"], [1.0, "free"]],
		"right": [[0.0, "grip"], [0.06, "part", Vector3(0.09, 0.05, 0.05), Vector3(-0.5, 0.35, -0.8), Vector3(-0.8, -0.5, 0.2)], [0.10, "part", Vector3(0.08, 0.055, 0.05), Vector3(-0.7, 0.5, -0.5), Vector3(-0.5, -0.8, 0)], [0.18, "part", Vector3(0.08, 0.055, 0.05), Vector3(-0.7, 0.5, -0.5), Vector3(-0.5, -0.8, 0)], [0.24, "grip"], [0.82, "grip"],
			[0.87, "part", Vector3(0.08, 0.05, 0.07), Vector3(-0.6, 0.5, -0.6), Vector3(-0.4, 0, -0.9)], [0.93, "part", Vector3(0.09, 0.04, 0.06), Vector3(-0.5, 0.35, -0.8), Vector3(-0.8, -0.5, 0)], [0.97, "grip"]],
		"hand": [[0.0, "cup"], [0.23, "open"], [0.28, "over"], [0.355, "open"], [0.485, "hold"], [0.725, "open"], [0.80, "cup"]],
		"rhand": [[0.0, "grip"], [0.03, "over"], [0.22, "grip"], [0.83, "over"], [0.955, "grip"]],
		"head": [[0.05, 3, -6], [0.2, 6, -6], [0.4, 14, 4], [0.7, 16, 4], [0.85, 4, -4], [0.97, 2, -2]],
		"part": [[0.0, 0.0], [0.10, 0.0], [0.17, 1.0], [0.87, 1.0], [0.92, 0.0]],
		"does": [[0.16, "shell"], [0.345, "drop"], [0.485, "new"], [0.70, "in"], [0.92, "shut"]]},
	"bolt": {"from": 0.0, "to": 1.0,
		"gun": [[0.12, Vector3(-0.12, -0.15, 0.20), Vector3(0.05, 0.05, 1), Vector3(0.12, 1, 0)], [0.45, Vector3(-0.12, -0.15, 0.18), Vector3(0.05, 0.09, 1), Vector3(0.2, 1, 0)], [0.85, Vector3(-0.12, -0.15, 0.20), Vector3(0.05, 0.05, 1), Vector3(0.08, 1, 0)]],
		"left": [[0.0, "free"], [0.12, "fore"], [0.90, "fore"], [1.0, "free"]],
		"right": [[0.0, "grip"], [0.18, "part", Vector3(0.09, 0.05, 0.05), Vector3(-0.5, 0.35, -0.8), Vector3(-0.8, -0.5, 0.2)], [0.27, "part", Vector3(0.08, 0.055, 0.05), Vector3(-0.7, 0.5, -0.5), Vector3(-0.5, -0.8, 0)], [0.48, "part", Vector3(0.08, 0.055, 0.05), Vector3(-0.7, 0.5, -0.5), Vector3(-0.5, -0.8, 0)], [0.72, "part", Vector3(0.09, 0.04, 0.06), Vector3(-0.5, 0.35, -0.8), Vector3(-0.8, -0.5, 0)], [0.88, "grip"]],
		"hand": [[0.0, "cup"]],
		"rhand": [[0.0, "grip"], [0.10, "over"], [0.80, "grip"]],
		"head": [[0.1, 3, -6], [0.85, 3, -4]],
		"part": [[0.0, 0.0], [0.27, 0.0], [0.44, 1.0], [0.50, 1.0], [0.66, 0.0]],
		"does": [[0.43, "shell"], [0.65, "shut"]]},
}
## What moves back how far, the magazine's middle, its lean and length.
const GUNS := {
	"pistol": {"back": Vector3(0, 0, 0.045), "mag": Vector3(0, -0.035, 0.012), "lean": 0.2, "long": 0.12},
	"smg": {"back": Vector3(0, 0.02, 0.12), "mag": Vector3(0, -0.075, -0.12), "lean": -0.12, "long": 0.2},
	"rifle": {"back": Vector3(0, 0, 0.09), "mag": Vector3(0, -0.09, -0.14), "lean": 0.0, "long": 0.11},
}

static var _meshes := {}

var rig: D4Rig
var on := false
var brace := false       # a submachine gun: the left hand on it whenever he aims
var kind := ""
var share := 0.0         # 0 .. 1

var _grab := Vector3.ZERO  # D22Rush: his left hand holds somebody there (world), so much
var _grab_w := 0.0
var _grab_f := Vector3.ZERO
var _grab_p := Vector3.DOWN
var _right := Vector3.ZERO
var _right_w := 0.0
var _point := Transform3D.IDENTITY
var _point_w := 0.0
var _point_gun: MeshInstance3D
var _look := Vector3.ZERO
var _look_w := 0.0
var both := false          # Player 1: both hands on the pistol when he shoots (_both_hands)
var fire := false          # he shoots without AIM just now (D22Pistol)
var aim_at := Vector3.INF  # (world) there the barrel points
var _both_w := 0.0
var _up_w := 0.0
var _jolt := Vector3.ZERO
var _jolt_t := 0.0
var _gun: MeshInstance3D
var _g := {}
var _secs := 1.0
var _real := false
var _home := Transform3D.IDENTITY   # the gun in his hand
var _whole: Mesh
var _part: MeshInstance3D
var _mag: MeshInstance3D            # in the gun
var _new: MeshInstance3D            # in his left hand
var _in_gun := true
var _done := 0
var _loud := false


static func _f(key: String) -> float:
	return float(Config.value("d22_reload", key))


static func allowed() -> bool:
	return Config.has_value("d22_reload", "enabled") and bool(Config.value("d22_reload", "enabled"))


static func of(r: D4Rig) -> D22Reload:
	var m := r.skeleton.get_node_or_null("Reload") as D22Reload
	if m == null:
		m = D22Reload.new()
		m.name = "Reload"
		m.rig = r
		m.active = false
		m.set_process(false)
		r.skeleton.add_child(m)
		before_clothes(m)
	return m


## The cloth follows the arms, so what moves the arms comes first.
static func before_clothes(m: SkeletonModifier3D) -> void:
	for c: Node in m.get_parent().get_children():
		if c is D19Clothes:
			if c.get_index() < m.get_index():
				m.get_parent().move_child(m, c.get_index())
			return


# --- the guns, whole and in parts ----------------------------------------------------------------------------------

static func gun_kind(gun: Node) -> String:
	return "rifle" if gun.name.begins_with("Rifle") else str(gun.get_meta("kind", "pistol"))


## what: "whole", "body", "part" (slide, handle, bolt), "mag", "shell"
static func piece(of_kind: String, what: String, silent := false) -> Mesh:
	var key := of_kind + what + str(silent)
	if _meshes.has(key):
		return _meshes[key]
	var s := D18Shapes.new()
	var body := what in ["whole", "body"]
	var mag := Transform3D()
	if what == "whole":
		var g: Dictionary = GUNS[of_kind]
		mag = Transform3D(Basis(Vector3.RIGHT, g["lean"]), g["mag"])
	match of_kind:
		"pistol":
			if body:
				s.cyl("steel", 0.011, 0.19, Vector3(0, 0.045, -0.075), "z", 8)
				s.box("dark", Vector3(0.026, 0.02, 0.17), Vector3(0, 0.02, -0.065))
				s.box("dark", Vector3(0.028, 0.12, 0.045), Vector3(0, -0.035, 0.012), Basis(Vector3.RIGHT, 0.2))
				if silent:
					s.cyl("dark", 0.019, 0.17, Vector3(0, 0.045, -0.25), "z", 12)
			if what in ["whole", "part"]:
				s.box("steel", Vector3(0.03, 0.036, 0.2), Vector3(0, 0.045, -0.07))
				s.box("steel", Vector3(0.008, 0.014, 0.01), Vector3(0, 0.068, 0.015))
			if what == "mag":
				s.box("bright", Vector3(0.02, 0.12, 0.032), Vector3.ZERO)
				s.box("dark", Vector3(0.026, 0.012, 0.042), Vector3(0, -0.06, -0.002))
				s.box("brass", Vector3(0.012, 0.012, 0.024), Vector3(0, 0.063, -0.003))
		"smg":
			if body:
				s.box("dark", Vector3(0.04, 0.06, 0.3), Vector3(0, 0.035, -0.06))
				s.box("dark", Vector3(0.046, 0.05, 0.15), Vector3(0, 0.02, -0.27))
				s.cyl("steel", 0.02, 0.2, Vector3(0, 0.065, -0.24), "z", 8)
				s.cyl("steel", 0.012, 0.12, Vector3(0, 0.03, -0.39), "z", 8)
				s.box("dark", Vector3(0.03, 0.12, 0.045), Vector3(0, -0.045, 0.012), Basis(Vector3.RIGHT, 0.25))
				s.box("dark", Vector3(0.022, 0.022, 0.2), Vector3(0, 0.045, 0.17))
				s.box("dark", Vector3(0.03, 0.12, 0.025), Vector3(0, 0.01, 0.27))
				s.box("steel", Vector3(0.028, 0.03, 0.012), Vector3(0, 0.095, -0.33))
				s.box("steel", Vector3(0.028, 0.026, 0.02), Vector3(0, 0.08, 0.05))
			if what in ["whole", "part"]:
				s.cyl("bright", 0.007, 0.05, Vector3(-0.035, 0.07, -0.29), "x", 6)
			if what in ["whole", "mag"]:
				for i in 3:  # a little bent
					var b := Basis(Vector3.RIGHT, -0.13 * (i - 1))
					s.box("steel", Vector3(0.022, 0.072, 0.038), mag * Vector3(0, 0.066 * (1 - i), -0.009 * absf(i - 1.0) - 0.006 * i), mag.basis * b)
		"rifle":
			if body:
				s.box("dark", Vector3(0.05, 0.085, 0.46), Vector3(0, 0, -0.1))
				s.cyl("steel", 0.015, 0.75, Vector3(0, 0.015, -0.7), "z", 8)
				s.cyl("dark", 0.03, 0.26, Vector3(0, 0.015, -1.16), "z", 10)
				s.box("wood", Vector3(0.045, 0.11, 0.36), Vector3(0, -0.035, 0.28), Basis(Vector3.RIGHT, 0.1))
				s.box("dark", Vector3(0.035, 0.12, 0.045), Vector3(0, -0.09, 0.05), Basis(Vector3.RIGHT, 0.3))
				s.cyl("steel", 0.032, 0.34, Vector3(0, 0.095, -0.06), "z", 10)
				s.cyl("dark", 0.04, 0.07, Vector3(0, 0.095, -0.25), "z", 10)
				for x: float in [-0.12, 0.12]:
					s.box("steel", Vector3(0.012, 0.24, 0.012), Vector3(x * 0.6, -0.11, -0.52), Basis(Vector3.BACK, x * 3.0))
			if what in ["whole", "part"]:
				s.cyl("bright", 0.011, 0.12, Vector3(0.018, 0.03, 0.05), "z", 8)
				s.cyl("bright", 0.006, 0.05, Vector3(0.045, 0.03, 0.05), "x", 6)
				s.ball("dark", 0.013, Vector3(0.075, 0.03, 0.05), 8)
			if what in ["whole", "mag"]:
				s.box("dark", Vector3(0.03, 0.11, 0.07), mag.origin)
	if what == "shell":
		s.cyl("brass", 0.007, 0.05 if of_kind == "rifle" else 0.022, Vector3.ZERO, "z", 6)
	var out := s.mesh({"steel": D18Shapes.material(Color(0.3, 0.31, 0.35), 0.25, 0.55, 0.1), "dark": D18Shapes.material(Color(0.045, 0.045, 0.05), 0.5, 0.2), "bright": D18Shapes.material(Color(0.62, 0.64, 0.68), 0.25, 0.5, 0.15), "brass": D18Shapes.material(Color(1.0, 0.72, 0.25), 0.3, 0.5, 0.5), "wood": D18Shapes.material(Color(0.24, 0.13, 0.06), 0.7)})
	_meshes[key] = out
	return out


## A guard's pistol becomes a submachine gun (the same bullets, only another gun to look at).
static func give_smg(r: D4Rig) -> void:
	var gun := r.find_child("Pistol", true, false) as MeshInstance3D
	if gun:
		gun.mesh = piece("smg", "whole")
		gun.set_meta("kind", "smg")
		D22Hands.pose(r, 0, "cup")
		var m := of(r)
		m._gun = gun
		m.brace = true
		m.set_process(true)


# --- start, stop, every frame ----------------------------------------------------------------------------------------------

## `real`: in real seconds also while the game is slowed down.
func start(what: String, gun: MeshInstance3D, seconds: float, real := false) -> void:
	if not allowed() or gun == null or not MOVES.has(what):
		return
	if on:
		stop()
	kind = what
	_gun = gun
	_g = GUNS[gun_kind(gun)]
	_secs = maxf(seconds, 0.1)
	_real = real
	_home = gun.transform
	_whole = gun.mesh
	_in_gun = true
	_done = 0
	share = 0.0
	var k := gun_kind(gun)
	gun.mesh = piece(k, "body", _whole == D22Pistol._mesh)
	_part = _piece_on(gun, piece(k, "part"))
	_mag = _piece_on(gun, piece(k, "mag"))
	_mag.transform = _mag_home()
	_new = _piece_on(get_skeleton(), piece(k, "mag"))
	_new.visible = false
	var cam := rig.get_viewport().get_camera_3d()
	_loud = cam != null and cam.global_position.distance_to(rig.global_position) < _f("heard")
	on = true
	active = true
	set_process(true)


func stop() -> void:
	if not on:
		return
	on = false
	D22Hands.pose(rig, 0, "cup" if brace else "rest")
	D22Hands.pose(rig, 1, "grip")
	_wake()
	set_process(brace or _jolt != Vector3.ZERO)
	if is_instance_valid(_gun):
		_gun.mesh = _whole
		_gun.transform = _home
	for n: Node in [_part, _mag, _new]:
		if is_instance_valid(n):
			n.queue_free()
	over.emit()


func _piece_on(parent: Node, mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.layers = _gun.layers
	parent.add_child(m)
	return m


func _mag_home() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, _g["lean"]), _g["mag"])


func _process(delta: float) -> void:
	if _jolt != Vector3.ZERO:
		_jolt_t += delta
		if _jolt_t > 0.7:
			_jolt = Vector3.ZERO
			_wake()
			if not on and not brace and not both:
				set_process(false)
				return
	if not is_instance_valid(_gun):
		if _jolt != Vector3.ZERO:
			return
		on = false
		brace = false
		active = false
		set_process(false)
		if is_instance_valid(_new):
			_new.queue_free()
		return
	if on:
		share += delta / (maxf(Engine.time_scale, 0.05) if _real else 1.0) / _secs
		var does: Array = MOVES[kind]["does"]
		while _done < does.size() and _time() >= does[_done][0]:
			_do(does[_done][1])
			_done += 1
		if share >= 1.0:
			stop()
	else:
		active = _grab_w > 0.0 or _right_w > 0.0 or _point_w > 0.0 or _look_w > 0.0 or _jolt != Vector3.ZERO or both and _gun.visible or brace and _gun.visible and (rig.current().begins_with("pal/aim") or rig.current() in ["pal/duck", "hg/alert"])


func _do(what: String) -> void:
	match what:
		"new":
			_new.visible = true
			_sound("hit_cloth", 1.5)
		"flip", "drop", "rip":
			_mag.visible = false
			_in_gun = false
			var b := _gun.global_basis
			var ahead := -rig.global_basis.z
			var left := -rig.global_basis.x
			var v := -b.y * 0.7
			if what == "flip":
				v = -b.y * 1.6 + ahead * 1.9 + Vector3.UP * 0.2
			elif what == "rip":
				v = left * 2.0 + ahead * 0.5 + Vector3.UP * 0.6
			_let_fall(_mag.mesh, _gun.global_transform * _mag_home(), v, Vector3(9.0 if what == "flip" else 3.0, 2.0, 5.0), _f("lies"))
			_sound("choice_tick", 0.8)
		"in":
			_new.visible = false
			_mag.visible = true
			_in_gun = true
			_sound("fin_joint_crack", 1.25)
		"shell":
			_let_fall(piece(gun_kind(_gun), "shell"), _gun.global_transform * Transform3D(Basis(), Vector3(0.04, 0.05, 0.0)), rig.global_basis.x * 1.4 + Vector3.UP * 1.6, Vector3(11, 7, 3), 2.5)
			_sound("choice_tick", 1.1)
		"back":
			_sound("choice_tick", 0.9)
		"shut":
			_sound("fin_joint_crack", 1.75)
		"hop":
			_sound("hit_cloth", 1.9)
		"catch":
			_sound("choice_tick", 1.5)


func _sound(cue: String, pitch: float) -> void:
	if _loud:
		AudioCues.play(cue, pitch)


func _let_fall(mesh: Mesh, at: Transform3D, v: Vector3, spin: Vector3, lies: float) -> void:
	var p := Piece.new()
	p.mesh = mesh
	p.top_level = true
	p.layers = _gun.layers
	p.v = v
	p.spin = spin
	p.ground = rig.global_position.y + 0.018
	p.lies = lies
	p.loud = _loud
	p.real = _real
	rig.get_parent().add_child(p)
	p.global_transform = at


## A magazine or a shell on its way to the floor.
class Piece extends MeshInstance3D:
	var v := Vector3.ZERO
	var spin := Vector3.ZERO
	var ground := 0.0
	var lies := 4.0
	var loud := false
	var real := false
	var _still := false

	func _process(delta: float) -> void:
		if _still:
			lies -= delta
			if lies <= 0.0:
				queue_free()
			return
		var d := minf(delta / (maxf(Engine.time_scale, 0.05) if real else 1.0), 0.05)
		v.y -= 9.8 * d
		global_position += v * d
		if spin.length() > 0.01:
			global_basis = Basis(spin.normalized(), spin.length() * d) * global_basis
		if global_position.y <= ground:
			global_position.y = ground
			if v.y < -1.2:
				if loud:
					AudioCues.play("stick_block", clampf(2.6 + v.y * 0.1, 1.9, 2.6))
				v = Vector3(v.x * 0.45, -v.y * 0.28, v.z * 0.45)
				spin *= 0.5
			else:  # flat on its side
				_still = true
				global_basis = Basis(Vector3.UP, global_basis.get_euler().y) * Basis(Vector3.BACK, PI / 2)


# --- the arms ---------------------------------------------------------------------------------------------------------------------

static func _hold_key(keys: Array, t: float) -> String:
	var out: String = keys[0][1]
	for k: Array in keys:
		if t < k[0]:
			break
		out = k[1]
	return out


## The key before `t` (0 if it is before them all).
static func _key(keys: Array, t: float) -> int:
	var i := 0
	while i < keys.size() - 2 and t >= keys[i + 1][0]:
		i += 1
	return i


## A smooth way through the values of four keys: it does not stop at every one, only where it turns round or rests.
static func _flow(keys: Array, i: int, t: float, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> Vector3:
	var last := keys.size() - 1
	var t1: float = keys[i][0]
	var t2: float = keys[mini(i + 1, last)][0]
	if t >= t2:
		return c
	if t <= t1:
		return b
	var h := t2 - t1
	var before := maxf(t1 - float(keys[maxi(i - 1, 0)][0]), 0.0001)
	var after := maxf(float(keys[mini(i + 2, last)][0]) - t2, 0.0001)
	var x := (t - t1) / h
	var out := Vector3.ZERO
	for n in 3:
		var s0 := (b[n] - a[n]) / before
		var s1 := (c[n] - b[n]) / h
		var s2 := (d[n] - c[n]) / after
		var m1 := 0.0 if s0 * s1 <= 0.0 else signf(s1) * minf(absf((c[n] - a[n]) / (h + before)), 3.0 * minf(absf(s0), absf(s1)))
		var m2 := 0.0 if s1 * s2 <= 0.0 else signf(s1) * minf(absf((d[n] - b[n]) / (h + after)), 3.0 * minf(absf(s1), absf(s2)))
		out[n] = (2.0 * x * x * x - 3.0 * x * x + 1.0) * b[n] + (x * x * x - 2.0 * x * x + x) * h * m1 + (-2.0 * x * x * x + 3.0 * x * x) * c[n] + (x * x * x - x * x) * h * m2
	return out


## Element `what` of the keys at `t` (places and directions).
static func _at(keys: Array, t: float, what: int) -> Vector3:
	var i := _key(keys, t)
	var last := keys.size() - 1
	return _flow(keys, i, t, keys[maxi(i - 1, 0)][what], keys[i][what], keys[mini(i + 1, last)][what], keys[mini(i + 2, last)][what])


static func _num(keys: Array, t: float, what := 1) -> float:
	var i := _key(keys, t)
	var last := keys.size() - 1
	return _flow(keys, i, t, Vector3(keys[maxi(i - 1, 0)][what], 0, 0), Vector3(keys[i][what], 0, 0), Vector3(keys[mini(i + 1, last)][what], 0, 0), Vector3(keys[mini(i + 2, last)][what], 0, 0)).x


static func _part_at(keys: Array, t: float) -> float:
	if t <= keys[0][0]:
		return keys[0][1]
	var i := _key(keys, t)
	return lerpf(keys[i][1], keys[mini(i + 1, keys.size() - 1)][1], clampf(inverse_lerp(keys[i][0], keys[mini(i + 1, keys.size() - 1)][0], t), 0.0, 1.0))


## A gun whose muzzle (-z) looks there and whose top (y) there.
static func _held(muzzle: Vector3, top: Vector3) -> Basis:
	var z := -muzzle.normalized()
	var y := top.slide(z).normalized()
	return Basis(y.cross(z), y, z)


## A hand: fingers (y), palm (z).
static func _palm(fingers: Vector3, palm: Vector3) -> Basis:
	var y := fingers.normalized()
	var z := palm.slide(y).normalized()
	return Basis(y.cross(z), y, z)


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if _jolt != Vector3.ZERO:
		_shaken(sk)
	if not on:
		if _point_w > 0.0 or _right_w > 0.0 or _grab_w > 0.0 or _look_w > 0.0:
			_grapple(sk)
		elif both:
			_both_hands(sk, _delta)
		elif brace and is_instance_valid(_gun):  # only the left hand on the submachine gun
			var g := sk.get_bone_global_pose(sk.find_bone(B + "RightHand")).orthonormalized() * _gun.transform
			_reach(sk, 0, g * (FORE[1] as Vector3), 1.0, _palm(g.basis * (FORE[2] as Vector3), g.basis * (FORE[3] as Vector3)))
		return
	_both_w = 0.0
	if not is_instance_valid(_gun):
		return
	var hand := sk.find_bone(B + "RightHand")
	var m: Dictionary = MOVES[kind]
	var t := _time()
	var gun: Array = m["gun"]
	var w := smoothstep(m["from"], gun[0][0], t) * (1.0 - smoothstep(gun[-1][0], m["to"], t))
	_stand(sk, w, _num(m["head"], t, 1), _num(m["head"], t, 2))
	var had := sk.get_bone_global_pose(hand).orthonormalized()
	var neck := sk.get_bone_global_pose(sk.find_bone(B + "Neck")).origin
	var want := Transform3D(_held(_at(gun, t, 2), _at(gun, t, 3)), neck + _at(gun, t, 1))
	want = (had * _home).orthonormalized().interpolate_with(want, w)
	# The slide, the handle or the bolt.
	var back := _part_at(m["part"], t)
	_part.position = (_g["back"] as Vector3) * back
	# The right hand holds the gun, or works the bolt.
	var in_hand := want
	if m.has("slip"):
		var up := _num(m["slip"], t, 1)
		in_hand = Transform3D(want.basis * Basis(Vector3.RIGHT, -deg_to_rad(_num(m["slip"], t, 2))), want.origin - want.basis.y * up)
	var grip := (in_hand * _home.affine_inverse()).orthonormalized()
	if m.has("right"):
		grip = _way_of(sk, m["right"], t, want, neck, back, 1, grip)
	_place(sk, 1, grip.origin, 1.0)
	_turn_hand(sk, 1, grip.basis, 1.0)
	_gun.transform = sk.get_bone_global_pose(hand).orthonormalized().affine_inverse() * want
	# The left one.
	var keys: Array = m["left"]
	var free := sk.get_bone_global_pose(sk.find_bone(B + "LeftHand")).orthonormalized()
	var l := _way_of(sk, keys, t, want, neck, back, 0, free)
	_place(sk, 0, l.origin, 1.0, _part_at(m["elbow"], t) if m.has("elbow") else 0.0)
	_turn_hand(sk, 0, l.basis, 1.0)
	D22Hands.pose(rig, 0, _hold_key(m["hand"], t))
	if m.has("rhand"):
		D22Hands.pose(rig, 1, _hold_key(m["rhand"], t))
	if _new.visible:
		_new.transform = sk.get_bone_global_pose(sk.find_bone(B + "LeftHand")).orthonormalized() * _in_palm()


## For a shot: the right arm nearly straight before his eyes, the left palm grips the right hand from below, both
## elbows a little bent ([d22_pistol] hold_*). Standing, walking, running without a shot (and in cover) the clip
## alone moves the arms: only the right hand up.
func _both_hands(sk: Skeleton3D, delta: float) -> void:
	if not is_instance_valid(_gun):
		return
	var clip := rig.current()
	var shoots := fire and not clip.begins_with("pal/cover") or clip.begins_with("pal/one") or clip == "pal/aim_go"
	var real := delta / maxf(Engine.time_scale, 0.05)
	_both_w = move_toward(_both_w, 1.0 if _gun.visible and shoots else 0.0, real / (0.09 if shoots else 0.18))
	_up_w = move_toward(_up_w, 1.0 if shoots else 0.0, real / (0.09 if shoots else 0.25))
	D22Hands.pose(rig, 0, "cup" if _both_w > 0.5 else "rest")
	if _both_w <= 0.0:
		return
	var w := smoothstep(0.0, 1.0, _both_w)
	var up := smoothstep(0.0, 1.0, _up_w)
	# Which way the barrel points: there where he aims, else straight ahead.
	var eye := sk.get_bone_global_pose(sk.find_bone(B + "Neck")).origin + Vector3.UP * 0.1
	var way := Vector3(0, -0.08, 1).normalized()
	if up > 0.0 and aim_at != Vector3.INF:
		var to := (sk.global_transform.affine_inverse() * aim_at - eye).normalized()
		var yaw := clampf(atan2(to.x, to.z), -1.5, 1.5)
		var turn := yaw * 0.75 * up * w  # (walking another way: his upper body turns there)
		if absf(turn) > 0.03:
			var spine := sk.find_bone(B + "Spine")
			var p := sk.get_bone_global_pose(spine)
			p.basis = Basis(Vector3.UP, turn) * p.basis
			sk.set_bone_global_pose(spine, p)
		var pitch := clampf(asin(clampf(to.y, -1.0, 1.0)), -1.0, 1.0)
		way = way.slerp(Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)), up).normalized()
	# His left shoulder comes forward (else that arm is too short), the head stays.
	var lean := deg_to_rad(D22Pistol._f("hold_turn")) * w
	for e: Array in [["Spine1", -lean], ["Neck", lean]]:
		var i := sk.find_bone(B + str(e[0]))
		var p := sk.get_bone_global_pose(i)
		p.basis = Basis(Vector3.UP, float(e[1])) * p.basis
		sk.set_bone_global_pose(i, p)
	var kick := 0.0
	var hop := 0.0
	var re := sk.get_node_or_null("Recoil") as D22Recoil
	if re:  # (it comes before the arms are placed: here again)
		kick = deg_to_rad(D22Pistol._f("recoil_arm")) * re.much()
		hop = deg_to_rad(D22Pistol._f("recoil_hand")) * re.much()
	var side := way.cross(Vector3.UP).normalized()  # to his right
	var arm := sk.find_bone(B + "RightArm")
	var from := sk.get_bone_global_pose(arm).origin
	var long := (sk.get_bone_rest(sk.find_bone(B + "RightForeArm")).origin.length() + sk.get_bone_rest(sk.find_bone(B + "RightHand")).origin.length()) * D22Pistol._f("hold_long")
	var line := way.rotated(side, kick)
	var reach := (line - side * D22Pistol._f("hold_in") + Vector3.UP * lerpf(D22Pistol._f("hold_low"), D22Pistol._f("hold_high"), up)).normalized()
	var hand := sk.find_bone(B + "RightHand")
	var turned := (Transform3D(_held(way.rotated(side, kick + hop), Vector3.UP), Vector3.ZERO) * _gun.transform.orthonormalized().affine_inverse()).basis
	# So near that the left palm gets there too.
	var in_hand := (_gun.transform.orthonormalized() as Transform3D)
	var there := _wrist_for(CUP[0], _palm(CUP[1], CUP[2]))
	var left := sk.get_bone_global_pose(sk.find_bone(B + "LeftArm")).origin
	var most := (sk.get_bone_rest(sk.find_bone(B + "LeftForeArm")).origin.length() + sk.get_bone_rest(sk.find_bone(B + "LeftHand")).origin.length()) * 0.975
	for i in 8:
		var at := Transform3D(turned, from + reach * long) * in_hand * there.origin
		var over_ := left.distance_to(at) - most
		if over_ <= 0.001:
			break
		long -= over_ * 1.2
	_place(sk, 1, from + reach * long, w)
	_turn_hand(sk, 1, turned, w)
	var g := sk.get_bone_global_pose(hand).orthonormalized() * _gun.transform
	_reach(sk, 0, g * (CUP[0] as Vector3), w, _palm(g.basis * (CUP[1] as Vector3), g.basis * (CUP[2] as Vector3)))


func _time() -> float:
	var m: Dictionary = MOVES[kind]
	return _part_at(m["pace"], share) if m.has("pace") else lerpf(m["from"], m["to"], share)


## A magazine in the left hand: its foot in the palm, standing up out of the fingers.
func _in_palm() -> Transform3D:
	return Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(0, 0.062 + float(_g["long"]) * 0.5, 0.034))


## The wrist on its way through the keys (in the skeleton's space).
func _way_of(sk: Skeleton3D, keys: Array, t: float, gun: Transform3D, neck: Vector3, back: float, side: int, free: Transform3D) -> Transform3D:
	var i := _key(keys, t)
	var last := keys.size() - 1
	var s: Array[Transform3D] = []
	for n in [i - 1, i, i + 1, i + 2]:
		s.append(_spot(sk, keys[clampi(n, 0, last)], gun, neck, back, side, free))
	var at := _flow(keys, i, t, s[0].origin, s[1].origin, s[2].origin, s[3].origin)
	var x := smoothstep(keys[i][0], keys[mini(i + 1, last)][0], t)
	return Transform3D(Basis(s[1].basis.get_rotation_quaternion().slerp(s[2].basis.get_rotation_quaternion(), x)), at)


## Where the wrist is to be at a key, and how the hand is turned.
func _spot(sk: Skeleton3D, key: Array, gun: Transform3D, neck: Vector3, back: float, side: int, free: Transform3D) -> Transform3D:
	var k := key
	if key[1] == "fore":
		k = [0.0] + FORE
	match str(k[1]):
		"well":
			var h := gun * _mag_home()
			h.origin -= h.basis.y * float(k[2])
			return (h * _in_palm().affine_inverse()).orthonormalized()
		"part", "gun":
			var p := k[2] as Vector3
			if k[1] == "part":
				p += (_g["back"] as Vector3) * back
			return _wrist_for(gun * p, _palm(gun.basis * (k[3] as Vector3), gun.basis * (k[4] as Vector3)))
		"body":
			return _wrist_for(neck + (k[2] as Vector3), _palm(k[3], k[4]))
		"pouch":
			return _wrist_for(sk.get_bone_global_pose(sk.find_bone(B + "Hips")).origin + Vector3(0.20, 0.03, 0.05), _palm(Vector3(-0.1, -0.75, 0.5), Vector3(-1, -0.1, 0)))
		"knee":  # kneeling: on the knee; standing it hangs beside him
			var knee := sk.get_bone_global_pose(sk.find_bone(B + "LeftLeg")).origin
			var hips := sk.get_bone_global_pose(sk.find_bone(B + "Hips")).origin
			if knee.y > hips.y - 0.27 and knee.z > hips.z + 0.15:
				return _wrist_for(knee + Vector3(0.0, 0.085, -0.02), _palm(Vector3(-0.25, -0.3, 0.9), Vector3(0, -1, -0.3)))
			return _wrist_for(hips + Vector3(0.24, -0.06, 0.13), _palm(Vector3(-0.05, -0.85, 0.5), Vector3(-1, 0, 0)))
	return free


## The palm touches `p`: there the wrist has to be.
static func _wrist_for(p: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b, p - b.y * 0.066 - b.z * 0.024)


## He straightens up (out of the tired idle), faces ahead; his head goes down to his hands and round.
func _stand(sk: Skeleton3D, w: float, down: float, left: float) -> void:
	var hips := sk.get_bone_global_pose(sk.find_bone(B + "Hips")).origin
	var spine := sk.find_bone(B + "Spine")
	var top := sk.find_bone(B + "Neck")
	var is_ := hips.direction_to(sk.get_bone_global_pose(top).origin)
	var lean := clampf(is_.z, 0.0, 0.45 if hips.y < _f("low_hips") else 0.16)  # low behind cover he stays bent a little
	var p := sk.get_bone_global_pose(spine)
	p.basis = Basis(Quaternion(is_, Vector3(0, 1, lean).normalized())).slerp(Basis(), 1.0 - w) * p.basis
	sk.set_bone_global_pose(spine, p)
	var chest := sk.get_bone_global_pose(sk.find_bone(B + "Spine2")).basis.z
	p = sk.get_bone_global_pose(spine)
	p.basis = Basis(Vector3.UP, -atan2(chest.x, chest.z) * w) * p.basis
	sk.set_bone_global_pose(spine, p)
	var n := sk.get_bone_global_pose(top)
	var ahead := Basis(Vector3.UP, deg_to_rad(left)) * Basis(Vector3.RIGHT, deg_to_rad(down * _f("look_down"))) * sk.get_bone_global_rest(top).basis.orthonormalized()
	n.basis = Basis(n.basis.get_rotation_quaternion().slerp(ahead.get_rotation_quaternion(), w)).scaled_local(n.basis.get_scale())
	sk.set_bone_global_pose(top, n)


# --- close to somebody (D22Rush) ----------------------------------------------------------------------------------------------

## The left palm at this place in the world, 0 .. 1; `fingers` and `palm` (world) turn the hand.
func hold_on(at: Vector3, much: float, fingers := Vector3.ZERO, palm := Vector3.DOWN) -> void:
	_grab = at
	_grab_w = much
	_grab_f = fingers
	_grab_p = palm
	_wake()


## The same for the right palm (a man without a gun in it).
func hold_right(at: Vector3, much: float) -> void:
	_right = at
	_right_w = much
	_wake()


## His gun exactly there (world), 0 .. 1.
func point(gun: MeshInstance3D, at: Transform3D, much: float) -> void:
	_point_gun = gun
	_point = at
	_point_w = much
	_wake()


## He looks at that place.
func look_at_place(at: Vector3, much: float) -> void:
	_look = at
	_look_w = much
	_wake()


## A blow that way (world): back and head give way and swing back.
func hit(way: Vector3, much: float) -> void:
	_jolt = way.normalized() * much
	_jolt_t = 0.0
	_wake()


func let_go() -> void:
	_grab_w = 0.0
	_right_w = 0.0
	_point_w = 0.0
	_look_w = 0.0
	_wake()


## Player 1 has the pistol.
func hold_with_both(gun: MeshInstance3D) -> void:
	_gun = gun
	both = bool(Config.value("d22_pistol", "both_hands"))
	set_process(true)
	_wake()


func _wake() -> void:
	if not on:
		active = _grab_w > 0.0 or _right_w > 0.0 or _point_w > 0.0 or _look_w > 0.0 or _jolt != Vector3.ZERO or both or brace
		if _jolt != Vector3.ZERO:
			set_process(true)


func _shaken(sk: Skeleton3D) -> void:
	var k := sin(minf(_jolt_t * 16.0, PI)) + 0.25 * sin(_jolt_t * 16.0) * exp(-_jolt_t * 5.0)
	var way := sk.global_basis.orthonormalized().inverse() * _jolt
	var axis := Vector3.UP.cross(way)
	if axis.length() < 0.001:
		return
	for e: Array in [["Spine", 0.55], ["Neck", 1.0]]:
		var i := sk.find_bone(B + str(e[0]))
		var p := sk.get_bone_global_pose(i)
		p.basis = Basis(axis.normalized(), deg_to_rad(_jolt.length() * k * float(e[1]))) * p.basis
		sk.set_bone_global_pose(i, p)


func _grapple(sk: Skeleton3D) -> void:
	var in_ := sk.global_transform.affine_inverse()
	if _look_w > 0.0:
		var n := sk.find_bone(B + "Neck")
		var p := sk.get_bone_global_pose(n)
		var is_ := p.basis.z.normalized()
		var to := (p.origin + Vector3.UP * 0.1).direction_to(in_ * _look)
		var a := is_.angle_to(to)
		if a > 0.01:
			p.basis = Basis(Quaternion(is_, is_.slerp(to, minf(1.0, deg_to_rad(65.0) / a) * _look_w).normalized())) * p.basis
			sk.set_bone_global_pose(n, p)
	if _point_w > 0.0 and is_instance_valid(_point_gun):
		var hand := sk.find_bone(B + "RightHand")
		var had := sk.get_bone_global_pose(hand).orthonormalized()
		var home: Transform3D = _point_gun.transform.orthonormalized()
		var want := (in_ * _point).orthonormalized() * home.affine_inverse()
		_place(sk, 1, had.origin.lerp(want.origin, _point_w), 1.0)
		_turn_hand(sk, 1, want.basis, _point_w)
	if _right_w > 0.0:
		_reach(sk, 1, in_ * _right, _right_w, Basis())
	if _grab_w > 0.0:
		var b := Basis()
		if _grab_f != Vector3.ZERO:
			b = _palm(in_.basis * _grab_f, in_.basis * _grab_p)
		_reach(sk, 0, in_ * _grab, _grab_w, b)


func _wrist(sk: Skeleton3D, i: int) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone(B + ["Left", "Right"][i] + "Hand")).origin


## The palm at `p`, turned like `b`; without one the hand goes on from the arm.
func _reach(sk: Skeleton3D, i: int, p: Vector3, w: float, b: Basis) -> void:
	if b != Basis():
		_place(sk, i, _wrist(sk, i).lerp(_wrist_for(p, b).origin, w), 1.0)
		_turn_hand(sk, i, b, w)
		return
	var shoulder := sk.get_bone_global_pose(sk.find_bone(B + ["Left", "Right"][i] + "Arm")).origin
	var elbow := shoulder + Vector3(0.12 if i == 0 else -0.12, -0.27, 0.08)
	_place(sk, i, p - elbow.direction_to(p) * 0.085, w)


func _turn_hand(sk: Skeleton3D, i: int, b: Basis, w: float) -> void:
	var hand := sk.find_bone(B + ["Left", "Right"][i] + "Hand")
	var p := sk.get_bone_global_pose(hand)
	p.basis = Basis(p.basis.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), w))
	sk.set_bone_global_pose(hand, p)


func _place(sk: Skeleton3D, i: int, target: Vector3, w: float, lifted := 0.0) -> void:
	var side: String = ["Left", "Right"][i]
	var arm := sk.find_bone(B + side + "Arm")
	var fore := sk.find_bone(B + side + "ForeArm")
	var hand := sk.find_bone(B + side + "Hand")
	var from := sk.get_bone_global_pose(arm).origin
	var a := sk.get_bone_rest(fore).origin.length()
	var b := sk.get_bone_rest(hand).origin.length()
	target = _wrist(sk, i).lerp(target, w)
	var way := from.direction_to(target)
	var d := clampf(from.distance_to(target), absf(a - b) + 0.02, a + b - 0.005)
	var hint := Vector3(0.55 if i == 0 else -0.55, -1.0, -0.15).lerp(Vector3(1.0 if i == 0 else -1.0, 0.1, 0.1), lifted).slide(way).normalized()  # elbows down and a little out
	var is_ := (sk.get_bone_global_pose(fore).origin - from).slide(way)
	var out := (is_.normalized() if is_.length() > 0.01 else hint).slerp(hint, w).slide(way).normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	_aim(sk, arm, fore, from + way * along + out * sqrt(maxf(a * a - along * along, 0.0)))
	_aim(sk, fore, hand, from + way * d)


func _aim(sk: Skeleton3D, bone: int, child: int, to: Vector3) -> void:
	var here := sk.get_bone_global_pose(bone)
	here.basis = Basis(Quaternion(here.origin.direction_to(sk.get_bone_global_pose(child).origin), here.origin.direction_to(to))) * here.basis
	sk.set_bone_global_pose(bone, here)
