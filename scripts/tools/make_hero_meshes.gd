extends SceneTree
## Draft 25: Player 1 made in Blender (C:/game DeV/LAST RIDE/blender_player1, 05_export.py),
## turned into Godot meshes and pictures.
##   Godot --headless --path . --script res://scripts/tools/make_hero_meshes.gd [-- hero_head | hero_casual | hero_suit | pictures]
## In: ../blender_player1/export/hero_*.json + .bin, *.png
## Out: assets/models/hero_head, hero_casual, hero_suit (.res, _low.res for the LOW setting and the
##      afterimages, _blood_0/1, _dust_0/1; the head: _blood_0/1, _bruise_0/1); assets/textures/hero/*.res

const OUT := "res://assets/models/"
const PICS := "res://assets/textures/hero/"
## Where he is hurt after the crash: [x (to his left if he is hurt on side 0), y, z, radius]
## in the T-pose (metres). z > 0 = his front.
const SPOTS := {
	"hero_casual_blood": [[-0.13, 1.33, 0.12, 0.07], [0.05, 1.42, 0.12, 0.05], [-0.1, 1.12, 0.12, 0.08], [0.62, 1.43, 0.0, 0.08], [0.1, 0.45, 0.06, 0.08]],
	"hero_casual_dust": [[0.14, 1.3, 0.1, 0.13], [-0.06, 1.35, -0.13, 0.16], [0.1, 1.2, -0.13, 0.15], [0.1, 0.45, 0.06, 0.13], [-0.1, 0.42, 0.06, 0.13], [0.4, 1.4, -0.05, 0.12], [-0.45, 1.4, 0.0, 0.12]],
	"hero_head_blood": [[0.045, 1.685, 0.1, 0.018], [0.053, 1.665, 0.1, 0.013], [0.062, 1.64, 0.09, 0.013], [0.066, 1.61, 0.08, 0.012], [0.01, 1.61, 0.12, 0.011], [-0.03, 1.56, 0.1, 0.012]],
	"hero_head_bruise": [[-0.045, 1.625, 0.1, 0.03], [0.045, 1.655, 0.1, 0.024], [0.03, 1.55, 0.1, 0.02]],
}

## Draft 27: the four friends, and 4..8 the men in suits of D27Cast (blender_real/friend_export.py, friend_suit.py).
const FRIENDS := ["friend_0_head", "friend_1_head", "friend_2_head", "friend_3_head", "friend_4_head", "friend_5_head", "friend_6_head", "friend_7_head", "friend_8_head", "friend_0_suit", "friend_1_suit", "friend_2_suit", "friend_3_suit", "friend_4_suit", "friend_5_suit", "friend_6_suit", "friend_7_suit", "friend_8_suit"]

var _dir := ""


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()  # (e.g. -- hero_suit, or -- pictures)
	_dir = ProjectSettings.globalize_path("res://").path_join("../blender_player1/export").simplify_path() + "/"
	for p: Array in [] if not (only.is_empty() or "pictures" in only) else [["skin", false], ["hair", false], ["eyes", false], ["cotton_shade", false], ["denim_shade", false], ["wool_shade", false], ["cotton_relief", true], ["denim_relief", true], ["wool_relief", true]]:
		var im := Image.load_from_file(_dir + p[0] + ".png")
		im.convert(Image.FORMAT_RGB8)
		im.generate_mipmaps(p[1])
		var t := PortableCompressedTexture2D.new()
		t.keep_compressed_buffer = true  # (else nothing is saved)
		t.create_from_image(im, PortableCompressedTexture2D.COMPRESSION_MODE_BASIS_UNIVERSAL, p[1])
		var e := ResourceSaver.save(t, PICS + str(p[0]) + ".res")
		print("%s: %s, saved %s" % [p[0], im.get_size(), error_string(e)])
	for n: String in ["hero_head", "hero_casual", "hero_suit", "hero_head_real", "hero_casual_real", "hero_suit_real"] + FRIENDS:  # (Draft 27: _real = blender_real/hero_export.py, outfit_make.py)
		if only.is_empty() or n in only:
			_make(n)
	quit()


