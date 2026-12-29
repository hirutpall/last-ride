extends Node3D
## Builds the Draft 2 road blockout out of grey placeholder boxes.
##
## Everything is created from the numbers in data/draft4.cfg when the scene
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
## Draft 10 Y1: true when this builder makes the hidden fight yard instead of the main road.
var yard_mode := false
var _shops: Array = []  # shop distances (the yard has its own)
var _lanes: Array = []  # lane distances on the main road (empty with [env_yard] off)
var _rs_from := -10.0  # where the roadside starts and how far past the end it runs
var _rs_past_end := 10.0

var _materials := {}
var street_things: Array[Vector2] = []  # Draft 19 M8: (distance, side) of what stands on the footpaths (D19Street)


func _ready() -> void:
	road_length = Config.value("road", "length")
	road_width = Config.value("road", "width")
	shoulder_width = Config.value("road", "shoulder_width")
	clear_strip_width = Config.value("road", "clear_strip_width")
	_shops = Config.value("road", "shop_positions")
	if yard_mode:  # Draft 10 Y1: this builder is the hidden fight yard
		_build_yard()
		return
	if _yard_on():
		_lanes = Config.value("env_yard", "lane_at")
	if _end_bend_on():
		_rs_past_end = 0.0  # Draft 11: the straight road's roadside ends at the bend

	_build_ground_and_road()
	_build_start()
	_build_stop_zones()
	_build_shops()
	_build_conversation_points()
	if not _end_bend_on():  # Draft 11: the road bends left there instead
		_build_end_barrier()
	_build_distance_posts()
	_hide_markers()  # Draft 14
	_build_scenery()
	if _roadside_on():
		_build_env_roadside()  # Draft 9 M2
	if _yard_on():
		_build_env_lanes()  # Draft 10 Y1
	if _end_bend_on():
		_build_end_bend()  # Draft 11
	if bool(Config.value("env_props", "enabled")):
		_build_env_props()  # Draft 9 M4
	if _frontage_on():
		_build_env_frontage()  # Draft 11 F1
	if _big_on():
		_build_big_sites()  # Draft 11 F2
	if D27Hotel.on():
		add_child(D27Hotel.build())  # Draft 27: the opening's realistic hotel
	if _skyline_on():
		_build_skyline()  # Draft 11 F2
	_kit.flush(self)  # Draft 27: what the big sites added
	_trees.flush(self)
	_solid.flush(self, Config.value("road", "shop_positions"), yard_mode)
	if bool(Config.value("env_traffic", "enabled")):
		_build_env_traffic()  # Draft 9 M4
	if not yard_mode and Config.has_value("env_main_traffic", "enabled") and bool(Config.value("env_main_traffic", "enabled")):
		var main_traffic := Node3D.new()  # Draft 11: oncoming traffic on the main road
		main_traffic.name = "MainRoadTraffic"
		main_traffic.set_script(load("res://scripts/world/background_traffic.gd"))
		main_traffic.set("main_road", true)
		add_child(main_traffic)
	if bool(Config.value("env_atmosphere", "enabled")):  # Draft 9 M5
		var air := Node3D.new()
		air.name = "EnvAtmosphere"
		air.set_script(load("res://scripts/world/env_atmosphere.gd"))
		add_child(air)
	if _yard_on():
		_make_yard()  # Draft 10 Y1


## Sideways distance (left of centre) where the auto parks on a shoulder.
## Later milestones use this to know where the auto pulls in.
func parking_side() -> float:
	return road_width / 2.0 + shoulder_width / 2.0


# --- Pieces of the road ------------------------------------------------------

func _build_ground_and_road() -> void:
	var margin := 60.0
	_add_box("Ground", Vector3(160.0, 0.2, road_length + margin * 2.0),
			Track.point(road_length / 2.0, 0.0, -0.12), GROUND_COLOR, true)
	var env := _env_on()  # Draft 9 M1 ([env_road]): same boxes, new colours, new surface on top
	var past := 0.0 if _end_bend_on() else 10.0  # Draft 11: ends at the bend
	_add_box("Road", Vector3(road_width, 0.1, road_length + 10.0 + past),
			Track.point((road_length + past - 10.0) / 2.0, 0.0, -0.05), _env_color("asphalt") if env else ROAD_COLOR, true)
	# Paved shoulder along the whole left side (the auto can stop anywhere).
	_add_box("Shoulder", Vector3(shoulder_width, 0.1, road_length + 10.0 + past),
			Track.point((road_length + past - 10.0) / 2.0, parking_side(), -0.04), _env_color("shoulder") if env else SHOULDER_COLOR, true)
	if D27Road.on():  # Draft 27: photo surface, same solid boxes
		D27Road.dry()
		for n: String in ["Road", "Shoulder"]:
			(get_node(n).get_child(1) as MeshInstance3D).visible = false
		D27Road.surface(self, D27Road.straight(-10.0, road_length + (past if past > 0.0 else 0.6)), Vector4(road_width / 2.0, road_width / 2.0 + shoulder_width, 0.0, 1.0))
		return
	if env:
		_build_env_road()
		return  # (the new paint replaces the old centre dashes)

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
	if not _hide_debug():  # Draft 9 M1
		_add_label("START\n0 m", Track.point(0.0, 0.0, 4.0), START_COLOR)


func _build_stop_zones() -> void:
	var starts: Array = Config.value("road", "stop_zone_starts")
	var ends: Array = Config.value("road", "stop_zone_ends")
	for i in starts.size():
		var a: float = starts[i]
		var b: float = ends[i]
		_add_box("StopZone%d" % (i + 1), Vector3(road_width, 0.02, b - a),
				Track.point((a + b) / 2.0, 0.0, 0.02), STOP_ZONE_COLOR, false)
		if not _hide_debug():  # Draft 9 M1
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
		if D27Road.on():  # Draft 27: painted lines instead of a white slab
			for q: Array in [[Vector3(0.09, 0.02, 3.5), 0.0, 1.0], [Vector3(0.09, 0.02, 3.5), 0.0, -1.0], [Vector3(2.0, 0.02, 0.09), 1.75, 0.0], [Vector3(2.0, 0.02, 0.09), -1.75, 0.0]]:
				_add_box(tag + "Parking", q[0], Track.point(d + q[1], park + q[2], 0.004), D27Road.v("bay"), false)
		else:
			_add_box(tag + "Parking", Vector3(2.0, 0.02, 3.5), Track.point(d, park, 0.02),
				PARKING_COLOR, false)
		# Footpath from the parked auto to the counter (the fixed walk).
		var path_start := park + 1.0
		var path_len := counter_side - path_start
		_add_box(tag + "Footpath", Vector3(path_len, 0.04, 1.5),
				Track.point(d, path_start + path_len / 2.0, 0.0), FOOTPATH_COLOR, true)
		if D27Road.on():
			(get_child(-1).get_child(1) as MeshInstance3D).material_override = D27Road.look("footpath")
		# Counter and the shop building behind it.
		var store := D18Stores.kind(i)  # Draft 18: the wedding stops' own fronts
		var counter := _add_box(tag + "Counter", Vector3(1.0, 1.1, 3.0),
				Track.point(d, counter_side + 0.5, 0.55), COUNTER_COLOR, true)
		var building := _add_box(tag + "Building", Vector3(6.0, 4.0, 8.0),
				Track.point(d, counter_side + 1.0 + 3.0, 2.0), SHOP_COLOR, true)
		if _shops_on():  # Draft 9 M3: same collision boxes, new look built on top
			for solid: Node in [counter, building]:
				for child in solid.get_children():
					if child is MeshInstance3D:
						child.visible = false
			if i == 3 and D18Stops.on() and D26Raju.on():  # Draft 26: made in Blender
				var kiosk := D26Raju.new()
				add_child(kiosk)
				kiosk.build(d, counter_side)
				continue
			if store == "toilet" and D26Toilet.on():  # Draft 26: made in Blender, own collision
				var block := D26Toilet.new()
				add_child(block)
				block.build(d, counter_side)
				counter.queue_free()
				building.queue_free()
				continue
			if store == "":
				_build_shop_front(4 if D18Stops.on() and i == 3 else i, d, counter_side)  # (Draft 18: the pan shop sells the cigarettes)
			else:
				if store == "clothes" and D18SuitShop.on():  # Draft 18: the big glass one, own collision
					var big := D26Vastra.new() if D26Vastra.on() else D18SuitShop.new()  # Draft 26: made in Blender
					add_child(big)
					big.build(d, counter_side)
					counter.queue_free()
					building.queue_free()
					continue
				if store == "wine" and D26Cheers.on():  # Draft 26: made in Blender
					var bar := D26Cheers.new()
					add_child(bar)
					bar.build(d, counter_side)
					continue
				if store == "flowers" and D26Mallige.on():  # Draft 26: made in Blender
					var stall := D26Mallige.new()
					add_child(stall)
					stall.build(d, counter_side)
					continue
				add_child(D18Stores.build(store, d, counter_side))
				if store == "toilet":  # no counter there: walk to the door
					counter.queue_free()
		if _shops_on() and _hide_debug():
			continue  # the signboard names the shop
		_add_label("SHOP %d\n%d m" % [i + 1, int(d)],
				Track.point(d, counter_side + 4.0, 6.0), Color.WHITE)
	if _shops_on():
		_flush_roadside("EnvShops")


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
		if not _hide_debug():  # Draft 9 M1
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
		if not _hide_debug():  # Draft 9 M1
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
		if not _near_lane_area(d, 6.0) and not yard_mode:  # Draft 10 Y1: none in a lane or the yard strip
			_add_tree(d, edge + back)          # left side, behind the clear strip
		_add_tree(d + 22.0, -(edge + back))  # right side
		d += 45.0
		row += 1
	d = 90.0
	while d < road_length and not yard_mode:  # (solid: none in the yard)
		_add_box("RoadsideBarrier", Vector3(0.6, 0.8, 3.0),
				Track.point(d, -(edge + 1.0), 0.4), CONCRETE_COLOR, true)
		d += 200.0


# --- Small helpers -----------------------------------------------------------


func _add_tree(distance: float, side: float) -> void:
	if _lonely(distance, distance) or _plot(distance, side):  # Draft 26, 27
		return
	_solid.stand(_place(distance, side, 0.0), Vector3(0.5, 3.0, 0.0))
	if D27Trees.on():  # Draft 27
		_trees.add(distance, side, true)
		return
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.25
	trunk_mesh.bottom_radius = 0.3
	trunk_mesh.height = 3.0
	trunk.mesh = trunk_mesh
	trunk.material_override = _material(TRUNK_COLOR, "plaster")
	trunk.position = Track.point(distance, side, 1.5)
	add_child(trunk)

	var leaves := MeshInstance3D.new()
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 1.8
	leaf_mesh.height = 3.6
	leaves.mesh = leaf_mesh
	leaves.material_override = _material(LEAF_COLOR, "leaf")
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
	mesh_instance.material_override = _material(color, {"Road": "asphalt", "Shoulder": "dirt", "Ground": "dirt"}.get(node_name, ""))
	if D27Road.on() and color == GROUND_COLOR:
		mesh_instance.material_override = D27Road.look("ground")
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
func _material(color: Color, kind := "") -> StandardMaterial3D:
	if _materials.has(color):
		return D19Look.surface(_materials[color], kind)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_materials[color] = mat
	D19Look.surface(mat, kind)  # Draft 19 M7
	return mat


## Draft 19 M7: what a colour key of the road and its houses is made of.
func _look_kind(key: String) -> String:
	for k: Array in [["asphalt", "asphalt"], ["patch", "asphalt"], ["wear", "asphalt"], ["road", "asphalt"], ["drain", "dirt"], ["paint", ""], ["line", ""], ["puddle", ""], ["glass", ""], ["window", ""], ["wire", ""], ["sign", ""],
			["footpath", "paving"], ["paver", "paving"], ["forecourt", "paving"], ["grass", "dirt"], ["dust", "dirt"], ["shoulder", "dirt"], ["leaf", "leaf"], ["leaves", "leaf"], ["canopy", "leaf"],
			["shutter", "metal"], ["pole", "metal"], ["tower", "metal"], ["tank", "metal"], ["rail", "metal"], ["m3_ac", "metal"], ["antenna", "metal"], ["transformer", "metal"], ["pipe", "metal"], ["mullion", "metal"]]:
		if key.contains(k[0]):
			return k[1]
	return "brick" if key == "wall" else "plaster"


# --- Draft 9 Milestone 1: the road surface ([env_road]) -----------------------
# With [env_road] enabled, the Road and Shoulder collision boxes stay exactly
# as before (same size, place and collision) but take the new asphalt and
# dusty shoulder colours, and a flat surface is laid on top: long strips of two
# close asphalt tones, repair patches, faded broken lane paint (centre dashes
# and solid edge lines), a darker drain strip along the shoulder's outer edge
# and two small puddles. All of it is flat (a few millimetres up), has no
# collision and is built once here: every piece of one colour is merged into
# a single mesh, so the whole surface is one EnvRoad node plus one node per
# colour (7 in all). The old centre dashes are not built then. hide_debug
# hides the road's debug labels (only while enabled).

var _env_tris := {}  # colour key -> PackedVector3Array (triangles)


func _env_on() -> bool:
	return bool(Config.value("env_road", "enabled"))


func _hide_debug() -> bool:
	return _env_on() and bool(Config.value("env_road", "hide_debug"))


func _env_color(key: String) -> Color:
	return Config.value("env_road", key)


func _ef(key: String) -> float:
	return float(Config.value("env_road", key))


