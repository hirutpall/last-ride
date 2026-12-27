class_name D29City
extends D24Island
## Draft 29: the Gauhati stage: the ground, the houses, the river, the trees, the walls round it all. It is a D24Island (and so a
## D22Palace) only so that Player 1, his parkour and the vehicles work here as there; nothing of the island is built.
##   houses   far: one plain mesh per square of 64 m (`_shell`); near him: the pieces of the house kit of Draft 27 (D27Kit, trim sheet)
##            with signs, poles, wires and kerbs (`_near`, worked out on another thread, taken away again behind him: `_stream`)
##   D29Flyovers the decks and ramps, D29Places the ghat, Latasil, tank, temples, market, mall, zoo
## Numbers: [d29_city] in data/draft4.cfg. The plan: D29Plan.

const CELL := 64.0
const STONE := Color(0.6, 0.59, 0.56)

var cells := {}            # Vector2i -> {houses, rect, shell, near, state (0 none, 1 worked out, 2 there), task}
var places: D29Places
var flyovers: D29Flyovers
var built_near := 0        # tests
var sun: DirectionalLight3D
var focus := Vector3.ZERO
var _img: Image
var _hard := {}             # Vector2i (128 m) -> StaticBody3D: one body cannot hold more than a few thousand shapes
var rim_body: StaticBody3D      # the thin walls round the streets (D24Jet flies through them)
var _gf := 4.0
var _fh := 3.0
var _slow := 0.0
var _tints: Array = []


static func c_(key: String) -> float:
	return float(Config.value("d29_city", key))


static func pair(key: String) -> float:
	return float((Config.value("d29_city", key) as Array)[0 if D19Detail.low() else 1])


# --- for the jetpack -----------------------------------------------------------------------------------------------------------

var _may := PackedByteArray()      # 8 m a field: 1 = inside the thin walls (`_walls`)
var _mw := 0


func _may_stand() -> void:
	var a := D29Plan.area()
	_mw = int(a.size.x / 8.0) + 2
	var h := int(a.size.y / 8.0) + 2
	_may.resize(_mw * h)
	for w: Array in D29Plan.d["walls"]:
		if absf(w[2] - w[0]) < 0.1:      # (from the left to the right every wall changes in to out)
			var x := roundi((w[0] - a.position.x) / 8.0)
			for z in range(roundi((minf(w[1], w[3]) - a.position.y) / 8.0), roundi((maxf(w[1], w[3]) - a.position.y) / 8.0)):
				if x >= 0 and x < _mw and z >= 0 and z < h:
					_may[z * _mw + x] ^= 1
	for z in h:
		var in_ := 0
		for x in _mw:
			in_ ^= _may[z * _mw + x]
			_may[z * _mw + x] = in_


func may_stand(x: float, z: float) -> bool:
	var a := D29Plan.area()
	var u := floori((x - a.position.x) / 8.0)
	var v := floori((z - a.position.y) / 8.0)
	return u >= 0 and v >= 0 and u < _mw and v * _mw + u < _may.size() and _may[v * _mw + u] == 1


func middle() -> Vector3:
	return Vector3(D29Plan.area().get_center().x, 0, D29Plan.area().get_center().y)


## 0.5 = in the streets, 0.94 = over the houses outside them, 1 = over the river, more = too far out.
func out_there(x: float, z: float) -> float:
	var r := D29Plan.area()
	var over := maxf(maxf(r.position.x - x, x - r.end.x), maxf(r.position.y - z, z - r.end.y))
	if over > 40.0:
		return 1.0 + (over - 40.0) / 60.0
	if z < _bank_z(x) - 1.0:
		return 1.0
	return 0.5 if may_stand(x, z) else 0.94


## JETPACK ROBOTICS (Draft 24) at its place in the plan: the same house, turned and moved.
var store := Transform3D()


func _store() -> void:
	var s := D29Plan.site("robotics")
	if s.is_empty() or not D24Robotics.allowed() or not bool(Config.value("d29_city", "store")):
		return
	var f := D29Places.frame_of(s)
	var turn := Basis(-f.basis.z, Vector3.UP, (-f.basis.z).cross(Vector3.UP))      # (its front looks along -x there)
	store = Transform3D(turn, f.origin - turn * D24Robotics.MID)
	if drawn.is_empty():
		drawn.append({"walls": []})
	_all_paints = _paints()
	_start()
	D24Robotics.build(self)
	var g := MeshInstance3D.new()
	g.name = "JetpackRobotics"
	g.mesh = _out.mesh({"town": D29Shapes.stuff()})
	g.transform = store
	add_child(g)
	_body.name = "JetpackRoboticsSolid"
	_body.transform = store
	add_child(_body)
	places.spots["robotics"] = store * (D24Robotics.MID + Vector3(-11.5, 0.05, 0))


func outside(_p: Vector3) -> bool:
	return true


func light_at(_p: Vector3) -> float:
	return 0.8


func step_lights(p: Vector3, _delta: float) -> void:
	focus = p


func shape_light(_who: Node) -> void:
	pass


func build() -> void:
	var t0 := Time.get_ticks_msec()
	town = true
	_rng.seed = 29
	D29Plan.read()
	D29Plan.on_road = on_road
	D29Plan._shut.clear()
	D29Plan._kerbs.clear()
	_img = (load("res://data/gauhati/gauhati_ground.png") as Texture2D).get_image()
	if _img.is_compressed():
		_img.decompress()
	_gf = float(Config.value("env_shops", "ground_floor_height"))
	_fh = float(Config.value("env_shops", "floor_height"))
	_tints = Config.value("d29_city", "walls")
	rim = DirectionalLight3D.new()
	rim.visible = false
	add_child(rim)
	_sun()
	_ground()
	_tell("ground")
	_river()
	_walls()
	_tell("river, walls")
	await get_tree().process_frame
	flyovers = D29Flyovers.new()
	add_child(flyovers)
	flyovers.build(self)
	_tell("flyovers")
	await get_tree().process_frame
	await _houses()
	_tell("houses")
	places = D29Places.new()
	add_child(places)
	await places.build(self)
	_tell("places")
	if D29Sides.on():      # Draft 29.7
		var s := D29Sides.new()
		s.plan(self)
		sides = s
		_tell("road sides")
	_green()
	_tell("green")
	_country()
	_tell("country")
	_store()
	_may_stand()
	for k: Vector2i in _hard:
		add_child(_hard[k])
	_tell("solids")
	done = true
	print("[D29City] %d houses in %d squares, built in %d ms (d29_city.gd build)" % [D29Plan.d["houses"].size(), cells.size(), Time.get_ticks_msec() - t0])


var _then := 0


func _tell(what: String) -> void:
	var t := Time.get_ticks_msec()
	if _then > 0:
		print("[D29City]   %s: %d ms" % [what, t - _then])
	_then = t


func body(n: String) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = n
	b.collision_layer = LAYER
	b.collision_mask = 0      # (into the tree when all its shapes are there: else each one costs more than the last)
	return b


func _own(at: Vector3) -> StaticBody3D:
	var k := Vector2i(floori(at.x / 128.0), floori(at.z / 128.0))
	if not _hard.has(k):
		_hard[k] = body("Solid_%d_%d" % [k.x, k.y])
	return _hard[k]


func solid(size: Vector3, at: Vector3, basis_ := Basis()) -> void:
	if not basis_.is_finite():      # (a piece without length has no direction)
		return
	var s := BoxShape3D.new()
	s.size = size
	var c := CollisionShape3D.new()
	c.shape = s
	c.transform = Transform3D(basis_, at)
	_own(at).add_child(c)


func solid_points(p: PackedVector3Array) -> void:
	var s := ConvexPolygonShape3D.new()
	s.points = p
	var c := CollisionShape3D.new()
	c.shape = s
	_own(p[0]).add_child(c)


func solid_faces(f: PackedVector3Array) -> void:
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(f)
	var c := CollisionShape3D.new()
	c.shape = s
	_own(Vector3(1e5, 0, 1e5)).add_child(c)      # (the big ones: ground, decks)


# --- light and air ---------------------------------------------------------------------------------------------------------

