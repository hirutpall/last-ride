class_name D22Palace
extends Node3D
## Draft 22: builds the palace of D22Plan: walls with doors and windows, floors, stairs, roofs,
## corridors, courts, the outer wall, the island. Everything solid is a box on physics layer
## LAYER; `routes` knows where one can walk; `drawn` keeps what the mini map draws.
##   var p := D22Palace.new(); add_child(p); await p.build()

const LAYER := 1 << 19
const H := D22Plan.STORY
const FLAT := 0.3   # thickness of floors
const WALL := 0.3
const INNER := 0.2
const HALL_DEEP := 4.6    # gallery in a hall, and the depth of its stairs' place
const STAIR := [1.3, 8.3, 9.5, 1.9]  # foot, head, length of the stairs' place, width
const HALF_CORRIDOR := 1.7

var routes := D22Routes.new()
var ladders: Array = []  # {at, out, y0, y1, kind}
var lamps: Array = []    # {at, r, level, color, on, house}
var drawn := [{"floors": [], "walls": [], "stairs": []}, {"floors": [], "walls": [], "stairs": []}, {"floors": [], "walls": [], "stairs": []}]
var town := false        # D24Island: not the palace
var rim: DirectionalLight3D
var windows: Array = []     # {at (outside, on the floor's height), out}: 1.5 m wide, 1.0 to 3.1 m high
var covers := [{}, {}, {}]  # per level: square of 8 m -> [[Rect2, tall], ...]
var breaks: Array = []      # {kind, at, high, level, shape, hits, whole, n}: crates and pots
var boxes := 0
var desks: Array = []       # Draft 28: {at, turn}: tables a monitor stands on (D28World)
var lake: D22Lake

var _mats := {}
var _in: D18Shapes
var _out: D18Shapes
var _body: StaticBody3D
var _spots: Array = []   # [SpotLight3D, lamp]
var _pools: MultiMeshInstance3D
var _cones: MultiMeshInstance3D
var _glow: PackedFloat32Array
var _loose: StaticBody3D    # crates and pots
var _many_of := {}          # "crate", "pot" -> MultiMeshInstance3D
var fort: D22Fort
var _rng := RandomNumberGenerator.new()
var carved := false          # the buildings upgrade (D39Palace)
var _openings: Array = []    # doors and windows of the house that is being built
var _gaps := {}
var _chimneys: Array = []


static func _f(key: String) -> float:
	return float(Config.value("d22_palace", key))


## May he run as fast as in the parkour scene here? On a roof, on the outer wall, or on the ground between the houses.
func outside(p: Vector3) -> bool:
	for i in D22Plan.HOUSES.size():
		if D22Plan.rect(i).has_point(Vector2(p.x, p.z)):
			return p.y > D22Plan.top(i) - 0.5
	return true


## Draft 34 (D34Steps): what one walks on at `p` (wooden things say so themselves).
func ground_kind(p: Vector3) -> String:
	if p.y > 0.4 or D22Plan.AREA.has_point(Vector2(p.x, p.z)):
		return "concrete"
	return "grass" if Vector2(p.x / 138.0, p.z / 116.0).length() < 0.92 else "gravel"


## Where he comes in: no guard stands near it (D22Watch._add).
func start() -> Vector3:
	return D22Plan.START


func build() -> void:
	D22Routes.ORIGIN = Vector2i(-166, -126)
	D22Routes.SIZE = Vector2i(333, 253)
	_rng.seed = 22
	_materials()
	carved = D39Palace.on()
	if carved:
		D39Palace.materials(self)
	_loose = StaticBody3D.new()
	_loose.name = "Loose"
	_loose.collision_layer = LAYER
	_loose.collision_mask = 0
	add_child(_loose)
	_start()
	_ground()
	_outer_wall()
	if carved:
		D39Palace.outer(self)
	_courts()
	for c: Array in D22Plan.CORRIDORS:
		_corridor(c)
	_end("courts")
	D22Tower.build(self)
	for i in D22Plan.HOUSES.size():
		await get_tree().process_frame
		_house(i)
	await get_tree().process_frame
	_island()
	_lamp_pictures()
	if not town and D39Shine.on():
		add_child(D39Shine.new())
	_loose_pictures()
	_moon()
	D28World.build(self)
	routes.finish()
	for k: Array in routes.join():
		push_warning("[D22Palace] a way leads nowhere: %s" % str(k))
	print("[D22Palace] %d houses, %d solid boxes, %d lamps, %d ladders, %d ways up (d22_palace.gd, d22_plan.gd)" % [D22Plan.HOUSES.size(), boxes, lamps.size(), ladders.size(), routes.links.size()])


# --- tools --------------------------------------------------------------------------------------------------

func _stone(d: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	D27Place.dress(m, "d22_palace")   # Draft 27
	for k: String in d:
		m.set_shader_parameter(k, d[k])
	return m


func _materials() -> void:
	var p := func(c: Color, r: float, me := 0.0) -> StandardMaterial3D: return D18Shapes.material(c, r, me)
	_mats = {
		"pave": _stone({"tile_a": Color(0.34, 0.31, 0.26), "tile_b": Color(0.16, 0.14, 0.12), "tile_size": 1.3}), "path": _stone({"tile_a": Color(0.42, 0.35, 0.25), "tile_b": Color(0.2, 0.1, 0.07), "tile_size": 0.8}),
		"roof": _stone({"tile_a": Color(0.4, 0.17, 0.1), "tile_b": Color(0.2, 0.08, 0.05), "tile_size": 0.45}), "wallout": _stone({"papered": 0.0, "plaster": Color(0.42, 0.38, 0.3), "dado": 0.6}),
		"trim": p.call(Color(0.4, 0.33, 0.23), 0.7), "wood": p.call(Color(0.17, 0.075, 0.04), 0.5), "crate": p.call(Color(0.42, 0.31, 0.18), 0.85), "crate2": p.call(Color(0.27, 0.18, 0.1), 0.85), "iron": p.call(Color(0.04, 0.04, 0.045), 0.5), "stone": p.call(Color(0.4, 0.37, 0.31), 0.7),
		"tile": p.call(Color(0.36, 0.13, 0.07), 0.7), "leaf": p.call(Color(0.05, 0.13, 0.05), 0.9), "bark": p.call(Color(0.14, 0.09, 0.06), 0.95), "sand": p.call(Color(0.5, 0.42, 0.28), 0.95), "grass": p.call(Color(0.1, 0.14, 0.06), 0.95), "rust": p.call(Color(0.2, 0.09, 0.05), 0.8), "jeep": p.call(Color(0.13, 0.16, 0.1), 0.6),
		"concrete": p.call(Color(0.3, 0.3, 0.31), 0.9), "slab": p.call(Color(0.24, 0.235, 0.23), 0.95), "trim2": p.call(Color(0.2, 0.2, 0.21), 0.9), "pane": p.call(Color(0.03, 0.045, 0.06), 0.2, 0.3), "lit": D18Shapes.material(Color(1.0, 0.72, 0.4), 0.5, 0.0, 0.9), "red": D18Shapes.material(Color(1.0, 0.1, 0.06), 0.5, 0.0, 5.0),
		"lamp": D18Shapes.material(Color(1.0, 0.8, 0.48), 0.5, 0.0, 3.0), "cold": D18Shapes.material(Color(0.7, 1.0, 0.9), 0.5, 0.0, 2.6),
	}
	if D28World.on("cloth"):
		var leaf := ShaderMaterial.new()
		leaf.shader = load("res://shaders/d28_leaf.gdshader")
		_mats["leaf"] = leaf
	var pane := StandardMaterial3D.new()      # Draft 28: tinted glass: one sees who moves behind it
	pane.albedo_color = Config.value("d28_world", "glass_colour") if D28World.on("glass") else Color(0.1, 0.12, 0.12)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.roughness = 0.08
	pane.metallic_specular = 0.6
	pane.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats["glass"] = pane
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.02, 0.06, 0.08)
	water.roughness = 0.08
	water.metallic = 0.2
	_mats["water"] = water


func _start() -> void:
	_in = D22Boxes.new()
	_out = D22Boxes.new()
	_body = StaticBody3D.new()
	_body.collision_layer = LAYER
	_body.collision_mask = 0


## Layers: 1 everything; 4 what the moon may light where there are no shadows (LOW).
func _end(named: String, y := -1) -> void:
	for e: Array in [[_in, "in", 1], [_out, "out", 1 | 4]]:
		var m := MeshInstance3D.new()
		m.mesh = (e[0] as D18Shapes).mesh(_mats)
		if m.mesh.get_surface_count() == 0:
			m.free()
			continue
		m.name = "%s_%s%s" % [named, e[1], str(y) if y >= 0 else ""]
		m.layers = e[2]
		if e[1] == "in":
			m.visibility_range_end = _f("inside_seen")
		add_child(m)
	_in = D22Boxes.new()
	_out = D22Boxes.new()
	if _body.get_parent() == null:
		_body.name = named + "_body"
		add_child(_body)


## A box from corner to corner. `show`: "in", "out", "" (only solid). Solid ones shut the way.
func _box(mat: String, a: Vector3, b: Vector3, show := "in", hard := true, basis := Basis()) -> void:
	var size := (b - a).abs()
	var mid := (a + b) / 2
	if show != "":
		(_in if show == "in" else _out).box(mat, size, mid, basis)
	if not hard:
		return
	boxes += 1
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	c.transform = Transform3D(basis, mid)
	if mat.begins_with("wood") or mat.begins_with("crate"):
		c.set_meta("wood", true)      # Draft 34 (D34Steps)
	_body.add_child(c)
	if basis != Basis():
		return
	var low := minf(a.y, b.y)
	var high := maxf(a.y, b.y)
	var r := Rect2(minf(a.x, b.x), minf(a.z, b.z), size.x, size.z)
	_known(r, low, high)


