class_name D22Boxes
extends D18Shapes
## Draft 22: D18Shapes with much quicker boxes (the palace has about 9,000): their corners are
## written straight into one list per material instead of making a mesh for every box.

var _lists := {}  # material -> [places, normals, order]


func box(mat: String, size: Vector3, at: Vector3, basis := Basis()) -> void:
	if not _lists.has(mat):
		_lists[mat] = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array()]
	var l: Array = _lists[mat]
	var x := basis.x * size.x / 2
	var y := basis.y * size.y / 2
	var z := basis.z * size.z / 2
	for f: Array in [[x, y, z], [-x, z, y], [y, z, x], [-y, x, z], [z, x, y], [-z, y, x]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var c := at + n
		var unit := n.normalized()
		var i: int = l[0].size()
		l[0].append_array(PackedVector3Array([c - u - v, c + u - v, c + u + v, c - u + v]))
		l[1].append_array(PackedVector3Array([unit, unit, unit, unit]))
		l[2].append_array(PackedInt32Array([i, i + 2, i + 1, i, i + 3, i + 2]))


func mesh(materials: Dictionary) -> ArrayMesh:
	var out := super.mesh(materials)
	for mat: String in _lists:
		var l: Array = _lists[mat]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = l[0]
		a[Mesh.ARRAY_NORMAL] = l[1]
		a[Mesh.ARRAY_INDEX] = l[2]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(out.get_surface_count() - 1, materials[mat])
	return out