func _build_env_road() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Config.value("env_road", "seed"))
	var half := road_width / 2.0

	# Asphalt: long strips of the two close tones (gaps show the base tone).
	var s := -half
	while s < half - 0.01:
		var s1 := minf(s + _ef("strip_lanes"), half)
		var d := 0.0
		while d < road_length:
			var e := minf(d + rng.randf_range(_ef("strip_min"), _ef("strip_max")), road_length)
			match rng.randi() % 3:
				1:
					_env_rect("asphalt_dark", d, e, s, s1, 0.003)
				2:
					_env_rect("asphalt_light", d, e, s, s1, 0.003)
			d = e
		s = s1

	# Tyre-worn streaks along each lane's two wheel paths (reference photo 1).
	var ww := _ef("wear_width")
	for lane_centre in [-half / 2.0, half / 2.0]:
		for off in [-_ef("wear_from_lane_centre"), _ef("wear_from_lane_centre")]:
			var c0: float = lane_centre + off
			var dw0 := 0.0
			while dw0 < road_length:
				var ew0 := minf(dw0 + rng.randf_range(30.0, 120.0), road_length)
				_env_rect("wear", dw0, ew0, c0 - ww / 2.0, c0 + ww / 2.0, 0.0045)
				dw0 = ew0 + rng.randf_range(5.0, 25.0)

	# Repair patches, kept off the centre line.
	var pmin: Vector2 = Config.value("env_road", "patch_min")
	var pmax: Vector2 = Config.value("env_road", "patch_max")
	for i in int(_ef("patch_count")):
		var w := rng.randf_range(pmin.x, pmax.x)
		var l := rng.randf_range(pmin.y, pmax.y)
		var at := rng.randf_range(5.0, road_length - 5.0)
		var side := rng.randf_range(-half + 0.4 + w / 2.0, half - 0.4 - w / 2.0)
		if absf(side) < w / 2.0 + 0.2:
			side = (w / 2.0 + 0.2) * (1.0 if side >= 0.0 else -1.0)
		_env_rect("patch", at - l / 2.0, at + l / 2.0, side - w / 2.0, side + w / 2.0, 0.006)

	# Centre dashes, each broken into 1-3 pieces (faded paint).
	var dw := _ef("dash_width")
	var dl := _ef("dash_length")
	var d2 := 0.0
	while d2 < road_length:
		var pieces := rng.randi_range(1, 3)
		var part := dl / pieces
		for k in pieces:
			var gap := rng.randf_range(0.08, 0.3) if k < pieces - 1 else 0.0
			_env_rect("paint", d2 + k * part, d2 + (k + 1) * part - gap, -dw / 2.0, dw / 2.0, 0.009)
		d2 += _ef("dash_every")

	# Solid edge lines on both sides, broken by short gaps.
	var ew := _ef("edge_width")
	for sign in [-1.0, 1.0]:
		var c: float = sign * (half - _ef("edge_inset"))
		var d3 := 0.0
		while d3 < road_length:
			var e3 := minf(d3 + rng.randf_range(_ef("edge_run_min"), _ef("edge_run_max")), road_length)
			_env_rect("paint", d3, e3, c - ew / 2.0, c + ew / 2.0, 0.009)
			d3 = e3 + rng.randf_range(0.15, _ef("edge_gap_max"))

	# The drain strip along the shoulder's outer edge (shoulder top is 0.01 m).
	var outer := half + shoulder_width
	_env_rect("drain", -10.0, road_length + _rs_past_end, outer - _ef("drain_width"), outer, 0.013)

	# Dust on the shoulder's inner edge and on the ground by the right edge,
	# grass tufts on the ground just beyond the drain (reference photos 2, 3).
	_env_rect("edge_dust", -10.0, road_length + _rs_past_end, half, half + _ef("edge_dust_width"), 0.013)
	if not _roadside_on():  # (Draft 9 M2 puts a kerb and footpath there)
		_env_rect("edge_dust", -10.0, road_length + _rs_past_end, -half - _ef("edge_dust_width"), -half, -0.016)
	var grass_from := outer + _roadside_extra()  # beyond the M2 footpath when it is on
	var dg := 0.0
	while dg < road_length:
		var eg := minf(dg + rng.randf_range(4.0, 18.0), road_length)
		_env_rect("grass", dg, eg, grass_from, grass_from + _ef("grass_width") * rng.randf_range(0.5, 1.0), -0.016)
		dg = eg + rng.randf_range(1.0, 8.0)

	# Puddles on the shoulder's outer half, just past some shops (off the walk
	# from the auto to the counter; reference photo 6: muddy water by the shops).
	var shops: Array = _shops
	var size: Vector2 = Config.value("env_road", "puddle_size")
	for n in Config.value("env_road", "puddle_shops"):
		if int(n) < 1 or int(n) > shops.size():
			continue
		var at2: float = float(shops[int(n) - 1]) + _ef("puddle_after")
		var side2 := outer - _ef("drain_width") - 0.2 - size.x / 2.0
		_env_rect("puddle", at2 - size.y / 2.0, at2 + size.y / 2.0, side2 - size.x / 2.0, side2 + size.x / 2.0, 0.012)

	# One merged mesh per colour.
	var holder := Node3D.new()
	holder.name = "EnvRoad"
	add_child(holder)
	for key: String in _env_tris:
		var verts: PackedVector3Array = _env_tris[key]
		var normals := PackedVector3Array()
		normals.resize(verts.size())
		normals.fill(Vector3.UP)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.name = "Env_" + key
		mi.mesh = mesh
		mi.material_override = _material(_env_color(key), _look_kind(key))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
	_env_tris.clear()


## A flat rectangle (distance d0..d1, side s0..s1) at `height`, added to the
## merged mesh of colour `key` (two triangles facing up).
func _env_rect(key: String, d0: float, d1: float, s0: float, s1: float, height: float) -> void:
	if d1 <= d0 or s1 <= s0:
		return
	if not _env_tris.has(key):
		_env_tris[key] = PackedVector3Array()
	var a := Track.point(d0, s0, height)
	var b := Track.point(d1, s1, height)
	var x0 := minf(a.x, b.x)
	var x1 := maxf(a.x, b.x)
	var z0 := minf(a.z, b.z)
	var z1 := maxf(a.z, b.z)
	var tris: PackedVector3Array = _env_tris[key]
	tris.append_array([Vector3(x0, height, z0), Vector3(x1, height, z0), Vector3(x1, height, z1),
			Vector3(x0, height, z0), Vector3(x1, height, z1), Vector3(x0, height, z1)])
	_env_tris[key] = tris


# --- Draft 9 Milestone 2: roadside structure ([env_roadside]) ---------------
# Painted kerbs, paver footpaths, a grass edge and low compound walls along
# both sides, modelled on the designer's reference photos. Decoration only:
# no collision, so footing and the fight area are unchanged (the footpaths are
# flat; the low kerbs are crossed without a step). Kerbs leave a gap at each
# shop so the walk from the auto to the counter crosses none. Walls stand just
# beyond the clear strip, so the fight area stays open.
# Every piece of one colour within one stretch of chunk_length metres is merged
# into one mesh, so far stretches are culled.

var _rs := {}  # "key|chunk" -> [PackedVector3Array verts, PackedVector3Array normals]


func _roadside_on() -> bool:
	return bool(Config.value("env_roadside", "enabled"))


## Metres from the shoulder's outer edge to the end of the left footpath
## (0 with [env_roadside] off). M1's grass edge starts there.
func _roadside_extra() -> float:
	if not _roadside_on():
		return 0.0
	return _rf("kerb_width") + _rf("footpath_width")


func _rf(key: String) -> float:
	return float(Config.value("env_roadside", key))


func _rs_color(key: String) -> Color:
	if _rs_colors.has(key):
		return _rs_colors[key]
	if Config.has_value("env_props", key):
		return Config.value("env_props", key)
	if Config.has_value("env_traffic", key):
		return Config.value("env_traffic", key)
	if key.begins_with("m3_"):
		return Config.value("env_shops", key.substr(3))
	if Config.has_value("env_yard", key):
		return Config.value("env_yard", key)
	if key == "grass":  # shared with M1's grass edge
		return Config.value("env_road", key)
	return Config.value("env_roadside", key)


func _build_env_roadside() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Config.value("env_roadside", "seed"))
	var half := road_width / 2.0
	var outer := half + shoulder_width  # the shoulder's outer edge (left)
	var kw := _rf("kerb_width")
	var kh := _rf("kerb_height")
	var fw := _rf("footpath_width")
	var block := _rf("kerb_block")
	var shops: Array = _shops
	var gap := _rf("shop_gap")
	var d0 := _rs_from
	var d1 := road_length + _rs_past_end

	# Kerbs: alternating black and white blocks, a gap at each shop and each
	# Draft 10 lane (left).
	var i := 0
	var d := d0
	var real := D27Road.on()
	var from := INF  # Draft 27: where the present run of stones on the left began
	while d < d1:
		var e := minf(d + block, d1)
		var key := "kerb_black" if i % 2 == 0 else "kerb_white"
		var at_shop := false
		for s: float in shops:
			if absf((d + e) / 2.0 - s) < gap:
				at_shop = true
		if _near_lane((d + e) / 2.0, 0.5):
			at_shop = true
		if D27Hotel.on() and absf((d + e) / 2.0 - D27Hotel.at()) < float(D27Hotel.v("gate")):  # Draft 27
			at_shop = true
		if real:
			if not at_shop and from == INF:
				from = d
			if from != INF and (at_shop or e >= d1):
				D27Road.kerb(self, D27Road.straight(from, d if at_shop else e), outer, 1.0, kw, kh)
				from = INF
		else:
			if not at_shop:
				_rs_box(key, d, e, outer, outer + kw, -0.02, kh)
			_rs_box(key, d, e, -half - kw, -half, -0.02, kh)
		d = e
		i += 1

	# Footpaths: grey pavers with joint lines across and one along the middle.
	var fl0 := outer + kw
	var fr1 := -half - kw
	_rs_rect("footpath", d0, d1, fl0, fl0 + fw, 0.012)
	_rs_rect("footpath", d0, d1, fr1 - fw, fr1, 0.012)
	var jw := _rf("joint_width")
	if real:
		D27Road.kerb(self, D27Road.straight(d0, d1), -half, -1.0, kw, kh)
		jw = 0.0  # (the pavers have their own joints)
	d = d0
	while d < d1 and not real:
		_rs_rect("footpath_joint", d, d + jw, fl0, fl0 + fw, 0.016)
		_rs_rect("footpath_joint", d, d + jw, fr1 - fw, fr1, 0.016)
		d += _rf("joint_every")
	_rs_rect("footpath_joint", d0, d1, fl0 + fw / 2.0 - jw / 2.0, fl0 + fw / 2.0 + jw / 2.0, 0.016)
	_rs_rect("footpath_joint", d0, d1, fr1 - fw / 2.0 - jw / 2.0, fr1 - fw / 2.0 + jw / 2.0, 0.016)

	# Grass edge beyond the right footpath (the left one is M1's grass, moved out).
	d = 0.0
	while d < road_length and not real:
		var eg := minf(d + rng.randf_range(4.0, 18.0), road_length)
		_rs_rect("grass", d, eg, fr1 - fw - float(Config.value("env_road", "grass_width")) * rng.randf_range(0.5, 1.0), fr1 - fw, -0.016)
		d = eg + rng.randf_range(1.0, 8.0)

	# Compound walls just beyond the clear strip, with pillars and the odd gate.
	var edge := half + clear_strip_width + _rf("wall_offset")
	var wt := _rf("wall_thickness")
	for side_sign in [1.0, -1.0]:
		var w0: float = edge if side_sign > 0.0 else -edge - wt
		if yard_mode and side_sign > 0.0:  # Draft 10 Y1: behind the yard shops
			w0 = _yf("shop_wall_side")
		d = d0
		while d < d1:
			var e2 := minf(d + rng.randf_range(_rf("gate_every_min"), _rf("gate_every_max")), d1)
			var wh := _rf("wall_height") if side_sign > 0.0 or yard_mode else _rf("right_wall_height")
			if side_sign > 0.0:
				_wall_run_with_gaps(d, e2, w0, w0 + wt, wh)  # gaps at lanes and yard shops
			else:
				_build_wall_run(d, e2, w0, w0 + wt, wh)
			d = e2 + _rf("gate_width")

	_flush_roadside()


## One straight run of compound wall from distance a to b, sides s0..s1.
func _build_wall_run(a: float, b: float, s0: float, s1: float, h: float) -> void:
	var ps := _rf("pillar_size")
	var mid := (s0 + s1) / 2.0
	_rs_box("wall", a, b, s0, s1, -0.02, h)
	_rs_box("wall_coping", a, b, s0 - 0.04, s1 + 0.04, h, h + 0.06)
	var p := a
	while p <= b + 0.01:
		_rs_box("wall_coping", p - ps / 2.0, p + ps / 2.0, mid - ps / 2.0, mid + ps / 2.0, -0.02, h + 0.16)
		p += _rf("pillar_every")


## A flat rectangle facing up (distance d0..d1, side s0..s1) at `height`.
func _rs_rect(key: String, d0: float, d1: float, s0: float, s1: float, height: float) -> void:
	if d1 <= d0 or s1 <= s0:
		return
	var a := Track.point(d0, s0, height)
	var b := Track.point(d1, s1, height)
	_rs_quad(key, (d0 + d1) / 2.0, Vector3(a.x, height, a.z), Vector3(b.x, height, a.z),
			Vector3(b.x, height, b.z), Vector3(a.x, height, b.z), Vector3.UP)


## A box (distance d0..d1, side s0..s1, height y0..y1): top and four sides.
func _rs_box(key: String, d0: float, d1: float, s0: float, s1: float, y0: float, y1: float) -> void:
	var a := Track.point(d0, s0)
	var b := Track.point(d1, s1)
	var x0 := minf(a.x, b.x)
	var x1 := maxf(a.x, b.x)
	var z0 := minf(a.z, b.z)
	var z1 := maxf(a.z, b.z)
	var dm := (d0 + d1) / 2.0
	_rs_quad(key, dm, Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.UP)
	_rs_quad(key, dm, Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x0, y0, z1), Vector3.LEFT)
	_rs_quad(key, dm, Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x1, y0, z1), Vector3.RIGHT)
	_rs_quad(key, dm, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3.FORWARD)
	_rs_quad(key, dm, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.BACK)


## Adds quad p0-p3 facing `n` to the mesh for colour `key` in the stretch
## around distance `d` (wound so it shows from the `n` side).
func _rs_quad(key: String, d: float, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3) -> void:
	if _left_out:
		return
	var chunk := clampi(int(floorf(d / _rf("chunk_length"))), 0, 99)
	var id := "%s|%d" % [key, chunk]
	if not _rs.has(id):
		_rs[id] = [PackedVector3Array(), PackedVector3Array()]
	var verts: PackedVector3Array = _rs[id][0]
	var norms: PackedVector3Array = _rs[id][1]
	if (p1 - p0).cross(p2 - p0).dot(n) > 0.0:  # front faces wind clockwise seen from outside
		verts.append_array([p0, p2, p1, p0, p3, p2])
	else:
		verts.append_array([p0, p1, p2, p0, p2, p3])
	for k in 6:
		norms.append(n)
	_rs[id] = [verts, norms]


