class_name D24Boxes
extends D22Boxes
## Draft 24: all solid things of a piece of the town in ONE surface: the colour stands in every corner, what it is
## made of in its alpha (shaders/d24_town.gdshader). So a whole block of houses is one draw call.

const PLAIN := 1.0
const PLASTER := 0.85
const TIN := 0.7
const WOOD := 0.55
const BRICK := 0.4
const ROOF := 0.25
const GLOW := 0.1

var paint := {}      # name -> Color (alpha = kind)
var spread := 0.0    # every box a little lighter or darker
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()


func empty() -> bool:
	return _v.is_empty()


func box(mat: String, size: Vector3, at: Vector3, basis := Basis()) -> void:
	var col: Color = paint[mat]
	var x := basis.x * size.x / 2
	var y := basis.y * size.y / 2
	var z := basis.z * size.z / 2
	for k in 6:
		var n := x
		var u := y
		var v := z
		match k:
			1: n = -x; u = z; v = y
			2: n = y; u = z; v = x
			3: n = -y; u = x; v = z
			4: n = z; u = x; v = y
			5: n = -z; u = y; v = x
		_face(at + n - u - v, at + n + u - v, at + n + u + v, at + n - u + v, n.normalized(), col)


func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	var i := _v.size()
	_v.append(a)
	_v.append(b)
	_v.append(c)
	_v.append(d)
	for k in 4:
		_n.append(n)
		_c.append(col)
	for k: int in [0, 2, 1, 0, 3, 2]:
		_i.append(i + k)


func cyl(mat: String, r: float, length: float, at: Vector3, axis := "y", seg := 10, r_top := -1.0) -> void:
	var col: Color = paint[mat]
	if r_top < 0.0:
		r_top = r
	var b := Basis()
	if axis == "x":
		b = Basis(Vector3.BACK, PI / 2)
	elif axis == "z":
		b = Basis(Vector3.RIGHT, PI / 2)
	var up := b.y * length / 2
	var mid := _v.size()
	for q: float in [1.0, -1.0]:
		_v.append(at + up * q)
		_n.append(b.y * q)
		_c.append(col)
	var i := _v.size()
	for k in seg + 1:
		var d := b * Vector3(cos(TAU * k / seg), 0, sin(TAU * k / seg))
		for e: Array in [[up + d * r_top, d], [-up + d * r, d], [up + d * r_top, b.y], [-up + d * r, -b.y]]:
			_v.append(at + e[0])
			_n.append(e[1])
			_c.append(col)
	for k in seg:
		var p := i + k * 4
		for j: int in [p, p + 4, p + 1, p + 1, p + 4, p + 5, mid, p + 6, p + 2, mid + 1, p + 3, p + 7]:
			_i.append(j)


func ball(mat: String, r: float, at: Vector3, seg := 8) -> void:
	cyl(mat, r, r * 0.8, at, "y", seg, r)
	cyl(mat, r * 0.6, r * 1.6, at, "y", seg, r * 0.6)


func mesh(materials: Dictionary) -> ArrayMesh:
	var out := ArrayMesh.new()
	if _v.is_empty():
		return out
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_INDEX] = _i
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.surface_set_material(0, materials["town"])
	return out
