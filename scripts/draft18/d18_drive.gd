class_name D18Drive
extends Node3D
## Draft 18 M8: the first bit of the driving map ([d18_drive] in
## data/draft4.cfg): a winding main road out of the city, Player 1 in the red
## supercar, Arjun ahead. Steer, gas and brake for about 20 s, then "TO BE
## CONTINUED". With [d19_race] enabled (Draft 19 M1) it is the 100 s race: D19Race.
##   var d := D18Drive.new(); add_child(d); d.build()  # a bit every frame
##   await d.built (or d.is_built); d.start()
## build() spreads the work over many frames, so the cinematic before it
## never stops. Keys: A / D or arrows steer, W / up gas, S / down / Space brake,
## Shift or N nitrous (it gives gas by itself; the bar refills when it is off).

signal built
signal play_again

const STEP := 4.0
const LANE_AT := 22  # the road point where the side lane comes out (left)

var is_built := false
var running := false
var over := false
var car: D18Supercar
var lead: D18Supercar
var cam: Camera3D
var speed := 0.0
var time := 0.0
var top_seen := 0.0
## Nitrous left, 0..1, and whether it burns now.
var nitro := 1.0
var burning := false
var _spent := false
var engine: D18Engine
var lights: D18StreetLights
var scraping := false
var kerb_hits := 0
var _rel := 0.0  # the car's angle to the road (left = +)
var _side := 0.0  # metres right of the road's centre
var _road_yaw := 0.0
var _slip := 0.0
var _push := 0.0  # -1 braking .. 1 full power, smoothed
var _kick := 0.0  # nitrous, 0..1, smoothed
var _passed := 0
## The start: the car drives itself out of the side lane onto the road, then the
## player takes over (`taken_over`).
signal taken_over
var go_label: Label  # "KEEP UP WITH ARJUN!", a few seconds
var intro := false
var _out := Curve3D.new()
var _out_at := 0.0
var _road_mat: ShaderMaterial
var _lamps_shown := -1
var _passed_sign := 0
var _cam_yaw := 0.0
var _t := 0.0
var _blur: ColorRect
var _bar: ColorRect
var _gear_label: Label
var _yaw := 0.0
var _steer := 0.0
var _points := PackedVector3Array()
var _dirs := PackedVector3Array()
var _i := 0
var _lead_at := 30.0
var _lead_speed := 20.0
var _ui: CanvasLayer
var _buttons := {}
var _speed_label: Label
var _black: ColorRect
var _voice := false
## Draft 19 M1: the 100 s race (null = the short drive of Draft 18). The road
## then repeats: the points from _loop_from on for _loop points come again after
## them, so the car is put back a lap unseen (D19Race._wrap).
var race: D19Race
var _loop_from := 0
var _loop := 0


static func _c(key: String) -> Variant:
	return Config.value("d18_drive", key)


static func _f(key: String) -> float:
	return float(_c(key))


# --- the map ----------------------------------------------------------------------

var ground: MeshInstance3D  # (Draft 19: it sinks for the deep part of the parkour)

func build() -> void:
	var p := Vector3.ZERO
	var racing := D19Race.on()
	var n := int((D19Race.road_length() if racing else _f("length")) / STEP)
	if racing:
		_loop_from = int(D19Race.LOOP_FROM / STEP)
		_loop = int(D19Race.LOOP / STEP)
	for i in n:
		var s := i * STEP
		var ease_in := smoothstep(60.0, 220.0, s)
		var a := ease_in * (0.42 * sin(s / 105.0) + 0.24 * sin(s / 47.0 + 1.0))
		if racing:  # (the same bends, whole waves in a lap)
			a = ease_in * (0.42 * sin(s * TAU * 4.0 / D19Race.LOOP) + 0.24 * sin(s * TAU * 10.0 / D19Race.LOOP + 1.0))
		var dir := Vector3(sin(a), 0, -cos(a))
		_points.append(p)
		_dirs.append(dir)
		p += dir * STEP
	ground = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(5000, 5000) if not racing else Vector2(1, 1) * (n * STEP + 2400.0)
	ground.mesh = pm
	ground.material_override = D18Shapes.material(_c("ground"), 1.0)
	ground.position = _points[n / 2] + Vector3(0, -0.06, 0)
	add_child(ground)
	if D19Shops.on():
		await D19Shops.prepare(get_tree())
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	var chunk := int(chunk_length() / STEP)
	var from := 0
	while from < n - 1:
		if racing:
			rng.seed = 88 + _w(from)
		await _build_road(from, mini(from + chunk, n - 1))
		await get_tree().process_frame
		_build_sides(from, mini(from + chunk, n - 1), rng)
		await get_tree().process_frame
		from += chunk
	if D18StreetLights.on():
		lights = D18StreetLights.new()
		add_child(lights)
		lights.setup(_points, _dirs, _f("half_width"), STEP)
		await get_tree().process_frame
	if lane_start():
		await _build_lane()
		await get_tree().process_frame
	car = D18Supercar.make(Config.value("d18_cars", "red_car"))
	add_child(car)
	await get_tree().process_frame
	lead = D18Supercar.make((Config.value("d18_cars", "cars") as Array)[0])
	add_child(lead)
	car.state = "drive"
	lead.state = "drive"
	cam = Camera3D.new()
	cam.far = 900.0
	add_child(cam)
	_place(0.0)
	if racing:
		race = D19Race.new()
		add_child(race)
		await race.build(self)
	is_built = true
	built.emit()


## A road point's number in the first lap (the same place in the pattern).
func _w(i: int) -> int:
	return i - _loop if _loop > 0 and i >= _loop_from + _loop else i


static func chunk_length() -> float:
	return D19Race.CHUNK if D19Race.on() else _f("chunk")


## A point on the road, `side` metres right of its centre.
func _at(i: int, side: float, h := 0.0) -> Vector3:
	return _points[i] + _dirs[i].cross(Vector3.UP) * side + Vector3.UP * h


func _strip(st: SurfaceTool, i: int, a: float, b: float, ha: float, hb: float, normal: Vector3) -> void:
	var q := [_at(i, a, ha), _at(i, b, hb), _at(i + 1, b, hb), _at(i + 1, a, ha)]
	st.set_normal(normal)
	for k: int in [0, 2, 1, 0, 3, 2]:
		st.add_vertex(q[k])


