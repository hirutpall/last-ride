class_name D24Island
extends D22Palace
## Draft 24: the island: a small poor town at night with the sea all round it (D24Plan: where everything is). It is a
## D22Palace, so Player 1, his parkour, the guards, cover and shoot-outs work here as there: solid things are boxes on
## LAYER, `routes` knows the ways on the ground (level 0), the roofs (1) and the high roofs (2).
## One block = one mesh with one material (D24Boxes), and one more for the small things that are seen only near by.
##   _home a house, _court the yard in a block, _slum, _site, _temple, _mafia_yard, _port, _closed_palace, _crossing
## `spots` = the ready-made parkour (D24Moves). Numbers: [d24_island].

const DOOR := Color(0.2, 0.11, 0.06, D24Boxes.WOOD)

var spots: Array = []        # {kind, a (foot, on the roof), b, d} for D24Moves
var parking: Array = []      # [place, yaw, what] for D24Garage
var stands: Array = []       # [place, yaw, "medical"/"shop"] for D24Shops
var hides: Array[Vector3] = []   # where a token box can stand
var yards: Array = []        # {block, rect, gate} of the mafia (and the port)
var rebels := {}             # "garage", "fisher", "lorry", "roof", "safe", "driver" -> place
var safe_roof := Vector3.ZERO
var _town: ShaderMaterial
var shore: StaticBody3D      # the wall before the sea: only for those on foot and in vehicles
var air_body: StaticBody3D   # solid only for him who flies (D24Jet.SKY): what nobody could reach before
var _sky_air: Environment
var _sheds: Array[Rect2] = []   # a roof over his head: not at full speed there
var _palms: Array = []


static func n_(key: String) -> float:
	return float(Config.value("d24_island", key))


func outside(p: Vector3) -> bool:
	if p.y < 2.0:
		for r in _sheds:
			if r.has_point(Vector2(p.x, p.z)):
				return false
	return true


func start() -> Vector3:
	return Vector3(9999, 0, 9999)


func build() -> void:
	var t0 := Time.get_ticks_msec()
	town = true
	routes = D24Routes.new()
	_rng.seed = 24
	_materials()
	_town = ShaderMaterial.new()
	D27Place.dress(_town, "d24_town")   # Draft 27
	_loose = StaticBody3D.new()
	_loose.name = "Loose"
	_loose.collision_layer = LAYER
	_loose.collision_mask = 0
	add_child(_loose)
	_start()
	_box("", Vector3(-190, -1, -165), Vector3(190, 0, 165), "")
	routes.open(0, D24Plan.AREA)
	_end("ground")
	_start()
	_shore_wall()
	shore = _body
	_end("shore")
	air_body = StaticBody3D.new()
	air_body.name = "Air"
	air_body.collision_layer = D24Jet.SKY
	air_body.collision_mask = 0
	add_child(air_body)
	_earth()
	await get_tree().process_frame
	for i in D24Plan.BLOCKS.size() * 6:
		_start()
		_block(i)
		_end("block%02d" % i)
		if i % 3 == 2:
			await get_tree().process_frame
	_start()
	for k in D24Plan.CROSSINGS.size():
		_crossing(k)
	_wires()
	_end("crossings")
	_street_lamps()
	await get_tree().process_frame
	_start()
	kit = D37Kit.start(self, 24)
	if kit:
		_block_mat = _kit_mat
	_port()
	if kit:
		kit.finish()
		kit = null
	_end("port")
	_start()
	_closed_palace()
	_end("palace")
	_start()
	kit = D37Kit.start(self, 25)
	if kit:
		_block_mat = _kit_mat
	_edge_of_town()
	if kit:
		kit.finish()
		kit = null
	if D24Robotics.allowed():
		D24Robotics.build(self)
	if D27Cosmetics.allowed():
		D27Cosmetics.build(self)
	_end("edge")
	if get_node_or_null("D37Near"):
		D37Near.of(self).begin()
	_air_shapes()
	_plant_palms()
	_sea()
	await get_tree().process_frame
	_lamp_pictures()
	(_pools.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("strength", n_("pools"))
	_sort_lamps()
	_loose_pictures()
	_moon()
	D28World.build(self)
	await routes.finish()
	routes.join()
	print("[D24Island] ready after %d ms: %d solid boxes, %d lamps, %d ladders, %d parkour spots, %d parking places, %d hiding places (d24_island.gd, d24_plan.gd; [d24_island])" % [Time.get_ticks_msec() - t0, boxes, lamps.size(), ladders.size(), spots.size(), parking.size(), hides.size()])


# --- tools ------------------------------------------------------------------------------------------------------------

func _paints() -> Dictionary:
	var B := D24Boxes
	var p := {
		"roof": Color(0.34, 0.3, 0.27, B.ROOF), "roof2": Color(0.4, 0.22, 0.17, B.ROOF), "slab": Color(0.36, 0.35, 0.34, B.ROOF), "tin": Color(0.4, 0.42, 0.45, B.TIN), "tinb": Color(0.2, 0.33, 0.45, B.TIN), "tinr": Color(0.42, 0.24, 0.17, B.TIN), "ting": Color(0.24, 0.36, 0.26, B.TIN),
		"brick": Color(0.45, 0.24, 0.17, B.BRICK), "block": Color(0.42, 0.41, 0.39, B.BRICK), "wood": Color(0.36, 0.23, 0.14, B.WOOD), "wood2": Color(0.26, 0.18, 0.13, B.WOOD), "door": DOOR, "doorb": Color(0.12, 0.23, 0.3, B.WOOD), "doorg": Color(0.14, 0.27, 0.17, B.WOOD),
		"iron": Color(0.13, 0.13, 0.14, B.PLAIN), "rust": Color(0.32, 0.17, 0.1, B.TIN), "concrete": Color(0.45, 0.44, 0.42, B.PLASTER), "stone": Color(0.42, 0.39, 0.34, B.PLASTER), "trim": Color(0.5, 0.46, 0.4, B.PLASTER), "pane": Color(0.07, 0.09, 0.12, B.PLAIN), "black": Color(0.06, 0.06, 0.07, B.PLAIN), "inside": Color(0.62, 0.36, 0.17, B.GLOW),
		"lit": Color(1.0, 0.72, 0.36, B.GLOW), "litc": Color(0.55, 0.78, 0.9, B.GLOW), "lamp": Color(1.0, 0.82, 0.5, B.GLOW), "cold": Color(0.75, 1.0, 0.92, B.GLOW), "red": Color(1.0, 0.16, 0.1, B.GLOW), "greenl": Color(0.2, 1.0, 0.45, B.GLOW), "arrow": Color(0.95, 0.68, 0.12, B.PLAIN), "fire": Color(1.0, 0.5, 0.12, B.GLOW),
		"leaf": Color(0.13, 0.24, 0.1, B.PLAIN), "leaf2": Color(0.18, 0.28, 0.11, B.PLAIN), "bark": Color(0.28, 0.2, 0.14, B.WOOD), "sand": Color(0.5, 0.42, 0.28, B.PLAIN), "water": Color(0.08, 0.14, 0.17, B.PLAIN), "rubbish": Color(0.25, 0.23, 0.2, B.PLAIN),
		"cloth1": Color(0.55, 0.16, 0.14, B.PLAIN), "cloth2": Color(0.16, 0.3, 0.5, B.PLAIN), "cloth3": Color(0.62, 0.5, 0.16, B.PLAIN), "cloth4": Color(0.55, 0.54, 0.5, B.PLAIN), "tarp": Color(0.12, 0.19, 0.27, B.PLAIN), "boxr": Color(0.45, 0.14, 0.11, B.TIN), "boxb": Color(0.12, 0.25, 0.4, B.TIN), "boxg": Color(0.15, 0.33, 0.24, B.TIN), "boxy": Color(0.5, 0.38, 0.12, B.TIN),
		"cross": Color(0.2, 0.95, 0.45, B.GLOW), "crate": Color(0.42, 0.31, 0.18, B.WOOD), "crate2": Color(0.27, 0.18, 0.1, B.WOOD), "tile": Color(0.36, 0.13, 0.07, B.PLAIN), "ad1": Color(0.6, 0.46, 0.18, B.PLASTER), "ad2": Color(0.2, 0.38, 0.42, B.PLASTER),
	}
	var walls: Array = Config.value("d24_island", "walls")
	for i in walls.size():
		var c: Color = walls[i]
		c.a = B.PLASTER
		p["wall%d" % i] = c
	return p


var _all_paints := {}


func _new_boxes() -> D24Boxes:
	if _all_paints.is_empty():
		_all_paints = _paints()
	var b := D24Boxes.new()
	b.paint = _all_paints
	return b


var kit: D37Kit                  # the buildings upgrade: draws the houses of this block
var _block_mat: ShaderMaterial        # its material, else _town
var _kit_mat: ShaderMaterial


func _start() -> void:
	_block_mat = null
	_in = _new_boxes()
	_out = _new_boxes()
	_body = StaticBody3D.new()
	_body.collision_layer = LAYER
	_body.collision_mask = 0


## `_out` = what is seen from far away, `_in` = the small things.
func _end(named: String, _y := -1) -> void:
	for e: Array in [[_in, "small"], [_out, "big"]]:
		if (e[0] as D24Boxes).empty():
			continue
		var m := MeshInstance3D.new()
		m.mesh = (e[0] as D24Boxes).mesh({"town": _block_mat if _block_mat else _town})
		m.name = named + "_" + e[1]
		m.layers = 1 | 4
		if e[1] == "small":
			m.visibility_range_end = n_("small_seen_low" if D19Detail.low() else "small_seen")
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	if _body.get_parent() == null:
		_body.name = named + "_body"
		add_child(_body)


func _lamp(at: Vector3, r: float, level: int, cold := false, post := false) -> void:
	lamps.append({"at": at, "r": r, "level": level, "color": Color(0.72, 1.0, 0.9) if cold else Color(1.0, 0.74, 0.42), "on": true, "post": post, "house": -1})
	_out.box("iron", Vector3(0.3, 0.05, 0.3), at + Vector3.UP * 0.14)
	_out.box("cold" if cold else "lamp", Vector3(0.2, 0.12, 0.2), at + Vector3.UP * 0.05)


## A lamp on a wall: it looks along `out`.
func _wall_lamp(at: Vector3, out: Vector3, r := 2.2, cold := false) -> void:
	_out.box("iron", Vector3(0.05, 0.05, 0.05) + out.abs() * 0.6, at + out * 0.3 + Vector3.UP * 0.2)
	_lamp(at + out * 0.6, r, 0, cold)
	juts.append({"p": Vector3(at.x, 0, at.z), "out": out, "half": 0.12, "low": at.y - 0.1, "high": at.y + 0.3, "deep": 0.65, "step": false})


static func _c3(v: Vector2, y := 0.0) -> Vector3:
	return Vector3(v.x, y, v.y)


## {rect, side}: the four sides of a rect: [middle, outward, half length].
static func _sides(r: Rect2) -> Array:
	var c := r.get_center()
	return [[Vector3(c.x, 0, r.position.y), Vector3.FORWARD, r.size.x / 2], [Vector3(r.end.x, 0, c.y), Vector3.RIGHT, r.size.y / 2], [Vector3(c.x, 0, r.end.y), Vector3.BACK, r.size.x / 2], [Vector3(r.position.x, 0, c.y), Vector3.LEFT, r.size.y / 2]]


## A box from its middle at the bottom, along `d`: `long` metres along it, `wide` across.
func _at(mat: String, mid: Vector3, d: Vector3, long: float, wide: float, high: float, show := "out", hard := true) -> void:
	var s := d.abs() * long + d.cross(Vector3.UP).abs() * wide
	_box(mat, mid - s / 2, mid + s / 2 + Vector3.UP * high, show, hard)


# --- ground, beach, sea ------------------------------------------------------------------------------------------------

## For him who flies (D24Jet): under 0.935 one may land there, over 1 it is water, over [d24_jet] sea he is turned back towards
## `middle`. (Draft 29: D29City has its own.)
func out_there(x: float, z: float) -> float:
	return share(x, z)


## Draft 34 (D34Steps): asphalt, the concrete of the port and of the houses, else dry earth and sand.
func ground_kind(p: Vector3) -> String:
	if p.y > 0.4:
		return "concrete"
	if p.z > D24Plan.PORT.end.y and p.x > -2.2 and p.x < 14.2:
		return "wood"      # the jetty
	if D24Plan.on_road(p):
		return "road"
	return "concrete" if D24Plan.PORT.has_point(Vector2(p.x, p.z)) else "gravel"


func middle() -> Vector3:
	return Vector3.ZERO


## Draft 30: LAND where there is nothing to stand on (D24Jet._bring_home): the nearest place on a road.
func landing_near(p: Vector3) -> Vector3:
	return D24Plan.road_point(p)


## Is there anything to do at `p`, or only scenery (D29City)?
func is_town(_p: Vector3) -> bool:
	return true


## Somebody comes down at `p`: a better place for his feet close by, Vector3.INF = there is fine (D29City: on the roofs).
func stand_at(_p: Vector3) -> Vector3:
	return Vector3.INF


## 1 = the shore.
static func share(x: float, z: float) -> float:
	return pow(pow(absf(x) / D24Plan.SHORE.x, 5.0) + pow(absf(z) / D24Plan.SHORE.y, 5.0), 0.2)


static func _deep(x: float, z: float) -> float:
	return -2.6 * smoothstep(0.945, 1.07, share(x, z))


func _ground_picture() -> Image:
	var a := Rect2(-190, -165, 380, 330)
	var img := Image.create_empty(380, 330, false, Image.FORMAT_RGB8)
	img.fill(Color(0, 0.25, 0))
	for y in 330:
		for x in 380:
			var s := share(x - 190.0, y - 165.0)
			if s > 0.84:
				img.set_pixel(x, y, Color(0, 0.25, smoothstep(0.86, 0.93, s)))
	img.resize(760, 660, Image.INTERPOLATE_BILINEAR)
	var fill := func(r: Rect2, c: Color) -> void:
		img.fill_rect(Rect2i(Vector2i(((r.position - a.position) * 2).round()), Vector2i((r.size * 2).round())), c)
	for i in 24:
		fill.call(D24Plan.block(i).grow(D24Plan.SETBACK), Color(0, 0.95 if D24Plan.kind(i) != "temple" else 0.45, 0))
	fill.call(D24Plan.PORT, Color(0.75, 0.6, 0))
	var h := D24Plan.HALF
	for x: float in D24Plan.ROADS_X:
		fill.call(Rect2(x - h, D24Plan.ROADS_Z[0] - h, h * 2, D24Plan.ROADS_Z[-1] - D24Plan.ROADS_Z[0] + h * 2), Color(1, 0.6, 0))
	for z: float in D24Plan.ROADS_Z:
		fill.call(Rect2(D24Plan.ROADS_X[0] - h, z - h, D24Plan.ROADS_X[-1] - D24Plan.ROADS_X[0] + h * 2, h * 2), Color(1, 0.6, 0))
	fill.call(Rect2(D24Plan.GATE.x - h, D24Plan.ROADS_Z[-1], h * 2, 12), Color(1, 0.6, 0))
	fill.call(Rect2(D24Plan.ROADS_X[3] - h, -112, h * 2, 26), Color(1, 0.6, 0))
	return img


## In pieces, so that every one has its own nearest lamps.
func _earth() -> void:
	var mat := ShaderMaterial.new()
	D27Place.dress(mat, "d24_ground")   # Draft 27
	mat.set_shader_parameter("plan", ImageTexture.create_from_image(_ground_picture()))
	mat.set_shader_parameter("area", Vector4(-190, -165, 380, 330))
	var c := 38.0
	for ix in 10:
		for iz in 9:
			var o := Vector2(-190 + ix * c, -171 + iz * c)
			var flat_ := true
			var out := true
			for q: Vector2 in [Vector2.ZERO, Vector2(c, 0), Vector2(0, c), Vector2(c, c)]:
				var s := share(o.x + q.x, o.y + q.y)
				flat_ = flat_ and s < 0.94
				out = out and s > 1.12
			if out:
				continue
			var n := 1 if flat_ else 9
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for x in n:
				for z in n:
					var p: Array = []
					for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
						var v := o + (Vector2(x, z) + q) * c / n
						p.append(Vector3(v.x, _deep(v.x, v.y), v.y))
					for k: int in [0, 1, 2, 0, 2, 3]:
						st.set_normal(Vector3.UP)
						st.add_vertex(p[k])
			var m := MeshInstance3D.new()
			m.mesh = st.commit()
			m.mesh.surface_set_material(0, mat)
			m.name = "earth_%d_%d" % [ix, iz]
			m.layers = 1 | 4
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)


