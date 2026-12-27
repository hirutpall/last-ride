class_name D28World
extends Node3D
## Draft 28: the palace and the island breathe ([d28_world] in data/draft4.cfg; every part has its own switch). All of it is pictures
## that move in the graphics card, drawn in a few calls; nothing here is solid and nothing changes stealth.
##   light: moonlight through windows: its pattern on the floor and the haze to it (shaders/d28_light)   cloth: curtains, banners, flags
##   fans: air conditioners   screens: monitors on tables, neon boards   steam, litter   city: far shore and aircraft lights
##   flicker: a few lamps whose tube is worn out, with a buzz   mirror: one baked reflection picture for each big hall
## Built once, after the map: D22Palace.build, D24Island.build. (curbs, skirting boards, kick plates, glass: built with the map)

const MOON := Vector3(1.0, -1.05, 0.45)      # (D22Palace._moon)

static var now: D28World

var map: D22Palace
var worn: Array = []          # {i: lamp, seed, colour, k, sound}
var counts := {}
var _ring: Node3D
var _tick := 0
var _t := 0.0


static func on(key := "enabled") -> bool:
	return Config.has_value("d28_world", key) and bool(Config.value("d28_world", "enabled")) and bool(Config.value("d28_world", key))


static func v(key: String) -> Variant:
	return Config.value("d28_world", key)


static func build(to: D22Palace) -> void:
	if not on():
		return
	var w := D28World.new()
	w.name = "Living"
	w.map = to
	to.add_child(w)
	w._make.call_deferred()


func _make() -> void:
	now = self
	await get_tree().physics_frame      # (the walls must be there for the rays)
	await get_tree().physics_frame
	if on("light") and not map.town:
		_moonlight()
	if on("cloth"):
		_cloth()
	if on("fans"):
		_fans()
	if on("screens"):
		_screens()
	if on("steam"):
		_steam()
	if on("litter"):
		_litter()
	if on("city"):
		_city()
	if on("flicker"):
		_worn_lamps()
	if on("mirror") and not map.town:
		_mirrors()
	print("[D28World] %s (d28_world.gd; [d28_world])" % str(counts))


func _exit_tree() -> void:
	if now == self:
		now = null


func _low() -> bool:
	return D19Detail.low()


