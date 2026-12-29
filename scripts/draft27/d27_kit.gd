class_name D27Kit
extends RefCounted
## Draft 27: houses built from a kit of pieces 3 m wide which share ONE picture, the trim
## sheet (blender_real/trim_kit.py). Equal pieces are drawn together (MultiMesh), so ten
## windows cost one draw call. Beyond kit_far metres all the houses of a side turn into one
## plain merged mesh (the old look), the far shell. The parked bikes are done the same way.
## [d27_real] street = true: the whole ride and the backs behind the fight yard ([d27_street]),
## with painted shop signs (street_signs) and far houses that wear the same picture;
## false: only near the stops in kit_stops; kit = false: the street from before.
##   if D27Kit.near(d0, d1): kit.house(road, rng, d0, d1, storeys, colour, f0, f1)
##   kit.bike(d, place)
##   kit.flush(road)      # once, after all houses and bikes

const WIDE := 3.0  # a piece
const SIGNS := ["s_blue", "s_red", "s_yellow", "s_green"]
const STONE := Color(0.6, 0.59, 0.56)
const FLAT := {"s_blue": Color(0.34, 0.4, 0.5), "s_red": Color(0.52, 0.32, 0.28), "s_yellow": Color(0.63, 0.55, 0.36), "s_green": Color(0.36, 0.5, 0.4),
		"shop": Color(0.13, 0.12, 0.11), "closed": Color(0.43, 0.46, 0.48), "door": Color(0.24, 0.38, 0.33), "window": Color(0.2, 0.2, 0.2)}
const PAINTS := ["bike_red", "bike_black", "bike_blue"]

var street: D40Street      # the buildings upgrade (null = as before)
var _groups := {}  # side of a stop -> {"set": {piece: [[Transform3D, Color]]}, "goods": [], "shell": [points, normals, colours], "box": AABB}


static func near(d0: float, d1: float) -> bool:
	return _stop(d0, d1) >= 0


static func whole() -> bool:
	return D27Real.on("street") and ResourceLoader.exists(D27Real.PICS + "street_signs.res")


static func _pair(key: String) -> float:
	return float((Config.value("d27_street", key) as Array)[0 if D19Detail.low() else 1])


## How wet the houses are, 0..1 (D27Road.rain).
static func rain(t: float) -> void:
	if whole():
		for skin: String in ["trim", "trim_wall"]:
			D27Real.look(skin).albedo_color = Color.WHITE.lerp(Color.WHITE * float(Config.value("d27_street", "wet")), t)
			D27Real.look(skin).normal_scale = 1.0 - 0.3 * t


static func _stop(d0: float, d1: float) -> int:
	if not D27Real.on("kit") or Config.value("env_frontage", "enabled") != true:
		return -1
	if whole():
		return 0
	var stops: Array = Config.value("road", "shop_positions")
	for i: int in D27Real.v("kit_stops"):
		if d1 > float(stops[i]) - float(D27Real.v("kit_around")) and d0 < float(stops[i]) + float(D27Real.v("kit_around")):
			return i
	return -1


func _group(d0: float, d1: float) -> Dictionary:
	var i := _stop(d0, d1)
	var key := floori((d0 + d1) / 2.0 / float(Config.value("d27_street", "piece"))) if whole() else i * 2 + int((d0 + d1) / 2.0 > float((Config.value("road", "shop_positions") as Array)[i]))
	if not _groups.has(key):
		_groups[key] = {"set": {}, "goods": [], "shell": [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()], "bikes": {}, "names": [PackedVector3Array(), PackedVector2Array()]}
	return _groups[key]


func bike(d: float, place: Transform3D) -> void:
	var b: Dictionary = _group(d, d).bikes
	var paint: String = PAINTS[absi(hash(snappedf(d, 0.01))) % PAINTS.size()]
	if not b.has(paint):
		b[paint] = []
	b[paint].append([place * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO), Color.WHITE])


