class_name D29Car
extends D24Car
## Draft 29: a vehicle of Gauhati: those of the island and besides a city bus, a van and an e-rickshaw ("tomtom", of our own design:
## `tomtom`). New: it lies on ramps as they rise (`_tilt`), and the townspeople's keep to their lane, also over the flyovers.
## Kinds: [d29_drive] kinds, over those of [d24_car]. Number plates and boards: Assam (vehicle_signs).

const SPARE := {"erick": "auto", "cycle": "auto", "bus": "lorry", "van": "car"}     # what the kinds of [d24_car] have that these lack

var lane: PackedVector3Array = []
var edge := -1
var dir := 1
var after: Array = []        # Draft 29.8: [edge, dir] of the road into which it turns next
var from := 0.0              # ... and how many metres of that its bend takes
var blocked := 0.0           # seconds it has waited
var _tilt := 0.0
var _from := Vector3.ZERO

static var _tom: Mesh
static var _black: ShaderMaterial
const BLACK := "res://assets/textures/gauhati/auto_black.res"


## Draft 29.1: the autos of Gauhati are black and yellow (those of Bengaluru and the island stay green).
static func black() -> ShaderMaterial:
	if _black == null or _black.get_meta("low") != D19Detail.low():
		_black = D27Traffic.look("auto").duplicate()
		_black.set_shader_parameter("picture", load(BLACK))
		_black.set_shader_parameter("dye", Color.BLACK)      # (this picture has no room for paint: nothing is added)
		_black.set_meta("low", D19Detail.low())
	return _black


func make(what: String, c: Color) -> void:
	kind = what
	colour = c
	var own: Dictionary = Config.value("d29_drive", "kinds")
	var kinds: Dictionary = Config.value("d24_car", "kinds")
	spec = D35Car.spec() if what == "super" else (kinds[SPARE.get(what, what)] as Dictionary).duplicate()
	if own.has(what):
		spec.merge(own[what], true)
	name = what.capitalize()
	collision_layer = D22Palace.LAYER
	collision_mask = D22Palace.LAYER
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(50.0)
	safe_margin = 0.03
	wall_min_slide_angle = 0.05
	var size: Vector3 = spec["size"]
	match what:
		"super":      # Draft 35
			_view = D35CarView.create()
		"erick":
			_view = MeshInstance3D.new()
			_view.mesh = tomtom()
			_view.visibility_range_end = 150.0
		"cycle":
			_view = MeshInstance3D.new()
			_view.mesh = rickshaw(number % 3)
			_view.visibility_range_end = 120.0
		"bus":
			_view = D27Traffic.make("bus", Color.WHITE, "whole", true)
		"van":
			_view = D27Traffic.make("suv", Color(0.8, 0.8, 0.78), "whole", true)
		_:
			_view = D27Traffic.town(what, c, number)
	if _view is D27Traffic:
		if what == "auto" and ResourceLoader.exists(BLACK):
			_view.material_override = black()
		assam(_view)
		_view.visibility_range_end = D29City.pair("car_end")
	_view.layers = 1 | 4
	add_child(_view)
	_box = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size - Vector3(0, 0.25, 0)
	_box.shape = b
	_box.position.y = size.y / 2 + 0.12
	add_child(_box)
	_roll = CollisionShape3D.new()
	var k := CapsuleShape3D.new()
	k.radius = size.x / 2
	k.height = maxf(size.z, size.x + 0.02)
	_roll.shape = k
	_roll.rotation.x = PI / 2
	_roll.position.y = size.x / 2 + 0.06
	_roll.disabled = true
	add_child(_roll)
	set_physics_process(false)


## The plates and boards of Assam instead of those of the ride through Bengaluru (given back when the stage ends: D29Drive).
static func assam(v: GeometryInstance3D) -> void:
	var m := v.material_override as ShaderMaterial
	if m:
		m.set_shader_parameter("signs", load("res://assets/textures/gauhati/vehicle_signs.res"))