func _sun() -> void:
	sun = DirectionalLight3D.new()
	sun.light_color = Config.value("d29_city", "sun_color")
	sun.light_energy = c_("sun")
	sun.basis = Basis.looking_at((Config.value("d29_city", "sun_dir") as Vector3).normalized())
	D29Look.light(sun, null)
	sun.shadow_enabled = pair("shadow") > 0.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if D19Detail.low() else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = maxf(pair("shadow"), 10.0)
	sun.shadow_blur = 0.8
	sun.shadow_bias = 0.06
	add_child(sun)


func air() -> Environment:
	var e := Environment.new()
	var s := Sky.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d29_sky.gdshader")
	s.sky_material = m
	s.radiance_size = Sky.RADIANCE_SIZE_64 if D19Detail.low() else Sky.RADIANCE_SIZE_128
	s.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY
	e.sky = s
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Config.value("d29_city", "ambient_color")
	e.ambient_light_energy = c_("ambient")
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = c_("exposure")
	e.fog_enabled = true
	e.fog_light_color = Config.value("d29_city", "haze_color")
	e.fog_density = c_("haze")
	e.fog_sky_affect = 0.0
	D29Look.light(null, e)
	return e


# --- the ground and the river -------------------------------------------------------------------------------------------------

## Metres inside a road at `p` (less than 0: beside it).
func on_road(p: Vector3) -> float:
	return (_look(p).r - 0.5) * 12.0


## The same for road and footpath.
func on_path(p: Vector3) -> float:
	return (_look(p).g - 0.5) * 12.0


func _look(p: Vector3) -> Color:
	var a := D29Plan.area()
	var u := clampf((p.x - a.position.x) / a.size.x * _img.get_width() - 0.5, 0.0, _img.get_width() - 1.01)
	var v := clampf((p.z - a.position.y) / a.size.y * _img.get_height() - 0.5, 0.0, _img.get_height() - 1.01)
	var x := int(u)
	var y := int(v)
	return _img.get_pixel(x, y).lerp(_img.get_pixel(x + 1, y), u - x).lerp(_img.get_pixel(x, y + 1).lerp(_img.get_pixel(x + 1, y + 1), u - x), v - y)


## The river's edge as points; the land lies south of it.
static var _banks := PackedVector2Array()


static func bank() -> PackedVector2Array:
	if not _banks.is_empty():
		return _banks
	var b := PackedVector2Array()
	for q: Array in D29Plan.d["bank"]:
		if b.is_empty() or q[0] > b[-1].x + 0.5:
			b.append(Vector2(q[0], q[1]))
	_banks = b
	return b


func _ground() -> void:
	var a := D29Plan.area()
	var water: Array = [_river_shape()]
	for e: Dictionary in D29Plan.d["areas"]:
		if e["k"] in ["tank", "pond"]:
			water.append(D29Plan.flat(e["p"]))
	var st := PackedVector3Array()
	var step := 80.0
	for ix in range(-4, int(a.size.x / step) + 3):
		for iz in range(-1, int(a.size.y / step) + 3):
			var r := Rect2(a.position + Vector2(ix, iz) * step, Vector2.ONE * step)
			var parts: Array = [PackedVector2Array([r.position, r.position + Vector2(step, 0), r.end, r.position + Vector2(0, step)])]
			for w: PackedVector2Array in water:
				var next: Array = []
				for p: PackedVector2Array in parts:
					next.append_array(Geometry2D.clip_polygons(p, w))
				parts = next
			for p: PackedVector2Array in parts:
				var t := Geometry2D.triangulate_polygon(p)
				for i in range(0, t.size(), 3):
					var q := [p[t[i]], p[t[i + 1]], p[t[i + 2]]]
					if ((q[1] - q[0]) as Vector2).cross(q[2] - q[0]) < 0.0:
						q.reverse()
					for v: Vector2 in q:
						st.append(Vector3(v.x, 0, v.y))
	var n := PackedVector3Array()
	n.resize(st.size())
	n.fill(Vector3.UP)
	var m := _flat_mesh(st, n)
	var mat := D29Look.ground()
	var photos := mat != null
	if not photos:
		mat = ShaderMaterial.new()
		mat.shader = load("res://shaders/d29_ground.gdshader")
	mat.set_shader_parameter("plan", load("res://data/gauhati/gauhati_ground.png"))
	mat.set_shader_parameter("area", Vector4(a.position.x, a.position.y, a.size.x, a.size.y))
	if not photos:
		D27Place._fill(mat)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.name = "Ground"
	add_child(m)
	solid_faces(st)


func _flat_mesh(v: PackedVector3Array, n: PackedVector3Array) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var m := MeshInstance3D.new()
	m.mesh = am
	return m


func _river_shape() -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(-1700, bank()[0].y + 700)])      # (the river turns south behind Panbazar)
	p.append_array(bank())
	p.append(Vector2(2700, bank()[-1].y - 700))
	p.append(Vector2(2700, -3200))
	p.append(Vector2(-1700, -3200))
	return p


func water(shape: PackedVector2Array, y: float, deep: Color, flow: Vector2, rough: float) -> MeshInstance3D:
	var v := PackedVector3Array()
	var t := Geometry2D.triangulate_polygon(shape)
	for i in range(0, t.size(), 3):
		var q := [shape[t[i]], shape[t[i + 1]], shape[t[i + 2]]]
		if ((q[1] - q[0]) as Vector2).cross(q[2] - q[0]) < 0.0:
			q.reverse()
		for e: Vector2 in q:
			v.append(Vector3(e.x, y, e.y))
	var n := PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.UP)
	var m := _flat_mesh(v, n)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/d29_water.gdshader")
	mat.set_shader_parameter("depth_col", deep)
	mat.set_shader_parameter("flow", flow)
	mat.set_shader_parameter("rough", rough)
	mat.set_shader_parameter("sky", Config.value("d29_city", "haze_color"))
	D27Place._fill(mat)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _railing(r: D29Shapes) -> void:
	var m := r.node(170.0 if D19Detail.low() else 320.0, false)
	m.name = "Railing"
	add_child(m)


