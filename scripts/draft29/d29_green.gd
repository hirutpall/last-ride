class_name D29Green
extends Node3D
## Draft 30: all trees of Gauhati, in squares (before: a node for each of them from the start). Far: pictures that turn to the camera,
## 256 m of the town in one drawing (`flush`). Near him: the real models, made when he comes near a square of 64 m and taken away
## behind him (`stream`). Trees with a stem one cannot walk through: `in_chunk` (D29City puts them into the solids of its squares).
## Numbers: [d27_street] tree_near, tree_far, leaf_tints, far_light; [d29_look] leaves; [d29_city] tree_pictures (metres they are seen).

const CELL := 64.0
const MID := Vector3(0, 4.3, 0)

var many := 0
var _all: Array = []            # [Transform3D, tint]
var _cells := {}                # Vector2i (64 m) -> numbers of trees
var _chunks := {}               # Vector2i (128 m) -> places of stems
var _there := {}                # Vector2i -> Node3D
var _leaves: Array = []
var _far := 85.0
var _near := 0.0


func add(t: Transform3D, tint: int, stem := true) -> void:
	_all.append([t, tint])
	if stem:
		var k := Vector2i(floori(t.origin.x / 128.0), floori(t.origin.z / 128.0))
		if not _chunks.has(k):
			_chunks[k] = PackedVector3Array()
		_chunks[k].append(t.origin)


func stand(p: Vector3, small := false, stem := true) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = hash(Vector2(snappedf(p.x, 0.01), snappedf(p.z, 0.01)))
	var span: Array = Config.value("d27_street", "tree_small" if small else "tree_size")
	var big := own.randf_range(span[0], span[1])
	add(Transform3D(Basis(Vector3.UP, own.randf() * TAU).scaled(Vector3(big, big * own.randf_range(0.9, 1.15), big)), p), own.randi() % 3, stem)


func in_chunk(k: Vector2i) -> PackedVector3Array:
	return _chunks.get(k, PackedVector3Array())


func flush() -> void:
	many = _all.size()
	_near = D27Trees._pair("tree_near")
	_far = D27Trees._pair("tree_far")
	var k := float(D29Look.v("leaves")) if D29Look.on() else 1.0
	var tints: Array = Config.value("d27_street", "leaf_tints")
	for t: Color in tints:
		var m := D27Real.look("tree_leaves").duplicate() as StandardMaterial3D
		m.albedo_color = Color(m.albedo_color.r * t.r, m.albedo_color.g * t.g, m.albedo_color.b * t.b)
		if m.backlight_enabled and D29Look.on():
			m.albedo_color = Color(m.albedo_color.r * k * 0.92, m.albedo_color.g * k, m.albedo_color.b * k)
			m.backlight = m.backlight * k * 0.9
		_leaves.append(m)
	for i in many:
		var o: Vector3 = _all[i][0].origin
		var c := Vector2i(floori(o.x / CELL), floori(o.z / CELL))
		if not _cells.has(c):
			_cells[c] = PackedInt32Array()
		_cells[c].append(i)
	pictures(_all, "FarTrees", _far)


## `rows` = [Transform3D, tint] as pictures; those nearer than `from` hide.
func pictures(rows: Array, name_: String, from := 0.0) -> void:
	var tints: Array = Config.value("d27_street", "leaf_tints")
	var base: Color = D27Real.v("leaf_tint")
	var by := {}
	for r: Array in rows:
		var o: Vector3 = r[0].origin
		var c := Vector2i(floori(o.x / 256.0), floori(o.z / 256.0))
		if not by.has(c):
			by[c] = []
		by[c].append(r)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.center_offset = Vector3(0, 0.5 - 0.1 / 11.9, 0)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d27_far_tree.gdshader")
	m.set_shader_parameter("picture", D27Real.picture("tree_far"))
	m.set_shader_parameter("from", from)
	m.set_shader_parameter("middle", MID)
	m.set_shader_parameter("light", float(Config.value("d27_street", "far_light")) * (float(D29Look.v("leaves")) if D29Look.on() else 1.0))
	for c: Vector2i in by:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = quad
		mm.instance_count = by[c].size()
		var i := 0
		for r: Array in by[c]:
			var t: Color = tints[int(r[1]) % tints.size()]
			mm.set_instance_transform(i, r[0])
			mm.set_instance_color(i, Color(t.r * base.r, t.g * base.g, t.b * base.b).srgb_to_linear())
			i += 1
		var mi := MultiMeshInstance3D.new()
		mi.name = "%s_%d_%d" % [name_, c.x, c.y]
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 14.0
		mi.visibility_range_end = D29City.pair("tree_pictures") if from > 0.0 else 0.0
		add_child(mi)


## One square a call (all: everything that is missing).
func stream(at: Vector2, all := false) -> void:
	var r := _far + 12.0
	for c: Vector2i in _there.keys():
		if _off(c, at) > r + 40.0:
			(_there[c] as Node3D).queue_free()
			_there.erase(c)
			break
	var here := Vector2i((at / CELL).floor())
	var n := ceili(r / CELL)
	var best := Vector2i.ZERO
	var least := r
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			var c := here + Vector2i(x, z)
			if _cells.has(c) and not _there.has(c):
				var d := _off(c, at)
				if all and d < r:
					_make(c)
				elif d < least:
					least = d
					best = c
	if least < r and not all:
		_make(best)


static func _off(c: Vector2i, at: Vector2) -> float:
	var a := Vector2(c) * CELL
	return at.distance_to(at.clamp(a, a + Vector2.ONE * CELL))


func _make(c: Vector2i) -> void:
	var h := Node3D.new()
	h.name = "Trees_%d_%d" % [c.x, c.y]
	h.add_to_group("d27_kit")
	var box := AABB(MID - Vector3(6, 4.4, 6), Vector3(12, 8.8, 12))
	for i: int in _cells[c]:
		for step: Array in [["tree", 0.0, _near], ["tree_low", _near, _far]]:
			if step[2] <= step[1]:
				continue
			for p: String in ["wood", "leaves"]:
				var mi := MeshInstance3D.new()
				mi.mesh = load(D27Real.PARTS + "%s_%s.res" % [step[0], p])
				mi.material_override = D27Real.look("tree" if step[0] == "tree" else "parked_tree") if p == "wood" else _leaves[int(_all[i][1]) % _leaves.size()]
				mi.transform = _all[i][0]
				mi.custom_aabb = box
				mi.visibility_range_begin = step[1]
				mi.visibility_range_end = step[2]
				if step[0] == "tree_low" and _near > 0.0:
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				h.add_child(mi)
	add_child(h)
	_there[c] = h