## One noise picture for the whole road.
func _road_material() -> ShaderMaterial:
	if _road_mat:
		return _road_mat
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.02
	n.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.noise = n
	_road_mat = ShaderMaterial.new()
	_road_mat.shader = load("res://shaders/d18_road.gdshader")
	_road_mat.set_shader_parameter("noise", tex)
	for k: String in ["color", "puddles", "wet", "lamp_power", "windows"]:
		_road_mat.set_shader_parameter(k, _r(k))
	_road_mat.set_shader_parameter("fill", _r("fill") if D18Night.on() else 0.0)
	_road_mat.set_shader_parameter("half_width", _f("half_width"))
	_road_mat.set_shader_parameter("lamp_side", _f("half_width") + 1.05 - 2.75)
	_road_mat.set_shader_parameter("lamp_gap", 0.0)
	return _road_mat


static func _r(key: String) -> Variant:
	return Config.value("d18_road", key)


static func detailed_road() -> bool:
	return Config.has_value("d18_road", "enabled") and bool(_r("enabled"))


## The gap in the kerb where the lane comes out.
func _is_mouth(i: int, side: float) -> bool:
	return side < 0.0 and lane_start() and (i == LANE_AT - 1 or i == LANE_AT)


static func lane_start() -> bool:
	return Config.has_value("d18_drive", "lane_start") and bool(_c("lane_start"))


func _asphalt(st: SurfaceTool, i: int) -> void:
	var half := _f("half_width")
	var q := [_at(i, -half), _at(i, half), _at(i + 1, half), _at(i + 1, -half)]
	for k: int in [0, 2, 1, 0, 3, 2]:
		var j := i if k < 2 else i + 1
		st.set_normal(Vector3.UP)
		st.set_tangent(Plane(_dirs[j].cross(Vector3.UP), 1.0))
		st.set_uv(Vector2(-half if k == 0 or k == 3 else half, (_w(i) + j - i) * STEP))
		st.add_vertex(q[k])


func _build_road(from: int, to: int) -> void:
	var half := _f("half_width")
	var parts := {}
	for k: String in ["asphalt", "line", "path", "red", "white", "rail"]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		parts[k] = st
	for i in range(from, to):
		_asphalt(parts.asphalt, i)
		for e: float in [-1.0, 1.0]:
			_strip(parts.line, i, e * (half - 0.45) - 0.08, e * (half - 0.45) + 0.08, 0.012, 0.012, Vector3.UP)
			if _is_mouth(i, e):
				continue
			var k0 := half if e > 0 else -half - 0.35
			_strip(parts.red if i % 2 else parts.white, i, k0, k0 + 0.35, 0.1, 0.1, Vector3.UP)
			var p0 := half + 0.35 if e > 0 else -half - 4.0
			_strip(parts.path, i, p0, p0 + 3.65, 0.08, 0.08, Vector3.UP)
			_strip(parts.rail, i, e * (half + 0.55), e * (half + 0.55), 0.35, 0.75, _dirs[i].cross(Vector3.UP) * -e)
		if i % 3 == 0:
			for x: float in [-half / 3.0, half / 3.0]:
				_strip(parts.line, i, x - 0.07, x + 0.07, 0.012, 0.012, Vector3.UP)
	var mesh := ArrayMesh.new()
	for k: String in parts:
		(parts[k] as SurfaceTool).commit(mesh)
		var m := D18Shapes.material((_c("colors") as Dictionary)[k], 0.35 if k == "asphalt" else 0.8)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var use: Material = _road_material() if k == "asphalt" and detailed_road() else m
		if k == "rail":
			if rail == null:
				rail = ShaderMaterial.new()
				rail.shader = load("res://shaders/d19_rail.gdshader")
				rail.set_shader_parameter("color", (_c("colors") as Dictionary).rail)
			use = rail
		mesh.surface_set_material(mesh.get_surface_count() - 1, use)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	if detailed_road():
		await get_tree().process_frame
		_road_details(from, to)


var standing := []  # Draft 19 M5: [MultiMeshInstance3D, its places]; D19Highrise makes room with it
var rail: ShaderMaterial  # Draft 19: the rail; D19Highrise opens it before its door


var shops := []  # Draft 19: [node, its place (as big as the building)]; D19Highrise makes room with it


## `on`: the houses these things stand on (they go together, D19Highrise).
func _many(mesh: Mesh, spots: Array, colors: Array, material: Material, on := []) -> void:
	if spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		mm.set_instance_color(i, colors[i] if not colors.is_empty() else Color.WHITE)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	add_child(node)
	standing.append([node, spots, on if not on.is_empty() else spots])


