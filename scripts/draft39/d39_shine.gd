class_name D39Shine
extends Node3D
## The stone floors of the palace shine a little, as if polished (designer's wish; no puddles): shaders/d27_palace.gdshader `shine`. The lamps nearest to
## the camera are mirrored softly in them: outside only the lamps outside, in a house only its own. On HIGH also the fronts of the houses round the
## courts: one ReflectionProbe that moves to the court one is in (there is room for four, project.godot reflection_count; D28World has three in the halls). Numbers: [d39_shine]; enabled = false = dull floors as before.

const COURTS := [[Vector3(0, 6, 30), Vector3(92, 14, 28)], [Vector3(-35, 6, -12), Vector3(22, 14, 56)], [Vector3(35, 6, -10), Vector3(22, 14, 52)], [Vector3(0, 6, -28), Vector3(48, 14, 16)]]

var palace: D22Palace
var _next := 0.0
var _low := false
var _probe: ReflectionProbe
var _court := -1


static func on() -> bool:
	return D27Place.on() and Config.has_value("d39_shine", "enabled") and bool(Config.value("d39_shine", "enabled"))


static func n_(key: String) -> float:
	return float(Config.value("d39_shine", key))


func _ready() -> void:
	palace = get_parent() as D22Palace
	for k: String in ["pave", "path"]:
		_floor(k).set_shader_parameter("shine", n_("outside"))
	for i in D22Plan.HOUSES.size():
		_floor("floor%d" % i).set_shader_parameter("shine", n_("inside"))
	_low = D19Detail.low()


func _walls(at: Vector3) -> void:
	if _probe:
		_probe.visible = not _low
	if _low or at.y > 9.0:
		return
	for i in COURTS.size():
		var box := AABB(COURTS[i][0] - COURTS[i][1] / 2.0, COURTS[i][1])
		if i == _court or not box.has_point(Vector3(at.x, 1.0, at.z)):
			continue
		_court = i
		if _probe == null:
			_probe = ReflectionProbe.new()
			_probe.update_mode = ReflectionProbe.UPDATE_ONCE
			_probe.box_projection = true
			_probe.interior = true
			_probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
			_probe.max_distance = 60.0
			_probe.intensity = n_("walls")
			add_child(_probe)
		_probe.size = COURTS[i][1]
		_probe.position = COURTS[i][0]
		return


func _floor(k: String) -> ShaderMaterial:
	return palace._mats[k] as ShaderMaterial


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_next = 0.1
	_low = D19Detail.low()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_walls(cam.global_position)
	var at := cam.global_position + cam.global_basis.z * -9.0
	var lists := {}      # house (-1: outside) -> [distance, lamp]
	for l: Dictionary in palace.lamps:
		if l["on"]:
			var d := (l["at"] as Vector3).distance_to(at)
			if d < 60.0:
				(lists.get_or_add(l["house"], []) as Array).append([d, l])
	for i in range(-1, D22Plan.HOUSES.size()):
		if i >= 0 and D22Plan.rect(i).grow(25.0).has_point(Vector2(at.x, at.z)) or i < 0:
			_mirror(["pave", "path"] if i < 0 else ["floor%d" % i], lists.get(i, []))


## The lamps nearest to the camera; the last ones fade, so that none comes or goes at once.
func _mirror(floors: Array, list: Array) -> void:
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var most := int((Config.value("d39_shine", "lamps") as Array)[0 if _low else 1])
	var n := mini(most, list.size())
	var cut: float = list[n][0] if list.size() > n else 70.0
	var places := PackedVector4Array()
	var colors := PackedVector4Array()
	places.resize(8)
	colors.resize(8)
	for i in n:
		var p: Vector3 = list[i][1]["at"]
		var c: Color = list[i][1]["color"]
		places[i] = Vector4(p.x, p.y, p.z, clampf((cut - float(list[i][0])) / 6.0, 0.0, 1.0))
		colors[i] = Vector4(c.r, c.g, c.b, 1.0)
	for k: String in floors:
		var m := _floor(k)
		m.set_shader_parameter("lamps", n)
		m.set_shader_parameter("lamp", places)
		m.set_shader_parameter("lamp_color", colors)
