extends SceneTree
## The buildings upgrade: ../blender_buildings/export/kit37.json (kit37.py) -> assets/models/kit37.res = {piece: ArrayMesh}.
##   Godot --headless --path . --script res://scripts/tools/make_kit37.gd

func _initialize() -> void:
	var from := ProjectSettings.globalize_path("res://").path_join("../blender_buildings/export/kit37.json").simplify_path()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from))
	var all := MeshLibrary.new()
	var n := 0
	for piece: String in d:
		var v: Array = d[piece]["v"]
		var no: Array = d[piece]["n"]
		var co: Array = d[piece]["c"]
		var tri: Array = d[piece]["i"]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var colors := PackedColorArray()
		var index := PackedInt32Array()
		for i in v.size() / 3:
			points.append(Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2]))
			normals.append(Vector3(no[i * 3], no[i * 3 + 1], no[i * 3 + 2]))
			colors.append(Color(co[i * 4], co[i * 4 + 1], co[i * 4 + 2], co[i * 4 + 3]))
		for i in tri.size() / 3:      # (Godot sees the front the other way round)
			for k: int in [0, 2, 1]:
				index.append(int(tri[i * 3 + k]))
		a[Mesh.ARRAY_VERTEX] = points
		a[Mesh.ARRAY_NORMAL] = normals
		a[Mesh.ARRAY_COLOR] = colors
		a[Mesh.ARRAY_INDEX] = index
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		all.create_item(n)
		all.set_item_name(n, piece)
		all.set_item_mesh(n, m)
		n += 1
		var far := _far(points, normals, colors, index)      # the same without its fine parts, for some way off
		all.create_item(n)
		all.set_item_name(n, piece + "_far")
		all.set_item_mesh(n, far)
		print("%-14s %4d -> %4d triangles" % [piece, index.size() / 3, far.get_faces().size() / 3])
		n += 1
	print("%d pieces: %s" % [n, error_string(ResourceSaver.save(all, "res://assets/models/kit37.res", ResourceSaver.FLAG_COMPRESS))])
	quit()


## Only the parts of a piece (what hangs together) that one still sees some way off: no bars, handles, screws. Parts under 9 cm in two directions go;
## a part that is as good as a box (with its soft edges) becomes a box of 12 triangles.
func _far(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, index: PackedInt32Array) -> ArrayMesh:
	var of := {}                 # place -> the part it belongs to
	var parent: Array[int] = []
	var root := func(k: int) -> int:
		while parent[k] != k:
			k = parent[k]
		return k
	var part := func(p: Vector3) -> int:
		var key := Vector3i((p * 2000.0).round())
		if not of.has(key):
			of[key] = parent.size()
			parent.append(parent.size())
		return root.call(of[key])
	for i in range(0, index.size(), 3):
		var a: int = part.call(v[index[i]])
		for k in [1, 2]:
			parent[part.call(v[index[i + k]])] = a
	var boxes := {}
	for i in index:
		var r: int = part.call(v[i])
		boxes[r] = (boxes[r] as AABB).expand(v[i]) if boxes.has(r) else AABB(v[i], Vector3.ZERO)
	var areas := {}              # part -> its surface
	var side := {}               # part -> for each of the six directions [largest triangle, its colour]
	for i in range(0, index.size(), 3):
		var r: int = part.call(v[index[i]])
		var cross := (v[index[i + 1]] - v[index[i]]).cross(v[index[i + 2]] - v[index[i]])
		areas[r] = float(areas.get(r, 0.0)) + cross.length() / 2
		var d := -cross.normalized()
		for k in 6:
			var way := Vector3.ZERO
			way[k % 3] = 1.0 if k < 3 else -1.0
			if n[index[i]].dot(way) > 0.98 and d.dot(way) > 0.98 and cross.length() > float(side.get([r, k], [0.0])[0]):
				side[[r, k]] = [cross.length(), c[index[i]].lerp(c[index[i + 1]], 0.5)]
	var as_box := func(r: int) -> bool:
		var s: Vector3 = boxes[r].size
		return float(areas[r]) > 0.9 * 2.0 * (s.x * s.y + s.y * s.z + s.z * s.x) and float(areas[r]) < 1.02 * 2.0 * (s.x * s.y + s.y * s.z + s.z * s.x)
	var done := {}
	var keep := func(r: int) -> bool:
		var s: Vector3 = boxes[r].size
		var l := [s.x, s.y, s.z]
		l.sort()
		return l[1] > 0.09 and l[2] > 0.2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for all_ in [false, true]:      # (a piece of fine parts only stays as it is)
		if any:
			break
		for i in range(0, index.size(), 3):
			if all_ or keep.call(part.call(v[index[i]])):
				any = true
				var r: int = part.call(v[index[i]])
				if as_box.call(r):
					if not done.has(r):
						done[r] = true
						_box(st, boxes[r], r, side)
					continue
				for k in 3:
					st.set_normal(n[index[i + k]])
					st.set_color(c[index[i + k]])
					st.add_vertex(v[index[i + k]])
	st.index()
	return st.commit()


func _box(st: SurfaceTool, b: AABB, r: int, side: Dictionary) -> void:
	for k in 6:
		if not side.has([r, k]):      # (an open side)
			continue
		var out := Vector3.ZERO
		out[k % 3] = 1.0 if k < 3 else -1.0
		var u := Vector3.ZERO
		u[(k + 1) % 3] = 1.0
		var w := out.cross(u)
		var m := b.get_center() + out * b.size[k % 3] / 2
		u *= b.size[(k + 1) % 3] / 2
		w *= b.size[(k + 2) % 3] / 2
		for p: Vector3 in [m - u - w, m + u + w, m + u - w, m - u - w, m - u + w, m + u + w]:
			st.set_normal(out)
			st.set_color(side[[r, k]][1])
			st.add_vertex(p)