## Nobody walks or drives into the sea.
func _shore_wall() -> void:
	var last := Vector3.INF
	var n := 72
	for i in n + 1:
		var a := TAU * i / n
		var d := Vector2(cos(a), sin(a))
		var k := 0.952 / share(d.x, d.y)
		var p := Vector3(d.x * k, 0, d.y * k)
		if last != Vector3.INF:
			var way := p - last
			_box("", Vector3(-0.5, -1, -way.length() / 2 - 0.3) + (p + last) / 2, Vector3(0.5, 9, way.length() / 2 + 0.3) + (p + last) / 2, "", true, Basis(Vector3.UP, atan2(way.x, way.z)))
		last = p


func _sea() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/d24_sea.gdshader")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 72
	var rings := [[0.95, 0.9], [0.985, 1.0], [1.03, 0.8], [1.09, 0.4], [1.2, 0.0], [1.6, 0.0], [6.0, 0.0]]
	for r in rings.size() - 1:
		for i in n:
			var p: Array = []
			for e: Array in [[rings[r], i], [rings[r], i + 1], [rings[r + 1], i + 1], [rings[r + 1], i]]:
				var a: float = TAU * e[1] / n
				var d := Vector2(cos(a), sin(a))
				var k: float = e[0][0] / share(d.x, d.y)
				p.append([Vector3(d.x * k, -0.62, d.y * k), e[0][1]])
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(p[k][1], 0))
				st.add_vertex(p[k][0])
	var m := MeshInstance3D.new()
	m.name = "Sea"
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func air() -> Environment:
	var e := super()
	var sky := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/d24_sky.gdshader")
	sky.sky_material = mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.ambient_light_energy = n_("dark") * n_("brightness")
	e.tonemap_exposure = n_("brightness")
	e.fog_light_color = Color(0.03, 0.045, 0.085)
	e.fog_density = n_("fog")
	e.fog_sky_affect = 0.0
	_sky_air = e
	D39Grade.look(e, "island")
	return e


## Up in the air the night is clearer. k: 0 on the ground .. 1 high up.
func fog(k: float) -> void:
	if _sky_air:
		_sky_air.fog_density = lerpf(n_("fog"), n_("fog_high"), k)


## Solid for him who flies: [size, middle].
func _solid(size: Vector3, at: Vector3) -> void:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	c.position = at
	air_body.add_child(c)


## What stands about high up or beyond the walls and was only a picture until somebody could fly there.
func _air_shapes() -> void:
	var z := -112.0
	for e: Array in [[-48, 24, 13], [-20, 20, 17], [10, 26, 14], [42, 22, 12]]:   # the closed palace
		_solid(Vector3(e[1], e[2], 14), Vector3(e[0], e[2] / 2.0, z - 13))
	for x: float in [-34.0, 26.0]:
		_solid(Vector3(6, 28, 6), Vector3(x, 14, z - 14))
	for l in lamps:
		if l["post"]:
			_solid(Vector3(0.25, l["at"].y + 0.3, 0.25), Vector3(l["at"].x, (l["at"].y + 0.3) / 2, l["at"].z))
	for e: Array in _palms:
		_solid(Vector3(3.0, 1.8, 3.0) * e[1], (e[0] as Vector3) + Vector3.UP * 7.4 * e[1])
		_solid(Vector3(0.4, 7.0 * e[1], 0.4), (e[0] as Vector3) + Vector3.UP * 3.5 * e[1])
	for e: Array in _air_list:
		_solid(e[0], e[1])


## What sticks out of the walls without being solid: awnings (one can step on them: `step`), lamps. D24Moves runs up the
## walls beside it: {p: on the wall at the ground, out, half: width to each side, low, high, deep, step}
var juts: Array[Dictionary] = []
var _air_list: Array = []     # [size, middle], noted while it is built (_port)

# --- the blocks ------------------------------------------------------------------------------------------------------------