## The same measures as RoadBuilder._fr_building, which still runs for its random numbers
## only (so the rest of the street stays as it was).
## own_look (D40Yard, a shop with a board of its own): {"paint": Color, "kinds": [piece per bay], "balcony": bay}.
func house(road: Node, rng: RandomNumberGenerator, d0: float, d1: float, storeys: int, c: int, f0: float, f1: float, own_look := {}) -> void:
	var g := _group(d0, d1)
	var kept: Dictionary = road._rs
	road._rs = {}
	road._fr_building(rng, d0, d1, storeys, c, f0, f1)
	road._rs = kept

	var own := RandomNumberGenerator.new()
	own.seed = hash(snappedf(d0, 0.01))
	var gf := float(Config.value("env_shops", "ground_floor_height"))
	var fh := float(Config.value("env_shops", "floor_height"))
	var top := gf + (storeys - 1) * fh
	var more := _more()
	var fu := f0 - (D40Street.jut(d0) if more and own_look.is_empty() else 0.0)      # the front of the upper floors
	var tint: Color = own_look.paint if own_look else road._rs_color("fr_wall_%d" % c)
	if whole():
		tint = _painted(tint, own)
	var bays := maxi(1, roundi((d1 - d0) / WIDE))
	var bw := (d1 - d0) / bays
	var wide := bw / WIDE
	var add := func(piece: String, turn: float, d: float, s: float, y: float, along: float, up := 1.0, deep := 1.0) -> void:
		for part: String in [piece + "_wall", piece + "_fit"]:
			if not ResourceLoader.exists(D27Real.PARTS + "kit_" + part + ".res"):
				continue
			if not g.set.has(part):
				g.set[part] = []
			g.set[part].append([Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(deep, up, along)), Track.point(d, s, y)), tint])
	var all := whole()
	# The far shell: the same house as a few flat coloured faces.
	var wall := tint if all else Color(tint * float(D27Real.v("shell_shade")), 1.0)
	var flat := func(col: Color, a: float, b: float, y0: float, y1: float, out := 0.0) -> void:
		var s := (fu if y0 >= gf - 0.3 else f0) - out
		_face(g.shell, col, Track.point(a, s, y0), Track.point(b, s, y0), Track.point(b, s, y1), Track.point(a, s, y1), Vector3.RIGHT)
	for n in storeys if all else 1:  # (floor by floor, so the stains of the picture fit)
		var a := 0.0 if n == 0 else gf + (n - 1) * fh
		var b := top + 0.8 if n == storeys - 1 or not all else gf + n * fh
		for i in bays if all else 1:
			flat.call(wall, d0 + i * bw if all else d0, d0 + (i + 1) * bw if all else d1, a, b)
		var fs := f0 if n == 0 else fu
		_face(g.shell, wall, Track.point(d1, fs, a), Track.point(d1, f1, a), Track.point(d1, f1, b), Track.point(d1, fs, b), Vector3.FORWARD)
		_face(g.shell, wall, Track.point(d0, f1, a), Track.point(d0, fs, a), Track.point(d0, fs, b), Track.point(d0, f1, b), Vector3.BACK)
		_face(g.shell, wall, Track.point(d1, f1, a), Track.point(d0, f1, a), Track.point(d0, f1, b), Track.point(d1, f1, b), Vector3.LEFT)
	_face(g.shell, STONE, Track.point(d0, fu, top), Track.point(d1, fu, top), Track.point(d1, f1, top), Track.point(d0, f1, top), Vector3.UP)
	for n in storeys:
		flat.call(STONE, d0, d1, gf - 0.28 + n * fh, gf - 0.12 + n * fh, 0.1)
	var shops := own.randf() < 0.75
	var sign_: String = SIGNS[own.randi() % SIGNS.size()]
	var balcony := own.randi() % bays if own.randf() < 0.7 else -1
	if own_look:
		shops = true
		balcony = own_look.balcony
	var words := RandomNumberGenerator.new()
	words.seed = hash(d0 + 7.0)
	var word := words.randi() % 14
	for i in bays:
		var d := d0 + i * bw
		var kind := "house" if not shops else "closed" if own.randf() < (0.35 if all else 0.25) else "shop"
		if own_look:
			kind = own_look.kinds[i % own_look.kinds.size()]
		add.call(kind, 0.0, d, f0, 0.0, wide, gf / 4.5)
		if shops:
			if own_look:
				word = 0      # (a shop that sells packets)
			elif all:
				word = (word + words.randi_range(1, 13)) % 14
				while kind == "shop" and word in (Config.value("d27_street", "signs_shut") as Array):
					word = (word + 1) % 14
				_name(g.names, word, d + 0.2 * wide, d + 2.8 * wide, f0 - 0.185, 3.38 * gf / 4.5, 4.12 * gf / 4.5)
			else:
				add.call(sign_, 0.0, d, f0, 0.0, wide, gf / 4.5)
				flat.call(FLAT[sign_], d + 0.2 * wide, d + 2.8 * wide, 3.38, 4.12, 0.18)
			flat.call(FLAT[kind], d + 0.3 * wide, d + 2.7 * wide, 0.18, 3.0, 0.03)
		else:
			flat.call(FLAT.door, d + 0.45 * wide, d + 1.45 * wide, 0.1, 2.35, 0.03)
			flat.call(FLAT.window, d + 1.75 * wide, d + 2.75 * wide, 1.0, 2.3, 0.03)
		if kind == "shop":
			var tin: Array = [Track.point(d + 0.1 * wide, f0 - 1.25, 2.72), Track.point(d + 2.9 * wide, f0 - 1.25, 2.72), Track.point(d + 2.9 * wide, f0, 3.3), Track.point(d + 0.1 * wide, f0, 3.3)]
			_face(g.shell, FLAT.closed, tin[0], tin[1], tin[2], tin[3], Vector3(0.42, 0.9, 0))
			_face(g.shell, FLAT.closed * 0.6, tin[1], tin[0], tin[3], tin[2], Vector3(-0.42, -0.9, 0))
			g.goods.append([Transform3D(Basis.from_scale(Vector3(1, 1, wide)), Track.point(d, f0)), not all or word in (Config.value("d27_street", "signs_packets") as Array)])
		for n in range(1, storeys):
			var y := gf + (n - 1) * fh
			add.call("balcony" if i == balcony else "window", 0.0, d, fu, y, wide, fh / 3.0)
			if i == balcony:
				flat.call(FLAT.door, d + 0.95 * wide, d + 2.05 * wide, y + 0.12, y + 2.3, 0.03)
				flat.call(STONE, d + 0.15 * wide, d + 2.85 * wide, y - 0.02, y + 0.12, 1.0)
			else:
				flat.call(FLAT.window, d + 0.85 * wide, d + 2.15 * wide, y + 0.95, y + 2.25, 0.03)
				flat.call(STONE, d + 0.72 * wide, d + 2.28 * wide, y + 2.33, y + 2.42, 0.5)
			if i != balcony and own.randf() < 0.2:
				add.call("ac", 0.0, d + 0.02, fu, y + 0.3, 1.0)
		add.call("roof", 0.0, d, fu, top, wide)
		add.call("roof", PI, d + bw, f1, top, wide)
	var steps := maxi(1, roundi((f1 - f0) / WIDE))
	var sw := (f1 - f0) / steps
	for n in storeys if more else 0:
		var y := 0.0 if n == 0 else gf + (n - 1) * fh
		more.side(g, tint, d1, 1.0, f0 if n == 0 else fu, f1, y, gf if n == 0 else fh, n > 0)
		more.side(g, tint, d0, -1.0, f0 if n == 0 else fu, f1, y, gf if n == 0 else fh, n > 0)
	for i in steps:
		for n in 0 if more else storeys:
			var y := 0.0 if n == 0 else gf + (n - 1) * fh
			var up := (gf if n == 0 else fh) / 3.0
			add.call("side", PI / 2.0, d1, f0 + i * sw, y, sw / WIDE, up)
			add.call("side", -PI / 2.0, d0, f0 + (i + 1) * sw, y, sw / WIDE, up)
		var ru := (f1 - fu) / steps
		add.call("roof", PI / 2.0, d1, fu + i * ru, top, ru / WIDE)
		add.call("roof", -PI / 2.0, d0, fu + (i + 1) * ru, top, ru / WIDE)
	for n in storeys:
		var y := 0.0 if n == 0 else gf + (n - 1) * fh
		if more:
			more.rear(g, tint, d0, d1, f1, y, gf if n == 0 else fh, n > 0)
			continue
		add.call("side", PI, d1, f1, y, (d1 - d0) / WIDE, (gf if n == 0 else fh) / 3.0)
	add.call("top", 0.0, d0, fu, top + 0.02, (d1 - d0) / WIDE, 1.0, (f1 - fu) / WIDE)
	var tank_at := own.randf_range(d0 + 1.2, d1 - 1.2) if own.randf() < 0.75 else d1
	if tank_at < d1:
		if more:
			tank_at = d0 + 1.3 if tank_at < (d0 + d1) / 2.0 else d1 - 1.3
		add.call("tank", 0.0, tank_at, f1 - 2.0, top, 1.0)
	if more:
		more.house(g, tint, d0, d1, f0, fu, f1, gf, top, tank_at)


