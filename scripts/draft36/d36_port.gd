class_name D36Port
extends D24Island
## Draft 36, M2: the port, in grey blocks for now (places: D36Plan). A D24Island, so walking, parkour, guards, cover and lamps work
## here as there. Full detail and solids only where one can go; the city behind, the cranes far off, the sea and the ship are
## simple shapes (_far, _ship). Numbers: [d36_port].

var blank: Array = []   # [place, out]: ground floor walls without a window (D36Walls.house, D37Port)
var barriers: Array = []  # [place, size]
var stack: Array = []   # [place, along z, paint] of every container
var triangles := 0      # of the whole port


static func on() -> bool:
	return Config.has_value("d36_port", "enabled") and bool(Config.value("d36_port", "enabled"))


static func p_(key: String) -> float:
	return float(Config.value("d36_port", key))


func ground_kind(p: Vector3) -> String:
	return "road" if p.y < 0.4 and p.z > D36Plan.STREET.x and p.z < D36Plan.STREET.y else "concrete"


func middle() -> Vector3:
	return D36Plan.APRON


func landing_near(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -8, 8), 0, clampf(p.z, -76, 110))


func out_there(x: float, z: float) -> float:
	return 1.2 if z < D36Plan.QUAY else 0.5


func _paints() -> Dictionary:
	var p := super()
	var B := D24Boxes
	p.merge({"g1": Color(0.3, 0.31, 0.33, B.PLAIN), "g2": Color(0.4, 0.41, 0.43, B.PLAIN), "g3": Color(0.5, 0.51, 0.53, B.PLAIN), "ground": Color(0.3, 0.3, 0.31, B.ROOF), "street": Color(0.17, 0.17, 0.18, B.ROOF), "line": Color(0.55, 0.5, 0.3, B.PLAIN),
		"hangar": Color(0.27, 0.35, 0.42, B.TIN), "hull": Color(0.62, 0.65, 0.7, B.PLAIN), "keel": Color(0.1, 0.13, 0.2, B.PLAIN), "far": Color(0.13, 0.14, 0.17, B.PLAIN), "gold": Color(1.0, 0.75, 0.2, B.GLOW), "dim": Color(0.35, 0.27, 0.15, B.GLOW),
		"w1": Color(0.4, 0.41, 0.43, B.PLAIN), "w2": Color(0.4, 0.41, 0.43, B.PLAIN), "w3": Color(0.4, 0.41, 0.43, B.PLAIN)}, true)      # (walls: D36Look)
	if D36Look.on():
		p.merge(D36Look.paints(), true)
	return p


func air() -> Environment:
	var e := super()
	e.fog_density = p_("fog")
	e.ambient_light_energy = p_("dark")
	D39Grade.look(e, "port")
	return e


