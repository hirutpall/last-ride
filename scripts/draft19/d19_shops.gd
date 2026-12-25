class_name D19Shops
extends RefCounted
## Draft 19 (designer's wish): different buildings along the race ([d19_shops] in
## data/draft4.cfg), placed by D18Drive._build_sides: one big one on each side of every
## piece of road. Each kind is one mesh: plain colours (vertex colours), lit parts and a
## soft light round the signs; small things inside are drawn only from near.
## In a building: x along the road, y up, z = 0 its front, + towards the road.
##   await D19Shops.prepare(tree)      # makes the meshes, one a frame
##   var n := D19Shops.make(kind, i)   # a building
##   D19Shops.kind_at(piece, e), width(kind), tower(kind)

## Along the road, deep, back from the usual line of houses.
const SIZE := {"showroom": Vector3(28, 17, 1.5), "mrp": Vector3(13, 11, 0), "mall": Vector3(48, 24, 4), "hotel": Vector3(28, 16, 2),
	"cinema": Vector3(28, 22, 2), "petrol": Vector3(32, 18, 0.5), "darshini": Vector3(15, 11, 0)}
const TOWER := 42.0  # the hotel's height

static var _made := {}  # "kind_i" -> [shell, inside]
static var _signs := []
static var _mats := []

var _parts := [[], [], []]  # plain, lit, halo: [pos, normals, colours, uv, triangles]
var _more: Array = []  # Draft 27: [mesh, material, transform] that stay on their own


static func on() -> bool:
	return Config.has_value("d19_shops", "enabled") and bool(Config.value("d19_shops", "enabled"))


static func _c(key: String) -> Variant:
	return Config.value("d19_shops", key)


static func _f(key: String) -> float:
	return float(_c(key))


## The big building of a piece of road at its side e (-1 left, 1 right): [kind, number].
static func kind_at(piece: int, e: float) -> Array:
	var order: Array = _c("order")
	var i := piece * 2 + (0 if e > 0.0 else 1)
	return [order[i % order.size()], i / order.size() + i]


static func _name(kind: String, i: int) -> String:
	if kind == "mrp":
		return "MRP Store"
	var all: Array = _c(kind + "s")
	return str(all[i % all.size()])


static func prepare(tree: SceneTree) -> void:
	for kind: String in SIZE:
		for i in (1 if kind == "mrp" else (_c(kind + "s") as Array).size()):
			_meshes(kind, i)
			await tree.process_frame
	for i in (_c("small_signs") as Array).size():
		small_sign(i)
		await tree.process_frame


