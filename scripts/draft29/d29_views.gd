class_name D29Views
extends Node3D
## Draft 29.4: the two views over the city.
##   Sarania Hill   `_hill` the slopes (heights in the plan: "hill"; D29Plan.hill_at), `_way` the road that winds up, `_top` the lawn with
##                  the Gandhi Mandap (two storeys, brick and white, a pointed porch, a white fluted dome), `_mast` a great gamosa on a mast of 97 m
##   Belle View Point   M.G. Road climbs round Kharghuli Hill, the river far below ("belle" of the plan: heights, and `rows` along the road):
##                  `_belle` honeycomb stone wall towards the hill, thick black and white parapet towards the river, the big tree in the bend,
##                  scooters and people on the shoulder; `_jungle` the slopes. After the street as it is there (only looked at).
## After photos on Wikimedia Commons (only looked at) and the measures in the news. Left out: the statue and every portrait.
## Draft 33: the gamosa took the place of the national flag. It only flies there: no damage, no words on it. Numbers and switches: [d29_views].

var pl: D29Places
var g: D29Shapes
var _rng := RandomNumberGenerator.new()
var hill_mid := Vector3.ZERO
var rows: Array = []      # along M.G. Road on Kharghuli Hill: [x, height, z, nx, nz (towards the hill), height of the stone wall]


static func v_(key: String) -> float:
	return float(Config.value("d29_views", key))


static func on(key: String) -> bool:
	return Config.has_value("d29_views", key) and bool(Config.value("d29_views", key))


func build(p: D29Places) -> void:
	pl = p
	_rng.seed = 319
	var t := Time.get_ticks_msec()
	if D29Plan.d.has("hill"):
		var h: Dictionary = D29Plan.d["hill"]
		hill_mid = Vector3(h["c"][0], h["top"], h["c"][1])
		_hill(h, "SaraniaHill")
		_way(_roads(true), Color(0.8, 0.79, 0.75, D24Boxes.ROOF), "yellow")
		_gate()
		if on("mandap"):
			_top(float(h["ring"]))
		if on("flag"):
			_mast()
		_wood(h)
	if D29Plan.d.has("belle"):
		rows = D29Plan.d["belle"]["rows"]
		_hill(D29Plan.d["belle"], "KharghuliHill")
		_way(_roads(false), Color(0.74, 0.7, 0.56, D24Boxes.ROOF), "white")
		if on("belle"):
			_belle()
		_jungle()
	print("[D29Views] Sarania Hill and Belle View Point in %d ms (d29_views.gd; [d29_views])" % (Time.get_ticks_msec() - t))


## The roads of Sarania Hill, or those of Kharghuli Hill.
static func _roads(sarania: bool) -> Array:
	return D29Plan.d["roads"].filter(func(r: Dictionary) -> bool: return r["k"] == "hill" and (r["name"] == "Gandhi Mandap Road") == sarania)


func _text(s: String, at: Transform3D, size: float, c: Color) -> void:
	var l := Label3D.new()
	l.text = s
	l.font_size = 96
	l.pixel_size = size / 96.0
	l.modulate = c
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.transform = at
	l.visibility_range_end = 160.0
	add_child(l)


# --- the hill ------------------------------------------------------------------------------------------------------------------

func _hill(h: Dictionary, name_: String) -> void:
	var nx := int(h["nx"])
	var nz := int(h["nz"])
	var st := float(h["step"])
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	v.resize(nx * nz)
	n.resize(nx * nz)
	var y := func(x: int, z: int) -> float: return float(h["h"][clampi(z, 0, nz - 1) * nx + clampi(x, 0, nx - 1)]) / 100.0
	for z in nz:
		for x in nx:
			var up: float = y.call(x, z)
			v[z * nx + x] = Vector3(h["x0"] + x * st, up if up > 0.05 else -0.4, h["z0"] + z * st)
			n[z * nx + x] = Vector3(y.call(x - 1, z) - y.call(x + 1, z), 2.0 * st, y.call(x, z - 1) - y.call(x, z + 1)).normalized()
	var idx := PackedInt32Array()
	var faces := PackedVector3Array()
	for z in nz - 1:
		for x in nx - 1:
			var q := [z * nx + x, z * nx + x + 1, z * nx + nx + x + 1, z * nx + nx + x]
			if maxf(maxf(v[q[0]].y, v[q[1]].y), maxf(v[q[2]].y, v[q[3]].y)) <= 0.0:
				continue
			for k: int in [0, 1, 2, 0, 2, 3]:
				idx.append(q[k])
				faces.append(v[q[k]])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var m := MeshInstance3D.new()
	m.name = name_
	m.mesh = am
	m.material_override = (pl.city.get_node("Ground") as MeshInstance3D).material_override
	add_child(m)
	pl.city.solid_faces(faces)


