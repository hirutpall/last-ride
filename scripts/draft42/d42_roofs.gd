class_name D42Roofs
extends Node3D
## Draft 42, buildings upgrade: the houses round the parkour roofs, the roof of the fight and the high-rise ([d42_roofs] in data/draft4.cfg).
## The plain boxes with windows (D19Highrise._boxes) get balconies, ledges, piers, a low wall, a top floor set back, a stair room, water
## tanks and masts (`dress`), in one mesh per part of the town; and there are houses round the last roofs too, where the town was empty
## (`more`). Only looks: nothing here is solid. The parts nearest to the way stand out less than the distance to the runner.

const FLOOR := 3.2      # as in shaders/d18_city.gdshader
const CELL := 2.6

static var _paint: ShaderMaterial
var _bits := {}      # Vector2i of a part of the town -> [PackedFloat32Array of boxes, of tanks]
var _many := 0


static func on() -> bool:
	return Config.has_value("d42_roofs", "enabled") and bool(Config.value("d42_roofs", "enabled"))


static func f_(key: String) -> float:
	var v: Variant = Config.value("d42_roofs", key)
	return float(v[0 if D19Detail.low() else 1]) if v is Array else float(v)


static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://shaders/d42_bits.gdshader")
		_paint.set_shader_parameter("plaster_a", D19Look._picture("plaster_a"))
		_paint.set_shader_parameter("glow", f_("glow"))
	return _paint


## The street sinks by D19Course.DIG while he is indoors: the light of its lamps goes with it. `y`: the street in the frame of the world.
static func street(y: float) -> void:
	if on():
		paint().set_shader_parameter("street", y)


static func _put(to: PackedFloat32Array, b: Basis, o: Vector3, c: Color) -> void:
	to.append_array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z, c.r, c.g, c.b, c.a])


## One part, in the frame `f` of its house (its foot in the middle).
func _box(f: Transform3D, part: Vector2i, size: Vector3, at: Vector3, c: Color, tank := false) -> void:
	if not _bits.has(part):
		_bits[part] = [PackedFloat32Array(), PackedFloat32Array()]
	_put(_bits[part][int(tank)], f.basis * Basis().scaled(size), f * at, c)
	_many += 1


## More houses round the last roofs: `places`, `colors` get longer. `road`: they stay away from it. In the frame of D19Highrise._roof.
static func more(places: Array, colors: Array, road: Array, walls: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f_("seed"))
	var taken: Array = places.map(func(t: Transform3D) -> Vector2: return Vector2(t.origin.x, t.origin.z))
	var top := D19Highrise.TOP
	var n := int(f_("more"))
	for i in n * 6:
		if n <= 0:
			break
		var at := Vector2(rng.randf_range(-190.0, 190.0), rng.randf_range(-690.0, -300.0))
		if at.y > -515.0 and absf(at.x) < 47.0 or road.any(func(p: Vector3) -> bool: return Vector2(p.x, p.z).distance_to(at) < 48.0) \
				or taken.any(func(p: Vector2) -> bool: return p.distance_to(at) < 25.0):
			continue
		var high := rng.randf_range(-8.0, 16.0) + (rng.randf_range(8.0, 34.0) if rng.randf() < 0.35 else 0.0)      # its roof; his are at -2 to 3
		var h := high + D19Course.DIG
		places.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.25, 0.25)).scaled_local(Vector3(rng.randf_range(14, 24), h, rng.randf_range(14, 24))), Vector3(at.x, high - h / 2.0 - top, at.y)))
		colors.append(walls[rng.randi() % walls.size()])
		taken.append(at)
		n -= 1


