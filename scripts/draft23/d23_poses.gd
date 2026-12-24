class_name D23Poses
extends RefCounted
## Draft 23: the moves only the Jailer event has (library "jl"): dragged over the floor, diving after a hand,
## held by a chain, hauling it, hooked to a pillar, hanging by one hand. Made as D22Moves.

const POSES := {
	"stretch1": {"hip": 0.16, "toes": true, "spine": Vector3(0, 1, -0.1), "chest": Vector3(0.05, 1, -0.28), "neck": Vector3(0, 1, -0.7), "arm": [Vector3(0.12, 1, 0.02), Vector3(0.12, 1, 0.02)], "fore": [Vector3(-0.08, 1, 0.05), Vector3(-0.08, 1, 0.05)],
			"thigh": [Vector3(0.14, -1, 0.02), Vector3(0.2, -1, 0.0)], "shin": [Vector3(0, -1, -0.08), Vector3(0.05, -1, -0.5)]},
	"stretch2": {"hip": 0.16, "toes": true, "spine": Vector3(0, 1, -0.08), "chest": Vector3(-0.05, 1, -0.24), "neck": Vector3(0, 1, -0.6), "arm": [Vector3(0.16, 1, 0.02), Vector3(0.1, 1, 0.02)], "fore": [Vector3(-0.1, 1, 0.05), Vector3(-0.06, 1, 0.05)],
			"thigh": [Vector3(0.22, -1, 0.0), Vector3(0.12, -1, 0.02)], "shin": [Vector3(0.05, -1, -0.6), Vector3(0, -1, -0.08)]},
	# On his belly at the edge: the left arm round a pillar beside him, the right one down to his friend.
	"hook1": {"hip": 0.16, "toes": true, "spine": Vector3(0, 1, 0.0), "chest": Vector3(-0.05, 1, 0.05), "neck": Vector3(0, 1, -0.2), "arm": [Vector3(1, 0.15, 0.0), Vector3(0.05, 1, 0.45)], "fore": [Vector3(0.25, 1, 0.1), Vector3(0.0, 0.75, 1)],
			"thigh": [Vector3(0.3, -1, 0.0), Vector3(0.3, -1, 0.0)], "shin": [Vector3(0.1, -1, -0.05), Vector3(0.1, -1, -0.3)]},
	"hook2": {"hip": 0.16, "toes": true, "spine": Vector3(0.04, 1, -0.04), "chest": Vector3(0.05, 1, 0.0), "neck": Vector3(0, 1, -0.4), "arm": [Vector3(1, 0.25, 0.0), Vector3(0.05, 1, 0.38)], "fore": [Vector3(0.2, 1, 0.1), Vector3(0.0, 0.85, 0.9)],
			"thigh": [Vector3(0.24, -1, 0.0), Vector3(0.34, -1, 0.0)], "shin": [Vector3(0.1, -1, -0.35), Vector3(0.1, -1, -0.05)]},
	"dangle1": {"hip": 1.0, "spine": Vector3(-0.12, 1, 0.05), "chest": Vector3(-0.18, 1, 0.0), "neck": Vector3(0.05, 1, -0.55), "arm": [Vector3(0.6, -0.6, 0.4), Vector3(0.0, 1, 0.08)], "fore": [Vector3(0.3, 0.1, 1), Vector3(-0.02, 1, 0.04)],
			"thigh": [Vector3(0.15, -0.8, 0.6), Vector3(0.12, -1, -0.1)], "shin": [Vector3(0, -1, -0.3), Vector3(0, -1, -0.5)]},
	"dangle2": {"hip": 1.0, "spine": Vector3(-0.08, 1, 0.0), "chest": Vector3(-0.14, 1, 0.0), "neck": Vector3(0.05, 1, -0.45), "arm": [Vector3(0.7, 0.2, 0.5), Vector3(0.0, 1, 0.08)], "fore": [Vector3(0.0, 0.9, 0.5), Vector3(-0.02, 1, 0.04)],
			"thigh": [Vector3(0.15, -1, -0.1), Vector3(0.12, -0.75, 0.65)], "shin": [Vector3(0, -1, -0.5), Vector3(0, -1, -0.25)]},
	# Both hands at the chain round his neck, on his toes.
	"choke1": {"spine": Vector3(0.03, 1, -0.16), "chest": Vector3(0.05, 1, -0.26), "neck": Vector3(0.05, 1, -0.35), "arm": [Vector3(0.7, -0.75, 0.35), Vector3(0.7, -0.75, 0.35)], "fore": [Vector3(-0.72, 0.85, 0.3), Vector3(-0.72, 0.85, 0.3)],
			"thigh": [Vector3(0.12, -1, 0.22), Vector3(0.14, -1, 0.05)], "shin": [Vector3(0, -1, -0.1), Vector3(0, -1, -0.12)]},
	"choke2": {"spine": Vector3(-0.05, 1, -0.2), "chest": Vector3(-0.08, 1, -0.3), "neck": Vector3(-0.08, 1, -0.3), "arm": [Vector3(0.75, -0.7, 0.3), Vector3(0.65, -0.75, 0.4)], "fore": [Vector3(-0.75, 0.8, 0.3), Vector3(-0.7, 0.85, 0.3)],
			"thigh": [Vector3(0.12, -1, 0.05), Vector3(0.14, -1, 0.3)], "shin": [Vector3(0, -1, -0.15), Vector3(0, -1, -0.12)]},
	"grip1": {"spine": Vector3(0, 1, 0.05), "chest": Vector3(0, 1, 0.1), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.55, -0.6, 0.6), Vector3(0.55, -0.45, 0.7)], "fore": [Vector3(-0.35, 0.35, 0.9), Vector3(-0.35, 0.4, 0.9)],
			"thigh": [Vector3(0.28, -1, 0.12), Vector3(0.28, -1, -0.05)], "shin": [Vector3(0.05, -1, -0.08), Vector3(0.05, -1, -0.12)]},
	"grip2": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, 0.03), "neck": Vector3(0.05, 1, 0.1), "arm": [Vector3(0.6, -0.55, 0.55), Vector3(0.6, -0.4, 0.65)], "fore": [Vector3(-0.35, 0.4, 0.85), Vector3(-0.35, 0.45, 0.85)],
			"thigh": [Vector3(0.28, -1, 0.12), Vector3(0.28, -1, -0.05)], "shin": [Vector3(0.05, -1, -0.08), Vector3(0.05, -1, -0.12)]},
	# Walking off with the chain over his shoulder.
	"haul1": {"spine": Vector3(0, 1, 0.45), "chest": Vector3(0.05, 1, 0.55), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.3, -0.5, 0.7), Vector3(0.35, -0.3, 0.85)], "fore": [Vector3(-0.3, 0.85, 0.2), Vector3(-0.25, 0.95, 0.0)],
			"thigh": [Vector3(0.16, -0.85, 0.6), Vector3(0.16, -1, -0.4)], "shin": [Vector3(0, -1, -0.1), Vector3(0, -1, -0.6)]},
	"haul2": {"spine": Vector3(0, 1, 0.45), "chest": Vector3(-0.05, 1, 0.55), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.3, -0.5, 0.7), Vector3(0.35, -0.3, 0.85)], "fore": [Vector3(-0.3, 0.85, 0.2), Vector3(-0.25, 0.95, 0.0)],
			"thigh": [Vector3(0.16, -1, -0.4), Vector3(0.16, -0.85, 0.6)], "shin": [Vector3(0, -1, -0.6), Vector3(0, -1, -0.1)]},
	"kickout": {"hip": 0.98, "spine": Vector3(0, 1, -0.45), "chest": Vector3(0.05, 1, -0.3), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.8, -0.4, 0.4), Vector3(0.8, -0.5, -0.4)], "fore": [Vector3(-0.2, 0.4, 0.9), Vector3(0.2, -0.3, 0.6)],
			"thigh": [Vector3(0.08, -1, -0.1), Vector3(0.05, 0.22, 1)], "shin": [Vector3(0, -1, -0.35), Vector3(0, 0.16, 1)]},
	"kickup": {"hip": 0.96, "spine": Vector3(0, 1, -0.05), "chest": Vector3(0, 1, 0.1), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.5, -0.6, 0.6), Vector3(0.5, -0.7, -0.5)], "fore": [Vector3(-0.2, 0.5, 0.8), Vector3(0.1, -0.4, 0.7)],
			"thigh": [Vector3(0.08, -1, -0.15), Vector3(0.06, 0.5, 1)], "shin": [Vector3(0, -1, -0.4), Vector3(0, -1, 0.0)]},
	# A drop has hit his hand: he looks at it, then up.
	"palm": {"spine": Vector3(0, 1, 0.02), "chest": Vector3(0, 1, 0.06), "neck": Vector3(0.1, 1, 0.35), "arm": [Vector3(0.25, -0.8, 0.45), Vector3(0.2, -1, 0.1)], "fore": [Vector3(-0.25, 0.35, 1), Vector3(0.0, -1, 0.3)],
			"thigh": [Vector3(0.12, -1, 0.12), Vector3(0.12, -1, -0.05)], "shin": [Vector3(0, -1, -0.06), Vector3(0, -1, -0.1)]},
	"lookup": {"spine": Vector3(0, 1, -0.08), "chest": Vector3(0, 1, -0.14), "neck": Vector3(0, 1, -0.75), "arm": [Vector3(0.25, -0.85, 0.4), Vector3(0.2, -1, 0.1)], "fore": [Vector3(-0.2, 0.3, 1), Vector3(0.0, -1, 0.3)],
			"thigh": [Vector3(0.12, -1, 0.12), Vector3(0.12, -1, -0.05)], "shin": [Vector3(0, -1, -0.06), Vector3(0, -1, -0.1)]},
	"stand1": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, 0.03), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.2, -1, 0.02), Vector3(0.2, -1, 0.05)], "fore": [Vector3(0.0, -1, 0.22), Vector3(0.0, -1, 0.26)],
			"thigh": [Vector3(0.1, -1, 0.06), Vector3(0.1, -1, 0.0)], "shin": [Vector3(0, -1, -0.05), Vector3(0, -1, -0.08)]},
	"stand2": {"spine": Vector3(0.02, 1, 0.0), "chest": Vector3(0.02, 1, 0.0), "neck": Vector3(-0.03, 1, 0.06), "arm": [Vector3(0.23, -1, 0.04), Vector3(0.22, -1, 0.02)], "fore": [Vector3(0.0, -1, 0.26), Vector3(0.0, -1, 0.22)],
			"thigh": [Vector3(0.1, -1, 0.06), Vector3(0.1, -1, 0.0)], "shin": [Vector3(0, -1, -0.05), Vector3(0, -1, -0.08)]},
	"speak": {"spine": Vector3(0, 1, 0.04), "chest": Vector3(0.03, 1, 0.08), "neck": Vector3(0.04, 1, 0.12), "arm": [Vector3(0.25, -0.95, 0.2), Vector3(0.3, -0.85, 0.3)], "fore": [Vector3(0.0, -0.8, 0.6), Vector3(0.15, 0.25, 1)],
			"thigh": [Vector3(0.1, -1, 0.06), Vector3(0.1, -1, 0.0)], "shin": [Vector3(0, -1, -0.05), Vector3(0, -1, -0.08)]},
	# Feet first over the floor on his hip: one leg straight ahead, the other folded, a hand on the ground behind him.
	"skid1": {"spine": Vector3(0.05, 0.75, -0.8), "chest": Vector3(0.1, 0.85, -0.6), "neck": Vector3(0, 1, 0.35), "arm": [Vector3(0.55, -0.75, -0.55), Vector3(0.6, 0.15, 0.75)], "fore": [Vector3(0.25, -0.8, -0.5), Vector3(0.0, 0.55, 0.9)],
			"thigh": [Vector3(0.6, 0.02, 0.8), Vector3(0.05, 0.1, 1)], "shin": [Vector3(-0.95, -0.08, -0.1), Vector3(0.0, -0.1, 1)]},
	"skid2": {"spine": Vector3(0.1, 0.7, -0.85), "chest": Vector3(0.15, 0.8, -0.65), "neck": Vector3(0, 1, 0.4), "arm": [Vector3(0.6, -0.75, -0.5), Vector3(0.75, 0.05, 0.6)], "fore": [Vector3(0.3, -0.8, -0.45), Vector3(0.1, 0.7, 0.75)],
			"thigh": [Vector3(0.65, 0.0, 0.75), Vector3(0.1, 0.12, 1)], "shin": [Vector3(-0.95, -0.06, 0.05), Vector3(0.0, -0.12, 1)]},
	# Arms over his head under what comes down.
	"cower": {"spine": Vector3(0, 1, 0.3), "chest": Vector3(0, 1, 0.5), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.45, 0.85, 0.5), Vector3(0.45, 0.8, 0.55)], "fore": [Vector3(-0.75, 0.6, -0.1), Vector3(-0.75, 0.65, -0.1)],
			"thigh": [Vector3(0.2, -0.75, 0.7), Vector3(0.2, -0.9, 0.35)], "shin": [Vector3(0, -1, -0.6), Vector3(0, -1, -0.7)]},
	# --- event 2 ---
	# Running with the pistol straight ahead.
	"ra1": {"hip": 0.95, "spine": Vector3(0, 1, 0.22), "chest": Vector3(0.05, 1, 0.12), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.35, -0.7, -0.5), Vector3(0.1, 0.05, 1)], "fore": [Vector3(0.0, 0.3, 0.9), Vector3(-0.04, 0.04, 1)],
			"thigh": [Vector3(0.05, -0.5, 0.9), Vector3(0.05, -1, -0.6)], "shin": [Vector3(0, -1, -0.15), Vector3(0, -0.45, -1)]},
	"ra2": {"hip": 0.95, "spine": Vector3(0, 1, 0.22), "chest": Vector3(0.05, 1, 0.12), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.35, -0.8, 0.3), Vector3(0.1, 0.03, 1)], "fore": [Vector3(-0.1, 0.5, 0.8), Vector3(-0.04, 0.04, 1)],
			"thigh": [Vector3(0.05, -1, -0.6), Vector3(0.05, -0.5, 0.9)], "shin": [Vector3(0, -0.45, -1), Vector3(0, -1, -0.15)]},
	# Both feet ahead, flat in the air.
	"twofeet": {"hip": 1.0, "spine": Vector3(0, 0.45, -1), "chest": Vector3(0, 0.6, -0.8), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.85, 0.1, -0.4), Vector3(0.85, 0.0, -0.4)], "fore": [Vector3(0.4, 0.6, 0.3), Vector3(0.4, 0.6, 0.3)],
			"thigh": [Vector3(0.05, 0.12, 1), Vector3(0.05, 0.12, 1)], "shin": [Vector3(0, 0.08, 1), Vector3(0, 0.08, 1)]},
	"knees": {"hip": 1.0, "spine": Vector3(0, 1, -0.35), "chest": Vector3(0, 1, -0.05), "neck": Vector3(0, 1, 0.2), "arm": [Vector3(0.8, -0.3, 0.3), Vector3(0.8, -0.3, 0.3)], "fore": [Vector3(0.1, 0.4, 0.8), Vector3(0.1, 0.4, 0.8)],
			"thigh": [Vector3(0.08, 0.45, 1), Vector3(0.08, 0.45, 1)], "shin": [Vector3(0, -0.8, 0.35), Vector3(0, -0.8, 0.35)]},
	# The left shoulder pulled far back, the head to the right: the bullet passes between them.
	"slipback": {"hip": 0.93, "spine": Vector3(0.28, 1, -0.2), "chest": Vector3(0.4, 1, -0.3), "neck": Vector3(0.5, 1, 0.05), "arm": [Vector3(0.45, -0.35, -0.95), Vector3(0.35, -0.85, 0.3)], "fore": [Vector3(0.3, -0.5, -0.8), Vector3(0.0, -0.3, 1)],
			"thigh": [Vector3(0.12, -1, -0.45), Vector3(0.12, -0.75, 0.7)], "shin": [Vector3(0, -0.7, -0.75), Vector3(0, -1, -0.15)]},
	# Up and leaning back, the right arm with the pistol over it.
	"backaim": {"hip": 1.0, "spine": Vector3(0, 1, -0.5), "chest": Vector3(0, 1, -0.35), "neck": Vector3(0, 1, 0.35), "arm": [Vector3(0.8, 0.2, -0.4), Vector3(0.08, 0.25, 1)], "fore": [Vector3(0.5, 0.6, 0.0), Vector3(-0.02, 0.12, 1)],
			"thigh": [Vector3(0.08, -0.15, 1), Vector3(0.08, -1, 0.25)], "shin": [Vector3(0, -1, 0.2), Vector3(0, -1, -0.5)]},
	# Both arms round somebody; and he who is thrown on his back.
	"clasp": {"hip": 0.2, "toes": true, "spine": Vector3(0, 1, 0.05), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0.15, 1, -0.45), "arm": [Vector3(0.75, 0.35, 0.7), Vector3(0.75, 0.3, 0.7)], "fore": [Vector3(-0.7, 0.2, 0.7), Vector3(-0.7, 0.2, 0.7)],
			"thigh": [Vector3(0.18, -1, 0.1), Vector3(0.16, -1, -0.05)], "shin": [Vector3(0, -1, -0.4), Vector3(0, -1, -0.15)]},
	"onback1": {"spine": Vector3(0, 1, 0.1), "chest": Vector3(0, 1, 0.12), "neck": Vector3(0, 1, 0.45), "arm": [Vector3(0.9, 0.35, 0.3), Vector3(0.9, 0.2, 0.4)], "fore": [Vector3(0.3, 0.6, 0.7), Vector3(0.4, 0.7, 0.5)],
			"thigh": [Vector3(0.2, -0.8, 0.65), Vector3(0.25, -0.9, 0.4)], "shin": [Vector3(0.05, -1, -0.3), Vector3(0.05, -1, -0.1)]},
	"onback2": {"spine": Vector3(0, 1, 0.0), "chest": Vector3(0, 1, 0.0), "neck": Vector3(0.1, 1, 0.05), "arm": [Vector3(1, 0.3, 0.0), Vector3(1, -0.4, 0.0)], "fore": [Vector3(0.6, 0.8, 0.1), Vector3(0.7, -0.7, 0.1)],
			"thigh": [Vector3(0.25, -1, 0.05), Vector3(0.3, -1, 0.02)], "shin": [Vector3(0.1, -1, 0.0), Vector3(0.05, -1, -0.02)]},
	# Kneeling beside somebody, the needle in the right hand.
	"kneel": {"spine": Vector3(0, 1, 0.35), "chest": Vector3(0, 1, 0.4), "neck": Vector3(0, 1, 0.35), "arm": [Vector3(0.35, -0.6, 0.7), Vector3(0.3, -0.5, 0.75)], "fore": [Vector3(-0.1, -0.35, 0.95), Vector3(-0.15, -0.2, 0.95)],
			"thigh": [Vector3(0.15, -0.15, 1), Vector3(0.12, -1, 0.05)], "shin": [Vector3(0, -1, -0.1), Vector3(0, -0.2, -1)]},
	"jab": {"spine": Vector3(0, 1, 0.12), "chest": Vector3(0.05, 1, 0.2), "neck": Vector3(0.05, 1, 0.25), "arm": [Vector3(0.3, -0.85, 0.35), Vector3(0.25, -0.35, 0.9)], "fore": [Vector3(0.0, 0.1, 1), Vector3(-0.1, 0.0, 1)],
			"thigh": [Vector3(0.12, -1, 0.2), Vector3(0.12, -1, -0.05)], "shin": [Vector3(0, -1, -0.08), Vector3(0, -1, -0.12)]},
	# He who comes through the wall: a shoulder first, both arms round the other; and Arjun, bent double over that shoulder.
	"spear": {"hip": 1.0, "toes": true, "spine": Vector3(0.05, 1, 0.12), "chest": Vector3(0.12, 1, 0.1), "neck": Vector3(-0.35, 1, -0.3), "arm": [Vector3(0.7, 0.85, 0.15), Vector3(0.6, 0.95, 0.1)], "fore": [Vector3(-0.25, 0.95, 0.1), Vector3(-0.2, 1, 0.1)],
			"thigh": [Vector3(0.14, -1, 0.35), Vector3(0.16, -1, -0.3)], "shin": [Vector3(0, -1, -0.7), Vector3(0, -1, -0.25)]},
	"wrap": {"hip": 1.0, "toes": true, "spine": Vector3(0.05, 1, 0.2), "chest": Vector3(0.12, 1, 0.16), "neck": Vector3(-0.4, 1, -0.1), "arm": [Vector3(0.6, 0.9, 0.0), Vector3(0.45, 0.95, 0.0)], "fore": [Vector3(-0.85, 0.4, 0.1), Vector3(-0.85, 0.3, 0.1)],
			"thigh": [Vector3(0.14, -1, -0.25), Vector3(0.16, -1, 0.4)], "shin": [Vector3(0, -1, -0.3), Vector3(0, -1, -0.65)]},
	"braced": {"spine": Vector3(0.1, 1, -0.05), "chest": Vector3(0.45, 1, 0.0), "neck": Vector3(0.7, 1, 0.1), "arm": [Vector3(0.9, 0.25, 0.4), Vector3(0.1, 0.0, 1)], "fore": [Vector3(0.1, 0.95, 0.3), Vector3(-0.85, 0.5, 0.4)],
			"thigh": [Vector3(0.1, -0.7, 0.75), Vector3(0.2, -1, -0.3)], "shin": [Vector3(0, -1, -0.3), Vector3(0, -1, -0.5)]},
	"fold1": {"hip": 1.0, "spine": Vector3(0, 1, 0.55), "chest": Vector3(0.05, 0.7, 1), "neck": Vector3(0.05, 0.55, 1), "arm": [Vector3(0.5, 0.1, 1), Vector3(0.45, -0.1, 1)], "fore": [Vector3(0.25, 0.15, 1), Vector3(0.2, 0.2, 1)],
			"thigh": [Vector3(0.14, -0.75, 0.8), Vector3(0.2, -0.55, 1)], "shin": [Vector3(0, -0.8, 0.5), Vector3(0.05, -0.6, 0.8)]},
	"fold2": {"hip": 1.0, "spine": Vector3(0.05, 1, 0.75), "chest": Vector3(0.1, 0.45, 1), "neck": Vector3(-0.1, 0.1, 1), "arm": [Vector3(0.7, -0.2, 1), Vector3(0.4, 0.35, 1)], "fore": [Vector3(0.3, -0.35, 1), Vector3(0.0, 0.7, 0.8)],
			"thigh": [Vector3(0.18, -0.5, 1), Vector3(0.16, -0.8, 0.75)], "shin": [Vector3(0.05, -0.75, 0.6), Vector3(0, -1, 0.1)]},
	"whip": {"hip": 1.0, "spine": Vector3(0, 1, 0.1), "chest": Vector3(-0.05, 1, -0.2), "neck": Vector3(0.05, 1, -0.6), "arm": [Vector3(0.9, 0.7, 0.2), Vector3(0.75, 0.85, 0.35)], "fore": [Vector3(0.5, 0.9, 0.3), Vector3(0.2, 1, 0.4)],
			"thigh": [Vector3(0.22, -0.7, 0.9), Vector3(0.14, -0.95, 0.35)], "shin": [Vector3(0, -1, -0.1), Vector3(0.05, -0.9, -0.6)]},
	# A bullet in the head: it is thrown back, then everything lets go.
	"snap": {"spine": Vector3(0, 1, -0.12), "chest": Vector3(0.08, 1, -0.3), "neck": Vector3(0.15, 0.7, -1), "arm": [Vector3(0.55, -0.4, 0.8), Vector3(0.6, 0.15, 0.8)], "fore": [Vector3(0.1, 0.2, 1), Vector3(0.3, 0.6, 0.7)],
			"thigh": [Vector3(0.14, -1, 0.15), Vector3(0.16, -1, -0.05)], "shin": [Vector3(0, -1, -0.12), Vector3(0, -1, -0.2)]},
	"limp": {"spine": Vector3(0.05, 1, -0.35), "chest": Vector3(0.1, 1, -0.4), "neck": Vector3(0.3, 1, 0.1), "arm": [Vector3(0.6, -0.9, 0.35), Vector3(0.7, -0.75, 0.2)], "fore": [Vector3(0.2, -0.9, 0.5), Vector3(0.4, -0.5, 0.6)],
			"thigh": [Vector3(0.2, -0.75, 0.7), Vector3(0.24, -0.9, 0.45)], "shin": [Vector3(0, -0.8, -0.65), Vector3(0.05, -0.8, -0.7)]},
	# The needle in his own left arm.
	"selfjab": {"spine": Vector3(0, 1, 0.08), "chest": Vector3(0, 1, 0.16), "neck": Vector3(0.25, 1, 0.45), "arm": [Vector3(0.35, -0.55, 0.75), Vector3(0.45, -0.7, 0.65)], "fore": [Vector3(-0.1, 0.25, 1), Vector3(-0.9, 0.35, 0.45)],
			"thigh": [Vector3(0.12, -1, 0.12), Vector3(0.12, -1, -0.05)], "shin": [Vector3(0, -1, -0.06), Vector3(0, -1, -0.1)]},
	# The RPG on his right shoulder: running with it, and standing behind it.
	"rp1": {"hip": 0.94, "spine": Vector3(0, 1, 0.2), "chest": Vector3(0.05, 1, 0.14), "neck": Vector3(0.1, 1, 0.08), "arm": [Vector3(0.05, -0.45, 0.9), Vector3(0.4, -0.75, 0.55)], "fore": [Vector3(-0.75, 0.6, 0.65), Vector3(-0.2, 0.95, 0.55)],
			"thigh": [Vector3(0.05, -0.55, 0.9), Vector3(0.05, -1, -0.55)], "shin": [Vector3(0, -1, -0.15), Vector3(0, -0.5, -1)]},
	"rp2": {"hip": 0.94, "spine": Vector3(0, 1, 0.2), "chest": Vector3(0.05, 1, 0.14), "neck": Vector3(0.1, 1, 0.08), "arm": [Vector3(0.05, -0.45, 0.9), Vector3(0.4, -0.75, 0.55)], "fore": [Vector3(-0.75, 0.6, 0.65), Vector3(-0.2, 0.95, 0.55)],
			"thigh": [Vector3(0.05, -1, -0.55), Vector3(0.05, -0.55, 0.9)], "shin": [Vector3(0, -0.5, -1), Vector3(0, -1, -0.15)]},
	"rpaim": {"spine": Vector3(0.02, 1, 0.1), "chest": Vector3(0.05, 1, 0.05), "neck": Vector3(0.12, 1, 0.02), "arm": [Vector3(0.05, -0.4, 0.9), Vector3(0.4, -0.75, 0.55)], "fore": [Vector3(-0.75, 0.65, 0.6), Vector3(-0.2, 0.95, 0.55)],
			"thigh": [Vector3(0.14, -0.9, 0.5), Vector3(0.2, -1, -0.35)], "shin": [Vector3(0, -1, -0.12), Vector3(0.05, -1, -0.4)]},
	"soar": {"hip": 1.0, "spine": Vector3(0, 1, -0.05), "chest": Vector3(0, 1, -0.2), "neck": Vector3(0, 1, 0.0), "arm": [Vector3(1, 0.3, -0.15), Vector3(1, 0.25, -0.15)], "fore": [Vector3(0.9, 0.35, 0.1), Vector3(0.9, 0.35, 0.1)],
			"thigh": [Vector3(0.18, -0.75, 0.6), Vector3(0.16, -1, -0.35)], "shin": [Vector3(0, -1, -0.5), Vector3(0, -0.8, -0.75)]},
	# The tackle: arms wide open, then a shoulder in his chest and both arms round him.
	"topen": {"hip": 0.7, "toes": true, "spine": Vector3(0, 1, 0.05), "chest": Vector3(0.05, 1, 0.0), "neck": Vector3(0, 1, -0.4), "arm": [Vector3(0.9, 0.75, 0.25), Vector3(0.9, 0.75, 0.25)], "fore": [Vector3(0.25, 1, 0.25), Vector3(0.25, 1, 0.25)],
			"thigh": [Vector3(0.14, -0.8, 0.6), Vector3(0.16, -1, -0.25)], "shin": [Vector3(0, -1, -0.6), Vector3(0, -1, -0.3)]},
	"tspear": {"hip": 0.2, "toes": true, "spine": Vector3(0.05, 1, 0.12), "chest": Vector3(0.12, 1, 0.1), "neck": Vector3(-0.35, 1, -0.3), "arm": [Vector3(0.7, 0.85, 0.15), Vector3(0.6, 0.95, 0.1)], "fore": [Vector3(-0.25, 0.95, 0.1), Vector3(-0.2, 1, 0.1)],
			"thigh": [Vector3(0.14, -1, 0.2), Vector3(0.16, -1, -0.3)], "shin": [Vector3(0, -1, -0.5), Vector3(0, -1, -0.2)]},
	"twrap": {"hip": 0.2, "toes": true, "spine": Vector3(0.05, 1, 0.1), "chest": Vector3(0.12, 1, 0.1), "neck": Vector3(-0.4, 1, -0.2), "arm": [Vector3(0.6, 0.9, 0.1), Vector3(0.45, 0.95, 0.1)], "fore": [Vector3(-0.85, 0.4, 0.2), Vector3(-0.85, 0.3, 0.2)],
			"thigh": [Vector3(0.14, -1, -0.2), Vector3(0.16, -1, 0.15)], "shin": [Vector3(0, -1, -0.25), Vector3(0, -1, -0.55)]},
	# Slowly up after a bad fall: on his elbows, on hands and knees, on one knee with a hand on his ribs, bent double.
	"elbows": {"toes": true, "spine": Vector3(0, 1, -0.2), "chest": Vector3(0.05, 1, -0.45), "neck": Vector3(0.1, 1, 0.35), "arm": [Vector3(0.25, 0.3, 0.95), Vector3(0.2, 0.4, 0.9)], "fore": [Vector3(-0.3, 1, 0.12), Vector3(-0.1, 1, 0.12)],
			"thigh": [Vector3(0.18, -1, 0.02), Vector3(0.2, -1, 0.1)], "shin": [Vector3(0, -1, -0.05), Vector3(0.05, -1, -0.02)]},
	"fours": {"toes": true, "spine": Vector3(0, 1, -0.08), "chest": Vector3(0.04, 1, -0.12), "neck": Vector3(0.1, 0.75, 0.8), "arm": [Vector3(0.2, 0.15, 1), Vector3(0.2, 0.05, 1)], "fore": [Vector3(-0.05, 0.1, 1), Vector3(-0.05, 0.05, 1)],
			"thigh": [Vector3(0.15, 0.1, 1), Vector3(0.15, -0.25, 1)], "shin": [Vector3(0, -1, 0.02), Vector3(0, -1, 0.02)]},
	"soreknee": {"spine": Vector3(0.05, 1, 0.55), "chest": Vector3(0.12, 1, 0.7), "neck": Vector3(0.05, 0.9, 0.7), "arm": [Vector3(0.2, -0.75, 0.45), Vector3(0.28, -0.6, 0.7)], "fore": [Vector3(-0.9, -0.05, 0.5), Vector3(-0.2, -0.45, 0.85)],
			"thigh": [Vector3(0.12, -1, 0.05), Vector3(0.18, -0.1, 1)], "shin": [Vector3(0, -0.2, -1), Vector3(0, -1, -0.1)]},
	"bent1": {"spine": Vector3(0.08, 1, 0.5), "chest": Vector3(0.14, 1, 0.6), "neck": Vector3(0.1, 0.95, 0.55), "arm": [Vector3(0.2, -0.75, 0.45), Vector3(0.35, -0.9, 0.35)], "fore": [Vector3(-0.9, -0.05, 0.5), Vector3(-0.05, -0.9, 0.45)],
			"thigh": [Vector3(0.16, -0.85, 0.5), Vector3(0.18, -1, 0.1)], "shin": [Vector3(0, -1, -0.45), Vector3(0, -0.95, -0.5)]},
	"bent2": {"spine": Vector3(0.03, 1, 0.22), "chest": Vector3(0.1, 1, 0.3), "neck": Vector3(-0.1, 1, 0.3), "arm": [Vector3(0.2, -0.8, 0.4), Vector3(0.3, -1, 0.1)], "fore": [Vector3(-0.9, -0.1, 0.5), Vector3(0.0, -1, 0.35)],
			"thigh": [Vector3(0.14, -1, 0.25), Vector3(0.16, -1, -0.1)], "shin": [Vector3(0, -1, -0.2), Vector3(0, -1, -0.25)]},
	"soresit": {"spine": Vector3(0.05, 1, 0.1), "chest": Vector3(0.12, 1, 0.3), "neck": Vector3(0.1, 0.95, 0.5), "arm": [Vector3(0.2, -0.75, 0.45), Vector3(0.45, -0.9, -0.5)], "fore": [Vector3(-0.9, -0.05, 0.5), Vector3(0.1, -1, -0.15)],
			"thigh": [Vector3(0.2, 0.5, 0.9), Vector3(0.25, 0.08, 1)], "shin": [Vector3(0, -1, 0.3), Vector3(0.05, -0.2, 1)]},
	# Sitting on the floor, leaning back on both hands.
	"floor": {"spine": Vector3(0, 1, -0.45), "chest": Vector3(0, 1, -0.3), "neck": Vector3(0, 1, 0.35), "arm": [Vector3(0.45, -0.9, -0.55), Vector3(0.45, -0.9, -0.55)], "fore": [Vector3(0.1, -1, -0.1), Vector3(0.1, -1, -0.1)],
			"thigh": [Vector3(0.2, 0.55, 0.85), Vector3(0.25, 0.05, 1)], "shin": [Vector3(0, -1, 0.35), Vector3(0.05, -0.25, 1)]},
}
const CLIPS := {
	"dragged": [[0.0, "stretch1", [88, 0, 3]], [0.22, "stretch2", [88, 0, -4]], [0.45, "stretch1", [88, 0, 3]]],
	"trip": [[0.0, "giveup", [0, 0, 0]], [0.25, "flail", [14, 0, 6]], [0.6, "super", [62, 0, 0]], [0.85, "stretch1", [88, 0, 0]], [1.0, "stretch1", [88, 0, 0]]],
	"dive": [[0.0, "load", [4, 0, 0]], [0.2, "shot", [34, 0, 0]], [0.55, "super", [74, 0, 0]], [0.85, "stretch1", [88, 0, 0]], [1.0, "stretch1", [88, 0, 0]]],
	"getup": [[0.0, "stretch1", [88, 0, 0]], [0.4, "low", [26, 0, 0]], [0.7, "touch", [10, 0, 0]], [1.0, "push", [4, 0, 0]]],
	"hooked": [[0.0, "hook1", [88, 0, 2]], [0.35, "hook2", [88, 0, -2]], [0.7, "hook1", [88, 0, 2]]],
	"dangle": [[0.0, "dangle1", [0, 0, 4]], [0.45, "dangle2", [0, 8, -5]], [0.9, "dangle1", [0, 0, 4]]],
	"choked": [[0.0, "choke1", [0, 0, 0]], [0.4, "choke2", [0, 5, 2]], [0.8, "choke1", [0, -4, -2]], [1.1, "choke1", [0, 0, 0]]],
	"grip": [[0.0, "grip1", [0, 0, 0]], [0.9, "grip2", [0, 2, 0]], [1.8, "grip1", [0, 0, 0]]],
	"haul": [[0.0, "haul1", [0, 0, 0]], [0.32, "haul2", [0, 0, 0]], [0.64, "haul1", [0, 0, 0]]],
	"kick": [[0.0, "push", [2, 0, 0]], [0.28, "kickup", [0, 0, 0]], [0.45, "kickout", [0, 0, 0]], [0.68, "kickout", [0, 0, 0]], [1.0, "push", [4, 0, 0]]],
	"drop": [[0.0, "palm", [0, 0, 0]], [0.9, "palm", [2, 0, 0]], [1.4, "lookup", [0, 0, 0]], [3.0, "lookup", [-2, 0, 0]]],
	"sit": [[0.0, "floor", [0, 0, 0]], [1.0, "floor", [3, 0, 0]], [2.0, "floor", [0, 0, 0]]],
	"stand": [[0.0, "stand1", [0, 0, 0]], [1.2, "stand2", [0, 2, 0]], [2.4, "stand1", [0, 0, 0]]],
	"speak": [[0.0, "stand1", [0, 0, 0]], [0.5, "speak", [0, 3, 0]], [1.0, "speak", [2, -3, 0]], [1.6, "stand2", [0, 0, 0]], [2.2, "speak", [1, 2, 0]], [2.8, "stand1", [0, 0, 0]]],
	"slide": [[0.0, "push", [4, 0, 0]], [0.1, "drive", [-6, -4, 0]], [0.2, "skid1", [0, -8, 0]], [0.5, "skid2", [0, -12, 0]], [0.78, "skid1", [0, -8, 0]], [0.9, "touch", [2, 0, 0]], [1.0, "push", [4, 0, 0]]],
	"cower": [[0.0, "cower", [0, 0, 0]], [0.12, "cower", [4, 4, 0]], [0.24, "cower", [0, 0, 0]]],
	"crush": [[0.0, "cower", [0, 0, 0]], [0.05, "cower", [34, 0, 0]], [0.12, "stretch2", [92, 0, 6]], [0.2, "stretch1", [84, 0, -3]], [0.3, "stretch2", [88, 0, 2]], [0.5, "stretch2", [88, 0, 0]]],
	"crushed": [[0.0, "stretch2", [88, 0, 0]], [1.0, "stretch2", [88, 0, 0]]],
	"runaim": [[0.0, "ra1", [6, 0, 0]], [0.17, "ra2", [6, 0, 0]], [0.34, "ra1", [6, 0, 0]]],
	"dropkick": [[0.0, "load", [0, 0, 0]], [0.16, "knees", [-6, 0, 0]], [0.34, "twofeet", [-4, 0, 0]], [0.6, "twofeet", [0, 0, 0]], [0.8, "knees", [0, 0, 0]], [1.0, "land", [0, 0, 0]]],
	"dodge": [[0.0, "ra2", [6, 0, 0]], [0.22, "slipback", [0, 34, 0]], [0.6, "slipback", [-4, 46, 0]], [1.0, "ra1", [4, 0, 0]]],
	"backshot": [[0.0, "load", [0, 0, 0]], [0.25, "up", [-8, 0, 0]], [0.55, "backaim", [-22, 0, 0]], [1.0, "backaim", [-46, 0, 0]]],
	"tackle": [[0.0, "load", [6, 0, 0]], [0.18, "shot", [34, 0, 0]], [0.36, "clasp", [66, 0, 0]], [0.6, "clasp", [86, 0, 0]], [1.0, "clasp", [88, 0, 0]]],
	"clasp": [[0.0, "clasp", [88, 0, 2]], [0.3, "clasp", [84, 0, -3]], [0.6, "clasp", [88, 0, 2]]],
	"leaptackle": [[0.0, "load", [8, 0, 0]], [0.07, "shot", [30, 0, 0]], [0.17, "topen", [62, 0, 0]], [0.245, "tspear", [80, 0, 0]], [0.29, "twrap", [84, 0, 0]], [0.6, "twrap", [82, 0, 5]], [1.0, "twrap", [88, 0, 0]]],
	"hurtup": [[0.0, "stretch1", [88, 0, 0]], [0.35, "stretch2", [88, 0, 3]], [0.75, "elbows", [84, 0, -3]], [0.95, "elbows", [87, 0, -4]], [1.35, "fours", [80, 0, 2]], [1.55, "fours", [84, 3, 3]], [1.95, "soreknee", [6, 0, 0]], [2.15, "soreknee", [10, 0, 2]], [2.6, "bent1", [6, 0, -3]], [3.0, "bent2", [2, 0, 2]]],
	"hurtback": [[0.0, "onback2", [-90, 0, 0]], [0.35, "onback1", [-86, 0, 5]], [0.85, "soresit", [-24, 0, 4]], [1.2, "soresit", [-4, 0, 3]], [1.4, "soresit", [2, 0, 5]], [1.9, "soreknee", [6, 0, 0]], [2.15, "soreknee", [10, 0, 2]], [2.6, "bent1", [6, 0, -3]], [3.0, "bent2", [2, 0, 2]]],
	"tackled": [[0.0, "giveup", [0, 0, 0]], [0.2, "onback1", [-34, 0, 0]], [0.5, "onback1", [-80, 0, 4]], [1.0, "onback1", [-88, 0, -4]]],
	"speared": [[0.0, "braced", [4, 0, 0]], [0.035, "fold1", [26, 0, 0]], [0.09, "fold2", [40, 0, 4]], [0.16, "fold2", [30, 0, 6]], [0.21, "whip", [-14, 0, 2]], [0.34, "fold1", [-30, 6, -6]], [0.55, "whip", [-62, 12, -10]], [0.8, "-whip", [-84, 16, 4]], [1.0, "whip", [-96, 20, 10]]],
	"braced": [[0.0, "braced", [2, 0, 0]], [1.0, "braced", [-6, 6, 0]]],
	"spear": [[0.0, "drive", [22, 0, 0]], [0.05, "shot", [44, 0, 0]], [0.1, "spear", [66, 0, 0]], [0.135, "spear", [74, 0, 0]], [0.17, "wrap", [80, 0, 0]], [0.27, "wrap", [84, 0, 0]], [0.42, "wrap", [96, 0, 6]], [1.0, "wrap", [128, 0, 14]]],
	"headshot": [[0.0, "ra2", [0, 0, 0]], [0.08, "snap", [-8, 0, 0]], [0.24, "snap", [-14, 0, 3]], [0.45, "limp", [-22, 0, 6]], [0.72, "onback1", [-66, 0, 4]], [0.88, "onback2", [-90, 0, 0]], [1.0, "onback2", [-88, 0, 0]]],
	"selfjab": [[0.0, "stand1", [0, 0, 0]], [0.35, "selfjab", [2, 0, 0]], [0.8, "selfjab", [4, 0, 0]], [1.0, "stand1", [0, 0, 0]]],
	"rpgrun": [[0.0, "rp1", [6, 0, 0]], [0.18, "rp2", [6, 0, 0]], [0.36, "rp1", [6, 0, 0]]],
	"rpgaim": [[0.0, "rpaim", [0, 0, 0]], [0.6, "rpaim", [-3, 0, 0]], [1.2, "rpaim", [0, 0, 0]]],
	"flatback": [[0.0, "onback1", [-88, 0, 0]], [0.12, "onback2", [-84, 0, 0]], [0.3, "onback2", [-90, 0, 0]], [1.0, "onback2", [-90, 0, 0]]],
	"inject": [[0.0, "kneel", [0, 0, 0]], [0.5, "kneel", [6, 0, 0]], [1.0, "kneel", [0, 0, 0]]],
	"jab": [[0.0, "stand1", [0, 0, 0]], [0.35, "jab", [0, 0, 0]], [0.8, "jab", [2, 0, 0]], [1.0, "stand1", [0, 0, 0]]],
	"skate": [[0.0, "skid1", [0, -8, 0]], [0.35, "skid2", [0, -12, 3]], [0.7, "skid1", [0, -8, 0]]],
	"soar": [[0.0, "load", [6, 0, 0]], [0.1, "shot", [10, 0, 0]], [0.28, "soar", [4, 0, 0]], [0.62, "-soar", [10, 0, 0]], [0.84, "flail", [14, 0, 0]], [1.0, "cover", [12, 0, 0]]],
	"onback": [[0.0, "cover", [-10, 0, 0]], [0.3, "floor", [-30, 0, 0]], [0.6, "onback2", [-70, 0, 0]], [1.0, "onback1", [-60, 0, 0]]],
	"blown": [[0.0, "flail", [-10, 0, 0]], [0.3, "-flail", [-60, 20, 0]], [0.65, "flail", [-120, 40, 20]], [1.0, "-flail", [-190, 60, 30]]],
}
const LOOPS := ["rpgrun", "rpgaim", "runaim", "clasp", "inject", "skate", "cower", "crushed", "dragged", "hooked", "dangle", "choked", "grip", "haul", "sit", "stand", "speak"]

static var _lib: AnimationLibrary


static func give(rig: D4Rig) -> void:
	if _lib == null:
		_lib = AnimationLibrary.new()
		for k: String in POSES:
			D19Moves.extra["jl_" + k] = POSES[k]
		for k: String in CLIPS:
			var keys := (CLIPS[k] as Array).map(func(e: Array) -> Array: return [e[0], ("-" if str(e[1]).begins_with("-") else "") + "jl_" + str(e[1]).trim_prefix("-") if POSES.has(str(e[1]).trim_prefix("-")) else e[1], e[2]])
			_lib.add_animation(k, D19Moves._clip(rig, keys, k in LOOPS))
	if not rig.anim.has_animation_library("jl"):
		rig.anim.add_animation_library("jl", _lib)
