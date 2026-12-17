extends Node3D
## Builds the Draft 2 road blockout out of grey placeholder boxes.
##
## Everything is created from the numbers in data/draft3.cfg when the scene
## starts, so moving a shop or stop zone in the data file moves it here too.
## Solid objects (road, ground, buildings, barriers) get collision so the
## characters can walk on / bump into them.
##
## Draft 2: a paved shoulder runs along the whole left side, and a clear
## strip beside it has no trees or barriers, so a fight can happen anywhere.

const GROUND_COLOR := Color(0.42, 0.45, 0.38)
const ROAD_COLOR := Color(0.30, 0.30, 0.32)
const LANE_LINE_COLOR := Color(0.9, 0.9, 0.9)
const SHOULDER_COLOR := Color(0.55, 0.55, 0.55)
const PARKING_COLOR := Color(0.85, 0.85, 0.85)
const FOOTPATH_COLOR := Color(0.65, 0.62, 0.55)
const STOP_ZONE_COLOR := Color(1.0, 0.85, 0.1, 0.35)
const SHOP_COLOR := Color(0.70, 0.70, 0.72)
const COUNTER_COLOR := Color(0.50, 0.40, 0.30)
const TALK_COLOR := Color(0.75, 0.45, 1.0)
const TALK_STRIPE_COLOR := Color(0.75, 0.45, 1.0, 0.5)
const BARRIER_COLOR := Color(0.85, 0.15, 0.15)
const CONCRETE_COLOR := Color(0.75, 0.75, 0.75)
const START_COLOR := Color(0.2, 0.8, 0.3)
const POST_COLOR := Color(0.95, 0.95, 0.95)
const TRUNK_COLOR := Color(0.40, 0.30, 0.20)
const LEAF_COLOR := Color(0.25, 0.50, 0.25)

var road_length: float
var road_width: float
var shoulder_width: float
var clear_strip_width: float

var _materials := {}


func _ready() -> void:
	road_length = Config.value("road", "length")
	road_width = Config.value("road", "width")
	shoulder_width = Config.value("road", "shoulder_width")
	clear_strip_width = Config.value("road", "clear_strip_width")

	_build_ground_and_road()
	_build_start()
	_build_stop_zones()
	_build_shops()
	_build_conversation_points()
	_build_end_barrier()
	_build_distance_posts()
	_build_scenery()


## Sideways distance (left of centre) where the auto parks on a shoulder.
## Later milestones use this to know where the auto pulls in.
func parking_side() -> float:
	return road_width / 2.0 + shoulder_width / 2.0


# --- Pieces of the road ------------------------------------------------------

func _build_ground_and_road() -> void:
	var margin := 60.0
	_add_box("Ground", Vector3(160.0, 0.2, road_length + margin * 2.0),
			Track.point(road_length / 2.0, 0.0, -0.12), GROUND_COLOR, true)
	_add_box("Road", Vector3(road_width, 0.1, road_length + 20.0),
			Track.point(road_length / 2.0, 0.0, -0.05), ROAD_COLOR, true)
	# Paved shoulder along the whole left side (the auto can stop anywhere).
	_add_box("Shoulder", Vector3(shoulder_width, 0.1, road_length + 20.0),
			Track.point(road_length / 2.0, parking_side(), -0.04), SHOULDER_COLOR, true)

	# Dashed centre line, grouped under one node to keep the scene tidy.
	var dashes := Node3D.new()
	dashes.name = "CentreLine"
	add_child(dashes)
	var d := 0.0
	while d < road_length:
		_add_box("Dash", Vector3(0.15, 0.02, 3.0), Track.point(d + 1.5, 0.0, 0.01),
				LANE_LINE_COLOR, false, dashes)
		d += 8.0


func _build_start() -> void:
	_add_box("StartLine", Vector3(road_width, 0.03, 0.5), Track.point(0.0, 0.0, 0.015),
			START_COLOR, false)
	_add_label("START\n0 m", Track.point(0.0, 0.0, 4.0), START_COLOR)


func _build_stop_zones() -> void:
	var starts: Array = Config.value("road", "stop_zone_starts")
	var ends: Array = Config.value("road", "stop_zone_ends")
	for i in starts.size():
		var a: float = starts[i]
		var b: float = ends[i]
		_add_box("StopZone%d" % (i + 1), Vector3(road_width, 0.02, b - a),
				Track.point((a + b) / 2.0, 0.0, 0.02), STOP_ZONE_COLOR, false)
		_add_label("STOP ZONE %d\n%d - %d m" % [i + 1, int(a), int(b)],
				Track.point(a, 0.0, 4.0), Color(1.0, 0.85, 0.1))