func _block(i: int) -> void:
	var r := D24Plan.block(i)
	kit = D37Kit.start(self, i)
	if kit:
		if _kit_mat == null:
			_kit_mat = D37Kit.material()
		_block_mat = _kit_mat
	if D28World.on("trims"):      # Draft 28: a curb along the road
		for e: Array in _sides(r.grow(D24Plan.SETBACK - 0.08)):
			_at("concrete", e[0], e[1], 0.16, e[2] * 2, 0.1, "in", false)
	match D24Plan.kind(i):
		"homes", "market", "safe":
			_homes(i)
		"slum":
			_slum(i)
		"site":
			_site(i)
		"temple":
			_temple(r)
		"mafia":
			_mafia_yard(i, r)
	if kit:
		kit.finish()
		kit = null


func _homes(i: int) -> void:
	var market := D24Plan.kind(i) == "market"
	for c in 3:
		for r in 3:
			if c == 1 and r == 1:
				continue
			var middle := c == 1 or r == 1
			var safe := i == D24Plan.SAFE and c == 0 and r == 2
			var two := not middle and not safe and _rng.randf() < n_("two_storeys")
			_home(i, c, r, 2 if two else 1, market)
	_court(i)
	if i == D24Plan.SAFE:
		_safe_place(D24Plan.plot(i, 0, 2))


## One house. Two storeys: the upper one covers only a part, so that from the terrace (4.4 m) one gets on (2.2 m) and up.
func _home(i: int, c: int, r: int, floors: int, market := false) -> void:
	var p := D24Plan.plot(i, c, r)
	var many: int = (Config.value("d24_island", "walls") as Array).size()
	var col := "wall%d" % _rng.randi_range(0, many - 1) if _rng.randf() < 0.85 else "brick"
	var roof := "roof2" if _rng.randf() < 0.25 else "roof"
	_body_of(p, 0.0, col, roof, 1)
	drawn[0]["walls"].append([p, true])
	var sides := _sides(p)
	for k in 4:
		var m: Vector3 = sides[k][0]
		var out: Vector3 = sides[k][1]
		var road := k == 0 and r == 0 or k == 1 and c == 2 or k == 2 and r == 2 or k == 3 and c == 0
		_front(m, out, sides[k][2], 0.0, road, market and road, i)
		if not (c == 1 or r == 1) and _rng.randf() < 0.3 and road:
			_at(col, m + Vector3.UP * H - out * 0.09, out, 0.18, sides[k][2] * 2, 0.42, "out")
			if kit:
				kit.rim(m, out, sides[k][2])
	if floors == 2:
		var up := p
		var big := 0.58
		if _rng.randf() < 0.5:
			up.size.x *= big
			if c == 2:
				up.position.x = p.end.x - up.size.x
		else:
			up.size.y *= big
			if r == 2:
				up.position.y = p.end.y - up.size.y
		var col2 := col if _rng.randf() < 0.7 else "block"
		_body_of(up, H, col2, roof, 2)
		var us := _sides(up)
		for k in 4:
			_front(us[k][0] + Vector3.UP * H, us[k][1], us[k][2], H, false, false, i)
		# The step up: a small room for the water tank.
		var face: Array = us[1] if up.size.x < p.size.x and c != 2 else us[3] if up.size.x < p.size.x else us[2] if r != 2 else us[0]
		var a: Vector3 = face[0] + face[1] * 0.85 + Vector3.UP * H + face[1].cross(Vector3.UP) * (face[2] - 1.3)
		_at("block", a, face[1], 1.7, 2.0, 2.2, "" if kit else "out")
		if kit:
			kit.put("steproom", a, face[1], kit._paints[i % kit._paints.size()])
		_at("arrow", a + Vector3.UP * 2.2, face[1], 1.72, 0.25, 0.012, "in", false)
		if _rng.randf() < 0.5:
			hides.append(_c3(up.get_center(), H * 2))
	else:
		_on_the_roof(p, c == 1 or r == 1, i)


## Its walls and its flat roof.
func _body_of(p: Rect2, y: float, col: String, roof: String, level: int) -> void:
	_box("", _c3(p.position, y), _c3(p.end, y + H), "")
	if kit:
		kit.body(p, y, col, level)
	else:
		_box(col, _c3(p.position, y), _c3(p.end, y + H - 0.14), "out", false)
	_box(roof, _c3(p.position - Vector2.ONE * 0.1, y + H - 0.14), _c3(p.end + Vector2.ONE * 0.1, y + H), "out", false)
	routes.open(level, p)
	drawn[level]["floors"].append(p)


## Doors and windows of a wall. `m`: its middle at the bottom.
func _front(m: Vector3, out: Vector3, half: float, y: float, road: bool, shop: bool, i: int) -> void:
	var s := out.cross(Vector3.UP)
	var u := -half + 1.2
	var n := 0
	var door := y == 0.0 and road
	if shop:
		_shop_front(m, out, half, i)
		return
	var keep := [_in, _out]
	if kit:      # (the same numbers are drawn, but the pictures come from the kit)
		_in = _new_boxes()
		_out = _new_boxes()
	while u < half - 0.8:
		var p := m + s * u
		if door and n == 1:
			if kit:
				kit.opening("door", p, out, false, road)
			_at(["door", "doorb", "doorg"][_rng.randi_range(0, 2)], p, out, 0.14, 1.0, 2.1, "out", false)
			_at("trim", p + Vector3.UP * 2.1, out, 0.2, 1.3, 0.12, "in", false)
			if D28World.on("trims"):
				_at("iron", p + Vector3.UP * 0.16, out, 0.16, 0.92, 0.2, "in", false)      # (Draft 28: a kick plate)
			_at("stone", p + out * 0.25, out, 0.5, 1.3, 0.16, "in", false)
			if _rng.randf() < 0.6:
				_out.box(["tin", "tinb", "tinr"][_rng.randi_range(0, 2)], s.abs() * 2.2 + out.abs() * 0.95 + Vector3.UP * 0.04, p + out * 0.45 + Vector3.UP * 2.62, Basis(s, 0.22 * (1.0 if true else 0.0)))
				juts.append({"p": p, "out": out, "half": 1.1, "low": 2.45, "high": 2.8, "deep": 0.95, "step": true})
				if kit:
					kit._houses[-1][4][-1]["awning"] = true
			if _rng.randf() < n_("door_lamps"):
				_wall_lamp(p + Vector3.UP * 2.95 + s * 0.9, out, 2.1, _rng.randf() < 0.35)
				if kit:
					kit.put("lamp", p + Vector3.UP * 2.95 + s * 0.9, out)
		elif _rng.randf() < (0.8 if road else 0.45):
			var lit := _rng.randf() < n_("lit_windows")
			var w := _rng.randf_range(0.8, 1.15)
			if kit:
				kit.opening("window", p, out, lit, road)
			_at("trim", p + Vector3.UP * 1.35, out, 0.12, w + 0.2, 1.25, "in", false)
			_at(("lit" if _rng.randf() < 0.75 else "litc") if lit else "pane", p + Vector3.UP * 1.45, out, 0.16, w, 1.05, "out" if lit else "in", false)
			_at("iron", p + Vector3.UP * 1.95, out, 0.2, w, 0.04, "in", false)
			for q: float in [-0.25, 0.0, 0.25]:
				_at("iron", p + Vector3.UP * 1.45 + s * q * w, out, 0.2, 0.03, 1.05, "in", false)
		u += _rng.randf_range(1.8, 2.5)
		n += 1
	_in = keep[0]
	_out = keep[1]


## An open shop: shutter up, goods, a board above. The real ones are in D24Shops.
func _shop_front(m: Vector3, out: Vector3, half: float, i: int) -> void:
	var s := out.cross(Vector3.UP)
	var u := -half + 1.7
	while u < half - 1.4:
		var p := m + s * u
		var open_ := _rng.randf() < 0.5
		var back := Vector3.ZERO
		if kit:      # (a recess in the wall, or a real shutter; the board and the roof over it are pieces)
			kit.opening("open" if open_ else "roller", p, out, open_, true)
			back = -out * (D37Kit.SHOP_DEEP - 0.12)
		if open_:
			_at("inside", p + back + Vector3.UP * (0.0 if kit else 0.75), out, 0.1, 2.3, 2.2 if kit else 1.45, "out", false)
			_at("litc" if _rng.randf() < 0.4 else "lit", p + Vector3.UP * 2.08, out, 0.16, 1.5, 0.06, "out", false)
			for h: float in [1.05, 1.5]:
				_at("wood2", p + back * 0.7 + Vector3.UP * h, out, 0.3, 2.2, 0.04, "in", false)
				for k in 8:
					_at(["cloth1", "cloth2", "cloth3", "ting", "cloth4", "boxr"][_rng.randi_range(0, 5)], p + back * 0.7 + s * (-0.95 + k * 0.27) + Vector3.UP * (h + 0.04), out, 0.24, 0.19, _rng.randf_range(0.12, 0.3), "in", false)
			_at("wood", p + out * 0.3, out, 0.6, 2.4, 0.8, "out")
			for k in 6:
				_at(["cloth1", "cloth2", "cloth3", "ting", "cloth4"][_rng.randi_range(0, 4)], p + out * 0.3 + s * (-1.0 + k * 0.4) + Vector3.UP * 0.8, out, 0.34, 0.3, _rng.randf_range(0.12, 0.34), "in", false)
		elif not kit:
			_at("tin", p, out, 0.12, 2.4, 2.4, "out", false)
		var board: String = ["ad1", "ad2", "boxr", "boxb", "boxg"][_rng.randi_range(0, 4)]
		var cloth: String = ["cloth1", "cloth2", "cloth3", "tarp"][_rng.randi_range(0, 3)]
		if not kit:
			_at(board, p + Vector3.UP * 2.75, out, 0.18, 2.7, 0.75, "out", false)
			_out.box(cloth, s.abs() * 2.6 + out.abs() * 1.1 + Vector3.UP * 0.03, p + out * 0.55 + Vector3.UP * 2.6, Basis(s, 0.25))
		juts.append({"p": p, "out": out, "half": 1.35, "low": 0.0, "high": 3.5, "deep": 1.12, "step": true})
		if open_ and _rng.randf() < 0.7:
			_lamp(p + out * 1.0 + Vector3.UP * 2.35, 1.9, 0, _rng.randf() < 0.5)
		u += 3.1
	if stands.size() < 40:
		stands.append([m, out, i])