func _flush_roadside(holder_name := "EnvRoadside") -> void:
	var holder := Node3D.new()
	holder.name = holder_name
	add_child(holder)
	for id: String in _rs:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _rs[id][0]
		arrays[Mesh.ARRAY_NORMAL] = _rs[id][1]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.name = "Rs_" + id.replace("|", "_")
		mi.mesh = mesh
		var street := D27Road.look(id.get_slice("|", 0))  # Draft 27
		mi.material_override = street if street else _material(_rs_color(id.get_slice("|", 0)), _look_kind(id.get_slice("|", 0)))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
	_rs.clear()


# --- Draft 9 Milestone 3: the five shop fronts ([env_shops]) ----------------
# Bengaluru shop buildings modelled on the designer's reference photos (the
# shops street): pastel 2-3 storey buildings, a dark shop opening with packet
# shelves, a rolled-up shutter, a striped sloping awning, a signboard (Kannada
# on top, English below), balconies with railings, windows with sunshades
# (chajjas), a roof parapet and a black water tank, and a petty-shop counter
# with glass jars and hanging snack strips.
# The Counter and Building collision boxes stay exactly as before (only their
# meshes are hidden); everything here is decoration without collision. Pieces
# are merged per colour with the M2 helpers (_rs_box / _rs_quad), plus one water
# tank and two sign labels per shop.

var _rs_colors := {}  # per-shop colour keys ("m3_wall_2" ...) -> Color


func _shops_on() -> bool:
	return bool(Config.value("env_shops", "enabled"))


func _shop_pick(list_key: String, i: int) -> Variant:
	var list: Array = Config.value("env_shops", list_key)
	return list[i % list.size()]


## The whole front of shop `i` at distance `d`; the counter's front edge is at
## side `cs` (the building's front face is at cs + 1, as RoadBuilder lays it out).
func _build_shop_front(i: int, d: float, cs: float) -> void:
	var tag := "m3s%d_" % i
	for k in ["wall", "sign", "awning_a", "awning_b", "counter"]:
		_rs_colors[tag + k] = _shop_pick(k + "_colors", i)
	var f0 := cs + 1.0  # building front face
	var f1 := cs + 7.0  # back (the old box is 6 m deep)
	var w0 := d - 4.0
	var w1 := d + 4.0
	var storeys := int(_shop_pick("storeys", i))
	var gf := float(Config.value("env_shops", "ground_floor_height"))
	var fh := float(Config.value("env_shops", "floor_height"))
	var top := gf + (storeys - 1) * fh

	# Body, plinth along the front (beside the counter), floor bands.
	_rs_box(tag + "wall", w0, w1, f0, f1, -0.02, top)
	_rs_box("m3_plinth", w0, w1, cs, f0, -0.02, 0.15)
	for n in range(1, storeys):
		_rs_box("m3_slab", w0 - 0.05, w1 + 0.05, f0 - 0.12, f0, gf + (n - 1) * fh - 0.12, gf + (n - 1) * fh)

	# Shop opening: dark inside, shelves of packets, rolled-up shutter.
	var o0 := w0 + 0.4
	var o1 := w1 - 0.4
	_rs_box("m3_interior", o0, o1, f0 - 0.02, f0, 0.15, 3.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + i
	for y: float in [1.25, 1.85, 2.45]:
		_rs_box("m3_shelf", o0 + 0.1, o1 - 0.1, f0 - 0.14, f0 - 0.02, y - 0.03, y)
		var p := o0 + 0.15
		while p < o1 - 0.3:
			var pw := rng.randf_range(0.12, 0.3)
			_rs_box("m3_pk_%d" % (rng.randi() % 4), p, p + pw, f0 - 0.12, f0 - 0.03, y, y + rng.randf_range(0.18, 0.4))
			p += pw + rng.randf_range(0.02, 0.12)
	_rs_box("m3_shutter", o0 - 0.1, o1 + 0.1, f0 - 0.25, f0, 3.0, 3.3)

	# Hanging snack strips over the counter (inside the opening line, above head height).
	var h := d - 1.3
	var c := 0
	while h <= d + 1.3:
		_rs_box("m3_pk_%d" % (c % 4), h - 0.05, h + 0.05, f0 - 0.42, f0 - 0.38, 2.15 + rng.randf_range(0.0, 0.25), 2.95)
		h += 0.22
		c += 1
	# A bunch of bananas at the counter's end.
	_rs_box("m3_banana", d + 1.55, d + 1.8, cs + 0.35, cs + 0.6, 1.95, 2.35)
	_rs_box("m3_shelf", d + 1.66, d + 1.69, cs + 0.46, cs + 0.49, 2.35, 2.95)

	# Striped sloping awning (stripes run down the slope) with a front flap.
	var aw_out := cs - 0.4  # front edge, out over the counter
	var stripe := float(Config.value("env_shops", "stripe_width"))
	var a := w0 + 0.2
	var k2 := 0
	while a < w1 - 0.2 - 0.01:
		var b := minf(a + stripe, w1 - 0.2)
		var key := tag + ("awning_a" if k2 % 2 == 0 else "awning_b")
		_awning_strip(key, a, b, f0, aw_out, 3.35, 2.75)
		_rs_box(key, a, b, aw_out - 0.04, aw_out, 2.5, 2.75)
		a = b
		k2 += 1

	# Counter: painted base, a glass showcase on top, a row of jars.
	_rs_box(tag + "counter", d - 1.5, d + 1.5, cs, cs + 1.0, -0.02, 0.8)
	_rs_box("m3_counter_top", d - 1.55, d + 1.55, cs - 0.03, cs + 1.03, 0.8, 0.85)
	_rs_box("m3_glass", d - 1.45, d + 1.45, cs + 0.05, cs + 0.95, 0.85, 1.1)
	var j := d - 1.2
	while j <= d + 1.21:
		_rs_box("m3_glass", j - 0.09, j + 0.09, cs + 0.55, cs + 0.75, 1.1, 1.34)
		_rs_box("m3_pk_%d" % (rng.randi() % 4), j - 0.1, j + 0.1, cs + 0.54, cs + 0.76, 1.34, 1.4)
		j += 0.4

	# Signboard over the awning, Kannada above English.
	_rs_box(tag + "sign", w0 + 0.2, w1 - 0.2, f0 - 0.18, f0, 3.42, 4.38)
	_rs_box("m3_frame", w0 + 0.15, w1 - 0.15, f0 - 0.19, f0, 3.38, 3.42)
	_rs_box("m3_frame", w0 + 0.15, w1 - 0.15, f0 - 0.19, f0, 4.38, 4.42)
	var text_color: Color = _shop_pick("sign_text_colors", i)
	_sign_label(str(_shop_pick("names_kn", i)), Track.point(d, f0 - 0.2, 4.06), 0.0042, text_color, true)
	_sign_label(str(_shop_pick("names_en", i)), Track.point(d, f0 - 0.2, 3.63), 0.0032, text_color, false)

	# Upper floors: a balcony with railing and door on the first floor,
	# windows with sunshades on each upper floor.
	for n in range(1, storeys):
		var fy := gf + (n - 1) * fh  # this floor's level
		if n == 1:
			_rs_box("m3_slab", d - 2.4, d + 2.4, f0 - 1.0, f0, fy, fy + 0.14)
			_rs_box("m3_door", d - 0.55, d + 0.55, f0 - 0.03, f0, fy + 0.14, fy + 2.3)
			_rs_box("m3_rail", d - 2.4, d + 2.4, f0 - 1.0, f0 - 0.94, fy + 0.95, fy + 1.0)
			for side_d: float in [d - 2.4, d + 2.37]:
				_rs_box("m3_rail", side_d, side_d + 0.03, f0 - 1.0, f0, fy + 0.95, fy + 1.0)
			var r := d - 2.35
			while r <= d + 2.35:
				_rs_box("m3_rail", r - 0.015, r + 0.015, f0 - 0.99, f0 - 0.95, fy + 0.14, fy + 0.95)
				r += 0.16
			for wd: float in [d - 3.2, d + 3.2]:
				_shop_window(wd, f0, fy)
		else:
			for wd: float in [d - 2.6, d, d + 2.6]:
				_shop_window(wd, f0, fy)
	# An AC unit on one side, at shops picked in ac_shops.
	if (i + 1) in Config.value("env_shops", "ac_shops"):
		_rs_box("m3_ac", d + 3.4, d + 3.85, f0 - 0.35, f0, gf + 0.4, gf + 0.95)

	# Roof: front and side parapets, a black water tank on a stand.
	_rs_box("m3_slab", w0, w1, f0 - 0.05, f0 + 0.2, top, top + 0.9)
	_rs_box("m3_slab", w0, w0 + 0.2, f0, f1, top, top + 0.9)
	_rs_box("m3_slab", w1 - 0.2, w1, f0, f1, top, top + 0.9)
	_rs_box("m3_rail", d + 1.2, d + 2.6, f1 - 2.2, f1 - 0.8, top, top + 0.5)
	var tank := MeshInstance3D.new()
	tank.name = "Shop%dTank" % (i + 1)
	var tm := CylinderMesh.new()
	tm.top_radius = 0.6
	tm.bottom_radius = 0.65
	tm.height = 1.2
	tm.radial_segments = 14
	tank.mesh = tm
	tank.material_override = _material(Config.value("env_shops", "tank"), "metal")
	tank.position = Track.point(d + 1.9, f1 - 1.5, top + 0.5 + 0.6)
	add_child(tank)


## One upper-floor window at distance `wd` on the front face `f0`, floor level `fy`.
func _shop_window(wd: float, f0: float, fy: float, frame := "m3_frame", slab := "m3_slab") -> void:
	_rs_box(frame, wd - 0.65, wd + 0.65, f0 - 0.05, f0, fy + 0.85, fy + 2.15)
	_rs_box("m3_window", wd - 0.57, wd + 0.57, f0 - 0.06, f0, fy + 0.93, fy + 2.07)
	_rs_box(frame, wd - 0.02, wd + 0.02, f0 - 0.07, f0, fy + 0.93, fy + 2.07)
	_rs_box(slab, wd - 0.85, wd + 0.85, f0 - 0.55, f0, fy + 2.25, fy + 2.32)  # chajja


## One stripe of a sloping awning from (side s_top, height y_top) at the wall
## out to (s_low, y_low), between distances a and b; shown from above and below.
func _awning_strip(key: String, a: float, b: float, s_top: float, s_low: float, y_top: float, y_low: float) -> void:
	var p0 := Track.point(a, s_top, y_top)
	var p1 := Track.point(b, s_top, y_top)
	var p2 := Track.point(b, s_low, y_low)
	var p3 := Track.point(a, s_low, y_low)
	var n := (p1 - p0).cross(p3 - p0).normalized()
	if n.y < 0.0:
		n = -n
	var dm := (a + b) / 2.0
	_rs_quad(key, dm, p0, p1, p2, p3, n)
	_rs_quad(key, dm, p0, p1, p2, p3, -n)


## A flat signboard text facing the road (Kannada needs a font that has it).
func _sign_label(text: String, pos: Vector3, pixel: float, color: Color, kannada: bool) -> void:
	var label := Label3D.new()
	label.name = "ShopSign"
	label.text = text
	label.position = pos
	label.rotation.y = PI / 2.0  # face the road (+x)
	label.font_size = 96
	label.pixel_size = pixel
	label.modulate = color
	label.outline_size = 0
	label.double_sided = false
	var font := SystemFont.new()
	font.font_names = Config.value("env_shops", "kannada_fonts" if kannada else "latin_fonts")
	font.font_weight = 700
	label.font = font
	add_child(label)


# --- Draft 9 Milestone 4: props ([env_props]) and traffic ([env_traffic]) ---
# Props from the reference photos: scooters and motorbikes parked by the shops
# and in small groups on the right footpath, a few parked autos, concrete
# electricity poles with wires and transformers (left footpath), tall street
# lamps (right footpath), big shade trees behind the walls and beside the
# shops, a blue bilingual road sign and 40 km/h signs, two phone towers, a
# stack of pavers. No collision; merged per colour and per stretch of road.
# Traffic runs on its own carriageway behind the right wall, never on the
# fight road (background_traffic.gd).


## Adds a list of VehicleShapes parts, placed by `xf`, to the merged props.
func _rs_parts(parts: Array, xf: Transform3D, d: float) -> void:
	for p: Array in parts:
		_rs_mesh(_color_key(p[0]), d, p[1], xf * (p[2] as Transform3D))


## Draft 26: the lonely stretch round the toilet ([d26_toilet] lonely_*): houses, green trees,
## parked bikes and the blocks behind are worked out as before (so the rest of the street
## stays the same) but not drawn there.
var _left_out := false
var _trees := D27Trees.new()  # Draft 27, step 5
var _solid := D28Props.new()  # Draft 28: what stands on the footpaths
var _kit := D27Kit.new()  # Draft 27: houses and bikes from repeated pieces


func _lonely(d0: float, d1: float) -> bool:
	if yard_mode or not (D18Stops.on() and D26Toilet.on() and bool(Config.value("d26_toilet", "lonely"))):
		return false
	var at := float(_shops[D18Stops.TOILET])
	return d1 > at - float(Config.value("d26_toilet", "lonely_before")) and d0 < at + float(Config.value("d26_toilet", "lonely_after"))


## Draft 27: is this place on the plot of the realistic hotel? (Worked out but not drawn
## there, like _lonely.)
func _plot(d: float, s: float) -> bool:
	return not yard_mode and s > 0.0 and D27Hotel.touches(d, d)


## A key for an arbitrary colour in the merged meshes.
func _color_key(c: Color) -> String:
	var key := "c_" + c.to_html()
	_rs_colors[key] = c
	return key


## Adds a primitive mesh, placed by `xf`, to the merged mesh of `key`.
func _rs_mesh(key: String, d: float, mesh: Mesh, xf: Transform3D) -> void:
	if _left_out:
		return
	var arrays: Array = mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var idx = arrays[Mesh.ARRAY_INDEX]
	var chunk := clampi(int(floorf(d / _rf("chunk_length"))), 0, 99)
	var id := "%s|%d" % [key, chunk]
	if not _rs.has(id):
		_rs[id] = [PackedVector3Array(), PackedVector3Array()]
	var verts: PackedVector3Array = _rs[id][0]
	var norms: PackedVector3Array = _rs[id][1]
	var nb := xf.basis.inverse().transposed()
	var order: PackedInt32Array = idx if idx != null and (idx as PackedInt32Array).size() > 0 else PackedInt32Array(range(v.size()))
	for i in order:
		verts.append(xf * v[i])
		norms.append((nb * n[i]).normalized())
	_rs[id] = [verts, norms]


func _pf(key: String) -> float:
	return float(Config.value("env_props", key))


## Where a vehicle stands: distance d, side s, turned yaw (0 = facing along the road).
func _place(d: float, s: float, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Track.point(d, s))


func _build_env_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Config.value("env_props", "seed"))
	if yard_mode:  # Draft 10 Y1: the yard has only a few poles and trees
		_build_yard_props(rng)
		_flush_roadside("EnvProps")
		return
	var half := road_width / 2.0
	var outer := half + shoulder_width
	var kw := _rf("kerb_width")
	var fw := _rf("footpath_width")
	var left_fp := outer + kw + fw / 2.0  # middle of the left footpath
	var right_fp := -half - kw - fw / 2.0
	var shops: Array = _shops
	var bike_colors: Array = Config.value("env_props", "bike_colors")

	# Parked two-wheelers in front of each shop (clear of the walk to the counter),
	# nose towards the road, slightly angled.
	for s: float in shops:
		for d in [s - 3.8, s - 2.9, s - 2.0, s + 2.0, s + 2.9, s + 3.8]:
			_parked_bike(rng, bike_colors, d + rng.randf_range(-0.15, 0.15), left_fp, -PI / 2.0)
	# Small groups on the right footpath.
	var g := _pf("bike_group_first")
	while g < road_length - 20.0:
		for k in rng.randi_range(2, 4):
			_parked_bike(rng, bike_colors, g + k * 0.9, right_fp, PI / 2.0)
		g += rng.randf_range(_pf("bike_group_min"), _pf("bike_group_max"))

	# A few autos parked nose-in at an auto stand on the right footpath.
	var auto_mesh: ArrayMesh = load("res://scripts/vehicle/auto_look.gd").prop_mesh()
	for k in int(_pf("stand_autos")):
		street_things.append(Vector2(_pf("stand_at") + k * 1.8, right_fp - 0.4))
		var xf := _place(_pf("stand_at") + k * 1.8, right_fp - 0.4, PI / 2.0 + rng.randf_range(-0.1, 0.1))
		if D27Traffic.on():  # Draft 27
			var parked := D27Traffic.make("auto", Color.WHITE, "whole", true)
			parked.transform = xf
			parked.add_child(D27Traffic.windscreen())
			add_child(parked, true)
			continue
		_rs_parts(VehicleShapes.auto_wheels(), xf, _pf("stand_at"))
		for si in auto_mesh.get_surface_count():
			var sm := ArrayMesh.new()
			sm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, auto_mesh.surface_get_arrays(si))
			var mat := auto_mesh.surface_get_material(si) as StandardMaterial3D
			var key := _color_key(mat.albedo_color)
			_rs_mesh(key, _pf("stand_at"), sm, xf)

	# Electricity poles along the outer edge of the left footpath, with wires.
	var pole_s := outer + kw + fw - 0.25
	var pole_ds: Array[float] = []
	var p := 15.0
	while p < road_length:
		var near_shop := false
		for s: float in shops:
			if absf(p - s) < 5.0:
				near_shop = true
		if _near_lane(p, 6.0) or _plot(p, pole_s):  # Draft 10 Y1, 27
			near_shop = true
		if not near_shop:
			pole_ds.append(p)
		p += _pf("pole_every")
	for i in pole_ds.size():
		var pd: float = pole_ds[i]
		var top := _pf("pole_height")
		_rs_box("pole", pd - 0.12, pd + 0.12, pole_s - 0.12, pole_s + 0.12, -0.02, top)
		_solid.stand(_place(pd, pole_s, 0.0), Vector3(0.28, 3.0, 0.28))
		_rs_box("pole", pd - 0.06, pd + 0.06, pole_s - 0.8, pole_s + 0.8, top - 0.5, top - 0.38)  # crossarm
		for o in [-0.7, 0.0, 0.7]:
			_rs_box("insulator", pd - 0.04, pd + 0.04, pole_s + o - 0.04, pole_s + o + 0.04, top - 0.38, top - 0.26)
		if i % int(_pf("transformer_every")) == 2:
			_rs_box("transformer", pd - 0.35, pd + 0.35, pole_s - 0.75, pole_s - 0.15, 3.6, 4.6)
		if i + 1 < pole_ds.size() and pole_ds[i + 1] - pd < _pf("pole_every") + 1.0:
			for o in [-0.7, 0.0, 0.7]:
				_rs_box("wire", pd, pole_ds[i + 1], pole_s + o - 0.015, pole_s + o + 0.015, top - 0.27, top - 0.24)
			_rs_box("wire", pd, pole_ds[i + 1], pole_s - 0.02, pole_s + 0.02, top - 1.6, top - 1.56)

	# Tall street lamps on the right footpath, arm out over the road.
	var lamp_s := -half - kw - fw + 0.3
	p = 10.0
	while p < road_length:
		var lh := _pf("lamp_height")
		_rs_box("lamp_pole", p - 0.08, p + 0.08, lamp_s - 0.08, lamp_s + 0.08, -0.02, lh)
		_solid.stand(_place(p, lamp_s, 0.0), Vector3(0.2, 3.0, 0.2))
		_rs_box("lamp_pole", p - 0.05, p + 0.05, lamp_s, lamp_s + 2.2, lh - 0.1, lh)
		_rs_box("lamp_head", p - 0.14, p + 0.14, lamp_s + 1.7, lamp_s + 2.3, lh - 0.2, lh - 0.08)
		p += _pf("lamp_every")

	# Big shade trees just behind both walls, and one beside each shop.
	var wall_edge := half + clear_strip_width + _rf("wall_offset") + _rf("wall_thickness")
	for side_sign in [1.0, -1.0]:
		var t := rng.randf_range(5.0, 30.0)
		while t < road_length:
			var ts: float = side_sign * (wall_edge + rng.randf_range(1.5, 3.0))
			if not (side_sign > 0.0 and _near_lane_area(t, 6.0)):  # Draft 10 Y1
				_big_tree(rng, t, ts)
			t += rng.randf_range(_pf("tree_gap_min"), _pf("tree_gap_max"))
	var shop_tree_side := outer + kw + fw + 7.5
	if _frontage_on():  # Draft 11 F1: it would stand inside the new buildings
		shop_tree_side = _frf("shop_tree_side")
	for s: float in shops:
		_big_tree(rng, s + maxf(7.5, _shop_clear(s) + 1.5), shop_tree_side)

	# Road signs: the road name (Kannada and English), 40 km/h limits.
	var name_d := _pf("road_sign_at")
	_rs_box("sign_post", name_d - 0.05, name_d + 0.05, lamp_s - 0.05, lamp_s + 0.05, -0.02, 3.4)
	_rs_box("sign_post", name_d - 0.05, name_d + 0.05, lamp_s - 2.85, lamp_s - 2.75, -0.02, 3.4)
	_rs_box("sign_white", name_d - 0.06, name_d - 0.02, lamp_s - 3.0, lamp_s + 0.15, 2.2, 3.45)
	_rs_box("sign_blue", name_d - 0.07, name_d - 0.06, lamp_s - 2.95, lamp_s + 0.1, 2.25, 3.4)
	var sign_mid := Track.point(name_d - 0.08, lamp_s - 1.43, 0.0)
	_flat_label(str(Config.value("env_props", "road_name_kn")), sign_mid + Vector3(0, 3.02, 0), 0.0036, Color.WHITE, true)
	_flat_label(str(Config.value("env_props", "road_name_en")), sign_mid + Vector3(0, 2.6, 0), 0.004, Color.WHITE, false)
	for sd in Config.value("env_props", "speed_signs_at"):
		_speed_sign(float(sd), lamp_s + 0.05)

	# Phone towers well behind the shops.
	for td in Config.value("env_props", "towers_at"):
		_phone_tower(float(td), _pf("tower_side"))

	# A small stack of pavers (roadside works), on the right footpath's outer half.
	var pd2 := _pf("pavers_at")
	for layer in 5:
		for k in 3:
			var a := pd2 + k * 0.42 + (0.1 if layer % 2 == 1 else 0.0)
			_rs_box("paver", a, a + 0.38, right_fp - 0.95, right_fp - 0.2, layer * 0.13, layer * 0.13 + 0.11)

	_flush_roadside("EnvProps")


