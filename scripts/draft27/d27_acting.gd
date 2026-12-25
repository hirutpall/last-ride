class_name D27Acting
extends SkeletonModifier3D
## Draft 27: acting for scenes in which people talk (the opening of the island, D24Story): poses with a mood (library "ac"),
## breathing that shows, and a head that turns to whoever speaks.
##   D27Acting.give(rig); D27Acting.of(rig).look = func() -> Vector3: return place; .breath = 1.0 (hurt, out of breath)
## Hands that touch somebody: D27Grip. Numbers: [d27_acting]. enabled = false: the scene as it was in Draft 24.

const POSES := {
	# Down against a wall: one knee up, the forearm on it, the other hand on the wound, the head hanging.
	"slump1": {"spine": Vector3(0.03, 1, -0.3), "chest": Vector3(0.06, 1, -0.02), "neck": Vector3(0.12, 0.85, 0.62), "arm": [Vector3(0.25, -0.5, 0.75), Vector3(0.22, -0.9, 0.3)], "fore": [Vector3(-0.1, -0.1, 1), Vector3(-0.8, 0.05, 0.55)],
			"thigh": [Vector3(0.16, 0.62, 0.8), Vector3(0.28, 0.06, 1)], "shin": [Vector3(0, -1, 0.32), Vector3(0.05, -0.22, 1)]},
	"slump2": {"spine": Vector3(0.03, 1, -0.24), "chest": Vector3(0.06, 1, 0.08), "neck": Vector3(0.16, 0.8, 0.72), "arm": [Vector3(0.25, -0.5, 0.75), Vector3(0.22, -0.92, 0.32)], "fore": [Vector3(-0.1, -0.16, 1), Vector3(-0.8, 0.0, 0.55)],
			"thigh": [Vector3(0.16, 0.62, 0.8), Vector3(0.28, 0.06, 1)], "shin": [Vector3(0, -1, 0.32), Vector3(0.05, -0.22, 1)]},
	# Sitting, the left hand up before his chest, the right one round its wrist.
	"hand1": {"spine": Vector3(0, 1, -0.16), "chest": Vector3(0, 1, 0.16), "neck": Vector3(0, 0.95, 0.4), "arm": [Vector3(0.22, -0.8, 0.45), Vector3(0.25, -0.8, 0.42)], "fore": [Vector3(-0.28, 0.72, 0.62), Vector3(-0.75, 0.28, 0.7)],
			"thigh": [Vector3(0.24, 0.4, 0.92), Vector3(0.2, 0.62, 0.8)], "shin": [Vector3(0.04, -0.85, 0.5), Vector3(0, -1, 0.3)]},
	"hand2": {"spine": Vector3(0.05, 1, -0.06), "chest": Vector3(0.05, 1, 0.34), "neck": Vector3(0.05, 0.85, 0.6), "arm": [Vector3(0.2, -0.82, 0.4), Vector3(0.24, -0.82, 0.38)], "fore": [Vector3(-0.3, 0.7, 0.6), Vector3(-0.78, 0.28, 0.66)],
			"thigh": [Vector3(0.24, 0.42, 0.9), Vector3(0.2, 0.64, 0.78)], "shin": [Vector3(0.04, -0.85, 0.5), Vector3(0, -1, 0.3)]},
	# On one knee before somebody, both hands at work (they are led by D27Grip).
	"tend1": {"spine": Vector3(0, 1, 0.3), "chest": Vector3(0.03, 1, 0.42), "neck": Vector3(0, 1, 0.45), "arm": [Vector3(0.3, -0.75, 0.55), Vector3(0.3, -0.75, 0.55)], "fore": [Vector3(-0.25, 0.1, 1), Vector3(-0.25, 0.1, 1)],
			"thigh": [Vector3(0.2, -0.12, 1), Vector3(0.12, -1, 0.02)], "shin": [Vector3(0, -1, -0.1), Vector3(0, -0.2, -1)]},
	"tend2": {"spine": Vector3(0.02, 1, 0.34), "chest": Vector3(-0.02, 1, 0.46), "neck": Vector3(0.05, 1, 0.5), "arm": [Vector3(0.32, -0.75, 0.5), Vector3(0.28, -0.72, 0.6)], "fore": [Vector3(-0.25, 0.16, 1), Vector3(-0.25, 0.04, 1)],
			"thigh": [Vector3(0.2, -0.12, 1), Vector3(0.12, -1, 0.02)], "shin": [Vector3(0, -1, -0.1), Vector3(0, -0.2, -1)]},
	# On one knee, at rest: a forearm over the knee, the other hand hanging.
	"rest1": {"spine": Vector3(0, 1, 0.12), "chest": Vector3(0, 1, 0.24), "neck": Vector3(0, 1, 0.14), "arm": [Vector3(0.28, -0.72, 0.62), Vector3(0.22, -1, 0.16)], "fore": [Vector3(-0.35, 0.02, 1), Vector3(-0.1, -0.85, 0.5)],
			"thigh": [Vector3(0.22, -0.12, 1), Vector3(0.12, -1, 0.02)], "shin": [Vector3(0, -1, -0.1), Vector3(0, -0.2, -1)]},
	"rest2": {"spine": Vector3(0.03, 1, 0.16), "chest": Vector3(0.03, 1, 0.28), "neck": Vector3(0.05, 1, 0.2), "arm": [Vector3(0.28, -0.72, 0.62), Vector3(0.28, -0.75, 0.6)], "fore": [Vector3(-0.35, -0.02, 1), Vector3(0.05, 0.35, 1)],
			"thigh": [Vector3(0.22, -0.12, 1), Vector3(0.12, -1, 0.02)], "shin": [Vector3(0, -1, -0.1), Vector3(0, -0.2, -1)]},
	# Out of breath, the hands on the knees.
	"spent1": {"spine": Vector3(0, 0.8, 0.75), "chest": Vector3(0, 0.62, 0.85), "neck": Vector3(0, 0.75, 0.75), "arm": [Vector3(0.12, -1, 0.3), Vector3(0.12, -1, 0.3)], "fore": [Vector3(0.04, -1, 0.04), Vector3(0.04, -1, 0.04)],
			"thigh": [Vector3(0.2, -1, 0.5), Vector3(0.2, -1, 0.5)], "shin": [Vector3(0.02, -1, -0.5), Vector3(0.02, -1, -0.5)]},
	"spent2": {"spine": Vector3(0, 0.86, 0.68), "chest": Vector3(0, 0.74, 0.74), "neck": Vector3(0, 0.85, 0.5), "arm": [Vector3(0.14, -1, 0.26), Vector3(0.14, -1, 0.26)], "fore": [Vector3(0.05, -1, 0.06), Vector3(0.05, -1, 0.06)],
			"thigh": [Vector3(0.2, -1, 0.46), Vector3(0.2, -1, 0.46)], "shin": [Vector3(0.02, -1, -0.46), Vector3(0.02, -1, -0.46)]},
	# Upright again, one hand at the side that hurts, the other one points back.
	"point": {"spine": Vector3(0.06, 1, 0.1), "chest": Vector3(0.1, 1, 0.16), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.5, -0.75, 0.1), Vector3(0.85, -0.25, 0.1)], "fore": [Vector3(-0.8, -0.15, 0.55), Vector3(0.75, 0.3, -0.1)],
			"thigh": [Vector3(0.14, -1, 0.1), Vector3(0.12, -1, -0.04)], "shin": [Vector3(0, -1, -0.12), Vector3(0, -1, -0.1)]},
	"side": {"spine": Vector3(0.05, 1, 0.12), "chest": Vector3(0.1, 1, 0.2), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.5, -0.75, 0.1), Vector3(0.2, -1, 0.05)], "fore": [Vector3(-0.8, -0.15, 0.55), Vector3(0.0, -1, 0.3)],
			"thigh": [Vector3(0.14, -1, 0.1), Vector3(0.12, -1, -0.04)], "shin": [Vector3(0, -1, -0.12), Vector3(0, -1, -0.1)]},
	# His back at a wall, the hands flat behind him; then one hand speaks.
	"wall1": {"spine": Vector3(0, 1, -0.1), "chest": Vector3(0, 1, -0.06), "neck": Vector3(0, 1, 0.02), "arm": [Vector3(0.28, -1, -0.12), Vector3(0.28, -1, -0.12)], "fore": [Vector3(0.06, -1, 0.0), Vector3(0.06, -1, 0.0)],
			"thigh": [Vector3(0.12, -1, 0.2), Vector3(0.14, -1, 0.12)], "shin": [Vector3(0, -1, 0.02), Vector3(0, -1, -0.06)]},
	"wall2": {"spine": Vector3(0, 1, -0.06), "chest": Vector3(0, 1, 0.02), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.28, -1, -0.12), Vector3(0.35, -0.75, 0.45)], "fore": [Vector3(0.06, -1, 0.0), Vector3(0.05, 0.6, 0.85)],
			"thigh": [Vector3(0.12, -1, 0.2), Vector3(0.14, -1, 0.12)], "shin": [Vector3(0, -1, 0.02), Vector3(0, -1, -0.06)]},
	# Ready for a fight, but unsure.
	"wary1": {"spine": Vector3(0.04, 1, 0.12), "chest": Vector3(0, 1, 0.2), "neck": Vector3(0, 1, 0.08), "arm": [Vector3(0.4, -0.75, 0.4), Vector3(0.38, -0.85, 0.15)], "fore": [Vector3(-0.2, 0.55, 0.85), Vector3(-0.2, 0.2, 1)],
			"thigh": [Vector3(0.18, -0.95, 0.35), Vector3(0.2, -1, -0.2)], "shin": [Vector3(0, -1, -0.12), Vector3(0, -1, -0.35)]},
	"wary2": {"spine": Vector3(-0.03, 1, 0.16), "chest": Vector3(0, 1, 0.22), "neck": Vector3(0, 1, 0.06), "arm": [Vector3(0.42, -0.75, 0.36), Vector3(0.38, -0.85, 0.2)], "fore": [Vector3(-0.2, 0.5, 0.85), Vector3(-0.2, 0.26, 1)],
			"thigh": [Vector3(0.18, -0.95, 0.38), Vector3(0.2, -1, -0.24)], "shin": [Vector3(0, -1, -0.16), Vector3(0, -1, -0.4)]},
	# "Come on, get in": the arm swings towards the auto.
	"come1": {"spine": Vector3(0, 1, 0.14), "chest": Vector3(-0.05, 1, 0.22), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.35, -0.85, 0.2), Vector3(0.35, -0.25, 0.85)], "fore": [Vector3(0, -0.5, 0.8), Vector3(0.1, 0.35, 1)],
			"thigh": [Vector3(0.14, -1, 0.3), Vector3(0.14, -1, -0.15)], "shin": [Vector3(0, -1, -0.12), Vector3(0, -1, -0.25)]},
	"come2": {"spine": Vector3(0, 1, 0.06), "chest": Vector3(0.1, 1, 0.08), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.35, -0.85, 0.1), Vector3(0.8, -0.35, 0.3)], "fore": [Vector3(0, -0.6, 0.7), Vector3(0.3, 0.8, -0.25)],
			"thigh": [Vector3(0.14, -1, 0.3), Vector3(0.14, -1, -0.15)], "shin": [Vector3(0, -1, -0.12), Vector3(0, -1, -0.25)]},
	# Talking on his feet, quietly.
	"tell1": {"spine": Vector3(0.05, 1, 0.02), "chest": Vector3(0.03, 1, 0.08), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.2, -1, 0.06), Vector3(0.24, -1, 0.1)], "fore": [Vector3(0, -1, 0.25), Vector3(-0.05, -0.8, 0.55)],
			"thigh": [Vector3(0.12, -1, 0.05), Vector3(0.2, -1, 0.14)], "shin": [Vector3(0, -1, -0.05), Vector3(0, -1, -0.16)]},
	"tell2": {"spine": Vector3(0.03, 1, 0.07), "chest": Vector3(0, 1, 0.16), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.28, -0.95, 0.12), Vector3(0.3, -0.8, 0.42)], "fore": [Vector3(0.05, -0.55, 0.8), Vector3(0.12, 0.3, 1)],
			"thigh": [Vector3(0.12, -1, 0.05), Vector3(0.2, -1, 0.14)], "shin": [Vector3(0, -1, -0.05), Vector3(0, -1, -0.16)]},
	"tell3": {"spine": Vector3(0.02, 1, 0.1), "chest": Vector3(-0.03, 1, 0.2), "neck": Vector3(0.03, 1, 0.1), "arm": [Vector3(0.32, -0.85, 0.36), Vector3(0.34, -0.82, 0.38)], "fore": [Vector3(0.2, 0.1, 1), Vector3(0.22, 0.05, 1)],
			"thigh": [Vector3(0.12, -1, 0.05), Vector3(0.2, -1, 0.14)], "shin": [Vector3(0, -1, -0.05), Vector3(0, -1, -0.16)]},
	# A shoulder at a post, the ankles crossed, thumbs in the belt.
	"post1": {"spine": Vector3(-0.14, 1, -0.02), "chest": Vector3(-0.1, 1, 0.04), "neck": Vector3(0.05, 1, 0.1), "arm": [Vector3(0.42, -0.9, -0.1), Vector3(0.36, -0.9, -0.06)], "fore": [Vector3(-0.62, -0.62, 0.5), Vector3(-0.6, -0.66, 0.5)],
			"thigh": [Vector3(0.12, -1, 0.0), Vector3(-0.1, -1, 0.16)], "shin": [Vector3(0.02, -1, -0.03), Vector3(-0.12, -1, 0.02)]},
	"post2": {"spine": Vector3(-0.13, 1, 0.02), "chest": Vector3(-0.08, 1, 0.12), "neck": Vector3(0.05, 1, 0.12), "arm": [Vector3(0.42, -0.9, -0.1), Vector3(0.36, -0.82, 0.32)], "fore": [Vector3(-0.62, -0.62, 0.5), Vector3(0.05, 0.28, 1)],
			"thigh": [Vector3(0.12, -1, 0.0), Vector3(-0.1, -1, 0.16)], "shin": [Vector3(0.02, -1, -0.03), Vector3(-0.12, -1, 0.02)]},
	# Sitting on the ground, the arms round the knees.
	"knees1": {"spine": Vector3(0, 1, 0.04), "chest": Vector3(0, 1, 0.32), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.24, -0.6, 0.75), Vector3(0.24, -0.6, 0.75)], "fore": [Vector3(-0.55, 0.0, 0.85), Vector3(-0.55, -0.1, 0.85)],
			"thigh": [Vector3(0.18, 0.66, 0.75), Vector3(0.18, 0.62, 0.78)], "shin": [Vector3(0, -1, 0.28), Vector3(0, -1, 0.36)]},
	"knees2": {"spine": Vector3(0.02, 1, 0.08), "chest": Vector3(0.03, 1, 0.38), "neck": Vector3(0, 1, 0.16), "arm": [Vector3(0.24, -0.6, 0.75), Vector3(0.3, -0.55, 0.7)], "fore": [Vector3(-0.55, 0.0, 0.85), Vector3(0.1, 0.45, 0.9)],
			"thigh": [Vector3(0.18, 0.66, 0.75), Vector3(0.18, 0.62, 0.78)], "shin": [Vector3(0, -1, 0.28), Vector3(0, -1, 0.36)]},
	# Lying quietly on his back; an elbow; sitting up with a hand at the head.
	"lie1": {"spine": Vector3(0, 1, 0.02), "chest": Vector3(0, 1, 0.06), "neck": Vector3(0.12, 1, 0.12), "arm": [Vector3(0.3, -1, -0.02), Vector3(0.36, -0.9, 0.12)], "fore": [Vector3(0.06, -1, 0.04), Vector3(-0.75, -0.35, 0.5)],
			"thigh": [Vector3(0.12, -1, 0.02), Vector3(0.2, -0.92, 0.3)], "shin": [Vector3(0, -1, -0.02), Vector3(0.05, -1, -0.28)]},
	"lie2": {"spine": Vector3(0, 1, 0.03), "chest": Vector3(0, 1, 0.1), "neck": Vector3(-0.2, 1, 0.2), "arm": [Vector3(0.3, -1, -0.02), Vector3(0.36, -0.86, 0.2)], "fore": [Vector3(0.06, -1, 0.04), Vector3(-0.72, -0.3, 0.55)],
			"thigh": [Vector3(0.12, -1, 0.02), Vector3(0.2, -0.88, 0.4)], "shin": [Vector3(0, -1, -0.02), Vector3(0.05, -1, -0.36)]},
	"elbow": {"spine": Vector3(0.1, 1, 0.3), "chest": Vector3(0.14, 1, 0.55), "neck": Vector3(0, 0.9, 0.6), "arm": [Vector3(0.4, -0.75, -0.6), Vector3(0.24, -0.85, 0.3)], "fore": [Vector3(-0.1, -0.9, 0.5), Vector3(-0.85, 0.0, 0.5)],
			"thigh": [Vector3(0.14, -0.76, 0.64), Vector3(0.2, -0.3, 0.95)], "shin": [Vector3(0, -0.78, 0.62), Vector3(0.05, -1, 0.0)]},
	"dizzy": {"spine": Vector3(0.04, 1, 0.02), "chest": Vector3(0.06, 1, 0.34), "neck": Vector3(0.1, 0.9, 0.6), "arm": [Vector3(0.4, -0.95, -0.25), Vector3(0.3, -0.5, 0.75)], "fore": [Vector3(0.1, -1, 0.0), Vector3(-0.42, 1, 0.05)],
			"thigh": [Vector3(0.2, 0.3, 1), Vector3(0.2, 0.6, 0.8)], "shin": [Vector3(0.05, -0.6, 0.85), Vector3(0, -1, 0.3)]},
	# He cannot stand any more: bent, a hand at the belly, the other one reaches out; the knees; limp.
	"reach": {"spine": Vector3(0.08, 1, 0.34), "chest": Vector3(0.12, 1, 0.42), "neck": Vector3(-0.05, 1, 0.2), "arm": [Vector3(0.22, -0.8, 0.35), Vector3(0.3, -0.35, 0.85)], "fore": [Vector3(-0.85, -0.02, 0.5), Vector3(-0.05, 0.1, 1)],
			"thigh": [Vector3(0.14, -0.95, 0.4), Vector3(0.18, -1, 0.0)], "shin": [Vector3(0, -1, -0.35), Vector3(0, -1, -0.4)]},
	"give": {"spine": Vector3(-0.08, 1, 0.16), "chest": Vector3(-0.12, 0.95, 0.4), "neck": Vector3(-0.2, 0.8, 0.7), "arm": [Vector3(0.22, -0.95, 0.12), Vector3(0.3, -0.9, 0.2)], "fore": [Vector3(-0.3, -0.85, 0.3), Vector3(0.0, -0.95, 0.25)],
			"thigh": [Vector3(0.18, -0.75, 0.7), Vector3(0.16, -0.82, 0.55)], "shin": [Vector3(0, -0.8, -0.75), Vector3(0, -0.75, -0.8)]},
	"limp": {"spine": Vector3(0.05, 1, 0.22), "chest": Vector3(0.1, 0.85, 0.62), "neck": Vector3(0.18, 0.45, 0.95), "arm": [Vector3(0.18, -1, 0.1), Vector3(0.2, -1, 0.08)], "fore": [Vector3(0.0, -1, 0.12), Vector3(0.0, -1, 0.1)],
			"thigh": [Vector3(0.18, -1, 0.1), Vector3(0.16, -1, 0.06)], "shin": [Vector3(0, -0.12, -1), Vector3(0, -0.12, -1)]},
	# Under somebody's arms: both hands before him, bent in the knees.
	"catch": {"spine": Vector3(0, 1, 0.32), "chest": Vector3(0, 1, 0.42), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.35, -0.7, 0.65), Vector3(0.35, -0.7, 0.65)], "fore": [Vector3(-0.1, 0.1, 1), Vector3(-0.1, 0.1, 1)],
			"thigh": [Vector3(0.22, -0.72, 0.72), Vector3(0.18, -0.95, -0.05)], "shin": [Vector3(0, -1, -0.35), Vector3(0, -0.7, -0.75)]},
	"over": {"spine": Vector3(0, 0.75, 0.8), "chest": Vector3(0, 0.5, 0.95), "neck": Vector3(0, 0.35, 0.95), "arm": [Vector3(0.35, -0.8, 0.5), Vector3(0.35, -0.8, 0.5)], "fore": [Vector3(-0.1, -0.7, 0.7), Vector3(-0.1, -0.7, 0.7)],
			"thigh": [Vector3(0.24, -0.3, 0.95), Vector3(0.18, -1, 0.05)], "shin": [Vector3(0, -1, -0.2), Vector3(0, -0.2, -1)]},
}
const CLIPS := {
	"slump": [[0.0, "slump1", [0, 0, 0]], [0.9, "slump2", [2, 0, 0]], [1.9, "slump1", [0, 0, 0]]],
	"slumptalk": [[0.0, "slump1", [0, 0, 0]], [0.5, "slump2", [2, 3, 0]], [1.1, "slump1", [-1, -2, 0]], [1.7, "slump2", [1, 0, 0]], [2.2, "slump1", [0, 0, 0]]],
	"handsit": [[0.0, "hand1", [0, 0, 0]], [1.1, "hand2", [2, 0, 1]], [2.3, "hand1", [0, 0, 0]]],
	"tend": [[0.0, "tend1", [0, 0, 0]], [0.8, "tend2", [2, 1, 0]], [1.7, "tend1", [0, 0, 0]]],
	"rest": [[0.0, "rest1", [0, 0, 0]], [1.5, "rest1", [2, 1, 0]], [3.0, "rest1", [0, 0, 0]]],
	"resttalk": [[0.0, "rest1", [0, 0, 0]], [0.5, "rest2", [2, 2, 0]], [1.2, "rest2", [0, -2, 0]], [1.8, "rest1", [1, 0, 0]], [2.4, "rest2", [2, 1, 0]], [3.0, "rest1", [0, 0, 0]]],
	"spent": [[0.0, "spent1", [0, 0, 0]], [0.55, "spent2", [0, 0, 0]], [1.15, "spent1", [0, 0, 0]]],
	"spenttalk": [[0.0, "spent1", [0, 0, 0]], [0.55, "side", [0, 0, 0]], [1.0, "point", [0, -6, 0]], [1.7, "point", [2, -8, 0]], [2.3, "side", [0, 0, 0]], [3.0, "side", [1, 0, 0]]],
	"wall": [[0.0, "wall1", [0, 0, 0]], [1.4, "wall1", [1, 2, 0]], [2.8, "wall1", [0, 0, 0]]],
	"walltalk": [[0.0, "wall1", [0, 0, 0]], [0.5, "wall2", [2, 0, 0]], [1.3, "wall2", [3, 3, 0]], [2.0, "wall1", [0, 0, 0]], [2.8, "wall1", [0, 0, 0]]],
	"wary": [[0.0, "wary1", [0, 0, 0]], [0.8, "wary2", [0, 2, 0]], [1.6, "wary1", [0, 0, 0]]],
	"come": [[0.0, "tell1", [0, 0, 0]], [0.3, "come1", [2, 0, 0]], [0.65, "come2", [0, -14, 0]], [0.95, "come1", [2, -2, 0]], [1.3, "come2", [0, -16, 0]], [1.9, "tell1", [0, 0, 0]], [2.6, "tell1", [0, 0, 0]]],
	"stand": [[0.0, "tell1", [0, 0, 0]], [1.4, "tell1", [1, 2, 0]], [2.8, "tell1", [0, 0, 0]]],
	"tell": [[0.0, "tell1", [0, 0, 0]], [0.45, "tell2", [1, 3, 0]], [1.0, "tell2", [2, 0, 0]], [1.5, "tell3", [1, -3, 0]], [2.2, "tell1", [0, 0, 0]], [2.8, "tell2", [1, 2, 0]], [3.4, "tell1", [0, 0, 0]]],
	"post": [[0.0, "post1", [0, 0, 0]], [1.6, "post1", [1, 1, 0]], [3.2, "post1", [0, 0, 0]]],
	"posttalk": [[0.0, "post1", [0, 0, 0]], [0.5, "post2", [1, 2, 0]], [1.4, "post2", [2, -1, 0]], [2.0, "post1", [0, 0, 0]], [2.7, "post2", [1, 1, 0]], [3.4, "post1", [0, 0, 0]]],
	"knees": [[0.0, "knees1", [0, 0, 0]], [1.5, "knees1", [2, 0, 0]], [3.0, "knees1", [0, 0, 0]]],
	"kneestalk": [[0.0, "knees1", [0, 0, 0]], [0.5, "knees2", [1, 2, 0]], [1.2, "knees2", [2, -2, 0]], [1.8, "knees1", [0, 0, 0]], [2.6, "knees1", [0, 0, 0]]],
	"lie": [[0.0, "lie1", [-90, 0, 0]], [1.4, "lie1", [-89, 0, 0]], [2.8, "lie1", [-90, 0, 0]]],
	"wake": [[0.0, "lie1", [-90, 0, 0]], [0.5, "lie2", [-89, 0, 0]], [1.0, "lie1", [-90, 0, 0]], [1.7, "elbow", [-58, 0, 5]], [2.2, "elbow", [-52, 0, 4]], [2.9, "dizzy", [-8, 0, 3]], [3.6, "dizzy", [2, 0, 0]], [4.4, "knees1", [0, 0, 0]]],
	"riseup": [[0.0, "slump1", [0, 0, 0]], [0.5, "slump2", [8, 0, 0]], [1.0, "jl_soreknee", [6, 0, 0]], [1.35, "jl_soreknee", [9, 0, 2]], [1.8, "jl_bent1", [4, 0, -3]], [2.2, "reach", [2, 0, 2]]],
	"sway": [[0.0, "reach", [0, 0, 0]], [0.4, "reach", [3, 4, 3]], [0.8, "jl_bent1", [0, -3, -3]], [1.2, "reach", [2, 0, 2]]],
	"buckle": [[0.0, "reach", [0, 0, 0]], [0.25, "give", [4, 6, 4]], [0.55, "give", [8, 10, 3]], [0.8, "limp", [0, 6, 2]], [1.0, "limp", [6, 6, 3]], [1.6, "limp", [4, 6, 3]]],
	"catch": [[0.0, "tell1", [0, 0, 0]], [0.25, "catch", [0, 0, 0]], [0.6, "tend1", [4, 0, 0]], [1.2, "tend2", [6, 0, 0]]],
	"over": [[0.0, "over", [0, 0, 0]], [0.6, "over", [3, 1, 0]], [1.2, "over", [0, 0, 0]]],
}
const ONCE := ["wake", "riseup", "buckle", "catch", "come", "spenttalk"]