func build() -> void:
	var t0 := Time.get_ticks_msec()
	town = true
	routes = D36Routes.new()
	_rng.seed = 36
	_materials()
	_town = ShaderMaterial.new()
	D27Place.dress(_town, "d24_town")
	if D36Look.on():
		D36Look.paint(_town)
	_loose = StaticBody3D.new()
	_loose.name = "Loose"
	_loose.collision_layer = LAYER
	_loose.collision_mask = 0
	add_child(_loose)
	routes.open(0, Rect2(-SIDE_, D36Plan.QUAY, SIDE_ * 2, D36Plan.STREET.y - D36Plan.QUAY))
	for part: Array in [["ground", _earth], ["start", _highrises], ["yard", _outer_yard], ["gate", _gate_wall], ["houses", _houses], ["boxes", _containers], ["hangar", _hangar], ["kit", _kit], ["quay", _quay], ["ship", _ship], ["far", _far]]:
		_start()
		(part[1] as Callable).call()
		_end(part[0])
		await get_tree().process_frame
	_flood_lights()
	_sea()
	_lamp_pictures()
	(_pools.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("strength", n_("pools"))
	_sort_lamps()
	_loose_pictures()
	_moon()
	if D36Look.on():
		var look := D36Look.new()
		look.name = "Look"
		add_child(look)
		look.begin(self)
	_signs()
	await routes.finish()
	routes.join()
	for m: Node in find_children("*", "MeshInstance3D", false, false):
		triangles += (m as MeshInstance3D).mesh.get_faces().size() / 3
	print("[D36Port] ready after %d ms: %d triangles, %d solid boxes, %d lamps, %d ladders, %d doors (d36_port.gd, d36_plan.gd; [d36_port])" % [Time.get_ticks_msec() - t0, triangles, boxes, lamps.size(), ladders.size(), D36Plan.doors().size()])


func _kit() -> void:
	if D37Port.on():
		D37Port.dress(self)


const SIDE_ := D36Plan.SIDE


## A block from its rect, `from` .. `to` high.
func _block_(mat: String, r: Rect2, from: float, to: float, hard := true, show := "out") -> void:
	_box(mat, Vector3(r.position.x, from, r.position.y), Vector3(r.end.x, to, r.end.y), show, hard)


## In pieces of its own, so that every one has its own nearest lamps (the renderer allows only a few for each mesh).
func _earth() -> void:
	_box("", Vector3(-SIDE_ - 6, -1, D36Plan.QUAY), Vector3(SIDE_ + 6, 0, 200), "")
	var c := 34.0
	for ix in 8:
		for iz in 9:
			var x := -136.0 + ix * c
			var z := D36Plan.QUAY + iz * c
			var b := _new_boxes()
			b.box("ground", Vector3(c, 0.4, c), Vector3(x + c / 2, -0.2, z + c / 2))
			var m := MeshInstance3D.new()
			m.mesh = b.mesh({"town": _town})
			m.name = "earth_%d_%d" % [ix, iz]
			m.layers = 1 | 4
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
	_box("street", Vector3(-SIDE_, 0.0, D36Plan.STREET.x), Vector3(SIDE_, 0.02, D36Plan.STREET.y), "out", false)
	for q: float in [-1.0, 1.0]:
		_box("g1", Vector3(q * SIDE_ - 0.4, 0, D36Plan.QUAY), Vector3(q * SIDE_ + 0.4, 5, D36Plan.STREET.y), "out")
	_box("", Vector3(-SIDE_, 0, D36Plan.STREET.y), Vector3(SIDE_, 6, D36Plan.STREET.y + 0.4), "")      # (behind the street the city is shut)


## A house: walls, rows of windows, a low wall round its roof, a ladder at its back.
func _house_(mat: String, r: Rect2, high: float, climb: bool, rail := 0.9) -> void:
	_block_(mat, r, 0, high)
	for e: Array in _sides(r.grow(-0.15)):
		_at(mat, (e[0] as Vector3) + Vector3.UP * high, e[1], 0.3, e[2] * 2, rail)
	if D36Walls.on():
		var taken: Array = (D36Plan.doors() + D36Plan.BACK_DOORS + D36Watch.yard_doors()).map(func(d: Array) -> Vector3: return d[0])
		taken.append(Vector3(r.get_center().x, 0, r.end.y))      # (the ladder)
		D36Walls.house(self, mat, r, high, taken, high > 20.0)
	for e: Array in _sides(r) if not D36Walls.on() else []:
		var out: Vector3 = e[1]
		var side := out.cross(Vector3.UP)
		var n := int(e[2] * 2 / 5.0)
		for l in range(1 if high < 20.0 else 0, int(high / H)):
			for k in n:
				if _rng.randf() < 0.55:
					_at("dim" if _rng.randf() < p_("windows") else "pane", (e[0] as Vector3) + side * ((k + 0.5) * e[2] * 2 / n - e[2]) + Vector3.UP * (l * H + 1.4), out, 0.08, 2.2, 1.5, "out", false)
	if climb:
		var foot := Vector3(r.position.x + r.size.x * 0.5, 0, r.end.y)
		_ladder(foot, Vector3.BACK, 0.0, high + rail, "ladder", false)
		_at("slab", foot + Vector3(0, high, -0.9), Vector3.FORWARD, 1.2, 1.2, rail)      # (a step down behind the low wall)
	var i := roundi(high / H)
	if i <= 2:
		routes.open(i, r.grow(-0.6))


func _highrises() -> void:
	for r: Rect2 in D36Plan.HIGHRISES:
		_house_("g2", r, D36Plan.TOP, false, 0.0)
		_low_walls(r)
		_block_("g3", Rect2(r.get_center() + Vector2(-3, 3), Vector2(6, 5)), D36Plan.TOP, D36Plan.TOP + 3.0)      # the house of the stairs
	for x: float in [-12.0, 18.0]:      # planks from roof to roof
		_box("wood", Vector3(x - 0.6, D36Plan.TOP - 0.1, 149), Vector3(x + 6.6, D36Plan.TOP + 0.04, 151), "out")
	_wire_down()


## A wire over the street to the first roof of the yard: he hangs on and slides (D24Moves "wire").
func _wire_down() -> void:
	var a := D36Plan.WIRE_FROM + Vector3(0, 0.45, -0.9)
	var b := D36Plan.WIRE_TO
	var d := ((b - a) * Vector3(1, 0, 1)).normalized()
	_box("wood", a - Vector3(0.7, 0.45, 0.6), a + Vector3(0.7, 0.0, 0.7), "out")      # (a step at the low wall)
	var top := a - d * 1.6 + Vector3.UP * 4.4
	var low := b + d * 1.5 + Vector3.UP * 1.9
	_box("iron", top - Vector3(0.09, 4.85, 0.09), top + Vector3(0.09, 0.1, 0.09), "out")
	_box("iron", low - Vector3(0.09, 1.9, 0.09), low + Vector3(0.09, 0.1, 0.09), "out")
	_out.box("iron", Vector3(0.045, 0.045, top.distance_to(low)), (top + low) / 2, Basis.looking_at((low - top).normalized()))
	spots.append({"kind": "wire", "a": a, "b": b, "d": d, "top": top, "low": low})


## Round the roof of a high-rise: low in front, so that one sees the port, open at the planks.
func _low_walls(r: Rect2) -> void:
	var y := D36Plan.TOP
	_box("g3", Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y + 0.45, r.position.y + 0.3), "out")
	_box("g3", Vector3(r.position.x, y, r.end.y - 0.3), Vector3(r.end.x, y + 1.0, r.end.y), "out")
	for x: float in [r.position.x, r.end.x - 0.3]:
		for z: Vector2 in [Vector2(r.position.y, 149), Vector2(151, r.end.y)]:
			_box("g3", Vector3(x, y, z.x), Vector3(x + 0.3, y + 1.0, z.y), "out")


