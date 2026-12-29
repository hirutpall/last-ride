class_name D42Sign
extends MeshInstance3D
## Draft 42 ([d42_sign]): the counter signs over the heads (! »» ‹ ›) are hollow: only an edge in the colour of the sign (yellow, green when the
## counter has worked), clear inside, with a small ring round it that closes as it appears. It rides on the Label3D of the game: that one
## still decides text, colour, place and when it shows, it is only not drawn itself.
##   D42Sign.dress(label)   once, when the label is made

static var _meshes := {}
var _label: Label3D
var _text := ""
var _was := Color.BLACK
var _since := 9.0
var _mat: ShaderMaterial


static func f(key: String) -> float:
	return float(Config.value("d42_sign", key))


static func dress(l: Label3D) -> void:
	if not Config.has_value("d42_sign", "enabled") or not bool(Config.value("d42_sign", "enabled")):
		return
	var s := D42Sign.new()
	s._label = l
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s._mat = ShaderMaterial.new()
	s._mat.shader = load("res://shaders/d42_sign.gdshader")
	s._mat.render_priority = l.render_priority
	s.material_override = s._mat
	s.extra_cull_margin = 1.0
	l.add_child(s)
	l.transparency = 1.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_since = 0.0
		_was = _label.modulate
		return
	if _text != _label.text:
		_text = _label.text
		mesh = _mesh(_text)
		scale = Vector3.ONE * _label.pixel_size * _label.font_size / 100.0
	if not _was.is_equal_approx(_label.modulate):      # it turned green: a second beat
		_was = _label.modulate
		_since = 0.0
	_since += delta / maxf(Engine.time_scale, 0.01)
	var k := clampf(_since / f("close"), 0.0, 1.0)
	_mat.set_shader_parameter("edge", Vector3(_was.r, _was.g, _was.b))
	_mat.set_shader_parameter("ring", 1.0 + f("wider") * pow(1.0 - k, 2.0))
	_mat.set_shader_parameter("show", minf(_since / 0.08, 1.0))
	_mat.set_shader_parameter("hot", 1.0 - k)


static func _mesh(text: String) -> ArrayMesh:
	if _meshes.has(text):
		return _meshes[text]
	var lines: Array = []
	var x := 0.0
	for ch: String in text:
		for l: PackedVector2Array in D42Combo.shape(D42Words.bold(), 100, ch):
			var out := PackedVector2Array()
			for p in l:
				out.append(Vector2(p.x + x, -p.y))
			lines.append(out)
		x += D42Words.bold().get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
	var box := Rect2()
	for i in lines.size():
		for p in lines[i] as PackedVector2Array:
			box = Rect2(p, Vector2.ZERO) if box.size == Vector2.ZERO and box.position == Vector2.ZERO else box.expand(p)
	var c := box.get_center()
	for i in lines.size():
		lines[i] = Transform2D(0.0, -c) * (lines[i] as PackedVector2Array)
	var ring := PackedVector2Array()
	var r := box.size.length() / 2.0 + f("room")
	for i in 42:
		ring.append(Vector2.from_angle(TAU * i / 40.0) * r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for dark: bool in [true, false]:
		for l: PackedVector2Array in lines:
			_line(st, l, f("edge") * (2.0 if dark else 1.0), Color(0, 0, 0, 0.5) if dark else Color.WHITE, 0.0)
		_line(st, ring, f("ring") * (2.2 if dark else 1.0), Color(0, 0, 0, 0.4) if dark else Color(1, 1, 1, 0.9), 1.0)
	_meshes[text] = st.commit()
	return _meshes[text]


## A closed line with a width (its first two points come again at the end).
static func _line(st: SurfaceTool, line: PackedVector2Array, wide: float, colour: Color, uv: float) -> void:
	var n := line.size() - 2
	var a: Array = []
	var b: Array = []
	for j in n:
		var d1 := (line[j] - line[(j - 1 + n) % n]).normalized()
		var d2 := (line[(j + 1) % n] - line[j]).normalized()
		var side := (d1 + d2).normalized().orthogonal()
		var o := side * wide / 2.0 / maxf(absf(side.dot(d2.orthogonal())), 0.45)
		a.append(line[j] - o)
		b.append(line[j] + o)
	for j in n:
		var j2 := (j + 1) % n
		for v: Vector2 in [a[j], b[j], b[j2], a[j], b[j2], a[j2]]:
			st.set_color(colour)
			st.set_uv(Vector2(uv, 0))
			st.add_vertex(Vector3(v.x, v.y, 0.0))
