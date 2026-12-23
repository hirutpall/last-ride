class_name D20Blade
extends RefCounted
## Draft 20 step 4: the machete moves, made key by key (written as in D20Moves), from
##   "Fight Like Anime! Sword Fight Practice, Toru x Fik-Shun Part 3" (T, second)
##   "student animation demo reel 2024", 0:37 to 0:44 (R, second)
## The stick's middle in a row is here the fist round the handle, `way` points along the
## blade; the left hand comes to it only in the two-handed blows.
## Also the moves of whoever is finished with a weapon (library "vic", D20Finish).
##   D20Blade.give(rig); rig.play("blade/cut")     D20Blade.give_victim(rig); rig.play("vic/staked")

const LIB := "blade"
const LOOPS := ["idle"]

const POSES := {
	# On guard, the right side ahead, the left hand before his chest.
	"g": {"spine": Vector3(0, 1, 0.14), "chest": Vector3(0, 1, 0.2), "neck": Vector3(0, 1, 0.06), "arm": [Vector3(0.5, -0.8, 0.5), Vector3(0.5, -0.7, 0.4)], "fore": [Vector3(-0.35, 0.65, 0.8), Vector3(0, 0.2, 1)],
			"thigh": [Vector3(0.3, -1, -0.2), Vector3(0.24, -0.9, 0.62)], "shin": [Vector3(0.05, -1, -0.5), Vector3(0.02, -1, -0.2)]},
	# Wound up, the left arm points at him (T 3.0, 13.1).
	"back": {"spine": Vector3(0, 1, -0.14), "chest": Vector3(0, 1, -0.2), "neck": Vector3(0, 1, 0.22), "arm": [Vector3(0.35, 0.02, 1), Vector3(0.9, 0.4, -0.2)], "fore": [Vector3(0.0, 0.15, 1), Vector3(0, 0.8, -0.2)],
			"thigh": [Vector3(0.14, -0.85, 0.7), Vector3(0.32, -0.85, 0.0)], "shin": [Vector3(0, -1, -0.12), Vector3(0.05, -0.85, -0.68)]},
	# Long over the left leg, the left arm flung back (T 13.9, 14.4).
	"bow": {"spine": Vector3(0, 1, 0.5), "chest": Vector3(0, 1, 0.62), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.8, -0.35, -0.7), Vector3(0.2, -0.3, 1)], "fore": [Vector3(0.6, -0.1, -0.5), Vector3(0, -0.1, 1)],
			"thigh": [Vector3(0.2, -0.5, 0.95), Vector3(0.24, -0.75, -0.72)], "shin": [Vector3(0, -1, 0.02), Vector3(0.08, -0.55, -0.78)]},
	# The same over the right leg (T 2.5, 18.1).
	"bowr": {"spine": Vector3(0, 1, 0.46), "chest": Vector3(0, 1, 0.58), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.85, -0.1, -0.6), Vector3(0.2, -0.2, 1)], "fore": [Vector3(0.7, 0.2, -0.4), Vector3(0, 0, 1)],
			"thigh": [Vector3(0.24, -0.78, -0.7), Vector3(0.2, -0.5, 0.95)], "shin": [Vector3(0.08, -0.58, -0.76), Vector3(0, -1, 0.02)]},
	# Low over the bent right leg, the left one long, a hand near the ground (R 39.9, T 3.4).
	"low": {"spine": Vector3(0, 1, 0.6), "chest": Vector3(0, 1, 0.8), "neck": Vector3(0, 1, 0.25), "arm": [Vector3(0.9, -0.5, 0.2), Vector3(0.4, -0.6, 0.8)], "fore": [Vector3(0.5, -0.8, 0.3), Vector3(0, -0.4, 1)],
			"thigh": [Vector3(0.86, -0.5, 0.1), Vector3(0.35, -0.14, 0.92)], "shin": [Vector3(0.8, -0.56, 0.0), Vector3(0.02, -1, -0.5)]},
	# Turning, the arms wide (T 12.2, 14.5).
	"turn": {"spine": Vector3(0, 1, 0.2), "chest": Vector3(0, 1, 0.3), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.95, -0.2, 0.3), Vector3(0.8, -0.1, 0.6)], "fore": [Vector3(0.7, 0.3, 0.5), Vector3(0.4, 0, 1)],
			"thigh": [Vector3(0.24, -0.9, 0.3), Vector3(0.14, -1, 0.1)], "shin": [Vector3(0, -0.8, -0.72), Vector3(0, -1, -0.12)]},
	# Both hands behind his head (T 2.2, 4.4).
	"tall": {"hip": 1.0, "spine": Vector3(0, 1, -0.14), "chest": Vector3(0, 1, -0.22), "neck": Vector3(0, 1, 0.22), "arm": [Vector3(0.35, 1, 0.2), Vector3(0.35, 1, 0.1)], "fore": [Vector3(-0.2, 0.7, -0.6), Vector3(-0.2, 0.7, -0.6)],
			"thigh": [Vector3(0.12, -0.8, 0.7), Vector3(0.14, -1, -0.1)], "shin": [Vector3(0, -1, -0.4), Vector3(0, -1, -0.25)]},
	# In the air, his knees drawn up (T 13.5, 13.7).
	"leap": {"hip": 1.5, "spine": Vector3(0, 1, -0.1), "chest": Vector3(0, 1, -0.22), "neck": Vector3(0, 1, 0.4), "arm": [Vector3(0.35, 1, 0.2), Vector3(0.35, 1, 0.1)], "fore": [Vector3(-0.2, 0.7, -0.6), Vector3(-0.2, 0.7, -0.6)],
			"thigh": [Vector3(0.2, -0.3, 1), Vector3(0.25, -0.8, 0.4)], "shin": [Vector3(0, -0.9, -0.5), Vector3(0, -0.4, -1)]},
	# Down on his right knee behind the blow (R 40.1, T 11.3).
	"kneel": {"spine": Vector3(0, 1, 0.5), "chest": Vector3(0, 1, 0.65), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.85, -0.3, -0.6), Vector3(0.3, -0.5, 0.9)], "fore": [Vector3(0.7, 0.0, -0.4), Vector3(0, -0.3, 1)],
			"thigh": [Vector3(0.28, -0.2, 1), Vector3(0.2, -1, -0.1)], "shin": [Vector3(0, -1, -0.05), Vector3(0, -0.12, -1)]},
	# The high side kick, all of him leaning away, the blade behind him (R 38.45).
	"cock": {"spine": Vector3(-0.1, 1, -0.15), "chest": Vector3(-0.1, 1, -0.1), "neck": Vector3(0.05, 1, 0.1), "arm": [Vector3(0.7, -0.3, 0.6), Vector3(0.8, -0.6, -0.3)], "fore": [Vector3(-0.2, 0.7, 0.6), Vector3(0.3, -0.4, -0.5)],
			"thigh": [Vector3(0.7, 0.25, 0.7), Vector3(0.05, -1, 0.02)], "shin": [Vector3(-0.2, -1, -0.1), Vector3(0, -1, -0.14)]},
	"kick": {"spine": Vector3(-0.62, 0.8, -0.42), "chest": Vector3(-0.72, 0.6, -0.5), "neck": Vector3(-0.2, 1, 0.1), "arm": [Vector3(0.7, -0.5, 0.4), Vector3(0.8, -0.7, -0.3)], "fore": [Vector3(0.1, 0.6, 0.6), Vector3(0.3, -0.6, -0.4)],
			"thigh": [Vector3(0.76, 0.34, 0.64), Vector3(0.0, -1, 0.05)], "shin": [Vector3(0.76, 0.4, 0.64), Vector3(0, -1, -0.12)]},
	# The hanging guard: the hand high, the blade down before him (T 4.7 to 5.5).
	"hang": {"spine": Vector3(0, 1, -0.05), "chest": Vector3(0.05, 1, -0.1), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.4, -0.3, 0.9), Vector3(0.3, 0.7, 0.8)], "fore": [Vector3(-0.4, 0.4, 0.7), Vector3(-0.5, 0.6, 0.5)],
			"thigh": [Vector3(0.24, -0.85, -0.45), Vector3(0.2, -0.75, 0.75)], "shin": [Vector3(0.06, -0.8, -0.62), Vector3(0, -1, -0.02)]},
	# As if to take him in his arms.
	"open": {"spine": Vector3(0, 1, 0.1), "chest": Vector3(0, 1, 0.12), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.95, 0.12, 0.75), Vector3(0.6, -0.8, -0.35)], "fore": [Vector3(0.15, 0.3, 1), Vector3(0.0, -0.1, 0.9)],
			"thigh": [Vector3(0.14, -0.8, 0.7), Vector3(0.24, -0.9, -0.3)], "shin": [Vector3(0, -1, -0.2), Vector3(0.05, -0.85, -0.5)]},
	"hug": {"spine": Vector3(0, 1, 0.16), "chest": Vector3(0, 1, 0.22), "neck": Vector3(-0.2, 1, 0.1), "arm": [Vector3(0.55, 0.42, 0.95), Vector3(0.45, -0.95, 0.1)], "fore": [Vector3(-0.85, 0.1, 0.55), Vector3(-0.1, 0.05, 1)],
			"thigh": [Vector3(0.18, -0.75, 0.75), Vector3(0.24, -0.9, -0.35)], "shin": [Vector3(0, -1, -0.12), Vector3(0.05, -0.8, -0.58)]},
	# He lets him down.
	"lower": {"spine": Vector3(0, 1, 0.55), "chest": Vector3(0, 1, 0.65), "neck": Vector3(0, 1, 0.25), "arm": [Vector3(0.35, -0.4, 1), Vector3(0.7, -0.7, -0.2)], "fore": [Vector3(-0.1, -0.35, 1), Vector3(0.2, -0.7, 0.5)],
			"thigh": [Vector3(0.24, -0.55, 0.9), Vector3(0.24, -0.85, -0.4)], "shin": [Vector3(0, -1, -0.15), Vector3(0.05, -0.6, -0.8)]},
	# The throw with all his strength: coiled like a spring, then everything behind the arm.
	"coil": {"spine": Vector3(-0.15, 1, -0.3), "chest": Vector3(-0.2, 1, -0.38), "neck": Vector3(0.1, 1, 0.3), "arm": [Vector3(0.3, 0.45, 1), Vector3(0.95, 0.3, -0.5)], "fore": [Vector3(0, 0.3, 1), Vector3(0.2, 0.9, -0.4)],
			"thigh": [Vector3(0.15, -0.3, 1), Vector3(0.3, -0.95, 0.0)], "shin": [Vector3(0, -1, 0.1), Vector3(0.05, -0.85, -0.6)]},
	"hurl": {"spine": Vector3(0, 1, 0.75), "chest": Vector3(0, 0.9, 0.95), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.7, -0.5, -0.8), Vector3(0.05, 0.05, 1)], "fore": [Vector3(0.5, -0.2, -0.7), Vector3(-0.1, 0, 1)],
			"thigh": [Vector3(0.2, -0.4, 1), Vector3(0.2, -0.7, -0.85)], "shin": [Vector3(0, -1, 0.02), Vector3(0.06, -0.42, -0.9)]},
	"after": {"spine": Vector3(0.1, 0.9, 0.8), "chest": Vector3(0.15, 0.7, 0.95), "neck": Vector3(-0.1, 1, 0.3), "arm": [Vector3(0.7, -0.6, -0.7), Vector3(-0.35, -0.6, 0.8)], "fore": [Vector3(0.5, -0.3, -0.6), Vector3(-0.6, -0.5, 0.4)],
			"thigh": [Vector3(0.2, -0.45, 1), Vector3(0.24, -0.8, -0.6)], "shin": [Vector3(0, -1, -0.02), Vector3(0.06, -0.5, -0.85)]},
	"reach": {"spine": Vector3(0, 1, 0.05), "chest": Vector3(0, 1, 0.08), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.6, -0.7, 0.3), Vector3(0.35, 0.5, 0.95)], "fore": [Vector3(-0.1, 0.2, 1), Vector3(0, 0.6, 0.8)],
			"thigh": [Vector3(0.3, -1, -0.2), Vector3(0.24, -0.9, 0.55)], "shin": [Vector3(0.05, -1, -0.5), Vector3(0.02, -1, -0.2)]},
}