static func make(kind: String, i: int) -> Node3D:
	var two := _meshes(kind, i)
	var out := Node3D.new()
	for k in 2:
		if two[k] == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = two[k]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = D19Detail.value("shop_sight" if k == 1 else "shop_far")
		out.add_child(mi)
	for e: Array in two[2]:  # Draft 27: the bikes of the showroom
		var mi := MeshInstance3D.new()
		mi.mesh = e[0]
		mi.material_override = e[1]
		mi.transform = e[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = D19Detail.value("shop_sight") * 0.6
		out.add_child(mi)
	return out


static func _meshes(kind: String, i: int) -> Array:
	var named := _name(kind, i)
	var key := "%s %s %s" % [kind, named, D19Detail.low()]
	if not _made.has(key):
		var shell := D19Shops.new()
		var inside := D19Shops.new()
		shell.call("_" + kind, inside, named, i)
		_made[key] = [shell._mesh(), inside._mesh(), inside._more]
	return _made[key]


## The signs on ordinary houses.
static func small_sign(i: int) -> ArrayMesh:
	var all: Array = _c("small_signs")
	if _signs.size() < all.size():
		for n in range(_signs.size(), mini(all.size(), i + 1)):
			var w: String = all[n]
			var s := D19Shops.new()
			var hue := Color.from_hsv(fmod(0.08 + n * 0.29, 1.0), 0.85, 1.0)
			var tall := w.length() * 0.82 + 0.4
			s._box(Vector3(0.22, tall, 1.05), Vector3(0, tall / 2.0, 0.65), Color(0.06, 0.06, 0.08))
			for e: float in [-1.0, 1.0]:
				s._box(Vector3(0.02, tall - 0.12, 0.05), Vector3(e * 0.12, tall / 2.0, 1.12), hue, 1)
				s._box(Vector3(0.02, tall - 0.12, 0.05), Vector3(e * 0.12, tall / 2.0, 0.18), hue, 1)
				for k in w.length():
					s._text(w[k], 0.6, Vector3(e * 0.13, tall - 0.6 - k * 0.82, 0.65), hue.lightened(0.45), 0.8, Basis(Vector3.UP, e * PI / 2.0))
			_signs.append(s._mesh())
	return _signs[i % _signs.size()]


# --- shapes ------------------------------------------------------------------------------------

func _arrays(a: Array, at: Vector3, basis: Basis, color: Color, layer: int) -> void:
	var p: Array = _parts[layer]
	if p.is_empty():
		p.assign([PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()])
	var first: int = p[0].size()
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var own: Variant = a[Mesh.ARRAY_COLOR]
	var uv: Variant = a[Mesh.ARRAY_TEX_UV]
	p[0].append_array(Transform3D(basis, at) * pos)
	p[1].append_array(Transform3D(basis.orthonormalized(), Vector3.ZERO) * nor)
	if color.a == 0.0 and own:
		for c: Color in own:  # (bikes under strong lamps)
			p[2].append(c.lightened(0.14))
	else:
		var c := PackedColorArray()
		c.resize(pos.size())
		c.fill(color)
		p[2].append_array(c)
	var u := PackedVector2Array()
	u.resize(pos.size())
	p[3].append_array(uv if uv else u)
	if a[Mesh.ARRAY_INDEX]:
		for t: int in a[Mesh.ARRAY_INDEX]:
			p[4].append(first + t)
	else:
		for t in pos.size():
			p[4].append(first + t)


## layer: 0 plain, 1 lit.
func _box(size: Vector3, at: Vector3, color: Color, layer := 0, basis := Basis()) -> void:
	var m := BoxMesh.new()
	m.size = size
	_arrays(m.get_mesh_arrays(), at, basis, color, layer)


func _cyl(r: float, tall: float, at: Vector3, color: Color, layer := 0, seg := 10) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = tall
	m.radial_segments = seg
	m.rings = 1
	_arrays(m.get_mesh_arrays(), at, Basis(), color, layer)


## Letters `tall` metres high round `at` (their middle), at most `wide` wide.
func _text(words: String, tall: float, at: Vector3, color: Color, wide := 0.0, basis := Basis(), layer := 1) -> void:
	var m := TextMesh.new()
	m.text = words
	m.font_size = 64
	m.curve_step = 6.0
	m.depth = 0.0  # (flat: a third of the triangles)
	m.pixel_size = tall / 46.0
	var w := m.get_aabb().size.x
	var a := m.get_mesh_arrays()
	if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null:
		return
	var mid := m.get_aabb().get_center()
	var b := basis * Basis.from_scale(Vector3(minf(1.0, wide / w) if wide > 0.0 else 1.0, 1, 1))
	_arrays(a, at - b * Vector3(mid.x, mid.y, 0), b, color, layer)


## Soft light: a flat round spot.
func _halo(size: Vector2, at: Vector3, basis: Basis, color: Color) -> void:
	var m := QuadMesh.new()
	m.size = size
	_arrays(m.get_mesh_arrays(), at, basis, Color(color, _f("halo") * color.a), 2)


func _mesh() -> ArrayMesh:
	if _mats.is_empty():
		var plain := StandardMaterial3D.new()
		plain.vertex_color_use_as_albedo = true
		plain.vertex_color_is_srgb = true
		plain.roughness = 0.75
		var lit := StandardMaterial3D.new()
		lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lit.vertex_color_use_as_albedo = true
		lit.vertex_color_is_srgb = true
		lit.albedo_color = Color(1.25, 1.25, 1.25)
		var halo := D18StreetLights._glow_material(Color.WHITE, false)
		halo.vertex_color_use_as_albedo = true
		halo.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats = [plain, lit, halo]
	var out: ArrayMesh = null
	for i in 3:
		var p: Array = _parts[i]
		if p.is_empty():
			continue
		if out == null:
			out = ArrayMesh.new()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p[0]
		a[Mesh.ARRAY_NORMAL] = p[1]
		a[Mesh.ARRAY_COLOR] = p[2]
		a[Mesh.ARRAY_TEX_UV] = p[3]
		a[Mesh.ARRAY_INDEX] = p[4]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(out.get_surface_count() - 1, _mats[i])
	return out


## A sign across the footpath that is read from both ways: letters one under another.
func _blade(x: float, low: float, letters: String, tall: float, color: Color, back: Color, under := "") -> void:
	var step := tall * 1.32
	var wide := tall * 1.25
	var foot := tall * 0.55 if under != "" else 0.0
	var h := letters.length() * step + foot + tall * 0.35
	var z := wide / 2.0 + 0.25
	var y := low + h / 2.0
	_box(Vector3(0.4, h, wide), Vector3(x, y, z), back)
	for t: float in [0.15, 0.5, 0.85]:
		_box(Vector3(0.14, 0.14, 0.5), Vector3(x, low + h * t, 0.1), Color(0.3, 0.3, 0.32))
	for e: float in [-1.0, 1.0]:
		var side := Basis(Vector3.UP, e * PI / 2.0)
		var at := x + e * 0.21
		for q: float in [-1.0, 1.0]:  # tubes round the edge
			_box(Vector3(0.05, h - 0.1, 0.09), Vector3(at, y, z + q * (wide / 2.0 - 0.1)), color, 1)
			_box(Vector3(0.05, 0.09, wide - 0.12), Vector3(at, y + q * (h / 2.0 - 0.1), z), color, 1)
		for k in letters.length():
			_text(letters[k], tall, Vector3(at, low + h - tall * 0.2 - step * (k + 0.5), z), color, wide * 0.78, side)
		if under != "":
			_text(under, tall * 0.4, Vector3(at, low + foot * 0.62 + 0.1, z), color.lightened(0.35), wide * 0.8, side)
		_halo(Vector2(wide * 3.0, h * 1.5), Vector3(x + e * 0.3, y, z), side, Color(color, 0.42))
	_box(Vector3(0.44, h - 0.3, 0.05), Vector3(x, y, z + wide / 2.0 + 0.02), color, 1)


func _light_on_path(wide: float, color: Color) -> void:
	_halo(Vector2(wide, 7.0), Vector3(0, 0.12, 1.6), Basis(Vector3.RIGHT, -PI / 2.0), color)


## A lit front with posts: `rows` of `cols` panes between x0..x1 and y0..y1.
func _panes(x0: float, x1: float, y0: float, y1: float, z: float, cols: int, rows: int, light: Color, frame: Color, seed_ := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var w := (x1 - x0) / cols
	var h := (y1 - y0) / rows
	for r in rows:
		for c in cols:
			_box(Vector3(w - 0.12, h - 0.14, 0.05), Vector3(x0 + (c + 0.5) * w, y0 + (r + 0.5) * h, z), light * rng.randf_range(0.6, 1.0), 1)
	for c in cols + 1:
		_box(Vector3(0.12, y1 - y0, 0.2), Vector3(x0 + c * w, (y0 + y1) / 2.0, z), frame)
	for r in rows + 1:
		_box(Vector3(x1 - x0, 0.14, 0.24), Vector3((x0 + x1) / 2.0, y0 + r * h, z), frame)


# --- the buildings -------------------------------------------------------------------------------

func _showroom(inside: D19Shops, named: String, i: int) -> void:
	var brand: Color = [Color(0.75, 0.07, 0.06), Color(0.06, 0.2, 0.55), Color(0.85, 0.42, 0.05)][i % 3]
	var white := Color(0.86, 0.87, 0.88)
	var dark := Color(0.13, 0.14, 0.16)
	# An open hall on two floors, bright inside.
	_box(Vector3(27, 0.25, 17), Vector3(0, 0.12, -8.3), Color(0.5, 0.5, 0.52))
	_box(Vector3(27, 11, 0.3), Vector3(0, 5.5, -16.6), white)
	_box(Vector3(26, 3.9, 0.1), Vector3(0, 2.3, -9.0), Color(0.3, 0.29, 0.27), 1)
	_box(Vector3(26, 3.4, 0.1), Vector3(0, 6.5, -9.0), Color(0.26, 0.26, 0.26), 1)
	for e: float in [-1.0, 1.0]:
		_box(Vector3(0.6, 11, 17), Vector3(e * 13.4, 5.5, -8.3), white)
	_box(Vector3(26.2, 0.35, 8.6), Vector3(0, 4.45, -4.6), white)
	_box(Vector3(26.2, 0.12, 0.12), Vector3(0, 4.45, -0.25), brand.lightened(0.3), 1)
	_box(Vector3(27.4, 2.6, 17.4), Vector3(0, 9.6, -8.4), dark)
	_box(Vector3(27.4, 2.3, 0.3), Vector3(0, 9.6, 0.45), brand)
	for y: float in [8.3, 10.9]:
		_box(Vector3(27.4, 0.12, 0.12), Vector3(0, y, 0.65), Color(1, 1, 1), 1)
	_text(named, 1.5, Vector3(0, 9.6, 0.64), Color.WHITE, 22.0)
	for z: float in [-2.5, -5.5]:  # rows of lamps
		_box(Vector3(24, 0.06, 0.35), Vector3(0, 8.25, z), Color(1, 0.98, 0.9), 1)
		_box(Vector3(24, 0.06, 0.35), Vector3(0, 4.24, z), Color(1, 0.98, 0.9), 1)
	for c in 8:
		_box(Vector3(0.12, 8.1, 0.12), Vector3(-13.0 + c * 26.0 / 7.0, 4.2, -0.15), dark)
	_box(Vector3(26, 0.1, 0.1), Vector3(0, 5.4, -0.3), Color(0.7, 0.72, 0.75))
	_text("NEW BIKES", 0.9, Vector3(-7.5, 3.2, -8.9), brand.lightened(0.45), 6.0)
	_text("EXCHANGE MELA", 0.8, Vector3(6.5, 3.2, -8.9), brand.lightened(0.45), 8.0)
	# A tall sign at the corner.
	_blade(12.4, 11.2, "BIKES", 1.7, brand.lightened(0.35), dark)
	_light_on_path(34.0, Color(1, 0.93, 0.8, 0.6))
	var colors: Array = Config.value("env_props", "bike_colors")
	var n := int(D19Detail.value("shop_bikes"))
	for k in n:
		var up := k % 2 == 1
		var m := VehicleShapes.to_mesh(VehicleShapes.motorbike(colors[(k * 3 + i) % colors.size()]))
		var x := lerpf(-11.0, 11.0, (k / 2 + 0.5) / ceilf(n / 2.0))
		var at := Vector3(x, 4.65 if up else 0.5, -2.2)
		inside._cyl(1.25, 0.25, at + Vector3.DOWN * 0.12, Color(0.82, 0.82, 0.84), 0, 14)
		if D27Traffic.on():   # Draft 27
			var real := D27Traffic.make("motorbike", colors[(k * 3 + i) % colors.size()], "whole", true)
			real.transform = Transform3D(Basis(Vector3.UP, PI / 2.0 + (0.45 if k % 4 < 2 else -0.45)), at)
			var lit := real.material_override.duplicate() as ShaderMaterial  # (under the lamps of the shop)
			lit.set_shader_parameter("light", Vector3(4.5, 4.2, 3.6) * float(D27Traffic.v("light")))
			inside._more.append([real.mesh, lit, real.transform])
			real.free()
			continue
		for s in m.get_surface_count():
			inside._arrays(m.surface_get_arrays(s), at, Basis(Vector3.UP, PI / 2.0 + (0.45 if k % 4 < 2 else -0.45)), Color(0, 0, 0, 0), 1)


func _mrp(inside: D19Shops, named: String, _i: int) -> void:
	var red := Color(1.0, 0.07, 0.05)
	var wall := Color(0.62, 0.54, 0.44)
	_box(Vector3(12.4, 8.2, 11), Vector3(0, 4.1, -5.7), wall)
	_box(Vector3(12.8, 0.4, 11.6), Vector3(0, 8.3, -5.6), Color(0.35, 0.12, 0.1))
	for x: float in [-3.6, 0.0, 3.6]:
		_box(Vector3(1.7, 1.5, 0.1), Vector3(x, 6.6, -0.18), Color(0.1, 0.1, 0.12))
		_box(Vector3(1.9, 0.12, 0.3), Vector3(x, 5.8, -0.1), Color(0.75, 0.72, 0.66))
	# The counter behind its bars, shelves full of bottles.
	_box(Vector3(10.6, 3.1, 0.1), Vector3(0, 1.75, -0.15), Color(0.5, 0.34, 0.18), 1)
	_box(Vector3(10.8, 1.05, 0.7), Vector3(0, 0.55, 0.25), Color(0.4, 0.1, 0.08))
	_box(Vector3(10.9, 0.08, 0.9), Vector3(0, 1.1, 0.3), Color(0.55, 0.5, 0.45))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for r in 3:
		inside._box(Vector3(10.4, 0.05, 0.24), Vector3(0, 1.4 + r * 0.62, 0.0), Color(0.3, 0.18, 0.1))
		for k in 26:
			var c: Color = [Color(0.75, 0.42, 0.08), Color(0.12, 0.42, 0.16), Color(0.7, 0.68, 0.6), Color(0.45, 0.14, 0.06)][rng.randi() % 4]
			inside._box(Vector3(0.15, rng.randf_range(0.3, 0.44), 0.14), Vector3(-5.0 + k * 0.4, 1.62 + r * 0.62, 0.02), c, 1)
	for k in 14:
		inside._box(Vector3(0.04, 2.1, 0.04), Vector3(-5.2 + k * 0.8, 2.2, 0.62), Color(0.2, 0.2, 0.22))
	# The board, red all round.
	_box(Vector3(12.2, 1.5, 0.35), Vector3(0, 4.3, 0.1), Color(0.05, 0.04, 0.05))
	for q: float in [-1.0, 1.0]:
		_box(Vector3(12.0, 0.1, 0.08), Vector3(0, 4.3 + q * 0.66, 0.3), red, 1)
	_text(named, 0.95, Vector3(-0.8, 4.3, 0.3), red, 9.0)
	_halo(Vector2(17, 5.5), Vector3(0, 4.3, 0.45), Basis(), Color(red, 0.4))
	_blade(5.6, 5.4, "MRP", 2.5, red, Color(0.05, 0.03, 0.04), "Store")
	_light_on_path(20.0, Color(red, 0.9))


func _mall(inside: D19Shops, named: String, i: int) -> void:
	var clad := Color(0.55, 0.56, 0.6)
	var neon: Color = [Color(0.75, 0.25, 1.0), Color(0.1, 0.8, 1.0)][i % 2]
	var dark := Color(0.12, 0.12, 0.15)
	_box(Vector3(46, 17, 22), Vector3(0, 8.5, -11.6), clad)
	_box(Vector3(46.6, 1.0, 22.6), Vector3(0, 17.2, -11.5), dark)
	for y: float in [16.8, 5.2]:
		_box(Vector3(46.7, 0.16, 0.16), Vector3(0, y, -0.2), neon, 1)
	# The glass hall in the middle.
	_box(Vector3(14.6, 20, 3), Vector3(0, 10, -1.0), dark)
	_panes(-6.9, 6.9, 4.8, 18.6, 0.56, 7, 6, Color(0.95, 0.82, 0.56), Color(0.3, 0.31, 0.34), 7)
	_panes(-4.5, 4.5, 0.1, 3.7, 0.6, 6, 1, Color(1, 0.95, 0.82), Color(0.3, 0.31, 0.34), 3)
	_box(Vector3(12, 0.4, 3.4), Vector3(0, 4.2, 1.6), dark)
	_box(Vector3(12.05, 0.14, 0.1), Vector3(0, 4.2, 3.32), neon, 1)
	for e: float in [-1.0, 1.0]:
		_cyl(0.16, 4.0, Vector3(e * 5.4, 2.0, 2.9), Color(0.7, 0.7, 0.72))
	_text(named, 2.4, Vector3(0, 21.4, 0.3), Color.WHITE, 22.0)
	_box(Vector3(23, 0.2, 0.2), Vector3(0, 19.9, 0.1), Color(0.3, 0.3, 0.32))
	_halo(Vector2(34, 10), Vector3(0, 21.4, 0.6), Basis(), Color(neon, 0.5))
	# Shop windows below, big pictures above.
	var words := ["SALE 50% OFF", "FOOD COURT", "5 SCREENS", "GOLD SALE"]
	for e: float in [-1.0, 1.0]:
		for k in 3:
			var x := e * (9.8 + k * 5.1)
			_box(Vector3(4.6, 3.6, 0.1), Vector3(x, 2.1, -0.52), Color(0.85, 0.75, 0.6) * [0.9, 0.65, 0.8][k], 1)
			_box(Vector3(4.6, 0.8, 0.2), Vector3(x, 4.4, -0.45), Color.from_hsv(fmod(0.13 + k * 0.31 + (0.5 if e > 0 else 0.0), 1.0), 0.75, 0.7), 1)
			for d in 3:
				inside._cyl(0.17, 1.5, Vector3(x - 1.4 + d * 1.4, 1.1, -0.36), Color.from_hsv(fmod(k * 0.23 + d * 0.37, 1.0), 0.6, 0.55), 1)
				inside._box(Vector3(0.22, 0.26, 0.2), Vector3(x - 1.4 + d * 1.4, 2.02, -0.36), Color(0.6, 0.45, 0.33), 1)
		for k in 2:
			var x := e * (11.3 + k * 7.6)
			var hue := Color.from_hsv(fmod(0.02 + k * 0.42 + (0.21 if e > 0 else 0.0), 1.0), 0.8, 0.5)
			_box(Vector3(6.6, 9.0, 0.2), Vector3(x, 11.0, -0.45), dark)
			_box(Vector3(6.3, 8.7, 0.1), Vector3(x, 11.0, -0.35), hue, 1)
			_box(Vector3(6.3, 2.2, 0.1), Vector3(x, 8.0, -0.31), hue.darkened(0.55), 1)
			for t: float in [0.0, PI / 4.0]:
				_box(Vector3(2.6, 2.6, 0.05), Vector3(x, 12.4, -0.28), hue.lightened(0.45), 1, Basis(Vector3.BACK, t))
			_text(words[(k + (2 if e > 0 else 0)) % 4], 0.9, Vector3(x, 8.0, -0.24), Color.WHITE, 5.6)
	_light_on_path(52.0, Color(neon.lerp(Color.WHITE, 0.5), 0.7))
	for x: float in [-14.0, -8.5, 8.5, 14.0]:
		inside._box(Vector3(1.4, 0.6, 1.4), Vector3(x, 0.3, 2.6), Color(0.5, 0.48, 0.45))
		inside._cyl(0.6, 1.3, Vector3(x, 1.2, 2.6), Color(0.12, 0.3, 0.12), 0, 8)


## (The tower with its windows is a box of D18Drive's houses: tower().)
func _hotel(inside: D19Shops, named: String, i: int) -> void:
	var gold: Color = [Color(1, 0.72, 0.25), Color(0.35, 0.75, 1)][i % 2]
	var stone := Color(0.6, 0.55, 0.48)
	var dark := Color(0.14, 0.12, 0.11)
	_box(Vector3(27, 5.4, 15), Vector3(0, 2.7, -7.7), stone)
	_box(Vector3(27.4, 0.5, 15.6), Vector3(0, 5.5, -7.6), Color(0.8, 0.77, 0.7))
	_box(Vector3(27.5, 0.12, 0.12), Vector3(0, 5.3, 0.25), gold, 1)
	_panes(-12.6, 12.6, 0.5, 4.6, -0.12, 10, 1, Color(1, 0.8, 0.48), dark, 9)
	# Balconies up the tower, lines of light at its edges.
	for f in 11:
		var y := 8.8 + f * 3.2
		for x: float in [-7.6, 7.6]:
			_box(Vector3(8.6, 0.16, 1.1), Vector3(x, y - 1.05, -0.95), Color(0.75, 0.72, 0.67))
			_box(Vector3(8.6, 0.8, 0.07), Vector3(x, y - 0.6, -0.42), Color(0.2, 0.24, 0.27))
	for x: float in [-12.55, 12.55]:
		_box(Vector3(0.2, TOWER - 6.0, 0.2), Vector3(x, TOWER / 2.0 + 3.0, -1.35), gold, 1)
	_box(Vector3(26, 1.4, 14), Vector3(0, TOWER + 0.6, -8.2), dark)
	_box(Vector3(26.1, 0.16, 0.16), Vector3(0, TOWER + 0.1, -1.2), gold, 1)
	_text(named, 2.6, Vector3(0, TOWER + 3.0, -1.3), gold.lightened(0.3), 23.0)
	_halo(Vector2(36, 11), Vector3(0, TOWER + 3.0, -1.0), Basis(), Color(gold, 0.4))
	# The porch.
	_box(Vector3(11, 0.6, 4.6), Vector3(0, 4.6, 2.2), dark)
	_box(Vector3(11.1, 0.16, 0.1), Vector3(0, 4.45, 4.5), gold, 1)
	_box(Vector3(9.5, 0.05, 3.6), Vector3(0, 4.28, 2.2), Color(1, 0.88, 0.62), 1)
	_text(named, 0.75, Vector3(0, 5.35, 4.4), gold.lightened(0.4), 9.5)
	for e: float in [-1.0, 1.0]:
		_cyl(0.3, 4.3, Vector3(e * 4.6, 2.15, 3.9), Color(0.82, 0.78, 0.7))
		for k in 3:
			inside._cyl(0.35, 0.7, Vector3(e * (6.4 + k * 2.2), 0.35, 1.2), Color(0.45, 0.2, 0.14))
			inside._cyl(0.55, 1.4, Vector3(e * (6.4 + k * 2.2), 1.3, 1.2), Color(0.1, 0.3, 0.12), 0, 7)
	_box(Vector3(5, 0.06, 4.5), Vector3(0, 0.1, 2.3), Color(0.5, 0.06, 0.07))
	_blade(12.4, 9.5, "HOTEL", 2.0, gold, dark)
	_light_on_path(30.0, Color(1, 0.8, 0.5, 0.8))


func _cinema(inside: D19Shops, named: String, i: int) -> void:
	var pink := Color(1, 0.25, 0.5)
	var wall: Color = [Color(0.6, 0.5, 0.56), Color(0.46, 0.56, 0.58)][i % 2]
	var films: Array = _c("films")
	_box(Vector3(26, 15, 21), Vector3(0, 7.5, -11.0), wall)
	for k in 7:  # fins, higher towards the middle
		var x := -10.8 + k * 3.6
		_box(Vector3(0.5, 16.0 + 2.6 * (1.0 - absf(x) / 11.0), 0.9), Vector3(x, 8.0 + 1.3 * (1.0 - absf(x) / 11.0), -0.3), wall.lightened(0.35))
	_box(Vector3(18, 2.6, 0.5), Vector3(0, 16.3, 0.1), Color(0.1, 0.05, 0.1))
	_text(named, 1.6, Vector3(0, 16.3, 0.4), Color(1, 0.8, 0.3), 16.5)
	_halo(Vector2(28, 8), Vector3(0, 16.3, 0.6), Basis(), Color(pink, 0.45))
	# Three painted film boards.
	for k in 3:
		var x := (k - 1) * 8.2
		var hue: Color = [Color(0.75, 0.2, 0.08), Color(0.12, 0.25, 0.6), Color(0.7, 0.5, 0.06)][(k + i) % 3]
		_box(Vector3(7.6, 8.0, 0.4), Vector3(x, 10.0, 0.25), Color(0.15, 0.12, 0.1))
		_box(Vector3(7.2, 7.6, 0.1), Vector3(x, 10.0, 0.45), hue * 0.75, 1)
		_box(Vector3(7.2, 2.0, 0.1), Vector3(x, 7.3, 0.5), hue.darkened(0.65), 1)
		# (the hero: head, hair, sunglasses, shoulders)
		_box(Vector3(4.4, 1.5, 0.08), Vector3(x, 9.0, 0.52), Color(0.12, 0.1, 0.12), 1)
		_box(Vector3(1.9, 2.4, 0.08), Vector3(x, 10.7, 0.54), Color(0.62, 0.38, 0.24), 1)
		_box(Vector3(2.2, 0.8, 0.09), Vector3(x, 12.1, 0.56), Color(0.05, 0.04, 0.04), 1)
		_box(Vector3(1.8, 0.45, 0.09), Vector3(x, 11.1, 0.57), Color(0.03, 0.03, 0.05), 1)
		_box(Vector3(1.2, 0.2, 0.09), Vector3(x, 10.2, 0.57), Color(0.05, 0.04, 0.04), 1)
		_text(str(films[(k + i) % films.size()]), 0.95, Vector3(x, 7.3, 0.58), Color(1, 0.92, 0.5), 6.6)
	# The roof over the door with bulbs.
	_box(Vector3(22, 0.9, 3.2), Vector3(0, 4.8, 1.4), Color(0.5, 0.08, 0.12))
	for k in 30:
		_box(Vector3(0.22, 0.22, 0.1), Vector3(-10.5 + k * 21.0 / 29.0, 4.45, 3.04), Color(1, 0.85, 0.45), 1)
	_text("HOUSE FULL", 0.6, Vector3(0, 4.95, 3.02), Color.WHITE, 8.0)
	_panes(-9.6, 9.6, 0.1, 4.0, -0.35, 8, 1, Color(1, 0.8, 0.5), Color(0.25, 0.1, 0.1), 4)
	_blade(-12.0, 5.5, "TALKIES", 1.35, pink, Color(0.08, 0.03, 0.07))
	_light_on_path(28.0, Color(1, 0.55, 0.5, 0.8))
	for k in 5:
		inside._box(Vector3(0.08, 1.0, 0.08), Vector3(-4.0 + k * 2.0, 0.5, 2.2), Color(0.8, 0.65, 0.25))


func _petrol(inside: D19Shops, named: String, _i: int) -> void:
	var white := Color(0.88, 0.88, 0.86)
	var orange := Color(1, 0.45, 0.05)
	var blue := Color(0.05, 0.2, 0.6)
	_box(Vector3(31, 0.1, 17), Vector3(0, 0.05, -8.0), Color(0.42, 0.42, 0.42))
	_box(Vector3(24, 1.2, 9), Vector3(0, 6.0, -5.2), white)
	for t: Array in [[0.32, orange], [-0.32, Color(0.2, 0.45, 1.0)]]:
		_box(Vector3(24.1, 0.3, 9.1), Vector3(0, 6.0 + float(t[0]), -5.2), t[1], 1)
	_box(Vector3(22, 0.05, 7.5), Vector3(0, 5.38, -5.2), Color(0.95, 0.97, 1.0), 1)
	_box(Vector3(11, 1.9, 0.3), Vector3(0, 7.6, -0.7), blue)
	_text(named, 1.05, Vector3(0, 7.6, -0.5), Color.WHITE, 10.2)
	for x: float in [-7.5, 7.5]:
		for z: float in [-3.2, -7.2]:
			_cyl(0.25, 5.4, Vector3(x, 2.7, z), white)
	for x: float in [-7.5, 0.0, 7.5]:
		inside._box(Vector3(1.4, 0.2, 5.6), Vector3(x, 0.15, -5.2), Color(0.75, 0.7, 0.2))
		for z: float in [-3.9, -6.5]:
			inside._box(Vector3(0.7, 1.7, 1.0), Vector3(x, 1.05, z), orange)
			inside._box(Vector3(0.74, 0.45, 0.7), Vector3(x, 1.5, z), Color(0.7, 0.95, 0.8), 1)
			inside._box(Vector3(0.74, 0.3, 1.04), Vector3(x, 2.0, z), blue)
	_box(Vector3(20, 4.2, 5), Vector3(0, 2.1, -14.5), Color(0.75, 0.74, 0.7))
	_panes(-9, 9, 0.4, 3.0, -11.95, 8, 1, Color(0.9, 0.95, 1), Color(0.3, 0.3, 0.32), 2)
	_text("AIR   WATER   TEA", 0.6, Vector3(0, 3.6, -11.9), orange, 12.0)
	_blade(14.0, 3.2, "PETROL", 1.15, orange, blue.darkened(0.5))
	_box(Vector3(0.3, 3.4, 0.5), Vector3(14.0, 1.7, 1.0), Color(0.4, 0.4, 0.42))
	_light_on_path(34.0, Color(0.9, 0.95, 1.0, 0.8))


func _darshini(inside: D19Shops, named: String, i: int) -> void:
	var green: Color = [Color(0.3, 1.0, 0.35), Color(1, 0.75, 0.15)][i % 2]
	var wall: Color = [Color(0.72, 0.62, 0.36), Color(0.62, 0.42, 0.36)][i % 2]
	# An open room on the ground, a floor of flats on top.
	_box(Vector3(14, 4.4, 11), Vector3(0, 6.4, -5.7), wall)
	_box(Vector3(14, 4.3, 5), Vector3(0, 2.15, -8.7), wall)
	for e: float in [-1.0, 1.0]:
		_box(Vector3(0.5, 4.3, 6.2), Vector3(e * 6.75, 2.15, -3.2), wall)
	_box(Vector3(13, 3.9, 0.1), Vector3(0, 2.1, -6.1), Color(0.78, 0.68, 0.45), 1)
	_box(Vector3(13, 0.05, 5.6), Vector3(0, 4.15, -3.2), Color(1, 0.95, 0.8), 1)
	_box(Vector3(13, 0.12, 6), Vector3(0, 0.1, -3.2), Color(0.6, 0.55, 0.5))
	for x: float in [-4.4, 0.0, 4.4]:
		_box(Vector3(1.8, 1.5, 0.1), Vector3(x, 6.9, -0.18), [Color(0.9, 0.7, 0.4), Color(0.12, 0.12, 0.15), Color(0.12, 0.12, 0.15)][int(x / 4.4) + 1], 1)
		_box(Vector3(2.6, 0.9, 0.9), Vector3(x, 5.9, 0.2), wall.darkened(0.25))
	_box(Vector3(14.4, 1.3, 0.35), Vector3(0, 4.75, 0.35), Color(0.08, 0.2, 0.1))
	_text(named, 0.85, Vector3(0, 4.75, 0.55), green, 12.0)
	_halo(Vector2(20, 5), Vector3(0, 4.75, 0.7), Basis(), Color(green, 0.35))
	_text("IDLI  VADE  DOSE  COFFEE", 0.5, Vector3(0, 3.3, -6.0), Color(0.6, 0.1, 0.05), 11.0)
	_box(Vector3(9, 1.1, 0.8), Vector3(0, 0.65, -5.2), Color(0.7, 0.71, 0.73))
	for k in 5:
		var x := -4.8 + k * 2.4
		var z := -1.3 if k % 2 else -2.8
		inside._cyl(0.05, 1.1, Vector3(x, 0.65, z), Color(0.6, 0.6, 0.62), 0, 6)
		inside._cyl(0.45, 0.05, Vector3(x, 1.2, z), Color(0.75, 0.76, 0.78))
		inside._cyl(0.16, 0.05, Vector3(x + 0.12, 1.25, z), Color(0.15, 0.5, 0.15))
	_blade(6.3, 5.4, "COFFEE", 0.9, green, Color(0.05, 0.1, 0.05))
	_light_on_path(20.0, Color(1, 0.88, 0.6, 0.9))