func _hit(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(map.to_global(a), map.to_global(b), D22Palace.LAYER)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _shader(named: String, values := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % named)
	for k: String in values:
		m.set_shader_parameter(k, values[k])
	return m


## The same thing many times: places = [[Transform3D, Color], ...]
func _many(named: String, mesh: Mesh, mat: Material, places: Array, seen: float) -> MultiMeshInstance3D:
	counts[named] = places.size()
	if places.is_empty():
		return null
	var m := MultiMeshInstance3D.new()
	m.name = named
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.use_colors = true
	m.multimesh.mesh = mesh
	m.multimesh.instance_count = places.size()
	for i in places.size():
		m.multimesh.set_instance_transform(i, places[i][0])
		m.multimesh.set_instance_color(i, places[i][1])
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if seen > 0.0:      # (small things: not drawn at all when the whole lot is far away; each is tiny otherwise)
		m.visibility_range_end = 0.0
	add_child(m)
	return m


# --- moonlight -------------------------------------------------------------------------------------------------------------------------

func _moonlight() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for w: Dictionary in map.windows:
		var out: Vector3 = w["out"]
		if -out.dot(Vector3(MOON.x, 0, MOON.z).normalized()) < 0.35:
			continue
		var at: Vector3 = w["at"]
		var s := Vector3.UP.cross(out)
		var from := func(u: float, h: float) -> Vector3: return at - out * 0.32 + s * u + Vector3.UP * h
		var to := func(u: float, h: float) -> Vector3:
			var p: Vector3 = from.call(u, h)
			return p + MOON * ((h - 0.036) / -MOON.y)
		var mid: Vector3 = to.call(0.0, 2.0)
		if _hit(from.call(0.0, 2.0), mid + Vector3.UP * 0.25) or not _hit(mid + Vector3.UP * 0.3, mid - Vector3.UP * 0.3):
			continue
		var far: Vector3 = to.call(0.0, 3.0)
		if _hit(mid + Vector3.UP * 0.2, far + Vector3.UP * 0.2) or not _hit(far + Vector3.UP * 0.3, far - Vector3.UP * 0.3):
			continue
		var kind: float = [0.0, 0.5, 1.0][n % 3]
		n += 1
		var quad := func(p: Array, uv: Array, down: Array, c: Color) -> void:
			var normal := (p[1] - p[0] as Vector3).cross(p[2] - p[0]).normalized()
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(c)
				st.set_normal(normal)
				st.set_uv(uv[k])
				st.set_uv2(Vector2(0, down[k]))
				st.add_vertex(p[k])
		quad.call([to.call(-0.7, 1.03), to.call(0.7, 1.03), to.call(0.7, 3.05), to.call(-0.7, 3.05)],
				[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], [1, 1, 1, 1], Color(kind, 0, 0, 1))
		if bool(v("haze_low")) or not _low():
			for h: float in [1.3, 1.9, 2.5, 3.0]:
				var y := (h - 1.03) / 2.02
				quad.call([from.call(-0.7, h), from.call(0.7, h), to.call(0.7, h), to.call(-0.7, h)],
						[Vector2(0, y), Vector2(1, y), Vector2(1, y), Vector2(0, y)], [0, 0, 1, 1], Color(kind, 1, 0, 1))
			for u: float in [-0.45, 0.0, 0.45]:
				quad.call([from.call(u, 1.05), from.call(u, 3.05), to.call(u, 3.05), to.call(u, 1.05)],
						[Vector2(u / 1.4 + 0.62, 0), Vector2(u / 1.4 + 0.62, 1), Vector2(u / 1.4 + 0.62, 1), Vector2(u / 1.4 + 0.62, 0)], [0, 0, 1, 1], Color(kind, 1, 0, 1))
	counts["moonlit windows"] = n
	if n == 0:
		return
	var m := MeshInstance3D.new()
	m.name = "Moonlight"
	m.mesh = st.commit()
	m.material_override = _shader("d28_light", {"tint": v("moon"), "power": v("pattern"), "haze": v("haze")})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


# --- cloth, fans, screens --------------------------------------------------------------------------------------------------------------------

static func _sheet(nx: int, ny: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in ny + 1:
		for x in nx + 1:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(float(x) / nx, float(y) / ny))
			st.add_vertex(Vector3(float(x) / nx - 0.5, -float(y) / ny, 0))
	for y in ny:
		for x in nx:
			var a := y * (nx + 1) + x
			for k: int in [a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]:
				st.add_index(k)
	return st.commit()


static func _facing(out: Vector3) -> Basis:      # +z looks along `out`
	return Basis(Vector3.UP, atan2(out.x, out.z))


## Beside the windows there is wall: is it free of ladders and pipes?
func _free_wall(p: Vector3, out: Vector3) -> bool:
	for l: Dictionary in map.ladders:
		for k: String in ["at", "a", "foot"]:
			if l.has(k) and l[k] is Vector3 and Vector2(l[k].x - p.x, l[k].z - p.z).length() < 1.7:
				return false
	return _hit(p + out * 0.4, p - out * 0.3) and not _hit(p + out * 0.1, p + out * 1.2)


func _cloth() -> void:
	var curtains: Array = []
	var banners: Array = []
	var colours: Array = v("banners")
	for n in map.windows.size():
		var w: Dictionary = map.windows[n]
		var out: Vector3 = w["out"]
		var at: Vector3 = w["at"]
		var s := Vector3.UP.cross(out)
		if n % 2 == 0:
			for q: float in [-1.0, 1.0]:      # at both sides: whoever climbs in goes between them
				curtains.append([Transform3D(_facing(-out) * Basis.from_scale(Vector3(0.5, 2.5, 1)), at - out * 0.36 + s * q * 0.72 + Vector3.UP * 3.16), v("curtain")])
		var b := at + s * 2.0
		if n % 5 == 2 and _free_wall(b + Vector3.UP * 2.0, out) and _free_wall(b + Vector3.UP * 3.4, out):
			banners.append([Transform3D(_facing(out) * Basis.from_scale(Vector3(0.95, 2.7, 1)), b + out * 0.14 + Vector3.UP * 3.75), colours[n % colours.size()]])
	_many("curtains", _sheet(10, 6), _shader("d28_cloth", {"clear": v("sheer"), "sway": 0.1, "folds": 0.03}), curtains, 60.0)
	_many("banners", _sheet(6, 10), _shader("d28_flag", {"sway": 0.22, "folds": 0.012, "marks": 1.0, "speed": 0.9}), banners, 0.0)
	if not map.town:
		return
	var flags: Array = []
	var lines: Array = []
	var k := 0
	for c in D24Plan.ROADS_X.size() - 1:
		for r in D24Plan.ROADS_Z.size() - 1:
			k += 1
			if k % 2 == 0:
				continue
			var z: float = (D24Plan.ROADS_Z[r] + D24Plan.ROADS_Z[r + 1]) / 2 + (k % 5) * 2.0 - 4.0
			var x: float = D24Plan.ROADS_X[c]
			var a := Vector3(x - D24Plan.HALF - D24Plan.SETBACK, 4.1, z)
			var b2 := Vector3(x + D24Plan.HALF + D24Plan.SETBACK, 4.1, z)
			if not _hit(a + Vector3.RIGHT * 0.4, a - Vector3.RIGHT * 0.6) or not _hit(b2 - Vector3.RIGHT * 0.4, b2 + Vector3.RIGHT * 0.6) or _hit(a + Vector3.RIGHT * 0.3, b2 - Vector3.RIGHT * 0.3):
				continue
			var before := a
			for i in range(1, 17):
				var u := i / 16.0
				var p := a.lerp(b2, u) - Vector3.UP * sin(PI * u) * 0.35
				var d := p - before
				lines.append([Transform3D(Basis.looking_at(d.normalized()) * Basis.from_scale(Vector3(0.015, 0.015, d.length())), (p + before) / 2), Color(0.05, 0.05, 0.05)])
				flags.append([Transform3D(Basis.from_scale(Vector3(0.3, 0.34, 1)), (p + before) / 2), colours[i % colours.size()]])
				before = p
	_many("flags", _sheet(3, 3), _shader("d28_flag", {"sway": 0.16, "folds": 0.01, "speed": 2.6}), flags, 60.0)
	var wire := StandardMaterial3D.new()
	wire.albedo_color = Color(0.04, 0.04, 0.04)
	_many("wires", BoxMesh.new(), wire, lines, 60.0)


## The four sides of the island's houses: [middle at the bottom, outward, half length].
func _house_sides() -> Array:
	var all: Array = []
	if map.town:
		for e: Array in map.drawn[0]["walls"]:
			var r: Rect2 = e[0]
			if minf(r.size.x, r.size.y) > 5.0:
				all.append_array(D24Island._sides(r))
	return all


func _fans() -> void:
	var places: Array = []
	var size := Basis.from_scale(Vector3(0.85, 0.6, 0.32))
	if map.town:
		var k := 0
		for e: Array in _house_sides():
			k += 1
			if k % 4 != 1 or places.size() >= 46:
				continue
			var p: Vector3 = e[0] + (e[1] as Vector3).cross(Vector3.UP) * (e[2] - 1.0) + Vector3.UP * 3.75
			if _hit(p + e[1] * 0.02, p + e[1] * 1.0) or not _hit(p + e[1] * 0.3, p - e[1] * 0.3):
				continue
			places.append([Transform3D(_facing(e[1]) * size, p + e[1] * 0.2), Color.WHITE])
	else:
		for n in map.windows.size():
			var w: Dictionary = map.windows[n]
			var p: Vector3 = w["at"] + Vector3.UP.cross(w["out"]) * 2.0 + Vector3.UP * 2.9
			if n % 5 == 4 and _free_wall(p, w["out"]):
				places.append([Transform3D(_facing(w["out"]) * size, p + w["out"] * 0.2), Color.WHITE])
	_many("fans", BoxMesh.new(), _shader("d28_fan"), places, 60.0)


func _screens() -> void:
	var places: Array = []
	for d: Dictionary in map.desks:      # (D22Palace._furnish: tables)
		places.append([Transform3D(Basis(Vector3.UP, d["turn"]) * Basis.from_scale(Vector3(0.5, 0.38, 0.1)), d["at"] + Vector3.UP * 0.24), Color(0.5, 0.95, 0.75, 0.1)])
		places.append([Transform3D(Basis(Vector3.UP, d["turn"]) * Basis.from_scale(Vector3(0.1, 0.06, 0.1)), d["at"] + Vector3.UP * 0.03), Color(0, 0, 0, 0.1)])
	if map is D24Island:
		var neon: Array = v("neon")
		for i in (map as D24Island).stands.size():
			var e: Array = (map as D24Island).stands[i]
			if i % 2 == 0:
				var p: Vector3 = e[0] + e[1] * 0.12 + Vector3.UP * 3.78
				if not _hit(p, p + e[1] * 1.0):
					places.append([Transform3D(_facing(e[1]) * Basis.from_scale(Vector3(3.0, 0.5, 0.1)), p), Color(neon[i % neon.size()], 0.5)])
	_many("screens", BoxMesh.new(), _shader("d28_screen", {"shine": v("shine")}), places, 60.0)


# --- steam, paper ---------------------------------------------------------------------------------------------------------------------------

func _steam() -> void:
	var cards: Array = []
	var grates: Array = []
	for p: Vector2 in v("steam_island" if map.town else "steam_palace"):
		var at := Vector3(p.x, 0.0, p.y)
		if _hit(at + Vector3.UP * 0.4, at + Vector3.UP * 3.0):
			continue
		grates.append([Transform3D(Basis.from_scale(Vector3(0.8, 0.02, 0.8)), at + Vector3.UP * 0.02), Color(0.04, 0.04, 0.045)])
		for k in 3:
			cards.append([Transform3D(Basis.from_scale(Vector3(1.3 + 0.35 * k, 2.4 + 0.5 * k, 1)), at + Vector3(0.12 * k - 0.12, 0.05, 0.1 * (k % 2))), Color.WHITE])
	var q := QuadMesh.new()
	q.center_offset = Vector3(0, 0.5, 0)
	q.flip_faces = false
	var st := SurfaceTool.new()      # (UV.y = 0 at the bottom)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_uv(e)
		st.add_vertex(Vector3(e.x - 0.5, e.y, 0))
	var m := _many("steam cards", st.commit(), _shader("d28_steam", {"power": v("steam_power")}), cards, 60.0)
	if m:
		m.extra_cull_margin = 3.0
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.05, 0.05, 0.055)
	iron.metallic = 0.6
	iron.roughness = 0.5
	_many("grates", BoxMesh.new(), iron, grates, 60.0)