func _parked_bike(rng: RandomNumberGenerator, colors: Array, d: float, s: float, yaw: float) -> void:
	var body: Color = colors[rng.randi() % colors.size()]
	var parts := VehicleShapes.scooter(body) if rng.randf() < _pf("scooter_share") else VehicleShapes.motorbike(body)
	_left_out = _lonely(d, d) or _plot(d, s)  # Draft 26, 27
	if not _left_out:
		street_things.append(Vector2(d, s))  # Draft 19 M8: people walk round it
	# Leaning a little on its stand.
	var xf := _place(d, s, yaw + rng.randf_range(-0.35, 0.35)) * Transform3D(Basis(Vector3.BACK, rng.randf_range(0.06, 0.12)), Vector3.ZERO)
	if not _left_out:
		_solid.stand(xf.translated_local(D28Props.BIKE_AT), D28Props.BIKE)
	if not _left_out and D27Kit.near(d, d):
		_kit.bike(d, xf)
	else:
		_rs_parts(parts, xf, d)
	_left_out = false


func _big_tree(rng: RandomNumberGenerator, d: float, s: float) -> void:
	_left_out = _lonely(d, d) or _plot(d, s)  # Draft 26, 27
	if not _left_out:
		_solid.stand(_place(d, s, 0.0), Vector3(0.6, 3.0, 0.0))
	if D27Trees.on():
		if not _left_out:
			_trees.add(d, s)
		_left_out = true  # (the old one is worked out for its random numbers only)
	var base := Track.point(d, s)
	var h := rng.randf_range(4.0, 5.5)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.22
	trunk.bottom_radius = 0.36
	trunk.height = h
	trunk.radial_segments = 8
	trunk.rings = 1
	_rs_mesh("trunk", d, trunk, Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)), base + Vector3(0, h / 2.0, 0)))
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 10
	ball.rings = 5
	for k in rng.randi_range(3, 5):
		var off := Vector3(rng.randf_range(-2.2, 2.2), h + rng.randf_range(0.2, 1.6), rng.randf_range(-2.2, 2.2))
		var r := rng.randf_range(1.8, 2.8)
		var key := "leaf_a" if k % 2 == 0 else "leaf_b"
		_rs_mesh(key, d, ball, Transform3D(Basis().scaled(Vector3(r, r * 0.55, r)), base + off))
	_left_out = false


func _speed_sign(d: float, s: float) -> void:
	_rs_box("sign_post", d - 0.04, d + 0.04, s - 0.04, s + 0.04, -0.02, 2.4)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.45
	disc.bottom_radius = 0.45
	disc.height = 0.03
	disc.radial_segments = 20
	disc.rings = 1
	var at := Track.point(d - 0.06, s, 2.7)
	var face := Basis(Vector3.RIGHT, PI / 2.0)  # disc faces along the road
	_rs_mesh("sign_red", d, disc, Transform3D(face, at))
	_rs_mesh("sign_white", d, disc, Transform3D(face.scaled(Vector3(0.78, 1.0, 0.78)), at + Vector3(0, 0, 0.02)))
	_flat_label("40", at + Vector3(0, 0.04, 0.04), 0.0055, Color(0.05, 0.05, 0.05), false)
	_flat_label("KMPH", at + Vector3(0, -0.2, 0.04), 0.0018, Color(0.05, 0.05, 0.05), false)


func _phone_tower(d: float, s: float) -> void:
	var h := _pf("tower_height")
	var w := 1.6
	for cd in [-1.0, 1.0]:
		for cs in [-1.0, 1.0]:
			_rs_box("tower", d + cd * w / 2.0 - 0.1, d + cd * w / 2.0 + 0.1, s + cs * w / 2.0 - 0.1, s + cs * w / 2.0 + 0.1, -0.02, h)
	var y := 2.5
	while y < h:
		_rs_box("tower", d - w / 2.0, d + w / 2.0, s - w / 2.0 - 0.05, s - w / 2.0 + 0.05, y, y + 0.08)
		_rs_box("tower", d - w / 2.0, d + w / 2.0, s + w / 2.0 - 0.05, s + w / 2.0 + 0.05, y, y + 0.08)
		_rs_box("tower", d - w / 2.0 - 0.05, d - w / 2.0 + 0.05, s - w / 2.0, s + w / 2.0, y, y + 0.08)
		_rs_box("tower", d + w / 2.0 - 0.05, d + w / 2.0 + 0.05, s - w / 2.0, s + w / 2.0, y, y + 0.08)
		y += 2.5
	for k in 3:  # antenna panels near the top
		var a := d - 0.6 + k * 0.6
		_rs_box("antenna", a - 0.15, a + 0.15, s - w / 2.0 - 0.3, s - w / 2.0 - 0.2, h - 2.0, h - 0.6)


## A flat text facing back down the road (towards the start).
func _flat_label(text: String, pos: Vector3, pixel: float, color: Color, kannada: bool) -> void:
	var label := Label3D.new()
	label.name = "RoadSign"
	label.text = text
	label.position = pos
	label.font_size = 96
	label.pixel_size = pixel
	label.modulate = color
	label.outline_size = 0
	label.double_sided = false
	var font := SystemFont.new()
	font.font_names = Config.value("env_shops", "kannada_fonts" if kannada else "latin_fonts")
	font.font_weight = 700
	label.font = font
	add_child(label)