func _outer_yard() -> void:
	var z := D36Plan.FRONT
	for e: Array in [[-SIDE_, -7.0], [7.0, SIDE_]]:
		_box("g1", Vector3(e[0], 0, z - 0.25), Vector3(e[1], 3.4, z + 0.25), "out")
	for q: float in [-1.0, 1.0]:
		_block_("g3", Rect2(q * 9.5 - 1.5, z - 4.5, 3, 3), 0, 2.8)
	for i in D36Plan.YARD.size():
		_house_(["w2", "w1", "g2", "w3", "g2", "w2"][i], D36Plan.YARD[i][0], D36Plan.YARD[i][1], true)
	for t: Vector2 in D36Plan.TOWERS:
		_tower(t)
	for e: Array in [[-70, 76], [-48, 70], [-10, 78], [12, 70], [56, 74], [66, 104], [-20, 106], [30, 108]]:
		_cover(e, Vector2(3.2, 1.6))
	for e: Array in [[-44, 78, 0], [18, 76, 1], [64, 78, 0], [-90, 78, 1]]:
		_container(Vector3(e[0], 0, e[1]), bool(e[2]), 1)


func _cover(e: Array, s: Vector2) -> void:
	_block_("g3", Rect2(Vector2(e[0], e[1]) - s / 2, s), 0, 1.15, true, "" if D37Port.on() else "out")
	barriers.append([Vector3(e[0], 0, e[1]), s])


func _tower(t: Vector2) -> void:
	var y := D36Plan.TOWER_HIGH
	for q: Vector2 in [Vector2(-1.7, -1.7), Vector2(1.7, -1.7), Vector2(-1.7, 1.7), Vector2(1.7, 1.7)]:
		_block_("iron", Rect2(t + q - Vector2(0.15, 0.15), Vector2(0.3, 0.3)), 0, y + 3.0)
	_block_("g3", Rect2(t - Vector2(2.2, 2.2), Vector2(4.4, 4.4)), y - 0.3, y)
	for e: Array in _sides(Rect2(t - Vector2(2.1, 2.1), Vector2(4.2, 4.2))):
		if (e[1] as Vector3).z < 0.5:      # (open at the ladder)
			_at("g2", (e[0] as Vector3) + Vector3.UP * y, e[1], 0.12, 4.2, 0.9)
	_block_("g1", Rect2(t - Vector2(2.5, 2.5), Vector2(5, 5)), y + 3.0, y + 3.2)
	_block_("red", Rect2(t - Vector2(0.2, 0.2), Vector2(0.4, 0.4)), y + 3.2, y + 3.6, false)
	_ladder(Vector3(t.x, 0, t.y + 2.2), Vector3.BACK, 0, y, "ladder", false)


