class_name D4Navigation
extends Node3D
## Milestone 10 (GDD "Parking rule"): the parked autos are obstacles that
## drivers walk around, using Godot's built-in navigation.
##  - bake(): a flat walkable square around the fight, with each parked
##    auto's footprint cut out (widened by a driver's radius), baked into a
##    navigation mesh at run time, so it works on any flat fight ground.
##  - steer(): the way to walk from one point towards another: straight on
##    when nothing is in the way, round an auto when one is.
##  - clear_spot(): for the unstuck nudge (GDD "Getting unstuck").
## Numbers: [d4_navigation] in the data file.

## True once a mesh is baked and the navigation map has taken it in.
var ready_to_use := false
var region: NavigationRegion3D
var _map: RID


func _ready() -> void:
	region = NavigationRegion3D.new()
	add_child(region)


## Bakes the walkable area: a square `size` metres wide around `centre`
## (flat, y = 0), minus each of `obstacles` (Node3D with a "footprint"
## Vector2 of width x length in metres, or the auto's default size).
func bake(centre: Vector3, obstacles: Array) -> void:
	var c := func(k: String) -> float: return float(Config.value("d4_navigation", k))
	var mesh := NavigationMesh.new()
	mesh.cell_size = c.call("cell_size")
	mesh.cell_height = c.call("cell_size")
	mesh.agent_radius = c.call("agent_radius")
	mesh.agent_height = c.call("agent_height")
	mesh.agent_max_climb = 0.25
	var source := NavigationMeshSourceGeometryData3D.new()
	var h: float = c.call("area_size") / 2.0
	var y := 0.0
	var a := Vector3(centre.x - h, y, centre.z - h)
	var b := Vector3(centre.x + h, y, centre.z - h)
	var d := Vector3(centre.x + h, y, centre.z + h)
	var e := Vector3(centre.x - h, y, centre.z + h)
	# Two triangles, wound so they face up (the other way bakes nothing).
	source.add_faces(PackedVector3Array([a, b, d, a, d, e]), Transform3D.IDENTITY)
	var footprint: Vector2 = Config.value("d4_navigation", "auto_footprint")
	for o: Node3D in obstacles:
		if not is_instance_valid(o):
			continue
		var t := o.global_transform
		var hw := footprint.x / 2.0
		var hl := footprint.y / 2.0
		var corners := PackedVector3Array()
		for k: Vector2 in [Vector2(-hw, -hl), Vector2(hw, -hl), Vector2(hw, hl), Vector2(-hw, hl)]:
			var p := t * Vector3(k.x, 0.0, k.y)
			corners.append(Vector3(p.x, 0.0, p.z))
		# Not carved: widened by the agent radius, so drivers keep clear.
		source.add_projected_obstruction(corners, -0.5, 3.0, false)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	region.navigation_mesh = mesh
	_map = get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(_map, mesh.cell_size)
	NavigationServer3D.map_set_cell_height(_map, mesh.cell_height)
	ready_to_use = false
	# The map takes the new mesh in on its next update (unless the scene is
	# left meanwhile).
	var tree := get_tree()
	for i in 2:
		await tree.physics_frame
		if not is_inside_tree():
			return
	ready_to_use = true


## The flat direction to walk from `from` towards `goal`: the first bend of
## the shortest path round the autos. Vector3.ZERO if there is no mesh yet
## (then walk straight).
func steer(from: Vector3, goal: Vector3) -> Vector3:
	if not ready_to_use:
		return Vector3.ZERO
	var path := NavigationServer3D.map_get_path(_map, from, goal, true)
	for p: Vector3 in path:
		var to := p - from
		to.y = 0.0
		if to.length() > 0.15:
			return to.normalized()
	return Vector3.ZERO


## The unstuck nudge: a clear spot `step` metres along the path from `from`
## towards `goal` (or the nearest clear spot if there is no path).
func clear_spot(from: Vector3, goal: Vector3, step: float) -> Vector3:
	if not ready_to_use:
		return from
	var path := NavigationServer3D.map_get_path(_map, from, goal, true)
	var left := step
	var at := NavigationServer3D.map_get_closest_point(_map, from)
	for i in range(1, path.size()):
		var seg := path[i] - at
		seg.y = 0.0
		if seg.length() >= left:
			at += seg.normalized() * left
			break
		left -= seg.length()
		at = path[i]
	return Vector3(at.x, 0.0, at.z)