## What lies on a flat roof; `bare` = the parkour goes over it: only things to go over.
func _on_the_roof(p: Rect2, bare: bool, i: int) -> void:
	var c := p.get_center()
	var k := _rng.randf()
	if i == D24Plan.SAFE and p.is_equal_approx(D24Plan.plot(i, 0, 2)):
		return
	if bare:
		if k < 0.35:
			_crates(_c3(c + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)), H), 1, 0.8, "x", "out")
		return
	if k < 0.4:  # a black water tank
		var a := _c3(p.position + Vector2(1.1, 1.1), H)
		if kit:
			kit.put("tank", a, Vector3.BACK)
		else:
			_out.cyl("black", 0.6, 1.3, a + Vector3.UP * 0.75, "y", 12)
			_out.cyl("black", 0.3, 0.2, a + Vector3.UP * 1.45, "y", 10)
		_box("", a - Vector3(0.6, 0, 0.6), a + Vector3(0.6, 1.4, 0.6), "")
		_at("brick", a, Vector3.RIGHT, 1.3, 1.3, 0.12, "" if kit else "out", false)
	elif k < 0.75:  # washing
		var y := H + 1.9
		var x0 := p.position.x + 1.0
		var x1 := p.end.x - 1.0
		var z := c.y + _rng.randf_range(-2, 2)
		for x: float in [x0, x1]:
			_box("wood2", Vector3(x - 0.05, H, z - 0.05), Vector3(x + 0.05, y, z + 0.05), "out")
		_box("iron", Vector3(x0, y - 0.05, z - 0.01), Vector3(x1, y - 0.03, z + 0.01), "in", false)
		var x := x0 + 0.5
		while x < x1 - 0.8:
			var w := _rng.randf_range(0.5, 1.1)
			_box("cloth%d" % _rng.randi_range(1, 4), Vector3(x, y - _rng.randf_range(0.7, 1.2), z - 0.015), Vector3(x + w, y - 0.04, z + 0.015), "in", false)
			x += w + 0.25
	else:
		_crates(_c3(c, H), 2, 1.0, "x", "out")
	if _rng.randf() < 0.35:
		hides.append(_c3(p.end - Vector2(1.6, 1.6), H))


## The yard in the middle of a block, with the two ways up: box, tin shed, roof.
func _court(i: int) -> void:
	var p := D24Plan.plot(i, 1, 1)
	var c := _c3(p.get_center())
	var north := D24Plan.plot(i, 1, 0)
	var south := D24Plan.plot(i, 1, 2)
	_way_up(Vector3(c.x - 1.5, 0, north.end.y), Vector3.BACK)
	_way_up(Vector3(c.x + 1.5, 0, south.position.y), Vector3.FORWARD)
	# Wall to wall up between two houses, from the road.
	var a := D24Plan.plot(i, 0, 0)
	if D24Plan.block(i).size.x > 30.0:
		if D24Plan.kind(i) != "site":   # (there the steps of the building site stand in the alley)
			_tic(Vector3((a.end.x + north.position.x) / 2, 0, a.position.y + 1.3), Vector3.BACK, north)
		var b := D24Plan.plot(i, 2, 2)
		_tic(Vector3((b.position.x + south.end.x) / 2, 0, b.end.y - 1.3), Vector3.FORWARD, south)
	match i % 4:
		0:
			_tree(c + Vector3(1.6, 0, 0.5))
		1:  # a well
			_out.cyl("stone", 1.0, 0.8, c + Vector3(1.2, 0.4, 0), "y", 14)
			_out.cyl("water", 0.8, 0.02, c + Vector3(1.2, 0.81, 0), "y", 12)
			_box("", c + Vector3(0.3, 0, -0.9), c + Vector3(2.1, 0.8, 0.9), "")
		2:
			_crates(c + Vector3(1.5, 0, 1.0), 2, 1.0, "z", "out")
			_fire(c + Vector3(-1.2, 0, 0.6))
		3:
			_at("tinr", c + Vector3(1.8, 0, 0), Vector3.RIGHT, 2.6, 2.4, 2.2)
	hides.append(c + Vector3(-3.6, 0, 3.2))
	_lamp_post(c + Vector3(-2.4, 0, -1.6), 4.2, 3.2, i % 2 == 0)


## A box (1.1 m), a tin shed (2.4 m) at the wall, the roof (4.4 m): at a sprint he runs up it by himself.
func _way_up(wall: Vector3, out: Vector3) -> void:
	_at("tin", wall + out * 1.0, out, 2.0, 2.6, 2.4)
	_at("wood2", wall + out * 2.02, out, 0.06, 0.9, 1.8, "in", false)
	_at("wood", wall + out * 2.6, out, 1.2, 1.5, 1.15)
	for q: float in [1.0, 0.55]:
		_at("arrow", wall + out * (2.6 + q * 0.5), out, 0.1, 1.5, 1.165, "in", false)
	_at("arrow", wall + out * 1.95, out, 0.08, 2.6, 2.415, "in", false)


func _tic(at: Vector3, d: Vector3, to: Rect2) -> void:
	spots.append({"kind": "tic", "a": at, "d": d, "b": _c3(Vector2(clampf(at.x, to.position.x + 0.7, to.end.x - 0.7), at.z + d.z * 2.4), H)})
	for q: float in [-1.0, 1.0]:
		for y: float in [1.4, 2.8]:
			_box("arrow", Vector3(at.x + q * (D24Plan.ALLEY / 2 - 0.03) - 0.03, y - 0.15, at.z + d.z * 0.6 - 0.3), Vector3(at.x + q * (D24Plan.ALLEY / 2 - 0.03) + 0.03, y + 0.15, at.z + d.z * 0.6 + 0.3), "in", false)


func _tree(p: Vector3) -> void:
	_air_list.append([Vector3(4.4, 2.6, 4.4), p + Vector3.UP * 4.4])
	_out.cyl("bark", 0.42, 3.2, p + Vector3.UP * 1.6, "y", 8, 0.26)
	_box("", p - Vector3(0.3, 0, 0.3), p + Vector3(0.3, 3.4, 0.3), "")
	for k in 46:
		var a := k * 2.4
		var far := 0.5 + 1.9 * sqrt(k / 46.0)
		var q := p + Vector3(cos(a) * far, 3.2 + 1.9 * (1.0 - far / 2.6) + 0.5 * (k % 3), sin(a) * far)
		_out.box("leaf" if k % 3 else "leaf2", Vector3(1.0, 0.16, 0.8) * _rng.randf_range(0.7, 1.2), q, Basis(Vector3(cos(a), 0.3, sin(a)).normalized(), a * 1.7))


## A burning drum.
func _fire(p: Vector3) -> void:
	_out.cyl("rust", 0.3, 0.85, p + Vector3.UP * 0.43, "y", 10)
	_box("", p - Vector3(0.28, 0, 0.28), p + Vector3(0.28, 0.85, 0.28), "")
	for k in 4:
		_out.box("fire", Vector3(0.12, 0.4, 0.12), p + Vector3(0.12 * cos(k * 1.6), 0.95, 0.12 * sin(k * 1.6)), Basis(Vector3(cos(k), 0, sin(k)).normalized(), 0.35))
	lamps.append({"at": p + Vector3.UP * 2.2, "r": 2.7, "level": roundi(p.y / H), "color": Color(1.0, 0.5, 0.18), "on": true, "post": false, "house": -1})


func _lamp_post(p: Vector3, high: float, r: float, cold := false) -> void:
	_box("iron", p - Vector3(0.06, 0, 0.06), p + Vector3(0.06, high + 0.1, 0.06), "out")
	_lamp(p + Vector3.UP * high, r, 0, cold)


# --- the other blocks ----------------------------------------------------------------------------------------------------------

## Four houses in the middles of the sides (the way over the roofs), and round them tin huts.
func _slum(i: int) -> void:
	for e: Array in [[1, 0], [0, 1], [2, 1], [1, 2]]:
		_home(i, e[0], e[1], 1)
	_court(i)
	for c: int in [0, 2]:
		for r: int in [0, 2]:
			var p := D24Plan.plot(i, c, r)
			for x in 2:
				for z in 2:
					var w := (p.size.x - 1.3) / 2
					var d := (p.size.y - 1.3) / 2
					var o := p.position + Vector2(x * (w + 1.3), z * (d + 1.3))
					var q := Rect2(o + Vector2(_rng.randf_range(0, 0.4), _rng.randf_range(0, 0.4)), Vector2(w - 0.4, d - 0.4))
					var h := _rng.randf_range(2.05, 2.4)
					var mat: String = ["tin", "tinb", "tinr", "ting", "wood", "brick"][_rng.randi_range(0, 5)]
					_box(mat, _c3(q.position), _c3(q.end, h - 0.06), "out", false)
					_box("", _c3(q.position), _c3(q.end, h), "")
					_box("tin" if _rng.randf() < 0.6 else "tarp", _c3(q.position - Vector2.ONE * 0.18, h - 0.06), _c3(q.end + Vector2.ONE * 0.18, h), "out", false)
					drawn[0]["walls"].append([q, false])
					var s: Array = _sides(q)[(x + z * 2) % 4]
					if kit:
						kit.hut(q, h, (x + z * 2) % 4)
					else:
						_at("door", s[0], s[1], 0.08, 0.8, 1.75, "in", false)
					if _rng.randf() < 0.4 and not kit:
						_at("lit", s[0] + s[1].cross(Vector3.UP) * 1.1 + Vector3.UP * 1.1, s[1], 0.08, 0.5, 0.5, "out", false)
					for k in 3:  # stones and tyres hold the roof down
						_out.box("rubbish", Vector3(0.3, 0.14, 0.24), _c3(q.position + Vector2(_rng.randf() * q.size.x, _rng.randf() * q.size.y), h + 0.05), Basis(Vector3.UP, k))