## The ways and the cover learn about a solid thing.
func _known(r: Rect2, low: float, high: float) -> void:
	for l in 3:
		if low < l * H + 1.5 and high > l * H + 0.35:
			routes.shut(l, r)
		if low < l * H + 0.3 and high > l * H + 0.7:
			var e := [r, high > l * H + 1.5]
			for x in range(floori(r.position.x / 8.0), floori(r.end.x / 8.0) + 1):
				for z in range(floori(r.position.y / 8.0), floori(r.end.y / 8.0) + 1):
					var k := Vector2i(x, z)
					if not covers[l].has(k):
						covers[l][k] = []
					covers[l][k].append(e)


## A wall along x or z. `at` = its middle line, from `a` to `b`, `y` .. `y + h`.
## holes: [middle, width, sill, top]; a door has sill 0.
func _wall(along: String, at: float, a: float, b: float, y: float, h: float, holes: Array, mat: String, thick: float, show := "in", outer := "", out_way := 1.0) -> void:
	holes = holes.duplicate()
	holes.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var parts: Array = []  # [from, to, low, high]
	var from := a
	for o: Array in holes:
		var l: float = maxf(o[0] - o[1] / 2, a)
		var r: float = minf(o[0] + o[1] / 2, b)
		if l > from + 0.01:
			parts.append([from, l, 0.0, h])
		if o[2] > 0.01:
			parts.append([l, r, 0.0, o[2]])
		if o[3] < h - 0.01:
			parts.append([l, r, o[3], h])
		from = maxf(from, r)
	if from < b - 0.01:
		parts.append([from, b, 0.0, h])
	var t := thick / 2
	for p: Array in parts:
		var lo := Vector3(p[0], y + p[2], at - t) if along == "x" else Vector3(at - t, y + p[2], p[0])
		var hi := Vector3(p[1], y + p[3], at + t) if along == "x" else Vector3(at + t, y + p[3], p[1])
		if outer == "":
			_box(mat, lo, hi, show)
		else:  # two skins: the house's colour outside, paper inside
			_box("", lo, hi, "")
			var side := Vector3(0, 0, out_way) if along == "x" else Vector3(out_way, 0, 0)
			var plus := side.x + side.z > 0.0
			var cut := side.abs() * t
			_box(outer, lo + (cut if plus else Vector3.ZERO), hi - (Vector3.ZERO if plus else cut), "out", false)
			_box(mat, lo + (Vector3.ZERO if plus else cut), hi - (cut if plus else Vector3.ZERO), "in", false)
		if h > 2.5 and p[2] < 0.01 and show == "in" and D28World.on("trims"):      # Draft 28: a skirting board on the inner sides
			var thin := Vector3(0, 0, 0.022) if along == "x" else Vector3(0.022, 0, 0)
			var a_ := lo - thin
			var b_ := Vector3(hi.x, lo.y + 0.13, hi.z) + thin
			if outer != "":      # (not outside)
				var o_ := (Vector3(0, 0, out_way) if along == "x" else Vector3(out_way, 0, 0))
				if o_.x + o_.z > 0.0:
					b_ -= o_ * (t + 0.03)
				else:
					a_ -= o_ * (t + 0.03)
			_box("wood", a_, b_, "in", false)
	if h > 2.0 or show == "out" and h > 0.5:
		var lvl := D22Routes.level_of(y + 0.3)
		for p: Array in parts:
			if p[2] < 0.01:
				drawn[lvl]["walls"].append([Rect2(p[0], at - 0.15, p[1] - p[0], 0.3) if along == "x" else Rect2(at - 0.15, p[0], 0.3, p[1] - p[0]), p[3] > 2.0])


## A frame round a hole.
func _frame(along: String, at: float, hole: Array, y: float, thick: float, show: String) -> void:
	var w: float = hole[1] / 2
	var t := thick / 2 + 0.03
	for q: float in [-1.0, 1.0]:
		var u: float = hole[0] + q * (w - 0.02)
		_box("trim", _p(along, u - 0.07, at - t, y + hole[2]), _p(along, u + 0.07, at + t, y + hole[3]), show, false)
	_box("trim", _p(along, hole[0] - w - 0.12, at - t, y + hole[3] - 0.06), _p(along, hole[0] + w + 0.12, at + t, y + hole[3] + 0.12), show, false)
	if hole[2] > 0.0:
		_box("trim", _p(along, hole[0] - w - 0.12, at - t - 0.05, y + hole[2] - 0.07), _p(along, hole[0] + w + 0.12, at + t + 0.05, y + hole[2] + 0.01), show, false)


static func _p(along: String, u: float, v: float, y: float) -> Vector3:
	return Vector3(u, y, v) if along == "x" else Vector3(v, y, u)


## A floor whose top is at y, with holes left out.
func _slab(mat: String, r: Rect2, holes: Array, y: float, level: int, show := "in") -> void:
	var xs := [r.position.x, r.end.x]
	var zs := [r.position.y, r.end.y]
	for h: Rect2 in holes:
		xs.append_array([h.position.x, h.end.x])
		zs.append_array([h.position.y, h.end.y])
	xs.sort()
	zs.sort()
	for j in zs.size() - 1:
		if zs[j + 1] - zs[j] < 0.01:
			continue
		var from := INF
		for i in xs.size():
			var solid := false
			if i < xs.size() - 1 and xs[i + 1] - xs[i] > 0.01:
				var c := Vector2((xs[i] + xs[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2)
				solid = not holes.any(func(h: Rect2) -> bool: return h.has_point(c))
			elif i < xs.size() - 1:
				continue
			if solid and from == INF:
				from = xs[i]
			elif not solid and from != INF:
				_box(mat, Vector3(from, y - FLAT, zs[j]), Vector3(xs[i], y, zs[j + 1]), show)
				from = INF
	routes.open(level, r)
	drawn[level]["floors"].append(r)
	for h: Rect2 in holes:
		routes.shut(level, h.grow(-0.1))
		drawn[level]["stairs"].append([h, "hole"])


static func _house_at(p: Vector3) -> int:
	for i in D22Plan.HOUSES.size():
		if D22Plan.rect(i).has_point(Vector2(p.x, p.z)):
			return i
	return -1


func _lamp(at: Vector3, r: float, level: int, cold := false, post := false) -> void:
	lamps.append({"at": at, "r": r, "level": level, "color": Color(0.72, 1.0, 0.9) if cold else Color(1.0, 0.76, 0.44), "on": true, "post": post, "house": _house_at(at)})
	var s := _out if post else _in
	if post:
		s.cyl("iron", 0.06, at.y - level * H, Vector3(at.x, (at.y + level * H) / 2, at.z), "y", 8)
		s.box("iron", Vector3(0.36, 0.05, 0.36), at + Vector3.UP * 0.32)
		s.box("cold" if cold else "lamp", Vector3(0.22, 0.26, 0.22), at + Vector3.UP * 0.15)
		_box("", Vector3(at.x - 0.1, level * H, at.z - 0.1), Vector3(at.x + 0.1, at.y, at.z + 0.1), "")
	else:
		var top := (level + 1) * H - FLAT
		s.cyl("iron", 0.012, maxf(top - at.y, 0.05), Vector3(at.x, (at.y + top) / 2, at.z), "y", 5)
		s.cyl("iron", 0.24, 0.15, at + Vector3.UP * 0.1, "y", 12, 0.05)
		s.ball("cold" if cold else "lamp", 0.07, at, 8)


## Crates; `n` side by side. Each can be broken ([d22_cover] wood_hits).
func _crates(at: Vector3, n: int, h: float, along: String, _show: String) -> void:
	for i in n:
		var c := at + (Vector3(i * 1.15, 0, 0) if along == "x" else Vector3(0, 0, i * 1.15))
		_break("crate", c, Vector3(1.08, h - 0.06 * (i % 2), 1.08))


func _break(kind: String, at: Vector3, s: Vector3) -> void:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = s
	c.shape = b
	c.position = at + Vector3.UP * s.y / 2
	if kind == "crate":
		c.set_meta("wood", true)
	_loose.add_child(c)
	boxes += 1
	breaks.append({"kind": kind, "at": at, "size": s, "level": D22Routes.level_of(at.y + 0.3), "shape": c, "hits": 0, "whole": true, "n": 0})
	_known(Rect2(at.x - s.x / 2, at.z - s.z / 2, s.x, s.z), at.y, at.y + s.y)


## All crates are one picture drawn many times, all pots another.
func _loose_pictures() -> void:
	for kind: String in ["crate", "pot"]:
		var s := D22Boxes.new()
		if kind == "crate":
			s.box("crate", Vector3(1, 1, 1), Vector3(0, 0.5, 0))
			for y: float in [0.05, 0.95]:
				s.box("crate2", Vector3(1.04, 0.1, 1.04), Vector3(0, y, 0))
			for q: float in [-0.46, 0.46]:
				for z: float in [-0.46, 0.46]:
					s.box("crate2", Vector3(0.12, 0.9, 0.12), Vector3(q, 0.5, z))
		else:
			s.cyl("tile", 0.36, 0.8, Vector3(0, 0.4, 0), "y", 12, 0.5)
			s.cyl("tile", 0.55, 0.12, Vector3(0, 0.86, 0), "y", 12)
			for i in 9:
				var b := Basis(Vector3.UP, i * 2.4) * Basis(Vector3.RIGHT, -0.5 - 0.09 * (i % 4))
				s.box("leaf", Vector3(0.13, 0.03, 1.0), Vector3(0, 0.95, 0) + b * Vector3(0, 0, 0.5), b)
		var mine := breaks.filter(func(b: Dictionary) -> bool: return b["kind"] == kind)
		var m := MultiMeshInstance3D.new()
		m.name = "Many_" + kind
		m.multimesh = MultiMesh.new()
		m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		m.multimesh.mesh = s.mesh(_mats)
		m.multimesh.instance_count = mine.size()
		for i in mine.size():
			mine[i]["n"] = i
			m.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(mine[i]["size"]) if kind == "crate" else Basis(Vector3.UP, i * 1.3), mine[i]["at"]))
		add_child(m)
		_many_of[kind] = m