func _build_sides(from: int, to: int, rng: RandomNumberGenerator) -> void:
	var half := _f("half_width")
	var walls: Array = _c("walls")
	var houses := []
	var tints := []
	var trunks := []
	var crowns := []
	var greens := []
	var poles := []
	var arms := []
	var big := D19Shops.on()
	var tanks := []
	var tank_on := []
	var small := {}  # which sign -> [places, houses]
	for e: float in [-1.0, 1.0]:
		var shop := Vector2i(-1, -1)  # the big building: from .. to
		if big and not (from == 0 and e < 0.0):
			shop = _big_shop(from, to, e, rng, houses, tints)
		var i := from
		while i < to:
			var w := rng.randf_range(12.0, 22.0)
			if shop.x >= 0 and i < shop.y and i + int(ceilf(w / STEP)) > shop.x:
				if i >= shop.x - 2:
					i = shop.y
					continue
				w = (shop.x - i) * STEP
			var deep := rng.randf_range(10.0, 16.0)
			var h := rng.randf_range(6.5, 26.0)
			var j := mini(i + int(w / STEP / 2.0), to)
			var in_lane := e < 0.0 and lane_start() and absf(j - LANE_AT) * STEP < w / 2.0 + 6.0
			if rng.randf() < 0.86 and not in_lane:
				var b := Basis.looking_at(_dirs[j], Vector3.UP)
				houses.append(Transform3D(b.scaled_local(Vector3(deep, h, w - 1.0)), _at(j, e * (half + 5.5 + deep / 2.0 + rng.randf_range(0, 2.5)), h / 2.0 - 0.05)))
				tints.append(walls[rng.randi() % walls.size()])
				if big:
					tints[-1] = (tints[-1] as Color) * rng.randf_range(0.8, 1.12)
					tints[-1].a = 1.0
					var house: Transform3D = houses[-1]
					if rng.randf() < D19Shops._f("tanks"):
						tanks.append(Transform3D(b, house.origin + b * Vector3(rng.randf_range(-2.5, 2.5), h / 2.0 + 0.9, rng.randf_range(-0.3, 0.3) * w)))
						tank_on.append(house)
					if rng.randf() < D19Shops._f("small_share"):
						var which := rng.randi() % (D19Shops._c("small_signs") as Array).size()
						var out := -e * _dirs[j].cross(Vector3.UP)
						if not small.has(which):
							small[which] = [[], []]
						small[which][0].append(Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), house.origin + out * deep / 2.0 + _dirs[j] * (w / 2.0 - 1.6) * (1.0 if rng.randf() < 0.5 else -1.0) + Vector3.UP * (4.1 - house.origin.y)))
						small[which][1].append(house)
			i += maxi(int(w / STEP), 1)
		for k in range(from, to, 5):
			if k >= shop.x and k <= shop.y and shop.x >= 0:
				continue
			if (k / 5) % 2 == 0:
				var t := _at(k, e * (half + 2.6))
				var size := rng.randf_range(0.8, 1.25)
				trunks.append(Transform3D(Basis().scaled(Vector3(1, size, 1)), t + Vector3.UP * 1.4 * size))
				crowns.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(2.0, 1.55, 2.0) * size), t + Vector3.UP * 3.7 * size))
				greens.append(Color(0.13, 0.33, 0.12).lerp(Color(0.25, 0.42, 0.14), rng.randf()))
			elif not D18StreetLights.on():
				var basis := Basis.looking_at(_dirs[k], Vector3.UP)
				poles.append(Transform3D(basis, _at(k, e * (half + 1.0), 3.5)))
				arms.append(Transform3D(basis, _at(k, e * (half - 0.3), 6.95)))
	if _f("posts_every") > 0.0:
		var posts := []
		var post_colors := []
		var every := maxi(int(_f("posts_every") / STEP), 1)
		for e: float in [-1.0, 1.0]:
			for k in range(from, to):
				if k % every == 0 and not (_is_mouth(k, e) or _is_mouth(k - 1, e)):
					posts.append(Transform3D(Basis.looking_at(_dirs[k], Vector3.UP), _at(k, e * (half + 0.5), 0.55)))
					post_colors.append(Color(0.95, 0.2, 0.1) if (k / every) % 2 else Color(0.95, 0.95, 0.9))
		var post := BoxMesh.new()
		post.size = Vector3(0.12, 1.1, 0.12)
		var pm := D18Shapes.material(Color.WHITE, 0.5)
		pm.vertex_color_use_as_albedo = true
		_many(post, posts, post_colors, pm)
	if from == 0 and lane_start():  # what closes the road behind him
		for x: float in [-15.0, 0.0, 15.0]:
			houses.append(Transform3D(Basis().scaled(Vector3(14.5, 17.0 + absf(x) * 0.3, 12.0)), Vector3(x, 8.5, 9.0)))
			tints.append(walls[int(absf(x)) % walls.size()])
	var city := ShaderMaterial.new()
	city.shader = load("res://shaders/d18_city.gdshader")
	D19Look.city(city)
	_many(BoxMesh.new(), houses, tints, city)
	if big:
		city.set_shader_parameter("styles", D19Shops._f("styles"))
		var tank := CylinderMesh.new()
		tank.top_radius = 0.75
		tank.bottom_radius = 0.85
		tank.height = 1.8
		tank.radial_segments = 10
		tank.rings = 1
		_many(tank, tanks, [], D18Shapes.material(Color(0.05, 0.05, 0.06), 0.5), tank_on)
		for which: int in small:
			_many(D19Shops.small_sign(which), small[which][0], [], null, small[which][1])
			(standing[-1][0] as MultiMeshInstance3D).visibility_range_end = D19Detail.value("shop_far")
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.14
	trunk.bottom_radius = 0.2
	trunk.height = 2.8
	trunk.radial_segments = 7
	trunk.rings = 1
	_many(trunk, trunks, [], D18Shapes.material(Color(0.24, 0.17, 0.11)))
	var crown := SphereMesh.new()
	crown.radial_segments = 9
	crown.rings = 5
	var leaf := D18Shapes.material(Color.WHITE, 1.0)
	leaf.vertex_color_use_as_albedo = true
	_many(crown, crowns, greens, leaf)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.06
	pole.bottom_radius = 0.09
	pole.height = 7.0
	pole.radial_segments = 6
	pole.rings = 1
	_many(pole, poles, [], D18Shapes.material(Color(0.35, 0.36, 0.38), 0.5))
	var arm := BoxMesh.new()
	arm.size = Vector3(2.8, 0.1, 0.22)
	_many(arm, arms, [], D18Shapes.material(Color(1, 0.93, 0.75), 0.5, 0.0, 0.7))
	# A road sign over the road.
	var signs: Array = _c("signs")
	var no := from / maxi(to - from, 1)
	if _loop > 0:  # one in every few pieces, all along
		signs = D19Race._c("signs")
		var piece := _w(from) / int(chunk_length() / STEP)
		no = (piece / D19Race.SIGN_EVERY) % signs.size() if piece % D19Race.SIGN_EVERY == 0 else signs.size()
	if no < signs.size() and from + 14 < to:
		var g := from + 14
		var frame := Node3D.new()
		add_child(frame)
		frame.transform = Transform3D(Basis.looking_at(_dirs[g], Vector3.UP), _at(g, 0.0))
		var s := D18Shapes.new()
		for x: float in [-half - 0.8, half + 0.8]:
			s.cyl("steel", 0.14, 7.0, Vector3(x, 3.5, 0), "y", 10)
		s.box("steel", Vector3(half * 2.0 + 1.8, 0.18, 0.18), Vector3(0, 6.9, 0))
		s.box("green", Vector3(8.4, 1.9, 0.12), Vector3(0, 6.2, 0.12))
		var mi := MeshInstance3D.new()
		mi.mesh = s.mesh({"steel": D18Shapes.material(Color(0.5, 0.52, 0.54), 0.4), "green": D18Shapes.material(Color(0.02, 0.3, 0.14), 0.6)})
		frame.add_child(mi)
		var l := Label3D.new()
		l.text = str(signs[no])
		l.font_size = 96
		l.pixel_size = 0.0075
		l.outline_size = 0
		l.position = Vector3(0, 6.2, 0.2)
		frame.add_child(l)