func _way(all: Array, rim: Color, top: String) -> void:
	g = pl.shapes().paints({"tar": Color(0.17, 0.168, 0.165, D29Look.TAR), "line": Color(0.72, 0.71, 0.66, 1), "rim": rim})
	var hard := D29Shapes.new().paints({"a": Color.WHITE})
	for i in all.size():
		var pts := D29Plan.line(all[i])
		var half := float(all[i]["w"]) / 2
		var lift := Vector3.UP * (0.05 + 0.012 * i)
		var side: Array = []
		for k in pts.size():
			var t := (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]) * Vector3(1, 0, 1)
			side.append(t.normalized().cross(Vector3.UP))      # (to the right)
		for k in range(1, pts.size()):
			var a := pts[k - 1] + lift
			var b := pts[k] + lift
			var s: Vector3 = side[k - 1]
			var t: Vector3 = side[k]
			g.quad("tar", a - s * half, a + s * half, b + t * half, b - t * half)
			hard.quad("a", a - s * (half + 1.2), a + s * (half + 1.2), b + t * (half + 1.2), b - t * (half + 1.2))
			for e: float in [-half + 0.25, half - 0.35]:
				g.quad("line", a + s * e + Vector3.UP * 0.015, a + s * (e + 0.1) + Vector3.UP * 0.015, b + t * (e + 0.1) + Vector3.UP * 0.015, b + t * e + Vector3.UP * 0.015)
			if rows.size() and all[i]["name"] == "MG Road":      # (a line in the middle)
				g.quad("line", a - s * 0.06 + Vector3.UP * 0.015, a + s * 0.06 + Vector3.UP * 0.015, b + t * 0.06 + Vector3.UP * 0.015, b - t * 0.06 + Vector3.UP * 0.015)
			var m := (a + b) / 2
			if m.y < 0.6:
				continue
			for q: float in [-1.0, 1.0]:      # towards the valley a low wall, towards the hill a gutter
				var o := m + (s + t).normalized() * q * (half + 0.45)
				var out := m + (s + t).normalized() * q * 11.0
				if D29Plan.hill_at(out.x, out.z) > m.y + 0.4 or all.any(func(r: Dictionary) -> bool: return r != all[i] and _to(o, r) < half + 0.8):
					continue
				if on("belle") and all[i]["name"] == "MG Road" and _in_view(m) and m.z < -840.0:
					continue
				if i > 0 and Vector2(out.x - hill_mid.x, out.z - hill_mid.z).length() < 34.0:
					continue
				var way := (b - a).normalized()
				var bas := Basis(way, way.cross((s + t).normalized()).abs(), (s + t).normalized())
				g.box("rim", Vector3(a.distance_to(b) + 0.25, 0.75, 0.3), o + Vector3.UP * 0.35, bas)
				g.box("dark" if k % 2 else top, Vector3(a.distance_to(b) + 0.25, 0.1, 0.34), o + Vector3.UP * 0.76, bas)
				pl.city.solid(Vector3(a.distance_to(b) + 0.3, 1.0, 0.3), o + Vector3.UP * 0.5, bas)
	pl.city.solid_faces(hard.faces())
	var m := g.node(0.0, false)
	m.name = "HillRoads"
	add_child(m)


## The gate at the foot of Sarania Hill: dark brick, the name over the road.
func _gate() -> void:
	g = pl.shapes()
	var first := D29Plan.line(_roads(true)[0])
	var at := first[mini(6, first.size() - 2)]
	var z := (first[4] - first[7]).normalized()
	var f := Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), at)
	g.frame = f
	for s: float in [-1.0, 1.0]:
		g.block("brick", Vector3(1.3, 5.0, 1.3), Vector3(s * 4.9, 2.5, 0))
		g.block("stone", Vector3(1.6, 0.3, 1.6), Vector3(s * 4.9, 5.1, 0))
		pl.hard(f, Vector3(1.3, 5.0, 1.3), Vector3(s * 4.9, 2.5, 0))
	g.block("brick", Vector3(11.4, 1.3, 0.8), Vector3(0, 5.6, 0))
	g.block("stone", Vector3(11.8, 0.2, 1.1), Vector3(0, 6.35, 0))
	g.tri("brick", Vector3(-2.6, 6.4, 0.3), Vector3(2.6, 6.4, 0.3), Vector3(0, 7.5, 0.3))
	g.tri("brick", Vector3(2.6, 6.4, -0.3), Vector3(-2.6, 6.4, -0.3), Vector3(0, 7.5, -0.3))
	g.frame = Transform3D()
	_text(str(Config.value("d29_views", "gate")), f * Transform3D(Basis(), Vector3(0, 5.6, 0.42)), 0.95, Color(0.95, 0.9, 0.75))
	var m := g.node(500.0, false)
	m.name = "HillGate"
	add_child(m)


static func _to(p: Vector3, r: Dictionary) -> float:
	var least := INF
	var pts := D29Plan.line(r)
	for i in range(1, pts.size()):
		least = minf(least, Geometry3D.get_closest_point_to_segment(p, pts[i - 1], pts[i]).distance_to(p))
	return least