## A bullet at `p` (step 5 calls this for every shot): wood holds 8, a pot 1, stone for ever.
## Gives back "" (stone), "hit" or "broken".
func shot_at(p: Vector3) -> String:
	for b: Dictionary in breaks:
		if not b["whole"]:
			continue
		var s: Vector3 = b["size"] / 2 + Vector3.ONE * 0.06
		var d: Vector3 = (p - (b["at"] + Vector3.UP * b["size"].y / 2)).abs()
		if d.x > s.x or d.y > s.y or d.z > s.z:
			continue
		b["hits"] += 1
		var wood: bool = b["kind"] == "crate"
		if b["hits"] < int(Config.value("d22_cover", "wood_hits" if wood else "pot_hits")):
			_splinters(p, wood, 6)
			AudioCues.play("stick_hit", 1.4)
			return "hit"
		b["whole"] = false
		(b["shape"] as CollisionShape3D).set_deferred("disabled", true)
		(_many_of[b["kind"]] as MultiMeshInstance3D).multimesh.set_instance_transform(b["n"], Transform3D(Basis().scaled(Vector3.ONE * 0.001), b["at"] - Vector3.UP * 3.0))
		_splinters(b["at"] + Vector3.UP * b["size"].y / 2, wood, int(_f("splinters")))
		AudioCues.play(str(Config.value("d22_cover", "wood_cue" if wood else "pot_cue")), 1.0)
		return "broken"
	return ""


func _splinters(p: Vector3, wood: bool, n: int) -> void:
	var e := CPUParticles3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.05, 0.4, 0.1) if wood else Vector3(0.14, 0.03, 0.16)
	m.material = _mats["crate" if wood else "tile"]
	e.mesh = m
	e.amount = n
	e.one_shot = true
	e.explosiveness = 1.0
	e.lifetime = 1.1
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	e.emission_box_extents = Vector3.ONE * (0.4 if n > 10 else 0.08)
	e.direction = Vector3.UP
	e.spread = 80.0
	e.initial_velocity_min = 1.5
	e.initial_velocity_max = 4.5
	e.gravity = Vector3(0, -11, 0)
	e.particle_flag_rotate_y = true
	e.angle_max = 360.0
	e.scale_amount_min = 0.5
	e.position = p
	add_child(e)
	e.emitting = true
	get_tree().create_timer(1.6).timeout.connect(e.queue_free)


# --- outside ---------------------------------------------------------------------------------------------------

func _ground() -> void:
	var a := D22Plan.AREA
	var r := a
	_box("pave", Vector3(r.position.x, -0.5, r.position.y), Vector3(r.end.x, 0, r.end.y), "out")
	routes.open(0, a)
	drawn[0]["floors"].append(a)


func _outer_wall() -> void:
	var a := D22Plan.AREA
	var w := D22Plan.WALL_WIDE
	var strips := [Rect2(a.position.x, a.position.y, a.size.x, w), Rect2(a.position.x, a.end.y - w, a.size.x, w), Rect2(a.position.x, a.position.y + w, w, a.size.y - 2 * w), Rect2(a.end.x - w, a.position.y + w, w, a.size.y - 2 * w)]
	for i in 4:
		var r: Rect2 = strips[i]
		var parts := [r]
		if i == 1:  # the gate
			parts = [Rect2(r.position.x, r.position.y, -2.5 - r.position.x, w), Rect2(2.5, r.position.y, r.end.x - 2.5, w)]
			_box("wallout", Vector3(-2.5, 3.6, r.position.y), Vector3(2.5, H, r.end.y), "out")
			for k in 11:  # iron bars
				_box("iron", Vector3(-2.45 + k * 0.48, 0, a.end.y - 0.75), Vector3(-2.38 + k * 0.48, 3.6, a.end.y - 0.68), "out", false)
			_box("iron", Vector3(-2.5, 1.6, a.end.y - 0.78), Vector3(2.5, 1.75, a.end.y - 0.65), "out", false)
			_box("", Vector3(-2.5, 0, a.end.y - 0.8), Vector3(2.5, 3.6, a.end.y - 0.6), "")
		for p: Rect2 in parts:
			_box("wallout", Vector3(p.position.x, 0, p.position.y), Vector3(p.end.x, H, p.end.y), "out")
			drawn[0]["walls"].append([p, true])
		routes.open(1, r)
		drawn[1]["floors"].append(r)
	# The low wall on its outer side.
	var x0 := a.position.x
	var z0 := a.position.y
	_wall("x", z0 + 0.15, x0, a.end.x, H, 0.9, [], "wallout", 0.3, "out")
	_wall("x", a.end.y - 0.15, x0, a.end.x, H, 0.9, [], "wallout", 0.3, "out")
	_wall("z", x0 + 0.15, z0, a.end.y, H, 0.9, [], "wallout", 0.3, "out")
	_wall("z", a.end.x - 0.15, z0, a.end.y, H, 0.9, [], "wallout", 0.3, "out")
	for l: Array in D22Plan.WALL_LADDERS:
		var e := D22Plan.edge(a.grow(-w), l[0], l[1])
		_ladder(e[0], -e[1], 0.0, H, "ladder")


func _ladder(at: Vector3, out: Vector3, y0: float, y1: float, kind: String, link := true) -> void:
	ladders.append({"at": at, "out": out, "y0": y0, "y1": y1, "kind": kind})
	var side := out.cross(Vector3.UP)
	if kind == "ladder":
		for q: float in [-0.24, 0.24]:
			_out.box("iron", Vector3(0.05, y1 - y0 + 0.9, 0.05), at + side * q + out * 0.14 + Vector3.UP * (y0 + (y1 - y0 + 0.9) / 2))
		var n := int((y1 - y0) / 0.36)
		for i in n + 1:
			_out.box("iron", side.abs() * 0.48 + Vector3(0.03, 0.03, 0.03), at + out * 0.14 + Vector3.UP * (y0 + 0.25 + i * 0.36))
	else:
		_out.cyl("rust", 0.07, y1 - y0, at + out * 0.12 + Vector3.UP * (y0 + y1) / 2, "y", 8)
		for i in int((y1 - y0) / 1.4) + 1:
			_out.box("iron", side.abs() * 0.24 + out.abs() * 0.24 + Vector3(0, 0.05, 0), at + out * 0.12 + Vector3.UP * (y0 + 0.4 + i * 1.4))
	if not link:  # (the tower: only Player 1 climbs it)
		return
	routes.link(roundi(y0 / H), at + out * 0.7, roundi(y1 / H), at - out * 0.9, (y1 - y0) * 3.0 + (6.0 if kind == "pipe" else 0.0))


func _courts() -> void:
	if D22Lake.on_():  # (on the roof of D22Fort)
		lake = D22Lake.new()
		lake.make(self)
	_pool()
	_yard()


## The square pool in the west court (the lake has moved up to the roof of D22Fort).
func _pool() -> void:
	var p := D22Plan.POOL
	for r: Rect2 in [Rect2(p.position.x, p.position.y, p.size.x, 0.6), Rect2(p.position.x, p.end.y - 0.6, p.size.x, 0.6), Rect2(p.position.x, p.position.y, 0.6, p.size.y), Rect2(p.end.x - 0.6, p.position.y, 0.6, p.size.y)]:
		_box("stone", Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0.5, r.end.y), "out")
	_box("water", Vector3(p.position.x + 0.6, 0.01, p.position.y + 0.6), Vector3(p.end.x - 0.6, 0.3, p.end.y - 0.6), "out", false)
	routes.shut(0, p)
	drawn[0]["walls"].append([p, false])
	for i in 14:
		_out.cyl("leaf", 0.35 + 0.2 * (i % 3), 0.03, Vector3(p.position.x + 1.6 + _rng.randf() * (p.size.x - 3.2), 0.32, p.position.y + 1.6 + _rng.randf() * (p.size.y - 3.2)), "y", 9)


