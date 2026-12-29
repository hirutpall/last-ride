class_name D36Look
extends Node3D
## Draft 36: how the port looks: surfaces and wet ground (shaders/d36_town.gdshader), haze that drifts in the beams of the lamps (d36_shaft), mist
## over the quay (d36_mist), beams from the ship into the sky; on HIGH also mirrors (ReflectionProbe). The Mobile renderer knows no volumetric fog:
## the beams are cones. `paint` before the port is built, `begin` after it. All numbers: [d36_look]; enabled = false = as in the grey port.

const PROBES := [[Vector3(0, 6, 31), Vector3(30, 14, 60)], [Vector3(0, 7, -36), Vector3(90, 34, 104)], [Vector3(64, 6.5, -34), Vector3(43, 13, 39)], [Vector3(0, 6, 88), Vector3(110, 26, 56)]]

var port: D36Port
var _low := false
var _next := 0.0
var _mist: Array[Node3D] = []
var _probes: Array[Node3D] = []
var _beams: Array[Node3D] = []
var _t := 0.0


static func on() -> bool:
	return Config.has_value("d36_look", "enabled") and bool(Config.value("d36_look", "enabled")) and D27Place.on()


static func l_(key: String) -> float:
	return float(Config.value("d36_look", key))


static func two(key: String) -> float:
	return float((Config.value("d36_look", key) as Array)[0 if D19Detail.low() else 1])


static func paint(m: ShaderMaterial) -> void:
	m.shader = load("res://shaders/d36_town.gdshader")
	m.set_shader_parameter("quay", D36Plan.QUAY)


## Other paints than in grey blocks: concrete, steel, plaster and brick.
static func paints() -> Dictionary:
	var B := D24Boxes
	var stone := 0.96
	return {"g1": Color(0.34, 0.345, 0.355, stone), "g2": Color(0.44, 0.44, 0.44, stone), "g3": Color(0.52, 0.51, 0.49, stone), "ground": Color(0.36, 0.355, 0.35, B.ROOF),
		"hangar": Color(0.24, 0.31, 0.37, B.TIN), "hull": Color(0.7, 0.71, 0.73, B.PLAIN),
		"w1": Color(0.5, 0.44, 0.35, B.PLASTER), "w2": Color(0.4, 0.2, 0.14, B.BRICK), "w3": Color(0.36, 0.42, 0.42, B.PLASTER)}


func begin(p: D36Port) -> void:
	port = p
	var pb: Texture2D = D27Real.picture("p_b")
	var old := p._cones.multimesh.mesh.surface_get_material(0) as ShaderMaterial
	var beam := ShaderMaterial.new()
	beam.shader = load("res://shaders/d36_shaft.gdshader")
	beam.set_shader_parameter("pb", pb)
	beam.set_shader_parameter("strength", float(old.get_shader_parameter("strength")) * l_("beams"))
	beam.set_shader_parameter("soft", 1.8)
	beam.set_shader_parameter("thin", 1.0 if p._soft() else 0.0)
	p._cones.multimesh.mesh.surface_set_material(0, beam)
	for z: float in Config.value("d36_look", "mist_at"):
		var q := QuadMesh.new()
		q.size = Vector2(230, 15)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/d36_mist.gdshader")
		m.set_shader_parameter("pb", pb)
		m.set_shader_parameter("strength", l_("mist"))
		_mist.append(_piece(q, m, Vector3(0, 7.5, z)))
	var up := _cone(l_("sky_far"), 5.5)
	for x: float in [-70.0, -28.0, 22.0, 66.0]:
		var m := beam.duplicate() as ShaderMaterial
		m.set_shader_parameter("strength", l_("sky"))
		_beams.append(_piece(up, m, Vector3(x, 26, -107)))
	for e: Array in PROBES:
		var r := ReflectionProbe.new()
		r.update_mode = ReflectionProbe.UPDATE_ONCE
		r.position = e[0]
		r.size = e[1]
		r.box_projection = true
		r.interior = true
		r.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		r.max_distance = 150.0
		r.intensity = l_("mirrors")
		add_child(r)
		_probes.append(r)
	_level()


func _piece(mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## A beam that goes up and fades.
func _cone(high: float, wide: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var p: Array = []
		for k in 2:
			var a := TAU * (i + k) / 14.0
			var d := Vector3(cos(a), 0, sin(a))
			p.append([d * 0.5, d, 1.0])
			p.append([d * wide + Vector3.UP * high, d, 0.0])
		for j: int in [0, 1, 2, 2, 1, 3]:
			st.set_color(Color(0.7, 0.82, 1.0, p[j][2]))
			st.set_normal(p[j][1])
			st.add_vertex(p[j][0])
	return st.commit()


## LOW or HIGH.
func _level() -> void:
	_low = D19Detail.low()
	for i in _mist.size():
		_mist[i].visible = i < int(two("sheets"))
	for r in _probes:
		r.visible = two("probes") > 0.0
	var m := port._town
	m.set_shader_parameter("wetness", l_("wet"))
	m.set_shader_parameter("mirror", l_("lamps_power"))
	(port._cones.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("mist", two("drift"))


func _process(delta: float) -> void:
	_t += delta
	for i in _beams.size():
		_beams[i].rotation = Vector3(0.35 + 0.22 * sin(_t * 0.09 + i * 1.7), 0, 0.3 * sin(_t * 0.07 + i * 2.3))
	_next -= delta
	if _next > 0.0:
		return
	_next = 0.1
	if _low != D19Detail.low():
		_level()
	_lamps_to_mirror()


## The lamps nearest to the camera; the last ones fade, so that none comes or goes at once.
func _lamps_to_mirror() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.global_position + cam.global_basis.z * -14.0
	var list: Array = []
	for l: Dictionary in port.lamps:
		if l["on"]:
			list.append([(l["at"] as Vector3).distance_to(at), l])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var n := mini(int(two("lamps")), list.size() - 1)
	var cut: float = list[n][0]
	var places := PackedVector4Array()
	var colors := PackedVector4Array()
	for i in 10:
		if i < n:
			var p: Vector3 = list[i][1]["at"]
			var c: Color = list[i][1]["color"]
			places.append(Vector4(p.x, p.y, p.z, clampf((cut - float(list[i][0])) / 9.0, 0.0, 1.0)))
			colors.append(Vector4(c.r, c.g, c.b, 1.0))
		else:
			places.append(Vector4.ZERO)
			colors.append(Vector4.ZERO)
	port._town.set_shader_parameter("lamps", n)
	port._town.set_shader_parameter("lamp", places)
	port._town.set_shader_parameter("lamp_color", colors)