## A house that was never finished: floors on pillars, open on all sides.
func _site(i: int) -> void:
	for e: Array in [[1, 0], [0, 1], [2, 1], [1, 2], [0, 2]]:
		_home(i, e[0], e[1], 1)
	_court(i)
	for e: Array in [[0, 0], [2, 0], [2, 2]]:
		var p := D24Plan.plot(i, e[0], e[1])
		for l: int in [1, 2]:
			_box("slab", _c3(p.position, l * H - 0.25), _c3(p.end, l * H), "out")
			routes.open(l, p)
			drawn[l]["floors"].append(p)
		for x: float in [0.25, p.size.x / 2, p.size.x - 0.25]:
			for z: float in [0.25, p.size.y / 2, p.size.y - 0.25]:
				var a := _c3(p.position + Vector2(x, z))
				_box("concrete", a - Vector3(0.2, 0, 0.2), a + Vector3(0.2, H - 0.25, 0.2), "out")
				_box("concrete", a + Vector3(-0.2, H, -0.2), a + Vector3(0.2, 2 * H - 0.25, 0.2), "out")
				for q in 4:
					_out.box("rust", Vector3(0.02, 0.9, 0.02), a + Vector3(0.12 * (1 if q % 2 else -1), 2 * H + 0.45, 0.12 * (1 if q > 1 else -1)))
		_sheds.append(p)
		if kit:      # bricks beside the pillars
			for q: Array in [[Vector2(1.1, 0.35), Vector3.BACK], [Vector2(p.size.x - 0.35, p.size.y - 1.2), Vector3.LEFT], [Vector2(p.size.x / 2 - 0.9, p.size.y - 0.35), Vector3.FORWARD]]:
				for l in 2:
					kit.put("bricks", _c3(p.position + q[0], l * H), q[1])
		_crates(_c3(p.get_center() + Vector2(1.4, 1.4)), 2, 1.0, "x", "out")
		# Up inside: two blocks on the first floor, 2.2 m high each time.
		var b := _c3(p.position + Vector2(p.size.x + 0.9, 2.0) if e[0] == 0 else p.position + Vector2(-0.9, 2.0))
		_at("block", b, Vector3.RIGHT, 1.7, 2.2, 2.2)
		_at("block", b + Vector3.UP * H, Vector3.RIGHT, 1.7, 2.2, 2.2)
		_at("slab", b + Vector3.UP * (H - 0.25), Vector3.RIGHT, 1.8, 2.4, 0.25)
		hides.append(_c3(p.get_center(), H * 2))
		_lamp(_c3(p.get_center(), H - 0.7), 3.0, 0, true)


const WALL_STONE := Color(0.5, 0.46, 0.4)
var holy := Rect2()      # Draft 35: nobody runs up its walls


func _temple(r: Rect2) -> void:
	holy = r
	var c := _c3(r.get_center())
	for k in 4:
		var h := 0.35
		_box("stone", c - Vector3(9 - k * 0.6, 0, 9 - k * 0.6) + Vector3.UP * k * h, c + Vector3(9 - k * 0.6, (k + 1) * h, 9 - k * 0.6), "out")
	routes.shut(0, Rect2(r.get_center() - Vector2(9, 9), Vector2(18, 18)))
	var y := 1.4
	for x: float in [-5.0, 5.0]:
		for z: float in [-5.0, -1.7, 1.7, 5.0]:
			_box("trim", c + Vector3(x - 0.3, y, z - 0.3), c + Vector3(x + 0.3, y + 3.0, z + 0.3), "out")
	_box("wall1", c + Vector3(-3, y, -4.4), c + Vector3(3, y + 3.0, 2.0), "out")
	_box("slab", c + Vector3(-5.8, y + 3.0, -5.8), c + Vector3(5.8, y + 3.35, 5.8), "out")
	for k in 6:  # the tower, painted figures on every step
		var w := 3.4 - k * 0.48
		var b := y + 3.35 + k * 1.05
		_box(["wall3", "wall5", "wall1"][k % 3], c + Vector3(-w, b, -w - 1), c + Vector3(w, b + 1.05, w - 1), "out", k < 2)
		_air_list.append([Vector3(w * 2, 1.05, w * 2), c + Vector3(0, b + 0.52, -1)])
		if kit:      # little houses with pillars all round, as on real towers of temples
			var n := maxi(2, roundi(w * 2 / 1.0))
			for e: Array in _sides(Rect2(c.x - w, c.z - w - 1, w * 2, w * 2)):
				for q in n:
					kit.put("shrine", e[0] + Vector3.UP * b + Vector3.UP.cross(e[1]) * ((q + 0.5) * w * 2 / n - w) - e[1] * 0.04, e[1], kit._paints[(q + k) % kit._paints.size()], w * 2 / n / 0.94, 0.98 if q % 2 else 0.9)
			continue
		for q in 7 - k:
			var u := lerpf(-w + 0.3, w - 0.3, q / maxf(6.0 - k, 1.0))
			_out.box(["cloth1", "cloth2", "cloth3", "ting"][(q + k) % 4], Vector3(0.34, 0.75, 0.2), c + Vector3(u, b + 0.5, w - 0.95))
	if kit:
		kit.put("shala", c + Vector3(0, y + 3.35 + 6 * 1.05, -1), Vector3.BACK, kit._paints[0])
		kit.belt("cornice", Rect2(c.x - 5.8, c.z - 5.8, 11.6, 11.6), y + 3.35)
		for x: float in [-5.0, 5.0]:
			for z: float in [-5.0, -1.7, 1.7, 5.0]:
				kit.put("capital", c + Vector3(x, y + 3.0, z), Vector3(signf(x), 0, 0), WALL_STONE)
	else:
		_out.ball("cloth3", 0.4, c + Vector3(0, y + 10.1, -1))
	_box("door", c + Vector3(-0.8, y, 1.95), c + Vector3(0.8, y + 2.2, 2.05), "out", false)
	for x: float in [-1.6, 1.6]:
		_out.box("lit", Vector3(0.14, 0.2, 0.14), c + Vector3(x, y + 1.2, 2.2))
	_lamp(c + Vector3(0, 3.9, 7.4), 3.4, 0)
	_lamp(c + Vector3(0, 3.9, -7.6), 3.0, 0)
	_tree(c + Vector3(-13, 0, 11))
	_tree(c + Vector3(13, 0, 12))
	_tree(c + Vector3(-13, 0, -12))
	for s: Array in _sides(r):
		for q: float in [-1.0, 1.0]:
			_at("wall3", s[0] + s[1].cross(Vector3.UP) * q * (s[2] / 2 + 1.4), s[1], 0.3, s[2] - 2.8, 1.0)
			if kit:      # its cap and its pillars
				_at("trim", s[0] + s[1].cross(Vector3.UP) * q * (s[2] / 2 + 1.4) + Vector3.UP, s[1], 0.42, s[2] - 2.7, 0.07, "out", false)
				for v in 5:
					var c2: Vector3 = s[0] + s[1].cross(Vector3.UP) * q * (3.0 + (s[2] - 3.2) * v / 4)
					_at("wall1", c2, s[1], 0.4, 0.44, 1.1, "out", false)
					_at("trim", c2 + Vector3.UP * 1.1, s[1], 0.5, 0.54, 0.09, "out", false)
	hides.append(c + Vector3(12, 0, -12))
	hides.append(c + Vector3(-4, 1.4, 4))


## A walled yard with one house in a corner, cars, crates, drums, a table: a hangout of the mafia.
func _mafia_yard(i: int, r: Rect2) -> void:
	yards.append({"block": i, "rect": r, "port": false})
	drawn[0]["floors"].append(r)
	var s := _sides(r)
	for k in 4:
		var m: Vector3 = s[k][0]
		var out: Vector3 = s[k][1]
		var side := out.cross(Vector3.UP)
		var half: float = s[k][2]
		var gate := 3.0 if k % 2 == i % 2 else 0.0
		for q: float in [-1.0, 1.0]:
			var a := gate
			var mid := m + side * q * (a + half) / 2
			_at("brick", mid - out * 0.15, out, 0.3, half - a, 2.3)
			_at("trim", mid - out * 0.15 + Vector3.UP * 2.3, out, 0.4, half - a, 0.08, "in", false)
			if kit:      # pillars in the wall
				var n := maxi(2, roundi((half - a) / 3.2))
				for v2 in n:
					var c2 := m - out * 0.15 + side * q * (a + 0.3 + (half - a - 0.6) * v2 / (n - 1))
					_at("brick", c2, out, 0.42, 0.5, 2.36, "out", false)
					_at("trim", c2 + Vector3.UP * 2.36, out, 0.5, 0.58, 0.1, "out", false)
			var v := a + 0.5
			while v < half:
				_at("iron", m - out * 0.15 + side * q * v + Vector3.UP * 2.3, out, 0.05, 0.05, 0.45, "in", false)
				v += 1.5
			if gate > 0.0:
				_at("stone", m - out * 0.15 + side * q * (gate + 0.3), out, 0.7, 0.7, 2.9)
				_out.box("red", Vector3.ONE * 0.22, m - out * 0.15 + side * q * (gate + 0.3) + Vector3.UP * 3.1)
	var at_w := i % 6 > 2
	var house := Rect2(r.position + Vector2(0.4 if at_w else r.size.x - 13.4, 0.4), Vector2(13, 9))
	if kit:
		kit.plain_top = true
	_body_of(house, 0.0, "wall7", "roof", 1)
	drawn[0]["walls"].append([house, true])
	var hs := _sides(house)
	for k in 4:
		_front(hs[k][0], hs[k][1], hs[k][2], 0.0, k == 2, false, i)
	for k: int in [2, 1 if at_w else 3]:  # the edge of its roof is cover
		_at("wall7", hs[k][0] + Vector3.UP * H - hs[k][1] * 0.1, hs[k][1], 0.2, hs[k][2] * 2 - 2.4, 0.95)
		if kit:
			_at("trim", hs[k][0] + Vector3.UP * (H + 0.95) - hs[k][1] * 0.1, hs[k][1], 0.28, hs[k][2] * 2 - 2.32, 0.07, "out", false)
	var foot: Vector3 = hs[2][0] + Vector3.RIGHT * (5.0 if at_w else -5.0)
	_ladder(foot, Vector3.BACK, 0.0, H, "ladder")
	_crates(_c3(house.get_center(), H), 2, 1.0, "x", "out")
	_lamp(_c3(house.get_center() + Vector2(0, 3), H + 2.8), 3.0, 1)
	_box("iron", _c3(house.get_center() + Vector2(0, 3), H) - Vector3(0.05, 0, 0.05), _c3(house.get_center() + Vector2(0, 3), H + 2.8) + Vector3(0.05, 0, 0.05), "out")
	var c := _c3(r.get_center())
	var x := 1.0 if at_w else -1.0
	_crates(c + Vector3(-6 * x, 0, 3), 3, 1.05, "x", "out")
	_crates(c + Vector3(7 * x, 0, -3), 2, 1.9, "z", "out")
	_crates(c + Vector3(-1 * x, 0, 11), 2, 1.05, "x", "out")
	_crates(c + Vector3(11 * x, 0, 7), 3, 1.05, "z", "out")
	for k in 5:
		var p := c + Vector3(3.5 + 0.7 * (k % 3), 0, 8.0 + 0.7 * (k / 3))
		_out.cyl("boxb" if k % 2 else "boxr", 0.31, 0.95, p + Vector3.UP * 0.475, "y", 10)
	_box("", c + Vector3(3.2, 0, 7.7), c + Vector3(5.3, 0.95, 9.1), "")
	_at("brick", c + Vector3(-11 * x, 0, -4), Vector3.RIGHT, 0.3, 4.5, 1.1)
	_at("brick", c + Vector3(1 * x, 0, -5.5), Vector3.BACK, 0.3, 4.0, 1.1)
	_fire(c + Vector3(-3.0 * x, 0, -1.5))
	for q: Vector3 in [Vector3(-9, 0, 9), Vector3(9, 0, 1), Vector3(-9, 0, -9)]:
		_lamp_post(c + Vector3(q.x * x, 0, q.z), 4.4, 3.6, q.z > 5.0)
	parking.append([c + Vector3(-12.5 * x, 0, 2.5), 0.4, "black"])
	parking.append([c + Vector3(12.0 * x, 0, -8.0), PI / 2, "jeep"])
	hides.append(c + Vector3(-13.5 * x, 0, 14))
	hides.append(_c3(house.position + Vector2(1.6, 1.6), H))