func _yard() -> void:
	# The well.
	var w := D22Plan.WELL
	_out.cyl("stone", 1.2, 0.9, Vector3(w.x, 0.45, w.y), "y", 16)
	_out.cyl("water", 0.95, 0.02, Vector3(w.x, 0.91, w.y), "y", 14)
	_box("", Vector3(w.x - 1, 0, w.y - 1), Vector3(w.x + 1, 0.9, w.y + 1), "")
	for q: float in [-1.1, 1.1]:
		_box("wood", Vector3(w.x + q - 0.08, 0.8, w.y - 0.08), Vector3(w.x + q + 0.08, 2.6, w.y + 0.08), "out")
	_box("tile", Vector3(w.x - 1.6, 2.6, w.y - 1.0), Vector3(w.x + 1.6, 2.75, w.y + 1.0), "out", false)
	# The banyan tree.
	var b := D22Plan.BANYAN
	_out.cyl("bark", 1.1, 5.0, Vector3(b.x, 2.5, b.y), "y", 10, 0.7)
	_box("", Vector3(b.x - 0.9, 0, b.y - 0.9), Vector3(b.x + 0.9, 5, b.y + 0.9), "")
	for i in 9:
		var a := i * 2.4
		_out.ball("leaf", 2.2 + 0.7 * (i % 3), Vector3(b.x + cos(a) * (1.0 + i * 0.42), 6.2 + 0.8 * (i % 3), b.y + sin(a) * (1.0 + i * 0.42)), 9)
		_out.cyl("bark", 0.07, 5.4, Vector3(b.x + cos(a) * (1.9 + i * 0.25), 2.7, b.y + sin(a) * (1.9 + i * 0.25)), "y", 5)
	# Things to hide behind, jeeps, lamps.
	for c: Array in [[-20, 24, 3, "x"], [-34, 30, 2, "z"], [16, 26, 3, "x"], [30, 30, 2, "z"], [-17, 38, 2, "x"], [24, 42, 3, "z"], [36, 16, 2, "x"], [30, 6, 2, "z"], [-30, 14, 2, "x"], [-26, -28, 2, "x"], [-20, -33, 2, "z"], [6, -28, 3, "x"], [16, -32, 2, "z"], [26, -30, 2, "x"], [40, -30, 2, "z"], [38, -12, 2, "z"], [-44, -26, 2, "z"], [-32, 52, 3, "x"], [22, 54, 2, "x"], [36, 52, 2, "z"], [-40, 46, 2, "z"], [-6, 30, 2, "x"], [8, 34, 2, "x"]]:
		_crates(Vector3(c[0], 0, c[1]), c[2], 1.15, c[3], "out")
	for p_: Array in [[-3.4, 18.4], [3.4, 18.4], [-3.4, 24], [3.4, 24], [-3.4, 36], [3.4, 36], [-44, -8.4], [-38, -8.4], [-30, -8.4], [-44, 4.4], [-32, 4.4], [30, -8.4], [40, -8.4], [40, 4.4], [-16, -36], [-16, -26], [-4.4, -36], [-4.4, -26], [28, 14], [44, 8], [-48, 24], [42, 40], [-42, 40], [-26, 16], [26, 18]]:
		_break("pot", Vector3(p_[0], 0, p_[1]), Vector3(0.95, 0.95, 0.95))
	for j: Array in [[-18, 48, 0.0], [18, 47, 0.0], [38, 24, 1.0], [40, -44, 1.0]]:
		_jeep(Vector3(j[0], 0, j[1]), j[2] > 0.5)
	for l: Array in [[-10, 22], [10, 22], [-38, 22], [38, 34], [-38, 51], [30, 47], [-25, -35], [20, -26], [43, -8], [-44, -10], [-44, 34], [-80, 2], [80, 12], [-40, -38], [0, -60], [42, -60], [-40, 58], [42, 58], [8, 40], [-8, 40]]:
		_lamp(Vector3(l[0], 3.4, l[1]), 3.4, 0, false, true)
	_box("path", Vector3(-2.2, -0.02, 16), Vector3(2.2, 0.015, 60), "out", false)


func _jeep(at: Vector3, turned: bool) -> void:
	var f := func(mat: String, a: Vector3, b: Vector3, hard: bool) -> void:
		if turned:
			_box(mat, at + Vector3(a.z, a.y, a.x), at + Vector3(b.z, b.y, b.x), "out", hard)
		else:
			_box(mat, at + a, at + b, "out", hard)
	f.call("jeep", Vector3(-0.85, 0.45, -1.9), Vector3(0.85, 1.05, 1.9), true)
	f.call("jeep", Vector3(-0.8, 1.05, -0.6), Vector3(0.8, 1.8, 1.7), true)
	f.call("iron", Vector3(-0.82, 1.2, -0.62), Vector3(0.82, 1.65, 1.2), false)

	for x: float in [-0.8, 0.8]:
		for z: float in [-1.25, 1.25]:
			_out.cyl("iron", 0.38, 0.24, at + (Vector3(z, 0.38, x) if turned else Vector3(x, 0.38, z)), "z" if turned else "x", 14)


func _corridor(c: Array) -> void:
	var r := Rect2(c[0], c[1], c[2], c[3])
	_box("path", Vector3(r.position.x, -0.02, r.position.y), Vector3(r.end.x, 0.02, r.end.y), "out", false)
	_slab("roof", r, [], H, 1, "out")
	var along: String = c[4]
	var long := r.size.x if along == "x" else r.size.y
	var a := r.position.x if along == "x" else r.position.y
	var n := roundi(long / 3.7)
	for v: float in ([r.position.y + 0.3, r.end.y - 0.3] if along == "x" else [r.position.x + 0.3, r.end.x - 0.3]):
		for i in range(1, n):
			var u := a + long * i / n
			var p := _p(along, u, v, 0)
			_box("wood", p - Vector3(0.16, 0, 0.16), p + Vector3(0.16, H - FLAT, 0.16), "out")
			_box("stone", p - Vector3(0.26, 0, 0.26), p + Vector3(0.26, 0.35, 0.26), "out", false)
			_box("trim", p + Vector3(-0.3, H - FLAT - 0.3, -0.3), p + Vector3(0.3, H - FLAT, 0.3), "out", false)
		# The rail on its roof has a gap in the middle: the way down and up over crates.
		_wall(along, v, a, a + long, H, 0.7, [[a + long * 0.5, 2.0, 0.0, 0.7]], "trim", 0.2, "out")
	if carved:
		D39Palace.corridor(self, c)
	for i in int(long / 7.0) + 1:
		_lamp(_p(along, a + 3.5 + i * 7.0, (r.position.y + r.end.y) / 2 if along == "x" else (r.position.x + r.end.x) / 2, 3.5), 2.4, 0)


# --- a house ---------------------------------------------------------------------------------------------------------

func _house(i: int) -> void:
	var d: Array = D22Plan.HOUSES[i]
	var r := D22Plan.rect(i)
	var floors: int = d[5]
	_start()
	_openings = []
	_gaps = {}
	_chimneys = []
	_mats["outer%d" % i] = _stone({"papered": 0.0, "plaster": d[8], "dado": 0.7, "tile_a": Color(0.42, 0.37, 0.29)})
	_mats["paper%d" % i] = _stone({"papered": 0.85 if d[6] == "hall" or i in [2, 4, 6] else 0.0, "plaster": Color(d[8]).lightened(0.1), "dado": 1.25 if i != 0 else 0.3})
	_mats["floor%d" % i] = _stone({"tile_a": Color(0.56, 0.49, 0.37).lerp(d[8], 0.3), "tile_b": Color(0.3, 0.13, 0.08) if i % 2 == 0 else Color(0.09, 0.12, 0.2), "tile_size": 0.9 if i % 3 else 1.1, "star": 5.0 if i == 5 else 0.0, "star_at": r.get_center()})
	if carved:
		(_mats["outer%d" % i] as ShaderMaterial).set_shader_parameter("outside", 1.0)
	for l in floors:
		_storey(i, l)
		_end("house%d" % i, l)
	_roof(i)
	_end("house%d" % i, 9)
	if carved:
		D39Palace.house(self, i, _openings, _gaps, _chimneys)


## uv: u along the longer side, v across it.
func _uv(r: Rect2, u: float, v: float) -> Vector2:
	return r.position + (Vector2(u, v) if r.size.x >= r.size.y else Vector2(v, u))


func _uv_rect(r: Rect2, u0: float, u1: float, v0: float, v1: float) -> Rect2:
	var a := _uv(r, u0, v0)
	return Rect2(a, _uv(r, u1, v1) - a)