const G := [Vector3(-0.22, 0.12, 0.4), Vector3(0.25, 0.75, 0.6), [0.0, -0.1, 0.0]]
const ONE := [0.0, -0.1, 0.0]
const TWO := [0.0, -0.11, 1.0]
const CLIPS := {
	"idle": [[0.0, "g", [0, 0, 0]] + G, [0.8, "g", [2, 3, 0], Vector3(-0.22, 0.09, 0.41), Vector3(0.28, 0.68, 0.68), ONE], [1.6, "g", [0, 0, 0]] + G],
	# T 3.0 to 3.3: from over the right shoulder down across him.
	"cut": [[0.0, "g", [0, 0, 0]] + G, [0.18, "back", [0, -32, 0], Vector3(-0.3, 0.68, -0.05), Vector3(-0.15, 0.6, -0.8), ONE], [0.38, "bow", [0, 8, 0], Vector3(-0.06, 0.4, 0.62), Vector3(-0.1, 0.2, 1), ONE],
			[0.5, "bow", [2, 34, 0], Vector3(0.18, 0.0, 0.5), Vector3(0.55, -0.6, 0.6), ONE], [0.68, "bow", [2, 36, 0], Vector3(0.24, -0.08, 0.36), Vector3(0.8, -0.5, 0.2), ONE], [1.0, "g", [0, 0, 0]] + G],
	# T 2.4 to 2.7: flat and long out of the lunge, back the other way.
	"flat": [[0.0, "g", [0, 0, 0]] + G, [0.18, "back", [0, 48, 0], Vector3(0.24, 0.42, 0.24), Vector3(0.75, 0.12, -0.65), ONE], [0.38, "bowr", [0, 0, 0], Vector3(-0.04, 0.42, 0.66), Vector3(0.12, 0.03, 1), ONE],
			[0.5, "bowr", [0, -34, 0], Vector3(-0.3, 0.42, 0.5), Vector3(-0.8, 0.02, 0.6), ONE], [0.68, "bowr", [0, -42, 0], Vector3(-0.4, 0.4, 0.36), Vector3(-1, 0.05, 0.2), ONE], [1.0, "g", [0, 0, 0]] + G],
	# T 12.4 to 13.1: out of the bent back upwards.
	"rise": [[0.0, "g", [0, 0, 0]] + G, [0.18, "low", [0, 28, 0], Vector3(0.16, -0.12, 0.34), Vector3(0.5, -0.6, -0.6), ONE], [0.36, "bowr", [0, 4, 0], Vector3(0.0, 0.2, 0.6), Vector3(0.05, -0.05, 1), ONE],
			[0.46, "bowr", [-6, -10, 0], Vector3(-0.1, 0.62, 0.5), Vector3(-0.08, 0.85, 0.5), ONE], [0.64, "back", [-6, -18, 0], Vector3(-0.22, 0.86, 0.2), Vector3(-0.2, 0.95, -0.25), ONE], [1.0, "g", [0, 0, 0]] + G],
	# R 38.2 to 38.7: the high side kick.
	"kick": [[0.0, "g", [0, 0, 0]] + G, [0.2, "cock", [0, -30, 0], Vector3(-0.35, 0.05, 0.05), Vector3(-0.3, -0.2, -0.9), ONE], [0.38, "kick", [0, -50, 0], Vector3(-0.42, 0.0, -0.1), Vector3(-0.4, -0.1, -0.9), ONE],
			[0.5, "kick", [0, -50, 0], Vector3(-0.42, 0.0, -0.1), Vector3(-0.4, -0.1, -0.9), ONE], [0.68, "cock", [0, -26, 0], Vector3(-0.35, 0.1, 0.1), Vector3(-0.2, 0.3, -0.8), ONE], [1.0, "g", [0, 0, 0]] + G],
	# T 17.9 to 18.3: the point first, everything behind it.
	"lunge": [[0.0, "g", [0, 0, 0]] + G, [0.2, "back", [0, -34, 0], Vector3(-0.32, 0.26, -0.1), Vector3(0.1, 0.05, 1), ONE], [0.38, "bowr", [4, 0, 0], Vector3(-0.08, 0.28, 0.72), Vector3(0, 0.03, 1), ONE],
			[0.52, "bowr", [6, 2, 0], Vector3(-0.08, 0.27, 0.74), Vector3(0, 0.03, 1), ONE], [0.72, "bowr", [2, -4, 0], Vector3(-0.2, 0.2, 0.42), Vector3(0.1, 0.25, 1), ONE], [1.05, "g", [0, 0, 0]] + G],
	# T 13.9 to 14.7: once round to his left, the blade far out, into the deep lunge.
	"spin": [[0.0, "g", [0, 0, 0]] + G, [0.15, "back", [0, -36, 0], Vector3(-0.34, 0.45, 0.1), Vector3(-0.8, 0.1, -0.3), ONE], [0.32, "turn", [0, 130, 0], Vector3(-0.46, 0.42, 0.36), Vector3(-0.8, 0.05, 0.55), ONE],
			[0.5, "bow", [0, 352, 0], Vector3(-0.08, 0.38, 0.62), Vector3(-0.05, 0.08, 1), ONE], [0.62, "bow", [2, 398, 0], Vector3(0.14, 0.28, 0.5), Vector3(0.6, -0.1, 0.75), ONE], [0.8, "bow", [2, 400, 0], Vector3(0.18, 0.2, 0.4), Vector3(0.75, -0.2, 0.5), ONE], [1.15, "g", [0, 360, 0]] + G],
	# R 39.2 to 40.4: round on his knee, the other way, through the belly.
	"kneel": [[0.0, "g", [0, 0, 0]] + G, [0.16, "low", [0, 60, 0], Vector3(0.2, 0.1, 0.34), Vector3(0.8, 0.1, 0.3), ONE], [0.34, "low", [0, -150, 0], Vector3(0.12, 0.2, 0.5), Vector3(0.6, 0.12, 0.75), ONE],
			[0.5, "kneel", [0, -356, 0], Vector3(-0.06, 0.34, 0.62), Vector3(-0.05, 0.2, 1), ONE], [0.62, "kneel", [0, -402, 0], Vector3(-0.3, 0.34, 0.46), Vector3(-0.85, 0.1, 0.5), ONE], [0.84, "kneel", [0, -404, 0], Vector3(-0.34, 0.32, 0.4), Vector3(-0.95, 0.1, 0.3), ONE], [1.2, "g", [0, -360, 0]] + G],
	# T 13.3 to 13.9: the leap, both hands on the handle, down onto one knee.
	"leap": [[0.0, "g", [0, 0, 0]] + G, [0.14, "low", [0, -6, 0], Vector3(-0.12, 0.12, 0.34), Vector3(0.1, 0.7, 0.7), TWO], [0.34, "leap", [-6, 0, 0], Vector3(-0.02, 0.9, 0.0), Vector3(0, 0.25, -1), TWO],
			[0.54, "bow", [6, 0, 0], Vector3(0.0, 0.42, 0.6), Vector3(0, 0.15, 1), TWO], [0.62, "kneel", [6, 0, 0], Vector3(0.0, 0.05, 0.6), Vector3(0, -0.35, 0.95), TWO], [0.96, "kneel", [4, 0, 0], Vector3(0.0, 0.05, 0.58), Vector3(0, -0.33, 0.95), TWO], [1.35, "g", [0, 0, 0]] + G],
	# T 3.1 to 3.4: under him, his legs go.
	"low": [[0.0, "g", [0, 0, 0]] + G, [0.17, "low", [0, -46, 0], Vector3(-0.36, 0.1, 0.16), Vector3(-0.8, 0.0, -0.4), ONE], [0.4, "low", [0, 0, 0], Vector3(-0.08, -0.12, 0.62), Vector3(-0.05, -0.32, 1), ONE],
			[0.52, "low", [0, 42, 0], Vector3(0.12, -0.14, 0.55), Vector3(0.6, -0.3, 0.75), ONE], [0.7, "low", [0, 52, 0], Vector3(0.2, -0.08, 0.42), Vector3(0.85, -0.15, 0.4), ONE], [1.05, "g", [0, 0, 0]] + G],
	# T 4.5 to 6.1: the blade hangs before him, his blow slides off it, over the head and down.
	"riposte": [[0.0, "g", [0, 0, 0]] + G, [0.12, "hang", [0, 16, 0], Vector3(-0.04, 0.72, 0.4), Vector3(0.35, -0.9, 0.15), ONE], [0.24, "hang", [0, 6, 0], Vector3(-0.1, 0.8, 0.3), Vector3(0.6, -0.5, -0.4), ONE],
			[0.36, "tall", [0, -16, 0], Vector3(-0.22, 0.88, 0.02), Vector3(0.1, 0.4, -0.9), ONE], [0.54, "bow", [2, 8, 0], Vector3(-0.04, 0.38, 0.64), Vector3(0, 0.12, 1), ONE], [0.66, "bow", [2, 26, 0], Vector3(0.12, 0.02, 0.5), Vector3(0.4, -0.6, 0.7), ONE], [1.1, "g", [0, 0, 0]] + G],
	# Off the ground, once round in his hand, on guard.
	"take": [[0.0, "g", [0, 0, 0], Vector3(-0.2, -0.5, 0.42), Vector3(0.4, -0.1, 0.9), ONE], [0.14, "lower", [0, 0, 0], Vector3(-0.22, -0.4, 0.5), Vector3(0.4, -0.1, 0.9), ONE], [0.3, "g", [0, -10, 0], Vector3(-0.34, 0.2, 0.36), Vector3(-0.1, 0.9, -0.3), ONE],
			[0.39, "g", [0, -8, 0], Vector3(-0.35, 0.26, 0.36), Vector3(-0.1, -0.1, -1), ONE], [0.47, "g", [0, -6, 0], Vector3(-0.35, 0.24, 0.38), Vector3(0, -1, 0.1), ONE], [0.56, "g", [0, -4, 0], Vector3(-0.32, 0.2, 0.4), Vector3(0, 0.1, 1), ONE], [0.72, "g", [0, 0, 0]] + G],
	# The throw that comes back, and the catch.
	"throw": [[0.0, "g", [0, 0, 0]] + G, [0.13, "back", [0, -40, 0], Vector3(-0.42, 0.6, -0.16), Vector3(-0.3, 0.5, -0.8), ONE], [0.24, "hurl", [0, 10, 0], Vector3(-0.1, 0.46, 0.72), Vector3(0, 0.1, 1), ONE], [0.4, "bow", [0, 30, 0], Vector3(0.1, 0.2, 0.55), Vector3(0.3, -0.2, 1), ONE], [0.7, "g", [0, 0, 0]] + G],
	"catch": [[0.0, "reach", [0, 0, 0], Vector3(-0.2, 0.66, 0.5), Vector3(0.2, 0.9, 0.2), ONE], [0.1, "reach", [0, -14, 0], Vector3(-0.3, 0.6, 0.3), Vector3(0.0, 0.8, -0.6), ONE], [0.4, "g", [0, 0, 0]] + G],
	# The finishers (D20Finish; its times are these).
	"hug": [[0.0, "g", [0, 0, 0]] + G, [0.34, "open", [0, 4, 0], Vector3(-0.3, -0.04, -0.12), Vector3(0.05, 0.1, 1), ONE], [0.55, "hug", [0, 0, 0], Vector3(-0.1, 0.06, 0.22), Vector3(0.05, 0.12, 1), ONE], [1.05, "hug", [2, 4, 0], Vector3(-0.1, 0.1, 0.22), Vector3(0.05, 0.2, 1), ONE],
			[1.4, "hug", [-4, -8, 0], Vector3(-0.28, 0.06, -0.12), Vector3(0.1, 0.05, 1), ONE], [2.1, "lower", [0, 0, 0], Vector3(-0.38, 0.0, 0.05), Vector3(-0.2, -0.75, 0.5), ONE], [2.7, "lower", [0, 0, 0], Vector3(-0.38, 0.0, 0.05), Vector3(-0.2, -0.75, 0.5), ONE], [3.1, "g", [0, 0, 0]] + G],
	"hurl": [[0.0, "g", [0, 0, 0]] + G, [0.25, "back", [0, -40, 0], Vector3(-0.4, 0.5, -0.1), Vector3(-0.4, 0.5, -0.8), ONE], [0.5, "coil", [-8, -64, 0], Vector3(-0.5, 0.72, -0.3), Vector3(-0.2, 0.4, -1), ONE], [0.66, "hurl", [4, 6, 0], Vector3(-0.08, 0.5, 0.74), Vector3(0, 0.1, 1), ONE],
			[0.8, "after", [6, 34, 0], Vector3(0.15, 0.0, 0.6), Vector3(0.3, -0.6, 0.8), ONE], [1.5, "after", [4, 30, 0], Vector3(0.15, 0.0, 0.55), Vector3(0.3, -0.6, 0.8), ONE], [2.0, "g", [0, 0, 0]] + G],
}
const HITS := {
	"cut": [0.38, 1.0, 0.0], "flat": [0.38, 1.05, 0.0], "rise": [0.38, 1.0, 0.0], "kick": [0.4, 0.95, 0.0], "lunge": [0.38, 1.15, 0.0],
	"spin": [0.5, 1.05, 0.29], "kneel": [0.5, 1.0, 0.29], "leap": [0.54, 1.0, 0.34], "low": [0.4, 1.0, 0.0], "riposte": [0.54, 1.0, 0.34],
}
const CARRY := {
	"walk": [Vector3(-0.32, -0.02, 0.18), Vector3(0.15, -0.35, 0.9), ONE],
	"run": [Vector3(-0.34, 0.06, 0.1), Vector3(-0.1, 0.1, -1), ONE],
}
## The same for the stick, for its two finishers (put into the library "stick").
const STICK_CLIPS := {
	"stake": [[0.0, "bow", [0, 0, 0], Vector3(-0.02, 0.2, 0.4), Vector3(0.42, 0.4, 0.8), [-0.32, 0.18, 1.0]], [0.2, "tall", [0, -12, 0], Vector3(-0.1, 0.95, 0.0), Vector3(-0.1, 0.4, -0.9), [-0.4, 0.0, 1.0]], [0.4, "bow", [4, 4, 0], Vector3(0.0, 0.5, 0.6), Vector3(0, 0.2, 1), [-0.5, -0.15, 1.0]],
			[0.58, "bow", [4, 14, 0], Vector3(0.05, 0.25, 0.55), Vector3(0.2, -0.2, 1), [-0.45, -0.1, 1.0]], [1.0, "tall", [-4, -10, 0], Vector3(-0.2, 0.95, 0.35), Vector3(0.3, -0.85, 0.5), [-0.3, 0.05, 1.0]], [1.2, "bow", [6, 6, 0], Vector3(-0.1, 0.35, 0.55), Vector3(0.3, -0.85, 0.5), [-0.45, -0.12, 1.0]],
			[1.6, "bow", [6, 6, 0], Vector3(-0.1, 0.35, 0.55), Vector3(0.3, -0.85, 0.5), [-0.45, -0.12, 1.0]], [2.2, "g", [0, 0, 0], Vector3(-0.02, 0.2, 0.34), Vector3(0.42, 0.4, 0.8), [-0.32, 0.18, 1.0]]],
	"hurl": [[0.0, "g", [0, 0, 0], Vector3(-0.02, 0.2, 0.34), Vector3(0.42, 0.4, 0.8), [-0.32, 0.18, 1.0]], [0.25, "back", [0, -36, 0], Vector3(-0.35, 0.62, 0.0), Vector3(0.05, 0.12, 1), [-0.05, 0.4, 0.0]], [0.5, "coil", [-8, -58, 0], Vector3(-0.42, 0.72, -0.2), Vector3(0.6, 0.16, 0.75), [-0.05, 0.4, 0.0]],
			[0.66, "hurl", [4, 0, 0], Vector3(-0.08, 0.56, 0.74), Vector3(0, 0.02, 1), [-0.05, 0.4, 0.0]], [0.8, "after", [6, 34, 0], Vector3(0.15, 0.1, 0.6), Vector3(0.0, 0.0, 1), [-0.05, 0.4, 0.0]], [1.5, "after", [4, 30, 0], Vector3(0.15, 0.1, 0.55), Vector3(0.0, 0.0, 1), [-0.05, 0.4, 0.0]],
			[2.0, "g", [0, 0, 0], Vector3(-0.02, 0.2, 0.34), Vector3(0.42, 0.4, 0.8), [-0.32, 0.18, 1.0]]],
}

