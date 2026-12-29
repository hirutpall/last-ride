class_name D18StreetLights
extends Node3D
## Draft 18: the street lights of the driving map ([d18_lights] in
## data/draft4.cfg), in three levels the player picks in the pause menu
## (STREET LIGHTS: LOW / MID / HIGH, saved in user://graphics.cfg):
##   low   a plain lamp now and then, light painted on the road
##   mid   the detailed lamp, glow, real light from the nearest lamps
##   high  more lamps, every detail, light beams, more real lights
##   var l := D18StreetLights.new(); add_child(l); l.setup(points, dirs, half, step)

const LEVELS := ["low", "mid", "high"]

static var file := "user://graphics.cfg"
static var _level := ""
static var _models := {}

var _points: PackedVector3Array
var _dirs: PackedVector3Array
var _half := 7.5
var _step := 4.0
var _shown := ""
var _holder: Node3D
var _spots: Array[SpotLight3D] = []
var _every := 6
var _rows := 0


static func on() -> bool:
	return Config.has_value("d18_lights", "enabled") and bool(Config.value("d18_lights", "enabled"))


static func _c(key: String) -> Variant:
	return Config.value("d18_lights", key)


static func level() -> String:
	if _level == "":
		var cf := ConfigFile.new()
		_level = str(_c("default_level_phone" if OS.has_feature("mobile") and Config.has_value("d18_lights", "default_level_phone") else "default_level"))
		if cf.load(file) == OK:
			_level = str(cf.get_value("graphics", "street_lights", _level))
		if not LEVELS.has(_level):
			_level = "high"
	return _level


static func set_level(to: String) -> void:
	_level = to
	var cf := ConfigFile.new()
	cf.load(file)  # (keeps other graphics settings)
	cf.set_value("graphics", "street_lights", to)
	cf.save(file)


## The pause menu's button: the next level, round and round.
static func next_level() -> void:
	set_level(LEVELS[(LEVELS.find(level()) + 1) % LEVELS.size()])


## Does one see the light in the air under a lamp (a cone)? The designer wants only the lit ground: [d37_light] cones = false.
static func cones() -> bool:
	return not Config.has_value("d37_light", "cones") or bool(Config.value("d37_light", "cones"))


static func button_text() -> String:
	return "%s: %s" % [str(_c("button")), level().to_upper()]


func setup(points: PackedVector3Array, dirs: PackedVector3Array, half: float, step: float) -> void:
	_points = points
	_dirs = dirs
	_half = half
	_step = step
	process_mode = Node.PROCESS_MODE_ALWAYS  # a change shows behind the pause menu
	_build()


func _process(_delta: float) -> void:
	if _holder and _shown != level():
		_build()


# --- placing them -----------------------------------------------------------------

func _value(key: String) -> float:
	return float((_c(key) as Array)[LEVELS.find(_shown)])