func _storey(i: int, l: int) -> void:
	var d: Array = D22Plan.HOUSES[i]
	var r := D22Plan.rect(i)
	var y := l * H
	var on_x := r.size.x >= r.size.y
	var long := maxf(r.size.x, r.size.y)
	var deep := minf(r.size.x, r.size.y)
	var along := "x" if on_x else "z"
	var across := "z" if on_x else "x"
	var u0 := r.position.x if on_x else r.position.y
	var v0 := r.position.y if on_x else r.position.x
	var paper := "paper%d" % i
	var stairs: bool = d[7]
	# The floor.
	var holes: Array = []
	if l > 0 and stairs:
		holes.append(_uv_rect(r, STAIR[0], STAIR[1], WALL, STAIR[3] + WALL))
	if l > 0 and d[6] == "hall":
		holes.append(_uv_rect(r, HALL_DEEP, long - HALL_DEEP, HALL_DEEP, deep - HALL_DEEP))
	if l == 0:
		_box("floor%d" % i, Vector3(r.position.x, -0.3, r.position.y), Vector3(r.end.x, 0.02, r.end.y), "in", false)
		drawn[0]["floors"].append(r)
	else:
		_slab("floor%d" % i, r.grow(-0.02), holes, y, l)
	# Walls inside. `cuts`: where inner walls meet the outer ones (no window there), per side.
	var cuts := {"N": [], "S": [], "W": [], "E": []}
	var low := "N" if on_x else "W"    # the side at v = 0
	var high := "S" if on_x else "E"
	match d[6]:
		"rooms":
			_rooms(i, l, cuts, low, high)
		"hall":
			_hall(i, l)
		"gate":
			_gate(i, l, cuts)
	if stairs:
		_flight(i, l)
		for k in 5:
			cuts[low].append(u0 + 1.0 + k * 1.9)
		if l > 0:  # the rail beside the hole
			_wall(along, v0 + WALL + STAIR[3] + 0.06, u0 + STAIR[0], u0 + STAIR[1], y, 1.0, [], "wood", 0.1)
	# The outer walls with doors and windows.
	for side: String in ["N", "S", "W", "E"]:
		var way := "x" if side in ["N", "S"] else "z"
		var from := r.position.x if way == "x" else r.position.y
		var to := r.end.x if way == "x" else r.end.y
		var at: float = {"N": r.position.y + WALL / 2, "S": r.end.y - WALL / 2, "W": r.position.x + WALL / 2, "E": r.end.x - WALL / 2}[side]
		var open_: Array = []
		for o: Array in D22Plan.DOORS:
			if o[0] == i and o[1] == side and o[3] == l:
				open_.append([float(o[2]), o[4], 0.0, 2.8])
		if d[6] == "gate" and l == 0 and side in ["N", "S"]:
			open_.append([0.0, 4.6, 0.0, 3.6])
		var n := int((to - from) / 4.0)
		for k in n:
			var c := from + (to - from) * (k + 0.5) / n
			var free := true
			for o: Array in open_:
				if absf(c - o[0]) < o[1] / 2 + 1.3:
					free = false
			for q: float in cuts[side]:
				if absf(c - q) < 1.0:
					free = false
			for q: Array in D22Plan.LADDERS + D22Plan.BALCONIES:
				if q[0] == i and q[1] == side and absf(c - (float(q[2]) + (2.0 if q.size() == 3 else 0.0))) < 1.35:
					free = false
			if free and i == D22Fort.HOUSE:  # slits under the ceiling: light, no way in
				open_.append([c, 1.5, 2.75, 3.35])
			elif free and (i != 0 or l > 0 or k % 2 == 0):
				open_.append([c, 1.5, 1.0, 3.1])
				var e_ := D22Plan.on_side(i, side, c)
				windows.append({"at": e_[0] + Vector3.UP * y, "out": e_[1]})
		_wall(way, at, from + (WALL if way == "z" else 0.0), to - (WALL if way == "z" else 0.0), y, H, open_, paper, WALL, "in", "outer%d" % i, -1.0 if side in ["N", "W"] else 1.0)
		for o: Array in open_:
			_frame(way, at, o, y, WALL, "out")
			_openings.append([way, side, -1.0 if side in ["N", "W"] else 1.0, o, y, l])
		# A band between the storeys.
		var b0 := _p(way, from - 0.1, at - WALL / 2 - 0.1, y + H - 0.42)
		var b1 := _p(way, to + 0.1, at + WALL / 2 + 0.1, y + H - 0.24)
		_box("trim", b0, b1, "out", false)


## A corridor along the middle, rooms on both sides.
func _rooms(i: int, l: int, cuts: Dictionary, low: String, high: String) -> void:
	var d: Array = D22Plan.HOUSES[i]
	var r := D22Plan.rect(i)
	var on_x := r.size.x >= r.size.y
	var along := "x" if on_x else "z"
	var across := "z" if on_x else "x"
	var u0 := r.position.x if on_x else r.position.y
	var v0 := r.position.y if on_x else r.position.x
	var long := maxf(r.size.x, r.size.y)
	var deep := minf(r.size.x, r.size.y)
	var y := l * H
	var paper := "paper%d" % i
	var room: float = d[9]
	for side in 2:
		var start: float = STAIR[2] if side == 0 and d[7] else 0.0
		var n := maxi(roundi((long - start) / room), 1)
		var edges: Array = []
		for k in range(0 if start > 0.0 else 1, n):
			var u := start + (long - start) * k / n
			for o: Array in D22Plan.DOORS:  # no wall into a door
				if o[0] == i and o[1] == (low if side == 0 else high) and absf(u + u0 - float(o[2])) < 1.7:
					u = float(o[2]) - u0 + (1.7 if u + u0 >= float(o[2]) else -1.7)
			edges.append(u)
		var v_wall := deep / 2 + (HALF_CORRIDOR if side else -HALF_CORRIDOR)
		var a := v_wall if side else WALL
		var b := deep - WALL if side else v_wall
		var holes: Array = []
		var all := [0.0] + edges + [long]
		for k in all.size() - 1:
			var mid: float = (all[k] + all[k + 1]) / 2
			var stairs_here: bool = side == 0 and d[7] and k == 0
			holes.append([u0 + mid + (1.0 if stairs_here else 0.0), 2.6 if stairs_here else 1.5, 0.0, 2.7])
			var c := _uv(r, mid, (a + b) / 2)
			if not stairs_here:
				_furnish(i, l, _uv_rect(r, all[k] + 0.2, all[k + 1] - 0.2, a + 0.1, b - 0.1), mid + (u0 if on_x else u0))
			if stairs_here or (k + side + l + i) % 3 != 0:  # some rooms are dark
				var q := _uv(r, all[k + 1] - 1.6 if stairs_here else mid, a + (b - a) * (0.75 if stairs_here else 0.5))
				_lamp(Vector3(q.x, y + 3.5, q.y), minf(2.3, (all[k + 1] - all[k]) / 2 - 0.1), l, i in [0, 7])
			assert(c != Vector2.INF)
		var panes: Array = []
		if D28World.on("glass") and i != 0:      # Draft 28: a window of tinted glass to the corridor beside some doors of lit rooms
			for k in all.size() - 1:
				var free_: bool = not (side == 0 and d[7] and k == 0) and (k + side + l + i) % 3 != 0 and (k + l) % 2 == 0
				if free_ and all[k + 1] - all[k] > 6.2:
					panes.append([u0 + (all[k] + all[k + 1]) / 2 + 1.95, 1.5, 1.05, 2.35])
		holes.append_array(panes)
		_wall(along, v0 + v_wall, u0 + WALL, u0 + long - WALL, y, H - FLAT, holes, paper, INNER)
		for g: Array in panes:
			_box("glass", _p(along, g[0] - g[1] / 2, v0 + v_wall - 0.015, y + g[2]), _p(along, g[0] + g[1] / 2, v0 + v_wall + 0.015, y + g[3]))
		for h: Array in holes:
			_frame(along, v0 + v_wall, h, y, INNER, "in")
			if carved and h[2] < 0.01:
				D39Palace.door(self, along, v0 + v_wall, h, y)
		for k in edges.size():
			var u: float = edges[k]
			cuts[low if side == 0 else high].append(u0 + u)
			var through: Array = []
			if (k + l) % 2 == 1:  # from room to room
				through.append([v0 + (a + (b - a) * (0.25 if side == 0 else 0.75)), 1.4, 0.0, 2.6])
			_wall(across, u0 + u, v0 + a, v0 + b, y, H - FLAT, through, paper, INNER)
	for k in int(long / 9.0) + 1:
		var q := _uv(r, minf(4.5 + k * 9.0, long - 2.0), deep / 2)
		_lamp(Vector3(q.x, y + 3.6, q.y), 2.0, l, i in [0, 7])


## Something in a room to go round and hide behind: plain blocks until step 7.
func _furnish(i: int, l: int, r: Rect2, _u: float) -> void:
	var y := l * H
	if r.size.x < 3.0 or r.size.y < 3.0:
		return
	var c := r.get_center()
	match (i * 7 + l * 3 + int(r.position.x + r.position.y)) % 4:
		0:  # a table
			_box("wood", Vector3(c.x - 1.1, y + 0.78, c.y - 0.6), Vector3(c.x + 1.1, y + 0.86, c.y + 0.6), "in", false)
			_box("wood", Vector3(c.x - 0.9, y, c.y - 0.45), Vector3(c.x + 0.9, y + 0.78, c.y + 0.45))
			desks.append({"at": Vector3(c.x + 0.45, y + 0.86, c.y + 0.1), "turn": 0.25 + PI * (l % 2)})
		1:  # a tall cupboard beside a wall
			_box("wood", Vector3(r.position.x + 0.1, y, c.y - 0.9 - 1.4), Vector3(r.position.x + 0.7, y + 2.1, c.y + 0.9 - 1.4))
			_crates(Vector3(c.x + 0.8, y, c.y + 1.0), 1, 1.1, "x", "in")
		2:
			_crates(Vector3(c.x - 0.5, y, c.y - 1.2), 2, 1.1, "x", "in")
		3:  # a bed
			_box("wood", Vector3(r.end.x - 2.2, y, c.y + 0.9), Vector3(r.end.x - 0.1, y + 0.5, c.y + 1.9))
			_box("wood", Vector3(r.end.x - 0.2, y, c.y + 0.9), Vector3(r.end.x - 0.1, y + 1.0, c.y + 1.9), "in", false)


