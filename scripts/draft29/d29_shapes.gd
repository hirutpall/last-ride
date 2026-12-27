class_name D29Shapes
extends D24Boxes
## Draft 29: what is built in Gauhati besides the house kit: walls, sloping roofs, polygons, cloths, wires; all of one piece in ONE
## surface with the photo grain of shaders/d27_town (kinds: D24Boxes). Pictures (signs, gamosas) go on a second one: `pic`.
## Corners are given anticlockwise seen from outside.

var _pic := {}      # picture -> [points, normals, uvs]
var frame := Transform3D()


func paints(colours: Dictionary) -> D29Shapes:
	for k: String in colours:
		var c: Color = colours[k]
		paint[k] = c
	return self


func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, both := false) -> void:
	a = frame * a
	b = frame * b
	c = frame * c
	d = frame * d
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-9:
		n = (c - a).cross(d - a)
	n = n.normalized()
	_face(a, b, c, d, n, paint[mat])
	if both:
		_face(b, a, d, c, -n, paint[mat])


func tri(mat: String, a: Vector3, b: Vector3, c: Vector3) -> void:
	quad(mat, a, b, c, c)


## (in the frame, unlike the box of D24Boxes)
func block(mat: String, size: Vector3, at: Vector3, turn := 0.0) -> void:
	box(mat, size, frame * at, frame.basis * Basis(Vector3.UP, turn))


func bar(mat: String, a: Vector3, b: Vector3, thick: float, deep := -1.0) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP) if absf(y.y) < 0.95 else y.cross(Vector3.FORWARD)
	x = x.normalized()
	box(mat, Vector3(thick, a.distance_to(b), deep if deep > 0.0 else thick), frame * ((a + b) / 2), frame.basis * Basis(x, y, x.cross(y)))


func post(mat: String, r: float, h: float, at: Vector3, seg := 8, top := -1.0) -> void:
	cyl(mat, r, h, frame * (at + Vector3.UP * h / 2), "y", seg, top)


## A round body from heights and radii: [[r, y], ...]; a dome, a pot, a hat.
func turned(mat: String, at: Vector3, line: Array, seg := 14) -> void:
	var col: Color = paint[mat]
	var i0 := _v.size()
	for k in line.size():
		var a: Array = line[maxi(k - 1, 0)]
		var b: Array = line[mini(k + 1, line.size() - 1)]
		var s := Vector2(float(b[1]) - float(a[1]), float(a[0]) - float(b[0])).normalized()
		for j in seg + 1:
			var t := TAU * j / seg
			var o := Vector3(cos(t), 0, sin(t))
			_v.append(frame * (at + o * float(line[k][0]) + Vector3.UP * float(line[k][1])))
			_n.append((frame.basis * (o * s.x + Vector3.UP * s.y)).normalized())
			_c.append(col)
	for k in line.size() - 1:
		for j in seg:
			var p := i0 + k * (seg + 1) + j
			for q: int in [p, p + seg + 1, p + 1, p + 1, p + seg + 1, p + seg + 2]:
				_i.append(q)


## A polygon standing up from y0 to y1, with a lid.
func extrude(wall: String, lid: String, poly: PackedVector2Array, y0: float, y1: float) -> void:
	if Geometry2D.is_polygon_clockwise(poly):
		poly = poly.duplicate()
		poly.reverse()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		quad(wall, Vector3(b.x, y0, b.y), Vector3(a.x, y0, a.y), Vector3(a.x, y1, a.y), Vector3(b.x, y1, b.y))
	cover(lid, poly, y1)


func cover(mat: String, poly: PackedVector2Array, y: float) -> void:
	var t := Geometry2D.triangulate_polygon(poly)
	for i in range(0, t.size(), 3):
		var a := poly[t[i]]
		var b := poly[t[i + 1]]
		var c := poly[t[i + 2]]
		if (b - a).cross(c - a) > 0.0:
			var x := b
			b = c
			c = x
		tri(mat, Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y))