func _gate_wall() -> void:
	var z := D36Plan.GATE_Z
	var g := D36Plan.GATE_HALF
	var d := D36Plan.DOOR_X
	for e: Array in [[-SIDE_, -g], [g, d.x], [d.y, SIDE_]]:
		_box("g1", Vector3(e[0], 0, z - 0.6), Vector3(e[1], 9, z + 0.6), "out")
	_box("g1", Vector3(d.x, 2.4, z - 0.6), Vector3(d.y, 9, z + 0.6), "out")
	for q: float in [-1.0, 1.0]:
		_block_("g3", Rect2(q * (g + 2.4) - 2.4, z - 2.4, 4.8, 4.8), 0, 14)
		_box("hangar", Vector3(minf(q * g, 0), 0, z - 0.3), Vector3(maxf(q * g, 0), D36Plan.GATE_HIGH, z + 0.3), "out")      # its two wings
		for k in 4:
			_box("iron", Vector3(minf(q * g, 0), 1.2 + k * 2.4, z + 0.3), Vector3(maxf(q * g, 0), 1.5 + k * 2.4, z + 0.42), "out", false)
	_box("g3", Vector3(-g, D36Plan.GATE_HIGH, z - 0.6), Vector3(g, D36Plan.GATE_HIGH + 1.6, z + 0.6), "out")
	for side: float in [-1.0, 1.0]:      # boxes to climb over the wall, on both sides of it
		for k in 3:
			_block_("boxb", Rect2(-34.0 - k * 3.2, z + side * 2.1 - 1.4, 3.2, 2.8), 0, 2.4 * (k + 1))


func _houses() -> void:
	for i in D36Plan.HOUSES.size():
		_house_(["w2", "w1", "g2", "w3"][i], D36Plan.HOUSES[i][0], D36Plan.HOUSES[i][1], true)
	for e: Array in D36Plan.doors() + D36Plan.BACK_DOORS + D36Watch.yard_doors():
		if D36Walls.on():
			D36Walls.door(self, e[0], e[1])
		else:
			_at("dim", (e[0] as Vector3), e[1], 0.1, 1.5, 2.3, "out", false)
		if not D37Port.on():      # (there it is a roof of tin)
			_at("g3", (e[0] as Vector3) + Vector3.UP * 2.6, e[1], 1.6, 2.4, 0.15, "out", false)


func _container(at: Vector3, along_z: bool, high: int) -> void:
	var s := Vector3(2.5, 2.5, 12) if along_z else Vector3(12, 2.5, 2.5)
	for l in high:
		var a := at + Vector3(-s.x / 2, l * 2.5, -s.z / 2)
		var paint: String = ["boxr", "boxb", "boxg", "boxy", "g3"][_rng.randi() % 5]
		_box(paint, a, a + s - Vector3.UP * 0.05, "" if D37Port.on() else "out")
		stack.append([at + Vector3.UP * l * 2.5, along_z, _all_paints[paint]])


## Two fields of containers with lanes between them, and some on the open place.
func _containers() -> void:
	for q: float in [-1.0, 1.0]:
		for row in 7:
			for k in 4:
				if (row * 3 + k * 5) % 7 == 0:
					continue      # (a gap: a way through)
				_container(Vector3(q * (57 + k * 15.0), 0, 6 + row * 7.4), false, 1 + (row + k * 2) % 3)
	for e: Array in [[-32, -20, 1, 1], [-34, -56, 1, 2], [32, -8, 0, 1], [30, -62, 0, 1], [-18, -4, 0, 1], [-96, -56, 0, 2], [-74, -58, 0, 1], [104, -30, 1, 2]]:
		_container(Vector3(e[0], 0, e[1]), bool(e[2]), e[3])
	for e: Array in [[-6, 30], [6, 18], [-5, 4], [7, 42], [-26, -40], [27, -36], [-24, -66], [22, -20]]:
		_cover(e, Vector2(3.0, 1.4))