## One big room; upstairs a gallery all round.
func _hall(i: int, l: int) -> void:
	var r := D22Plan.rect(i)
	var y := l * H
	var floors: int = D22Plan.HOUSES[i][5]
	var hole := r.grow(-HALL_DEEP)
	var nx := maxi(roundi(hole.size.x / 6.5), 1)
	var nz := maxi(roundi(hole.size.y / 6.5), 1)
	var spots: Array = []
	for a in nx + 1:
		for q: float in [hole.position.y, hole.end.y]:
			spots.append(Vector2(hole.position.x + hole.size.x * a / nx, q))
	for a in range(1, nz):
		for q: float in [hole.position.x, hole.end.x]:
			spots.append(Vector2(q, hole.position.y + hole.size.y * a / nz))
	for s: Vector2 in spots:
		_box("stone", Vector3(s.x - 0.25, y, s.y - 0.25), Vector3(s.x + 0.25, y + 0.3, s.y + 0.25), "in", false)
		_box("wood", Vector3(s.x - 0.22, y, s.y - 0.22), Vector3(s.x + 0.22, y + H - FLAT, s.y + 0.22))
		_box("trim", Vector3(s.x - 0.36, y + H - FLAT - 0.3, s.y - 0.36), Vector3(s.x + 0.36, y + H - FLAT, s.y + 0.36), "in", false)
	if carved:
		D39Palace.hall(self, i, l)
	var c := r.get_center()
	if l > 0:
		for q: float in [hole.position.y, hole.end.y]:
			_wall("x", q, hole.position.x, hole.end.x, y, 1.0, [], "wood", 0.12)
		for q: float in [hole.position.x, hole.end.x]:
			_wall("z", q, hole.position.y, hole.end.y, y, 1.0, [], "wood", 0.12)
		for a in 4:  # lamps on the gallery, some corners dark
			var p: Vector2 = [Vector2(r.position.x + r.size.x * 0.6, r.position.y + 2.6), Vector2(r.end.x - 2.3, c.y + 3.0), Vector2(r.position.x + r.size.x * 0.35, r.end.y - 2.3), Vector2(r.position.x + 2.3, c.y + 3.0)][a]
			_lamp(Vector3(p.x, y + 3.5, p.y), 2.0, l)
		return
	var big := minf(hole.size.x, hole.size.y) / 2 - 0.6
	if floors == 2:
		lamps.append({"at": Vector3(c.x, 2 * H - 1.6, c.y), "r": minf(big, 5.2), "level": 0, "color": Color(1.0, 0.76, 0.44), "on": true, "post": false, "house": i})
		var bulbs: Array = range(10).map(func(k: int) -> Vector3: return Vector3(c.x + cos(TAU * k / 10) * 1.2, 2 * H - 1.25, c.y + sin(TAU * k / 10) * 1.2))
		lamps[-1]["bulbs"] = bulbs
		for k in 10:  # the chandelier
			var a := TAU * k / 10
			_in.box("trim", Vector3(1.2, 0.04, 0.04), Vector3(c.x, 2 * H - 1.4, c.y) + Vector3(cos(a), 0, sin(a)) * 0.6, Basis(Vector3.UP, -a))
			_in.ball("lamp", 0.06, Vector3(c.x + cos(a) * 1.2, 2 * H - 1.25, c.y + sin(a) * 1.2), 6)
		_in.cyl("iron", 0.02, 1.2, Vector3(c.x, 2 * H - 0.8, c.y), "y", 5)
	else:
		for q: float in [-0.28, 0.28]:
			_lamp(Vector3(c.x + r.size.x * q, 3.6, c.y), 2.8, 0)
	for a in 4:
		var p: Vector2 = [Vector2(r.position.x + r.size.x * 0.62, r.position.y + 2.4), Vector2(r.end.x - 2.4, r.end.y - 3.4), Vector2(r.position.x + r.size.x * 0.3, r.end.y - 2.4), Vector2(r.position.x + 11.5, r.position.y + 2.4)][a]
		_lamp(Vector3(p.x, 3.5, p.y), 2.1, 0)
	# Rows of things: shelves, boats, horse boxes, chairs: plain blocks until step 7.
	match i:
		1:
			for k in 6:
				var x := hole.position.x + 2.6 + k * 4.4
				_box("wood", Vector3(x, 0, c.y - 3.4), Vector3(x + 0.6, 2.5, c.y - 0.9))
				_box("wood", Vector3(x, 0, c.y + 0.9), Vector3(x + 0.6, 2.5, c.y + 3.4))
		3:
			for k in 3:
				_box("jeep", Vector3(hole.position.x + 1.5 + k * 8, 0, c.y - 5.5), Vector3(hole.position.x + 4.0 + k * 8, 1.2, c.y - 0.5))
				_crates(Vector3(hole.position.x + 3 + k * 7, 0, c.y + 4.5), 2, 1.15, "x", "in")
		8:
			for k in 6:
				_box("wood", Vector3(r.position.x + 5.0 + k * 4.4, 0, r.position.y + 0.3), Vector3(r.position.x + 5.15 + k * 4.4, 1.5, r.position.y + 4.0))
			_crates(Vector3(c.x - 5, 0, c.y + 2), 3, 1.15, "x", "in")
			_crates(Vector3(c.x + 7, 0, c.y - 1), 2, 1.15, "z", "in")
		11:
			_box("wood", Vector3(r.end.x - 7.5, 0, c.y - 4), Vector3(r.end.x - 4.9, 0.9, c.y + 4))
			for k in 4:
				_box("wood", Vector3(hole.position.x + 3 + k * 3.4, 0, c.y - 3.6), Vector3(hole.position.x + 3.6 + k * 3.4, 0.85, c.y - 0.8))
				_box("wood", Vector3(hole.position.x + 3 + k * 3.4, 0, c.y + 0.8), Vector3(hole.position.x + 3.6 + k * 3.4, 0.85, c.y + 3.6))
		_:
			_crates(Vector3(c.x - 8, 0, c.y - 6), 3, 1.15, "x", "in")
			_crates(Vector3(c.x + 9, 0, c.y + 5), 3, 1.15, "z", "in")
			_crates(Vector3(c.x + 7, 0, c.y - 7), 2, 2.1, "x", "in")
			_crates(Vector3(c.x - 11, 0, c.y + 6), 2, 1.15, "x", "in")


## The way through under it, a room on each side; upstairs one long room.
func _gate(i: int, l: int, cuts: Dictionary) -> void:
	var r := D22Plan.rect(i)
	var paper := "paper%d" % i
	var y := l * H
	if l == 0:
		for x: float in [-2.6, 2.6]:
			_wall("z", x, r.position.y + WALL, r.end.y - WALL, y, H - FLAT, [[r.position.y + 7.0, 1.5, 0.0, 2.7]], paper, INNER)
			cuts["N"].append(x)
			cuts["S"].append(x)
		_lamp(Vector3(0, 3.5, 50), 2.2, 0)
		_lamp(Vector3(7.5, 3.5, 51), 2.2, 0)
		_lamp(Vector3(-7.5, 3.5, 54), 2.2, 0)
		_crates(Vector3(8, 0, 47), 2, 1.1, "x", "in")
	else:
		_wall("z", 2.0, r.position.y + WALL, r.end.y - WALL, y, H - FLAT, [[r.position.y + 5.0, 1.5, 0.0, 2.7]], paper, INNER)
		cuts["N"].append(2.0)
		cuts["S"].append(2.0)
		_lamp(Vector3(-3, y + 3.5, 52), 2.4, 1)
		_lamp(Vector3(7, y + 3.5, 51), 2.2, 1)


## Draft 28: the steps themselves, solid for his feet only (D28Limbs); he himself glides over the ramp.
var _tread_body: StaticBody3D

func _treads(r: Rect2, y: float, n: int, run: float) -> void:
	if not D28Limbs.on("d28_feet"):
		return
	if _tread_body == null:
		_tread_body = StaticBody3D.new()
		_tread_body.name = "Treads"
		_tread_body.collision_layer = D28Solid.FOOT
		_tread_body.collision_mask = 0
		add_child(_tread_body)
	var f := PackedVector3Array()
	for k in n:
		var a := _uv(r, STAIR[0] + run * k / n, WALL)
		var b := _uv(r, STAIR[0] + run * (k + 1) / n, WALL + STAIR[3])
		var t := y + H * (k + 1) / n
		var q := [Vector3(a.x, t, a.y), Vector3(b.x, t, a.y), Vector3(b.x, t, b.y), Vector3(a.x, t, b.y)]
		f.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(f)
	var c := CollisionShape3D.new()
	c.shape = s
	_tread_body.add_child(c)


## Stairs from level l to l + 1.
func _flight(i: int, l: int) -> void:
	var r := D22Plan.rect(i)
	var y := l * H
	var n := 20
	var run: float = STAIR[1] - STAIR[0]
	for k in n:
		var a := _uv(r, STAIR[0] + run * k / n, WALL)
		var b := _uv(r, STAIR[0] + run * (k + 1) / n, WALL + STAIR[3])
		var top := y + H * (k + 1) / n
		_box("stone", Vector3(a.x, top - 0.34, a.y), Vector3(b.x, top, b.y), "in", false)
	var on_x := r.size.x >= r.size.y
	var slope := atan2(H, run)
	var c := _uv(r, (STAIR[0] + STAIR[1]) / 2, WALL + STAIR[3] / 2)
	var basis := Basis(Vector3.BACK, slope) if on_x else Basis(Vector3.RIGHT, -slope)
	var long := Vector2(run, H).length()
	var size := Vector3(long, 0.3, STAIR[3]) if on_x else Vector3(STAIR[3], 0.3, long)
	var mid := Vector3(c.x, y + H / 2, c.y) - basis.y * 0.15
	_box("", mid - size / 2, mid + size / 2, "", true, basis)
	_treads(r, y, n, run)
	routes.shut(l, _uv_rect(r, STAIR[0], STAIR[1], WALL, WALL + STAIR[3]).grow(-0.1))
	drawn[l]["stairs"].append([_uv_rect(r, STAIR[0], STAIR[1], WALL, WALL + STAIR[3]), "up"])
	var foot := _uv(r, 0.75, 1.3)
	var head := _uv(r, STAIR[1] + 0.6, 1.3)
	routes.link(l, Vector3(foot.x, 0, foot.y), l + 1, Vector3(head.x, 0, head.y), 9.0)


