extends Node3D
## Draft 9: the Bengaluru-style auto look (reference photo: the shops street,
## green body, yellow canopy, black trim). Put this node as a child of an
## auto_rickshaw.tscn instance: it hides the old box meshes and shows one
## merged mesh in their place. Collision, seats, wheels and the driving script
## are untouched. A child node, so the parked reinforcement autos (whose own
## script is removed) get the look too.
##
## Colours and the switch are in [env_auto] in data/draft4.cfg.
## All parts are built once and the finished mesh is shared by every auto.
##
## Directions: the auto's front is -Z, x is sideways, y is up (as in the scene).

## The old placeholder meshes this look replaces.
const OLD_PARTS := ["Body", "Nose", "Roof", "PillarFrontLeft", "PillarFrontRight", "BackPanel", "Windshield"]

static var _shared_mesh: ArrayMesh
static var _shared_hub: CylinderMesh

var _parts := {}  # colour key -> SurfaceTool (only while building)


func _ready() -> void:
	if not bool(Config.value("env_auto", "enabled")):
		return
	var auto := get_parent()
	for part: String in OLD_PARTS:
		var n := auto.get_node_or_null(part) as Node3D
		if n:
			n.visible = false
	if D27Traffic.on():  # Draft 27: the realistic auto
		D27Traffic.dress_auto(auto, self)
		return
	if _shared_mesh == null:
		_shared_mesh = _build()
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _shared_mesh
	add_child(body)
	_add_hubs(auto)


## The finished auto body mesh (built once, shared), for prop and traffic autos
## that have no collision or seats (Draft 9 M4).
static func prop_mesh() -> ArrayMesh:
	if _shared_mesh == null:
		var builder = load("res://scripts/vehicle/auto_look.gd").new()
		_shared_mesh = builder._build()
		builder.free()
	return _shared_mesh


# --- building ------------------------------------------------------------------

func _build() -> ArrayMesh:
	var w := 1.3  # body width (the collision box is 1.4)
	var hx := w / 2.0

	# Chassis and floor.
	_box("chassis", Vector3(w, 0.08, 2.5), Vector3(0, 0.42, 0.1))

	# Front cowl over the single front wheel: a green nose, wider at the top.
	_box("green", Vector3(0.62, 0.42, 0.22), Vector3(0, 0.83, -1.3))
	_box("green", Vector3(0.92, 0.22, 0.3), Vector3(0, 1.13, -1.25))
	_box("green", Vector3(0.36, 0.08, 0.5), Vector3(0, 0.64, -1.12))  # front mudguard
	_cyl("light", 0.08, 0.04, Vector3(0, 0.98, -1.42), Vector3.RIGHT)  # headlight
	_box("indicator", Vector3(0.08, 0.06, 0.04), Vector3(-0.38, 1.16, -1.41))
	_box("indicator", Vector3(0.08, 0.06, 0.04), Vector3(0.38, 1.16, -1.41))
	_box("black", Vector3(0.05, 0.35, 0.05), Vector3(0, 0.75, -1.05))  # front fork

	# Dashboard, windscreen in a black frame, handlebar.
	_box("black", Vector3(1.0, 0.1, 0.28), Vector3(0, 1.27, -1.12))
	_box("glass", Vector3(1.04, 0.5, 0.03), Vector3(0, 1.57, -1.22))
	_box("black", Vector3(1.12, 0.04, 0.05), Vector3(0, 1.82, -1.22))
	_box("black", Vector3(0.05, 0.56, 0.05), Vector3(-0.56, 1.56, -1.22))
	_box("black", Vector3(0.05, 0.56, 0.05), Vector3(0.56, 1.56, -1.22))
	_box("black", Vector3(0.05, 0.22, 0.05), Vector3(0, 1.38, -0.92))  # steering column
	_box("black", Vector3(0.72, 0.04, 0.04), Vector3(0, 1.48, -0.9))  # handlebar
	_box("black", Vector3(0.03, 0.18, 0.03), Vector3(-0.66, 1.52, -1.2))  # mirror stalks
	_box("black", Vector3(0.03, 0.18, 0.03), Vector3(0.66, 1.52, -1.2))
	_box("chrome", Vector3(0.14, 0.09, 0.02), Vector3(-0.7, 1.63, -1.2))  # mirrors
	_box("chrome", Vector3(0.14, 0.09, 0.02), Vector3(0.7, 1.63, -1.2))

	# Driver area: low green sills (open sides), seat on a green box.
	for s in [-1.0, 1.0]:
		_box("green", Vector3(0.05, 0.26, 0.95), Vector3(s * (hx - 0.03), 0.58, -0.7))
	_box("green", Vector3(0.5, 0.36, 0.32), Vector3(0, 0.64, -0.5))
	_box("seat", Vector3(0.52, 0.1, 0.36), Vector3(0, 0.87, -0.5))
	_box("black", Vector3(w - 0.1, 0.08, 0.06), Vector3(0, 1.3, -0.22))  # grab bar behind the driver

	# Passenger area: entry gap in front of the bench, green side panels behind.
	for s in [-1.0, 1.0]:
		_box("green", Vector3(0.05, 0.56, 0.95), Vector3(s * (hx - 0.03), 0.73, 0.88))
		_box("green", Vector3(0.24, 0.06, 0.66), Vector3(s * (hx + 0.06), 0.66, 0.8))  # rear mudguards
		_box("yellow", Vector3(0.05, 0.5, 0.95), Vector3(s * (hx - 0.03), 1.58, 0.88))  # canopy side
		_box("black", Vector3(0.07, 0.08, 2.6), Vector3(s * (hx + 0.01), 1.79, 0.05))  # rolled rain flap
		_box("black", Vector3(0.06, 0.9, 0.06), Vector3(s * (hx - 0.02), 1.3, 0.25))  # middle pillar
	_box("green", Vector3(1.18, 0.38, 0.44), Vector3(0, 0.65, 0.68))  # bench base
	_box("seat", Vector3(1.2, 0.11, 0.46), Vector3(0, 0.88, 0.66))  # bench
	_box("seat", Vector3(1.2, 0.46, 0.1), Vector3(0, 1.16, 0.95))  # backrest

	# Back: green lower panel, yellow canopy back with a small window.
	_box("green", Vector3(w, 0.58, 0.05), Vector3(0, 0.73, 1.35))
	_box("yellow", Vector3(w, 0.84, 0.05), Vector3(0, 1.42, 1.35))
	_box("black", Vector3(0.62, 0.2, 0.02), Vector3(0, 1.5, 1.38))  # rear window
	_box("tail", Vector3(0.1, 0.14, 0.03), Vector3(-0.5, 0.82, 1.38))
	_box("tail", Vector3(0.1, 0.14, 0.03), Vector3(0.5, 0.82, 1.38))
	_box("plate", Vector3(0.32, 0.14, 0.02), Vector3(0, 0.64, 1.38))
	_box("chrome", Vector3(1.16, 0.05, 0.06), Vector3(0, 0.5, 1.42))  # bumper

	# Canopy: a yellow roof, stepped to look rounded, with a band over the screen.
	_box("yellow", Vector3(w + 0.08, 0.05, 2.62), Vector3(0, 1.85, 0.05))
	_box("yellow", Vector3(1.08, 0.05, 2.56), Vector3(0, 1.9, 0.05))
	_box("yellow", Vector3(0.72, 0.04, 2.5), Vector3(0, 1.94, 0.05))
	_box("yellow", Vector3(w + 0.04, 0.1, 0.08), Vector3(0, 1.78, -1.24))

	var mesh := ArrayMesh.new()
	for key: String in _parts:
		var st: SurfaceTool = _parts[key]
		st.generate_normals()
		mesh = st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _material(key))
	_parts.clear()
	return mesh