func _make(n: String) -> void:
	var friend := n.begins_with("friend")
	var real := n == "hero_head_real" or friend and n.ends_with("_head")
	var cloth := (n.ends_with("_real") or friend) and not real  # (own zones, a second set of picture places for the weave, bones that swing)
	if real or cloth:
		_dir = _dir.replace("blender_player1", "blender_real")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_dir + n + ".json"))
	var raw := FileAccess.get_file_as_bytes(_dir + n + ".bin")
	var floats := func(a: Array) -> PackedFloat32Array: return raw.slice(int(a[0]), int(a[0]) + int(a[1])).to_float32_array()
	var ints := func(a: Array) -> PackedInt32Array: return raw.slice(int(a[0]), int(a[0]) + int(a[1])).to_int32_array()
	var v3 := func(a: Array) -> PackedVector3Array: return raw.slice(int(a[0]), int(a[0]) + int(a[1])).to_vector3_array()
	var im := ImporterMesh.new()
	for s: String in d.shapes:
		im.add_blend_shape(s)
	im.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_NORMALIZED)
	var all := []
	for s: Dictionary in d.surfaces:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v3.call(s.pos)
		a[Mesh.ARRAY_NORMAL] = v3.call(s.nor)
		var uv: PackedFloat32Array = floats.call(s.uv)
		var uvs := PackedVector2Array()
		for i in uv.size() / 2:
			uvs.append(Vector2(uv[i * 2], uv[i * 2 + 1]))
		a[Mesh.ARRAY_TEX_UV] = uvs
		if s.has("uv2"):
			var w: PackedFloat32Array = floats.call(s.uv2)
			var ws := PackedVector2Array()
			for i in w.size() / 2:
				ws.append(Vector2(w[i * 2], w[i * 2 + 1]))
			a[Mesh.ARRAY_TEX_UV2] = ws
		var c: PackedFloat32Array = floats.call(s.col)
		var cs := PackedColorArray()
		for i in c.size() / 4:
			cs.append(Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3]))
		a[Mesh.ARRAY_COLOR] = cs
		a[Mesh.ARRAY_BONES] = ints.call(s.bon)
		a[Mesh.ARRAY_WEIGHTS] = floats.call(s.wei)
		a[Mesh.ARRAY_INDEX] = ints.call(s.tri)
		if s.kind in ["cotton", "denim", "wool"] or cloth or real and s.kind == "skin":
			var st := SurfaceTool.new()
			st.create_from_arrays(a)
			st.generate_tangents()
			a = st.commit_to_arrays()
		var blends: Array[Array] = []
		for k: String in d.shapes:
			var by: PackedVector3Array = v3.call(s.shapes[k])
			var b := []
			b.resize(Mesh.ARRAY_MAX)
			var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX].duplicate()
			if at.size() != by.size():
				push_error("%s %s: other number of points (%d, %d)" % [n, s.kind, at.size(), by.size()])
			for i in at.size():
				at[i] += by[i]
			b[Mesh.ARRAY_VERTEX] = at
			b[Mesh.ARRAY_NORMAL] = _normals(a, at, by)
			b[Mesh.ARRAY_TANGENT] = a[Mesh.ARRAY_TANGENT]
			blends.append(b)
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, blends, {}, null, s.kind)
		all.append([s.kind, a, blends])
	im.generate_lods(25.0, 60.0, [])
	if real:
		im = _whole_cards(im, all, d, [[0.02, 0.5], [0.06, 0.22]])
	var low := ImporterMesh.new()
	for s: String in d.shapes:
		low.add_blend_shape(s)
	low.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_NORMALIZED)
	var full := 0
	var light := 0
	for i in all.size():
		if real and all[i][0] == "plain":  # the teeth a little further in: the lighter lips are not exact
			for part: Array in [all[i][1]] + all[i][2]:
				var at: PackedVector3Array = part[Mesh.ARRAY_VERTEX]
				for q in at.size():
					at[q] = Vector3(at[q].x * 0.9, at[q].y, at[q].z - 0.006)
				part[Mesh.ARRAY_VERTEX] = at
		var a: Array = all[i][1].duplicate()
		full += a[Mesh.ARRAY_INDEX].size() / 3
		for l in im.get_surface_lod_count(i):  # the first lighter version with 65 % of the triangles or less
			var ix := im.get_surface_lod_indices(i, l)
			if ix.size() <= a[Mesh.ARRAY_INDEX].size() * 0.65:
				if ix.size() >= a[Mesh.ARRAY_INDEX].size() * 0.3:
					a[Mesh.ARRAY_INDEX] = ix
				break
		if real and all[i][0] == "plain":
			for part: Array in [a] + all[i][2]:
				var at: PackedVector3Array = part[Mesh.ARRAY_VERTEX]
				for q in at.size():
					at[q].z -= 0.008
				part[Mesh.ARRAY_VERTEX] = at
		if real and all[i][0] == "hair":
			a[Mesh.ARRAY_INDEX] = _cards(all[i][1], 0.45)
		light += a[Mesh.ARRAY_INDEX].size() / 3
		low.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, all[i][2], {}, null, all[i][0])
	low.generate_lods(25.0, 60.0, [])
	if real:
		low = _whole_cards(low, [], d, [[0.04, 0.5]])
	_save(im.get_mesh(), n, d)
	_save(low.get_mesh(), n + "_low", d)
	var lods := []
	for i in all.size():
		var one := []
		for l in im.get_surface_lod_count(i):
			one.append(im.get_surface_lod_indices(i, l).size() / 3)
		lods.append("%s %s" % [all[i][0], one])
	print("%s: %d triangles (light %d), far away: %s" % [n, full, light, lods])
	for key: String in SPOTS:
		if not key.begins_with("hero_head" if n.begins_with("hero_head") or real else "hero_casual"):
			continue
		for side in 2:
			_stain(all, SPOTS[key], side, (key.replace("hero_head", n) if real else key.replace("hero_casual", n)) + "_%d" % side, d)