func _build_shops() -> void:
	var shops: Array = Config.value("road", "shop_positions")
	var walk: float = Config.value("road", "shop_walk_distance")
	var park := parking_side()
	var counter_side := park + walk  # front edge of the counter

	for i in shops.size():
		var d: float = shops[i]
		var tag := "Shop%d" % (i + 1)
		# White box where the auto parks.
		_add_box(tag + "Parking", Vector3(2.0, 0.02, 3.5), Track.point(d, park, 0.02),
				PARKING_COLOR, false)
		# Footpath from the parked auto to the counter (the fixed walk).
		var path_start := park + 1.0
		var path_len := counter_side - path_start
		_add_box(tag + "Footpath", Vector3(path_len, 0.04, 1.5),
				Track.point(d, path_start + path_len / 2.0, 0.0), FOOTPATH_COLOR, true)
		# Counter and the shop building behind it.
		_add_box(tag + "Counter", Vector3(1.0, 1.1, 3.0),
				Track.point(d, counter_side + 0.5, 0.55), COUNTER_COLOR, true)
		_add_box(tag + "Building", Vector3(6.0, 4.0, 8.0),
				Track.point(d, counter_side + 1.0 + 3.0, 2.0), SHOP_COLOR, true)
		_add_label("SHOP %d\n%d m" % [i + 1, int(d)],
				Track.point(d, counter_side + 4.0, 6.0), Color.WHITE)


## Where the five conversations start: 100 m, then 120 m past shops 1-4.
## Markers only: a purple stripe across the road and a label.
static func conversation_points() -> Array[float]:
	var points: Array[float] = [float(Config.value("conversations", "first_at"))]
	var after: float = Config.value("conversations", "after_shop")
	var shops: Array = Config.value("road", "shop_positions")
	for i in shops.size() - 1:  # shops 1-4 (shop 5 is normally never visited)
		points.append(float(shops[i]) + after)
	return points


func _build_conversation_points() -> void:
	var points := conversation_points()
	for i in points.size():
		var d: float = points[i]
		_add_box("Talk%d" % (i + 1), Vector3(road_width, 0.02, 1.5),
				Track.point(d, 0.0, 0.025), TALK_STRIPE_COLOR, false)
		_add_label("TALK %d\n%d m" % [i + 1, int(d)],
				Track.point(d, -road_width / 2.0, 3.0), TALK_COLOR)


func _build_end_barrier() -> void:
	var span := road_width + shoulder_width
	_add_box("EndBarrier", Vector3(span, 1.2, 0.6),
			Track.point(road_length, shoulder_width / 2.0, 0.6), BARRIER_COLOR, true)
	_add_label("END OF ROAD\n%d m" % int(road_length),
			Track.point(road_length, 0.0, 4.0), BARRIER_COLOR)


## A white post with its distance every 50 m on the right-hand side,
## so positions can be checked by eye. Markers only (no collision).
func _build_distance_posts() -> void:
	var side := -(road_width / 2.0 + 1.5)
	var d := 50.0
	while d < road_length:
		_add_box("Post%d" % int(d), Vector3(0.2, 1.0, 0.2), Track.point(d, side, 0.5),
				POST_COLOR, false)
		_add_label("%d m" % int(d), Track.point(d, side, 1.8), POST_COLOR, 0.012)
		d += 50.0


## A few trees and concrete barriers, all set back beyond the clear strip on
## both sides of the road. Not interactive.
func _build_scenery() -> void:
	var edge := road_width / 2.0 + clear_strip_width  # metres from the centre
	var d := 25.0
	var row := 0
	while d < road_length:
		var back := 4.0 if row % 2 == 0 else 8.0
		_add_tree(d, edge + back)          # left side, behind the clear strip
		_add_tree(d + 22.0, -(edge + back))  # right side
		d += 45.0
		row += 1
	d = 90.0
	while d < road_length:
		_add_box("RoadsideBarrier", Vector3(0.6, 0.8, 3.0),
				Track.point(d, -(edge + 1.0), 0.4), CONCRETE_COLOR, true)
		d += 200.0


# --- Small helpers -----------------------------------------------------------


func _add_tree(distance: float, side: float) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.25
	trunk_mesh.bottom_radius = 0.3
	trunk_mesh.height = 3.0
	trunk.mesh = trunk_mesh
	trunk.material_override = _material(TRUNK_COLOR)
	trunk.position = Track.point(distance, side, 1.5)
	add_child(trunk)

	var leaves := MeshInstance3D.new()
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 1.8
	leaf_mesh.height = 3.6
	leaves.mesh = leaf_mesh
	leaves.material_override = _material(LEAF_COLOR)
	leaves.position = Track.point(distance, side, 4.2)
	add_child(leaves)


## Adds a box. If `solid` is true it also gets a collision shape.
func _add_box(node_name: String, size: Vector3, pos: Vector3, color: Color,
		solid: bool, parent: Node = null) -> Node3D:
	if parent == null:
		parent = self

	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = _material(color)
	if size.y < 0.15:
		# Flat things (paint, road) don't need to cast shadows.
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if not solid:
		mesh_instance.name = node_name
		mesh_instance.position = pos
		parent.add_child(mesh_instance)
		return mesh_instance

	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)
	body.add_child(mesh_instance)
	parent.add_child(body)
	return body


func _add_label(text: String, pos: Vector3, color: Color, pixel_size: float = 0.02) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = pos
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 64
	label.pixel_size = pixel_size
	label.modulate = color
	label.outline_size = 16
	label.outline_modulate = Color.BLACK
	add_child(label)


## Reuses one material per colour (cheaper on phones).
func _material(color: Color) -> StandardMaterial3D:
	if _materials.has(color):
		return _materials[color]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_materials[color] = mat
	return mat