func _build_env_traffic() -> void:
	# The far carriageway: asphalt, painted median kerb, edges.
	var s0 := _tf("road_near")
	var s1 := _tf("road_far")
	_rs_rect("traffic_asphalt", -60.0, road_length + 60.0, s1, s0, -0.005)
	var mid := (s0 + s1) / 2.0
	var i := 0
	var d := -60.0
	while d < road_length + 60.0:
		_rs_box("kerb_black" if i % 2 == 0 else "kerb_white", d, d + 1.0, mid - 0.15, mid + 0.15, -0.02, 0.18)
		d += 1.0
		i += 1
	_flush_roadside("EnvTrafficRoad")
	var traffic := Node3D.new()
	if Config.has_value("jam", "enabled") and bool(Config.value("jam", "enabled")):
		traffic.name = "TrafficJam"  # Draft 14 U3: the slow, packed jam
		traffic.set_script(load("res://scripts/world/traffic_jam.gd"))
	else:
		traffic.name = "BackgroundTraffic"
		traffic.set_script(load("res://scripts/world/background_traffic.gd"))
	add_child(traffic)


func _tf(key: String) -> float:
	return float(Config.value("env_traffic", key))


# --- Draft 10 Y1: side lanes and the hidden fight yard ([env_yard]) ---------
# Main road: six walled lanes leave the left shoulder at the [env_yard] lane_at
# distances. Each crosses the clear strip as a flat dust-and-asphalt track (no
# walls there, so fights stay open), goes through a gap in the compound wall,
# bends 90 degrees and ends at a plain wall lane_run m on. Kerbs, poles and
# trees are left out near lanes. No collision on any of it.
# The fight yard: a second copy of this builder (yard_mode) placed at side
# yard_side, far left of the main ground, hidden (visible = false). It has a
# solid ground, road and shoulder; the same road surface, kerbs, footpaths,
# walls and a few shop fronts beyond the clear strip; a walled entrance stub
# at its near end and a gap for the police at its far end.
# Look only: nothing here changes the ride, the snap or the fight (Draft 10 Y2+).


func _yard_on() -> bool:
	return bool(Config.value("env_yard", "enabled"))


func _yf(key: String) -> float:
	return float(Config.value("env_yard", key))


## True if distance `d` is within `margin` m of a lane's mouth (main road).
func _near_lane(d: float, margin: float) -> bool:
	for l in _lanes:
		if absf(d - float(l)) < _yf("lane_width") / 2.0 + margin:
			return true
	return false


## True if distance `d` is within `margin` m of a lane, its bend included.
func _near_lane_area(d: float, margin: float) -> bool:
	for l in _lanes:
		var hw := _yf("lane_width") / 2.0
		if d > float(l) - hw - margin and d < float(l) + hw + _yf("lane_run") + margin:
			return true
	return false


## A left compound wall run, broken at each lane (main road) or at the yard's
## entrance lane.
func _wall_run_with_gaps(a: float, b: float, s0: float, s1: float, h: float) -> void:
	var gaps: Array = []
	if yard_mode:  # the entrance lane
		var e := _yf("entrance_at")
		gaps.append(Vector2(e - _yf("stub_half_width"), e + _yf("stub_half_width")))
	else:
		var hw := _yf("lane_width") / 2.0
		for l in _lanes:
			gaps.append(Vector2(float(l) - hw, float(l) + hw))
		if D27Hotel.on():
			gaps.append(Vector2(D27Hotel.at() - float(D27Hotel.v("half")), D27Hotel.at() + float(D27Hotel.v("half"))))
	var start := a
	gaps.sort_custom(func(x: Vector2, y: Vector2) -> bool: return x.x < y.x)
	for g: Vector2 in gaps:
		if g.y <= start or g.x >= b:
			continue
		if g.x > start:
			_build_wall_run(start, g.x, s0, s1, h)
		start = maxf(start, g.y)
	if start < b:
		_build_wall_run(start, b, s0, s1, h)


## A tall plain wall with coping (lane and yard walls), distances d0..d1, sides s0..s1.
func _tall_wall(d0: float, d1: float, s0: float, s1: float) -> void:
	var h := _yf("lane_wall_height")
	_rs_box("wall", d0, d1, s0, s1, -0.02, h)
	_rs_box("wall_coping", d0 - 0.03, d1 + 0.03, s0 - 0.03, s1 + 0.03, h, h + 0.06)


func _build_env_lanes() -> void:
	var half := road_width / 2.0
	var outer := half + shoulder_width
	var hw := _yf("lane_width") / 2.0
	var run := _yf("lane_run")
	var wall_in := half + clear_strip_width + _rf("wall_offset")  # compound wall's road face
	var t := 0.25
	var bend0 := wall_in + 2.8  # inner side of the bend
	var bend1 := bend0 + 2.0 * hw  # outer side of the bend
	var names_kn: Array = Config.value("env_yard", "lane_names_kn")
	var names_en: Array = Config.value("env_yard", "lane_names_en")
	for i in _lanes.size():
		var l := float(_lanes[i])
		# Dust where the auto turns off the shoulder; the track across the clear
		# strip; the bend behind the wall. A worn asphalt band down the middle.
		_rs_rect("lane_dust", l - hw - 1.0, l + hw + 1.0, outer - 2.5, outer, 0.016)
		_rs_rect("lane_dust", l - hw, l + hw, outer, bend1, 0.02)
		_rs_rect("lane_dust", l - hw, l + hw + run, bend0, bend1, 0.02)
		if D27Road.on():
			_lane_tar(l, outer - 1.2, bend0 + hw + 1.6, hw - 0.2, 0.022)
			var way := D27Road.straight(l - 1.6, l + hw + run)
			for f: Array in way:
				f[0] += f[1] * (bend0 + hw)
			D27Road.surface(self, way, Vector4(1.6, hw - 0.2, 1.0, 0.0), 0.023, 0.2 - hw)
		else:
			_rs_rect("lane_asphalt", l - 1.6, l + 1.6, outer, bend0 + hw, 0.022)
			_rs_rect("lane_asphalt", l - 1.6, l + hw + run, bend0 + hw - 1.6, bend0 + hw + 1.6, 0.023)
		# Walls only behind the compound wall: near side, outer side, inner
		# corner, inner side and the plain end wall.
		_tall_wall(l - hw - t, l - hw, wall_in, bend1 + t)
		_tall_wall(l - hw - t, l + hw + run + t, bend1, bend1 + t)
		_tall_wall(l + hw, l + hw + t, wall_in, bend0)
		_tall_wall(l + hw, l + hw + run, bend0 - t, bend0)
		_tall_wall(l + hw + run, l + hw + run + t, bend0 - t, bend1 + t)
		# A small blue-and-white lane-name sign at the mouth, facing the auto.
		var sd := l - hw - 0.8
		var ss := outer + _rf("kerb_width") + _rf("footpath_width") - 0.3
		_rs_box("sign_post", sd - 0.04, sd + 0.04, ss - 0.04, ss + 0.04, -0.02, 2.6)
		_rs_box("sign_white", sd - 0.03, sd + 0.01, ss - 0.95, ss + 0.95, 2.0, 2.62)
		_rs_box("sign_blue", sd - 0.04, sd - 0.03, ss - 0.9, ss + 0.9, 2.04, 2.58)
		var mid := Track.point(sd - 0.05, ss, 0.0)
		_flat_label(str(names_kn[i % names_kn.size()]), mid + Vector3(0, 2.41, 0), 0.0016, Color.WHITE, true)
		_flat_label(str(names_en[i % names_en.size()]), mid + Vector3(0, 2.17, 0), 0.0024, Color.WHITE, false)
	_flush_roadside("EnvLanes")


## Draft 27: the tar of a side lane at distance d, from side s0 to s1, dirt on both sides.
func _lane_tar(d: float, s0: float, s1: float, wide: float, height: float) -> void:
	var way := []
	for s: float in [s0, (s0 + s1) / 2.0, s1]:
		way.append([Track.point(d, s), Track.point(-1.0, 0.0), s])
	D27Road.surface(self, way, Vector4(1.6, wide, 1.0, 0.0), height, -wide)


## Main road only: makes the hidden fight yard (a copy of this builder in
## yard mode) next to the Road node, and the debug review key.
func _make_yard() -> void:
	var yard := Node3D.new()
	yard.set_script(get_script())
	yard.set("yard_mode", true)
	yard.name = "FightYard"
	# Turned 180 degrees, so its shops face the main road (the lanes' side)
	# while its road still runs along the main road's direction. Yard distance
	# d sits at world distance far_wall_at - d, yard side s at yard_side - s.
	yard.rotation.y = PI
	yard.position = Track.point(_yf("far_wall_at"), _yf("yard_side"))
	if _loop_on():  # Draft 11: its near end meets the loop road's second bend
		yard.position = Track.point(road_length, _yf("yard_side"))
	yard.visible = false
	get_parent().add_child.call_deferred(yard)
	if OS.is_debug_build() and not OS.has_feature("mobile"):
		var review := Node.new()
		review.name = "FightYardReview"
		review.set_script(load("res://scripts/world/fight_yard_review.gd"))
		add_child(review)


## Yard mode: the whole fight yard, in its own local Track coordinates
## (distance 0 at the entrance, the auto's lane at the usual side).
func _build_yard() -> void:
	road_length = _yf("length")
	_shops = Config.value("env_yard", "shop_at")
	_lanes = [_yf("entrance_at")]  # kerb gap where the entrance lane meets the road
	_rs_from = 0.0
	_rs_past_end = _yf("far_wall_at") - road_length
	_build_ground_and_road()  # solid ground, road and shoulder + the M1 surface
	_build_scenery()  # a few trees; no solid barriers in the yard
	if _roadside_on():
		_build_env_roadside()
	if _shops_on():
		var styles: Array = Config.value("env_yard", "shop_style")
		for i in _shops.size():
			if D40Yard.on():
				D40Yard.shop(self, int(styles[i % styles.size()]), float(_shops[i]), _yf("shop_counter_side"))
				continue
			_build_shop_front(int(styles[i % styles.size()]), float(_shops[i]), _yf("shop_counter_side"))
		_flush_roadside("EnvShops")
	if bool(Config.value("env_props", "enabled")):
		_build_env_props()
	_build_yard_ends()
	if _yard_backs_on():
		_build_yard_backs()  # Draft 11
	if D40Yard.on():
		D40Yard.around(self)
	_kit.flush(self)  # Draft 27
	_trees.flush(self)
	_solid.flush(self, Config.value("road", "shop_positions"), yard_mode)


## Yard mode: a few poles just behind the left wall and trees behind both
## walls, none in front of the shops.
func _build_yard_props(rng: RandomNumberGenerator) -> void:
	var wall_edge := road_width / 2.0 + clear_strip_width + _rf("wall_offset") + _rf("wall_thickness")
	var pole_s := _yf("shop_wall_side") + _rf("wall_thickness") + 0.8
	var top := _pf("pole_height")
	var p := 20.0
	var last := -1.0
	while p < road_length:
		if not _near_yard_shop(p, 6.0) and absf(p - _yf("entrance_at")) > _yf("stub_half_width") + 3.0:
			_rs_box("pole", p - 0.12, p + 0.12, pole_s - 0.12, pole_s + 0.12, -0.02, top)
			_solid.stand(_place(p, pole_s, 0.0), Vector3(0.28, 3.0, 0.28))
			_rs_box("pole", p - 0.06, p + 0.06, pole_s - 0.8, pole_s + 0.8, top - 0.5, top - 0.38)
			if last >= 0.0 and p - last < 45.0:
				for o in [-0.7, 0.0, 0.7]:
					_rs_box("wire", last, p, pole_s + o - 0.015, pole_s + o + 0.015, top - 0.27, top - 0.24)
			last = p
		else:
			last = -1.0
		p += _pf("pole_every")
	for side_sign in [1.0, -1.0]:
		var t := rng.randf_range(5.0, 20.0)
		while t < road_length:
			if side_sign < 0.0:
				_big_tree(rng, t, -(wall_edge + rng.randf_range(1.5, 3.0)))
			elif not _near_yard_shop(t, 7.0) and absf(t - _yf("entrance_at")) > 8.0:
				_big_tree(rng, t, pole_s + rng.randf_range(1.5, 3.0))
			t += rng.randf_range(30.0, 60.0)


func _near_yard_shop(d: float, margin: float) -> bool:
	for s in _shops:
		if absf(d - float(s)) < 4.0 + margin:
			return true
	return false


## Yard mode: the entrance lane and the end walls. The lane comes in from the
## shop side (the side facing the main road) between two shops, through the
## wall behind the shops, and opens onto the clear fight strip in front of
## them. A plain wall closes the near end; the far end has a gap across the
## road for the police (Draft 10 Y4). No collision: the yard ground is the floor.
func _build_yard_ends() -> void:
	var e := _yf("entrance_at")
	var hw := _yf("stub_half_width")
	var w_in := _yf("shop_wall_side")
	var w_out := w_in + _rf("wall_thickness")
	var stub := _yf("stub_length")
	var foot := road_width / 2.0 + shoulder_width + _rf("kerb_width") + _rf("footpath_width")
	var t := 0.25
	_rs_rect("lane_dust", e - hw - 1.5, e + hw + 1.5, foot, w_in, 0.017)
	_rs_rect("lane_dust", e - hw, e + hw, w_in, w_out + stub, 0.02)
	if D27Road.on():
		_lane_tar(e, foot, w_out + stub, hw - 0.2, 0.022)
	else:
		_rs_rect("lane_asphalt", e - 1.6, e + 1.6, foot, w_out + stub, 0.022)
	_tall_wall(e - hw - t, e - hw, w_out, w_out + stub)
	_tall_wall(e + hw, e + hw + t, w_out, w_out + stub)
	_tall_wall(e - hw - t, e + hw + t, w_out + stub, w_out + stub + t)
	var right := road_width / 2.0 + clear_strip_width + _rf("wall_offset") + _rf("wall_thickness")
	if _loop_on():  # Draft 11: a gap for the loop road and its footpaths
		var edge := road_width / 2.0 + _rf("kerb_width") + _rf("footpath_width") + 0.2
		_tall_wall(-t, 0.0, -right, -edge)
		_tall_wall(-t, 0.0, edge + shoulder_width, w_out)
	else:
		_tall_wall(-t, 0.0, -right, w_out)
	var far := _yf("far_wall_at")
	var g := _yf("far_gap") / 2.0
	_tall_wall(far, far + t, -right, -g)
	_tall_wall(far, far + t, g, w_out)
	_flush_roadside("EnvYardEnds")