static var _lib: AnimationLibrary

var rig: D4Rig
var look := Callable()     # -> Vector3: where he looks (nothing: as the pose has it)
var breath := 0.0          # 0 calm .. 1 out of breath
var _w := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _t := 0.0


static func on() -> bool:
	return Config.has_value("d27_acting", "enabled") and bool(Config.value("d27_acting", "enabled"))


static func k(key: String) -> float:
	return float(Config.value("d27_acting", key))


static func give(r: D4Rig) -> void:
	D23Poses.give(r)
	if _lib == null:
		_lib = AnimationLibrary.new()
		for q: String in POSES:
			D19Moves.extra["ac_" + q] = POSES[q]
		for q: String in CLIPS:
			var keys := (CLIPS[q] as Array).map(func(e: Array) -> Array: return [e[0], "ac_" + str(e[1]) if POSES.has(e[1]) else e[1], e[2]])
			_lib.add_animation(q, D19Moves._clip(r, keys, not q in ONCE))
	if not r.anim.has_animation_library("ac"):
		r.anim.add_animation_library("ac", _lib)


static func of(r: D4Rig) -> D27Acting:
	var a := r.skeleton.get_node_or_null("Acting") as D27Acting
	if a == null:
		give(r)
		a = D27Acting.new()
		a.name = "Acting"
		a.rig = r
		a._t = randf() * 5.0
		r.skeleton.add_child(a)
		r.skeleton.move_child(a, 0)   # before hands and clothes
	return a