func _top(ring: float) -> void:
	g = pl.shapes().paints({"brick": Color(0.58, 0.29, 0.2, D24Boxes.BRICK), "wall": Color(0.88, 0.87, 0.83, D24Boxes.ROOF), "glass": Color(0.16, 0.19, 0.2, D29Look.GLASS), "shade": Color(0.36, 0.35, 0.33, 1)})
	var f := Transform3D(Basis(Vector3.UP, deg_to_rad(v_("mandap_turn"))), hill_mid) * Transform3D(Basis(), Vector3(0, 0, -6.0))
	g.frame = f
	var w := 28.0
	var d := 19.0
	g.block("wall", Vector3(w + 1.2, 0.9, d + 1.2), Vector3(0, 0.45, 0))
	g.block("wall", Vector3(w, 4.6, d), Vector3(0, 3.2, 0))
	g.block("shade", Vector3(w - 4.0, 3.2, d - 4.0), Vector3(0, 7.6, 0))      # above: rooms behind an open gallery
	g.block("wall", Vector3(w + 1.6, 1.3, d + 1.6), Vector3(0, 5.75, 0))
	g.block("wall", Vector3(w + 2.2, 0.35, d + 2.2), Vector3(0, 9.35, 0))
	g.block("brick", Vector3(w + 1.5, 1.35, d + 1.5), Vector3(0, 10.2, 0))
	g.block("wall", Vector3(w + 2.0, 0.28, d + 2.0), Vector3(0, 11.0, 0))
	for e: Array in [[w, d, 0.0], [d, w, PI / 2], [w, d, PI], [d, w, -PI / 2]]:
		var b := Basis(Vector3.UP, e[2])
		var half: float = e[1] / 2
		var n := roundi(float(e[0]) / 2.3)
		for i in n:                      # below: brick piers, tall white windows between them
			var x: float = -e[0] / 2 + e[0] * (i + 0.5) / n
			if e[2] == 0.0 and absf(x) < 4.6:
				continue
			g.block("wall", Vector3(1.0, 3.5, 0.1), b * Vector3(x, 3.1, half + 0.02), e[2])
			g.block("glass", Vector3(0.8, 1.5, 0.12), b * Vector3(x, 3.6, half + 0.04), e[2])
			g.block("wall", Vector3(0.06, 3.4, 0.16), b * Vector3(x, 3.1, half + 0.06), e[2])
		for i in n + 1:
			var x: float = -e[0] / 2 + e[0] * i / n
			if e[2] == 0.0 and absf(x) < 4.4:
				continue
			g.block("brick", Vector3(1.15, 4.0, 0.42), b * Vector3(x, 2.9, half + 0.18), e[2])
		g.block("brick", Vector3(e[0] + 0.6, 0.5, 0.5), b * Vector3(0, 5.0, half + 0.2), e[2])
		var m := roundi(float(e[0]) / 4.6)
		for i in m + 1:                  # above: round white pillars
			g.post("wall", 0.42, 3.0, b * Vector3(-e[0] / 2 + 0.3 + (e[0] - 0.6) * i / m, 6.4, half + 0.2), 12)
		for i in m:                      # the band with its panels of open brickwork
			var c := b * Vector3(-e[0] / 2 + e[0] * (i + 0.5) / m, 10.2, half + 0.78)
			g.block("wall", Vector3(2.5, 0.62, 0.06), c, e[2])
			for k in 6:
				g.block("glass", Vector3(0.24, 0.15, 0.09), c + b * Vector3(-0.95 + k * 0.38, 0.13 if k % 2 else -0.13, 0), e[2])
			var win := b * Vector3(-e[0] / 2 + e[0] * (i + 0.5) / m, 7.7, half - 1.96)
			g.block("glass", Vector3(1.2, 1.7, 0.1), win, e[2])
	# The porch: brick, a white pointed arch, a dark one in it.
	g.block("brick", Vector3(9.0, 6.6, 2.6), Vector3(0, 3.7, d / 2 + 1.0))
	for q: Array in [["wall", 4.1, 5.8, 2.33], ["brick", 3.0, 4.9, 2.36], ["glass", 2.2, 4.2, 2.39]]:
		var line := PackedVector2Array()
		for k in 9:                      # (two circles that meet in a point)
			var t := k / 8.0
			line.append(Vector2(q[1] * cos(t * PI / 2.0) * (1.0 - 0.12 * t), 1.2 + (float(q[2]) - 1.2) * pow(sin(t * PI / 2.0), 0.8)))
		var zed: float = d / 2 + q[3]
		for s: float in [1.0, -1.0]:
			g.quad(q[0], Vector3(0, 0.9, zed), Vector3(s * line[0].x, 0.9, zed), Vector3(s * line[0].x, line[0].y, zed), Vector3(0, line[0].y, zed), true)
			for k in range(1, 9):
				g.quad(q[0], Vector3(0, line[k - 1].y, zed), Vector3(s * line[k - 1].x, line[k - 1].y, zed), Vector3(s * line[k].x, line[k].y, zed), Vector3(0, line[k].y, zed), true)
	for k in 5:
		g.block("stone", Vector3(5.6, 0.18, 0.4), Vector3(0, 0.81 - k * 0.18, d / 2 + 2.6 + k * 0.38))
	# The dome: white, fluted, a pointed top of rings.
	g.post("wall", 5.4, 0.7, Vector3(0, 11.1, 0), 24)
	var seg := 48
	var shape := [[4.7, 11.8], [4.9, 12.8], [4.75, 14.0], [4.2, 15.4], [3.3, 16.7], [2.2, 17.8], [1.2, 18.5]]
	for k in range(1, shape.size()):
		for j in seg:
			var a := TAU * j / seg
			var b := TAU * (j + 1) / seg
			var r0: float = 1.0 if j % 2 else 0.955
			var r1: float = 0.955 if j % 2 else 1.0
			var o := func(t: float, q: Array, r: float) -> Vector3: return Vector3(sin(t) * q[0] * r, q[1], cos(t) * q[0] * r)
			g.quad("wall", o.call(a, shape[k - 1], r0), o.call(b, shape[k - 1], r1), o.call(b, shape[k], r1), o.call(a, shape[k], r0))
	g.turned("wall", Vector3(0, 18.4, 0), [[1.6, 0.0], [1.7, 0.25], [1.1, 0.5], [1.25, 0.8], [0.8, 1.1], [0.85, 1.4], [0.4, 1.7], [0.35, 2.2], [0.0, 3.0]], 14)
	pl.hard(f, Vector3(w + 1.4, 20.0, d + 1.4), Vector3(0, 10, 0))
	pl.hard(f, Vector3(9.0, 20.0, 2.8), Vector3(0, 10, d / 2 + 1.0))
	pl.hard(f, Vector3(5.6, 0.5, 2.2), Vector3(0, 0.25, d / 2 + 3.4))
	# The lawn: hedges, flowers, benches; round the ring road a railing with a view.
	g.frame = Transform3D(Basis(), hill_mid)
	for i in 40:
		var a := TAU * i / 40
		if i % 10 < 2:
			continue
		var p := Vector3(cos(a), 0, sin(a)) * (ring - 4.6)
		g.block("leaf", Vector3(4.2, 0.6, 0.6), p + Vector3.UP * 0.35, -a + PI / 2)
		g.block(["fresh", "yellow", "pink", "white"][i % 4], Vector3(3.6, 0.14, 0.3), p + Vector3.UP * 0.68, -a + PI / 2)
	var road: Dictionary = _roads(true)[0]
	for i in 72:
		var a := TAU * (i + 0.5) / 72
		var p := Vector3(cos(a), 0, sin(a)) * (ring + 10.5)
		var at := hill_mid + p
		if _to(at, road) < 8.0 or D29Plan.hill_at(at.x, at.z) < hill_mid.y - 1.2:
			continue
		var y := D29Plan.hill_at(at.x, at.z) - hill_mid.y
		var l := TAU * (ring + 10.5) / 72
		g.block("stone", Vector3(l + 0.1, 0.5, 0.3), p + Vector3.UP * (y + 0.2), -a + PI / 2)
		for q: float in [0.75, 1.1]:
			g.block("steel", Vector3(l, 0.05, 0.05), p + Vector3.UP * (y + q), -a + PI / 2)
		g.block("steel", Vector3(0.07, 0.8, 0.07), p + Vector3.UP * (y + 0.8), -a + PI / 2)
		pl.city.solid(Vector3(l + 0.1, 1.2, 0.3), at + Vector3.UP * (y + 0.6), Basis(Vector3.UP, -a + PI / 2))
		var inn := Vector3(cos(a), 0, sin(a)) * (ring + 7.4)
		if i % 6 == 0:
			g.block("wood", Vector3(1.9, 0.08, 0.5), inn + Vector3.UP * 0.48, -a + PI / 2)
			g.block("stone", Vector3(1.5, 0.44, 0.35), inn + Vector3.UP * 0.22, -a + PI / 2)
			pl.city.solid(Vector3(1.9, 0.5, 0.5), hill_mid + inn + Vector3.UP * 0.25, Basis(Vector3.UP, -a + PI / 2))
		elif i % 2:
			pl.stands.append([hill_mid + Vector3(cos(a), 0, sin(a)) * (ring + 9.6), Vector3(cos(a), 0, sin(a)), "phone" if i % 3 == 0 else "stand"])
	for i in 6:
		pl.stands.append([hill_mid + Vector3(-9.0 + i * 3.4, 0, 14.0 + (i % 3) * 2.0), Vector3(0.3 * (i % 3 - 1), 0, -1), "stand" if i % 2 else "phone"])
	g.frame = Transform3D()
	var m := g.node(700.0)
	m.name = "GandhiMandap"
	add_child(m)
	pl.spots["mandap"] = hill_mid + Vector3(0, 0.1, 26.0)
	pl.parked.append([hill_mid + Vector3(ring + 5.0, 0.06, 0), 0.0, "auto"])
	pl.parked.append([hill_mid + Vector3(ring + 5.0, 0.06, 6), 0.0, "motorbike"])