## One big building of D19Shops in this piece of road: the road points it takes.
func _big_shop(from: int, to: int, e: float, rng: RandomNumberGenerator, houses: Array, tints: Array) -> Vector2i:
	var what := D19Shops.kind_at(_w(from) / int(chunk_length() / STEP), e)
	var kind: String = what[0]
	var size: Vector3 = D19Shops.SIZE[kind]
	var r := int(ceilf(size.x / STEP / 2.0))
	var low := from + r + (4 if from == 0 else 0)
	if low > to - r:
		return Vector2i(-1, -1)
	var j := rng.randi_range(low, to - r)
	var out := -e * _dirs[j].cross(Vector3.UP)  # from it to the road
	var b := Basis(Vector3.UP.cross(out), Vector3.UP, out)
	var place := Transform3D(b, _at(j, e * (_f("half_width") + 5.5 + size.z)))
	var node := D19Shops.make(kind, what[1])
	node.transform = place
	add_child(node)
	shops.append([node, size])
	if kind == "hotel":  # its tower has the windows of the houses
		var h := D19Shops.TOWER
		houses.append(Transform3D(Basis.looking_at(_dirs[j], Vector3.UP).scaled_local(Vector3(13.0, h, 25.0)), place * Vector3(0, h / 2.0, -8.0)))
		tints.append(Color(0.7, 0.66, 0.6, 0.0) if int(what[1]) % 2 else Color(0.62, 0.66, 0.7, 0.0))
	return Vector2i(j - r, j + r)


## Things on the road: reflecting studs, manholes, drains, arrows, crossings.
func _road_details(from: int, to: int) -> void:
	var half := _f("half_width")
	var studs := []
	var stud_colors := []
	var covers := []
	var drains := []
	for i in range(from, to):
		var b := Basis.looking_at(_dirs[i], Vector3.UP)
		if i % 3 == 2:  # between the dashes
			for x: float in [-half / 3.0, half / 3.0]:
				studs.append(Transform3D(b, _at(i, x, 0.02)))
				stud_colors.append(Color(1, 1, 1))
		for e: float in [-1.0, 1.0]:
			if not _is_mouth(i, e):
				studs.append(Transform3D(b, _at(i, e * (half - 0.22), 0.02)))
				stud_colors.append(Color(1, 0.55, 0.12) if e > 0 else Color(1, 0.12, 0.08))
			if (_w(i) + (3 if e > 0 else 0)) % 7 == 3 and not _is_mouth(i, e):
				drains.append(Transform3D(b, _at(i, e * (half - 0.2), 0.016)))
		if _w(i) % 11 == 6:
			covers.append(Transform3D(b.rotated(Vector3.UP, _w(i)), _at(i, [-3.4, 0.9, 4.1][(_w(i) / 11) % 3], 0.012)))
	var stud := BoxMesh.new()
	stud.size = Vector3(0.11, 0.03, 0.09)
	var sm := D18Shapes.material(Color.WHITE, 0.3)
	sm.vertex_color_use_as_albedo = true
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_many(stud, studs, stud_colors, sm)
	_many(_cover_mesh(), covers, [], null)
	_many(_drain_mesh(), drains, [], null)
	var paint := SurfaceTool.new()
	paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(from, to - 1):
		if _w(i) % 26 == 17:  # arrows in the three lanes
			for lane: float in [-1.0, 0.0, 1.0]:
				_arrow_paint(paint, i, lane * half * 2.0 / 3.0)
		if i % 60 == 45:  # a crossing with its stop line
			var x := -half + 0.9
			while x < half - 0.9:
				_strip(paint, i, x, x + 0.5, 0.013, 0.013, Vector3.UP)
				x += 1.0
			var back := _dirs[i] * -2.0
			_quad(paint, _at(i, -half + 0.6, 0.013) + back, _at(i, half - 0.6, 0.013) + back, _dirs[i] * 0.45)
	var pm := D18Shapes.material((_c("colors") as Dictionary).line, 0.7)
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.set_material(pm)
	var mesh := paint.commit()
	if mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		add_child(mi)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, along: Vector3) -> void:
	st.set_normal(Vector3.UP)
	var q := [a, b, b + along, a + along]
	for k: int in [0, 2, 1, 0, 3, 2]:
		st.add_vertex(q[k])


func _arrow_paint(st: SurfaceTool, i: int, side: float) -> void:
	var right := _dirs[i].cross(Vector3.UP)
	var o := _at(i, side, 0.013)
	_quad(st, o - right * 0.09, o + right * 0.09, _dirs[i] * 2.4)
	st.set_normal(Vector3.UP)
	for p: Vector3 in [o - right * 0.42 + _dirs[i] * 2.3, o + _dirs[i] * 3.7, o + right * 0.42 + _dirs[i] * 2.3]:
		st.add_vertex(p)


static func _cover_mesh() -> ArrayMesh:
	var s := D18Shapes.new()
	s.cyl("rim", 0.44, 0.012, Vector3.ZERO, "y", 24)
	s.cyl("iron", 0.37, 0.018, Vector3.ZERO, "y", 24)
	for k in 5:
		s.box("rim", Vector3(0.6 - absf(k - 2) * 0.12, 0.024, 0.035), Vector3(0, 0, (k - 2) * 0.12))
	return s.mesh({"rim": D18Shapes.material(Color(0.33, 0.32, 0.31), 0.4, 0.6), "iron": D18Shapes.material(Color(0.12, 0.12, 0.125), 0.45, 0.6)})


static func _drain_mesh() -> ArrayMesh:
	var s := D18Shapes.new()
	s.box("hole", Vector3(0.36, 0.008, 0.95), Vector3.ZERO)
	for k in 8:
		s.box("bar", Vector3(0.36, 0.02, 0.045), Vector3(0, 0, -0.42 + 0.12 * k))
	return s.mesh({"hole": D18Shapes.material(Color(0.01, 0.01, 0.01), 0.9), "bar": D18Shapes.material(Color(0.3, 0.3, 0.3), 0.4, 0.6)})