## A box `size` centred at `at`, added to colour `key`'s surface.
func _box(key: String, size: Vector3, at: Vector3) -> void:
	var m := BoxMesh.new()
	m.size = size
	_tool(key).append_from(m, 0, Transform3D(Basis(), at))


## A short cylinder (`radius`, `length`) at `at`, its axis turned about `turn_axis`
## by 90 degrees (Vector3.RIGHT points it forward along Z).
func _cyl(key: String, radius: float, length: float, at: Vector3, turn_axis: Vector3) -> void:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = length
	m.radial_segments = 12
	_tool(key).append_from(m, 0, Transform3D(Basis(turn_axis, PI / 2.0), at))


func _tool(key: String) -> SurfaceTool:
	if not _parts.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[key] = st
	return _parts[key]


static var _materials := {}

static func _material(key: String) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key]
	var color: Color = Config.value("env_auto", key)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if key == "light" or key == "tail" or key == "indicator":
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.4
	D19Look.surface(mat, {"yellow": "canvas", "black": "rubber", "seat": "rubber", "chassis": "rubber", "green": "paint", "chrome": "paint"}.get(key, ""))  # Draft 19 M7
	_materials[key] = mat
	return mat


## Grey hub caps on each wheel (children of the wheel, so they spin with it).
func _add_hubs(auto: Node) -> void:
	var wheels := auto.get_node_or_null("Wheels")
	if wheels == null:
		return
	if _shared_hub == null:
		_shared_hub = CylinderMesh.new()
		_shared_hub.top_radius = float(Config.value("env_auto", "hub_radius"))
		_shared_hub.bottom_radius = _shared_hub.top_radius
		_shared_hub.height = 0.22
		_shared_hub.radial_segments = 10
		_shared_hub.material = _material("chrome")
	for wheel: Node in wheels.get_children():
		var hub := MeshInstance3D.new()
		hub.name = "Hub"
		hub.mesh = _shared_hub
		wheel.add_child(hub)