func _litter() -> void:
	var places: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 28
	var most := int(v("papers"))
	for t in most * 6:
		if places.size() >= most:
			break
		var p := Vector3.ZERO
		if map.town:
			var c: float = D24Plan.ROADS_X[rng.randi_range(0, D24Plan.ROADS_X.size() - 1)]
			var z: float = D24Plan.ROADS_Z[rng.randi_range(0, D24Plan.ROADS_Z.size() - 1)]
			p = Vector3(c + rng.randf_range(-2.2, 2.2), 0, z + rng.randf_range(-14, 14)) if rng.randf() < 0.5 else Vector3(c + rng.randf_range(-14, 14), 0, z + rng.randf_range(-2.2, 2.2))
		else:
			p = Vector3(rng.randf_range(-76, 76), 0, rng.randf_range(-56, 56))
			if D22Palace._house_at(p) >= 0:
				continue
		var ok := not _hit(p + Vector3.UP * 0.2, p + Vector3.UP * 6.0)
		for a in 6:
			var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * a / 6.0)
			ok = ok and not _hit(p + Vector3.UP * 0.2, p + Vector3.UP * 0.2 + d * 1.2)
		if ok:
			places.append([Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.8, 1.3)), p + Vector3.UP * 0.01), [Color(0.5, 0.48, 0.42), Color(0.42, 0.36, 0.26), Color(0.36, 0.4, 0.44)][t % 3]])
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(0.17, 0.23)
	sheet.subdivide_width = 2
	var m := _many("papers", sheet, _shader("d28_litter"), places, 60.0)
	if m:
		m.extra_cull_margin = 1.5