## The rooftop where Player 1 wakes up: a blue sheet on poles, mats, a radio, a lantern.
func _safe_place(p: Rect2) -> void:
	var c := _c3(p.get_center(), H)
	safe_roof = c
	rebels["safe"] = c
	for x: float in [-3.4, 1.2]:
		for z: float in [-3.4, 0.4]:
			_box("wood2", c + Vector3(x - 0.05, 0, z - 0.05), c + Vector3(x + 0.05, 2.5, z + 0.05), "out")
	_out.box("tarp", Vector3(5.2, 0.04, 4.4), c + Vector3(-1.1, 2.55, -1.5), Basis(Vector3.RIGHT, 0.09))
	for e: Array in [[-2.4, -2.2, "cloth1"], [-0.6, -2.2, "cloth3"]]:
		_out.box(e[2], Vector3(0.95, 0.05, 2.0), c + Vector3(e[0], 0.03, e[1]))
	_box("wood", c + Vector3(1.8, 0, -3.8), c + Vector3(3.2, 0.75, -3.0), "out")
	_out.box("black", Vector3(0.4, 0.24, 0.14), c + Vector3(2.3, 0.87, -3.4))
	_out.box("cross", Vector3(0.3, 0.2, 0.2), c + Vector3(2.8, 0.85, -3.4))
	_crates(c + Vector3(3.4, 0, 2.6), 1, 0.9, "x", "out")
	lamps.append({"at": c + Vector3(-1.1, 2.35, -1.2), "r": 3.1, "level": 1, "color": Color(1.0, 0.72, 0.38), "on": true, "post": false, "house": -1})
	_out.box("lamp", Vector3(0.14, 0.2, 0.14), c + Vector3(-1.1, 2.3, -1.2))
	# Down to the street, where the auto stands.
	_ladder(Vector3(c.x + 1.5, 0, p.end.y), Vector3.BACK, 0.0, H, "ladder")
	parking.append([Vector3(c.x - 1.5, 0, p.end.y + D24Plan.SETBACK + 1.2), PI / 2, "driver"])
	rebels["driver"] = Vector3(c.x + 3.2, 0, p.end.y + 0.55)


# --- over the roads ---------------------------------------------------------------------------------------------------------------

func _crossing(k: int) -> void:
	var e := D24Plan.crossing(k)
	var a: Vector3 = e[0]
	var b: Vector3 = e[1]
	var d := (b - a).normalized()
	var s := d.cross(Vector3.UP)
	var far := a.distance_to(b)
	var mid := (a + b) / 2
	match str(D24Plan.CROSSINGS[k][3]):
		"plank":
			for q: float in [-0.42, 0.0, 0.42]:
				_at("wood" if q else "wood2", mid + s * q - Vector3.UP * 0.1, d, far + 1.0, 0.36, 0.1 + 0.012 * (1.0 if q else 0.0), "out", false)
			_at("", mid - Vector3.UP * 0.12, d, far + 0.1, 1.3, 0.12, "")
			_at("iron", mid - Vector3.UP * 0.2, d, far + 0.6, 0.1, 0.1, "out", false)
			routes.open(1, Rect2(minf(a.x, b.x), minf(a.z, b.z), absf(a.x - b.x), absf(a.z - b.z)).grow(0.6))
		"wall":  # a hoarding beside the way: he runs along it
			var w := mid + s * 1.05
			_at("ad1" if k % 2 else "ad2", w - Vector3.UP * 0.5, d, far + 1.6, 0.16, 3.6)
			if D37Kit.on():      # a painted advertisement: a frame, a field, big letters on both sides
				var ads: Array = Config.value("d37_kit", "ads")
				for e2: float in [-0.5, 3.0]:
					_at("wood2", w + Vector3.UP * e2, d, far + 1.7, 0.22, 0.1, "out", false)
				for q: float in [-1.0, 1.0]:
					_at("wood2", w - Vector3.UP * 0.5 + d * q * (far / 2 + 0.8), d, 0.1, 0.22, 3.6, "out", false)
					_at("cloth4", w + s * q * 0.09 + Vector3.UP * 0.55, d, far + 0.6, 0.02, 1.7, "out", false)
					D37Kit.words(self, w + s * q * 0.11 + Vector3.UP * 1.4, s * q, ads[k % ads.size()], 3.0 * (far + 0.2) / 7.0, Color(0.5, 0.09, 0.06))
			_at("wood2", w + Vector3.UP * 3.1, d, far + 1.8, 0.24, 0.12, "in", false)
			for q: float in [-1.0, 1.0]:
				_box("iron", w + d * q * (far / 2 - 0.5) + s * 0.2 - Vector3(0.08, H, 0.08), w + d * q * (far / 2 - 0.5) + s * 0.2 + Vector3(0.08, 3.0, 0.08), "out")
			for q in (0 if D37Kit.on() else 5):
				_at("cloth%d" % (1 + (q + k) % 4), w - s * 0.09 + d * (q * 1.5 - 3.0) + Vector3.UP * (0.5 + 0.5 * (q % 2)), d, 1.0, 0.03, 1.2, "in", false)
			spots.append({"kind": "wall", "a": a - d * 0.4, "b": b + d * 0.9, "d": d, "s": s})
			spots.append({"kind": "wall", "a": b + d * 0.4, "b": a - d * 0.9, "d": -d, "s": s})
		"bar":
			for q: float in [-1.5, 1.5]:
				_at("iron", mid + s * q + Vector3.UP * 2.35, d, far + 1.2, 0.1, 0.1, "out", false)
				for z: float in [-1.0, 1.0]:
					_box("iron", mid + s * q + d * z * (far / 2 + 0.45) - Vector3(0.06, 0, 0.06), mid + s * q + d * z * (far / 2 + 0.45) + Vector3(0.06, 2.4, 0.06), "out")
			_at("arrow", mid + Vector3.UP * 2.3, s, 3.1, 0.07, 0.07, "out", false)
			spots.append({"kind": "bar", "a": a - d * 0.4, "b": b + d * 1.0, "d": d, "bar": mid + Vector3.UP * 2.33})
			spots.append({"kind": "bar", "a": b + d * 0.4, "b": a - d * 1.0, "d": -d, "bar": mid + Vector3.UP * 2.33})
	for e2: Array in [[a, -d], [b, d]]:  # yellow marks on both roofs
		for q in 3:
			for z: float in [-1.0, 1.0]:
				_out.box("arrow", Vector3(0.1, 0.012, 0.6), e2[0] + e2[1] * (0.7 + q * 0.55) + s * z * 0.2 + Vector3.UP * 0.012, Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.UP, z * 0.75 * (1.0 if e2[1] == d else -1.0)))


## Wires from high roofs down over the streets: he hangs on and slides (D24Moves "wire").
func _wires() -> void:
	for e: Array in Config.value("d24_island", "wires"):  # [block, c, r (a high roof of the building site), block, c, r (a low roof)]
		var p := D24Plan.plot(e[0], e[1], e[2])
		var q := D24Plan.plot(e[3], e[4], e[5])
		var pc := p.get_center()
		var qc := q.get_center()
		var flat_ := (qc - pc).normalized()
		var edge := pc + flat_ * minf(p.size.x / 2 / maxf(absf(flat_.x), 0.01), p.size.y / 2 / maxf(absf(flat_.y), 0.01))
		var a := _c3(edge - flat_ * 0.6, 2 * H)
		var b := _c3(qc, H)
		var d := _c3(flat_)
		_box("iron", a - d * 1.2 - Vector3(0.07, 0, 0.07), a - d * 1.2 + Vector3(0.07, 2.7, 0.07), "out")
		var top := a - d * 1.2 + Vector3.UP * 2.6
		var low := b + d * 1.0 + Vector3.UP * 2.3
		_box("iron", low - Vector3(0.07, 2.3, 0.07), low + Vector3(0.07, 0.1, 0.07), "out")
		_out.box("iron", Vector3(0.035, 0.035, top.distance_to(low)), (top + low) / 2, Basis.looking_at((low - top).normalized()))
		spots.append({"kind": "wire", "a": a, "b": b - d * 0.6, "d": d, "top": top, "low": low})


func _street_lamps() -> void:
	_start()
	var h := D24Plan.HALF + 0.35
	var n := 0
	for c in D24Plan.ROADS_X.size():
		for r in D24Plan.ROADS_Z.size():
			var p := D24Plan.corner(c, r)
			n += 1
			_street_lamp(p + Vector3(h if n % 2 else -h, 0, h if n % 3 else -h), Vector3(-signf(1.0 if n % 2 else -1.0), 0, 0), n)
			if c + 1 < D24Plan.ROADS_X.size() and _rng.randf() < n_("street_lamps"):
				n += 1
				_street_lamp(p + Vector3((D24Plan.ROADS_X[c + 1] - p.x) / 2 + 2.7, 0, h if n % 2 else -h), Vector3(0, 0, -1.0 if n % 2 else 1.0), n)
			if r + 1 < D24Plan.ROADS_Z.size() and _rng.randf() < n_("street_lamps"):
				n += 1
				_street_lamp(p + Vector3(h if n % 2 else -h, 0, (D24Plan.ROADS_Z[r + 1] - p.z) / 2 + 2.7), Vector3(-1.0 if n % 2 else 1.0, 0, 0), n)
	_end("lamps")