# --- Draft 11 F1: street frontage ([env_frontage]) -----------------------------
# A continuous row of 2-4 storey shops and houses on the left side, facade at
# [env_frontage] facade_side, modelled on the designer's street photos: pastel
# walls, floor bands, a ground-floor shop (dark opening, rolled-up or closed
# shutter, plain signboard, striped awning, hanging goods) or a house (door,
# windows, low front wall and gate), upper windows with chajjas, balconies,
# AC units, a roof parapet and a black water tank. Clear of the shops, lanes
# and the road past end_at. Merged per colour per chunk (_rs_* helpers); one
# StaticBody per continuous run (front wall + two end walls) is the only
# collision.

func _frontage_on() -> bool:
	return not yard_mode and Config.has_value("env_frontage", "enabled") \
			and bool(Config.value("env_frontage", "enabled"))


func _frf(key: String) -> float:
	return float(Config.value("env_frontage", key))


## Metres kept free of buildings each side of the shop at `s`.
func _shop_clear(s: float) -> float:
	if not yard_mode and D18SuitShop.on() and is_equal_approx(s, float((Config.value("road", "shop_positions") as Array)[0])):
		return maxf(_frf("shop_clear"), D18SuitShop.half_clear())
	return _frf("shop_clear")


## True if distance `d` is within a shop's or lane's clear zone (+ extra m).
func _fr_clear(d: float, extra: float) -> bool:
	for s in _shops:
		if absf(d - float(s)) < _shop_clear(float(s)) + extra:
			return true
	for l in _lanes:
		if absf(d - float(l)) < _frf("lane_clear") + extra:
			return true
	return false


## The continuous stretches [a, b] where buildings stand.
func _frontage_runs() -> Array:
	var cuts: Array = []
	for s in _shops:
		cuts.append(Vector2(float(s) - _shop_clear(float(s)), float(s) + _shop_clear(float(s))))
	for l in _lanes:
		cuts.append(Vector2(float(l) - _frf("lane_clear"), float(l) + _frf("lane_clear")))
	cuts.append_array(_big_sites())  # Draft 11 F2: showrooms and the mall
	cuts.sort_custom(func(x: Vector2, y: Vector2) -> bool: return x.x < y.x)
	var runs: Array = []
	var a := _frf("start_at")
	var end := _frf("end_at")
	for c: Vector2 in cuts:
		if c.x > a:
			runs.append(Vector2(a, minf(c.x, end)))
		a = maxf(a, c.y)
		if a >= end:
			break
	if a < end:
		runs.append(Vector2(a, end))
	return runs.filter(func(r: Vector2) -> bool: return r.y - r.x >= 3.0)


func _build_env_frontage() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Config.value("env_frontage", "seed"))
	_fr_register_colors()
	var f0 := _frf("facade_side")
	var depth := _frf("depth")
	var widths: Array = Config.value("env_frontage", "widths")
	var n_walls: int = (Config.value("env_frontage", "wall_colors") as Array).size()
	var outer := road_width / 2.0 + shoulder_width
	var fp_out := outer + _rf("kerb_width") + _rf("footpath_width")  # footpath's outer edge

	# Paved apron from the footpath to the facade (lanes keep their dust track).
	var hw := _yf("lane_width") / 2.0 if _yard_on() else 0.0
	var cuts: Array = []
	for l in _lanes:
		cuts.append(float(l))
	var a0 := _frf("start_at") - 10.0
	var hotel := Vector2(D27Hotel.at() - float(D27Hotel.v("half")), D27Hotel.at() + float(D27Hotel.v("half"))) if D27Hotel.on() else Vector2(-1, -1)
	if D27Hotel.on():  # Draft 27: its own granite there
		_rs_rect("footpath", a0, hotel.x, fp_out, f0, 0.012)
		a0 = hotel.y
	for l: float in cuts:
		_rs_rect("footpath", a0, l - hw, fp_out, f0, 0.012)
		a0 = l + hw
	_rs_rect("footpath", a0, _frf("end_at") + 10.0, fp_out, f0, 0.012)

	if D18Stops.on() and D26Toilet.on() and bool(Config.value("d26_toilet", "lonely")):  # Draft 26: dry dust, no grass
		var at := float(_shops[D18Stops.TOILET])
		_rs_colors["lonely_dust"] = Config.value("d26_toilet", "dust")
		_rs_rect("lonely_dust", at - float(Config.value("d26_toilet", "lonely_before")), at + float(Config.value("d26_toilet", "lonely_after")), f0, road_width / 2.0 + clear_strip_width + _rf("wall_offset"), 0.008)

	# Buildings, run by run, no two neighbours alike.
	var prev_c := -1
	var prev_n := -1
	var count := 0
	for r: Vector2 in _frontage_runs():
		var x := r.x
		while r.y - x > 0.01:
			var rem := r.y - x
			var w: float = float(widths[rng.randi() % widths.size()])
			if rem <= 13.0:
				w = rem
			elif rem - w < 6.0:
				w = rem - 6.0
			var c := rng.randi() % n_walls
			if c == prev_c:
				c = (c + 1 + rng.randi() % (n_walls - 1)) % n_walls
			var n := rng.randi_range(int(_frf("storeys_min")), int(_frf("storeys_max")))
			if n == prev_n:
				n = rng.randi_range(int(_frf("storeys_min")), int(_frf("storeys_max")))
			_left_out = _lonely(x, x + w) or D27Hotel.touches(x, x + w)  # Draft 26, 27
			if not _left_out and D27Kit.near(x, x + w):
				_kit.house(self, rng, x, x + w, n, c, f0, f0 + depth)  # Draft 27
			else:
				_fr_building(rng, x, x + w, n, c, f0, f0 + depth)
			_left_out = false
			if D27Hotel.touches(x, x + w):  # a narrower house beside the hotel's plot
				var own := RandomNumberGenerator.new()
				own.seed = int(x * 10.0)
				for part: Vector2 in [Vector2(x, hotel.x), Vector2(hotel.y, x + w)]:
					if part.y - part.x >= 3.0:
						if D27Kit.whole():
							_kit.house(self, own, part.x, part.y, n, c, f0, f0 + depth)
						else:
							_fr_building(own, part.x, part.y, n, c, f0, f0 + depth)
			prev_c = c
			prev_n = n
			x += w
			count += 1
		if D27Hotel.touches(r.x, r.y):
			for part: Vector2 in [Vector2(r.x, hotel.x), Vector2(hotel.y, r.y)]:
				if part.y - part.x > 1.0:
					_fr_collision(part.x, part.y, f0, depth)
		else:
			_fr_collision(r.x, r.y, f0, depth)

	# Shade trees on the pavement; scooters at the kerb.
	var t := _frf("start_at") + rng.randf_range(20.0, 60.0)
	while t < _frf("end_at"):
		if not _fr_clear(t, 4.0):
			_big_tree(rng, t, _frf("tree_side"))
		t += rng.randf_range(_frf("tree_gap_min"), _frf("tree_gap_max"))
	var bike_colors: Array = Config.value("env_props", "bike_colors")
	var left_fp := outer + _rf("kerb_width") + _rf("footpath_width") / 2.0
	var g := _frf("start_at") + rng.randf_range(10.0, 30.0)
	while g < _frf("end_at") - 5.0:
		var k_n := rng.randi_range(2, 4)
		if not _fr_clear(g, 2.0) and not _fr_clear(g + k_n * 0.9, 2.0):
			for k in k_n:
				_parked_bike(rng, bike_colors, g + k * 0.9, left_fp, -PI / 2.0 + rng.randf_range(-0.2, 0.2))
		g += rng.randf_range(_frf("bike_gap_min"), _frf("bike_gap_max"))
	_kit.flush(self)
	_flush_roadside("EnvFrontage")


## One building from distance d0 to d1, `storeys` high, wall colour index `c`,
## front face f0, back f1.
func _fr_building(rng: RandomNumberGenerator, d0: float, d1: float, storeys: int, c: int, f0: float, f1: float) -> void:
	var wk := "fr_wall_%d" % c
	var gf := float(Config.value("env_shops", "ground_floor_height"))
	var fh := float(Config.value("env_shops", "floor_height"))
	var top := gf + (storeys - 1) * fh
	var w := d1 - d0
	var mid := (d0 + d1) / 2.0

	# Body, floor bands, roof parapet.
	_rs_box(wk, d0, d1, f0, f1, -0.02, top)
	for n in range(1, storeys):
		var y := gf + (n - 1) * fh
		_rs_box("fr_band", d0, d1, f0 - 0.1, f0, y - 0.14, y)
	_rs_box("fr_trim", d0, d1, f0 - 0.08, f0 + 0.2, top, top + 0.9)
	_rs_box("fr_trim", d0, d0 + 0.2, f0, f1, top, top + 0.9)
	_rs_box("fr_trim", d1 - 0.2, d1, f0, f1, top, top + 0.9)
	_rs_box("fr_trim", d0, d1, f1 - 0.2, f1, top, top + 0.9)

	# Ground floor: a shop or a house.
	if rng.randf() < _frf("shop_chance"):
		var closed := rng.randf() < _frf("closed_chance")
		_rs_box("m3_plinth", d0, d1, f0 - 0.6, f0, -0.02, 0.18)  # step
		var bays := 1 if w < 9.0 else 2
		var bw := w / bays
		for b in bays:
			var o0 := d0 + b * bw + 0.35
			var o1 := d0 + (b + 1) * bw - 0.35
			_rs_box("m3_interior", o0, o1, f0 - 0.02, f0, 0.18, 3.2)
			var low := 0.18 if closed or rng.randf() < 0.15 else rng.randf_range(2.7, 3.05)
			_rs_box("m3_shutter", o0 - 0.08, o1 + 0.08, f0 - 0.14, f0 - 0.02, low, 3.3)
			if low > 1.0 and rng.randf() < _frf("hanging_chance"):  # hanging goods
				var h := o0 + 0.3
				var k := 0
				while h < o1 - 0.3:
					_rs_box("fr_pk_%d" % (rng.randi() % 4), h - 0.05, h + 0.05, f0 - 0.4, f0 - 0.34, 2.0 + rng.randf_range(0.0, 0.4), 2.9)
					h += rng.randf_range(0.2, 0.45)
					k += 1
		var si := rng.randi() % (Config.value("env_frontage", "sign_colors") as Array).size()
		_rs_box("fr_sign_%d" % si, d0 + 0.25, d1 - 0.25, f0 - 0.18, f0, 3.45, 4.3)
		var bar := (w / 2.0 - 0.5) * rng.randf_range(0.45, 0.75)
		_rs_box("fr_bar_%d" % si, mid - bar, mid + bar, f0 - 0.21, f0 - 0.18, 3.7, 4.05)
		if not closed and rng.randf() < _frf("awning_chance"):
			var ai := rng.randi() % (Config.value("env_frontage", "awning_a_colors") as Array).size()
			var stripe := float(Config.value("env_shops", "stripe_width"))
			var a := d0 + 0.2
			var k2 := 0
			while a < d1 - 0.21:
				var e := minf(a + stripe, d1 - 0.2)
				var key := ("fr_awa_%d" if k2 % 2 == 0 else "fr_awb_%d") % ai
				_awning_strip(key, a, e, f0, f0 - 1.3, 3.35, 2.8)
				_rs_box(key, a, e, f0 - 1.34, f0 - 1.3, 2.55, 2.8)
				a = e
				k2 += 1
	else:
		var door := d0 + rng.randf_range(0.8, maxf(0.9, w - 2.0))
		_rs_box("m3_door", door, door + 1.1, f0 - 0.04, f0, 0.0, 2.3)
		var wd := d0 + 1.2
		while wd < d1 - 1.0:
			if wd + 0.85 < door or wd - 0.85 > door + 1.1:
				_shop_window(wd, f0, -0.2, "fr_frame", "fr_band")
			wd += 2.6
		# Low front wall with a gate opposite the door.
		_rs_box(wk, d0, door - 0.2, f0 - 1.6, f0 - 1.4, -0.02, 1.1)
		_rs_box(wk, door + 1.3, d1, f0 - 1.6, f0 - 1.4, -0.02, 1.1)
		_rs_box("m3_rail", door - 0.2, door + 1.3, f0 - 1.56, f0 - 1.44, 0.1, 1.0)

	# Upper floors: windows with chajjas, a balcony on some, the odd AC unit.
	var balcony := rng.randf() < _frf("balcony_chance")
	var bal_half := minf(w / 2.0 - 0.6, 2.4)
	var count := maxi(1, int(w / 2.8))
	for n in range(1, storeys):
		var fy := gf + (n - 1) * fh
		var this_bal := balcony and (n == 1 or rng.randf() < 0.7)
		if this_bal:
			_rs_box("fr_band", mid - bal_half, mid + bal_half, f0 - 1.0, f0, fy, fy + 0.14)
			_rs_box(wk, mid - bal_half, mid + bal_half, f0 - 1.0, f0 - 0.9, fy + 0.14, fy + 0.95)
			_rs_box(wk, mid - bal_half, mid - bal_half + 0.1, f0 - 1.0, f0, fy + 0.14, fy + 0.95)
			_rs_box(wk, mid + bal_half - 0.1, mid + bal_half, f0 - 1.0, f0, fy + 0.14, fy + 0.95)
			_rs_box("m3_rail", mid - bal_half, mid + bal_half, f0 - 1.0, f0 - 0.92, fy + 0.95, fy + 1.0)
			_rs_box("m3_door", mid - 0.5, mid + 0.5, f0 - 0.03, f0, fy + 0.14, fy + 2.3)
		for k in count:
			var wc := d0 + (k + 0.5) * w / count
			if this_bal and absf(wc - mid) < bal_half + 0.7:
				continue
			_shop_window(wc, f0, fy, "fr_frame", "fr_band")
		if rng.randf() < _frf("ac_chance") / storeys:
			var ad := d0 + 0.3 if rng.randf() < 0.5 else d1 - 0.75
			_rs_box("m3_ac", ad, ad + 0.45, f0 - 0.35, f0, fy + 0.4, fy + 0.95)

	# Water tank on a stand.
	if rng.randf() < _frf("tank_chance") and w >= 5.0:
		var td := rng.randf_range(d0 + 1.0, d1 - 1.0)
		_rs_box("m3_rail", td - 0.7, td + 0.7, f1 - 2.7, f1 - 1.3, top, top + 0.5)
		var tm := CylinderMesh.new()
		tm.top_radius = 0.6
		tm.bottom_radius = 0.65
		tm.height = 1.2
		tm.radial_segments = 10
		tm.rings = 1
		_rs_mesh("m3_tank", td, tm, Transform3D(Basis(), Track.point(td, f1 - 2.0, top + 1.1)))