func _mast() -> void:
	g = pl.shapes()
	var at := hill_mid + Vector3(21.0, 0, 13.0)
	var high := v_("mast")
	g.frame = Transform3D(Basis(), at)
	for k in 3:
		g.post("stone", 3.2 - k * 0.7, 0.4, Vector3(0, k * 0.4, 0), 24)
	g.post("steel", 0.95, high * 0.5, Vector3(0, 1.0, 0), 14, 0.62)
	g.post("steel", 0.62, high * 0.5, Vector3(0, 1.0 + high * 0.5, 0), 14, 0.3)
	g.ball("gold", 0.6, g.frame * Vector3(0, high + 1.4, 0), 12)
	var m := g.node(0.0, false)
	m.name = "Mast"
	add_child(m)
	pl.city.solid(Vector3(1.8, high, 1.8), at + Vector3.UP * high / 2)
	pl.city.solid(Vector3(4.6, 0.8, 4.6), at + Vector3.UP * 0.4)
	var size: Array = Config.value("d29_views", "flag_size")
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Z
	q.size = Vector2(size[0], size[1])
	q.subdivide_width = 23 if D19Detail.low() else 39
	q.subdivide_depth = 7 if D19Detail.low() else 13
	q.center_offset = Vector3(float(size[0]) / 2 + 0.5, -float(size[1]) / 2, 0)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/d29_gamosa.gdshader")
	mat.set_shader_parameter("size", Vector2(size[0], size[1]))
	var c := MeshInstance3D.new()
	c.name = "Gamosa"
	c.mesh = q
	c.material_override = mat
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.extra_cull_margin = 5.0
	c.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(v_("wind"))), at + Vector3.UP * (high + 0.4))
	add_child(c)