func _build() -> void:
	if _holder:
		_holder.queue_free()
	_spots.clear()
	_shown = level()
	_holder = Node3D.new()
	add_child(_holder)
	_every = maxi(int(_value("every") / _step), 1)
	_rows = _points.size() / _every
	var color: Color = _c("color")
	var full: ArrayMesh = _model(_shown)
	var plain: ArrayMesh = _model("low")
	var near := float(_c("detail_distance"))
	var head := Vector3(-2.75, 7.95, 0.0)
	var pool := PlaneMesh.new()
	pool.size = _c("pool_size")
	pool.material = _glow_material(Color(color, float(_c("pool"))), false)
	var halo := QuadMesh.new()
	halo.size = Vector2.ONE * float(_c("halo_size"))
	halo.material = _glow_material(Color(color, float(_c("halo"))), true)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.3
	cone.bottom_radius = 2.4
	cone.height = 1.0
	cone.radial_segments = 20
	cone.rings = 6
	cone.cap_top = false
	cone.cap_bottom = false
	var beam := ShaderMaterial.new()
	beam.shader = load("res://shaders/d18_lamp_cone.gdshader")
	beam.set_shader_parameter("color", color)
	beam.set_shader_parameter("strength", float(_c("beam")))
	cone.material = beam
	# In groups of four rows, so what is far away or behind is not drawn.
	var row := 0
	while row < _rows:
		var spots: Array[Transform3D] = []
		for r in range(row, mini(row + 4, _rows)):
			for e: float in [-1.0, 1.0]:
				spots.append(_lamp_at(r, e))
		if _shown == "low":
			_many(plain, spots, Vector3.ZERO, 0.0, 0.0)
		else:
			_many(full, spots, Vector3.ZERO, 0.0, near)
			_many(plain, spots, Vector3.ZERO, near, 0.0)
			_many(halo, spots, head + Vector3(0, -0.1, 0), 0.0, 0.0)
		_many(pool, spots, Vector3(-2.9, 0.045, 0), 0.0, 420.0)
		if _shown == "high" and cones():
			_many(cone, spots, Vector3(head.x, head.y / 2.0, 0), 0.0, 220.0, Vector3(1, head.y, 1))
		row += 4
	for i in int(_value("real_lights")):
		var l := SpotLight3D.new()
		l.light_color = color
		l.spot_range = float(_c("light_range"))
		l.spot_angle = float(_c("light_angle"))
		l.spot_attenuation = 0.8
		l.rotation.x = -PI / 2.0
		l.shadow_enabled = false
		l.visible = false
		_holder.add_child(l)
		_spots.append(l)


## A lamp's place: beside the road, its arm (-X) over the road.
func _lamp_at(row: int, side: float) -> Transform3D:
	var k := mini(row * _every, _points.size() - 1)
	var b := Basis.looking_at(_dirs[k], Vector3.UP)
	var at := _points[k] + b.x * side * (_half + 1.05)
	if side < 0.0:
		b = b.rotated(Vector3.UP, PI)
	return Transform3D(b, at)


func _many(mesh: Mesh, spots: Array[Transform3D], offset: Vector3, from: float, to: float, size := Vector3.ONE) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i] * Transform3D(Basis().scaled(size), offset))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.visibility_range_begin = from
	n.visibility_range_end = to
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_holder.add_child(n)


## The real lights hop from lamp to lamp so they are always the ones around
## the car. `along`: metres driven. A new one fades in far ahead.
func follow(along: float) -> void:
	if _spots.is_empty():
		return
	var gap := _every * _step
	var rows := _spots.size() / 2
	var first := maxi(ceili((along - 12.0) / gap), 0)
	var reach := rows * gap
	for r in range(first, first + rows):
		for s in 2:
			var l := _spots[(r % rows) * 2 + s]
			l.visible = r < _rows
			if not l.visible:
				continue
			var ahead := r * gap - along
			l.position = _lamp_at(r, -1.0 if s == 0 else 1.0) * Vector3(-2.75, 7.8, 0)
			l.light_energy = float(_c("light_energy")) * (1.0 - smoothstep(reach * 0.6, reach - 12.0, ahead))


# --- the looks --------------------------------------------------------------------

## Models the lamps now (behind a black screen), so nothing stops later.
static func warm() -> void:
	_model("low")
	_model(level())


static func _glow_material(color: Color, face_camera: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	m.disable_fog = true
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.5))
	g.add_point(0.7, Color(1, 1, 1, 0.12))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	m.albedo_texture = t
	if face_camera:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	return m


## The lamp's mesh for a level (made once). Origin on the ground, arm to -X.
static func _model(which: String) -> ArrayMesh:
	if _models.has(which):
		return _models[which]
	var s := D18Shapes.new()
	if which == "low":
		s.cyl("iron", 0.12, 7.0, Vector3(0, 3.5, 0), "y", 7, 0.06)
		_tube(s, "iron", _arc(3), 0.05, 5)
		s.box("iron", Vector3(1.0, 0.1, 0.34), Vector3(-2.75, 8.05, 0))
		s.box("lens", Vector3(0.8, 0.03, 0.26), Vector3(-2.75, 7.98, 0))
	else:
		_detailed(s, which == "high")
	var glow := float(_c("lens_glow"))
	var mats := {
		"iron": D18Shapes.material(_c("iron"), 0.38, 0.55),
		"brass": D18Shapes.material(_c("brass"), 0.3, 0.8),
		"stone": D18Shapes.material(Color(0.5, 0.49, 0.46), 0.95),
		"dark": D18Shapes.material(Color(0.02, 0.02, 0.025), 0.6),
		"lens": D18Shapes.material(_c("color"), 0.2, 0.0, glow),
		"globe": D18Shapes.material(Color(1.0, 0.86, 0.62), 0.25, 0.0, glow * 0.6),
		"cloth": D18Shapes.material(_c("banner"), 0.9),
		"gold": D18Shapes.material(Color(0.95, 0.72, 0.2), 0.7),
		"plate": D18Shapes.material(Color(0.9, 0.9, 0.86), 0.6),
	}
	var mesh := s.mesh(mats)
	_models[which] = mesh
	return mesh


