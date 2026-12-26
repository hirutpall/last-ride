class_name D28Props
extends RefCounted
## Draft 28: what stands on the footpaths is solid: parked bikes, poles, street lamps, tree trunks ([d28_solid] props).
## RoadBuilder tells every thing with stand(); flush() makes one body with simple boxes and cylinders. On the main road only
## within `props_near` metres of a stop (Player 1 walks nowhere else), in the fight yard all of them. Layer: D28Solid.PROPS.

const BIKE := Vector3(0.62, 1.05, 1.6)
const BIKE_AT := Vector3(0, 0, 0.25)   # (its middle: the model's own middle is nearer to the front wheel)

var _all: Array = []     # [Transform3D on the ground, size (round: x = width, z = 0)]


func stand(at: Transform3D, size: Vector3) -> void:
	_all.append([at, size])


func flush(road: Node3D, stops: Array, whole: bool) -> void:
	if not D28Solid.on("props"):
		_all.clear()
		return
	var near := D28Solid.f("props_near")
	var body: StaticBody3D = road.get_node_or_null("StreetProps")
	if body == null:
		body = StaticBody3D.new()
		body.name = "StreetProps"
		body.collision_layer = D28Solid.PROPS
		body.collision_mask = 0
		road.add_child(body)
	var shapes := {}
	for e: Array in _all:
		var at: Transform3D = e[0]
		var size: Vector3 = e[1]
		if not whole and not stops.any(func(d: float) -> bool: return absf(at.origin.z - Track.point(d).z) < near):
			continue
		if not shapes.has(size):
			if size.z > 0.0:
				shapes[size] = BoxShape3D.new()
				shapes[size].size = size
			else:
				shapes[size] = CylinderShape3D.new()
				shapes[size].radius = size.x / 2.0
				shapes[size].height = size.y
		var c := CollisionShape3D.new()
		c.shape = shapes[size]
		c.transform = at.orthonormalized() * Transform3D(Basis(), Vector3.UP * size.y / 2.0)
		body.add_child(c)
	_all.clear()