## A wooden pole with a tube on an arm, and wires that hang from it.
func _street_lamp(p: Vector3, d: Vector3, n: int) -> void:
	_box("", p - Vector3(0.09, 0, 0.09), p + Vector3(0.09, 5.8, 0.09), "")
	_out.cyl("wood2", 0.1, 6.6, p + Vector3.UP * 3.3, "y", 7, 0.075)
	_out.box("wood2", d.cross(Vector3.UP).abs() * 1.4 + Vector3.ONE * 0.08, p + Vector3.UP * 6.3)
	_out.box("iron", d.abs() * 1.5 + Vector3.ONE * 0.05, p + d * 0.75 + Vector3.UP * 5.5)
	_lamp(p + d * 1.45 + Vector3.UP * 5.3, 4.4, 0, n % 3 == 0)


# --- port, palace, beach ------------------------------------------------------------------------------------------------------------------

func _port() -> void:
	var r := D24Plan.PORT
	var g := D24Plan.GATE
	yards.append({"block": -1, "rect": r, "port": true})
	drawn[0]["floors"].append(r)
	for e: Array in [[r.position.x, g.x - 4.0], [g.x + 4.0, r.end.x]]:
		_box("block", Vector3(e[0], 0, r.position.y - 0.2), Vector3(e[1], 3.4, r.position.y + 0.2), "out")
		drawn[0]["walls"].append([Rect2(e[0], r.position.y - 0.4, e[1] - e[0], 0.8), true])
	for x: float in [r.position.x, r.end.x]:
		_box("block", Vector3(x - 0.2, 0, r.position.y), Vector3(x + 0.2, 3.4, r.end.y), "out")
		drawn[0]["walls"].append([Rect2(x - 0.4, r.position.y, 0.8, r.size.y), true])
	for q: float in [-1.0, 1.0]:
		var p := g + Vector3(q * 5.4, 0, 1.6)
		_box("wall7", p - Vector3(1.2, 0, 1.2), p + Vector3(1.2, 2.6, 1.2), "out")
		_box("litc", p + Vector3(-0.8, 1.2, -1.24), p + Vector3(0.8, 2.0, -1.18), "out", false)
		_box("iron", p + Vector3(-1.4, 2.6, -1.4), p + Vector3(1.4, 2.7, 1.4), "out", false)
		_lamp_post(g + Vector3(q * 3.7, 0, -0.8), 4.6, 3.4, true)
		_box("red", g + Vector3(q * 3.7 - 0.12, 3.5, -0.3), g + Vector3(q * 3.7 + 0.12, 3.8, -0.1), "out", false)
	for k in 8:  # the boom
		_box("cloth1" if k % 2 else "cloth4", g + Vector3(-3.6 + k * 0.9, 0.95, -0.06), g + Vector3(-2.7 + k * 0.9, 1.1, 0.06), "out", false)
	_box("", g + Vector3(-3.6, 0.9, -0.1), g + Vector3(3.6, 1.12, 0.1), "")
	_box("boxr", g + Vector3(-3.4, 4.7, -0.1), g + Vector3(3.4, 5.7, 0.1), "out", false)
	for q: float in [-3.3, 3.3]:
		_box("iron", g + Vector3(q - 0.08, 0, -0.08), g + Vector3(q + 0.08, 5.7, 0.08), "out", false)
	var n := 0
	for e: Array in [[-38, 100, 2], [-38, 104, 1], [-24, 97, 1], [-26, 108, 2], [-14, 103, 1], [-12, 111, 2], [22, 98, 2], [24, 106, 1], [36, 101, 1], [38, 109, 2], [50, 97, 1], [52, 104, 2], [64, 108, 1], [62, 99, 1]]:
		for l: int in e[2]:
			n += 1
			var paint: String = ["boxr", "boxb", "boxg", "boxy"][n % 4]
			_box(paint, Vector3(e[0] - 3.0, l * 2.5, e[1] - 1.2), Vector3(e[0] + 3.0, l * 2.5 + 2.45, e[1] + 1.2), "" if kit else "out")
			if kit:
				kit.put("container", Vector3(e[0], l * 2.5, e[1]), Vector3.BACK if n % 3 else Vector3.FORWARD, _all_paints[paint], 0.5)
				continue
			_box("black", Vector3(e[0] + 2.98, l * 2.5 + 0.1, e[1] - 0.02), Vector3(e[0] + 3.02, l * 2.5 + 2.3, e[1] + 0.02), "in", false)
		drawn[0]["walls"].append([Rect2(e[0] - 3, e[1] - 1.2, 6, 2.4), true])
	for e: Array in [[-32, 94], [-6, 96], [14, 96], [30, 93], [44, 112], [58, 112], [4, 106], [-20, 114]]:
		_crates(Vector3(e[0], 0, e[1]), 2, 1.05, "x", "out")
	for e: Array in [[-30, 101], [-6, 107], [14, 104], [30, 112], [46, 100], [60, 94]]:
		_lamp_post(Vector3(e[0], 0, e[1]), 5.4, 4.4, true)
	if kit:      # pillars and wire on its walls, doors of the guards' huts
		for e: Array in [[r.position.x, g.x - 4.0], [g.x + 4.0, r.end.x]]:
			var m := maxi(2, roundi((e[1] - e[0]) / 3.0))
			for k in m:
				kit.put("pier", Vector3(lerpf(e[0], e[1], (k + 0.5) / m), 0, r.position.y - 0.2), Vector3.FORWARD, Color.WHITE, 0.8, 0.385)
				kit.put("fence", Vector3(lerpf(e[0], e[1], (k + 0.5) / m), 3.4, r.position.y), Vector3.FORWARD, Color.WHITE, (e[1] - e[0]) / m / 3.0)
		for q: float in [-1.0, 1.0]:
			var p := g + Vector3(q * 5.4, 0, 1.6)
			kit.put("hutdoor", p + Vector3(-q * 1.2, 0, 0.1), Vector3(-q, 0, 0), kit._doors[2])
			kit.belt("cornice", Rect2(p.x - 1.2, p.z - 1.2, 2.4, 2.4), 2.6)
			kit.put("antenna", p + Vector3(0.8, 2.7, 0.8), Vector3.BACK, Color.WHITE, 0.8, 0.8)
	# The jetty and the boat.
	_box("wood", Vector3(-2, -0.5, r.end.y), Vector3(14, 0.05, 134), "out", false)
	for k in 6:
		for q: float in [-1.6, 13.6]:
			_out.cyl("wood2", 0.2, 3.0, Vector3(q, -0.9, 122 + k * 2.4), "y", 7)
	var b := Vector3(6, -0.6, 147)
	_out.box("boxb", Vector3(30, 3.4, 7), b + Vector3.UP * 1.2)
	_out.box("boxb", Vector3(5, 3.4, 5.0), b + Vector3(-15, 1.2, 0), Basis(Vector3.UP, PI / 4))
	_out.box("wall6", Vector3(9, 3.2, 5.4), b + Vector3(8, 4.5, 0))
	_out.box("wall6", Vector3(5, 2.4, 4.4), b + Vector3(9, 7.3, 0))
	for k in 6:
		_out.box("lit" if k % 3 else "litc", Vector3(0.9, 0.7, 0.1), b + Vector3(4.6 + k * 1.35, 4.8, -2.75))
	_out.cyl("iron", 0.12, 7.0, b + Vector3(-5, 6.0, 0), "y", 6)
	_out.box("red", Vector3.ONE * 0.3, b + Vector3(-5, 9.6, 0))
	_out.box("greenl", Vector3.ONE * 0.25, b + Vector3(-15, 3.4, -2.5))
	_air_list.append_array([[Vector3(34, 5, 7), b + Vector3(-1, 0.6, 0)], [Vector3(9, 3.2, 5.4), b + Vector3(8, 4.5, 0)], [Vector3(5, 2.4, 4.4), b + Vector3(9, 7.3, 0)], [Vector3(0.4, 7, 0.4), b + Vector3(-5, 6.0, 0)]])
	# Two cranes.
	for x: float in [-34.0, 56.0]:
		for q: Vector3 in [Vector3(-2.5, 0, 0), Vector3(2.5, 0, 0)]:
			_box("boxy", Vector3(x, 0, 117) + q - Vector3(0.3, 0, 0.3), Vector3(x, 15, 117) + q + Vector3(0.3, 0, 0.3), "out")
		_air_list.append_array([[Vector3(1.1, 1.1, 26), Vector3(x, 15.4, 121)], [Vector3(0.2, 8, 0.2), Vector3(x, 11, 130)]])
		_out.box("boxy", Vector3(1.1, 1.1, 26), Vector3(x, 15.4, 121))
		_out.box("iron", Vector3(0.06, 8, 0.06), Vector3(x, 11, 130))
		_out.box("red", Vector3.ONE * 0.4, Vector3(x, 16.3, 134))
	hides.append(Vector3(66, 0, 116))
	hides.append(Vector3(-42, 0, 116))


