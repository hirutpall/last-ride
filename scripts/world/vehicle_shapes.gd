class_name VehicleShapes
## Draft 9 M4: simple vehicle models from boxes and cylinders, modelled on
## the reference photos (scooters and motorbikes parked by the shops, cars,
## a city bus, painted lorries). Used by the parked props (merged into the road
## meshes) and by the background traffic (one shared mesh per kind).
##
## A model is a list of parts: [Color, PrimitiveMesh, Transform3D] in the
## vehicle's own space: front is -Z, x sideways, y up, wheels on y = 0.
## Colours come from [env_props] and [env_traffic] in data/draft4.cfg.


static func _c(section: String, key: String) -> Color:
	return Config.value(section, key)


static func _box(color: Color, size: Vector3, at: Vector3) -> Array:
	var m := BoxMesh.new()
	m.size = size
	return [color, m, Transform3D(Basis(), at)]


## A wheel of `radius` and `width` centred at `at`, its axle along x.
static func _wheel(color: Color, radius: float, width: float, at: Vector3) -> Array:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = width
	m.radial_segments = 10
	m.rings = 1
	return [color, m, Transform3D(Basis(Vector3.BACK, PI / 2.0), at)]


static func scooter(body: Color) -> Array:
	var tyre := _c("env_props", "tyre")
	var dark := _c("env_props", "bike_dark")
	return [
		_wheel(tyre, 0.24, 0.1, Vector3(0, 0.24, -0.62)),
		_wheel(tyre, 0.24, 0.1, Vector3(0, 0.24, 0.62)),
		_box(body, Vector3(0.36, 0.36, 0.78), Vector3(0, 0.56, 0.3)),  # rear cowl
		_box(dark, Vector3(0.3, 0.08, 0.5), Vector3(0, 0.33, -0.15)),  # floorboard
		_box(body, Vector3(0.36, 0.62, 0.12), Vector3(0, 0.62, -0.48)),  # front apron
		_box(body, Vector3(0.18, 0.1, 0.3), Vector3(0, 0.5, -0.62)),  # front mudguard
		_box(dark, Vector3(0.05, 0.4, 0.05), Vector3(0, 0.92, -0.52)),  # steering column
		_box(dark, Vector3(0.62, 0.05, 0.05), Vector3(0, 1.1, -0.52)),  # handlebar
		_box(body, Vector3(0.22, 0.12, 0.1), Vector3(0, 1.06, -0.6)),  # headlight cowl
		_box(dark, Vector3(0.3, 0.09, 0.62), Vector3(0, 0.78, 0.25)),  # seat
	]


static func motorbike(body: Color) -> Array:
	var tyre := _c("env_props", "tyre")
	var dark := _c("env_props", "bike_dark")
	var metal := _c("env_props", "bike_metal")
	return [
		_wheel(tyre, 0.3, 0.1, Vector3(0, 0.3, -0.72)),
		_wheel(tyre, 0.3, 0.12, Vector3(0, 0.3, 0.68)),
		_box(metal, Vector3(0.26, 0.3, 0.42), Vector3(0, 0.5, -0.05)),  # engine
		_box(body, Vector3(0.32, 0.22, 0.48), Vector3(0, 0.88, -0.22)),  # tank
		_box(body, Vector3(0.3, 0.2, 0.3), Vector3(0, 0.72, 0.22)),  # side panel
		_box(dark, Vector3(0.28, 0.09, 0.62), Vector3(0, 0.92, 0.32)),  # seat
		_box(body, Vector3(0.2, 0.06, 0.5), Vector3(0, 0.66, 0.72)),  # rear mudguard
		_box(metal, Vector3(0.05, 0.62, 0.05), Vector3(0, 0.72, -0.66)),  # fork
		_box(dark, Vector3(0.72, 0.05, 0.05), Vector3(0, 1.08, -0.56)),  # handlebar
		_box(metal, Vector3(0.18, 0.16, 0.08), Vector3(0, 0.98, -0.7)),  # headlight
		_box(metal, Vector3(0.08, 0.08, 0.6), Vector3(0.18, 0.38, 0.35)),  # silencer
	]