# --- far away -----------------------------------------------------------------------------------------------------------------------------------

func _city() -> void:
	_ring = Node3D.new()
	_ring.name = "FarShore"
	add_child(_ring)
	var far := float(D22Walk._w("far_low" if _low() else "far")) * 0.93
	var high := far * float(v("city_high"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var p: Array = []
		for e: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 1.0]]:
			var a := TAU * float(e[0]) / 48.0
			p.append([Vector3(cos(a) * far, -2.0 + float(e[1]) * high, sin(a) * far), Vector2(float(e[0]) / 48.0, e[1])])
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(p[k][1])
			st.add_vertex(p[k][0])
	var m := MeshInstance3D.new()
	m.name = "City"
	m.mesh = st.commit()
	m.material_override = _shader("d28_city", {"dark": v("city_colour")})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.add_child(m)
	var places: Array = []
	for i in int(v("planes")):
		places.append([Transform3D(), Color(fmod(i * 0.381, 1.0), fmod(i * 0.617 + 0.2, 1.0), fmod(i * 0.27, 1.0))])
	var q := _many("aircraft", QuadMesh.new(), _shader("d28_planes", {"far": far * 0.8}), places, 0.0)
	if q:
		q.reparent(_ring, false)
		q.custom_aabb = AABB(Vector3(-far, -10, -far), Vector3(far * 2, 300, far * 2))