## Every house a little lighter or darker than its colour ([d27_street] house_light).


func _painted(c: Color, own: RandomNumberGenerator) -> Color:
	var span: Array = Config.value("d27_street", "house_light")
	var k := own.randf_range(span[0], span[1])
	return Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0))


## One flat four-cornered face of the far shell.
func _face(shell: Array, col: Color, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	var q := [a, b, c, a, c, d] if (b - a).cross(c - a).dot(out) < 0.0 else [a, c, b, a, d, c]  # (Godot: clockwise = front)
	var uv := _spot(col, a, b, d)
	var order := [0, 1, 2, 0, 2, 3] if q[1] == b else [0, 2, 1, 0, 3, 2]
	for k in 6:
		var p: Vector3 = q[k]
		shell[0].append(p)
		shell[1].append(out.normalized())
		shell[2].append(Color.WHITE if uv[1] else Color(col, 1.0))
		shell[3].append((uv[0] as Array)[order[k]])


## Where a face of the far shell lies on the trim sheet (blender_real/trim_kit.py `R`, 4 x 4 m):
## [four corners, true = the picture has its own colour].
func _spot(col: Color, a: Vector3, b: Vector3, d: Vector3) -> Array:
	var r := [0.05, 2.61, 0.05 + minf(a.distance_to(b) * 0.46, 3.9), 3.99]
	var own := true
	if col == FLAT.shop:
		r = [3.06, 0.01, 3.99, 0.99]
	elif col == FLAT.closed or col == FLAT.closed * 0.6:
		r = [0.01, 0.05, 1.39, 1.59]
	elif col == FLAT.door:
		r = [1.46, 0.01, 2.04, 1.59]
	elif col == FLAT.window:
		r = [2.11, 0.01, 2.99, 0.99]
	elif col == STONE:
		r = [0.05, 2.32, 0.05 + minf(a.distance_to(b) * 0.3, 3.9), 2.54]
	else:
		own = false
	var f := func(x: float, y: float) -> Vector2: return Vector2(x / 4.0, 1.0 - y / 4.0)
	return [[f.call(r[0], r[1]), f.call(r[2], r[1]), f.call(r[2], r[3]), f.call(r[0], r[3])], own]


## A painted shop sign (picture street_signs, 2 x 7).
func _name(names: Array, word: int, d0: float, d1: float, side: float, y0: float, y1: float) -> void:
	var u := (word % 2) * 0.5
	var t := (word / 2) / 7.0
	var c := [[Track.point(d0, side, y0), Vector2(u + 0.002, t + 0.1415)], [Track.point(d1, side, y0), Vector2(u + 0.498, t + 0.1415)],
			[Track.point(d1, side, y1), Vector2(u + 0.498, t + 0.0015)], [Track.point(d0, side, y1), Vector2(u + 0.002, t + 0.0015)]]
	var turn: bool = ((c[1][0] - c[0][0]) as Vector3).cross(c[2][0] - c[0][0]).dot(Track.point(0.0, -1.0)) > 0.0
	for k: int in ([0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]):
		names[0].append(c[k][0])
		names[1].append(c[k][1])


## The back of a house, seen from the fight yard (RoadBuilder._build_yard_backs): bare
## plaster, small shops' back doors, windows, a tank. f0 = the side towards the yard.
func back(road: Node, d0: float, d1: float, storeys: int, c: int, f0: float, f1: float) -> void:
	var g := _group(d0, d1)
	var own := RandomNumberGenerator.new()
	own.seed = hash(snappedf(d0, 0.01) + 0.5)
	var gf := float(Config.value("env_shops", "ground_floor_height"))
	var fh := float(Config.value("env_shops", "floor_height"))
	var top := gf + (storeys - 1) * fh
	var tint: Color = road._rs_color("fr_wall_%d" % c)
	tint = _painted(tint, own)
	var more := _more()
	var bays := maxi(1, roundi((d1 - d0) / WIDE))
	var bw := (d1 - d0) / bays
	var wide := bw / WIDE
	var put := func(piece: String, d: float, y: float, up := 1.0, turn := 0.0, s := f0, along := wide, deep := 1.0) -> void:
		for part: String in [piece + "_wall", piece + "_fit"]:
			if ResourceLoader.exists(D27Real.PARTS + "kit_" + part + ".res"):
				if not g.set.has(part):
					g.set[part] = []
				g.set[part].append([Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(deep, up, along)), Track.point(d, s, y)), tint])
	for n in storeys:
		var y := 0.0 if n == 0 else gf + (n - 1) * fh
		var y1 := top + 0.8 if n == storeys - 1 else gf + n * fh
		for i in bays:
			var d := d0 + i * bw
			var open := own.randf() < 0.62
			_face(g.shell, tint, Track.point(d, f0, y), Track.point(d + bw, f0, y), Track.point(d + bw, f0, y1), Track.point(d, f0, y1), Vector3.RIGHT)
			if n == 0:
				var door := own.randf() < 0.4
				put.call("house" if door else "side", d, y, gf / (4.5 if door else 3.0))
			else:
				put.call("window" if open else "side", d, y, fh / 3.0)
				if open:
					_face(g.shell, FLAT.window, Track.point(d + 0.85 * wide, f0 - 0.03, y + 0.95), Track.point(d + 2.15 * wide, f0 - 0.03, y + 0.95), Track.point(d + 2.15 * wide, f0 - 0.03, y + 2.25), Track.point(d + 0.85 * wide, f0 - 0.03, y + 2.25), Vector3.RIGHT)
				if own.randf() < 0.14:
					put.call("ac", d + 0.02, y + 0.3, 1.0, 0.0, f0, 1.0)
			if n == storeys - 1:
				put.call("roof", d, top)
	var steps := maxi(1, roundi((f1 - f0) / WIDE))
	var sw := (f1 - f0) / steps
	for n in storeys:
		var y := 0.0 if n == 0 else gf + (n - 1) * fh
		var y1 := top + 0.8 if n == storeys - 1 else gf + n * fh
		_face(g.shell, tint, Track.point(d1, f0, y), Track.point(d1, f1, y), Track.point(d1, f1, y1), Track.point(d1, f0, y1), Vector3.FORWARD)
		_face(g.shell, tint, Track.point(d0, f1, y), Track.point(d0, f0, y), Track.point(d0, f0, y1), Track.point(d0, f1, y1), Vector3.BACK)
		if more:
			more.side(g, tint, d1, 1.0, f0, f1, y, gf if n == 0 else fh, n > 0)
			more.side(g, tint, d0, -1.0, f0, f1, y, gf if n == 0 else fh, n > 0)
		for i in 0 if more else steps:
			var up := (gf if n == 0 else fh) / 3.0
			put.call("side", d1, y, up, PI / 2.0, f0 + i * sw, sw / WIDE)
			put.call("side", d0, y, up, -PI / 2.0, f0 + (i + 1) * sw, sw / WIDE)
	for i in steps:
		put.call("roof", d1, top, 1.0, PI / 2.0, f0 + i * sw, sw / WIDE)
		put.call("roof", d0, top, 1.0, -PI / 2.0, f0 + (i + 1) * sw, sw / WIDE)
	_face(g.shell, STONE, Track.point(d0, f0, top), Track.point(d1, f0, top), Track.point(d1, f1, top), Track.point(d0, f1, top), Vector3.UP)
	put.call("top", d0, top + 0.02, 1.0, 0.0, f0, (d1 - d0) / WIDE, (f1 - f0) / WIDE)
	var tank_at := own.randf_range(d0 + 1.2, d1 - 1.2) if own.randf() < 0.75 else d1
	if tank_at < d1:
		if more:
			tank_at = d0 + 1.3 if tank_at < (d0 + d1) / 2.0 else d1 - 1.3
		put.call("tank", tank_at, top, 1.0, 0.0, f1 - 2.0 if more else f0 + 2.0, 1.0)
	if more:
		more.house(g, tint, d0, d1, f0, f0, f1, gf, top, tank_at)