## The forest on the slopes: real trees beside the road, pictures of trees further off, palms and bananas below.
func _wood(h: Dictionary) -> void:
	var line := D29Plan.line(_roads(true)[0])
	var many := int(D29City.pair("hill_trees"))
	var far: Array = []
	for i in many * 3:
		if far.size() >= many:
			break
		var a := _rng.randf() * TAU
		var q := sqrt(_rng.randf_range(0.075, 0.95))
		var p := Vector3(hill_mid.x + cos(a) * q * float(h["r"][0]), 0, hill_mid.z + sin(a) * q * float(h["r"][1]))
		p.y = D29Plan.hill_at(p.x, p.z) - 0.25
		if p.y < 0.6:      # (Draft 30: the real hill is no ellipse)
			continue
		var off := INF
		for k in line.size():
			off = minf(off, Vector2(line[k].x - p.x, line[k].z - p.z).length())
		if off < 8.0 or Vector2(p.x - hill_mid.x, p.z - hill_mid.z).length() < float(h["ring"]) + 14.0:
			continue
		if off < 17.0 and _rng.randf() < v_("near_trees"):
			pl.city.tree_at(p, _rng.randf_range(0.75, 1.15))
		elif off > 13.0:
			far.append(p)
		elif _rng.randf() < 0.5:
			pl.city.bananas.append(Transform3D(Basis(Vector3.UP, a * 7.0).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.3)), p))
	pl.city.far_trees(far, "HillTrees", _rng)


# --- Belle View Point ------------------------------------------------------------------------------------------------------------------

const WALL := 4.9       # metres from the middle of the road to the stone wall
const RAIL := 5.15      # ... to the parapet over the river


static func _in_view(p: Vector3) -> bool:
	return p.x > 985.0 and p.x < 1130.0


## A point beside row `u` (with fractions): `off` metres towards the hill (minus: towards the river), `up` above the road.
func _by(u: float, off: float, up := 0.0) -> Vector3:
	var i := clampi(int(u), 0, rows.size() - 2)
	var a: Array = rows[i]
	var b: Array = rows[i + 1]
	var t := u - i
	var n := Vector2(lerpf(a[3], b[3], t), lerpf(a[4], b[4], t)).normalized()
	return Vector3(lerpf(a[0], b[0], t) + n.x * off, lerpf(a[1], b[1], t) + up, lerpf(a[2], b[2], t) + n.y * off)


func _high(u: float) -> float:
	var i := clampi(int(u), 0, rows.size() - 2)
	return lerpf(rows[i][5], rows[i + 1][5], u - i)


func _out(u: float) -> Vector3:      # (towards the river)
	return (_by(u, -1.0) - _by(u, 0.0)).normalized()


## The row beside x.
func _at(x: float) -> float:
	for i in rows.size() - 1:
		if rows[i][2] < -840.0 and (float(rows[i][0]) - x) * (float(rows[i + 1][0]) - x) <= 0.0:
			return i + (x - float(rows[i][0])) / (float(rows[i + 1][0]) - float(rows[i][0]))
	return 0.0


