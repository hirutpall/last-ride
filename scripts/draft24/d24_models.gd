class_name D24Models
extends RefCounted
## Draft 24: the vehicles of the island, each one mesh with one material (shaders/d24_town.gdshader, local = 1), so a
## parked car costs one draw call. Front = -Z, wheels on y = 0. The auto is the one of the ride (AutoLook), scooter,
## motorbike, car and lorry come from VehicleShapes with rust and dents added; the jeep is made here.

static var _meshes := {}
static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/d24_town.gdshader")
		_mat.set_shader_parameter("local", 1.0)
	return _mat


static func mesh(kind: String, colour: Color) -> ArrayMesh:
	var key := kind + str(colour)
	if _meshes.has(key):
		return _meshes[key]
	var b := D24Boxes.new()
	b.paint = {"body": Color(colour, D24Boxes.PLAIN), "dark": Color(0.05, 0.05, 0.055, D24Boxes.PLAIN), "metal": Color(0.34, 0.34, 0.36, D24Boxes.PLAIN), "head": Color(1.0, 0.92, 0.7, D24Boxes.GLOW), "tail": Color(0.6, 0.05, 0.03, D24Boxes.GLOW), "rust": Color(0.26, 0.13, 0.08, D24Boxes.TIN), "stripe": Color(0.75, 0.62, 0.2, D24Boxes.PLAIN), "crate": Color(0.4, 0.3, 0.18, D24Boxes.WOOD), "seat": Color(0.2, 0.14, 0.1, D24Boxes.PLAIN), "glass": Color(0.07, 0.1, 0.13, D24Boxes.PLAIN)}
	match kind:
		"auto", "driver":
			_add(b, load("res://scripts/vehicle/auto_look.gd").prop_mesh())
			_parts(b, VehicleShapes.auto_wheels())
			b.box("head", Vector3(0.13, 0.13, 0.03), Vector3(0, 0.98, -1.45))
			if kind == "driver":  # one knows him again: a blue band, flowers and a picture lamp
				b.box("body", Vector3(1.4, 0.12, 2.3), Vector3(0, 1.72, 0.1))
				for k in 7:
					b.box("stripe" if k % 2 else "tail", Vector3(0.07, 0.07, 0.05), Vector3(-0.42 + k * 0.14, 1.36 - 0.05 * sin(PI * k / 6.0), -1.27))
		"scooter":
			_parts(b, VehicleShapes.scooter(colour))
			b.box("head", Vector3(0.13, 0.08, 0.03), Vector3(0, 1.06, -0.66))
			b.box("tail", Vector3(0.12, 0.06, 0.03), Vector3(0, 0.66, 0.7))
		"motorbike":
			_parts(b, VehicleShapes.motorbike(colour))
			b.box("head", Vector3(0.15, 0.13, 0.03), Vector3(0, 0.98, -0.75))
			b.box("tail", Vector3(0.12, 0.06, 0.03), Vector3(0, 0.7, 0.98))
		"car", "black":
			_parts(b, VehicleShapes.car(colour))
			for s: float in [-0.76, 0.76]:
				b.box("dark", Vector3(0.05, 0.5, 0.05), Vector3(s, 1.17, 0.25))
				b.box("body", Vector3(0.12, 0.1, 0.16), Vector3(s * 1.2, 0.98, -0.75))
				b.box("metal", Vector3(0.04, 0.05, 0.2), Vector3(s * 1.13, 0.78, 0.2))
			for z: float in [-2.08, 2.08]:
				b.box("metal" if kind == "black" else "rust", Vector3(1.72, 0.16, 0.12), Vector3(0, 0.42, z))
			b.box("dark", Vector3(0.9, 0.14, 0.05), Vector3(0, 0.58, -2.06))
			if kind == "car":
				b.box("rust", Vector3(0.5, 0.3, 0.02), Vector3(-0.862, 0.55, 1.0), Basis(Vector3.UP, PI / 2))
		"jeep":
			b.box("body", Vector3(1.6, 0.42, 3.4), Vector3(0, 0.72, 0))
			b.box("body", Vector3(1.24, 0.24, 1.1), Vector3(0, 1.0, -1.15))
			for s: float in [-1.0, 1.0]:
				b.box("body", Vector3(0.36, 0.08, 0.9), Vector3(s * 0.74, 0.86, -1.15))
				b.box("body", Vector3(0.36, 0.08, 0.9), Vector3(s * 0.74, 0.96, 1.05))
				b.box("body", Vector3(0.07, 0.3, 1.1), Vector3(s * 0.77, 1.05, 1.1))
				b.box("dark", Vector3(0.05, 0.62, 0.05), Vector3(s * 0.7, 1.35, -0.62), Basis(Vector3.RIGHT, 0.2))
				b.box("dark", Vector3(0.06, 0.95, 0.06), Vector3(s * 0.7, 1.4, 0.55))
				b.box("head", Vector3(0.2, 0.2, 0.04), Vector3(s * 0.48, 1.0, -1.71))
				b.box("tail", Vector3(0.12, 0.12, 0.04), Vector3(s * 0.66, 0.8, 1.71))
				b.box("seat", Vector3(0.5, 0.12, 0.5), Vector3(s * 0.38, 0.99, 0.0))
				b.box("seat", Vector3(0.5, 0.5, 0.1), Vector3(s * 0.38, 1.25, 0.28))
				for z: float in [-1.1, 1.1]:
					b.cyl("dark", 0.39, 0.26, Vector3(s * 0.74, 0.39, z), "x", 12)
			b.box("dark", Vector3(1.45, 0.05, 0.05), Vector3(0, 1.62, -0.56))
			b.box("dark", Vector3(1.45, 0.06, 0.06), Vector3(0, 1.86, 0.55))
			b.box("seat", Vector3(1.3, 0.12, 0.4), Vector3(0, 0.99, 1.0))
			b.box("dark", Vector3(0.9, 0.3, 0.04), Vector3(0, 0.98, -1.7))
			b.box("metal", Vector3(1.66, 0.14, 0.14), Vector3(0, 0.55, -1.78))
			b.cyl("dark", 0.36, 0.2, Vector3(0, 1.0, 1.82), "z", 12)
		"lorry":
			_parts(b, VehicleShapes.lorry(colour, Color(0.3, 0.17, 0.1)))
			for k in 7:
				b.box("stripe" if k % 2 else "body", Vector3(0.32, 0.18, 0.03), Vector3(-1.0 + k * 0.33, 2.86, -3.77))
	_meshes[key] = b.mesh({"town": material()})
	return _meshes[key]


static func _parts(b: D24Boxes, parts: Array) -> void:
	for p: Array in parts:
		_put(b, (p[1] as PrimitiveMesh).get_mesh_arrays(), p[2], p[0])


static func _add(b: D24Boxes, m: ArrayMesh) -> void:
	for s in m.get_surface_count():
		var mat := m.surface_get_material(s) as StandardMaterial3D
		_put(b, m.surface_get_arrays(s), Transform3D(), mat.albedo_color if mat else Color.GRAY)


static func _put(b: D24Boxes, a: Array, t: Transform3D, c: Color) -> void:
	var from := b._v.size()
	var normal := t.basis.inverse().transposed()
	for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
		b._v.append(t * v)
		b._c.append(Color(c, D24Boxes.PLAIN))
	for v: Vector3 in a[Mesh.ARRAY_NORMAL]:
		b._n.append((normal * v).normalized())
	if a[Mesh.ARRAY_INDEX] == null or (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
		for i in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			b._i.append(from + i)
	else:
		for i: int in a[Mesh.ARRAY_INDEX]:
			b._i.append(from + i)