## The buildings upgrade of the street (D40Street), null when it is off.
func _more() -> D40Street:
	if street == null and D40Street.on():
		street = D40Street.new()
		street.kit = self
	return street


func flush(road: Node3D) -> void:
	if street:
		street.finish()
	var side := 0 if D19Detail.low() else 1
	var far := _pair("house_far") if whole() else float((D27Real.v("kit_far") as Array)[side])
	for key: int in _groups:
		var g: Dictionary = _groups[key]
		var holder := Node3D.new()
		holder.name = "Kit%d" % key
		holder.add_to_group("d27_kit")
		road.add_child(holder)
		if not g.shell[0].is_empty():
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = g.shell[0]
			a[Mesh.ARRAY_NORMAL] = g.shell[1]
			a[Mesh.ARRAY_COLOR] = g.shell[2]
			a[Mesh.ARRAY_TEX_UV] = g.shell[3]
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.roughness = 0.9
			if whole():
				m.albedo_texture = D27Real.picture("trim_color")
			var shell := MeshInstance3D.new()
			shell.name = "FarShell"
			shell.mesh = mesh
			shell.material_override = m
			shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shell.visibility_range_begin = far
			shell.visibility_range_end = _pair("house_end") if whole() else 0.0
			holder.add_child(shell)
			var box := mesh.get_aabb()
			if g.has("bits"):
				var b := []
				b.resize(Mesh.ARRAY_MAX)
				b[Mesh.ARRAY_VERTEX] = g.bits[0]
				b[Mesh.ARRAY_NORMAL] = g.bits[1]
				b[Mesh.ARRAY_COLOR] = g.bits[2]
				b[Mesh.ARRAY_TEX_UV] = g.bits[3]
				var more_mesh := ArrayMesh.new()
				more_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
				var bits := MeshInstance3D.new()
				bits.name = "Bits"
				bits.mesh = more_mesh
				bits.material_override = m
				bits.custom_aabb = box
				bits.visibility_range_end = far
				holder.add_child(bits)
			for part: String in g.set:
				var mm := _many(load(D27Real.PARTS + "kit_" + part + ".res"), g.set[part], part.ends_with("_wall"))
				mm.name = part
				mm.material_override = D27Real.look("trim_wall" if part.ends_with("_wall") else "trim")
				mm.custom_aabb = box  # (all change to the shell at the same distance)
				mm.visibility_range_end = far
				holder.add_child(mm)
		if not g.names[0].is_empty():
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = g.names[0]
			a[Mesh.ARRAY_TEX_UV] = g.names[1]
			var out := PackedVector3Array()
			out.resize(g.names[0].size())
			out.fill(Track.point(0.0, -1.0))
			a[Mesh.ARRAY_NORMAL] = out
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			var m := StandardMaterial3D.new()
			m.albedo_texture = D27Real.picture("street_signs")
			m.roughness = 0.6
			var signs := MeshInstance3D.new()
			signs.name = "Signs"
			signs.mesh = mesh
			signs.material_override = m
			signs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			signs.visibility_range_end = _pair("house_end")
			holder.add_child(signs)
		for shop: Array in g.goods:  # only for somebody who walks up to the shop
			for p: Array in [["kit_shop_goods", "trim"], ["kit_shop_packs", "labels"]]:
				if p[1] == "labels" and not shop[1]:
					continue
				var mi := MeshInstance3D.new()
				mi.mesh = load(D27Real.PARTS + p[0] + ".res")
				mi.material_override = D27Real.look(p[1])
				mi.transform = shop[0]
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = float((D27Real.v("goods_far") as Array)[side])
				holder.add_child(mi)
		for paint: String in g.bikes:
			var mm := _many(load(D27Real.PARTS + "bike_red_low_bike.res"), g.bikes[paint], false)
			mm.name = paint
			mm.material_override = D27Real.look("parked_" + paint)
			mm.visibility_range_end = _pair("bike_far") if whole() else float(D19Detail.value("real_far"))
			if whole() and side == 0:
				mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(mm)
	_groups.clear()


func _many(mesh: Mesh, places: Array, tinted: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = tinted
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i][0])
		if tinted:
			mm.set_instance_color(i, places[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	return mi