func _belle() -> void:
	var from := _at(985.0)
	var to := _at(1159.0)
	var hard := D29Shapes.new().paints({"a": Color.WHITE})
	# The stone wall: plaster with stones set in it like a honeycomb, holes for the water, a coping; before it a drain and a kerb.
	g = pl.shapes().paints({"face": Color(0.6, 0.57, 0.43, D24Boxes.ROOF), "ridge": Color(0.78, 0.75, 0.6, D24Boxes.ROOF), "seam": Color(0.43, 0.41, 0.31, 1), "cope": Color(0.68, 0.66, 0.57, D24Boxes.ROOF), "drain": Color(0.12, 0.12, 0.11, 1)})
	var u := from
	while u < to:
		var v := minf(u + 0.25, to)
		var a := _by(u, WALL, -0.4)
		var b := _by(v, WALL, -0.4)
		var c := _by(v, WALL + 0.25, _high(v))
		var d := _by(u, WALL + 0.25, _high(u))
		g.quad("face", b, a, d, c, true)
		g.quad("cope", _by(v, WALL + 0.2, _high(v) + 0.1), _by(u, WALL + 0.2, _high(u) + 0.1), _by(u, WALL + 0.75, _high(u) + 0.1), _by(v, WALL + 0.75, _high(v) + 0.1), true)
		g.quad("cope", _by(v, WALL + 0.18, _high(v) - 0.12), _by(u, WALL + 0.18, _high(u) - 0.12), _by(u, WALL + 0.2, _high(u) + 0.1), _by(v, WALL + 0.2, _high(v) + 0.1), true)
		g.quad("drain", _by(v, 4.05, 0.03), _by(u, 4.05, 0.03), _by(u, WALL, 0.03), _by(v, WALL, 0.03), true)
		hard.quad("a", a, b, c, d, true)
		u = v
	var s := 0.0
	var k := 0
	while from + s < to - 0.3:      # (a row is 4 m)
		var a := _by(from + s, 3.85, 0.13)
		var b := _by(from + s + 0.25, 3.85, 0.13)
		g.bar("dark" if k % 2 else "white", a, b, 0.32, 0.3)
		s += 0.25
		k += 1
	var walls := g.node(300.0)
	walls.name = "StoneWall"
	add_child(walls)
	g = pl.shapes().paints({"ridge": Color(0.74, 0.71, 0.56, D24Boxes.ROOF), "seam": Color(0.4, 0.38, 0.29, 1)})
	var cell := 0.62       # half the width of a stone
	var n := int((to - from) * 4.0 / cell)
	var spot := func(i: int, j: int) -> Vector2:      # a corner of the honeycomb: metres along, metres up
		var rnd := hash(Vector2i(i, j))
		return Vector2(i * cell + (rnd % 100 - 50) * 0.0028, j * 0.52 + (0.16 if (i + j) % 2 else -0.16) + ((rnd / 100) % 100 - 50) * 0.0022)
	var line := func(p: Vector2, q: Vector2) -> void:
		var top := minf(_high(from + p.x / 4.0), _high(from + q.x / 4.0)) - 0.15
		if maxf(p.y, q.y) > top or minf(p.y, q.y) < 0.0:
			return
		var put := func(e: Vector2, o: float) -> Vector3: return _by(from + e.x / 4.0, WALL + 0.25 * e.y / maxf(_high(from + e.x / 4.0) + 0.4, 0.5) - o, e.y)
		var w := (q - p).orthogonal().normalized() * 0.055
		g.quad("ridge", put.call(p - w, 0.01), put.call(q - w, 0.01), put.call(q, 0.07), put.call(p, 0.07), true)
		g.quad("seam", put.call(p, 0.07), put.call(q, 0.07), put.call(q + w, 0.01), put.call(p + w, 0.01), true)
	for i in n:
		for j in 11:
			line.call(spot.call(i, j), spot.call(i + 1, j))
			if (i + j) % 2:
				line.call(spot.call(i, j), spot.call(i, j + 1))
		if i % 5 == 2:
			for y: float in [1.4, 3.2]:
				if _high(from + i * cell / 4.0) > y + 0.4:
					g.ball("dark", 0.07, _by(from + i * cell / 4.0, WALL + 0.1, y + (i % 3) * 0.2), 5)
	var comb := g.node(70.0 if D19Detail.low() else 130.0, false)
	comb.name = "Honeycomb"
	add_child(comb)
	_ribbon(from, to, hard)
	pl.city.solid_faces(hard.faces())
	_parapet(_at(985.0), _at(1131.0))
	_shoulder()
	pl.spots["belle"] = _by(_at(1056.0), -4.0, 0.12)