func _roof(i: int) -> void:
	if i == D22Fort.HOUSE:
		fort = D22Fort.build(self)
		return
	var d: Array = D22Plan.HOUSES[i]
	var r := D22Plan.rect(i)
	var l: int = d[5]
	var y := l * H
	var holes: Array = []
	if d[7]:
		holes.append(_uv_rect(r, STAIR[0], STAIR[1], WALL, STAIR[3] + WALL))
	_slab("roof", r, holes, y, l, "out")
	var gaps := {"N": [], "S": [], "W": [], "E": []}
	for j: Array in D22Plan.JUMPS:
		for k: int in [0, 2]:
			if j[k] == i:
				gaps[j[k + 1]].append([float(j[4]), 3.2, 0.0, 0.8])
	for q: Array in D22Plan.LADDERS:
		if q[0] == i:
			gaps[q[1]].append([float(q[2]), 1.3, 0.0, 0.8])
			var e := D22Plan.on_side(i, q[1], q[2])
			_ladder(e[0], e[1], 0.0, y, q[3])
	for q: Array in D22Plan.BALCONIES:
		if q[0] == i:
			gaps[q[1]].append([float(q[2]) + 2.0, 1.3, 0.0, 0.8])
			_balcony(i, q[1], q[2])
	for side: String in gaps:
		_gaps[side] = _merged(gaps[side])
		var way := "x" if side in ["N", "S"] else "z"
		var at: float = {"N": r.position.y + 0.13, "S": r.end.y - 0.13, "W": r.position.x + 0.13, "E": r.end.x - 0.13}[side]
		var from := r.position.x if way == "x" else r.position.y
		_wall(way, at, from, from + (r.size.x if way == "x" else r.size.y), y, 0.8, _merged(gaps[side]), "trim", 0.26, "out")
	if d[7]:  # the little house over the stairs, open at the head
		var on_x := r.size.x >= r.size.y
		var along := "x" if on_x else "z"
		var across := "z" if on_x else "x"
		var u0 := r.position.x if on_x else r.position.y
		var v0 := r.position.y if on_x else r.position.x
		_wall(along, v0 + 0.15, u0 + STAIR[0] - 0.2, u0 + STAIR[1], y, 2.6, [], "outer%d" % i, 0.3, "out")
		_wall(along, v0 + WALL + STAIR[3] + 0.1, u0 + STAIR[0] - 0.2, u0 + STAIR[1], y, 2.6, [], "outer%d" % i, 0.2, "out")
		_wall(across, u0 + STAIR[0] - 0.1, v0, v0 + WALL + STAIR[3] + 0.2, y, 2.6, [], "outer%d" % i, 0.2, "out")
		var a := _uv(r, STAIR[0] - 0.4, 0.0)
		var b := _uv(r, STAIR[1] + 0.3, WALL + STAIR[3] + 0.4)
		_box("tile", Vector3(a.x, y + 2.6, a.y), Vector3(b.x, y + 2.75, b.y), "out")
	# Things on the roof: chimneys, tanks, red ridges.
	var c := r.get_center()
	var w := r.size.x * 0.22
	_box("tile", Vector3(c.x - w, y, c.y - 1.2), Vector3(c.x + w, y + 1.2, c.y + 1.2), "out")
	_box("trim", Vector3(c.x - w - 0.1, y + 1.2, c.y - 1.3), Vector3(c.x + w + 0.1, y + 1.32, c.y + 1.3), "out", false)
	for k in 3:
		var p := Vector2(r.position.x + r.size.x * [0.8, 0.45, 0.72][k], r.position.y + r.size.y * [0.24, 0.8, 0.76][k])
		for j: Array in D22Plan.JUMPS:  # (nothing stands in the way of a jump)
			for q: int in [0, 2]:
				if j[q] != i:
					continue
				if j[q + 1] in ["N", "S"] and absf(p.x - j[4]) < 2.6:
					p.x += 4.6
				elif j[q + 1] in ["E", "W"] and absf(p.y - j[4]) < 2.6:
					p.y += 4.0 if p.y < c.y else -4.0
		match (i + k) % 3:
			0:
				_box("outer%d" % i, Vector3(p.x - 0.5, y, p.y - 0.5), Vector3(p.x + 0.5, y + 1.9, p.y + 0.5), "out")
				_chimneys.append(Vector3(p.x, y, p.y))
			1:
				_out.cyl("rust", 0.85, 1.5, Vector3(p.x, y + 0.95, p.y), "y", 14)
				_box("iron", Vector3(p.x - 0.7, y, p.y - 0.7), Vector3(p.x + 0.7, y + 1.65, p.y + 0.7), "", true)
			2:
				_crates(Vector3(p.x, y, p.y), 2, 1.1, "x", "out")


## Holes that touch become one.
static func _merged(a: Array) -> Array:
	var s := a.duplicate(true)
	s.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var out: Array = []
	for o: Array in s:
		if not out.is_empty() and out[-1][0] + out[-1][1] / 2 > o[0] - o[1] / 2 - 0.3:
			var from: float = out[-1][0] - out[-1][1] / 2
			var to := maxf(out[-1][0] + out[-1][1] / 2, o[0] + o[1] / 2)
			out[-1][0] = (from + to) / 2
			out[-1][1] = to - from
		else:
			out.append(o)
	return out


func _balcony(i: int, side: String, where: float) -> void:
	var e := D22Plan.on_side(i, side, where)
	var out: Vector3 = e[1]
	var along := "x" if side in ["N", "S"] else "z"
	var edge_ := (e[0] as Vector3)
	var v := edge_.z if along == "x" else edge_.x
	var way := out.x + out.z
	var a := _p(along, where - 1.6, v, 0)
	var b := _p(along, where + 2.7, v + way * 1.4, 0)
	var r := Rect2(minf(a.x, b.x), minf(a.z, b.z), absf(a.x - b.x), absf(a.z - b.z))
	_slab("roof", r, [], H, 1, "out")
	routes.open(1, r.grow(0.4))
	_wall(along, v + way * 1.34, where - 1.6, where + 2.7, H, 0.8, [[where, 2.0, 0.0, 0.8]], "glass" if D28World.on("glass") else "trim", 0.12 if not D28World.on("glass") else 0.05, "out")
	for u: float in [where - 1.4, where + 2.5]:
		_box("trim", _p(along, u - 0.12, v, H - 0.9), _p(along, u + 0.12, v + way * 1.0, H - FLAT), "out", false)
	_ladder(edge_ + (Vector3(2.0, 0, 0) if along == "x" else Vector3(0, 0, 2.0)), out, H, D22Plan.top(i), "ladder")


# --- the island ------------------------------------------------------------------------------------------------------

func _island() -> void:
	_start()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 56
	for ring: Array in [[0.0, 0.93, "grass"], [0.93, 1.03, "sand"]]:
		pass
	var pts: Array = []
	for i in n + 1:
		var a := TAU * (i % n) / n
		var k := 1.0 + 0.05 * sin(a * 3.0 + 1.0) + 0.03 * sin(a * 7.0)
		pts.append(Vector3(cos(a) * 138.0 * k, 0, sin(a) * 116.0 * k))
	for e: Array in [[0.48, 0.92, -0.06, -0.06, "grass"], [0.92, 1.06, -0.06, -1.6, "sand"]]:
		var rows: Array = []
		for p: Vector3 in pts:
			rows.append(PackedVector3Array([p * float(e[0]) + Vector3.UP * float(e[2]), p * float(e[1]) + Vector3.UP * float(e[3])]))
		_out.grid(rows, func(_r: int, _c: int) -> String: return e[4])
	for e: Array in [[0, -250, 900, 400], [0, 250, 900, 400], [-255, 0, 390, 100], [255, 0, 390, 100]]:  # (not under the palace: there is the lake)
		_out.box("water", Vector3(e[2], 0.1, e[3]), Vector3(e[0], -1.0, e[1]))
	var places := [[-64, 74], [-34, 84], [-101, 48], [-108, -8], [-100, -56], [30, 86], [66, 78], [98, 52], [107, 2], [100, -52], [-34, -80], [36, -82]]
	for i in places.size():
		var p := Vector3(places[i][0], 0, places[i][1])
		var w := 3.2 + 0.4 * (i % 3)
		var h := 2.8 + 0.5 * (i % 2)
		_out.box("wallout", Vector3(w * 2, h, w * 1.5), p + Vector3.UP * h / 2, Basis(Vector3.UP, 0.2 * (i % 5) - 0.4))
		_out.box("tile" if i % 3 else "rust", Vector3(w * 2.3, 0.18, w * 1.8), p + Vector3.UP * (h + 0.3), Basis(Vector3.UP, 0.2 * (i % 5) - 0.4) * Basis(Vector3.RIGHT, 0.16))
	for i in 46:  # coconut palms
		var a := i * 2.399
		var p := Vector3(cos(a) * (108.0 + 12.0 * (i % 3)), 0, sin(a) * (84.0 + 10.0 * (i % 3)))
		if absf(p.x) < 86 and absf(p.z) < 66:
			continue
		var h := 7.0 + 1.3 * (i % 4)
		_out.cyl("bark", 0.2, h, p + Vector3.UP * h / 2, "y", 6, 0.12)
		for k in 7:
			var b := Basis(Vector3.UP, TAU * k / 7.0 + i) * Basis(Vector3.RIGHT, 0.45)
			_out.box("leaf", Vector3(0.5, 0.04, 2.9), p + Vector3.UP * h + b * Vector3(0, 0, 1.4), b)
	_end("island")