## The end of the alley as it comes out on the road: walls, windows, a lamp.
func _build_lane() -> void:
	var half := _f("half_width")
	var frame := Node3D.new()
	add_child(frame)
	# Local: +X towards the road, 0 = the road's centre, -Z along the road.
	frame.transform = Transform3D(Basis.looking_at(_dirs[LANE_AT], Vector3.UP), _points[LANE_AT])
	var near := -half
	var far := near - 62.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var q := [Vector3(far, 0, 4.0), Vector3(near, 0, 4.0), Vector3(near, 0, -4.0), Vector3(far, 0, -4.0)]
	for k: int in [0, 2, 1, 0, 3, 2]:
		st.set_normal(Vector3.UP)
		st.set_tangent(Plane(Vector3.RIGHT, 1.0))
		st.set_uv(Vector2(q[k].x, -q[k].z))
		st.add_vertex(q[k])
	var road := MeshInstance3D.new()
	road.mesh = st.commit()
	road.material_override = _road_material().duplicate() if detailed_road() else D18Shapes.material((_c("colors") as Dictionary).asphalt)
	frame.add_child(road)
	var s := D18Shapes.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var walls := ["w0", "w1", "w2", "w3", "w4"]
	for e: float in [-1.0, 1.0]:
		var x := near - 4.6
		var c := 0 if e > 0 else 2
		while x > far:
			var w := rng.randf_range(7.0, 10.0)
			var h := rng.randf_range(7.0, 11.0)
			var mid := x - w / 2.0
			c = (c + 1 + rng.randi() % 3) % walls.size()
			s.box(walls[c], Vector3(w, h, 5.0), Vector3(mid, h / 2.0, e * 6.5))
			s.box("grime", Vector3(w, 0.9, 0.03), Vector3(mid, 0.45, e * 4.0))
			s.box("trim", Vector3(w, 0.22, 0.12), Vector3(mid, h, e * 4.0))
			s.box("steel", Vector3(2.8, 2.5, 0.08), Vector3(mid, 1.25, e * 4.0))
			for k in 8:
				s.box("dark", Vector3(2.8, 0.02, 0.1), Vector3(mid, 0.3 + 0.28 * k, e * 4.0))
			var y := 4.4
			while y < h - 1.0:
				for wx: float in [-w / 4.0, w / 4.0]:
					s.box("lit" if rng.randf() < 0.35 else "glass", Vector3(1.1, 1.2, 0.08), Vector3(mid + wx, y, e * 4.0))
					s.box("trim", Vector3(1.5, 0.07, 0.5), Vector3(mid + wx, y + 0.75, e * 3.8))
				y += 3.0
			x -= w
			await get_tree().process_frame  # (a house per frame: no stop in the lane scene)
	for lx: float in [near - 12.0, near - 32.0]:
		s.box("dark", Vector3(0.05, 0.05, 8.0), Vector3(lx, 5.4, 0))
		s.box("lamp", Vector3(0.5, 0.08, 0.16), Vector3(lx, 4.6, -3.65))
	s.box("w2", Vector3(3, 11, 14), Vector3(far - 1.0, 5.5, 0))
	var mats := {}
	var colors: Dictionary = Config.value("d18_alley", "colors")
	for k: String in colors:
		mats[k] = D18Shapes.material(colors[k], 0.15 if k == "glass" else 0.85, 0.0, 3.5 if k == "lamp" else 0.0)
	mats["lit"] = D18Shapes.material(Color(1, 0.72, 0.38), 0.4, 0.0, 0.9)
	var mi := MeshInstance3D.new()
	mi.mesh = s.mesh(mats)
	frame.add_child(mi)
	for lx: float in [near - 12.0, near - 32.0]:
		var l := OmniLight3D.new()
		l.position = Vector3(lx, 4.2, -3.0)
		l.omni_range = 8.0
		l.light_color = Color(1, 0.78, 0.5)
		l.light_energy = 2.2
		frame.add_child(l)


# --- driving ----------------------------------------------------------------------

## The puddles mirror the lamps where they really stand (LOW, MID, HIGH differ).
func _light_road() -> void:
	if _road_mat == null or lights == null or lights._every == _lamps_shown:
		return
	_lamps_shown = lights._every
	_road_mat.set_shader_parameter("lamp_gap", lights._every * STEP)
	_road_mat.set_shader_parameter("windows", 0.0 if D18StreetLights.level() == "low" else _r("windows"))


## By itself: up the lane, round the corner, into his lane on the road.
func _drive_out() -> void:
	intro = true
	_i = LANE_AT
	_lead_at = (LANE_AT + 4) * STEP
	_out_at = 0.0
	speed = _f("lane_speed")
	var o := _points[LANE_AT]
	var ahead := _dirs[LANE_AT]
	var right := ahead.cross(Vector3.UP)
	var half := _f("half_width")
	var last := LANE_AT + 8
	_out.clear_points()
	_out.bake_interval = 0.5
	_out.add_point(o - right * (half + 46.0))
	_out.add_point(o - right * (half + 5.0), Vector3.ZERO, right * 9.0)
	_out.add_point(_at(LANE_AT + 4, -1.8), -_dirs[LANE_AT + 4] * 9.0, _dirs[LANE_AT + 4] * 5.0)
	_out.add_point(_at(last, -1.8), -_dirs[last] * 5.0)
	_yaw = atan2(-right.x, -right.z)
	_cam_yaw = _yaw
	car.position = _out.sample_baked(0.0)
	_ui.visible = false


func _step_drive_out(delta: float) -> void:
	_t += delta
	var length := _out.get_baked_length()
	# Slower into the corner, then full power out of it.
	var corner := 1.0 - clampf(absf(_out_at - 50.0) / 22.0, 0.0, 1.0)
	var want := lerpf(_f("lane_top"), _f("corner_speed"), corner)
	var pulling := speed < want
	speed = move_toward(speed, want, delta * (_f("accel") if pulling else 20.0))
	_out_at += speed * delta
	var here := _out.sample_baked(_out_at, true)
	var next := _out.sample_baked(minf(_out_at + 1.5, length), true)
	var to := next - here
	var before := _yaw
	if to.length() > 0.05:
		_yaw = lerp_angle(_yaw, atan2(-to.x, -to.z), 1.0 - exp(-12.0 * delta))
	var bend := clampf(-angle_difference(before, _yaw) / maxf(delta, 0.001) / 1.6, -1.0, 1.0)
	_steer = lerpf(_steer, bend, 1.0 - exp(-8.0 * delta))
	car.position = here
	_push = lerpf(_push, 1.0 if pulling else -0.4, 1.0 - exp(-5.0 * delta))
	_kick = 0.0
	scraping = false
	_show_car(delta, false, pulling)
	_lead_at += (6.0 if _out_at < 40.0 else speed * 1.15) * delta
	_lead_speed = speed
	_set_lead()
	if lights:
		lights.follow(maxf((car.position - _points[LANE_AT]).dot(_dirs[LANE_AT]), 0.0) + LANE_AT * STEP)
	_move_camera(delta)
	if _out_at >= length - 0.2:
		_i = LANE_AT + 7
		_keep_on_road(0.0)
		_rel = clampf(angle_difference(_road_yaw, _yaw), -0.3, 0.3)
		_hand_over()