## The slope from the top of the wall up to the hill.
func _ribbon(from: float, to: float, hard: D29Shapes) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var offs := [WALL + 0.5, 8.5, 12.5, 18.5]
	var many := int((to - from) * 2.0)
	var pts: Array = []
	for i in many + 1:
		var u := lerpf(from, to, float(i) / many)
		var end := _by(u, offs[3])
		end.y = D29Plan.hill_at(end.x, end.z) - 0.08
		var line: Array = []
		for k in 4:
			var p := _by(u, offs[k], _high(u))
			p.y = lerpf(p.y, end.y, smoothstep(0.0, 1.0, (offs[k] - offs[0]) / (offs[3] - offs[0])) if k else 0.0)
			line.append(p)
		pts.append(line)
	for i in many:
		for k in 3:
			var q := [pts[i][k], pts[i + 1][k], pts[i + 1][k + 1], pts[i][k + 1]]
			var up: Vector3 = (q[2] - q[0]).cross(q[1] - q[0])
			var turn := up.y < 0.0
			for j: int in ([0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]):
				st.add_vertex(q[j])
			hard.quad("a", q[0], q[1], q[2], q[3], true)
	st.index()
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.name = "WallSlope"
	m.mesh = st.commit()
	m.material_override = (pl.city.get_node("Ground") as MeshInstance3D).material_override
	add_child(m)


## Thick, round, black and white by the metre, on a kerb painted the other way round.
func _parapet(from: float, to: float) -> void:
	g = pl.shapes().paints({"tar2": Color(0.36, 0.34, 0.3, D29Look.TAR)})
	var many := int((to - from) * 4.0)
	for i in many:
		var u := from + i * 0.25
		var a := _by(u, -RAIL)
		var b := _by(u + 0.25, -RAIL)
		var o := (_out(u) + _out(u + 0.25)).normalized()
		g.quad("tar2", _by(u, -3.2, 0.045), _by(u + 0.25, -3.2, 0.045), _by(u + 0.25, -RAIL, 0.045), _by(u, -RAIL, 0.045), true)
		var near := false      # (open where the lane down to the river begins)
		for r: Dictionary in _roads(false):
			near = near or r["name"] != "MG Road" and _to(a, r) < 3.6
		if near:
			continue
		g.bar("white" if i % 2 else "dark", a + Vector3.UP * 0.2, b + Vector3.UP * 0.2, 0.86, 0.44)
		for k in 6:
			var p := PI * k / 6.0
			var q := PI * (k + 1) / 6.0
			var e := Vector3.UP * 0.42
			var one := e - o * cos(p) * 0.34 + Vector3.UP * sin(p) * 0.46
			var two := e - o * cos(q) * 0.34 + Vector3.UP * sin(q) * 0.46
			g.quad("dark" if i % 2 else "white", a + one, b + one, b + two, a + two, true)
		if i % 4 == 0:
			var c := _by(u + 0.5, -RAIL, 0.5)
			var way := (_by(u + 1.0, 0.0) - _by(u, 0.0)).normalized()
			pl.city.solid(Vector3(4.15, 1.0, 0.72), c, Basis(way, way.cross(-o).abs(), way.cross(Vector3.UP)))
	var m := g.node(300.0)
	m.name = "Parapet"
	add_child(m)