## The palace from outside: the gate is shut for good.
func _closed_palace() -> void:
	var z := -112.0
	var g := D24Plan.ROADS_X[3] as float
	_box("wall2", Vector3(-70, 0, z - 1.2), Vector3(g - 4, 7.0, z), "out")
	_box("wall2", Vector3(g + 4, 0, z - 1.2), Vector3(62, 7.0, z), "out")
	_box("wall2", Vector3(g - 4, 5.6, z - 1.2), Vector3(g + 4, 7.0, z), "out")
	_box("iron", Vector3(g - 4, 0, z - 0.8), Vector3(g + 4, 5.6, z - 0.5), "out")
	for k in 9:
		_box("rust", Vector3(g - 3.9 + k * 0.95, 0, z - 0.5), Vector3(g - 3.75 + k * 0.95, 5.6, z - 0.4), "out", false)
	drawn[0]["walls"].append([Rect2(-70, z - 1.2, 132, 1.2), true])
	for q: float in [-1.0, 1.0]:
		_box("stone", Vector3(g + q * 5 - 1, 0, z - 1.6), Vector3(g + q * 5 + 1, 8.6, z + 0.4), "out")
		_out.box("lamp", Vector3(0.5, 0.7, 0.5), Vector3(g + q * 5, 9.0, z - 0.6))
		_lamp_post(Vector3(g + q * 4.2, 0, z + 5), 4.6, 3.4)
	for k in 4:  # beams and wire before it
		_box("cloth3" if k % 2 else "black", Vector3(g - 3.2 + k * 1.6, 0.8, z + 3.0), Vector3(g - 1.6 + k * 1.6, 1.0, z + 3.12), "out", false)
	_box("", Vector3(g - 3.2, 0, z + 2.9), Vector3(g + 3.2, 1.0, z + 3.2), "")
	for e: Array in [[-48, 24, 13], [-20, 20, 17], [10, 26, 14], [42, 22, 12]]:
		var x: float = e[0]
		var w: float = e[1] / 2.0
		var h: float = e[2]
		_out.box("wall2", Vector3(w * 2, h, 14), Vector3(x, h / 2, z - 13))
		_out.box("roof2", Vector3(w * 2 + 1.2, 0.5, 15), Vector3(x, h, z - 13))
		for l in int(h / 4.4):
			for k in int(w / 1.6):
				if _rng.randf() < 0.55:
					_out.box("lit" if _rng.randf() < 0.8 else "litc", Vector3(1.0, 1.7, 0.1), Vector3(x - w + 1.6 + k * 3.2, 2.4 + l * 4.4, z - 5.96))
	for x: float in [-34.0, 26.0]:  # towers with domes
		_out.cyl("wall2", 3.0, 22, Vector3(x, 11, z - 14), "y", 12)
		for k in 5:
			_out.cyl("roof2", 3.4 * cos(k * 0.3), 1.0, Vector3(x, 22.5 + k, z - 14), "y", 12, 3.4 * cos((k + 1) * 0.3))
		_out.box("red", Vector3.ONE * 0.5, Vector3(x, 28.0, z - 14))
	_sign_places.append([Vector3(g, 1.7, z + 3.3), 0.0, str(Config.value("d24_island", "palace_sign")), 0.5])
	hides.append(Vector3(-60, 0, -106))
	if D39Palace.on():
		D39Palace.closed(self, z, g)


var _sign_places: Array = []   # [place, yaw, words, size in metres]


## Huts, boats, nets and palms between the last road and the water.
func _edge_of_town() -> void:
	for e: Array in Config.value("d24_island", "huts"):   # [x, z, yaw in quarters]
		var p := Vector3(e[0], 0, e[1])
		var out := Vector3.BACK.rotated(Vector3.UP, e[2] * PI / 2).round()
		_at("wood" if int(e[0]) % 2 else "ting", p, out, 4.2, 5.2, 2.3)
		_out.box("tinr", out.abs() * 4.9 + out.cross(Vector3.UP).abs() * 6.0 + Vector3.UP * 0.06, p + Vector3.UP * 2.42)
		if kit:
			kit.hut(Rect2(p.x - out.abs().dot(Vector3(2.1, 0, 2.6)), p.z - out.abs().dot(Vector3(2.6, 0, 2.1)), out.abs().dot(Vector3(4.2, 0, 5.2)), out.abs().dot(Vector3(5.2, 0, 4.2))), 2.45, [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT].find(out))
		else:
			_at("door", p + out * 2.1, out, 0.1, 0.9, 1.8, "in", false)
			_at("lit", p + out * 2.1 + out.cross(Vector3.UP) * 1.4 + Vector3.UP * 1.0, out, 0.1, 0.6, 0.6, "out", false)
		_wall_lamp(p + out * 2.1 + Vector3.UP * 2.6, out, 2.0)
		drawn[0]["walls"].append([Rect2(p.x - 2.4, p.z - 2.4, 4.8, 4.8), true])
	for e: Array in Config.value("d24_island", "boats"):  # [x, z, yaw]
		var p := Vector3(e[0], 0.35, e[1])
		if _in_store(p, 4.0):
			continue
		var b := Basis(Vector3.UP, e[2])
		_out.box("boxb" if int(e[1]) % 2 else "boxr", Vector3(1.5, 0.7, 5.2), p, b)
		_out.box("wood", Vector3(1.1, 0.7, 1.2), p + b * Vector3(0, 0.12, -2.9), b * Basis(Vector3.RIGHT, 0.5))
		_out.box("black", Vector3(1.2, 0.05, 4.6), p + Vector3.UP * 0.34, b)
		_box("", p - Vector3(0.75, 0.35, 2.6), p + Vector3(0.75, 0.35, 2.6), "", true, b)
	for i in 5:
		hides.append(_c3([Vector2(-148, -70), Vector2(-150, 20), Vector2(-148, 96), Vector2(147, -60), Vector2(148, 66)][i]))
	for i in 150:
		var a := i * 2.399
		var k := _rng.randf_range(0.8, 0.94)
		var d := Vector2(cos(a), sin(a))
		var s := k / share(d.x, d.y)
		var p := Vector3(d.x * s, 0, d.y * s)
		if absf(p.x) < 134 and absf(p.z) < 84 or D24Plan.PORT.grow(4).has_point(Vector2(p.x, p.z)) or p.z < -100 and absf(p.x) < 78 or p.z > 118 and absf(p.x) < 60 or _in_store(p, 3.0):
			continue
		_palms.append([p, _rng.randf_range(0.85, 1.2), a])
		_box("", p - Vector3(0.2, 0, 0.2), p + Vector3(0.2, 5, 0.2), "")


## Is this where one of the two stores outside the town stands? (no palm and no boat in there, not even an invisible trunk)
static func _in_store(p: Vector3, more: float) -> bool:
	var out: Array = []
	if D24Robotics.allowed():
		out.append([D24Robotics.MID, D24Robotics.HALF])
	if D27Cosmetics.allowed():
		out.append([D27Cosmetics.MID, D27Cosmetics.HALF])
	return out.any(func(e: Array) -> bool: return absf(p.x - e[0].x) < e[1].x + more and absf(p.z - e[0].z) < e[1].y + more)


func _plant_palms() -> void:
	var b := _new_boxes()
	for k in 5:
		b.cyl("bark", 0.2 - k * 0.02, 1.55, Vector3(0.05 * k * k, 0.75 + k * 1.5, 0), "y", 6)
	for k in 9:
		var t := Basis(Vector3.UP, TAU * k / 9.0) * Basis(Vector3.RIGHT, 0.25 + 0.3 * (k % 3))
		b.box("leaf" if k % 2 else "leaf2", Vector3(0.6, 0.04, 1.7), Vector3(0.8, 7.5, 0) + t * Vector3(0, 0, 0.9), t)
		var u := t * Basis(Vector3.RIGHT, 0.6)
		b.box("leaf", Vector3(0.45, 0.04, 1.5), Vector3(0.8, 7.5, 0) + t * Vector3(0, 0, 1.7) + u * Vector3(0, 0, 0.7), u)
	var m := MultiMeshInstance3D.new()
	m.name = "Palms"
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.mesh = b.mesh({"town": _town})
	m.multimesh.instance_count = _palms.size()
	for i in _palms.size():
		m.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _palms[i][2]).scaled(Vector3.ONE * _palms[i][1]), _palms[i][0]))
	m.layers = 1 | 4
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


# --- many lamps ------------------------------------------------------------------------------------------------------------------------------

var _squares := {}           # Vector2i (12 m) -> numbers of the lamps whose pool touches it
var _near_lamps: Array = []  # those round him, looked up anew every few metres
var _near_at := Vector3.INF
const SQUARE := 12.0


func _sort_lamps() -> void:
	for i in lamps.size():
		var l: Dictionary = lamps[i]
		var r: float = l["r"] + 0.3
		var a := Vector2i(((Vector2(l["at"].x, l["at"].z) - Vector2(r, r)) / SQUARE).floor())
		var b := Vector2i(((Vector2(l["at"].x, l["at"].z) + Vector2(r, r)) / SQUARE).floor())
		for x in range(a.x, b.x + 1):
			for z in range(a.y, b.y + 1):
				var k := Vector2i(x, z)
				if not _squares.has(k):
					_squares[k] = []
				_squares[k].append(i)


func light_at(p: Vector3) -> float:
	var k := 0.0
	for i: int in _squares.get(Vector2i((Vector2(p.x, p.z) / SQUARE).floor()), []):
		var l: Dictionary = lamps[i]
		if l["on"] and absf(l["level"] * H - p.y) < 1.6:
			var d := Vector2(p.x - l["at"].x, p.z - l["at"].z).length()
			if d < l["r"] + 0.2:
				k = maxf(k, 1.0 - smoothstep(l["r"] - 0.25, l["r"] + 0.15, d))
	return k


## The real lights go to the lamps nearest to him; the others are only painted (as D22Palace.step_lights, over few lamps).
func step_lights(p: Vector3, delta: float) -> void:
	if p.distance_to(_near_at) > 3.0:
		_near_at = p
		_near_lamps.clear()
		for i in lamps.size():
			var at: Vector3 = lamps[i]["at"]
			if absf(at.x - p.x) < 40.0 and absf(at.z - p.z) < 40.0:
				_near_lamps.append(i)
	var near: Array = []
	for i: int in _near_lamps:
		var l: Dictionary = lamps[i]
		if l["on"]:
			var d := (l["at"] as Vector3).distance_to(p) + (10.0 if absf(l["level"] * H - p.y) > 3.0 else 0.0)
			if d < 36.0:
				near.append([d, i])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	near.resize(mini(near.size(), _spots.size()))
	var want := {}
	for e: Array in near:
		want[e[1]] = true
	var stay := want.duplicate()
	for s: Array in _spots:
		if s[1] >= 0:
			want.erase(s[1])
	for s: Array in _spots:
		var light: SpotLight3D = s[0]
		if s[1] >= 0 and stay.has(s[1]):
			var full: float = _f("lamp") * (lamps[s[1]]["at"].y - lamps[s[1]]["level"] * H) / 3.5
			if light.light_energy != full:
				light.light_energy = move_toward(light.light_energy, full, delta * full * 2.5)
				_paint(s[1], 1.0 - light.light_energy / full)
			continue
		if s[1] >= 0:
			light.light_energy = move_toward(light.light_energy, 0.0, delta * _f("lamp") * 4.0)
			_paint(s[1], clampf(1.0 - light.light_energy / _f("lamp"), 0.0, 1.0))
			if light.light_energy > 0.0:
				continue
			s[1] = -1
			light.visible = false
		if not want.is_empty():
			var i: int = want.keys()[0]
			want.erase(i)
			s[1] = i
			var l: Dictionary = lamps[i]
			var high: float = l["at"].y - l["level"] * H
			light.visible = true
			light.position = l["at"]
			light.spot_angle = rad_to_deg(atan(l["r"] / high))
			light.spot_range = high * 1.7 + 1.0
			light.light_color = l["color"]