## One can go in: a wide door to the open place, a small one at the back; the table with the keys.
func _hangar() -> void:
	var r := D36Plan.HANGAR
	var h := D36Plan.HANGAR_HIGH
	var c := r.get_center()
	_sheds.append(r)
	_box("hangar", Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, h, r.position.y + 0.4), "out")
	_box("hangar", Vector3(r.position.x, 0, r.end.y - 0.4), Vector3(r.end.x, h, r.end.y), "out")
	for e: Array in [[r.position.x, 12.0, 8.0], [r.end.x - 0.4, 1.6, 2.6]]:      # [x, width, height of the door]
		_box("hangar", Vector3(e[0], 0, r.position.y), Vector3(e[0] + 0.4, h, c.y - e[1] / 2), "out")
		_box("hangar", Vector3(e[0], 0, c.y + e[1] / 2), Vector3(e[0] + 0.4, h, r.end.y), "out")
		_box("hangar", Vector3(e[0], e[2], c.y - e[1] / 2), Vector3(e[0] + 0.4, h, c.y + e[1] / 2), "out")
	_block_("g1", r.grow(0.6), h, h + 0.5)
	if D36Walls.on():
		D36Walls.hangar(self, r, h)
	for k in 4:
		var x := r.position.x + 6 + k * 10.6
		_box("iron", Vector3(x - 0.2, h - 1.0, r.position.y), Vector3(x + 0.2, h - 0.5, r.end.y), "out", false)
		for z: float in [r.position.y + 1.0, r.end.y - 1.0]:
			_block_("iron", Rect2(x - 0.25, z - 0.25, 0.5, 0.5), 0, h)
	for e: Array in [[52, -48, 3.0, 2.0, 2.4], [60, -20, 4.0, 2.4, 2.4], [66, -46, 2.0, 5.0, 1.2], [56, -40, 1.2, 3.0, 1.2], [70, -22, 2.4, 2.4, 3.6]]:
		_block_("g3", Rect2(e[0] - e[2] / 2, e[1] - e[3] / 2, e[2], e[3]), 0, e[4])
	var t := D36Plan.TABLE
	_block_("wood", Rect2(t.x - 0.5, t.z - 0.9, 1.0, 1.8), 0, 0.85)
	_box("gold", t + Vector3(-0.12, 0.85, -0.12), t + Vector3(0.12, 0.92, 0.12), "out", false)
	for x: float in [54.0, 66.0]:
		_lamp(Vector3(x, 7.5, c.y), 5.0, 0)
	_lamp(Vector3(t.x, 4.6, t.z), 2.4, 0)


func _quay() -> void:
	var z := D36Plan.QUAY
	_box("g1", Vector3(-SIDE_ - 16, -4, z - 0.5), Vector3(SIDE_ + 16, 0.35, z), "out", false)
	for e: Array in [[-SIDE_, -2.0], [2.0, SIDE_]]:      # nobody falls into the sea; open at the gangway
		_box("", Vector3(e[0], 0, z), Vector3(e[1], 5, z + 0.3), "")
	for k in 24:
		_out.cyl("iron", 0.25, 0.7, Vector3(-SIDE_ + 5 + k * 10.0, 0.35, z + 1.0), "y", 7)
	for x: float in D36Plan.CRANES:
		for q: Vector2 in [Vector2(-7, -80), Vector2(7, -80), Vector2(-7, -65), Vector2(7, -65)]:
			_block_("boxy", Rect2(x + q.x - 0.6, q.y - 0.6, 1.2, 1.2), 0, 30)
		_crane(x, -72.5)
	# The gangway up to the locked door.
	var up := D36Plan.ENTRANCE.y
	for k in 12:
		_box("g3", Vector3(-1.6, 0, z + 0.6 - k * 0.42), Vector3(1.6, up * (k + 1) / 12.0, z + 1.02 - k * 0.42), "out")
	_box("g3", Vector3(-1.6, up - 0.25, D36Plan.ENTRANCE.z - 0.8), Vector3(1.6, up, z - 4.0), "out")
	for q: float in [-1.7, 1.7]:
		_box("iron", Vector3(q - 0.05, 0, D36Plan.ENTRANCE.z - 0.8), Vector3(q + 0.05, up + 1.05, z + 1.0), "out")