func _river() -> void:
	water(_river_shape(), c_("river"), Config.value("d29_city", "river_color"), Vector2(-0.045, 0.018), 1.0).name = "River"
	var g := D29Shapes.new().paints({"wall": Color(0.46, 0.44, 0.4, D24Boxes.ROOF), "rail": Color(0.3, 0.42, 0.42, D24Boxes.PLAIN), "stone": Color(0.62, 0.6, 0.55, D24Boxes.ROOF),
		"wood": Color(0.23, 0.33, 0.2, D24Boxes.PLAIN), "far": Color(0.42, 0.5, 0.44, D24Boxes.PLAIN), "iron": Color(0.45, 0.48, 0.5, D24Boxes.PLAIN),
		"beige": Color(0.74, 0.63, 0.47, 0.85), "cream": Color(0.82, 0.77, 0.64, 0.85), "yellow": Color(0.82, 0.62, 0.13, D24Boxes.PLAIN), "dark": Color(0.06, 0.06, 0.07, D24Boxes.PLAIN)})
	var b := bank()
	var new := D29Centre.on()
	var r := D29Shapes.new().paints(g.paint)      # (the railing in pieces: far ones are left out)
	var since := 0.0
	var gh := D29Plan.site("ghat")
	var mid := Vector2(gh["c"][0], gh["c"][1])
	for i in range(1, b.size()):
		var p := Vector3(b[i - 1].x, 0, b[i - 1].y)
		var q := Vector3(b[i].x, 0, b[i].y)
		g.quad("wall", q + Vector3.DOWN * 5, p + Vector3.DOWN * 5, p, q)
		var m := (b[i] + b[i - 1]) / 2
		if m.distance_to(mid) < c_("ghat_half") + 2.0:
			continue
		var way := (q - p).normalized()
		var long := p.distance_to(q)
		var bas := Basis(way, Vector3.UP, way.cross(Vector3.UP))
		solid(Vector3(long + 0.3, 1.0, 0.3), (p + q) / 2 + Vector3.UP * 0.5, bas)
		solid(Vector3(long + 0.3, 9.0, 0.3), (p + q) / 2 + Vector3.UP * 5.4 + way.cross(Vector3.UP) * 0.3 * signf(-way.cross(Vector3.UP).z), bas)
		if new:      # Draft 29.7: carved beige pillars at the promenade, a cream wall with yellow ones up the river
			if m.x < 420.0:
				D29Centre.railing(r, p, q, bas, "beige", "beige", "dark", 3.2, true)
			else:
				D29Centre.railing(r, p, q, bas, "cream", "yellow", "", 3.0)
			since += long
			if since > 90.0:
				_railing(r)
				r = D29Shapes.new().paints(g.paint)
				since = 0.0
			continue
		g.box("stone", Vector3(long + 0.1, 0.42, 0.34), (p + q) / 2 + Vector3.UP * 0.21, bas)
		for y: float in [0.68, 0.98]:
			g.box("rail", Vector3(long, 0.05, 0.05), (p + q) / 2 + Vector3.UP * y, bas)
		for k in maxi(int(long / 2.2), 1):
			g.box("rail", Vector3(0.07, 0.62, 0.07), p + way * (k + 0.5) * long / maxi(int(long / 2.2), 1) + Vector3.UP * 0.7, bas)
	if new and not r.empty():
		_railing(r)
	var rail := g.node(0.0, false)
	rail.name = "Bank"
	add_child(rail)
	# Only to look at: the far bank, a green river island, the long bridge up the river.
	var f := D29Shapes.new().paints({"wood": Color(0.36, 0.45, 0.36, D24Boxes.PLAIN), "far": Color(0.58, 0.64, 0.6, D24Boxes.PLAIN), "iron": Color(0.6, 0.64, 0.66, D24Boxes.PLAIN)})
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for i in 74:
		f.turned("far", Vector3(-1740 + i * 62, -4, -1180 - 1150 * smoothstep(-300.0, 900.0, -1740.0 + i * 62) + rng.randf_range(-40, 60)), [[70.0, 0.0], [52.0, 9.0 + rng.randf() * 8.0], [20.0, 16.0 + rng.randf() * 12.0], [0.0, 20.0 + rng.randf() * 14.0]], 7)
	for i in 26:
		var o := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 34.0
		var h := 15.0 * (1.0 - o.length() / 46.0)
		f.turned("wood", Vector3(-904 + o.x * 2.6, -4 + h * 0.7, -168 + o.y * 1.2), [[8.0, -3.0], [7.0, 4.0], [4.0, 8.0], [0.0, 9.5]], 7)
	for x: float in [-60.0, 0.0, 55.0]:      # (the island in the river before Panbazar, at its real place)
		f.turned("wood", Vector3(-904 + x, -4, -168 - x * 0.2), [[58.0, 0.0], [44.0, 6.0], [24.0, 12.0], [0.0, 16.0]], 12)
	var a0 := Vector3(-1500, 7, 60)
	var a1 := Vector3(-1660, 7, -1150)
	var d := (a1 - a0) / 18.0
	for i in 18:
		var p := a0 + d * i
		f.bar("iron", p, p + d, 5.0, 1.4)
		f.post("iron", 2.6, 14.0, p + Vector3.DOWN * 13, 8)
		for k in 4:
			var s := p + d * (k / 4.0)
			f.bar("iron", s, s + d / 8.0 + Vector3.UP * 9, 0.9)
			f.bar("iron", s + d / 8.0 + Vector3.UP * 9, s + d / 4.0, 0.9)
		f.bar("iron", p + Vector3.UP * 9, p + d + Vector3.UP * 9, 1.0)
	var far := f.node(0.0, false)
	far.name = "FarBank"
	add_child(far)


## Nobody walks or drives out of the city: thin walls nobody sees (the plan's `walls`), round what is built.
func _walls() -> void:
	var b := body("Rim")
	for w: Array in D29Plan.d["walls"]:
		var s := BoxShape3D.new()
		s.size = Vector3(absf(w[2] - w[0]) + 0.4, 26, absf(w[3] - w[1]) + 0.4)
		var c := CollisionShape3D.new()
		c.shape = s
		c.position = Vector3((w[0] + w[2]) / 2.0, 10, (w[1] + w[3]) / 2.0)
		b.add_child(c)
	add_child(b)
	rim_body = b
	shore = b      # (D24Jet: he flies over them)


# --- houses ------------------------------------------------------------------------------------------------------------------------

func _houses() -> void:
	var list: Array = D29Plan.d["houses"]
	for i in list.size():
		var h: Dictionary = list[i]
		var p := D29Plan.flat(h["p"])
		var m := Vector2.ZERO
		for q in p:
			m += q / p.size()
		var own := RandomNumberGenerator.new()
		own.seed = hash(i * 7919 + 3)
		var t: Color = _tints[own.randi() % _tints.size()]
		var k := own.randf_range(0.88, 1.08)
		var e := {"poly": p, "mid": m, "f": int(h["f"]), "k": h["k"], "real": h["real"], "seed": hash(i * 31 + 5), "tint": Color(minf(t.r * k, 1), minf(t.g * k, 1), minf(t.b * k, 1)), "shops": []}
		e["top"] = _gf + (e["f"] - 1) * _fh
		for s in p.size():
			var a := p[s]
			var b := p[(s + 1) % p.size()]
			var on := false
			if h["real"]:
				var o := _outward(p, s)
				var c := (a + b) / 2 + o * 3.4
				on = a.distance_to(b) > 4.0 and on_path(Vector3(c.x, 0, c.y)) > -1.0
			else:
				on = s == 0
			(e["shops"] as Array).append(on)
		var key := Vector2i((m / CELL).floor())
		if not cells.has(key):
			cells[key] = {"houses": [], "rect": Rect2(Vector2(key) * CELL, Vector2.ONE * CELL), "shell": null, "near": null, "state": 0, "task": -1, "got": {}}
		cells[key]["houses"].append(e)
		_house_solid(e)
		if i % 160 == 0:
			await get_tree().process_frame
	for r: Dictionary in D29Plan.d["roads"]:     # (squares with a road but no house have poles and kerbs too)
		for q: Array in r["p"]:
			var key := Vector2i((Vector2(q[0], q[2]) / CELL).floor())
			if not cells.has(key):
				cells[key] = {"houses": [], "rect": Rect2(Vector2(key) * CELL, Vector2.ONE * CELL), "shell": null, "near": null, "state": 0, "task": -1, "got": {}}
	var keys := cells.keys()
	var made := {}
	for k: Vector2i in keys:
		made[k] = null
	D29Shapes.stuff()
	var id := WorkerThreadPool.add_group_task(func(i: int) -> void: made[keys[i]] = _shell(cells[keys[i]]["houses"]), keys.size())
	while not WorkerThreadPool.is_group_task_completed(id):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(id)
	for k: Vector2i in keys:
		var h := Node3D.new()
		h.name = "Far_%d_%d" % [k.x, k.y]
		add_child(h)
		cells[k]["shell"] = h
		var s: Array = made[k][0]
		if not s[0].is_empty():
			h.add_child(_far_mesh(s))
		var tin: D29Shapes = made[k][1]
		if not tin.empty():     # the Assam-type houses are the same near and far
			var mi := tin.node(pair("house_end"))
			add_child(mi)


func _far_mesh(s: Array) -> MeshInstance3D:
	if _skin == null:
		_skin = StandardMaterial3D.new()
		_skin.vertex_color_use_as_albedo = true
		_skin.vertex_color_is_srgb = true
		_skin.roughness = 0.9
		_skin.albedo_texture = D27Real.picture("trim_color")
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = s[0]
	a[Mesh.ARRAY_NORMAL] = s[1]
	a[Mesh.ARRAY_COLOR] = s[2]
	a[Mesh.ARRAY_TEX_UV] = s[3]
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = D29Look.far() if D29Look.far() else _skin
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = pair("house_end")
	return mi


var _skin: StandardMaterial3D


## Which way the side number `i` of a house looks (outwards).
static func _outward(p: PackedVector2Array, i: int) -> Vector2:
	var s := 0.0
	for k in p.size():
		s += p[k].cross(p[(k + 1) % p.size()])
	var t := (p[(i + 1) % p.size()] - p[i]).normalized()
	return Vector2(t.y, -t.x) * signf(s)