## All boxes get their parts; `places`, `colors` get the top floors that are set back. `sides`: 0 = the sides that look at the way and the
## roof; 1 = only parts at the left and right (the houses he runs over: their roofs are built by D19Course).
func dress(places: Array, colors: Array, sides := 0, deep := 1.0) -> void:
	var low := D19Detail.low()
	for i in places.size():
		var t: Transform3D = places[i]
		var size := Vector3(t.basis.x.length(), t.basis.y.length(), t.basis.z.length())
		if size.y < 12.0:
			continue
		var r := RandomNumberGenerator.new()
		r.seed = hash(Vector3i(t.origin.round())) + 42
		var f := Transform3D(t.basis.orthonormalized(), t.origin - t.basis.y / 2.0)
		var part := Vector2i(int(signf(t.origin.x)), floori(t.origin.z / 130.0))
		var c: Color = colors[i]
		if sides == 0:      # (each its own shade: so its lit windows are its own too)
			c = Color(c.lerp([Color(0.75, 0.72, 0.66), Color(0.6, 0.42, 0.33), Color(0.5, 0.54, 0.58)][r.randi() % 3], r.randf_range(0.0, 0.5)) * r.randf_range(0.85, 1.08), c.a)
			colors[i] = c
		var pale := Color(minf(c.r * 1.25 + 0.04, 0.92), minf(c.g * 1.25 + 0.04, 0.92), minf(c.b * 1.25 + 0.04, 0.92))
		var dark := Color(c.r * 0.62, c.g * 0.62, c.b * 0.62)
		var kind := r.randf()
		var way := Vector3(0, 0, clampf(t.origin.z, -480.0, 0.0)) - t.origin
		way.y = 0
		var first := maxi(1, int(size.y / FLOOR) - int(f_("floors")))
		for s in 4:
			var n: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD][s]
			if sides == 1 and s > 1 or sides == 0 and (f.basis * n).dot(way.normalized()) < 0.25:
				continue
			_side(f, part, size, n, kind, first, pale, dark, deep, r)
		if sides == 0:
			_top(f, part, size, c, pale, dark, places, colors, r, low)


## One side: balconies one over the other, or a ledge at every floor, or piers between the windows.
func _side(f: Transform3D, part: Vector2i, size: Vector3, n: Vector3, kind: float, first: int, pale: Color, dark: Color, deep: float, r: RandomNumberGenerator) -> void:
	var over_x := absf(n.x) > 0.5
	var long := size.z if over_x else size.x
	var out := (size.x if over_x else size.z) / 2.0
	var along := Vector3(0, 0, 1) if over_x else Vector3(1, 0, 0)
	var last := int((size.y - 0.8) / FLOOR)
	var lit := f_("lit")
	var dims := func(l: float, h: float, d: float) -> Vector3: return Vector3(d, h, l) if over_x else Vector3(l, h, d)
	if kind < 0.6:
		var every := 3 if long < 22.0 else 4
		var start := r.randi() % every
		var d := 1.15 * deep
		for i in int(long / CELL):
			if i % every != start:
				continue
			var x := (i + 0.5) * CELL - long / 2.0
			for k in range(first, last):
				_box(f, part, dims.call(CELL + 0.1, 1.05, d), n * (out + d / 2.0) + along * x + Vector3.UP * (k * FLOOR + 0.36), Color(pale, 1.0 - 0.5 * r.randf_range(0.4, 1.0)) if r.randf() < lit else pale)
			_box(f, part, dims.call(CELL + 0.3, 0.16, d + 0.2), n * (out + d / 2.0) + along * x + Vector3.UP * (last * FLOOR - 0.15), dark)      # its roof
	elif kind < 0.8:
		for k in range(first, last + 1):
			_box(f, part, dims.call(long + 0.3, 0.6, 0.35), n * (out + 0.14) + Vector3.UP * (k * FLOOR + 0.28), pale)
	else:
		var foot := first * FLOOR
		var many := int(long / CELL)
		for i in range(0, many + 1, 2):
			_box(f, part, dims.call(0.5, size.y - foot, 0.5), n * (out + 0.2) + along * (i * CELL - long / 2.0) + Vector3.UP * (size.y + foot) / 2.0, pale if kind < 0.9 else dark)
	for e: float in [-1.0, 1.0]:      # its corners
		_box(f, part, dims.call(0.6, size.y, 0.3), n * (out + 0.08) + along * e * (long / 2.0 - 0.25) + Vector3.UP * size.y / 2.0, pale)