## What is above the legs of a crane: only a picture.
func _crane(x: float, z: float, k := 1.0, mat := "boxy") -> void:
	_out.box(mat, Vector3(16, 2, 2) * k, Vector3(x, 30 * k, z + 7.5 * k))
	_out.box(mat, Vector3(16, 2, 2) * k, Vector3(x, 30 * k, z - 7.5 * k))
	for q: float in [-4.0, 4.0]:
		_out.box(mat, Vector3(1.0, 1.6, 74) * k, Vector3(x + q * k, 32 * k, z - 14 * k))
	_out.box(mat, Vector3(5, 4, 6) * k, Vector3(x, 34 * k, z + 12 * k))
	_out.box(mat, Vector3(1.2, 14, 1.2) * k, Vector3(x, 39 * k, z - 7.5 * k))
	_out.box("red", Vector3.ONE * 0.8 * k, Vector3(x, 46.5 * k, z - 7.5 * k))


## Only its outside: the hull, decks with windows, a funnel, the locked door.
func _ship() -> void:
	var r := D36Plan.SHIP
	var c := r.get_center()
	_box("keel", Vector3(r.position.x, -3, r.position.y), Vector3(r.end.x, 2.6, r.end.y), "out")
	_box("hull", Vector3(r.position.x, 2.6, r.position.y), Vector3(r.end.x, 13, r.end.y), "out")
	_out.box("keel", Vector3(21, 5.6, 21), Vector3(r.end.x, -0.2, c.y), Basis(Vector3.UP, PI / 4))
	_out.box("hull", Vector3(21, 10.4, 21), Vector3(r.end.x, 7.8, c.y), Basis(Vector3.UP, PI / 4))
	for k in 6:
		var s := Rect2(r.position.x + 8 + k * 4.0, r.position.y + 2 + k * 0.8, r.size.x - 34 - k * 11.0, r.size.y - 4 - k * 1.6)
		_block_("hull", s, 13 + k * 3.0, 15.6 + k * 3.0, false)
		_block_("g1", s.grow(0.7), 15.6 + k * 3.0, 16.0 + k * 3.0, false)
		_block_("lit" if k % 2 else "dim", Rect2(s.position.x + 3, s.end.y - 0.1, s.size.x - 6, 0.25), 13.9 + k * 3.0, 14.8 + k * 3.0, false)
	for k in 3:
		_block_("dim", Rect2(r.position.x + 10, r.end.y - 0.1, r.size.x - 20, 0.2), 5.6 + k * 2.6, 6.2 + k * 2.6, false)
	_out.cyl("boxr", 4.5, 12, Vector3(-46, 36, c.y), "y", 14, 3.6)
	_out.cyl("iron", 0.5, 16, Vector3(60, 38, c.y), "y", 7)
	var e := D36Plan.ENTRANCE
	_box("iron", e + Vector3(-1.5, 0, -0.95), e + Vector3(1.5, 2.9, -0.7), "out", false)
	_box("door", e + Vector3(-1.1, 0, -0.85), e + Vector3(1.1, 2.5, -0.6), "out", false)
	_box("gold", e + Vector3(0.7, 1.1, -0.6), e + Vector3(0.9, 1.35, -0.5), "out", false)      # the lock
	_box("lit", e + Vector3(-1.5, 3.1, -0.9), e + Vector3(1.5, 3.4, -0.5), "out", false)