## Now it is the player's car.
func _hand_over() -> void:
	intro = false
	_ui.visible = true
	if race:
		race.begin()
	_show_ui()
	var go := _text(str(_c("go_text") if race == null else D19Race._c("go_text")), 70, Color(1, 0.85, 0.25))
	go.offset_top = 170
	go_label = go
	var t := create_tween()
	t.tween_interval(2.0)
	t.tween_property(go, "modulate:a", 0.0, 0.6)
	taken_over.emit()

func start() -> void:
	visible = true
	running = true
	cam.make_current()
	_build_ui()
	speed = _f("start_speed")
	if D18Engine.on():
		engine = D18Engine.new()
		add_child(engine)
		engine.popped.connect(car.backfire)
	else:
		AudioCues.play("sc_loop")
		AudioCues.set_volume_db("sc_loop", _f("engine_db"))
	_voice = true
	_place(-1.8)
	if lane_start():
		_drive_out()
	else:
		_hand_over()


static func nitro_on() -> bool:
	return Config.has_value("d18_nitro", "enabled") and bool(Config.value("d18_nitro", "enabled"))


static func _n(key: String) -> float:
	return float(Config.value("d18_nitro", key))


func gas() -> bool:
	return Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP) or _held("GAS")


func brake() -> bool:
	return Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_SPACE) or _held("BRAKE")


func nitro_input() -> bool:
	return Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_N) or _held("NITRO")


func steer_input() -> float:
	var s := 0.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT) or _held("LEFT"):
		s -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT) or _held("RIGHT"):
		s += 1.0
	return s


func _held(key: String) -> bool:
	return _buttons.has(key) and (_buttons[key] as TouchButton).held


## Every drawn frame (not the 60 fixed steps), so it is smooth on any screen.
func _process(delta: float) -> void:
	if not running:
		return
	delta = minf(delta, 0.05)
	_light_road()
	if intro:
		_step_drive_out(delta)
		return
	if race and race.dead:
		_t += delta
		race.step_end(delta)
		return
	time += delta
	_t += delta
	if race == null:
		var want := steer_input() if not over else 0.0
		_steer = move_toward(_steer, want, delta * (_f("steer_quick") if want != 0.0 else _f("steer_back")))
	var braking := brake() and not over
	_step_nitro(delta, braking)
	var power := (gas() or burning) and not braking and not over
	_step_speed(delta, power, braking)
	top_seen = maxf(top_seen, speed)
	if race:
		race.step(delta)
		if race.dead:
			return
	else:
		_step_steering(delta)
	_push = lerpf(_push, -1.0 if braking and speed > 1.0 else (1.0 if power else 0.0), 1.0 - exp(-5.0 * delta))
	_kick = lerpf(_kick, 1.0 if burning else 0.0, 1.0 - exp(-(6.0 if burning else 3.0) * delta))
	_show_car(delta, braking)
	if race:
		race.step_lead(delta)
	else:
		_move_lead(delta)
	_move_camera(delta)
	if lights:
		lights.follow(_i * STEP + (car.position - _points[_i]).dot(_dirs[_i]))
	_show_ui()
	if time >= (D19Race._f("seconds") if race else _f("seconds")) and not over and not (race and race.blockade):
		_finish()


## Held: it burns until the bar is empty; it needs `least` to light up.
func _step_nitro(delta: float, braking: bool) -> void:
	var ask := nitro_on() and nitro_input() and not braking and not over
	if burning and nitro <= 0.0:
		_spent = true  # empty: let go before it lights again
		if _buttons.has("NITRO") and (_buttons.NITRO as TouchButton).latch:
			(_buttons.NITRO as TouchButton).let_go()
	elif _buttons.has("NITRO") and (_buttons.NITRO as TouchButton).latch and (braking or over or not burning and nitro <= _n("least")):
		(_buttons.NITRO as TouchButton).let_go()
	elif not nitro_input():
		_spent = false
	burning = ask and not _spent and nitro > (0.0 if burning else _n("least"))
	if burning:
		nitro = maxf(nitro - delta / _n("burn_seconds"), 0.0)
	else:
		nitro = minf(nitro + delta / _n("refill_seconds"), 1.0)


func _step_speed(delta: float, power: bool, braking: bool) -> void:
	var top := _n("top") if burning else _f("top")
	top *= 1.0 - _f("scrub") * absf(_steer)  # bends cost a little speed
	if over:
		speed = move_toward(speed, _f("cruise"), delta * 14.0)
	elif braking:
		speed = maxf(speed - _f("brake") * delta, 0.0)
	elif speed > top:  # the nitrous is out: back to the normal top speed
		speed = maxf(speed - _n("fade") * delta, top)
	elif power:
		var pull := _f("accel") * (1.0 - 0.72 * speed / top)
		if burning:
			pull += _n("accel")
		if engine and engine.cut > 0.0:
			pull *= 0.25
		speed = minf(speed + pull * delta, top)
	else:
		speed = maxf(speed - _f("coast") * delta, 0.0)


## Arcade steering: the stick sets the car's angle to the ROAD. The road's own
## bends are mostly followed for him (`follow`), and letting go straightens
## the car, so it stays calm at any speed.
func _step_steering(delta: float) -> void:
	var share := clampf(speed / _f("top"), 0.0, 1.0)
	var most := lerpf(_f("angle_slow"), _f("angle_fast"), share)
	var quick := _f("grip") if absf(_steer) > 0.05 else _f("straighten")
	_rel = lerpf(_rel, -_steer * most, (1.0 - exp(-quick * delta)) * clampf(speed / 6.0, 0.0, 1.0))
	if over:  # he drives on by himself behind the words
		_rel = lerpf(_rel, clampf(_side * 0.03, -0.2, 0.2), 1.0 - exp(-4.0 * delta))
	var before := _road_yaw
	_yaw = _road_yaw + _rel
	car.position += Vector3(-sin(_yaw), 0, -cos(_yaw)) * speed * delta
	_keep_on_road(delta)
	_rel -= angle_difference(before, _road_yaw) * (0.0 if over else 1.0 - _f("follow"))
	_yaw = _road_yaw + _rel