static func home_signs() -> void:
	for m: ShaderMaterial in D27Traffic._looks.values():
		m.set_shader_parameter("signs", D27Real.picture("traffic_signs"))


func drive(delta: float, gas: float, turn: float, hand := false) -> void:
	super(delta, gas, turn, hand)
	var want := _tilt
	if is_on_floor():
		var n := get_floor_normal()
		var f := -basis.z
		want = clampf(atan2(-n.dot(f), n.y), -0.3, 0.3)
	_tilt = lerpf(_tilt, want, 1.0 - exp(-9.0 * delta))
	_view.rotation.x += _tilt


func take(yes: bool) -> void:
	super(yes)
	if not yes:
		_view.rotation.x = _tilt if absf(_tilt) > 0.01 else 0.0


## The crossing before it.
func ahead() -> int:
	var e: Dictionary = D29Plan.edges[edge]
	return e["b"] if dir > 0 else e["a"]


## Along `lane` (heights and all).
func follow(delta: float, free: bool) -> void:
	if lane.is_empty():
		speed = 0.0
		return
	var to := lane[0] - position
	var flat := Vector3(to.x, 0, to.z)
	if flat.length() < 0.6 + speed * 0.12:
		lane.remove_at(0)
		return
	var bend := absf(angle_difference(rotation.y, atan2(-to.x, -to.z)))
	var most := float(spec["town"]) * clampf(1.15 - bend, 0.35, 1.0)
	speed = move_toward(speed, most if free else 0.0, (3.4 if free else 11.0) * delta)
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-4.5 * delta * clampf(speed / 3.0, 0.0, 1.0)))
	var pitch := atan2(to.y, maxf(flat.length(), 0.5))
	_tilt = lerpf(_tilt, clampf(pitch, -0.2, 0.2), 1.0 - exp(-6.0 * delta))
	rotation.x = _tilt
	var go := (Vector3(-sin(rotation.y), 0, -cos(rotation.y)) * 0.6 + flat.normalized() * 0.4).normalized() * speed * delta
	position += go
	position.y = move_toward(position.y, position.y + to.y * clampf(go.length() / maxf(flat.length(), 0.01), 0.0, 1.0), 0.5)


