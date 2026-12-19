extends Node3D
## Draft 9 M4: background traffic on the far carriageway behind the right wall
## (never on the fight road). Buses, painted lorries, cars and autos drive
## both ways at steady speeds and wrap round at the ends. Each kind of
## vehicle shares one mesh. Numbers in [env_traffic] in data/draft4.cfg.

var _vehicles: Array = []  # [node, distance, speed, direction]
var _length := 0.0


func _ready() -> void:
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