## The kerbs: he slides along them and loses some speed, he never leaves the road.
func _keep_on_road(delta: float) -> void:
	while _i < _points.size() - 3 and (car.position - _points[_i + 1]).dot(_dirs[_i + 1]) > 0.0:
		_i += 1
	while _i > 0 and (car.position - _points[_i]).dot(_dirs[_i]) < 0.0:
		_i -= 1
	var along := (car.position - _points[_i]).dot(_dirs[_i])
	if along < 0.0:
		car.position -= _dirs[_i] * along  # (not back past the start)
		along = 0.0
	# Between two road points, so bends are smooth.
	var k := clampf(along / STEP, 0.0, 1.0)
	var dir := _dirs[_i].lerp(_dirs[_i + 1], k).normalized()
	var mid := _points[_i].lerp(_points[_i + 1], k)
	_road_yaw = atan2(-dir.x, -dir.z)
	var right := dir.cross(Vector3.UP)
	_side = (car.position - mid).dot(right)
	var limit := _f("half_width") - 1.1
	var was := scraping
	scraping = absf(_side) > limit
	if scraping:
		car.position -= right * (_side - signf(_side) * limit)
		_side = signf(_side) * limit
		if _rel * _side < 0.0:  # turned into the kerb: along it instead
			_rel = lerpf(_rel, 0.0, 1.0 - exp(-14.0 * delta))
		speed = maxf(speed - _f("scrape") * delta, minf(speed, 14.0))
		scraping = speed > 3.0
		if scraping and not was:
			kerb_hits += 1
	if _i >= _points.size() - 40:
		speed = minf(speed, maxf((_points.size() - _i - 5) * 2.5, 0.0))


func _show_car(delta: float, braking: bool, power := gas()) -> void:
	var share := clampf(speed / _f("top"), 0.0, 1.0)
	_slip = lerpf(_slip, _steer * share * _f("slip"), 1.0 - exp(-7.0 * delta))
	car.rotation.y = _yaw - _slip  # the nose points into the turn a little more
	car.speed = speed
	car.steer = -_steer * lerpf(0.42, 0.16, share)
	car.lean = _steer * share * 0.06
	car.pitch = _push * (0.02 if _push > 0.0 else 0.03) + _kick * 0.022
	car.flame = _kick
	if engine:
		var skid := clampf((absf(_steer) * share - 0.72) * 2.2, 0.0, 0.6)
		if braking and speed > 12.0:
			skid = maxf(skid, 0.75)
		engine.fade = move_toward(engine.fade, 0.22, delta * 0.5) if over else 1.0
		engine.update(delta, speed, power and not braking and not over, burning, skid, scraping, _steer)
		_step_passes()
	elif _voice:
		AudioCues.set_pitch("sc_loop", 0.55 + 0.7 * fmod(speed / _f("top") * 2.4, 1.0) + speed / _f("top") * 0.7)


## Lamps and signs rushing by are heard, louder on the side he is nearer to.
func _step_passes() -> void:
	var along := _i * STEP + (car.position - _points[_i]).dot(_dirs[_i])
	var gap := lights._every * STEP if lights else 32.0
	var row := int(along / gap)
	if row != _passed:
		_passed = row
		var near := clampf(_side / _f("half_width"), -1.0, 1.0)
		var s := 1 if near > 0.0 else -1
		engine.passed(s, 0.45 + 0.55 * absf(near), speed)
		if randf() < 0.35:
			engine.passed(-s, 0.35, speed)
	var gantry := int((along - 56.0) / (_f("chunk") if race == null else D19Race.CHUNK * D19Race.SIGN_EVERY))
	if gantry != _passed_sign:
		_passed_sign = gantry
		if gantry > 0 and (race or gantry <= (_c("signs") as Array).size()):
			engine.passed(0, 1.0, speed)


func _move_lead(delta: float) -> void:
	var gap := _lead_at - _i * STEP
	_lead_speed = move_toward(_lead_speed, clampf(speed + (_f("lead_gap") - gap) * 0.8, 12.0, _n("top") + 8.0), 45.0 * delta)
	_lead_at = minf(_lead_at + _lead_speed * delta, (_points.size() - 3) * STEP)
	_set_lead()


func _set_lead() -> void:
	var i := int(_lead_at / STEP)
	var k := _lead_at / STEP - i
	var dir := _dirs[i].lerp(_dirs[i + 1], k).normalized()
	lead.position = _points[i].lerp(_points[i + 1], k) + dir.cross(Vector3.UP) * (2.6 if race == null else race.lead_side)
	lead.rotation.y = atan2(-dir.x, -dir.z)
	lead.speed = _lead_speed


func _place(side: float) -> void:
	_i = 2
	car.position = _at(_i, side)
	_road_yaw = atan2(-_dirs[_i].x, -_dirs[_i].z)
	_side = side
	_rel = 0.0
	_yaw = _road_yaw
	_cam_yaw = _yaw
	car.rotation.y = _yaw
	_move_lead(0.0)
	_move_camera(0.0)


## Tied to the car (only its turning lags), low and close; faster = wider view,
## nitrous = the car pulls away and the view opens with a kick.
func _move_camera(delta: float) -> void:
	_cam_yaw = lerp_angle(_cam_yaw, _yaw, 1.0 - exp(-_f("cam_turn") * delta))
	var share := clampf(speed / _f("top"), 0.0, 1.0)
	var back := Vector3(sin(_cam_yaw), 0, cos(_cam_yaw))
	var far := lerpf(5.0, 5.7, share) + maxf(_push, -0.6) * 0.35 + _kick * _n("cam_back")
	var up := lerpf(1.95, 1.6, share)
	if race and race.chase:  # the police behind him are seen too
		far += race.chase.view * D19Chase._f("cam_back")
		up += race.chase.view * D19Chase._f("cam_up")
	var shake := _f("shake") * share * share + _n("shake") * _kick
	if scraping:
		shake += 0.03
	if race:
		shake += race.shake
	var tremble := Vector3(sin(_t * 47.0) + sin(_t * 71.3), sin(_t * 59.0 + 1.0) + sin(_t * 83.7), 0.0) * 0.5 * shake
	cam.position = car.position + back * far + Vector3.UP * up + tremble
	cam.look_at(car.global_position - back * 9.0 + Vector3.UP * 0.85 + tremble * 0.5, Vector3.UP)
	cam.rotate_object_local(Vector3.BACK, _steer * share * -0.025)
	cam.fov = lerpf(60.0, _f("fov_fast"), share) + _kick * _n("fov")


