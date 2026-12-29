class_name D36Plan
extends RefCounted
## Draft 36: where everything in the port is (metres). x to the right, z towards the city (+) and the sea (-). Player 1 starts on
## the high-rises at z = 150 and looks along -z: street, outer yard with watchtowers, the huge gate, the main port, the quay, the ship.
## D36Port builds it; the later parts of the finale ask here for their places.

const AREA := Rect2(-126, -92, 252, 276)      # what the ways know
const QUAY := -84.0                            # here the water begins
const SIDE := 120.0                            # the walls at the sides
const STREET := Vector2(118, 134)              # z from, to
const FRONT := 115.0                           # the wall of the outer yard
const GATE_Z := 60.0
const GATE_HALF := 9.0
const GATE_HIGH := 10.0
const DOOR_X := Vector2(15.0, 16.8)            # the small door beside the gate

const TOP := 38.0                              # roofs of the high-rises
const HIGHRISES := [Rect2(-36, 140, 24, 22), Rect2(-6, 138, 24, 24), Rect2(24, 140, 22, 22)]
const START := Vector3(6, TOP, 139.3)

const WIRE_FROM := Vector3(16, TOP, 140.0)     # the wire down to the first roof of the yard: here he stands ...
const WIRE_TO := Vector3(22, 8.8, 94)          # ... and there he comes down
const INSIDE := Vector3(11, 0, 47)             # behind the small door

const TOWERS := [Vector2(-82, 72), Vector2(-30, 72), Vector2(30, 72), Vector2(82, 72)]
const TOWER_HIGH := 14.0

## [rect, height]: the rooftops the rebels clear, one after the other.
const YARD := [[Rect2(-100, 88, 22, 16), 8.8], [Rect2(-64, 92, 20, 14), 8.8], [Rect2(-30, 86, 18, 14), 13.2], [Rect2(10, 88, 20, 16), 8.8], [Rect2(46, 86, 20, 14), 13.2], [Rect2(78, 90, 22, 16), 8.8]]
## [rect, height, which side its doors are on]: guards come out of them.
const HOUSES := [[Rect2(-40, 12, 26, 34), 8.8, "east"], [Rect2(14, 12, 26, 34), 8.8, "west"], [Rect2(-112, -44, 30, 28), 13.2, "east"], [Rect2(-70, -44, 24, 22), 8.8, "east"]]
const HANGAR := Rect2(42, -54, 44, 40)
const HANGAR_HIGH := 13.0
const TABLE := Vector3(76, 0, -34)             # the golden keys
const APRON := Vector3(0, 0, -38)              # the middle of the open place before the ship
const CRANES := [-88.0, -44.0, 62.0, 100.0]
const SHIP := Rect2(-118, -122, 236, 30)
const ENTRANCE := Vector3(0, 4.0, -91.2)       # the locked door of the ship

## More doors, at the sides one does not see from the way to the hangar: [place, way out].
const BACK_DOORS := [[Vector3(40, 0, 18), Vector3.RIGHT], [Vector3(40, 0, 38), Vector3.RIGHT], [Vector3(-40, 0, 18), Vector3.LEFT], [Vector3(-40, 0, 38), Vector3.LEFT], [Vector3(27, 0, 12), Vector3.FORWARD], [Vector3(-27, 0, 12), Vector3.FORWARD], [Vector3(-58, 0, -22), Vector3.BACK], [Vector3(-58, 0, -44), Vector3.FORWARD]]


## All doors guards come out of: [place on the ground, the way out of the house].
static func doors() -> Array:
	var out: Array = []
	for h: Array in HOUSES:
		var r: Rect2 = h[0]
		var east: bool = h[2] == "east"
		var n := maxi(2, int(r.size.y / 11.0))
		for k in n:
			out.append([Vector3(r.end.x if east else r.position.x, 0, r.position.y + r.size.y * (k + 0.5) / n), Vector3.RIGHT if east else Vector3.LEFT])
	return out


## [name, place, where he looks (yaw)]: the button NEXT PLACE of the test.
static func places() -> Array:
	return [["HIGH-RISE ROOFS", START, 0.0], ["OUTER YARD", Vector3(0, 0, 110), 0.0], ["BEFORE THE HUGE GATE", Vector3(4, 0, 74), 0.0], ["MAIN PORT", Vector3(2, 0, 52), 0.0],
		["HANGAR", Vector3(48, 0, -34), -PI / 2], ["OPEN PLACE BEFORE THE SHIP", APRON + Vector3(0, 0, 20), 0.0], ["CRUISE ENTRANCE", Vector3(0, 0, -76), 0.0]]