## Its sides as the kit wants them: [corner, along, out, length, number].
static func _edges(p: PackedVector2Array) -> Array:
	var o: Array = []
	for i in p.size():
		var n := _outward(p, i)
		var along := Vector2(n.y, -n.x)
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		if (b - a).dot(along) < 0.0:
			var x := a
			a = b
			b = x
		o.append([Vector3(a.x, 0, a.y), Vector3(along.x, 0, along.y), Vector3(n.x, 0, n.y), a.distance_to(b), i])
	return o


func _house_solid(h: Dictionary) -> void:
	var p: PackedVector2Array = h["poly"]
	var high: float = 3.1 if h["k"] == "assam" else h["top"]
	if p.size() == 4 and not h["real"]:
		var u := p[1] - p[0]
		var v := p[3] - p[0]
		var x := Vector3(u.x, 0, u.y).normalized()
		solid(Vector3(u.length(), high, v.length()), Vector3(h["mid"].x, high / 2, h["mid"].y), Basis(x, Vector3.UP, x.cross(Vector3.UP)))
	else:
		for q: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(p):
			var pts := PackedVector3Array()
			for e in q:
				pts.append(Vector3(e.x, 0, e.y))
				pts.append(Vector3(e.x, high, e.y))
			solid_points(pts)
	if h["k"] == "assam":
		var f := _assam_frame(h)
		var w: float = f[1]
		var l: float = f[2]
		var pts := PackedVector3Array()
		for z: float in [-l / 2 - 0.6, l / 2 + 0.6]:
			for x: float in [-w / 2 - 0.6, w / 2 + 0.6]:
				pts.append(f[0] * Vector3(x, 2.95, z))
			pts.append(f[0] * Vector3(0, 3.1 + w * 0.27, z))
		solid_points(pts)


## An oblong round its corners: [Transform3D (x across, z along the ridge), width, length].
static func _assam_frame(h: Dictionary) -> Array:
	var p: PackedVector2Array = h["poly"]
	var best := 0
	for i in p.size():
		if p[i].distance_to(p[(i + 1) % p.size()]) > p[best].distance_to(p[(best + 1) % p.size()]):
			best = i
	var t := (p[(best + 1) % p.size()] - p[best]).normalized()
	var n := t.orthogonal()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in p:
		var e := Vector2(q.dot(n), q.dot(t))
		lo = lo.min(e)
		hi = hi.max(e)
	var m := (lo + hi) / 2
	var c := n * m.x + t * m.y
	var z := Vector3(t.x, 0, t.y)
	return [Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(c.x, 0, c.y)), hi.x - lo.x, hi.y - lo.y]


# --- far away: a few faces for each house, on the same picture as the kit -----------------------------------------------------------------

func _shell(houses: Array) -> Array:
	var s := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var tin := D29Shapes.new()
	for h: Dictionary in houses:
		if h["k"] == "assam":
			_assam(tin, h)
			continue
		if h["k"] == "college":
			D29Facades.college(tin, h)
			continue
		if h["k"] == "glass":
			D29Facades.glass(tin, h, _gf, _fh)
		elif h["k"] == "flats":
			D29Facades.flats(tin, h, _gf, _fh)
		var own := RandomNumberGenerator.new()
		own.seed = h["seed"]
		var top: float = h["top"]
		for e: Array in _edges(h["poly"]):
			var a: Vector3 = e[0]
			var way: Vector3 = e[1]
			var out: Vector3 = e[2]
			var l: float = e[3]
			var mine: bool = h["k"] == "glass" or h["k"] == "flats" and h["shops"][e[4]]      # (D29Facades has made what is above the shops)
			for n in 1 if mine else int(h["f"]):
				var y0 := 0.0 if n == 0 else _gf + (n - 1) * _fh
				var y1: float = top + 0.8 if n == int(h["f"]) - 1 else _gf + n * _fh
				_face4(s, a, way, out, l, y0, y1, h["tint"], [0.05, 2.61, 0.05 + minf(l * 0.46, 3.9), 3.99], 0.0)
			var blind: bool = not h["shops"][e[4]] and not h["real"]      # (its sides: fewer windows)
			var bays := maxi(1, roundi(l / (5.0 if blind else 3.0)))
			var w := l / bays
			for i in bays:
				var c := a + way * i * w
				if h["shops"][e[4]] and h["k"] in ["shop", "glass"]:
					_face4(s, c + way * w * 0.1, way, out, w * 0.8, 0.18, 3.0, Color.WHITE, [3.06, 0.01, 3.99, 0.99] if own.randf() < 0.65 else [0.01, 0.05, 1.39, 1.59], 0.05)
				for n in range(1, 1 if mine else int(h["f"])):
					if blind and (i * 7 + n * 5 + int(h["seed"]) % 11) % 5 == 0:
						continue
					var y := _gf + (n - 1) * _fh
					_face4(s, c + way * w * (0.36 if blind else 0.28), way, out, w * (0.28 if blind else 0.44), y + 0.95, y + 2.25, Color.WHITE, [2.11, 0.01, 2.99, 0.99], 0.05)
		var t := Geometry2D.triangulate_polygon(h["poly"])
		for i in range(0, t.size(), 3):
			var q := [h["poly"][t[i]], h["poly"][t[i + 1]], h["poly"][t[i + 2]]]
			if ((q[1] - q[0]) as Vector2).cross(q[2] - q[0]) < 0.0:
				q.reverse()
			for v: Vector2 in q:
				s[0].append(Vector3(v.x, top, v.y))
				s[1].append(Vector3.UP)
				s[2].append(Color(0.75, 0.74, 0.71))
				s[3].append(Vector2(0.02 + fposmod(v.x * 0.02, 0.9), 1.0 - (2.35 + fposmod(v.y * 0.01, 0.18)) / 4.0))
	return [s, tin]


func _face4(s: Array, a: Vector3, way: Vector3, out: Vector3, l: float, y0: float, y1: float, col: Color, r: Array, off: float) -> void:
	var o := a + out * off
	var p := [o + Vector3.UP * y0, o + way * l + Vector3.UP * y0, o + way * l + Vector3.UP * y1, o + Vector3.UP * y1]
	var u := [Vector2(r[0] / 4.0, 1.0 - r[1] / 4.0), Vector2(r[2] / 4.0, 1.0 - r[1] / 4.0), Vector2(r[2] / 4.0, 1.0 - r[3] / 4.0), Vector2(r[0] / 4.0, 1.0 - r[3] / 4.0)]
	for k: int in [0, 2, 1, 0, 3, 2]:
		s[0].append(p[k])
		s[1].append(out)
		s[2].append(col)
		s[3].append(u[k])


## An Assam-type house: one storey on a plinth, light walls between dark posts, a sloping tin roof, a verandah.
func _assam(g: D29Shapes, h: Dictionary) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = h["seed"]
	var f := _assam_frame(h)
	var w: float = f[1]
	var l: float = f[2]
	g.frame = f[0]
	var tin: Color = (Config.value("d29_city", "tin") as Array)[own.randi() % (Config.value("d29_city", "tin") as Array).size()]
	g.paints({"tin": Color(tin, D24Boxes.TIN), "wall": Color(h["tint"], D24Boxes.PLASTER), "post": Color(0.24, 0.14, 0.09, D24Boxes.WOOD), "plinth": Color(0.42, 0.39, 0.36, D24Boxes.ROOF),
		"door": Color([Color(0.16, 0.3, 0.26), Color(0.32, 0.16, 0.1), Color(0.17, 0.25, 0.36)][own.randi() % 3], D24Boxes.WOOD), "dark": Color(0.05, 0.05, 0.05, D24Boxes.PLAIN)})
	g.block("plinth", Vector3(w + 0.24, 0.5, l + 0.24), Vector3(0, 0.25, 0))
	g.block("wall", Vector3(w - 0.1, 2.6, l - 0.1), Vector3(0, 1.8, 0))
	for side: Array in [[w, l, 0.0], [l, w, PI / 2], [w, l, PI], [l, w, -PI / 2]]:     # (its front looks along z)
		var b := Basis(Vector3.UP, side[2])
		var half: float = side[1] / 2 - 0.05
		var n := maxi(2, roundi(side[0] / 1.5))
		for i in n + 1:
			g.box("post", Vector3(0.1, 2.6, 0.06), g.frame * (b * Vector3(-side[0] / 2 + 0.05 + (side[0] - 0.1) * i / n, 1.8, half + 0.02)), g.frame.basis * b)
		for y: float in [0.62, 1.42, 2.72]:
			g.box("post", Vector3(side[0], 0.09, 0.05), g.frame * (b * Vector3(0, y, half + 0.02)), g.frame.basis * b)
		for i in n:
			var x: float = -side[0] / 2 + side[0] * (i + 0.5) / n
			if i == n / 2 and absf(side[2]) < 2.0 and side[2] >= 0.0:
				g.box("door", Vector3(0.95, 2.0, 0.05), g.frame * (b * Vector3(x, 1.52, half + 0.05)), g.frame.basis * b)
			elif i % 2 == 0:
				g.box("dark", Vector3(0.8, 0.95, 0.03), g.frame * (b * Vector3(x, 2.05, half + 0.03)), g.frame.basis * b)
				for k: float in [-1.0, 1.0]:
					g.box("door", Vector3(0.36, 0.95, 0.04), g.frame * (b * Vector3(x + k * 0.42, 2.05, half + 0.12)), g.frame.basis * b * Basis(Vector3.UP, k * 0.5))
	g.gable("tin", "wall", w, l, 3.1, w * 0.27, 0.6)
	g.frame = Transform3D()