## The e-rickshaw: three wheels, a flat roof on thin posts, two benches face to face, open sides.
static func tomtom() -> Mesh:
	if _tom:
		return _tom
	var g := D29Shapes.new().paints({"body": Color(0.1, 0.34, 0.42, 1), "trim": Color(0.72, 0.74, 0.75, 1), "dark": Color(0.05, 0.05, 0.055, 1), "seat": Color(0.45, 0.1, 0.09, 1), "roof": Color(0.82, 0.8, 0.72, 1), "glass": Color(0.3, 0.38, 0.4, 1), "lamp": Color(0.9, 0.88, 0.8, 1), "red": Color(0.6, 0.05, 0.04, 1), "floor": Color(0.2, 0.2, 0.2, 0.7)})
	g.block("floor", Vector3(0.98, 0.07, 1.75), Vector3(0, 0.36, 0.45))
	for x: float in [-0.5, 0.5]:
		g.quad("body", Vector3(x, 0.24, 1.32), Vector3(x, 0.24, -0.35), Vector3(x, 0.5, -0.35), Vector3(x, 0.72, 1.32), true)
		g.bar("trim", Vector3(x, 0.73, 1.3), Vector3(x, 0.5, -0.36), 0.035)
		for q: Array in [[Vector3(x, 0.7, 1.32), Vector3(x * 0.98, 1.74, 1.3)], [Vector3(x, 0.55, 0.2), Vector3(x * 0.98, 1.74, 0.2)], [Vector3(x * 0.86, 0.75, -1.02), Vector3(x * 0.94, 1.72, -0.7)]]:
			g.bar("trim", q[0], q[1], 0.035)
		g.bar("trim", Vector3(x, 1.0, 1.3), Vector3(x, 0.98, 0.2), 0.03)
		# front shield: rounded in three faces
		g.quad("body", Vector3(x * 0.86, 0.3, -1.04), Vector3(x, 0.3, -0.4), Vector3(x, 0.86, -0.42), Vector3(x * 0.86, 0.98, -1.04), true)
	g.block("body", Vector3(1.0, 0.5, 0.05), Vector3(0, 0.48, 1.33))
	g.block("seat", Vector3(0.94, 0.34, 0.06), Vector3(0, 0.98, 1.27))
	g.quad("body", Vector3(0.43, 0.3, -1.04), Vector3(-0.43, 0.3, -1.04), Vector3(-0.43, 0.98, -1.04), Vector3(0.43, 0.98, -1.04), true)
	g.quad("body", Vector3(0.43, 0.98, -1.04), Vector3(-0.43, 0.98, -1.04), Vector3(-0.38, 1.06, -0.86), Vector3(0.38, 1.06, -0.86), true)
	g.bar("trim", Vector3(-0.43, 1.0, -1.04), Vector3(0.43, 1.0, -1.04), 0.05)
	g.bar("trim", Vector3(-0.44, 1.7, -0.71), Vector3(0.44, 1.7, -0.71), 0.05)
	for x: float in [-0.3, 0.3]:
		g.turned("lamp", Vector3(x, 0.72, -1.09), [[0.0, -0.08], [0.08, 0.0], [0.0, 0.08]], 8)
		g.block("red", Vector3(0.12, 0.08, 0.03), Vector3(x * 1.4, 0.62, 1.37))
	g.block("trim", Vector3(0.36, 0.09, 0.02), Vector3(0, 0.42, -1.06))
	g.block("trim", Vector3(0.36, 0.09, 0.02), Vector3(0, 0.33, 1.37))
	# roof with a bent rim
	g.block("roof", Vector3(1.12, 0.05, 2.3), Vector3(0, 1.79, 0.28))
	g.block("roof", Vector3(0.98, 0.05, 2.1), Vector3(0, 1.83, 0.28))
	for x: float in [-0.56, 0.56]:
		g.bar("body", Vector3(x, 1.77, -0.87), Vector3(x, 1.77, 1.43), 0.07)
	g.bar("body", Vector3(-0.56, 1.77, -0.87), Vector3(0.56, 1.77, -0.87), 0.07)
	g.bar("body", Vector3(-0.56, 1.77, 1.43), Vector3(0.56, 1.77, 1.43), 0.07)
	for z: float in [1.08, 0.12]:
		g.block("seat", Vector3(0.94, 0.12, 0.4), Vector3(0, 0.68, z))
		g.block("floor", Vector3(0.9, 0.28, 0.34), Vector3(0, 0.5, z))
	g.block("seat", Vector3(0.5, 0.1, 0.32), Vector3(0, 0.74, -0.32))
	g.block("floor", Vector3(0.44, 0.34, 0.28), Vector3(0, 0.54, -0.32))
	g.bar("dark", Vector3(0, 0.5, -0.98), Vector3(0, 1.04, -0.78), 0.05)
	g.bar("dark", Vector3(-0.33, 1.06, -0.68), Vector3(0.33, 1.06, -0.68), 0.035)
	for q: Array in [[0.0, -0.98, 0.21], [-0.46, 0.98, 0.21], [0.46, 0.98, 0.21]]:
		var c := Vector3(q[0], q[2], q[1])
		g.cyl("dark", q[2], 0.085, c, "x", 16)
		g.cyl("trim", 0.12, 0.095, c, "x", 12)
	for x: float in [-0.46, 0.46]:
		g.block("body", Vector3(0.13, 0.05, 0.5), Vector3(x, 0.46, 0.98))
	var m := g.node().mesh as ArrayMesh
	var mat := ShaderMaterial.new()
	if D29Look.town():
		mat = D29Look.town().duplicate()
	else:
		D27Place.dress(mat, "d24_town")
	mat.set_shader_parameter("local", 1.0)
	m.surface_set_material(0, mat)
	_tom = m
	return m