func _top(f: Transform3D, part: Vector2i, size: Vector3, c: Color, pale: Color, dark: Color, places: Array, colors: Array, r: RandomNumberGenerator, low: bool) -> void:
	var y := size.y
	for e: float in [-1.0, 1.0]:
		_box(f, part, Vector3(size.x + 0.7, 1.5, 0.4), Vector3(0, y + 0.2, e * (size.z / 2.0 + 0.15)), pale)
		_box(f, part, Vector3(0.4, 1.5, size.z + 0.7), Vector3(e * (size.x / 2.0 + 0.15), y + 0.2, 0), pale)
	if r.randf() < f_("crowns"):      # some have their upper edge lit
		for e: float in [-1.0, 1.0]:
			_box(f, part, Vector3(size.x + 0.5, 0.25, 0.3), Vector3(0, y - 0.75, e * (size.z / 2.0 + 0.2)), Color(0.9, 0.8, 0.62, 0.55))
			_box(f, part, Vector3(0.3, 0.25, size.z + 0.5), Vector3(e * (size.x / 2.0 + 0.2), y - 0.75, 0), Color(0.9, 0.8, 0.62, 0.55))
	var sx := 1.0 if r.randf() < 0.5 else -1.0
	var sz := 1.0 if r.randf() < 0.5 else -1.0
	var up := y
	if r.randf() < f_("set_back"):      # a top floor set back, windows of its own
		var h := FLOOR * (1 + r.randi() % 2)
		var w := Vector3(size.x * r.randf_range(0.5, 0.7), h, size.z * r.randf_range(0.5, 0.7))
		var at := Vector3(sx * (size.x - w.x) / 2.0 * 0.6, y + h / 2.0, sz * (size.z - w.z) / 2.0 * 0.6)
		places.append(Transform3D(f.basis * Basis().scaled(w), f * at))
		colors.append(Color(c, 0.0))
		up = y + h
		_box(f, part, Vector3(w.x + 0.8, 0.3, w.z + 0.8), Vector3(at.x, up + 0.1, at.z), dark)
	else:
		_box(f, part, Vector3(4.2, 3.0, 5.0), Vector3(sx * size.x * 0.25, y + 1.5, sz * size.z * 0.2), c)
		_box(f, part, Vector3(4.8, 0.25, 5.6), Vector3(sx * size.x * 0.25, y + 3.1, sz * size.z * 0.2), dark)
		up = y + 3.2
	for k in 1 + r.randi() % 3:      # water tanks on a stand
		var p := Vector3(-sx * (size.x / 2.0 - 2.0 - k * 2.3), y, -sz * (size.z / 2.0 - 2.2))
		_box(f, part, Vector3(2.0, 1.5, 2.0), p + Vector3.UP * 0.75, dark)
		_box(f, part, Vector3(1.9, 1.8, 1.9), p + Vector3.UP * 2.4, Color(0.05, 0.05, 0.06) if r.randf() < 0.7 else Color(0.75, 0.76, 0.74), true)
	if not low and r.randf() < f_("masts"):
		var m := Vector3(sx * size.x * 0.25, up, sz * size.z * 0.2)
		var h := r.randf_range(4.0, 9.0)
		_box(f, part, Vector3(0.14, h, 0.14), m + Vector3.UP * h / 2.0, Color(0.4, 0.4, 0.42))
		for k in 3:
			_box(f, part, Vector3(1.6 - k * 0.4, 0.07, 0.07), m + Vector3.UP * (h - 1.0 - k * 0.7), Color(0.4, 0.4, 0.42))
		_box(f, part, Vector3.ONE * 0.35, m + Vector3.UP * h, Color(1, 0.08, 0.05, 0))


## Everything into a mesh for each part of the town.
func show_all(parent: Node3D) -> void:
	parent.add_child(self)
	var cube := BoxMesh.new()
	var tank := CylinderMesh.new()
	tank.top_radius = 0.42
	tank.bottom_radius = 0.5
	tank.height = 1.0
	tank.radial_segments = 12
	tank.rings = 0
	for part: Vector2i in _bits:
		for k in 2:
			var b: PackedFloat32Array = _bits[part][k]
			if b.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = cube if k == 0 else tank
			mm.instance_count = b.size() / 16
			mm.buffer = b
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			n.material_override = paint()
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
	_bits.clear()