# --- near him: the pieces of the kit --------------------------------------------------------------------------------------------------------

## (another thread) piece -> numbers of a MultiMesh; and the signs, kerbs, poles and wires.
func _near(key: Vector2i) -> Dictionary:
	var g := {}
	var signs := D29Shapes.new().paints({"kerb": Color(0.62, 0.61, 0.58, D24Boxes.ROOF), "pole": Color(0.5, 0.49, 0.46, D24Boxes.ROOF), "wire": Color(0.03, 0.03, 0.03, D24Boxes.PLAIN),
		"box": Color(0.3, 0.33, 0.33, D24Boxes.TIN), "board": Color(0.12, 0.11, 0.1, D24Boxes.PLAIN), "roof": Color(0.5, 0.49, 0.46, D24Boxes.ROOF), "cloth": Color(0.8, 0.78, 0.7, D24Boxes.PLAIN)})
	var add := func(piece: String, a: Vector3, way: Vector3, out: Vector3, y: float, along: float, up: float, deep: float, tint: Color) -> void:
		for part: String in [piece + "_wall", piece + "_fit"]:
			if not part in PARTS:
				continue
			if not g.has(part):
				g[part] = PackedFloat32Array()
			var x := out * deep
			var z := -way * along
			var row := PackedFloat32Array([x.x, 0, z.x, a.x, 0, up, 0, y, x.z, 0, z.z, a.z])
			if part.ends_with("_wall"):
				row.append_array(PackedFloat32Array([tint.r, tint.g, tint.b, 1.0]))
			g[part].append_array(row)
	for h: Dictionary in cells[key]["houses"]:
		if h["k"] in ["assam", "college"]:
			continue
		var own := RandomNumberGenerator.new()
		own.seed = h["seed"]
		var tint: Color = h["tint"]
		var top: float = h["top"]
		var word := own.randi() % 15
		for e: Array in _edges(h["poly"]):
			var a: Vector3 = e[0]
			var way: Vector3 = e[1]
			var out: Vector3 = e[2]
			var l: float = e[3]
			var bays := maxi(1, roundi(l / 3.0))
			var w := l / bays
			var k := w / 3.0
			var front: bool = h["shops"][e[4]]
			var shops: bool = front and (h["k"] in ["shop", "glass"] or h["real"])
			var mine: bool = h["k"] == "glass" or h["k"] == "flats" and front
			var balcony := own.randi() % bays if front and own.randf() < 0.75 else -1
			for i in bays:
				var c := a + way * i * w
				if front and l > 2.0:
					var kind := "house" if not shops else "closed" if own.randf() < 0.28 else "shop"
					add.call(kind, c, way, out, 0.0, k, _gf / 4.5, 1.0, tint)
					if shops:
						word = (word + own.randi_range(1, 14)) % 15
						var p := c + way * 0.2 * k + out * 0.19 + Vector3.UP * 3.38 * _gf / 4.5
						signs.sign_(word, p, p + way * 2.6 * k, 0.74 * _gf / 4.5)
					if kind == "shop":
						add.call("shop_goods", c, way, out, 0.0, k, 1.0, 1.0, tint)
				else:
					add.call("side", c, way, out, 0.0, k, _gf / 3.0, 1.0, tint)
				for n in range(1, 1 if mine else int(h["f"])):
					var y := _gf + (n - 1) * _fh
					var piece := "balcony" if i == balcony else "window" if front or h["real"] and l > 2.4 or (i * 7 + n * 3 + int(h["seed"]) % 13) % 5 < 2 else "side"
					add.call(piece, c, way, out, y, k, _fh / 3.0, 1.0, tint)
					if piece == "window" and own.randf() < 0.16:
						add.call("ac", c, way, out, y + 0.3, 1.0, 1.0, 1.0, tint)
				add.call("roof", c, way, out, top, k, 1.0, 1.0, tint)
		signs.cover("roof", h["poly"], top + 0.02)
		if own.randf() < 0.6:
			add.call("tank", Vector3(h["mid"].x, 0, h["mid"].y), Vector3.FORWARD, Vector3.RIGHT, top, 1.0, 1.0, 1.0, tint)
	_street(signs, cells[key]["rect"])
	if sides:
		sides.draw(signs, key)
	return {"kit": g, "signs": signs, "shade": _blocks(cells[key]["houses"]) if D29Look.on() and pair("shadow") > 0.0 else null}


## Draft 29.6: what throws the shadow of the houses: plain blocks, a little smaller than they are (the walls of the kit have no
## backs, so the sun shone through).
func _blocks(houses: Array) -> D29Shapes:
	var s := D29Shapes.new().paints({"a": Color.WHITE})
	for h: Dictionary in houses:
		if h["k"] in ["assam", "college"]:
			continue
		for p: PackedVector2Array in Geometry2D.offset_polygon(h["poly"], -0.3 if not Geometry2D.is_polygon_clockwise(h["poly"]) else 0.3):
			s.extrude("a", "a", p, 0.0, float(h["top"]) + 0.5)
	return s


const PARTS := ["shop_wall", "shop_fit", "closed_wall", "closed_fit", "house_wall", "house_fit", "window_wall", "window_fit", "balcony_wall", "balcony_fit", "side_wall", "side_fit", "roof_wall", "roof_fit", "tank_fit", "ac_fit", "shop_goods_fit"]


## No other road comes in here.
func _alone(m: Vector3, side: Vector3, w: float) -> bool:
	return on_road(m + side * (w / 2 + 1.1)) < -0.2 and on_road(m - side * (w / 2 + 1.1)) < -0.2 and D29Plan.deck_height(m, 0.2) < 0.02