## A roof with a ridge along z over x -w/2..w/2, z -l/2..l/2 (eaves at y, ridge at y + h), gables filled with `gable`.
func gable(mat: String, wall: String, w: float, l: float, y: float, h: float, over := 0.7, at := Vector3.ZERO) -> void:
	var x := w / 2 + over
	var z := l / 2 + over
	var low := y - h * over / (w / 2)
	for s: float in [1.0, -1.0]:
		var a := at + Vector3(s * x, low, z * s)
		var b := at + Vector3(s * x, low, -z * s)
		var c := at + Vector3(0, y + h, -z * s)
		var d := at + Vector3(0, y + h, z * s)
		quad(mat, a, b, c, d)
		var t := Vector3.DOWN * 0.07
		quad(mat, b + t, a + t, d + t, c + t)
		quad(mat, a + t, b + t, b, a)
		tri(wall, at + Vector3(-s * w / 2, y, s * l / 2), at + Vector3(s * w / 2, y, s * l / 2), at + Vector3(0, y + h, s * l / 2))
	bar(mat, at + Vector3(0, y + h + 0.02, -z), at + Vector3(0, y + h + 0.02, z), 0.16)


## A piece of a picture (`r` in 0..1) on a quad: a = lower left.
func picture(tex: String, r: Rect2, a: Vector3, b: Vector3, c: Vector3, d: Vector3, both := false) -> void:
	if not _pic.has(tex):
		_pic[tex] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array()]
	var p := [frame * a, frame * b, frame * c, frame * d]
	var u := [Vector2(r.position.x, r.end.y), r.end, Vector2(r.end.x, r.position.y), r.position]
	var n := ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).normalized()
	for k: int in [0, 2, 1, 0, 3, 2]:
		_pic[tex][0].append(p[k])
		_pic[tex][1].append(n)
		_pic[tex][2].append(u[k])
	if both:
		for k: int in [0, 1, 2, 0, 2, 3]:
			_pic[tex][0].append(p[k])
			_pic[tex][1].append(-n)
			_pic[tex][2].append(u[k])


## A shop sign (0..15 of shop_signs) or a board (0..4 of cloth).
func sign_(i: int, a: Vector3, b: Vector3, high: float) -> void:
	var u := Vector3.UP * high
	picture("shop_signs", Rect2((i % 2) * 0.5 + 0.002, (i / 2) * 0.125 + 0.001, 0.496, 0.123), a, b, b + u, a + u)


func board(i: int, a: Vector3, b: Vector3, high: float, both := false) -> void:
	var u := Vector3.UP * high
	picture("cloth", Rect2(0.502, i * 205.0 / 1024.0 + 0.002, 0.496, 0.191), a, b, b + u, a + u, both)


## A gamosa that hangs down from a..b.
func gamosa(a: Vector3, b: Vector3, long: float) -> void:
	var u := Vector3.DOWN * long
	picture("cloth", Rect2(0, 0, 0.5, 0.96), a + u, b + u, b, a, true)


## A wire that sags.
func wire(mat: String, a: Vector3, b: Vector3, sag: float, thick := 0.03, n := 5) -> void:
	var last := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		var s := (p - last).normalized().cross(Vector3.UP).normalized() * thick
		quad(mat, last - s, p - s, p + s, last + s, true)
		var v := Vector3.UP * thick
		quad(mat, last - v, p - v, p + v, last + v, true)
		last = p


## MeshInstance3D of it all.
func node(far := 0.0, shadow := true) -> MeshInstance3D:
	var m := mesh({"town": stuff()})
	for t: String in _pic:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _pic[t][0]
		a[Mesh.ARRAY_NORMAL] = _pic[t][1]
		a[Mesh.ARRAY_TEX_UV] = _pic[t][2]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count() - 1, paper(t))
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.visibility_range_end = far
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The triangles for a solid body.
func faces(from := 0) -> PackedVector3Array:
	var o := PackedVector3Array()
	for k in range(from, _i.size()):
		o.append(_v[_i[k]])
	return o


static var _stuff: ShaderMaterial
static var _papers := {}


static func stuff() -> ShaderMaterial:
	if _stuff == null and D29Look.town():      # Draft 29.6: photos
		return D29Look.town()
	if _stuff == null:
		_stuff = ShaderMaterial.new()
		D27Place.dress(_stuff, "d24_town")
	return _stuff


static func paper(t: String) -> StandardMaterial3D:
	if not _papers.has(t):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/textures/gauhati/%s.res" % t)
		m.albedo_color = Color(0.86, 0.86, 0.86)
		m.roughness = 0.75
		_papers[t] = m
	return _papers[t]