## The curve from the pole's top out over the road.
static func _arc(parts: int) -> Array:
	var out := []
	for i in parts + 1:
		var a := PI / 2.0 * i / parts
		out.append(Vector3(-2.3 * (1.0 - cos(a)), 7.0 + 1.12 * sin(a), 0))
	return out


static func _detailed(s: D18Shapes, all: bool) -> void:
	var seg := 16 if all else 10
	# Foot: stone block, bolted plate, a cast casing with a service door.
	s.cyl("stone", 0.36, 0.22, Vector3(0, 0.11, 0), "y", seg, 0.32)
	s.box("iron", Vector3(0.46, 0.04, 0.46), Vector3(0, 0.24, 0))
	for x: float in [-0.18, 0.18]:
		for z: float in [-0.18, 0.18]:
			s.cyl("brass", 0.026, 0.07, Vector3(x, 0.29, z), "y", 6)
	s.cyl("iron", 0.2, 0.16, Vector3(0, 0.33, 0), "y", seg, 0.16)
	s.cyl("iron", 0.155, 0.95, Vector3(0, 0.86, 0), "y", seg, 0.135)
	s.box("dark", Vector3(0.012, 0.42, 0.15), Vector3(-0.146, 0.85, 0))
	s.box("iron", Vector3(0.014, 0.38, 0.12), Vector3(-0.15, 0.85, 0))
	s.cyl("brass", 0.014, 0.02, Vector3(-0.16, 0.95, 0.035), "x", 8)
	s.cyl("iron", 0.17, 0.1, Vector3(0, 1.38, 0), "y", seg, 0.1)
	# The pole, fluted on HIGH, with rings.
	s.cyl("iron", 0.092, 5.65, Vector3(0, 4.2, 0), "y", seg, 0.06)
	if all:
		for i in 8:
			var a := TAU * i / 8.0
			s.box("iron", Vector3(0.016, 2.6, 0.03), Vector3(cos(a) * 0.088, 2.75, sin(a) * 0.088), Basis(Vector3.UP, -a))
	for ring: Array in [[1.44, 0.125], [1.5, 0.11], [4.1, 0.1], [4.17, 0.09], [6.92, 0.085], [7.0, 0.075]]:
		s.cyl("brass", ring[1], 0.035, Vector3(0, ring[0], 0), "y", seg)
	# The big curved arm with a scroll under it.
	_tube(s, "iron", _arc(12 if all else 7), 0.05, 10 if all else 7)
	var scroll := []
	var turns := 20 if all else 10
	for i in turns + 1:
		var k := float(i) / turns
		var a := -PI / 2.0 + k * TAU * 1.15
		var r := lerpf(0.42, 0.1, k)
		scroll.append(Vector3(-0.5 + cos(a) * r * -1.0, 7.02 + sin(a) * r, 0))
	_tube(s, "iron", scroll, 0.018, 6)
	_tube(s, "iron", [Vector3(0, 6.4, 0), Vector3(-0.28, 6.55, 0), Vector3(-0.5, 6.6, 0)], 0.02, 6)
	# A spike on top of the pole.
	s.ball("brass", 0.085, Vector3(0, 7.12, 0), seg)
	s.cyl("brass", 0.035, 0.3, Vector3(0, 7.32, 0), "y", 8, 0.0)
	# The lamp head: cast body, cooling fins, glass, LEDs, light sensor.
	var h := Vector3(-2.75, 8.08, 0)
	s.cyl("iron", 0.075, 0.24, h + Vector3(0.44, 0.02, 0), "x", 12)
	s.cyl("brass", 0.085, 0.03, h + Vector3(0.36, 0.02, 0), "x", 12)
	s.box("iron", Vector3(0.95, 0.1, 0.36), h)
	s.box("iron", Vector3(0.82, 0.06, 0.28), h + Vector3(-0.02, 0.075, 0))
	s.cyl("iron", 0.18, 0.1, h + Vector3(-0.47, 0, 0), "y", seg)
	if all:
		for i in 9:
			s.box("iron", Vector3(0.018, 0.07, 0.3), h + Vector3(-0.36 + 0.085 * i, 0.13, 0))
	s.cyl("dark", 0.045, 0.06, h + Vector3(0.36, 0.13, 0), "y", 10)
	s.box("dark", Vector3(0.84, 0.02, 0.31), h + Vector3(-0.06, -0.055, 0))
	s.box("lens", Vector3(0.76, 0.02, 0.25), h + Vector3(-0.06, -0.07, 0))
	if all:
		for x in 6:
			for z in 2:
				s.ball("lens", 0.035, h + Vector3(-0.38 + 0.13 * x, -0.082, -0.065 + 0.13 * z), 8)
	# A lantern for the footpath, on the other side.
	_tube(s, "iron", [Vector3(0, 4.13, 0), Vector3(0.22, 4.28, 0), Vector3(0.48, 4.32, 0), Vector3(0.62, 4.24, 0)], 0.022, 7)
	s.cyl("iron", 0.17, 0.09, Vector3(0.62, 4.2, 0), "y", seg, 0.05)
	s.cyl("brass", 0.175, 0.02, Vector3(0.62, 4.15, 0), "y", seg)
	s.ball("globe", 0.15, Vector3(0.62, 4.03, 0), 16 if all else 10)
	s.cyl("iron", 0.04, 0.05, Vector3(0.62, 3.87, 0), "y", 8, 0.06)
	if all:
		for i in 6:  # its cage
			var a := TAU * i / 6.0
			var cage := []
			for q in 7:
				var b := -PI / 2.0 + PI * q / 6.0
				cage.append(Vector3(0.62 + cos(a) * cos(b) * 0.165, 4.03 + sin(b) * 0.165, sin(a) * cos(b) * 0.165))
			_tube(s, "iron", cage, 0.006, 4)
	# A cloth banner on two rods, and the lamp's number.
	for y: float in [3.62, 2.28]:
		s.cyl("brass", 0.014, 0.72, Vector3(0.43, y, 0), "x", 8)
		s.ball("brass", 0.026, Vector3(0.8, y, 0), 8)
	s.box("cloth", Vector3(0.56, 1.32, 0.012), Vector3(0.45, 2.95, 0))
	for y: float in [3.52, 2.38]:
		s.box("gold", Vector3(0.56, 0.05, 0.016), Vector3(0.45, y, 0))
	if all:  # a lotus in gold, both sides
		for i in 5:
			var a := deg_to_rad(-60.0 + 30.0 * i)
			s.box("gold", Vector3(0.05, 0.26, 0.018), Vector3(0.45 - sin(a) * 0.13, 2.9 + cos(a) * 0.13, 0), Basis(Vector3.BACK, a))
		s.box("gold", Vector3(0.32, 0.03, 0.018), Vector3(0.45, 2.84, 0))
	s.box("plate", Vector3(0.012, 0.12, 0.16), Vector3(-0.094, 1.85, 0))


## A round pipe through the points.
static func _tube(s: D18Shapes, mat: String, points: Array, r: float, seg: int) -> void:
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var y := (b - a).normalized()
		var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var m := CylinderMesh.new()
		m.top_radius = r
		m.bottom_radius = r
		m.height = a.distance_to(b) + r * 0.5
		m.radial_segments = seg
		m.rings = 1
		s.add(mat, m, (a + b) / 2.0, Basis(x, y, x.cross(y)))
