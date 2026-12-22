class_name D18Shapes
extends RefCounted
## Draft 18: collects shapes per material and makes ONE mesh from them (one
## surface per material), so a detailed model stays cheap to draw. Used by the
## supercars (D18Supercar) and the hotel (D18Hotel).

var _prims := {}  # material name -> SurfaceTool of ready meshes (boxes, ...)
var _grids := {}  # material name -> SurfaceTool of smooth surfaces


func add(mat: String, mesh: PrimitiveMesh, at: Vector3, basis := Basis()) -> void:
	if not _prims.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_prims[mat] = st
	(_prims[mat] as SurfaceTool).append_from(mesh, 0, Transform3D(basis, at))


func box(mat: String, size: Vector3, at: Vector3, basis := Basis()) -> void:
	var m := BoxMesh.new()
	m.size = size
	add(mat, m, at, basis)


## A cylinder; `axis` is "x", "y" or "z".
func cyl(mat: String, r: float, length: float, at: Vector3, axis := "y", seg := 20, r_top := -1.0) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r if r_top < 0.0 else r_top
	m.height = length
	m.radial_segments = seg
	m.rings = 1
	var b := Basis()
	if axis == "x":
		b = Basis(Vector3.BACK, PI / 2.0)
	elif axis == "z":
		b = Basis(Vector3.RIGHT, PI / 2.0)
	add(mat, m, at, b)


func ball(mat: String, r: float, at: Vector3, seg := 12) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = seg / 2
	add(mat, m, at)


## A smooth surface through rows of points (all rows the same length).
## `pick(row, column)` gives the material name of that face ("" = a hole).
## Faces show from the side where rows run to the right and columns run up.
func grid(rows: Array, pick: Callable) -> void:
	var nr := rows.size()
	var nc: int = (rows[0] as PackedVector3Array).size()
	var normals: Array = []
	for r in nr:
		var line := PackedVector3Array()
		for c in nc:
			var du: Vector3 = rows[mini(r + 1, nr - 1)][c] - rows[maxi(r - 1, 0)][c]
			var dv: Vector3 = rows[r][mini(c + 1, nc - 1)] - rows[r][maxi(c - 1, 0)]
			var n := du.cross(dv)
			line.append(n.normalized() if n.length() > 1.0e-9 else Vector3.UP)
		normals.append(line)
	for r in nr - 1:
		for c in nc - 1:
			var mat: String = pick.call(r, c)
			if mat == "":
				continue
			if not _grids.has(mat):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				_grids[mat] = st
			var s: SurfaceTool = _grids[mat]
			for q: Vector2i in [Vector2i(r, c), Vector2i(r + 1, c + 1), Vector2i(r + 1, c), Vector2i(r, c), Vector2i(r, c + 1), Vector2i(r + 1, c + 1)]:
				s.set_normal(normals[q.x][q.y])
				s.add_vertex(rows[q.x][q.y])


## A shape turned round the x axis: `profile` holds (x, radius) points.
func lathe(mat: String, profile: Array, at: Vector3, seg := 28) -> void:
	var rows: Array = []
	for i in seg + 1:
		var a := TAU * i / seg
		var line := PackedVector3Array()
		for p: Vector2 in profile:
			line.append(at + Vector3(p.x, cos(a) * p.y, sin(a) * p.y))
		rows.append(line)
	grid(rows, func(_r: int, _c: int) -> String: return mat)


func mesh(materials: Dictionary) -> ArrayMesh:
	var out := ArrayMesh.new()
	for set_: Dictionary in [_grids, _prims]:
		for mat: String in set_:
			var st: SurfaceTool = set_[mat]
			if set_ == _grids:
				st.index()
			out = st.commit(out)
			out.surface_set_material(out.get_surface_count() - 1, materials[mat])
	return out


static func material(color: Color, rough := 0.8, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	elif color.a >= 1.0:  # Draft 19 M7: stone and plaster are rough, tin and steel shine
		D19Look.surface(m, "tin" if metal >= 0.3 else ("stucco" if rough >= 0.6 else ""))
	return m
