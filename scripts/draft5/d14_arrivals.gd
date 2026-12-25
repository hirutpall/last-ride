class_name D14Arrivals
extends Node3D
## Draft 14 U2: the yard arrivals ([arrivals] in data/draft4.cfg). Only in the
## fight yard, and only with [arrivals] enabled:
##  - D4Reinforcements still brings Drivers B to F in five autos when Driver
##    A's call ends; three park as before and bring one NPC each; the other
##    two (block_spots, set here) swing ACROSS the middle of the road on the
##    entrance side, block_distance m from the fight: outside the 13 m
##    bystander ring and out of the police's way (they come in from the far
##    end and stop past the fight);
##  - when the autos have parked, two cars (VehicleShapes.car, a simple box
##    collider like the autos') drive up from the entrance in the two lanes,
##    stop car_gap m short of the blocking autos, honk 2-3 times (honk_car)
##    and their NPCs get out and walk to the bystander spots
##    (D5Crowd.arrive_one_from). The crowd keeps two places for them.
## NPC logic, joining, the backup call, allies, pulling and every [d4_*] to
## [d7_*] number are unchanged.

var reinforcements: D4Reinforcements
var crowd: D5Crowd
var fight: D4Fight
var road_point := Vector3.ZERO
var road_direction := Vector3.FORWARD
var cars: Array[Node3D] = []
## For tests: honks played, NPCs out of the cars.
var honks := 0
var npcs_out := 0


## True in the fight yard with [arrivals] enabled.
static func wanted() -> bool:
	if not (Config.has_value("arrivals", "enabled") and bool(Config.value("arrivals", "enabled"))):
		return false
	var tree := Engine.get_main_loop() as SceneTree
	var scene: Node = tree.current_scene if tree else null
	var conf: Variant = scene.get("confrontation") if scene else null
	return conf != null and bool(conf.get("in_yard"))


func _f(key: String) -> float:
	return float(Config.value("arrivals", key))


func begin(r: D4Reinforcements, c: D5Crowd, f: D4Fight, on_road: Vector3, along: Vector3) -> void:
	reinforcements = r
	crowd = c
	fight = f
	road_point = Vector3(on_road.x, 0.0, on_road.z)
	road_direction = Vector3(along.x, 0.0, along.z).normalized()
	var side := road_direction.cross(Vector3.UP)
	var across := Basis(Vector3.UP, atan2(-side.x, -side.z))
	var centre := road_point - road_direction * _f("block_distance")
	r.block_spots = [Transform3D(across, centre + side * _f("block_lateral")),
			Transform3D(across, centre - side * _f("block_lateral"))]
	c.expected_later = 2
	r.arrived.connect(_send_cars)


## The autos have parked: the two cars drive up behind the blocking autos.
func _send_cars() -> void:
	if reinforcements.blockers.size() != 2:
		crowd.expected_later = 0  # (the debug arrive_now: no blocking autos)
		return
	var side := road_direction.cross(Vector3.UP)
	var stop_along := -_f("block_distance") - 0.9 - _f("car_gap") - 2.05  # half an auto across, the gap, half a car
	var colors: Array = Config.value("arrivals", "car_colors")
	var heading_yaw := atan2(-road_direction.x, -road_direction.z)
	for i in 2:
		var lateral := _f("car_lateral") * (1.0 if i == 0 else -1.0)
		var stop := road_point + road_direction * stop_along + side * lateral
		var car := _make_car(colors[i % colors.size()], i)
		car.global_position = stop - road_direction * _f("cars_start_back")
		car.rotation.y = heading_yaw
		var t := create_tween()
		t.tween_property(car, "global_position", stop, _f("cars_drive_time") + 0.25 * i) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_callback(_honk_then_out.bind(car, i))


func _honk_then_out(car: Node3D, i: int) -> void:
	var count := randi_range(int(_f("honks_min")), int(_f("honks_max")))
	for k in count:
		AudioCues.play("honk_car", 1.0 if i == 0 else 0.85)
		honks += 1
		await get_tree().create_timer(_f("honk_gap")).timeout
	await get_tree().create_timer(_f("npc_out_delay")).timeout
	if fight.over or not is_instance_valid(car):
		return
	crowd.arrive_one_from(car)
	npcs_out += 1


## A parked-style car: the shared car shape and one box collider (like the
## reinforcement autos' StaticBody), no script.
func _make_car(color: Color, i: int) -> Node3D:
	var car := Node3D.new()
	car.name = "ArrivalCar%d" % (i + 1)
	add_child(car)
	var mesh: MeshInstance3D
	if D27Traffic.on():  # Draft 27
		mesh = D27Traffic.make(D27Traffic.of(i), color)
	else:
		mesh = MeshInstance3D.new()
		mesh.mesh = VehicleShapes.to_mesh(VehicleShapes.car(color))
	car.add_child(mesh)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.7, 1.5, 4.1)
	shape.shape = box
	shape.position = Vector3(0, 0.75, 0)
	body.add_child(shape)
	car.add_child(body)
	cars.append(car)
	return car
