extends Node3D
## Draft 9 M4: background traffic on the far carriageway behind the right wall
## (never on the fight road). Buses, painted lorries, cars and autos drive
## both ways at steady speeds and wrap round at the ends. Each kind of
## vehicle shares one mesh. Numbers in [env_traffic] in data/draft4.cfg.

var _vehicles: Array = []  # [node, distance, speed, direction]
var _length := 0.0
var main_road := false  # Draft 11: oncoming traffic on the main road ([env_main_traffic])
var _road_length := 0.0
var _loop := false
var _r := 0.0  # bend radius of the traffic lane
var _rc := 0.0
var _lane := 0.0


func _ready() -> void:
	if main_road:
		_ready_main()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Config.value("env_traffic", "seed"))
	_length = float(Config.value("road", "length")) + 120.0
	var lanes: Array = Config.value("env_traffic", "lane_sides")
	var dirs: Array = Config.value("env_traffic", "lane_directions")
	var per_lane := int(Config.value("env_traffic", "per_lane"))
	var kinds: Array = Config.value("env_traffic", "kinds")
	var meshes := {}
	for lane in lanes.size():
		for k in per_lane:
			var kind: String = kinds[rng.randi() % kinds.size()]
			var variant := rng.randi() % 3
			var key := "%s_%d" % [kind, variant]
			if not meshes.has(key):
				meshes[key] = _make_mesh(kind, variant)
			var node := MeshInstance3D.new()
			node.name = key.capitalize().replace(" ", "")
			node.mesh = meshes[key]
			add_child(node)
			var d := (k + rng.randf_range(0.1, 0.9)) * _length / per_lane - 60.0
			var speed := rng.randf_range(float(Config.value("env_traffic", "speed_min")), float(Config.value("env_traffic", "speed_max")))
			if kind == "bus" or kind == "lorry":
				speed *= 0.8
			var v := [node, d, speed, float(dirs[lane]), float(lanes[lane])]
			_vehicles.append(v)
			_place(v)


func _process(delta: float) -> void:
	if main_road:
		for v: Array in _vehicles:
			v[1] -= v[2] * delta
			if v[1] < -60.0:
				v[1] += _length + 60.0
			(v[0] as Node3D).transform = _path(v[1])
		return
	for v: Array in _vehicles:
		v[1] += v[2] * v[3] * delta
		if v[1] > _length - 60.0:
			v[1] -= _length
		elif v[1] < -60.0:
			v[1] += _length
		_place(v)


func _place(v: Array) -> void:
	var node: Node3D = v[0]
	node.position = Track.point(v[1], v[4])
	node.rotation.y = 0.0 if v[3] > 0.0 else PI


func _make_mesh(kind: String, variant: int) -> ArrayMesh:
	var pick := func(list_key: String) -> Color:
		var list: Array = Config.value("env_traffic", list_key)
		return list[variant % list.size()]
	match kind:
		"bus":
			return VehicleShapes.to_mesh(VehicleShapes.bus())
		"lorry":
			return VehicleShapes.to_mesh(VehicleShapes.lorry(pick.call("lorry_cab_colors"), pick.call("lorry_cargo_colors")))
		"auto":
			var body: ArrayMesh = load("res://scripts/vehicle/auto_look.gd").prop_mesh()
			var mesh := VehicleShapes.to_mesh(VehicleShapes.auto_wheels())
			for i in body.get_surface_count():
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, body.surface_get_arrays(i))
				mesh.surface_set_material(mesh.get_surface_count() - 1, body.surface_get_material(i))
			return mesh
		_:
			return VehicleShapes.to_mesh(VehicleShapes.car(pick.call("car_colors")))


# --- Draft 11: oncoming traffic on the main road ------------------------------

func _ready_main() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Config.value("env_main_traffic", "seed"))
	_road_length = float(Config.value("road", "length"))
	_lane = float(Config.value("env_main_traffic", "lane_side"))
	_loop = bool(Config.value("env_yard", "enabled")) and Config.has_value("env_end_turn", "enabled") \
			and bool(Config.value("env_end_turn", "enabled"))
	_length = _road_length
	if _loop:  # round the bend and along the crossing road
		_rc = float(Config.value("env_end_turn", "radius"))
		_r = _rc - _lane
		var cs2 := float(Config.value("env_yard", "yard_side")) - _rc
		_length = _road_length + _r * PI / 2.0 + (cs2 - _rc)
	var kinds: Array = Config.value("env_main_traffic", "kinds")
	var count := int(Config.value("env_main_traffic", "count"))
	var meshes := {}
	for k in count:
		var kind: String = kinds[rng.randi() % kinds.size()]
		var variant := rng.randi() % 3
		var key := "%s_%d" % [kind, variant]
		var node: MeshInstance3D
		if D27Traffic.on():  # Draft 27: realistic vehicles, somebody at the handlebar of the autos
			node = D27Traffic.make(D27Traffic.of(k) if kind == "car" else kind, D27Traffic.paint(k * 3 + variant))
			if kind == "auto":
				for who in (["drive", "ride"] if k % 2 else ["drive"]):
					var sits := D27Traffic.sitter(who, k)
					if sits:
						node.add_child(sits)
				node.add_child(D27Traffic.windscreen())
		else:
			if not meshes.has(key):
				meshes[key] = _make_mesh(kind, variant)
			node = MeshInstance3D.new()
			node.mesh = meshes[key]
		node.name = "Main" + key.capitalize().replace(" ", "")
		add_child(node)
		var t := (k + rng.randf_range(0.1, 0.9)) * (_length + 60.0) / count - 60.0
		var speed := rng.randf_range(float(Config.value("env_main_traffic", "speed_min")), float(Config.value("env_main_traffic", "speed_max")))
		if kind == "bus" or kind == "lorry":
			speed *= 0.8
		_vehicles.append([node, t, speed])
		node.transform = _path(t)


## Where an oncoming vehicle is `t` metres along the traffic lane's path
## (0 = start of the road; past the road's end: round the bend, then along
## the crossing road), facing back towards the start.
func _path(t: float) -> Transform3D:
	if not _loop or t <= _road_length:
		return Transform3D(Basis(Vector3.UP, PI), Track.point(t, _lane))
	var arc := _r * PI / 2.0
	if t <= _road_length + arc:
		var a := (t - _road_length) / _r
		return Transform3D(Basis(Vector3.UP, a + PI), Track.point(_road_length + _r * sin(a), _rc - _r * cos(a)))
	var u := t - _road_length - arc
	return Transform3D(Basis(Vector3.UP, PI / 2.0 + PI), Track.point(_road_length + _r, _rc + u))