## Kerbs, poles and hanging wires of the roads in this square.
func _street(g: D29Shapes, r: Rect2) -> void:
	var marks := D29Look.on()
	g.paints({"mark": Color(0.72, 0.71, 0.66, D24Boxes.PLAIN)})
	if sides:
		g.paints(D29Sides.COL)
	for road: Dictionary in D29Plan.d["roads"]:
		if road["deck"]:
			continue
		var w: float = road["w"]
		var pts := D29Plan.line(road)
		var gone := 0.0
		var last := {}
		var old: bool = pts.size() > 0 and pts[0].x < 420.0 and pts[0].z < 620.0
		for i in range(1, pts.size()):
			var a := pts[i - 1]
			var b := pts[i]
			var l := a.distance_to(b)
			var box := Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z)).grow(40)
			if not box.intersects(r) or l < 0.05:
				gone += l
				last = {}
				continue
			var way := (b - a) / l
			var side := way.cross(Vector3.UP)
			var n := maxi(1, roundi(l / 4.0))
			for k in n:
				var m := a + way * (k + 0.5) * l / n
				if w > 6.5:
					for s: float in [-1.0, 1.0]:
						var p := m + side * s * (w / 2 + 0.08)
						if r.has_point(Vector2(p.x, p.z)) and on_road(m + side * s * (w / 2 + 1.1)) < -0.2 and D29Plan.deck_height(p, 0.2) < 0.02:
							if sides:
								_kerb(g, m, way, side * s, w, l / n, old and w < 12.5)
								continue
							g.box("kerb", Vector3(0.17, 0.13, l / n + 0.02), p + Vector3.UP * 0.045, Basis(side, Vector3.UP, -way))
					if marks and not road["one"] and r.has_point(Vector2(m.x, m.z)) and int((gone + (k + 0.5) * l / n) / 4.0) % 2 == 0 and _alone(m, side, w):      # Draft 29.6: the line in the middle
						var o := Vector3.UP * 0.014
						g.quad("mark", m - way * 1.4 - side * 0.06 + o, m - way * 1.4 + side * 0.06 + o, m + way * 1.4 + side * 0.06 + o, m + way * 1.4 - side * 0.06 + o)
			var t := ceilf(gone / 30.0) * 30.0 - gone
			while t < l:
				var p := a + way * t + side * (w / 2 + 0.42)
				var fits := on_road(p) < -0.15 and D29Plan.deck_height(p, 1.6) < 0.0
				if fits:
					var here := {"p": p, "side": side}
					if r.has_point(Vector2(p.x, p.z)):
						g.post("pole", 0.13, 7.6, p, 7, 0.09)
						g.bar("pole", p + Vector3.UP * 7.1 - way * 0.02 - side * 0.8, p + Vector3.UP * 7.1 + side * 0.8, 0.09)
						if sides:
							_pole(g, p, way, side, int(round((gone + t) / 30.0)), w)
						if int(round((gone + t) / 30.0)) % 4 == 1:
							g.box("box", Vector3(0.75, 0.95, 0.6), p + Vector3.UP * 5.2 - side * 0.5, Basis(side, Vector3.UP, -way))
					if not last.is_empty() and (r.has_point(Vector2(p.x, p.z)) or r.has_point(Vector2(last["p"].x, last["p"].z)) and not r.has_point(Vector2(p.x, p.z))):
						for o: float in [-0.7, 0.0, 0.7]:
							g.wire("wire", last["p"] + last["side"] * o + Vector3.UP * 7.2, p + side * o + Vector3.UP * 7.2, 0.45 + absf(o) * 0.2, 0.012)
						g.wire("wire", last["p"] + Vector3.UP * 5.9, p + Vector3.UP * 5.9, 0.8, 0.03)
						if sides and w > 6.5:
							g.wire("wire", last["p"] + last["side"] * 0.12 + Vector3.UP * 5.3, p + side * 0.12 + Vector3.UP * 5.3, 1.1, 0.045)
							g.wire("wire", last["p"] + Vector3.UP * 6.4, p + Vector3.UP * 6.4, 0.6, 0.012)
					last = here
				else:
					last = {}
				t += 30.0
			gone += l


## Draft 29.7: `l` metres of kerb in black and white (two faces for each piece), the line at the rim of the road, and in the old town the
## red and yellow footpath. `o` points out of the road.
func _kerb(g: D29Shapes, m: Vector3, way: Vector3, o: Vector3, w: float, l: float, red: bool) -> void:
	var up := Vector3.UP * 0.19
	var many := maxi(1, roundi(l / 1.3))
	var flip := o.dot(way.cross(Vector3.UP)) > 0.0      # (which way round the corners go)
	for i in many:
		var a := m + way * (float(i) / many - 0.5) * l + o * w / 2
		var b := a + way * l / many
		if not flip:
			var x := a
			a = b
			b = x
		var c := "kerb_w" if (roundi(m.dot(way) / 1.3) + i) % 2 else "kerb_b"
		g.quad(c, b, a, a + up, b + up)
		g.quad(c, b + up, a + up, a + up + o * 0.22, b + up + o * 0.22)
	var y := Vector3.UP * 0.014
	var a := m - way * (l / 2 + 0.01)
	var b := m + way * (l / 2 + 0.01)
	if w > 8.0:
		var p := o * (w / 2 - 0.42)
		var q := o * (w / 2 - 0.3)
		if flip:
			g.quad("mark", a + p + y, a + q + y, b + q + y, b + p + y)
		else:
			g.quad("mark", a + q + y, a + p + y, b + p + y, b + q + y)
	if red:
		for e: Array in [["red_paver", 0.22, 1.05], ["yellow_paver", 1.05, 1.35], ["red_paver", 1.35, 2.5]]:
			var p := o * (w / 2 + float(e[1]))
			var q := o * (w / 2 + float(e[2]))
			if flip:
				g.quad(e[0], a + p + y, a + q + y, b + q + y, b + p + y)
			else:
				g.quad(e[0], a + q + y, a + p + y, b + p + y, b + q + y)


## Draft 29.7: a second arm with insulators, boxes of meters, a lamp on the poles of small streets, a banner on some.
func _pole(g: D29Shapes, p: Vector3, way: Vector3, side: Vector3, n: int, w: float) -> void:
	g.bar("pole", p + Vector3.UP * 6.45 - side * 0.55, p + Vector3.UP * 6.45 + side * 0.55, 0.07)
	for o: float in [-0.7, 0.0, 0.7]:
		g.box("cloth", Vector3(0.07, 0.14, 0.07), p + side * o + Vector3.UP * 7.2)
	if n % 4 == 1 and w > 6.5:      # the second leg of a pole that carries a transformer
		g.post("pole", 0.12, 7.0, p + way * 1.7, 7, 0.09)
		g.bar("pole", p + Vector3.UP * 4.6, p + way * 1.7 + Vector3.UP * 4.6, 0.1)
		g.bar("pole", p + Vector3.UP * 6.8, p + way * 1.7 + Vector3.UP * 6.8, 0.08)
	if n % 3 == 0:
		g.box("box", Vector3(0.3, 0.42, 0.2), p + Vector3.UP * 1.7 + side * 0.2, Basis(way, Vector3.UP, way.cross(Vector3.UP)))
	if w < 6.5:
		g.bar("pole", p + Vector3.UP * 5.6, p + Vector3.UP * 5.95 - side * 1.3, 0.05)
		g.box("cloth", Vector3(0.18, 0.08, 0.55), p + Vector3.UP * 5.96 - side * 1.5, Basis(way, Vector3.UP, way.cross(Vector3.UP)))
	elif n % 3 == 2:
		D29Sides.banner(g, p, way, n / 3)


func _process(delta: float) -> void:
	_slow -= delta
	if _slow > 0.0 or cells.is_empty() or not done:
		return
	_slow = 0.12
	_stream()


## Squares near him get their pieces, those behind him lose them. One a time.
func _stream() -> void:
	var near := pair("near")
	var at := Vector2(focus.x, focus.z)
	var want: Array = []
	var busy := false
	for k: Vector2i in cells:
		var c: Dictionary = cells[k]
		var r: Rect2 = c["rect"]
		var d := at.distance_to(at.clamp(r.position, r.end))
		if c["state"] == 1:
			if WorkerThreadPool.is_task_completed(c["task"]):
				WorkerThreadPool.wait_for_task_completion(c["task"])
				_show(k, c)
				return
			busy = true
		elif c["state"] == 0 and d < near:
			want.append([d, k])
		elif c["state"] == 2 and d > near + 26.0:
			c["near"].queue_free()
			c["near"] = null
			c["shell"].visible = true
			c["state"] = 0
	if busy or want.is_empty():
		return
	want.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var k: Vector2i = want[0][1]
	cells[k]["state"] = 1
	cells[k]["task"] = WorkerThreadPool.add_task(func() -> void: cells[k]["got"] = _near(k))


## At the start everything near is there at once.
func near_now(p: Vector3) -> void:
	focus = p
	for i in 60:
		_stream()
		var open := false
		for k: Vector2i in cells:
			open = open or cells[k]["state"] == 1
		if not open and i > 2:
			_stream()
			var again := false
			for k: Vector2i in cells:
				again = again or cells[k]["state"] == 1
			if not again:
				return
		await get_tree().process_frame