# --- who is finished --------------------------------------------------------------------------------

const VICTIM_POSES := {
	"stand": {"spine": Vector3(0, 1, 0.02), "chest": Vector3(0, 1, -0.04), "neck": Vector3(0, 1, -0.05), "arm": [Vector3(0.35, -1, 0.1), Vector3(0.35, -1, 0.1)], "fore": [Vector3(0.1, -0.9, 0.35), Vector3(0.1, -0.9, 0.35)],
			"thigh": [Vector3(0.16, -1, 0.14), Vector3(0.16, -1, -0.1)], "shin": [Vector3(0.02, -1, -0.12), Vector3(0.04, -1, -0.3)]},
	"dazed": {"spine": Vector3(0.05, 1, 0.3), "chest": Vector3(0.1, 1, 0.45), "neck": Vector3(0.15, 0.7, 0.8), "arm": [Vector3(0.4, -1, 0.35), Vector3(0.4, -1, 0.3)], "fore": [Vector3(0.1, -0.9, 0.3), Vector3(0.1, -0.9, 0.3)],
			"thigh": [Vector3(0.2, -0.85, 0.5), Vector3(0.24, -0.9, 0.3)], "shin": [Vector3(0.02, -0.9, -0.6), Vector3(0.04, -0.85, -0.7)]},
	"knees": {"spine": Vector3(0, 1, 0.14), "chest": Vector3(0, 1, 0.24), "neck": Vector3(0, 0.75, 0.75), "arm": [Vector3(0.3, -1, 0.15), Vector3(0.3, -1, 0.15)], "fore": [Vector3(0.05, -1, 0.3), Vector3(0.05, -1, 0.3)],
			"thigh": [Vector3(0.24, -1, 0.14), Vector3(0.24, -1, 0.14)], "shin": [Vector3(0.02, -0.12, -1), Vector3(0.02, -0.12, -1)]},
	# Held up by the stick through his head: the head ahead, the arms hang.
	"held": {"spine": Vector3(0, 0.9, 0.55), "chest": Vector3(0, 0.62, 0.9), "neck": Vector3(0, 0.12, 1), "arm": [Vector3(0.14, -1, 0.12), Vector3(0.14, -1, 0.12)], "fore": [Vector3(0.04, -1, 0.1), Vector3(0.04, -1, 0.1)],
			"thigh": [Vector3(0.24, -1, -0.1), Vector3(0.24, -1, -0.1)], "shin": [Vector3(0.02, -0.12, -1), Vector3(0.02, -0.12, -1)]},
	# Over the blade in his belly, his arms round the other one's shoulders.
	"speared": {"spine": Vector3(0, 1, 0.3), "chest": Vector3(-0.12, 1, 0.5), "neck": Vector3(-0.3, 0.9, 0.5), "arm": [Vector3(0.45, 0.25, 1), Vector3(0.45, 0.3, 1)], "fore": [Vector3(-0.35, 0.05, 1), Vector3(-0.35, 0.1, 1)],
			"thigh": [Vector3(0.2, -0.9, 0.4), Vector3(0.24, -0.95, 0.12)], "shin": [Vector3(0.02, -1, -0.5), Vector3(0.04, -0.9, -0.55)]},
	"sinking": {"spine": Vector3(0, 1, 0.12), "chest": Vector3(-0.1, 1, 0.12), "neck": Vector3(-0.3, 0.9, -0.1), "arm": [Vector3(0.4, -0.35, 1), Vector3(0.4, -0.8, 0.5)], "fore": [Vector3(-0.1, 0.1, 1), Vector3(-0.1, -0.6, 0.8)],
			"thigh": [Vector3(0.26, -0.75, 0.7), Vector3(0.26, -0.85, 0.5)], "shin": [Vector3(0.02, -0.55, -0.9), Vector3(0.04, -0.45, -0.9)]},
	"flat": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, -0.03), "neck": Vector3(0.25, 1, 0.0), "arm": [Vector3(0.9, -0.6, -0.05), Vector3(0.8, 0.4, -0.05)], "fore": [Vector3(0.6, -0.7, 0.1), Vector3(0.3, 0.9, 0.0)],
			"thigh": [Vector3(0.2, -1, 0.02), Vector3(0.3, -1, 0.28)], "shin": [Vector3(0.05, -1, -0.02), Vector3(0.0, -0.9, -0.45)]},
	# He flies, folded over what goes through him.
	"flown": {"hip": 0.95, "spine": Vector3(0, 0.85, 0.45), "chest": Vector3(0, 0.7, 0.75), "neck": Vector3(0, 0.6, 0.8), "arm": [Vector3(0.4, 0.05, 1), Vector3(0.4, -0.05, 1)], "fore": [Vector3(0.05, 0.1, 1), Vector3(0.05, 0.0, 1)],
			"thigh": [Vector3(0.2, -0.25, 1), Vector3(0.24, -0.45, 0.9)], "shin": [Vector3(0.02, -0.2, 1), Vector3(0.04, -0.55, 0.8)]},
	"sit": {"spine": Vector3(0, 1, -0.12), "chest": Vector3(0, 1, 0.1), "neck": Vector3(0.12, 0.62, 0.85), "arm": [Vector3(0.42, -1, 0.1), Vector3(0.45, -1, 0.05)], "fore": [Vector3(0.2, -0.75, 0.6), Vector3(0.25, -0.8, 0.5)],
			"thigh": [Vector3(0.3, -0.02, 1), Vector3(0.36, 0.3, 1)], "shin": [Vector3(0.04, -0.06, 1), Vector3(0.0, -1, 0.5)]},
	"hung": {"hip": 1.12, "spine": Vector3(0, 1, 0.04), "chest": Vector3(0, 1, 0.12), "neck": Vector3(0.1, 0.6, 0.85), "arm": [Vector3(0.3, -1, 0.12), Vector3(0.3, -1, 0.1)], "fore": [Vector3(0.05, -1, 0.15), Vector3(0.05, -1, 0.15)],
			"thigh": [Vector3(0.14, -1, 0.1), Vector3(0.16, -1, 0.22)], "shin": [Vector3(0.02, -1, -0.1), Vector3(0.02, -1, -0.3)]},
}
const VICTIM_CLIPS := {
	"staked": [[0.0, "stand", [0, 0, 0]], [0.09, "dazed", [0, 10, 0]], [0.3, "dazed", [0, 4, 0]], [0.56, "knees", [0, 0, 0]], [0.76, "knees", [0, 0, 0]], [0.84, "held", [0, 0, 0]], [1.1, "held", [0, 0, 0]], [1.4, "held", [2, 0, 0]]],
	"stabbed": [[0.0, "stand", [0, 0, 0]], [0.1, "speared", [0, 0, 0]], [0.7, "speared", [4, 0, 0]], [1.3, "sinking", [0, 4, 0]], [1.75, "knees", [-22, 8, 0]], [2.5, "flat", [-90, 10, 0]], [2.8, "flat", [-90, 10, 0]]],
	"flown": [[0.0, "stand", [0, 0, 0]], [0.08, "flown", [0, 0, 0]], [0.6, "flown", [6, 0, 0]], [1.4, "flown", [0, 0, 0]]],
	"pinned_low": [[0.0, "flown", [0, 0, 0]], [0.1, "sit", [0, 0, 0]], [0.5, "sit", [0, 0, 0]]],
	"pinned_high": [[0.0, "flown", [0, 0, 0]], [0.1, "hung", [0, 0, 0]], [0.5, "hung", [2, 0, 0]]],
	"headless": [[0.0, "stand", [0, 0, 0]], [0.4, "stand", [-3, 0, 0]], [0.8, "knees", [0, 6, 0]], [1.0, "knees", [6, 8, 0]], [1.35, "flat", [90, 14, 0]], [1.6, "flat", [90, 14, 0]]],
	"armless": [[0.0, "stand", [0, 0, 0]], [0.12, "dazed", [0, 60, 0]], [0.7, "dazed", [0, 70, 0]], [1.05, "knees", [0, 80, 0]], [1.5, "flat", [90, 90, 0]], [1.7, "flat", [90, 90, 0]]],
	"legless": [[0.0, "stand", [0, 0, 0]], [0.12, "stand", [8, 0, 12]], [0.55, "flat", [90, -10, 0]], [0.8, "flat", [90, -10, 0]]],
}