## The tree in the bend, lamps, poles with wires, a sign, scooters in a row and those who came for the view.
func _shoulder() -> void:
	g = pl.shapes()
	var big := _by(_at(1034.0), -RAIL - 1.7)
	big.y = D29Plan.hill_at(big.x, big.z) - 0.1
	pl.city.tree_at(big, v_("belle_tree"))
	var last := Vector3.ZERO
	for x: float in [975.0, 1003.0, 1028.0, 1062.0, 1092.0, 1120.0, 1150.0]:
		var p := _by(_at(x), WALL - 0.45 if x > 1000.0 else 5.4)
		g.post("stone", 0.15, 8.6, p, 8, 0.11)
		for h: float in [0.6, 1.4]:
			g.post("dark", 0.165, 0.4, p + Vector3.UP * h, 8)
		var way := _out(_at(x))
		g.bar("steel", p + Vector3.UP * 8.1 - way * 0.8, p + Vector3.UP * 8.1 + way * 0.8, 0.09)
		if last != Vector3.ZERO:
			for q: float in [-0.7, 0.0, 0.7]:
				g.wire("dark", last + Vector3.UP * 8.2 + way * q, p + Vector3.UP * 8.2 + way * q, 0.6, 0.02, 7)
		last = p
	for x: float in [1016.0, 1050.0, 1084.0, 1116.0]:      # lamps over the road
		var u := _at(x)
		var p := _by(u, -RAIL - 0.55)
		g.post("steel", 0.09, 7.4, p, 8, 0.06)
		g.bar("steel", p + Vector3.UP * 7.4, p + Vector3.UP * 7.8 - _out(u) * 1.9, 0.07)
		g.bar("glowing", p + Vector3.UP * 7.76 - _out(u) * 1.7, p + Vector3.UP * 7.82 - _out(u) * 2.3, 0.2, 0.06)
	# The name on a small board, no parking (round, blue and red).
	var u := _at(1046.0)
	var f := Transform3D(Basis(Vector3.UP.cross(-_out(u)), Vector3.UP, -_out(u)), _by(u, -RAIL - 0.75))
	g.frame = f
	for x: float in [-1.5, 1.5]:
		g.post("steel", 0.05, 2.3, Vector3(x, -0.3, 0), 6)
	g.block("green", Vector3(3.5, 0.62, 0.06), Vector3(0, 1.85, 0.05))
	g.frame = Transform3D()
	_text(str(Config.value("d29_views", "belle_sign")), f * Transform3D(Basis(), Vector3(0, 1.85, 0.1)), 0.36, Color(0.96, 0.96, 0.93))
	var kinds := ["scooter", "motorbike", "scooter", "motorbike", "motorbike", "scooter"]
	for i in 11:      # in a row beside the parapet, noses along the road
		var w := _at(1004.0 + i * 8.6 + _rng.randf_range(-1.5, 1.5))
		var out := _out(w)
		var to := (_by(w + 0.2, 0.0) - _by(w, 0.0)).normalized().rotated(Vector3.UP, _rng.randf_range(-0.5, 0.1))
		if _by(w, 0.0).distance_to(_by(_at(1056.0), 0.0)) < 4.0:
			continue
		pl.parked.append([_by(w, -4.0, 0.05), atan2(-to.x, -to.z), kinds[i % kinds.size()]])
		if i % 4 != 3:
			var side := (_by(w + 0.45 + 0.08 * (i % 3), -4.35, 0.05))
			pl.stands.append([side, (out + to * _rng.randf_range(-0.5, 0.5)).normalized(), "phone" if i % 3 == 0 else "stand"])
			if i % 2 == 0:
				pl.stands.append([_by(w + 0.68, -4.2, 0.05), (out - to * 0.8).normalized(), "stand"])
	var m := g.node(260.0)
	m.name = "BelleShoulder"
	add_child(m)


## Jungle: thick above the wall, low below the parapet so that the river stays in sight; palms and bananas.
func _jungle() -> void:
	var h: Dictionary = D29Plan.d["belle"]
	var lines: Array = _roads(false).map(func(r: Dictionary) -> PackedVector3Array: return D29Plan.line(r))
	var many := int(D29City.pair("belle_trees"))
	var far: Array = []
	var real := 0
	for i in many * 9:
		if far.size() >= many:
			break
		var p := Vector3(_rng.randf_range(h["x0"], float(h["x0"]) + float(h["step"]) * int(h["nx"])), 0, _rng.randf_range(h["z0"], float(h["z0"]) + float(h["step"]) * int(h["nz"])))
		p.y = D29Plan.hill_at(p.x, p.z)
		if p.y < 0.4:
			continue
		var off := INF
		var road := Vector3.ZERO
		for line: PackedVector3Array in lines:
			for q in line:
				var e := Vector2(q.x - p.x, q.z - p.z).length()
				if e < off:
					off = e
					road = q
		if off < 8.5:
			continue
		p.y -= 0.25
		var side := road.z - p.z      # (over 0: north of the road, towards the river)
		var view := p.x > 960.0 and p.x < 1150.0 and p.z < -860.0 and side > 0.0
		if view:      # (measured from the road above, not from the lane below)
			var u := _at(clampf(p.x, 961.0, 1149.0))
			road.y = _by(u, 0.0).y
		if view and road.y - p.y < 8.6:      # nothing high before the view
			if _rng.randf() < 0.75:
				pl.city.bananas.append(Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * _rng.randf_range(0.5, 0.8)), p))
			continue
		if off < 19.5 and not view and p.x > 985.0 and p.x < 1159.0 and side < 0.0 and p.z < -850.0:      # on the slope over the wall: `_ribbon`
			continue
		if off < 24.0 and real < 46 and _rng.randf() < v_("near_trees"):
			real += 1
			pl.city.tree_at(p, _rng.randf_range(0.7, 1.1))
		elif off < 13.0 or i % 11 == 0:
			if i % 2:
				pl.city.palms.append(Transform3D(Basis(Vector3.UP, i), p))
			else:
				pl.city.bananas.append(Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.3)), p))
		else:
			far.append(p)
	pl.city.far_trees(far, "KharghuliTrees", _rng)
	if not on("belle"):
		return
	for i in 26:      # over the stone wall
		var u := _at(990.0 + i * 6.3)
		var o := _rng.randf_range(8.0, 15.0)
		var p := _by(u, o)
		var end := _by(u, 18.5)
		p.y = lerpf(p.y + _high(u), D29Plan.hill_at(end.x, end.z), smoothstep(0.0, 1.0, (o - WALL - 0.5) / (13.0 - WALL + 5.0))) - 0.3
		if i % 3 == 1:
			pl.city.bananas.append(Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.2)), p))
		else:
			pl.city.tree_at(p, _rng.randf_range(0.6, 0.95))