func _show(_k: Vector2i, c: Dictionary) -> void:
	var h := Node3D.new()
	h.name = "Near"
	add_child(h)
	var kit: Dictionary = c["got"]["kit"]
	var blocks: D29Shapes = c["got"]["shade"]
	if blocks and not blocks.empty():
		var s := blocks.node(0.0)
		s.name = "Shade"
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		h.add_child(s)
	for part: String in kit:
		var tinted := part.ends_with("_wall")
		var n := 16 if tinted else 12
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = tinted
		mm.mesh = load(D27Real.PARTS + "kit_%s.res" % ("shop_goods" if part == "shop_goods_fit" else part))
		mm.instance_count = kit[part].size() / n
		mm.buffer = kit[part]
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = D29Look.house() if tinted and D29Look.house() else D27Real.look("trim_wall" if tinted else "trim")
		if part in ["shop_goods_fit", "ac_fit"] or D19Detail.low() and not tinted or tinted and blocks:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.add_child(mi)
	h.add_child((c["got"]["signs"] as D29Shapes).node(0.0, false))
	c["got"] = {}
	c["near"] = h
	c["state"] = 2
	c["shell"].visible = false
	built_near += 1


func _exit_tree() -> void:
	D29Look.drop()
	for k: Vector2i in cells:
		if cells[k]["state"] == 1:
			WorkerThreadPool.wait_for_task_completion(cells[k]["task"])
			cells[k]["state"] = 0


static func _near_one(taken: Dictionary, p: Vector2) -> bool:
	var k := Vector2i((p / 20.0).floor())
	for x in range(-1, 2):
		for z in range(-1, 2):
			for q: Vector2 in taken.get(k + Vector2i(x, z), []):
				if q.distance_squared_to(p) < 380.0:
					return true
	return false


## Round the streets one can enter: more houses and trees, only to look at (a few faces, no solid).
func _country() -> void:
	var a := D29Plan.area()
	var w := int(a.size.x / 32.0) + 1
	var h := int(a.size.y / 32.0) + 1
	var far := PackedFloat32Array()      # metres from the nearest street, 32 m a field
	far.resize(w * h)
	far.fill(1e9)
	for r: Dictionary in D29Plan.d["roads"]:
		for q: Array in r["p"]:
			var x := int((q[0] - a.position.x) / 32.0)
			var z := int((q[2] - a.position.y) / 32.0)
			for i in range(-6, 7):
				for k in range(-6, 7):
					var u := x + i
					var v := z + k
					if u >= 0 and v >= 0 and u < w and v < h:
						far[v * w + u] = minf(far[v * w + u], Vector2(i, k).length() * 32.0)
	var houses: Array = []
	var trees: Array = []
	var taken := {}
	for v in h:
		for u in w:
			var d := far[v * w + u]
			if d > 200.0:
				continue
			for n in 4 if d < 60.0 else 3:
				var p := a.position + (Vector2(u, v) + Vector2(_rng.randf(), _rng.randf())) * 32.0
				if p.y < _bank_z(p.x) + 26.0 or on_path(Vector3(p.x, 0, p.y)) > -5.9 or D29Plan.hill_at(p.x, p.y) > 0.0 or _grounds(p):
					continue
				if d < 60.0 and (not _open(Vector3(p.x, 0, p.y)) or not is_free(Vector3(p.x, 0, p.y), 9.5 if n < 2 else 3.5) or _near_one(taken, p)):
					continue
				if (n == 0 and _rng.randf() < c_("country") or d < 60.0 and n < 2) and not _grounds(p, true):
					var t := Vector2.from_angle(_rng.randf() * PI)
					var s := Vector2(_rng.randf_range(4, 9), _rng.randf_range(4, 8))
					var poly := PackedVector2Array([p - t * s.x - t.orthogonal() * s.y, p + t * s.x - t.orthogonal() * s.y, p + t * s.x + t.orthogonal() * s.y, p - t * s.x + t.orthogonal() * s.y])
					var f := _rng.randi_range(3, 8)
					var c: Color = _tints[_rng.randi() % _tints.size()]
					var side := [true, true, true, true]
					houses.append({"poly": poly, "mid": p, "f": f, "k": "flat", "real": true, "seed": _rng.randi(), "tint": c, "shops": side, "top": _gf + (f - 1) * _fh})
					_house_solid(houses[-1])
					var sq := Vector2i((p / 20.0).floor())
					taken[sq] = taken.get(sq, []) + [p]
				else:
					trees.append(Vector3(p.x, 0, p.y))
	var by := {}
	for e: Dictionary in houses:
		var k := Vector2i((e["mid"] / 256.0).floor())
		if not by.has(k):
			by[k] = []
		by[k].append(e)
	for k: Vector2i in by:
		var mi := _far_mesh(_shell(by[k])[0])
		mi.name = "Country"
		add_child(mi)
	far_trees(trees, "CountryTrees", _rng)
	print("[D29City] %d houses and %d trees round the town (d29_city.gd _country; [d29_city] country)" % [houses.size(), trees.size()])


## In the grounds of a place, or close to them: no guessed houses and trees there. Parks have trees, so only houses keep out of them.
func _grounds(p: Vector2, house := false) -> bool:
	for a: Dictionary in D29Plan.d["areas"]:
		if a["k"] != "hill" and (house or a["k"] != "park"):
			var poly := D29Plan.flat(a["p"])
			if Geometry2D.is_point_in_polygon(p, poly):
				return true
			for i in poly.size():
				if Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()]).distance_to(p) < (34.0 if a["k"] in ["court", "planetarium"] else 12.0):
					return true
	return false


## Trees of one picture each (the far trees of D27Trees), all in one drawing.
func far_trees(trees: Array, name_: String, rng: RandomNumberGenerator) -> void:
	var tints: Array = Config.value("d27_street", "leaf_tints")
	var base: Color = D27Real.v("leaf_tint")
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.center_offset = Vector3(0, 0.5 - 0.1 / 11.9, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = trees.size()
	for i in trees.size():
		var t: Color = tints[i % tints.size()]
		var big := rng.randf_range(0.8, 1.5)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(big, big, big)), trees[i]))
		mm.set_instance_color(i, Color(t.r * base.r, t.g * base.g, t.b * base.b).srgb_to_linear())
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d27_far_tree.gdshader")
	m.set_shader_parameter("picture", D27Real.picture("tree_far"))
	m.set_shader_parameter("from", 0.0)
	m.set_shader_parameter("middle", Vector3(0, 4.3, 0))
	m.set_shader_parameter("light", float(Config.value("d27_street", "far_light")) * (float(D29Look.v("leaves")) if D29Look.on() else 1.0))
	var all := MultiMeshInstance3D.new()
	all.name = name_
	all.multimesh = mm
	all.material_override = m
	all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	all.extra_cull_margin = 14.0
	add_child(all)


# --- green ------------------------------------------------------------------------------------------------------------------------------------

## Is this place free of roads, houses and flyovers?
func is_free(p: Vector3, r: float) -> bool:
	return on_path(p) <= -r and D29Plan.deck_height(p, r + 1.5) < 0.0 and clear(p, r)


## No house within `r` metres.
func clear(p: Vector3, r: float) -> bool:
	var q := Vector2(p.x, p.z)
	var key := Vector2i((q / CELL).floor())
	for x in range(-1, 2):
		for z in range(-1, 2):
			for h: Dictionary in cells.get(key + Vector2i(x, z), {"houses": []})["houses"]:
				var poly: PackedVector2Array = h["poly"]
				if (h["mid"] as Vector2).distance_squared_to(q) > 1600.0:
					continue
				if Geometry2D.is_point_in_polygon(q, poly):
					return false
				for i in poly.size():
					if Geometry2D.get_closest_point_to_segment(q, poly[i], poly[(i + 1) % poly.size()]).distance_to(q) < r:
						return false
	return true


func tree(p: Vector3, small := false) -> void:
	if places and D29Stage.on() and places.stage != Transform3D():      # (none in the big stage or before it)
		var q := places.stage.affine_inverse() * p
		if absf(q.x) < 42.0 and q.z > -14.0 and q.z < 33.0:
			return
	_trees.add(-p.z, -p.x, small)
	solid(Vector3(0.42, 3.0, 0.42), p + Vector3.UP * 1.5)