static var _lib: AnimationLibrary
static var _victims: AnimationLibrary


static func give(rig: D4Rig) -> void:
	D20Moves.give(rig)
	if _lib == null:
		_lib = AnimationLibrary.new()
		for p: String in POSES:
			D19Moves.extra["bl_" + p] = POSES[p]
		for k: String in CLIPS:
			_lib.add_animation(k, _make(rig, k, CLIPS[k], k in LOOPS))
		for k: String in CARRY:
			var clip := rig.anim.get_animation(k).duplicate(true) as Animation
			D20Moves._add_stick(rig, clip, [[0.0, "", [0, 0, 0]] + CARRY[k], [clip.length, "", [0, 0, 0]] + CARRY[k]], true)
			_lib.add_animation(k, clip)
		for k: String in STICK_CLIPS:
			D20Moves._lib.add_animation(k, _make(rig, k, STICK_CLIPS[k], false))
	D4Animations.more[LIB] = _lib
	if not rig.anim.has_animation_library(LIB):
		rig.anim.add_animation_library(LIB, _lib)


static func _make(rig: D4Rig, k: String, keys: Array, loop: bool) -> Animation:
	var clip := D19Moves._clip(rig, keys.map(func(e: Array) -> Array: return [e[0], "bl_" + str(e[1]), e[2]]), loop)
	if not loop:
		D20Staff.fluid(rig, clip, keys, k)
	D20Moves._add_stick(rig, clip, keys, loop)
	if HITS.has(k):
		clip.set_meta("hit_time", HITS[k][0])
		clip.set_meta("reach", HITS[k][1])
		clip.set_meta("windup", HITS[k][2])
	return clip


static func give_victim(rig: D4Rig) -> void:
	if _victims == null:
		_victims = AnimationLibrary.new()
		for p: String in VICTIM_POSES:
			D19Moves.extra["vi_" + p] = VICTIM_POSES[p]
		for k: String in VICTIM_CLIPS:
			_victims.add_animation(k, D19Moves._clip(rig, (VICTIM_CLIPS[k] as Array).map(func(e: Array) -> Array: return [e[0], "vi_" + str(e[1]), e[2]]), false))
	D4Animations.more["vic"] = _victims
	if not rig.anim.has_animation_library("vic"):
		rig.anim.add_animation_library("vic", _victims)


## Blows with the blade itself (not his foot).
static func cuts(move: String) -> bool:
	return move.begins_with(LIB + "/") and move != "blade/kick"
