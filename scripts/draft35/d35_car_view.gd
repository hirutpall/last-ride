class_name D35CarView
extends MeshInstance3D
## Draft 35: how the SUPER CAR looks: the red supercar of the opening (D27Supercar.night_meshes, made in Blender), its wheels turn
## and steer with the D24Car it hangs in (D24Car.make, D29Car.make: kind "super").

static var _meshes := []

var _wheels: Array[Node3D] = []      # [front left, front right, rear left, rear right]


static func create() -> D35CarView:
	if _meshes.is_empty():
		_meshes = D27Supercar.night_meshes("red")
	var v := D35CarView.new()
	v.mesh = _meshes[0]
	for z: float in [D18Supercar.FRONT_Z, D18Supercar.REAR_Z]:
		for x: float in [-D18Supercar.TRACK, D18Supercar.TRACK]:
			var hub := Node3D.new()
			hub.position = Vector3(x, D18Supercar.WHEEL_R, z)
			hub.rotation.y = PI if x < 0.0 else 0.0
			v.add_child(hub)
			var w := MeshInstance3D.new()
			w.mesh = _meshes[1]
			w.layers = 1 | 4
			hub.add_child(w)
			v._wheels.append(w)
	return v


func _process(delta: float) -> void:
	var c := get_parent() as D24Car
	if c == null or absf(c.speed) < 0.01 and absf(c.steer) < 0.01:
		return
	for i in 4:
		_wheels[i].rotation.x += c.speed * delta / D18Supercar.WHEEL_R * (1.0 if i % 2 == 0 else -1.0)
		if i < 2:
			(_wheels[i].get_parent() as Node3D).rotation.y = -c.steer * 0.42 + (PI if i == 0 else 0.0)