func _show_ui() -> void:
	_speed_label.text = "%d km/h" % roundi(speed * 3.6)
	if engine:
		_gear_label.text = "GEAR %d" % engine.gear
	if _bar:
		_bar.size.x = 420.0 * nitro
		_bar.color = Color(1, 1, 1) if burning else (Color(0.2, 0.65, 1) if nitro > _n("least") else Color(0.45, 0.5, 0.55))
		(_buttons.NITRO as TouchButton).modulate.a = 1.0 if burning or nitro > _n("least") else 0.45
	if _blur:
		# More the faster he goes; without nitrous there is none.
		var k := _kick * clampf((speed - _n("blur_from")) / (_n("top") - _n("blur_from")), 0.0, 1.0)
		_blur.visible = k > 0.01
		var m := _blur.material as ShaderMaterial
		m.set_shader_parameter("strength", k * _n("blur"))
		m.set_shader_parameter("streaks", k * _n("streaks"))


## GAS is held with the right thumb: NITRO sits on the left, one tap lights it (another puts it out).
static func _nitro_left() -> bool:
	return Config.has_value("d18_nitro", "left_side") and bool(Config.value("d18_nitro", "left_side"))


func _build_ui() -> void:
	if nitro_on():
		var under := CanvasLayer.new()
		under.layer = 39  # over the world, under the buttons
		add_child(under)
		_blur = ColorRect.new()
		_blur.set_anchors_preset(Control.PRESET_FULL_RECT)
		_blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/d18_nitro_blur.gdshader")
		m.set_shader_parameter("clear", _n("blur_clear"))
		_blur.material = m
		_blur.visible = false
		under.add_child(_blur)
	_ui = CanvasLayer.new()
	_ui.layer = 40
	add_child(_ui)
	var list: Array = [["LEFT", "<", 200.0, Color(0.25, 0.3, 0.4), Vector2(50, -260), 0.0], ["RIGHT", ">", 200.0, Color(0.25, 0.3, 0.4), Vector2(290, -260), 0.0],
			["GAS", "GAS", 230.0, Color(0.2, 0.6, 0.25), Vector2(-290, -300), 1.0], ["BRAKE", "BRAKE", 180.0, Color(0.8, 0.2, 0.15), Vector2(-510, -240), 1.0]]
	if nitro_on():
		list.append(["NITRO", str(Config.value("d18_nitro", "button")), 200.0, Color(0.1, 0.4, 0.95), Vector2(170, -490) if _nitro_left() else Vector2(-275, -530), 0.0 if _nitro_left() else 1.0])
	for item: Array in list:
		var b := TouchButton.new()
		b.setup(item[1], item[2], item[3])
		b.anchor_left = item[5]
		b.anchor_right = item[5]
		b.anchor_top = 1.0
		b.anchor_bottom = 1.0
		b.offset_left = item[4].x
		b.offset_top = item[4].y
		b.offset_right = item[4].x + item[2]
		b.offset_bottom = item[4].y + item[2]
		b.latch = item[0] == "NITRO" and _nitro_left()
		_ui.add_child(b)
		_buttons[item[0]] = b
	_speed_label = _text("", 58, Color.WHITE)
	_speed_label.offset_top = 14
	_gear_label = _text("", 28, Color(1, 0.85, 0.25))
	_gear_label.offset_top = 112
	if nitro_on():
		var frame := ColorRect.new()
		frame.color = Color(0, 0, 0, 0.55)
		frame.anchor_left = 0.5
		frame.anchor_right = 0.5
		frame.offset_left = -214
		frame.offset_right = 214
		frame.offset_top = 94
		frame.offset_bottom = 114
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(frame)
		_bar = ColorRect.new()
		_bar.position = Vector2(4, 4)
		_bar.size = Vector2(420, 12)
		_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(_bar)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_black)
	create_tween().tween_property(_black, "color:a", 0.0, 0.25)


func _text(words: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = words
	l.anchor_right = 1.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 12)
	_ui.add_child(l)
	return l


func _finish() -> void:
	over = true
	if race:
		race.finished()
	_show_controls(false)
	show_end_card()


## The screen darkens and the last words come.
## `dark`: how black the picture behind the words gets (1 = all black: Draft 20).
func show_end_card(dark := 0.6) -> void:
	var t := create_tween()
	if dark >= 1.0:
		_black.color.a = 1.0
	t.tween_property(_black, "color:a", dark, 1.2)
	t.tween_callback(_show_end)


func _show_controls(yes: bool) -> void:
	for b: TouchButton in _buttons.values():
		b.visible = yes
	_speed_label.visible = yes
	_gear_label.visible = yes
	if _bar:
		(_bar.get_parent() as Control).visible = yes


## The road's middle and direction `s` metres along it.
func road_at(s: float) -> Array:
	var i := clampi(int(s / STEP), 0, _points.size() - 2)
	var k := clampf(s / STEP - i, 0.0, 1.0)
	return [_points[i].lerp(_points[i + 1], k), _dirs[i].lerp(_dirs[i + 1], k).normalized()]


## Puts the car on the road (the race: `s` metres along, `side` from the middle).
func put_car(s: float, side: float, turned: float) -> void:
	var here := road_at(s)
	var dir: Vector3 = here[1]
	_i = clampi(int(s / STEP), 0, _points.size() - 3)
	_side = side
	_rel = turned
	_road_yaw = atan2(-dir.x, -dir.z)
	_yaw = _road_yaw + turned
	car.position = (here[0] as Vector3) + dir.cross(Vector3.UP) * side


func _show_end() -> void:
	var l := _text(str(_c("end_title")), 120, Color(1, 0.82, 0.2))
	l.offset_top = 380
	var b := Button.new()
	b.name = "PlayAgain"
	b.text = str(_c("again_text"))
	b.add_theme_font_size_override("font_size", 38)
	b.anchor_left = 0.5
	b.anchor_right = 0.5
	b.offset_left = -190
	b.offset_right = 190
	b.offset_top = 640
	b.offset_bottom = 740
	b.pressed.connect(func() -> void: play_again.emit())
	_ui.add_child(b)


func _exit_tree() -> void:
	AudioCues.stop("sc_loop")