func _process_modification_with_delta(delta: float) -> void:
	if rig == null or rig.ragdoll and rig.ragdoll.state != "":
		return
	var sk := get_skeleton()
	_t += delta * lerpf(k("breath_slow"), k("breath_fast"), breath)
	var b := sin(_t * TAU) * lerpf(k("breath_small"), k("breath_deep"), breath)
	for e: Array in [["Spine1", -0.5], ["Spine2", -0.8], ["Neck", 0.9]]:
		_turn(sk, e[0], Vector3.RIGHT, b * float(e[1]))
	for side: String in ["Left", "Right"]:
		_turn(sk, side + "Shoulder", Vector3.BACK, absf(b) * (0.5 if side == "Left" else -0.5))
	var want := 0.0
	var yaw := _yaw
	var pitch := _pitch
	if look.is_valid():
		var at := sk.to_local(look.call() as Vector3)
		var head := sk.find_bone(D20Contact.B + "Head")
		var from := sk.get_bone_global_pose(head).origin + Vector3(0, 0.08, 0)
		var chest := sk.get_bone_global_pose(sk.find_bone(D20Contact.B + "Spine2")).basis.orthonormalized()
		var d := (chest.inverse() * (at - from)).normalized()
		if at.distance_to(from) > 0.15:
			yaw = atan2(d.x, d.z)
			pitch = -asin(clampf(d.y, -1.0, 1.0))
			want = 1.0 if absf(yaw) < deg_to_rad(125.0) else 0.0
			yaw = clampf(yaw, -deg_to_rad(k("yaw")), deg_to_rad(k("yaw")))
			pitch = clampf(pitch, -deg_to_rad(k("pitch")), deg_to_rad(k("pitch")))
	_w = move_toward(_w, want, delta * 2.5)
	var f := 1.0 - exp(-delta * k("quick"))
	_yaw = lerpf(_yaw, yaw, f)
	_pitch = lerpf(_pitch, pitch, f)
	if _w <= 0.0:
		return
	# The face goes there: half in the neck, half in the head, whatever the pose does with them.
	var c := sk.get_bone_global_pose(sk.find_bone(D20Contact.B + "Spine2")).basis.orthonormalized()
	var goal := c * Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch)
	for e: Array in [["Neck", 0.45], ["Head", 0.9]]:
		var i := sk.find_bone(D20Contact.B + str(e[0]))
		var now := sk.get_bone_global_pose(i).basis.get_rotation_quaternion()
		var rest := sk.get_bone_global_rest(i).basis.get_rotation_quaternion()
		var to := now.slerp(goal.get_rotation_quaternion() * rest, float(e[1]) * smoothstep(0.0, 1.0, _w))
		var up := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.get_rotation_quaternion()
		sk.set_bone_pose_rotation(i, (up.inverse() * to).normalized())


func _turn(sk: Skeleton3D, bone: String, axis: Vector3, by: float) -> void:
	var i := sk.find_bone(D20Contact.B + bone)
	var up := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.get_rotation_quaternion()
	var body := sk.get_bone_global_pose(sk.find_bone(D20Contact.B + "Hips")).basis.get_rotation_quaternion() * sk.get_bone_global_rest(sk.find_bone(D20Contact.B + "Hips")).basis.get_rotation_quaternion().inverse()
	var q := up.inverse() * Quaternion(body * axis, by) * up
	sk.set_bone_pose_rotation(i, (q * sk.get_bone_pose_rotation(i)).normalized())