## Draft 27: hair made of cards gets lighter by leaving out whole cards; the simplifier
## of Godot tears them. The other surfaces keep their lighter versions.
func _whole_cards(im: ImporterMesh, _all: Array, d: Dictionary, steps: Array) -> ImporterMesh:
	var out := ImporterMesh.new()
	for s: String in d.shapes:
		out.add_blend_shape(s)
	out.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_NORMALIZED)
	for i in im.get_surface_count():
		var a := im.get_surface_arrays(i)
		var lods := {}
		if im.get_surface_name(i) == "hair":
			for e: Array in steps:
				lods[e[0]] = _cards(a, e[1])
		else:
			for l in im.get_surface_lod_count(i):
				lods[im.get_surface_lod_size(i, l)] = im.get_surface_lod_indices(i, l)
		var shapes := []
		for b in im.get_blend_shape_count():
			shapes.append(im.get_surface_blend_shape_arrays(i, b))
		out.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, shapes, lods, null, im.get_surface_name(i))
	return out


## The triangles of a share of the cards, spread evenly.
func _cards(a: Array, share: float) -> PackedInt32Array:
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var up := PackedInt32Array(range(a[Mesh.ARRAY_VERTEX].size()))
	var top := func(v: int) -> int:
		while up[v] != v:
			v = up[v]
		return v
	for t in range(0, ix.size(), 3):
		var r: int = top.call(ix[t])
		up[top.call(ix[t + 1])] = r
		up[top.call(ix[t + 2])] = r
	var keep := {}
	var sum := 0.0
	var out := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		var r: int = top.call(ix[t])
		if not keep.has(r):
			sum += share
			keep[r] = sum >= 1.0
			if sum >= 1.0:
				sum -= 1.0
		if keep[r] or t >= ix.size() - 192 * 3:  # (the last ones are the eyelashes)
			out.append_array(ix.slice(t, t + 3))
	return out