## One solid wall along the front of a run (sides f0..f0+thickness) and one
## across each end, the same collision layer as the Ground.
func _fr_collision(a: float, b: float, f0: float, depth: float) -> void:
	var t := _frf("wall_thickness")
	var h := 8.0
	var body := StaticBody3D.new()
	body.name = "FrontageWall%d" % int(a)
	add_child(body)
	var pieces := [
		[Vector3(t, h, b - a), Track.point((a + b) / 2.0, f0 + t / 2.0, h / 2.0)],
		[Vector3(depth, h, t), Track.point(a + t / 2.0, f0 + depth / 2.0, h / 2.0)],
		[Vector3(depth, h, t), Track.point(b - t / 2.0, f0 + depth / 2.0, h / 2.0)]]
	for p: Array in pieces:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = p[0]
		shape.shape = box
		shape.position = p[1]
		body.add_child(shape)


## The frontage colour keys (fr_wall_0 ...) for the merged meshes.
func _fr_register_colors() -> void:
	var lists := {"wall_colors": "fr_wall_", "sign_colors": "fr_sign_", "sign_bar_colors": "fr_bar_",
			"awning_a_colors": "fr_awa_", "awning_b_colors": "fr_awb_", "goods_colors": "fr_pk_"}
	for list_key: String in lists:
		var cols: Array = Config.value("env_frontage", list_key)
		for i in cols.size():
			_rs_colors[lists[list_key] + str(i)] = cols[i]
	for k: String in ["trim", "band", "frame"]:
		_rs_colors["fr_" + k] = Config.value("env_frontage", k)
	if Config.has_value("env_frontage_yard", "grime"):
		_rs_colors["fr_grime"] = Config.value("env_frontage_yard", "grime")
		_rs_colors["fr_pipe"] = Config.value("env_frontage_yard", "pipe")


# --- Draft 11: backs of the street buildings, seen from the fight yard -------

func _yard_backs_on() -> bool:
	return yard_mode and Config.has_value("env_frontage", "enabled") \
			and bool(Config.value("env_frontage", "enabled")) \
			and Config.has_value("env_frontage_yard", "enabled") \
			and bool(Config.value("env_frontage_yard", "enabled"))


## A continuous row of building backs behind the yard shops, broken only at
## the entrance lane: plain walls with a damp band, small windows, drain
## pipes, the odd back door and AC unit, parapets and water tanks.
func _build_yard_backs() -> void:
	_fr_register_colors()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Config.value("env_frontage_yard", "seed"))
	var f0 := float(Config.value("env_frontage_yard", "yard_back_side"))
	var f1 := f0 + _frf("depth")
	var e := _yf("entrance_at")
	var clear := float(Config.value("env_frontage_yard", "yard_back_clear"))
	var widths: Array = Config.value("env_frontage", "widths")
	var n_walls: int = (Config.value("env_frontage", "wall_colors") as Array).size()
	var gf := float(Config.value("env_shops", "ground_floor_height"))
	var fh := float(Config.value("env_shops", "floor_height"))
	var prev_c := -1
	var b0 := 0.5 if _loop_on() else -10.0  # (clear of the loop road)
	for r: Vector2 in [Vector2(b0, e - clear), Vector2(e + clear, _yf("far_wall_at") + 10.0)]:
		var x := r.x
		while r.y - x > 0.01:
			var rem := r.y - x
			var w: float = float(widths[rng.randi() % widths.size()])
			if rem <= 13.0:
				w = rem
			elif rem - w < 6.0:
				w = rem - 6.0
			var c := rng.randi() % n_walls
			if c == prev_c:
				c = (c + 1) % n_walls
			prev_c = c
			var storeys := rng.randi_range(int(_frf("storeys_min")), int(_frf("storeys_max")))
			var top := gf + (storeys - 1) * fh
			var d0 := x
			var d1 := x + w
			if D27Kit.near(d0, d1) and D27Kit.whole():  # Draft 27
				_kit.back(self, d0, d1, storeys, c, f0, f1)
				_left_out = true
			_rs_box("fr_wall_%d" % c, d0, d1, f0, f1, -0.02, top)
			_rs_box("fr_grime", d0, d1, f0 - 0.03, f0, -0.02, 0.9)
			_rs_box("fr_trim", d0, d1, f0 - 0.08, f0 + 0.2, top, top + 0.9)
			for n in range(0, storeys):
				var fy := -0.4 if n == 0 else gf + (n - 1) * fh
				var count := maxi(1, int(w / 4.0))
				for k in count:
					if rng.randf() < 0.75:
						_back_window(d0 + (k + 0.5) * w / count + rng.randf_range(-0.6, 0.6), f0, fy)
				if n > 0 and rng.randf() < 0.25:
					var ad := d0 + 0.3 if rng.randf() < 0.5 else d1 - 0.75
					_rs_box("m3_ac", ad, ad + 0.45, f0 - 0.35, f0, fy + 0.4, fy + 0.95)
			var pd := rng.randf_range(d0 + 0.4, d1 - 0.4)
			_rs_box("fr_pipe", pd - 0.06, pd + 0.06, f0 - 0.14, f0 - 0.02, 0.0, top + 0.3)
			if rng.randf() < 0.4:
				var bd := rng.randf_range(d0 + 0.5, d1 - 1.5)
				_rs_box("m3_door", bd, bd + 0.9, f0 - 0.04, f0, 0.0, 2.1)
			if rng.randf() < _frf("tank_chance"):
				var td := rng.randf_range(d0 + 1.0, d1 - 1.0)
				_rs_box("m3_rail", td - 0.7, td + 0.7, f0 + 1.0, f0 + 2.4, top, top + 0.5)
				var tm := CylinderMesh.new()
				tm.top_radius = 0.6
				tm.bottom_radius = 0.65
				tm.height = 1.2
				tm.radial_segments = 10
				tm.rings = 1
				_rs_mesh("m3_tank", td, tm, Transform3D(Basis(), Track.point(td, f0 + 1.7, top + 1.1)))
			_left_out = false
			x += w
		_fr_collision(r.x, r.y, f0, _frf("depth"))
	_flush_roadside("EnvYardBacks")


## A small back window (bathroom/kitchen size) with a thin frame and chajja.
func _back_window(wd: float, f0: float, fy: float) -> void:
	_rs_box("fr_frame", wd - 0.45, wd + 0.45, f0 - 0.05, f0, fy + 1.3, fy + 2.15)
	_rs_box("m3_window", wd - 0.38, wd + 0.38, f0 - 0.06, f0, fy + 1.37, fy + 2.08)
	_rs_box("fr_band", wd - 0.6, wd + 0.6, f0 - 0.4, f0, fy + 2.25, fy + 2.31)


# --- Draft 11: the road loops round into the fight yard ([env_end_turn]) ------
# At [road] length the road, shoulder, kerbs, footpaths and walls bend 90
# degrees left (centre-line radius [env_end_turn] radius), run across to the
# yard, and bend left again into the yard's road (the yard is placed so its
# near end meets that bend). Decoration on a solid ground box; the auto is
# driven round it by LaneRun.

func _loop_on() -> bool:
	return _yard_on() and Config.has_value("env_end_turn", "enabled") \
			and bool(Config.value("env_end_turn", "enabled"))


func _end_bend_on() -> bool:
	return not yard_mode and _loop_on()


func _build_end_bend() -> void:
	var env := _env_on()
	_rs_colors["eb_road"] = _env_color("asphalt") if env else ROAD_COLOR
	_rs_colors["eb_shoulder"] = _env_color("shoulder") if env else SHOULDER_COLOR
	_rs_colors["eb_paint"] = _env_color("paint") if env else LANE_LINE_COLOR
	var cd := road_length  # where the first bend starts
	var rc := float(Config.value("env_end_turn", "radius"))
	var cs2 := _yf("yard_side") - rc  # where the second bend starts (side)
	var cross := cd + rc  # the crossing road's centre line (distance)
	var half := road_width / 2.0
	var outer := half + shoulder_width
	var kw := _rf("kerb_width") if _roadside_on() else 0.0
	var fw := _rf("footpath_width") if _roadside_on() else 0.0
	var wall := half + clear_strip_width + _rf("wall_offset")
	var wt := _rf("wall_thickness")
	# Ground under the crossing road and the yard (a touch below the yard's own).
	_add_box("LoopGround", Vector3(270.0, 0.2, 350.0), Track.point(cd - 95.0, 205.0, -0.13), GROUND_COLOR, true)
	# Bands across the road (left offsets o0..o1 -> radius rc - o): round the
	# first bend, straight across, round the second bend.
	var bands := [["eb_road", -half, half, 0.0], ["eb_shoulder", half, outer, 0.0]]
	if _roadside_on():
		bands.append(["kerb_white", outer, outer + kw, 0.1])
		bands.append(["footpath", outer + kw, outer + kw + fw, 0.012])
		bands.append(["kerb_white", -half - kw, -half, 0.1])
		bands.append(["footpath", -half - kw - fw, -half - kw, 0.012])
	if D27Road.on():
		var long := rc * PI / 2.0
		for way: Array in [D27Road.bend(cd, rc, rc, -PI / 2.0, 0.0, cd), _across(cross, rc, cs2, cd + long), D27Road.bend(cd, cs2, rc, 0.0, PI / 2.0, cd + long + cs2 - rc)]:
			D27Road.surface(self, way, Vector4(half, outer, 0.0, 1.0), 0.021)
			if _roadside_on():
				D27Road.kerb(self, way, outer, 1.0, kw, _rf("kerb_height"), 0.012)
				D27Road.kerb(self, way, -half, -1.0, kw, _rf("kerb_height"), 0.012)
		bands = bands.filter(func(b: Array) -> bool: return b[0] == "footpath")
	for b: Array in bands:
		var o0: float = b[1]
		var o1: float = b[2]
		var h: float = b[3] + 0.021
		_arc_ring(b[0], cd, rc, rc - o1, rc - o0, h, -PI / 2.0, 0.0, 24)
		_rs_rect(b[0], cross - o1, cross - o0, rc, cs2, h)
		_arc_ring(b[0], cd, cs2, rc - o1, rc - o0, h, 0.0, PI / 2.0, 24)
	# Paint: centre dashes and both edge lines.
	for c: Array in [] if D27Road.on() else [[rc, -PI / 2.0], [cs2, 0.0]]:
		for i in 12:
			if i % 2 == 0:
				var t0: float = c[1] + i * PI / 24.0
				_arc_ring("eb_paint", cd, c[0], rc - 0.07, rc + 0.07, 0.033, t0, t0 + PI / 24.0, 1)
		for o: float in [half - 0.25, -half + 0.25]:
			_arc_ring("eb_paint", cd, c[0], rc - o - 0.08, rc - o + 0.08, 0.033, c[1], c[1] + PI / 2.0, 24)
	for o: float in [] if D27Road.on() else [half - 0.25, -half + 0.25]:
		_rs_rect("eb_paint", cross - o - 0.08, cross - o + 0.08, rc, cs2, 0.033)
	var s := rc + 1.0
	while s < cs2 - 3.0 and not D27Road.on():
		_rs_rect("eb_paint", cross - 0.07, cross + 0.07, s, s + 2.5, 0.033)
		s += 6.0
	# Walls: the right compound wall carries on round the outside all the way
	# to the yard's right wall; on the inside a wall runs from the main road's
	# left wall across to the second bend.
	if _roadside_on():
		var ro := rc + wall
		var rwh := _rf("right_wall_height")
		_arc_wall("wall", cd, rc, ro, ro + wt, rwh, -PI / 2.0, 0.0, 24)
		_rs_box("wall", cd + ro, cd + ro + wt, rc, cs2, -0.02, rwh)
		_arc_wall("wall", cd, cs2, ro, ro + wt, rwh, 0.0, PI / 2.0, 24)
		var inner_d := cross - outer - kw - fw - 0.25
		_rs_box("wall", cd, inner_d + wt, wall, wall + wt, -0.02, _rf("wall_height"))
		_rs_box("wall", inner_d, inner_d + wt, wall, cs2, -0.02, _rf("wall_height"))
	_flush_roadside("EnvEndBend")


## Draft 27: the straight crossing road between the two bends, as a way for D27Road.
func _across(cross: float, s0: float, s1: float, along: float) -> Array:
	var way := []
	for i in 5:
		var s := lerpf(s0, s1, i / 4.0)
		way.append([Track.point(cross, s), Track.point(-1.0, 0.0), along + s - s0])
	return way


## Point at angle t (radians, in the distance/side plane) on the circle of
## radius r round (distance cd, side cs).
func _bend_point(cd: float, cs: float, r: float, t: float, h: float) -> Vector3:
	return Track.point(cd + r * cos(t), cs + r * sin(t), h)


## A flat ring piece between radii r0 and r1, angles t0..t1.
func _arc_ring(key: String, cd: float, cs: float, r0: float, r1: float, h: float, t0: float, t1: float, steps: int) -> void:
	for i in steps:
		var a := lerpf(t0, t1, float(i) / steps)
		var b := lerpf(t0, t1, float(i + 1) / steps)
		_rs_quad(key, cd, _bend_point(cd, cs, r0, a, h), _bend_point(cd, cs, r1, a, h),
				_bend_point(cd, cs, r1, b, h), _bend_point(cd, cs, r0, b, h), Vector3.UP)


## A curved wall between radii r0 and r1, height h, angles t0..t1.
func _arc_wall(key: String, cd: float, cs: float, r0: float, r1: float, h: float, t0: float, t1: float, steps: int) -> void:
	var centre := Track.point(cd, cs, 0.0)
	_arc_ring(key, cd, cs, r0, r1, h, t0, t1, steps)
	for i in steps:
		var a := lerpf(t0, t1, float(i) / steps)
		var b := lerpf(t0, t1, float(i + 1) / steps)
		for r: float in [r0, r1]:
			var p0 := _bend_point(cd, cs, r, a, -0.02)
			var p1 := _bend_point(cd, cs, r, b, -0.02)
			var out := (p0 + p1) / 2.0 - centre
			out.y = 0.0
			var n := out.normalized() if r == r1 else -out.normalized()
			_rs_quad(key, cd, p0, p1, p1 + Vector3(0, h + 0.02, 0), p0 + Vector3(0, h + 0.02, 0), n)