# --- light ------------------------------------------------------------------------------------------------------------

## Every lamp has a painted pool on the floor and a beam; the nearest ones are real lights.
## The circles of light in the streets (island, port) fade out to their edge ([d37_light]); in the palace the sharp edge shows where one is seen.
func _soft() -> bool:
	return Config.has_value("d37_light", "enabled") and bool(Config.value("d37_light", "enabled")) and (town or bool(Config.value("d37_light", "palace")))


## How much wider than its circle (`r`) lamp `l` shines. On a roof less, else its painted light would hang in the air beside the house.
func _wide(l: Dictionary) -> float:
	if not _soft():
		return 1.0
	if town:
		return float(Config.value("d37_light", "wide" if l["level"] == 0 else "wide_roof"))
	var k := float(Config.value("d37_light", "palace_wide" if l["house"] < 0 else "palace_wide_in"))
	if l["house"] >= 0 and l["level"] > 0:      # upstairs not beyond the walls of the house
		var r := D22Plan.rect(l["house"])
		var p := Vector2(l["at"].x, l["at"].z)
		k = clampf(minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.y - r.position.y, r.end.y - p.y)) / float(l["r"]), 1.0, k)
	return k


func _lamp_pictures() -> void:
	var soft := _soft()
	var disc := PlaneMesh.new()
	disc.size = Vector2(2, 2)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/d22_pool.gdshader")
	mat.set_shader_parameter("fade", 1.0 if soft else 0.0)
	if soft and not town:
		mat.set_shader_parameter("strength", float(Config.value("d37_light", "palace_paint")))
	disc.material = mat
	_pools = _many(disc)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		var p: Array = []
		for k in 2:
			var a := TAU * (i + k) / 20.0
			var d := Vector3(cos(a), 0, sin(a))
			p.append([d * 0.05 + Vector3.UP, d, 1.0])
			p.append([d * 0.97, d, 0.1])
		for j: int in [0, 1, 2, 2, 1, 3]:
			st.set_color(Color(1, 1, 1, p[j][2]))
			st.set_normal(p[j][1])
			st.add_vertex(p[j][0])
	var cone := st.commit()
	var beam := ShaderMaterial.new()
	beam.shader = load("res://shaders/d22_shaft.gdshader")
	beam.set_shader_parameter("color", Color(1, 1, 1))
	beam.set_shader_parameter("strength", _f("haze"))
	beam.set_shader_parameter("soft", 1.8)
	beam.set_shader_parameter("tinted", 1.0)
	beam.set_shader_parameter("thin", 1.0 if soft else 0.0)
	cone.surface_set_material(0, beam)
	_cones = _many(cone)
	_cones.visible = D18StreetLights.cones()
	_glow.resize(lamps.size())
	for i in lamps.size():
		var l: Dictionary = lamps[i]
		var floor_: float = l["level"] * H
		var high: float = l["at"].y - floor_
		var wide := _wide(l)
		_pools.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(l["r"] * wide, 1, l["r"] * wide)), Vector3(l["at"].x, floor_ + 0.035, l["at"].z)))
		_cones.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(l["r"], high - 0.06, l["r"])), Vector3(l["at"].x, floor_ + 0.03, l["at"].z)))
		_paint(i, 1.0)
	var low := D19Detail.low()
	for i in int(_f("lights_low" if low else "lights")):
		if soft and not town:      # the palace: a lamp shines all round, on walls, pillars and arches too
			var o := OmniLight3D.new()
			o.omni_attenuation = float(Config.value("d37_light", "palace_fall"))
			o.light_specular = 0.0 if D39Shine.on() else 0.3      # (the floor mirrors the lamps itself)
			o.shadow_enabled = false
			o.light_energy = 0.0
			add_child(o)
			_spots.append([o, -1])
			continue
		var s := SpotLight3D.new()
		s.rotation_degrees.x = -90
		s.spot_attenuation = float(Config.value("d37_light", "fall")) if soft else 0.6
		s.spot_angle_attenuation = float(Config.value("d37_light", "edge")) if soft else 9.0
		s.shadow_enabled = false
		s.light_energy = 0.0
		add_child(s)
		_spots.append([s, -1])


func _many(mesh: Mesh) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.use_colors = true
	m.multimesh.mesh = mesh
	m.multimesh.instance_count = lamps.size()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## How strong the painted pool of lamp `i` is (its real light takes over near him).
func _paint(i: int, k: float) -> void:
	_glow[i] = k
	var c: Color = lamps[i]["color"]
	var on := 1.0 if lamps[i]["on"] else 0.0
	_pools.multimesh.set_instance_color(i, Color(c, k * on))
	_cones.multimesh.set_instance_color(i, Color(c, on))


## The real lights go to the lamps nearest to `p`; they fade over.
func step_lights(p: Vector3, delta: float) -> void:
	var lamp := _f("lamp") if town or not _soft() else float(Config.value("d37_light", "palace_lamp"))
	var dim := 1.0 if town or not _soft() else float(Config.value("d37_light", "palace_inside"))
	var near: Array = []
	for i in lamps.size():
		var l: Dictionary = lamps[i]
		if not l["on"]:
			continue
		var d := (l["at"] as Vector3).distance_to(p) + (14.0 if absf(l["level"] * H - p.y) > 3.0 and l["at"].y - l["level"] * H < H else 0.0)
		if d < 34.0:
			near.append([d, i])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	near.resize(mini(near.size(), _spots.size()))
	var want := {}
	for e: Array in near:
		want[e[1]] = true
	for s: Array in _spots:
		if s[1] >= 0 and want.has(s[1]):
			want.erase(s[1])
	for s: Array in _spots:
		var light: Light3D = s[0]
		var keep: bool = s[1] >= 0 and lamps[s[1]]["on"] and near.any(func(e: Array) -> bool: return e[1] == s[1])
		if keep:
			var full: float = lamp * (dim if lamps[s[1]]["house"] >= 0 else 1.0) * (lamps[s[1]]["at"].y - lamps[s[1]]["level"] * H) / 3.5
			light.light_energy = move_toward(light.light_energy, full, delta * full * 2.5)
			_paint(s[1], 1.0 - light.light_energy / full)
			continue
		if s[1] >= 0:
			var most := lamp * (dim if lamps[s[1]]["house"] >= 0 else 1.0)
			light.light_energy = move_toward(light.light_energy, 0.0, delta * most * 4.0)
			_paint(s[1], clampf(1.0 - light.light_energy / most, 0.0, 1.0))
			if light.light_energy > 0.0:
				continue
			s[1] = -1
		if not want.is_empty():
			var i: int = want.keys()[0]
			want.erase(i)
			s[1] = i
			var l: Dictionary = lamps[i]
			var high: float = l["at"].y - l["level"] * H
			light.position = l["at"]
			if light is OmniLight3D:
				light.omni_range = high + (0.6 if l["level"] > 0 else 1.0) * float(l["r"]) * _wide(l)
				if l["level"] > 0:
					light.omni_range = minf(light.omni_range, high + H - 0.2)      # (not through the floor)
				light.light_color = l["color"]
				continue
			light.spot_angle = rad_to_deg(atan(l["r"] * _wide(l) / high))
			light.spot_range = maxf(high * 1.7 + 1.0, Vector2(high, l["r"] * _wide(l)).length() * float(Config.value("d37_light", "range")) if _soft() else 0.0)
			light.light_color = l["color"]


## 1 = in a pool of light.
func light_at(p: Vector3) -> float:
	var k := 0.0
	for l: Dictionary in lamps:
		if l["on"] and absf(l["level"] * H - p.y) < 1.6:
			var d := Vector2(p.x - l["at"].x, p.z - l["at"].z).length()
			if d < l["r"] + 0.2:
				k = maxf(k, 1.0 - smoothstep(l["r"] - 0.25, l["r"] + 0.15, d))
	return k


func _moon() -> void:
	var low := D19Detail.low()
	var m := DirectionalLight3D.new()
	add_child(m)
	m.basis = Basis.looking_at(Vector3(1.0, -1.05, 0.45).normalized())
	m.light_color = Color(0.4, 0.54, 1.0)
	m.light_energy = _f("moon")
	if low:
		m.light_cull_mask = 4
	else:
		m.shadow_enabled = true
		m.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		m.directional_shadow_max_distance = _f("moon_shadow")
		m.shadow_blur = 0.5
	rim = DirectionalLight3D.new()
	rim.light_color = Color(0.62, 0.72, 1.0)
	rim.light_energy = D22Hall._f("rim")
	rim.light_cull_mask = 2
	add_child(rim)


func shape_light(who: Node) -> void:
	for n: Node in who.find_children("*", "GeometryInstance3D", true, false):
		if (n as GeometryInstance3D).layers != 0:
			(n as GeometryInstance3D).layers |= 2


func air() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.016, 0.024, 0.05)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.46, 0.54, 0.76)
	e.ambient_light_energy = _f("dark") * _f("brightness")
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = _f("brightness")
	e.fog_enabled = true
	e.fog_light_color = Color(0.05, 0.075, 0.14)
	e.fog_density = 0.004
	if not D19Detail.low():
		e.glow_enabled = true
		e.glow_intensity = 0.6
		e.glow_bloom = 0.04
	D39Grade.look(e, "palace")
	return e