## The city behind him, more port to both sides: shapes of a few triangles, never solid.
func _far() -> void:
	_box("far", Vector3(-460, -1, D36Plan.QUAY), Vector3(-136, -0.05, 520), "out", false)
	_box("far", Vector3(136, -1, D36Plan.QUAY), Vector3(460, -0.05, 520), "out", false)
	_box("far", Vector3(-136, -1, 220), Vector3(136, -0.05, 520), "out", false)
	for k in int(p_("far_houses")):
		var side := k % 3
		var s := Vector3(_rng.randf_range(16, 32), _rng.randf_range(24, 86), _rng.randf_range(16, 30))
		var at := Vector3(_rng.randf_range(-300, 300), 0, _rng.randf_range(195, 400)) if side == 0 else Vector3((1.0 if side == 1 else -1.0) * _rng.randf_range(150, 380), 0, _rng.randf_range(80, 380))
		if side > 0:
			s.y *= 0.6
		_out.box("far", s, at + Vector3.UP * s.y / 2)
		var toward := Vector3.FORWARD if side == 0 else Vector3(-signf(at.x), 0, 0)
		var wide := s.x if side == 0 else s.z
		var deep := s.z if side == 0 else s.x
		for l in int(s.y / 9.0):
			if _rng.randf() < 0.7:
				_out.box("dim", toward.abs() * 0.3 + toward.cross(Vector3.UP).abs() * wide * _rng.randf_range(0.2, 0.7) + Vector3.UP * 1.2, at + toward * deep / 2 + Vector3.UP * (5 + l * 9.0))
	for x: float in [-360.0, -290.0, -220.0, -160.0, 165.0, 235.0, 310.0]:
		for q: Vector2 in [Vector2(-7, -80), Vector2(7, -80), Vector2(-7, -65), Vector2(7, -65)]:
			_out.box("far", Vector3(1.4, 30, 1.4), Vector3(x + q.x, 15, q.y))
		_crane(x, -72.5, 1.0, "far")
	for k in 60:
		var s := signf(k % 2 - 0.5)
		_out.box(["boxr", "boxb", "boxg", "g1"][k % 4], Vector3(13, 2.5 * (1 + k % 4), 10), Vector3(s * (150 + (k / 2 % 10) * 21.0), 1.25 * (1 + k % 4), -40 + (k / 20) * 34.0))


func _flood_lights() -> void:
	_start()
	for e: Array in [[-60, 110], [-14, 104], [38, 106], [72, 110], [-100, 80], [-52, 84], [0, 84], [40, 78], [98, 82], [-24, 66], [24, 66]]:
		_lamp_post(Vector3(e[0], 0, e[1]), 6.5, 6.0, true)
	for e: Array in [[-9, 48], [9, 34], [-9, 20], [9, 6], [-50, 28], [50, 28], [-80, -2], [80, -4], [-46, 2], [46, 0]]:
		_lamp_post(Vector3(e[0], 0, e[1]), 6.5, 6.0)
	for e: Array in [[-24, -16], [24, -12], [-26, -60], [25, -57], [-8, -74], [8, -74], [-60, -56], [36, -44], [-110, -62], [96, -62]]:
		_lamp_post(Vector3(e[0], 0, e[1]), 7.5, 7.0)
	_end("lamps")


func _sea() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/d24_sea.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(3000, 1500)
	var a := plane.get_mesh_arrays()
	(a[Mesh.ARRAY_TEX_UV] as PackedVector2Array).fill(Vector2.ZERO)      # (UV.x = the white water of a beach)
	var flat_ := ArrayMesh.new()
	flat_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var m := MeshInstance3D.new()
	m.name = "Sea"
	m.mesh = flat_
	m.material_override = mat
	m.position = Vector3(0, -2.2, D36Plan.QUAY - 750.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Only while it is a port of grey blocks: what is what ([d36_port] signs).
func _signs() -> void:
	if not bool(Config.value("d36_port", "signs")):
		return
	for e: Array in [["HUGE GATE", Vector3(0, 14, D36Plan.GATE_Z)], ["HANGAR", Vector3(D36Plan.HANGAR.position.x, 16, -34)], ["CRUISE SHIP", Vector3(20, 34, -92)], ["LOCKED ENTRANCE", D36Plan.ENTRANCE + Vector3(0, 4.6, 0)], ["THE GOLDEN KEYS", D36Plan.TABLE + Vector3.UP * 2.0], ["SMALL DOOR", Vector3(15.9, 3.4, 61.2)]] + D36Plan.TOWERS.map(func(t: Vector2) -> Array: return ["WATCHTOWER", Vector3(t.x, 20, t.y)]):
		var l := Label3D.new()
		l.text = e[0]
		l.position = e[1]
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.fixed_size = true
		l.pixel_size = 0.0007
		l.font_size = 40
		l.outline_size = 10
		l.modulate = Color(1.0, 0.86, 0.5)
		l.visibility_range_end = 40.0 if e[0] in ["THE GOLDEN KEYS", "SMALL DOOR"] else 0.0
		l.add_to_group("d36_signs")
		add_child(l)
