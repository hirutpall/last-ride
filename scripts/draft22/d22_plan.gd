class_name D22Plan
extends RefCounted
## Draft 22: the plan of the palace on St. Mary's Island (docs/draft22/palace_map.png), in metres.
## x to the right, z down on the map (towards the gate). One storey is STORY high: level 0 = the
## ground, level 1 = first floors, roofs of one-storey houses, corridor roofs and the outer wall,
## level 2 = the high roofs.

const STORY := 4.4
const AREA := Rect2(-82, -62, 164, 124)
## name, x, z, width, depth, floors, kind, stairs inside, colour of the outer walls
const HOUSES := [
	["OLD PRISON", -78, -58, 36, 18, 2, "rooms", true, Color(0.42, 0.4, 0.36), 4.4],
	["LIBRARY", -38, -58, 36, 18, 2, "hall", true, Color(0.55, 0.46, 0.3), 0.0],
	["BOSS'S HOUSE", 2, -58, 38, 22, 2, "rooms", true, Color(0.56, 0.36, 0.26), 8.0],
	["BOAT HOUSE", 44, -58, 34, 26, 1, "hall", false, Color(0.3, 0.42, 0.44), 0.0],
	["WEST HOUSE", -78, -36, 32, 36, 2, "rooms", true, Color(0.58, 0.5, 0.34), 7.0],
	["INTERROGATION", -24, -20, 48, 36, 1, "hall", false, Color(0.33, 0.29, 0.27), 0.0],
	["EAST HOUSE", 46, -28, 32, 38, 2, "rooms", true, Color(0.5, 0.44, 0.34), 8.0],
	["KITCHENS", -78, 4, 28, 28, 1, "rooms", true, Color(0.5, 0.42, 0.34), 8.0],
	["STABLES", 46, 14, 32, 20, 1, "hall", false, Color(0.46, 0.36, 0.24), 0.0],
	["BARRACKS", -78, 36, 34, 22, 1, "rooms", true, Color(0.4, 0.42, 0.34), 7.5],
	["GATEHOUSE", -12, 44, 24, 14, 2, "gate", true, Color(0.6, 0.46, 0.3), 0.0],
	["MUSIC HALL", 44, 38, 34, 20, 2, "hall", true, Color(0.46, 0.36, 0.42), 0.0],
]
## Doors: house, side, where along that side (x or z), level, width
const DOORS := [
	[0, "E", -49, 0, 1.8], [0, "S", -62, 0, 1.8], [0, "W", -49, 0, 1.8],
	[1, "W", -49, 0, 1.8], [1, "E", -49, 0, 1.8], [1, "S", -10, 0, 2.4], [1, "S", -10, 1, 1.8],
	[2, "W", -47, 0, 1.8], [2, "E", -47, 0, 1.8], [2, "S", 16, 0, 2.4], [2, "E", -47, 1, 1.8],
	[3, "W", -45, 0, 3.0], [3, "S", 62, 0, 2.4],
	[4, "N", -62, 0, 1.8], [4, "S", -62, 0, 1.8], [4, "S", -62, 1, 1.8], [4, "E", -2, 0, 1.8], [4, "E", -2, 1, 1.8], [4, "E", -20, 0, 1.8],
	[5, "W", -2, 0, 2.4], [5, "E", -2, 0, 2.4], [5, "N", -10, 0, 2.4], [5, "S", 0, 0, 3.4], [5, "S", -13, 0, 1.8], [5, "S", 13, 0, 1.8],
	[6, "N", 62, 0, 1.8], [6, "N", 62, 1, 1.8], [6, "S", 62, 0, 1.8], [6, "S", 62, 1, 1.8], [6, "W", -2, 0, 1.8], [6, "W", -2, 1, 1.8],
	[7, "W", 18, 0, 1.8], [7, "E", 18, 0, 1.8], [7, "S", -64, 0, 1.8],
	[8, "N", 62, 0, 1.8], [8, "S", 62, 0, 1.8], [8, "W", 24, 0, 3.4],
	[9, "W", 47, 0, 1.8], [9, "E", 47, 0, 1.8], [9, "S", -61, 0, 1.8],
	[11, "N", 62, 0, 1.8], [11, "N", 62, 1, 1.8], [11, "W", 48, 0, 2.4],
]
## Jumps from roof to roof: house, its side, house, its side, where
const JUMPS := [[0, "E", 1, "W", -50], [1, "E", 2, "W", -48], [2, "E", 3, "W", -47], [0, "S", 4, "N", -62], [3, "S", 6, "N", 62], [4, "S", 7, "N", -62], [6, "S", 8, "N", 62], [7, "S", 9, "N", -62], [8, "S", 11, "N", 62]]
## A balcony before a door of level 1, with a ladder to the roof beside it: house, side, where
const BALCONIES := [[2, "E", -47], [4, "S", -62], [6, "N", 62], [6, "S", 62], [11, "N", 62]]
## Ladders and drain pipes from the ground to the roof: house, side, where, "ladder" or "pipe"
const LADDERS := [[0, "S", -47, "ladder"], [0, "E", -56, "pipe"], [1, "S", -31, "ladder"], [1, "W", -42.5, "pipe"], [2, "S", 35, "ladder"], [2, "S", 6, "pipe"], [3, "S", 49, "ladder"], [3, "W", -36, "pipe"], [4, "E", -31, "ladder"], [4, "E", -11, "pipe"],
	[6, "W", 5.5, "ladder"], [6, "W", -14, "pipe"], [7, "E", 28, "ladder"], [7, "E", 8.5, "pipe"], [8, "W", 30.5, "ladder"], [8, "E", 24, "pipe"], [9, "E", 40, "ladder"], [9, "N", -48, "pipe"], [10, "N", 4, "ladder"], [10, "N", 9, "pipe"], [11, "W", 42.5, "ladder"], [11, "W", 55, "pipe"]]