## Draft 29.7: a cycle rickshaw of Assam, of our own design after street pictures: a red box to sit in with painted panels, a footboard,
## a bent red frame with a cloth roof and a hem of points, three thin wheels with spokes. `n` = which colours (0..2).
static var _rick := {}


## `whole` = false: without the cranks, they turn by themselves (Draft 35, D35Pedal).
static func rickshaw(n: int, whole := true) -> Mesh:
	var key := n if whole else n + 10
	if _rick.has(key):
		return _rick[key]
	var cloth: Array = [[Color(0.16, 0.15, 0.42, 1), Color(0.75, 0.74, 0.7, 1)], [Color(0.1, 0.3, 0.52, 1), Color(0.82, 0.62, 0.14, 1)], [Color(0.68, 0.26, 0.08, 1), Color(0.12, 0.36, 0.2, 1)]][n]
	var g := D29Shapes.new().paints({"red": Color(0.62, 0.06, 0.05, 1), "tube": Color(0.6, 0.05, 0.05, 1), "roof": cloth[0], "hem": cloth[1], "yellow": Color(0.88, 0.66, 0.1, 1), "green": Color(0.1, 0.4, 0.24, 1), "seat": Color(0.2, 0.06, 0.12, 1),
		"tyre": Color(0.04, 0.04, 0.042, 1), "steel": Color(0.6, 0.62, 0.64, 1), "black": Color(0.05, 0.05, 0.06, 1), "wood": Color(0.36, 0.24, 0.15, 0.55)})
	for q: Array in [[0.0, -1.13, 0.34], [-0.5, 0.78, 0.35], [0.5, 0.78, 0.35]]:
		var c := Vector3(q[0], q[2], q[1])
		var r: float = q[2]
		for k in 18:
			var a := TAU * k / 18
			var b := TAU * (k + 1) / 18
			var va := Vector3(0, sin(a), cos(a))
			var vb := Vector3(0, sin(b), cos(b))
			var x := Vector3(0.02, 0, 0)
			g.quad("tyre", c + va * r - x, c + vb * r - x, c + vb * r + x, c + va * r + x, true)
			for s: float in [-1.0, 1.0]:
				g.quad("tyre", c + va * r + x * s, c + vb * r + x * s, c + vb * (r - 0.035) + x * s, c + va * (r - 0.035) + x * s, true)
				g.quad("steel", c + va * (r - 0.035) + x * s * 0.7, c + vb * (r - 0.035) + x * s * 0.7, c + vb * (r - 0.055) + x * s * 0.7, c + va * (r - 0.055) + x * s * 0.7, true)
			if k % 2 == 0:
				var t := va.cross(Vector3.RIGHT) * 0.004
				g.quad("steel", c - t, c + t, c + va * (r - 0.05) + t, c + va * (r - 0.05) - t, true)
				g.quad("steel", c - x * 0.2, c + x * 0.2, c + va * (r - 0.05) + x * 0.2, c + va * (r - 0.05) - x * 0.2, true)
		g.bar("steel", c - Vector3(0.06, 0, 0), c + Vector3(0.06, 0, 0), 0.05)
	for s: float in [-1.0, 1.0]:       # mudguards of the hind wheels
		for k in 6:
			var a := PI * (0.08 + 0.84 * k / 6)
			var b := PI * (0.08 + 0.84 * (k + 1) / 6)
			var c := Vector3(s * 0.5, 0.35, 0.78)
			var x := Vector3(0.05, 0, 0)
			g.quad("green" if k % 2 else "yellow", c + Vector3(0, sin(a), cos(a)) * 0.4 - x, c + Vector3(0, sin(a), cos(a)) * 0.4 + x, c + Vector3(0, sin(b), cos(b)) * 0.4 + x, c + Vector3(0, sin(b), cos(b)) * 0.4 - x, true)
	# The box for two: open to the front, panels with diamonds at the sides and behind.
	g.block("red", Vector3(0.86, 0.36, 0.5), Vector3(0, 0.66, 0.78))
	g.block("seat", Vector3(0.84, 0.1, 0.5), Vector3(0, 0.88, 0.76))
	g.block("seat", Vector3(0.84, 0.44, 0.07), Vector3(0, 1.15, 1.02))
	g.block("red", Vector3(0.9, 0.62, 0.04), Vector3(0, 1.08, 1.08))
	for s: float in [-1.0, 1.0]:
		g.quad("red", Vector3(s * 0.45, 0.5, 1.08), Vector3(s * 0.45, 0.5, 0.5), Vector3(s * 0.45, 1.08, 0.56), Vector3(s * 0.45, 1.36, 1.08), true)
		for k in 2:
			var m := Vector3(s * 0.456, 0.74, 0.66 + k * 0.26)
			g.quad("yellow", m + Vector3(0, -0.13, 0), m + Vector3(0, 0, 0.1), m + Vector3(0, 0.13, 0), m + Vector3(0, 0, -0.1), true)
		g.bar("steel", Vector3(s * 0.45, 1.1, 0.52), Vector3(s * 0.45, 1.38, 1.08), 0.03)
	for k in 3:
		var m := Vector3(-0.28 + k * 0.28, 1.08, 1.105)
		g.quad("yellow" if k % 2 == 0 else "green", m + Vector3(0, -0.2, 0), m + Vector3(0.11, 0, 0), m + Vector3(0, 0.2, 0), m + Vector3(-0.11, 0, 0), true)
	g.block("wood", Vector3(0.8, 0.04, 0.42), Vector3(0, 0.4, 0.32))
	g.block("red", Vector3(0.8, 0.12, 0.03), Vector3(0, 0.45, 0.12))
	# The roof: bent tubes, cloth, a hem of points.
	var line := [Vector3(0, 1.36, 1.08), Vector3(0, 1.85, 1.02), Vector3(0, 1.98, 0.7), Vector3(0, 1.97, 0.1), Vector3(0, 1.86, -0.34)]
	for s: float in [-1.0, 1.0]:
		var x := Vector3(s * 0.47, 0, 0)
		for k in 4:
			g.bar("tube", line[k] + x, line[k + 1] + x, 0.032)
		g.bar("tube", line[4] + x, Vector3(s * 0.45, 1.3, -0.02), 0.032)
		g.bar("tube", Vector3(s * 0.45, 1.3, -0.02), Vector3(s * 0.4, 0.42, 0.14), 0.032)
		g.bar("tube", Vector3(s * 0.45, 1.05, 0.52), Vector3(s * 0.47, 1.97, 0.36), 0.028)
	for k in range(1, 4):
		var x := Vector3(0.52, 0, 0)
		var u := Vector3(0, 0.02, 0)
		var mid := Vector3(0, 0.07, 0)
		for s: float in [-1.0, 1.0]:
			g.quad("roof", line[k] + x * s + u, line[k + 1] + x * s + u, line[k + 1] + mid + u, line[k] + mid + u, true)
			for i in 4:
				var a: Vector3 = (line[k] as Vector3).lerp(line[k + 1], i / 4.0) + x * s + u
				var b: Vector3 = (line[k] as Vector3).lerp(line[k + 1], (i + 1) / 4.0) + x * s + u
				g.quad("hem", a, b, b + Vector3.DOWN * 0.07, a + Vector3.DOWN * 0.07, true)
				g.quad("roof" if i % 2 else "yellow", a + Vector3.DOWN * 0.07, b + Vector3.DOWN * 0.07, (a + b) / 2 + Vector3.DOWN * 0.17, (a + b) / 2 + Vector3.DOWN * 0.17, true)
	g.quad("roof", line[1] + Vector3(-0.52, 0.02, 0), line[1] + Vector3(0.52, 0.02, 0), Vector3(0.48, 1.36, 1.1), Vector3(-0.48, 1.36, 1.1), true)
	# The cycle: frame, saddle, handlebar, pedals, chain.
	var crank := Vector3(0, 0.36, -0.42)
	var head := Vector3(0, 0.84, -0.86)
	var post := Vector3(0, 0.86, -0.22)
	for q: Array in [[crank, post, 0.035], [crank, head - Vector3(0, 0.08, 0), 0.035], [post - Vector3(0, 0.06, 0), head, 0.035], [crank, Vector3(0, 0.36, 0.78), 0.035], [post - Vector3(0, 0.1, 0), Vector3(-0.36, 0.44, 0.5), 0.03], [post - Vector3(0, 0.1, 0), Vector3(0.36, 0.44, 0.5), 0.03],
			[Vector3(-0.5, 0.35, 0.78), Vector3(0.5, 0.35, 0.78), 0.035], [head + Vector3(0, 0.16, 0.03), head - Vector3(0, 0.1, 0.02), 0.04]]:
		g.bar("black", q[0], q[1], q[2])
	for s: float in [-1.0, 1.0]:
		g.bar("steel", head + Vector3(s * 0.05, -0.1, -0.02), Vector3(s * 0.05, 0.34, -1.13), 0.025)
		g.bar("steel", head + Vector3(0, 0.17, 0.03), head + Vector3(s * 0.24, 0.2, 0.06), 0.028)
		g.bar("black", head + Vector3(s * 0.2, 0.2, 0.05), head + Vector3(s * 0.31, 0.19, 0.13), 0.036)
		if whole:
			g.bar("steel", crank + Vector3(s * 0.06, 0, 0), crank + Vector3(s * 0.08, -0.15 * s, 0.05 * s), 0.02)
			g.block("black", Vector3(0.1, 0.025, 0.09), crank + Vector3(s * 0.13, -0.15 * s, 0.05 * s))
	g.block("black", Vector3(0.17, 0.06, 0.25), post + Vector3(0, 0.03, 0.01))
	g.quad("steel", crank + Vector3(0.05, 0.09, -0.02), Vector3(0.05, 0.4, 0.78), Vector3(0.05, 0.38, 0.78), crank + Vector3(0.05, 0.07, -0.02), true)
	g.quad("steel", crank + Vector3(0.05, -0.09, -0.02), Vector3(0.05, 0.31, 0.78), Vector3(0.05, 0.29, 0.78), crank + Vector3(0.05, -0.11, -0.02), true)
	_rick[key] = _dressed(g)
	return _rick[key]


static func _dressed(g: D29Shapes) -> Mesh:
	var m := g.node().mesh as ArrayMesh
	var mat := ShaderMaterial.new()
	if D29Look.town():
		mat = D29Look.town().duplicate()
	else:
		D27Place.dress(mat, "d24_town")
	mat.set_shader_parameter("local", 1.0)
	m.surface_set_material(0, mat)
	return m


## Draft 35: the two cranks with their pedals, round their axle.
static func cranks() -> Mesh:
	if not _rick.has("cranks"):
		var g := D29Shapes.new().paints({"steel": Color(0.6, 0.62, 0.64, 1), "black": Color(0.05, 0.05, 0.06, 1)})
		for s: float in [-1.0, 1.0]:
			g.bar("steel", Vector3(s * 0.06, 0, 0), Vector3(s * 0.08, -0.158 * s, 0), 0.02)
			g.block("black", Vector3(0.1, 0.025, 0.09), Vector3(s * 0.13, -0.158 * s, 0))
		_rick["cranks"] = _dressed(g)
	return _rick["cranks"]