## The normals of a shape: only turned where it moves.
func _normals(a: Array, at: PackedVector3Array, by: PackedVector3Array) -> PackedVector3Array:
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL].duplicate()
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var from: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var was := {}
	var now := {}
	for t in range(0, ix.size(), 3):
		if by[ix[t]] == Vector3.ZERO and by[ix[t + 1]] == Vector3.ZERO and by[ix[t + 2]] == Vector3.ZERO:
			continue
		var f0 := (from[ix[t + 2]] - from[ix[t]]).cross(from[ix[t + 1]] - from[ix[t]])
		var f1 := (at[ix[t + 2]] - at[ix[t]]).cross(at[ix[t + 1]] - at[ix[t]])
		for j in 3:
			var key: Vector3 = from[ix[t + j]].snappedf(0.0001)
			was[key] = was.get(key, Vector3.ZERO) + f0
			now[key] = now.get(key, Vector3.ZERO) + f1
	for i in n.size():
		var key: Vector3 = from[i].snappedf(0.0001)
		if was.has(key) and (was[key] as Vector3).length() > 1e-12 and (now[key] as Vector3).length() > 1e-12:
			var u: Vector3 = was[key].normalized()
			var v: Vector3 = now[key].normalized()
			if u.dot(v) < 0.9999 and u.dot(v) > -0.999:
				n[i] = (Quaternion(u, v) * n[i]).normalized()
	return n


## A thin skin over the cloth (or the face), seen only round the spots.
func _stain(all: Array, spots: Array, side: int, to: String, d: Dictionary) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 5 + side
	noise.frequency = 22.0 if not "head" in to else 60.0
	var way := 1.0 if side == 0 else -1.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var off := 0.004 if not "head" in to else 0.0014
	var count := 0
	for e: Array in all:
		if e[0] in ["hair", "eyes", "metal"] or ("head" in to and e[0] != "skin"):
			continue
		var a: Array = e[1]
		var dark := PackedFloat32Array()
		for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
			var most := 0.0
			for q: Array in spots:
				var far := v.distance_to(Vector3(q[0] * way, q[1], q[2])) / float(q[3])
				most = maxf(most, smoothstep(1.7, 0.5, far + noise.get_noise_3dv(v) * 0.8))
			dark.append(most)
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, ix.size(), 3):
			if dark[ix[t]] + dark[ix[t + 1]] + dark[ix[t + 2]] < 0.05:
				continue
			count += 1
			for j in 3:
				var i := ix[t + j]
				st.set_normal(a[Mesh.ARRAY_NORMAL][i])
				st.set_uv(a[Mesh.ARRAY_TEX_UV][i])
				st.set_color(Color(1, 1, 1, dark[i]))
				st.set_bones(a[Mesh.ARRAY_BONES].slice(i * 4, i * 4 + 4))
				st.set_weights(a[Mesh.ARRAY_WEIGHTS].slice(i * 4, i * 4 + 4))
				st.add_vertex(a[Mesh.ARRAY_VERTEX][i] + a[Mesh.ARRAY_NORMAL][i] * off)
	if count == 0:
		push_error(to + ": nothing under the spots")
		return
	st.index()
	_save(st.commit(), to, d)
	print("%s: %d triangles" % [to, count])


func _save(m: ArrayMesh, n: String, d: Dictionary) -> void:
	m.set_meta("bones", d.bones)
	if d.has("extra"):
		m.set_meta("extra", d.extra)  # (bone -> [its parent, its place in the T-pose]: D25Hero._swing)
	m.resource_name = n
	var e := ResourceSaver.save(m, OUT + n + ".res", ResourceSaver.FLAG_COMPRESS)
	if e != OK:
		push_error("%s not saved: %s" % [n, error_string(e)])