# --- Draft 11 F2: showrooms and a mall ([env_frontage_big]) -------------------

func _big_on() -> bool:
	return _frontage_on() and Config.has_value("env_frontage_big", "enabled") \
			and bool(Config.value("env_frontage_big", "enabled"))


func _bf(key: String) -> float:
	return float(Config.value("env_frontage_big", key))


func _bc(key: String) -> Color:
	return Config.value("env_frontage_big", key)


## The [from, to] distances of the big buildings (cut out of the F1 runs).
func _big_sites() -> Array:
	var sites: Array = []
	if not _big_on():
		return sites
	for d in Config.value("env_frontage_big", "showroom_at"):
		sites.append(Vector2(float(d) - _bf("showroom_width") / 2.0, float(d) + _bf("showroom_width") / 2.0))
	sites.append(Vector2(_bf("mall_at") - _bf("mall_width") / 2.0, _bf("mall_at") + _bf("mall_width") / 2.0))
	return sites


func _build_big_sites() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Config.value("env_frontage_big", "seed"))
	for k: String in ["board", "glass", "mullion", "forecourt", "mall_cladding", "mall_band", "mall_board", "mall_rail"]:
		_rs_colors["bg_" + k] = _bc(k)
	var shows: Array = Config.value("env_frontage_big", "showroom_at")
	for i in shows.size():
		_build_showroom(rng, i, float(shows[i]))
	_build_mall(rng)
	_flush_roadside("EnvBigSites")


## A glass-front showroom: two storeys of glass with mullions, a cladding band
## on top with a board (Kannada above English), a forecourt with cars or bikes.
func _build_showroom(rng: RandomNumberGenerator, i: int, d: float) -> void:
	var clad: Array = Config.value("env_frontage_big", "showroom_cladding")
	var ck := "bg_clad_%d" % i
	_rs_colors[ck] = clad[i % clad.size()]
	var w := _bf("showroom_width")
	var d0 := d - w / 2.0
	var d1 := d + w / 2.0
	var f0 := _bf("showroom_facade")
	var f1 := _bf("showroom_back")
	var h := _bf("showroom_height")
	var fp := _frf("facade_side")
	var fp_out := road_width / 2.0 + shoulder_width + _rf("kerb_width") + _rf("footpath_width")
	# Forecourt from the footpath to the glass, and a step.
	_rs_rect("bg_forecourt", d0, d1, fp_out, f0, 0.014)
	_rs_box("m3_plinth", d0, d1, f0 - 0.8, f0, -0.02, 0.25)
	# Body: glass front for two floors, cladding above and on the sides.
	_rs_box(ck, d0, d1, f0, f1, -0.02, h)
	_rs_box("bg_glass", d0 + 0.3, d1 - 0.3, f0 - 0.05, f0, 0.25, 6.4)
	var m := d0 + 0.3
	while m <= d1 - 0.29:
		_rs_box("bg_mullion", m - 0.06, m + 0.06, f0 - 0.1, f0, 0.25, 6.4)
		m += 2.6
	_rs_box("bg_mullion", d0 + 0.3, d1 - 0.3, f0 - 0.12, f0, 3.3, 3.45)  # floor line
	_rs_box(ck, d0, d1, f0 - 0.4, f0, 6.4, h)  # the cladding band sticks out
	_rs_box("fr_trim", d0 - 0.1, d1 + 0.1, f0 - 0.5, f0 + 0.2, h, h + 0.3)
	# Board on the band.
	_rs_box("bg_board", d - w * 0.32, d + w * 0.32, f0 - 0.48, f0 - 0.4, 6.9, 8.6)
	var tc := _bc("board_text")
	var names_kn: Array = Config.value("env_frontage_big", "showroom_names_kn")
	var names_en: Array = Config.value("env_frontage_big", "showroom_names_en")
	_sign_label(str(names_kn[i % names_kn.size()]), Track.point(d, f0 - 0.5, 8.05), 0.0075, tc, true)
	_sign_label(str(names_en[i % names_en.size()]), Track.point(d, f0 - 0.5, 7.3), 0.0062, tc, false)
	# The forecourt: cars nose-in, or rows of bikes.
	var what: Array = Config.value("env_frontage_big", "showroom_forecourt")
	if str(what[i % what.size()]) == "cars":
		var cols: Array = Config.value("env_traffic", "car_colors")
		var cd := d0 + 3.5
		while cd < d1 - 2.5:
			if absf(cd - d) > 2.5:  # the doorway stays clear
				var pick := rng.randi()
				var place := _place(cd, f0 - 3.2, PI / 2.0 + rng.randf_range(-0.08, 0.08))
				if D27Traffic.on():  # Draft 27
					var shown := D27Traffic.make(D27Traffic.of(roundi(cd)), D27Traffic.paint(pick), "whole", true)
					shown.transform = place
					add_child(shown, true)
				else:
					_rs_parts(VehicleShapes.car(cols[pick % cols.size()]), place, cd)
			cd += 3.4
	else:
		var bikes: Array = Config.value("env_props", "bike_colors")
		var bd := d0 + 1.5
		while bd < d1 - 1.0:
			if absf(bd - d) > 2.0:
				_parked_bike(rng, bikes, bd, f0 - 2.0, PI / 2.0 + rng.randf_range(-0.2, 0.2))
			bd += 0.95
	_fr_collision(d0, d1, f0, f1 - f0)


## The mall: four floors, a glass ground floor with plain shop panels, banded
## cladding above, a big board with the name, an entrance canopy, a forecourt
## behind a yellow railing with bikes.
func _build_mall(rng: RandomNumberGenerator) -> void:
	var d := _bf("mall_at")
	var w := _bf("mall_width")
	var d0 := d - w / 2.0
	var d1 := d + w / 2.0
	var f0 := _bf("mall_facade")
	var f1 := _bf("mall_back")
	var h := _bf("mall_height")
	var fp_out := road_width / 2.0 + shoulder_width + _rf("kerb_width") + _rf("footpath_width")
	_rs_rect("bg_forecourt", d0, d1, fp_out, f0, 0.014)
	_rs_box("bg_mall_cladding", d0, d1, f0, f1, -0.02, h)
	# Ground floor: glass with shop panels above it.
	_rs_box("bg_glass", d0 + 0.5, d1 - 0.5, f0 - 0.05, f0, 0.2, 4.0)
	var sc: Array = Config.value("env_frontage_big", "mall_shop_colors")
	for k in sc.size():
		_rs_colors["bg_mshop_%d" % k] = sc[k]
	var p := d0 + 0.5
	var k2 := 0
	while p < d1 - 0.6:
		var e := minf(p + rng.randf_range(5.0, 9.0), d1 - 0.5)
		_rs_box("bg_mshop_%d" % (k2 % sc.size()), p + 0.1, e - 0.1, f0 - 0.15, f0, 4.0, 4.9)
		_rs_box("bg_mullion", e - 0.08, e + 0.08, f0 - 0.12, f0, 0.2, 4.9)
		p = e
		k2 += 1
	# Upper floors: bands and dark glass strips.
	for n in 3:
		var y := 5.2 + n * 2.9
		_rs_box("bg_mall_band", d0, d1, f0 - 0.25, f0, y, y + 0.5)
		_rs_box("bg_glass", d0 + 1.0, d1 - 1.0, f0 - 0.06, f0, y + 0.6, y + 2.6)
	# Big board with the name across the top.
	_rs_box("bg_mall_board", d - w * 0.36, d + w * 0.36, f0 - 0.6, f0 - 0.3, h - 3.0, h + 0.8)
	_sign_label(str(Config.value("env_frontage_big", "mall_name_en")), Track.point(d, f0 - 0.65, h - 1.6), 0.02, _bc("mall_letters"), false)
	_sign_label(str(Config.value("env_frontage_big", "mall_name_kn")), Track.point(d, f0 - 0.65, h - 0.1), 0.012, _bc("mall_letters"), true)
	# Entrance canopy and a yellow railing along the forecourt front.
	_rs_box("bg_mall_band", d - 5.0, d + 5.0, f0 - 3.0, f0, 4.0, 4.3)
	for pd: float in [d - 4.8, d + 4.6]:
		_rs_box("bg_mullion", pd, pd + 0.2, f0 - 2.95, f0 - 2.75, 0.0, 4.0)
	var r0 := fp_out + 0.4
	for seg: Vector2 in [Vector2(d0 + 0.5, d - 6.0), Vector2(d + 6.0, d1 - 0.5)]:
		_rs_box("bg_mall_rail", seg.x, seg.y, r0, r0 + 0.06, 0.95, 1.02)
		_rs_box("bg_mall_rail", seg.x, seg.y, r0, r0 + 0.06, 0.5, 0.55)
		var q := seg.x
		while q <= seg.y:
			_rs_box("bg_mall_rail", q - 0.03, q + 0.03, r0, r0 + 0.06, 0.0, 1.02)
			q += 1.5
	var bikes: Array = Config.value("env_props", "bike_colors")
	var bd := d0 + 2.0
	while bd < d1 - 2.0:
		if absf(bd - d) > 6.5:
			_parked_bike(rng, bikes, bd, r0 + 1.4, -PI / 2.0 + rng.randf_range(-0.2, 0.2))
		bd += rng.randf_range(0.9, 1.6)
	_fr_collision(d0, d1, f0, f1 - f0)


# --- Draft 11 F2: apartment skyline ([env_skyline]) ---------------------------

func _skyline_on() -> bool:
	return not yard_mode and Config.has_value("env_skyline", "enabled") \
			and bool(Config.value("env_skyline", "enabled"))


func _skf(key: String) -> float:
	return float(Config.value("env_skyline", key))


func _build_skyline() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Config.value("env_skyline", "seed"))
	var walls: Array = Config.value("env_skyline", "wall_colors")
	for i in walls.size():
		_rs_colors["sk_wall_%d" % i] = walls[i]
	for k: String in ["teal", "white", "window"]:
		_rs_colors["sk_" + k] = Config.value("env_skyline", k)
	# Plain ground under the blocks beyond the main Ground (160 m wide); the left
	# one stops short of the loop's ground. No collision (nobody goes there).
	var far := _skf("side_max") + 40.0
	_add_box("SkylineGroundL", Vector3(far - 80.0, 0.2, 1540.0), Track.point(710.0, (80.0 + far) / 2.0, -0.12), GROUND_COLOR, false)
	_add_box("SkylineGroundR", Vector3(far - 80.0, 0.2, 1870.0), Track.point(875.0, -(80.0 + far) / 2.0, -0.12), GROUND_COLOR, false)
	for side_sign: float in [1.0, -1.0]:
		var end := _skf("left_end") if side_sign > 0.0 else _skf("right_end")
		var d := rng.randf_range(0.0, 40.0)
		while d < end:
			var w := rng.randf_range(_skf("width_min"), _skf("width_max"))
			var dep := rng.randf_range(_skf("depth_min"), _skf("depth_max"))
			var near := rng.randf_range(_skf("side_min"), _skf("side_max"))
			var n := rng.randi_range(int(_skf("storeys_min")), int(_skf("storeys_max")))
			_left_out = side_sign > 0.0 and _lonely(d, d + w)  # Draft 26
			_apartment(d, d + w, near, dep, n, side_sign, "sk_wall_%d" % (rng.randi() % walls.size()), rng)
			_left_out = false
			d += w + rng.randf_range(_skf("gap_min"), _skf("gap_max"))
	_flush_roadside("EnvSkyline")


## One block from d0 to d1; its road face `near` m out on side `sgn` (+1 left,
## -1 right), `dep` deep, n storeys: balconies with white slabs and teal
## fronts, dark window strips, teal corner columns, a stair box and tanks on top.
func _apartment(d0: float, d1: float, near: float, dep: float, n: int, sgn: float, wk: String, rng: RandomNumberGenerator) -> void:
	var fh := _skf("floor_height")
	var h := n * fh
	var f := near * sgn  # road face
	wk = D40Street.tower_paint(self, d0, sgn, wk)
	var b := (near + dep) * sgn
	_rs_box(wk, d0, d1, minf(f, b), maxf(f, b), -0.02, h)
	var out := -sgn  # towards the road
	var w := d1 - d0
	var bal0 := d0 + w * 0.15
	var bal1 := d1 - w * 0.15
	for k in range(1, n):
		var y := k * fh
		var a := f + out * 0.08
		_rs_box("sk_window", d0 + 0.8, d1 - 0.8, minf(f, a), maxf(f, a), y - 2.2, y - 0.8)
		var s1 := f + out * 1.2
		_rs_box("sk_white", bal0, bal1, minf(f, s1), maxf(f, s1), y, y + 0.18)
		var s2 := f + out * 1.12
		var s3 := f + out * 1.2
		_rs_box("sk_teal", bal0, bal1, minf(s2, s3), maxf(s2, s3), y + 0.18, y + 1.0)
	for c: float in [d0, d1 - 0.6]:
		var t := f + out * 0.3
		_rs_box("sk_teal", c, c + 0.6, minf(f, t), maxf(f, t), -0.02, h + 0.6)
	var mid := (d0 + d1) / 2.0 + rng.randf_range(-3.0, 3.0)
	var r0 := f + sgn * 2.0
	var r1 := f + sgn * 6.0
	_rs_box("sk_white", mid - 2.0, mid + 2.0, minf(r0, r1), maxf(r0, r1), h, h + 2.8)
	_rs_box("sk_white", d0, d1, minf(f, b), maxf(f, b), h, h + 0.6)
	D40Street.tower(self, d0, d1, f, b, n, fh, sgn, wk)


# --- Draft 14: hidden floor markers ([env_road] hide_markers) ------------------
# The yellow stop-zone boxes, the talk stripes, the start line and the 50 m
# posts are still built (no collision, nothing reads them) but not shown.

func _hide_markers() -> void:
	if not (Config.has_value("env_road", "hide_markers") and bool(Config.value("env_road", "hide_markers"))):
		return
	for child in get_children():
		var n := String(child.name)
		if child is Node3D and (n == "StartLine" or n.begins_with("StopZone") or n.begins_with("Talk") \
				or (n.begins_with("Post") and n.substr(4).is_valid_int())):
			(child as Node3D).visible = false