## Roofed corridors between the houses: x, z, width, depth, along
const CORRIDORS := [[-46, -5, 22, 6, "x"], [24, -5, 22, 6, "x"], [-14, -40, 8, 20, "z"]]
## The outer wall: its walk is so wide; ladders on its inner side: side, where
const WALL_WIDE := 1.7
const WALL_LADDERS := [["N", 0], ["W", 2], ["E", 12], ["S", -38], ["S", 38]]
const POOL := Rect2(-42, -34, 13, 22)
const BANYAN := Vector2(34, -20)
const WELL := Vector2(-38, 8)
const GATE := Vector3(0, 0, 57.0)
const START := Vector3(-66, 0, -49)
## What he looks for, one after the other: name, place, level, kind, whose. Levels over 2: the mark
## only, no golden line. The two keys only with [d22_story] keys = true.
const GOALS := [
	["PISTOL", Vector3(-24, 0, -42.5), 1, "pistol", ""],
	["ARJUN'S KEY", Vector3(-54, 0, -26), 0, "key", "ARJUN"],
	["ARJUN", Vector3(-68, 0, -8), 1, "friend", "ARJUN"],
	["KIRAN'S KEY", Vector3(-56, 0, 26), 0, "key", "KIRAN"],
	["KIRAN", Vector3(-70, 0, 26), 0, "friend", "KIRAN"],
	["TOWER", Vector3(-31.6, 0, 50.2), 0, "tower", ""],
	["SNIPER", Vector3(-28, 0, 42), 24, "sniper", ""],
	["ROOF DOOR", Vector3(12.7, 0, -2), 3, "door", ""],
]


static func rect(i: int) -> Rect2:
	var h: Array = HOUSES[i]
	return Rect2(h[1], h[2], h[3], h[4])


static func top(i: int) -> float:
	return (3.0 if i == 5 else float(HOUSES[i][5])) * STORY  # (5: D22Fort, only its ground floor is a storey as the others)


## A point on a side of house `i` and the way out of it.
static func on_side(i: int, side: String, where: float) -> Array:
	return edge(rect(i), side, where)


static func edge(r: Rect2, side: String, where: float) -> Array:
	match side:
		"N":
			return [Vector3(where, 0, r.position.y), Vector3(0, 0, -1)]
		"S":
			return [Vector3(where, 0, r.end.y), Vector3(0, 0, 1)]
		"W":
			return [Vector3(r.position.x, 0, where), Vector3(-1, 0, 0)]
	return [Vector3(r.end.x, 0, where), Vector3(1, 0, 0)]