static func car(body: Color) -> Array:
	var tyre := _c("env_props", "tyre")
	var glass := _c("env_traffic", "glass")
	var parts := [
		_box(body, Vector3(1.7, 0.62, 4.1), Vector3(0, 0.62, 0)),
		_box(glass, Vector3(1.5, 0.48, 2.1), Vector3(0, 1.17, 0.2)),
		_box(body, Vector3(1.52, 0.07, 2.0), Vector3(0, 1.44, 0.22)),
		_box(_c("env_traffic", "head_light"), Vector3(1.4, 0.1, 0.04), Vector3(0, 0.72, -2.06)),
		_box(_c("env_traffic", "tail_light"), Vector3(1.4, 0.1, 0.04), Vector3(0, 0.76, 2.06)),
	]
	for x in [-0.78, 0.78]:
		for z in [-1.3, 1.3]:
			parts.append(_wheel(tyre, 0.32, 0.22, Vector3(x, 0.32, z)))
	return parts


static func bus() -> Array:
	var tyre := _c("env_props", "tyre")
	var glass := _c("env_traffic", "glass")
	var parts := [
		_box(_c("env_traffic", "bus_lower"), Vector3(2.5, 1.15, 10.5), Vector3(0, 0.98, 0)),
		_box(glass, Vector3(2.46, 0.9, 10.3), Vector3(0, 2.0, 0)),
		_box(_c("env_traffic", "bus_upper"), Vector3(2.5, 0.42, 10.5), Vector3(0, 2.66, 0)),
		_box(_c("env_traffic", "bus_stripe"), Vector3(2.52, 0.14, 10.52), Vector3(0, 1.5, 0)),
		_box(_c("env_traffic", "sign_board"), Vector3(1.6, 0.25, 0.04), Vector3(0, 2.62, -5.27)),
		_box(_c("env_traffic", "head_light"), Vector3(2.0, 0.12, 0.04), Vector3(0, 0.7, -5.27)),
	]
	for x in [-1.12, 1.12]:
		for z in [-3.6, 3.4]:
			parts.append(_wheel(tyre, 0.5, 0.3, Vector3(x, 0.5, z)))
	return parts


## A painted Indian lorry: cab, cargo box, chassis.
static func lorry(cab: Color, cargo: Color) -> Array:
	var tyre := _c("env_props", "tyre")
	var dark := _c("env_props", "bike_dark")
	var parts := [
		_box(dark, Vector3(2.0, 0.3, 7.4), Vector3(0, 0.78, 0)),  # chassis
		_box(cab, Vector3(2.3, 1.7, 1.8), Vector3(0, 1.75, -2.85)),  # cab
		_box(_c("env_traffic", "glass"), Vector3(2.1, 0.7, 0.04), Vector3(0, 2.15, -3.76)),  # windscreen
		_box(cab, Vector3(2.32, 0.18, 1.82), Vector3(0, 2.68, -2.85)),  # cab roof
		_box(_c("env_traffic", "head_light"), Vector3(2.0, 0.12, 0.05), Vector3(0, 1.1, -3.77)),
		_box(cargo, Vector3(2.4, 2.1, 5.3), Vector3(0, 2.0, 0.9)),  # cargo body
		_box(cab, Vector3(2.42, 0.2, 5.32), Vector3(0, 3.1, 0.9)),  # its top rim
	]
	for x in [-1.0, 1.0]:
		for z in [-2.9, 1.6, 2.8]:
			parts.append(_wheel(tyre, 0.5, 0.34, Vector3(x, 0.5, z)))
	return parts


## Three wheels for the auto body mesh (AutoLook.prop_mesh) as a prop.
static func auto_wheels() -> Array:
	var tyre := _c("env_props", "tyre")
	return [
		_wheel(tyre, 0.3, 0.2, Vector3(0, 0.3, -1.1)),
		_wheel(tyre, 0.3, 0.2, Vector3(-0.65, 0.3, 0.8)),
		_wheel(tyre, 0.3, 0.2, Vector3(0.65, 0.3, 0.8)),
	]


## One mesh for a whole model (one surface per colour).
static func to_mesh(parts: Array) -> ArrayMesh:
	var tools := {}
	for p: Array in parts:
		var color: Color = p[0]
		if not tools.has(color):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[color] = st
		(tools[color] as SurfaceTool).append_from(p[1], 0, p[2])
	var mesh := ArrayMesh.new()
	for color: Color in tools:
		mesh = (tools[color] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(color))
	return mesh


static var _materials := {}

static func material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		D19Look.surface(m, D19Look.vehicle_kind(color))  # Draft 19 M7
		_materials[color] = m
	return _materials[color]