# --- lamps, mirrors ---------------------------------------------------------------------------------------------------------------------------------

func _worn_lamps() -> void:
	for i in map.lamps.size():
		var l: Dictionary = map.lamps[i]
		var cold: bool = (l["color"] as Color).g > 0.9
		if not cold or l["post"] or l.has("bulbs") or not map.town and int(l["house"]) < 0:
			continue
		if worn.any(func(e: Dictionary) -> bool: return (map.lamps[e["i"]]["at"] as Vector3).distance_to(l["at"]) < 24.0):
			continue
		var a := AudioStreamPlayer3D.new()
		a.stream = _buzz()
		a.position = l["at"]
		a.unit_size = 1.6
		a.max_distance = 11.0
		a.volume_db = float(v("buzz_db"))
		a.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		add_child(a)
		worn.append({"i": i, "seed": worn.size() * 7.3, "colour": l["color"], "k": 1.0, "sound": a})
		if worn.size() >= int(v("worn")):
			break
	counts["worn lamps"] = worn.size()


static func _buzz() -> AudioStreamWAV:
	var rate := 11025
	var data := PackedByteArray()
	data.resize(rate * 2)
	for i in rate:      # one second: 100 Hz and its overtones, a little crackle
		var t := float(i) / rate
		var x := 0.0
		for h: int in [1, 2, 3, 5, 9, 14]:
			x += sin(TAU * 100.0 * h * t) / (h * 0.7 + 1.0)
		x *= 0.2 * (0.8 + 0.2 * sin(TAU * 3.0 * t))
		if (i * 7919) % 997 == 0:
			x += 0.5
		data.encode_s16(i * 2, int(clampf(x, -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = rate
	return s


func _mirrors() -> void:
	var n := 0
	for i in D22Plan.HOUSES.size():
		if D22Plan.HOUSES[i][6] != "hall" or n >= int((v("mirrors") as Array)[0 if _low() else 1]):
			continue
		var r := D22Plan.rect(i)
		var high: float = D22Plan.HOUSES[i][5] * D22Plan.STORY
		var p := ReflectionProbe.new()
		p.name = "Mirror%d" % i
		p.update_mode = ReflectionProbe.UPDATE_ONCE
		p.size = Vector3(r.size.x, high, r.size.y)
		p.position = Vector3(r.get_center().x, high / 2, r.get_center().y)
		p.interior = true
		p.box_projection = true
		p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		p.max_distance = 40.0
		p.intensity = float(v("mirror_power"))
		add_child(p)
		n += 1
	counts["mirrors"] = n


func _process(delta: float) -> void:
	_t += delta
	if _ring:
		var cam := get_viewport().get_camera_3d()
		if cam:
			_ring.global_position = Vector3(cam.global_position.x, 0.0, cam.global_position.z)
	_tick += 1
	if _tick % 2 == 0:
		_flicker()


## Mostly it burns; now and then it stutters. Each at its own time.
func _flicker() -> void:
	for e: Dictionary in worn:
		var l: Dictionary = map.lamps[e["i"]]
		var t: float = _t + e["seed"]
		var fit := sin(t * 0.9) * 0.6 + sin(t * 2.13 + 1.0) * 0.4 > 0.35
		var k := 1.0
		if fit:
			k = 0.15 if fposmod(sin(floorf(t * 17.0) * 12.9898) * 43758.5, 1.0) < 0.45 else 0.95
		else:
			k = 0.94 + 0.06 * sin(t * 41.0)
		if absf(k - float(e["k"])) < 0.02:
			continue
		e["k"] = k
		var c: Color = e["colour"]
		l["color"] = Color(c.r * k, c.g * k, c.b * k, c.a)
		var lit: bool = l["on"]
		(e["sound"] as AudioStreamPlayer3D).volume_db = float(v("buzz_db")) + (3.0 if fit else 0.0)
		var near: bool = lit and get_viewport().get_camera_3d() != null and get_viewport().get_camera_3d().global_position.distance_to(map.to_global(l["at"])) < 40.0
		if (e["sound"] as AudioStreamPlayer3D).playing != (near and lit):
			(e["sound"] as AudioStreamPlayer3D).playing = near and lit
		if near:
			map._paint(e["i"], map._glow[e["i"]])
			for s: Array in map._spots:
				if s[1] == e["i"]:
					(s[0] as SpotLight3D).light_color = l["color"]
