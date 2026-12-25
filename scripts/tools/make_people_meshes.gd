extends SceneTree
## Draft 27, step 6: the people of the street made in Blender (C:/game DeV/LAST RIDE/blender_real/people_make.py),
## turned into Godot meshes and pictures.
##   Godot --headless --path . --script res://scripts/tools/make_people_meshes.gd [-- 0 5 ...]
## In: ../blender_real/export/person_<i>.json/.bin, person_<i>_color/_normal/_orm.png
## Out: assets/models/people/person_<i>[_low].res (surfaces "body", "hair"), assets/textures/people/person_<i>_*[_low].res

const OUT := "res://assets/models/people/"
const PICS := "res://assets/textures/people/"

## They wear black leather with flames: shaders/d27_rebel.gdshader wants to know how far a point is from its hem.
const REBELS := [12, 13, 14, 15]

var _dir := ""


## x: metres round the body, y: metres from the hem (9: no cloth, or on his head). In the T-pose.
func _hems(v: PackedVector3Array, c: PackedColorArray) -> PackedVector2Array:
	var hem := INF
	var cuff := 0.0
	var foot := INF
	for i in v.size():
		if c[i].r > 0.5 and c[i].g < 0.5:
			cuff = maxf(cuff, absf(v[i].x))
			if absf(v[i].x) < 0.2:
				hem = minf(hem, v[i].y)
		elif c[i].g > 0.5 and c[i].r < 0.5:
			foot = minf(foot, v[i].y)
	var out := PackedVector2Array()
	out.resize(v.size())
	for i in v.size():
		var p := v[i]
		if c[i].g > 0.5 and c[i].r < 0.5:
			out[i] = Vector2(atan2(p.x - signf(p.x) * 0.1, p.z) * 0.085, p.y - foot)
		elif c[i].r > 0.5 and c[i].g < 0.5 and p.y < 1.56:
			out[i] = Vector2(atan2(p.y - 1.42, p.z) * 0.065, cuff - absf(p.x)) if absf(p.x) > 0.24 and p.y > 1.15 else Vector2(atan2(p.x, p.z) * 0.17, p.y - hem)
		else:
			out[i] = Vector2(0, 9)
	return out


func _initialize() -> void:
	_dir = ProjectSettings.globalize_path("res://").path_join("../blender_real/export").simplify_path() + "/"
	for d: String in [OUT, PICS]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	var only := OS.get_cmdline_user_args()
	for i in 22:
		if not FileAccess.file_exists(_dir + "person_%d.json" % i):
			continue
		if only.is_empty() or str(i) in only:
			_make(i)
			for p: Array in [["color", false, 1024, 512], ["normal", true, 1024, 0], ["orm", false, 512, 256]]:
				_picture("person_%d_%s" % [i, p[0]], p[1], p[2], "")
				if p[3] > 0:  # (LOW has no relief)
					_picture("person_%d_%s" % [i, p[0]], p[1], p[3], "_low")
	quit()


func _picture(n: String, normal: bool, side: int, end: String) -> void:
	var im := Image.load_from_file(_dir + n + ".png")
	if im == null:
		push_error("no picture " + n)
		return
	im.convert(Image.FORMAT_RGB8)
	if im.get_width() != side:
		im.resize(side, side, Image.INTERPOLATE_LANCZOS)
	im.generate_mipmaps(normal)
	var t := PortableCompressedTexture2D.new()
	t.keep_compressed_buffer = true  # (else nothing is saved)
	t.create_from_image(im, PortableCompressedTexture2D.COMPRESSION_MODE_BASIS_UNIVERSAL, normal)
	var e := ResourceSaver.save(t, PICS + n + end + ".res")
	if e != OK:
		push_error("%s: %s" % [n, error_string(e)])


func _make(i: int) -> void:
	var file := _dir + "person_%d" % i
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file + ".json"))
	var raw := FileAccess.get_file_as_bytes(file + ".bin")
	for end: String in d.levels:
		var im := ImporterMesh.new()
		var count := []
		for part: String in d.levels[end]:
			var s: Dictionary = d.levels[end][part]
			var bytes := func(k: String) -> PackedByteArray: return raw.slice(int(s[k][0]), int(s[k][0]) + int(s[k][1]))
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = bytes.call("pos").to_vector3_array()
			a[Mesh.ARRAY_NORMAL] = bytes.call("nor").to_vector3_array()
			a[Mesh.ARRAY_TEX_UV] = bytes.call("uv").to_vector2_array()
			a[Mesh.ARRAY_COLOR] = bytes.call("col").to_color_array()
			a[Mesh.ARRAY_BONES] = bytes.call("bon").to_int32_array()
			a[Mesh.ARRAY_WEIGHTS] = bytes.call("wei").to_float32_array()
			a[Mesh.ARRAY_INDEX] = bytes.call("tri").to_int32_array()
			if part == "body":
				var st := SurfaceTool.new()
				st.create_from_arrays(a)
				st.generate_tangents()
				a = st.commit_to_arrays()
				if i in REBELS:
					a[Mesh.ARRAY_TEX_UV2] = _hems(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_COLOR])
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, part)
			count.append("%s %d" % [part, a[Mesh.ARRAY_INDEX].size() / 3])
		im.generate_lods(25.0, 60.0, [])
		var m := im.get_mesh()
		m.set_meta("bones", d.bones)
		m.set_meta("joints", d.joints)
		m.set_meta("motion", d.motion)
		m.resource_name = "person_%d%s" % [i, end]
		var lods := []
		for l in im.get_surface_lod_count(0):
			lods.append(im.get_surface_lod_indices(0, l).size() / 3)
		print("%s: %s, far away %s, %s" % [m.resource_name, count, lods, error_string(ResourceSaver.save(m, OUT + m.resource_name + ".res", ResourceSaver.FLAG_COMPRESS))])