## One on a slope (Draft 29.4).
func tree_at(p: Vector3, big: float) -> void:
	_trees._all.append([Transform3D(Basis(Vector3.UP, p.x * 7.3).scaled(Vector3.ONE * big), p), int(absf(p.z) * 3.0) % (Config.value("d27_street", "leaf_tints") as Array).size()])
	solid(Vector3(0.42, 3.0, 0.42), p + Vector3.UP * 1.5)


var done := false             # all is built: squares may be shown
var sides: D29Sides          # Draft 29.7: lamps, pan shops, boards ... at the rims of the streets (null = none)
var _trees := D27Trees.new()
var palms: Array = []      # Transform3D
var bananas: Array = []


func _green() -> void:
	# Along the wide streets, on the footpath.
	for r: Dictionary in D29Plan.d["roads"]:
		if r["deck"] or float(r["w"]) < 10.0:
			continue
		var pts := D29Plan.line(r)
		var t := _rng.randf_range(6, 20)
		for i in range(1, pts.size()):
			var l := pts[i].distance_to(pts[i - 1])
			while t < l:
				var way := (pts[i] - pts[i - 1]) / l
				var s := -1.0 if _rng.randf() < 0.7 else 1.0
				var p := pts[i - 1] + way * t + way.cross(Vector3.UP) * s * (float(r["w"]) / 2 + 2.15)
				if _rng.randf() < c_("trees") and on_road(p) < -1.6 and D29Plan.deck_height(p, 3.2) < 0.0 and not (sides and sides.taken(p, 2.3)):
					tree(p, true)
				t += _rng.randf_range(16, 34)
			t -= l
	# In the yards: areca palms and bananas.
	var a: Array = D29Plan.d["slices"].values()
	for s: Array in a:
		for k in int(c_("palms")):
			var p := Vector3(_rng.randf_range(s[0], s[2]), 0, _rng.randf_range(s[1], s[3]))
			if on_path(p) > -5.9 and p.z > _bank_z(p.x) + 20.0 and _open(p) and is_free(p, 0.9):
				var t := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.25)), p)
				if _rng.randf() < 0.62:
					palms.append(t)
				else:
					bananas.append(t)
	_trees.flush(self)
	D29Look.trees(get_node_or_null("Trees"))
	_many_green(palms, _palm(), "Palms")
	_many_green(bananas, _banana(), "Bananas")


func _bank_z(x: float) -> float:
	var b := bank()
	for i in range(1, b.size()):
		if b[i].x >= x:
			return lerpf(b[i - 1].y, b[i].y, clampf((x - b[i - 1].x) / maxf(b[i].x - b[i - 1].x, 0.01), 0, 1))
	return b[-1].y


## Not in the tank, on the ground of Latasil, in the mall ...
func _open(p: Vector3) -> bool:
	for e: Dictionary in D29Plan.d["areas"]:
		if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), D29Plan.flat(e["p"])):
			return false
	for s: Dictionary in D29Plan.d["sites"]:
		if s.has("c") and Vector2(s["c"][0], s["c"][1]).distance_to(Vector2(p.x, p.z)) < float(s["w"]) * 0.8:
			return false
	return true


func _many_green(all: Array, mesh: Mesh, n: String) -> void:
	var by := {}
	for t: Transform3D in all:
		var k := Vector2i((Vector2(t.origin.x, t.origin.z) / 128.0).floor())
		if not by.has(k):
			by[k] = []
		by[k].append(t)
	for k: Vector2i in by:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = by[k].size()
		for i in by[k].size():
			mm.set_instance_transform(i, by[k][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = n
		mi.multimesh = mm
		mi.visibility_range_end = pair("green")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


## An areca palm: a thin ringed stem and a small crown.
func _palm() -> Mesh:
	if D29Look.town():
		return _photo_palm()
	var g := D29Shapes.new().paints({"stem": Color(0.5, 0.49, 0.42, D24Boxes.ROOF), "crown": Color(0.3, 0.42, 0.2, D24Boxes.PLAIN), "leaf": Color(0.23, 0.36, 0.13, D24Boxes.PLAIN), "leaf2": Color(0.31, 0.43, 0.16, D24Boxes.PLAIN)})
	g.post("stem", 0.1, 8.2, Vector3.ZERO, 6, 0.075)
	g.post("crown", 0.11, 0.9, Vector3(0, 8.1, 0), 6, 0.07)
	for i in 9:
		var d := Vector3(cos(i * TAU / 9.0 + (i % 2) * 0.2), 0, sin(i * TAU / 9.0 + (i % 2) * 0.2))
		var up := 0.75 if i % 3 == 0 else 0.35
		var p := Vector3(0, 8.9, 0)
		var s := d.cross(Vector3.UP)
		for k in 4:
			var q := p + d * 0.5 + Vector3.UP * (up - k * 0.36) * 0.62
			var w0: float = [0.05, 0.3, 0.36, 0.24][k]
			var w1: float = [0.3, 0.36, 0.24, 0.02][k]
			for e: float in [-1.0, 1.0]:
				g.quad("leaf" if i % 2 else "leaf2", p, q, q + s * e * w1 + Vector3.DOWN * w1 * 0.75, p + s * e * w0 + Vector3.DOWN * w0 * 0.75, true)
			p = q
	return g.node().mesh


## Draft 29.6: fronds from a photo, two crossed strips that hang over (fewer corners than before).
func _photo_palm() -> Mesh:
	var g := D29Shapes.new().paints({"stem": Color(0.52, 0.5, 0.42, D24Boxes.ROOF), "crown": Color(0.3, 0.42, 0.2, D24Boxes.PLAIN)})
	g.post("stem", 0.11, 8.2, Vector3.ZERO, 7, 0.075)
	g.post("crown", 0.12, 0.9, Vector3(0, 8.1, 0), 7, 0.07)
	var m := g.node().mesh as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		var d := Vector3(cos(i * 2.4), 0, sin(i * 2.4))
		var s := d.cross(Vector3.UP)
		var up := 0.95 - 0.085 * i
		var p := Vector3(0, 8.85, 0)
		for k in 4:
			var q := p + (d * (0.42 + k * 0.06) + Vector3.UP * (up - k * 0.32)).normalized() * 0.62
			var n := (q - p).cross(s).normalized()
			n = (n if n.y > 0.0 else -n) + Vector3.UP * 0.5
			var c := [p - s * 0.5, q - s * 0.5, q + s * 0.5, p + s * 0.5]
			var u := [Vector2(k / 4.0, 0), Vector2((k + 1) / 4.0, 0), Vector2((k + 1) / 4.0, 1), Vector2(k / 4.0, 1)]
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n.normalized())
				st.set_uv(u[j])
				st.add_vertex(c[j])
			p = q
	st.set_material(D29Look.frond())
	return st.commit(m)


func _banana() -> Mesh:
	var g := D29Shapes.new().paints({"stem": Color(0.42, 0.45, 0.24, D24Boxes.PLAIN), "leaf": Color(0.3, 0.46, 0.14, D29Look.LEAF), "leaf2": Color(0.38, 0.52, 0.19, D29Look.LEAF)})
	for m: Array in [[Vector3.ZERO, 1.0], [Vector3(0.7, 0, 0.35), 0.72], [Vector3(-0.35, 0, 0.75), 0.6]]:
		var h: float = 2.3 * m[1]
		g.post("stem", 0.14 * m[1], h, m[0], 6, 0.08 * m[1])
		for i in 7:
			var d := Vector3(cos(i * 2.4), 0, sin(i * 2.4))
			var s := d.cross(Vector3.UP)
			var p: Vector3 = m[0] + Vector3.UP * h * 0.95
			for k in 4:
				var q: Vector3 = p + (d * (0.32 + k * 0.16) + Vector3.UP * (0.62 - k * 0.42)) * float(m[1])
				var w0: float = [0.04, 0.2, 0.27, 0.21][k] * m[1]
				var w1: float = [0.2, 0.27, 0.21, 0.02][k] * m[1]
				for e: float in [-1.0, 1.0]:
					g.quad("leaf" if i % 2 else "leaf2", p, q, q + s * e * w1 + Vector3.UP * w1 * 0.3, p + s * e * w0 + Vector3.UP * w0 * 0.3, true)
				p = q
	return g.node().mesh
