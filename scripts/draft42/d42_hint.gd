class_name D42Hint
extends Control
## Draft 42 ([d42_hint]): the box round a hint that pops in: clear dark glass, a thin outline that opens from the middle, bright corners and a
## light that runs once round it. It hangs behind the hint's own label and fits its text. AudioCues.hints() gives one to every hint;
##   D42Hint.attach(label, [other labels in the same box])

var labels: Array = []
var _text := ""
var _t := 9.0


static func f(key: String) -> float:
	return float(Config.value("d42_hint", key))


static func attach(label: Label, more: Array = []) -> void:
	if not Config.has_value("d42_hint", "enabled") or not bool(Config.value("d42_hint", "enabled")):
		return
	var h: D42Hint = label.get_node_or_null("D42Hint")
	if h == null:
		h = D42Hint.new()
		h.name = "D42Hint"
		h.show_behind_parent = true
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.process_mode = Node.PROCESS_MODE_ALWAYS
		h.labels = [label]
		label.add_child(h)
	h.labels.append_array(more)


func _process(delta: float) -> void:
	var first: Label = labels[0]
	var all := ""
	if not first.get_parent() is Container and first.is_visible_in_tree():      # (in a box of its own already)
		for l: Label in labels:
			if l.visible and l.modulate.a > 0.05:
				all += l.text.strip_edges() + "|"
	if all.replace("|", "") == "":
		visible = false
		_text = ""
		return
	visible = true
	var plain := AudioCues._no_numbers(all)
	if plain != _text:      # (a count that runs does not open it again)
		_text = plain
		_t = 0.0
	_t += delta / maxf(Engine.time_scale, 0.01)
	var box := Rect2()
	for l: Label in labels:
		if l.text.strip_edges() == "" or not l.visible:
			continue
		var wraps := l.autowrap_mode != TextServer.AUTOWRAP_OFF
		var s := l.get_theme_font("font").get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x if wraps else -1.0, l.get_theme_font_size("font_size"))
		var at := Vector2(0.0, 0.0)
		match l.horizontal_alignment:
			HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_FILL: at.x = (l.size.x - s.x) / 2.0
			HORIZONTAL_ALIGNMENT_RIGHT: at.x = l.size.x - s.x
		match l.vertical_alignment:
			VERTICAL_ALIGNMENT_CENTER: at.y = (l.size.y - s.y) / 2.0
			VERTICAL_ALIGNMENT_BOTTOM: at.y = l.size.y - s.y
		var r := Rect2(at + (l.position - first.position if l != first else Vector2.ZERO), s)
		box = r if box.size == Vector2.ZERO else box.merge(r)
	box = box.grow_individual(f("room_x"), f("room_y"), f("room_x"), f("room_y"))
	position = box.position
	size = box.size
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / f("open"), 0.0, 1.0)
	var wide := 1.0 + 1.7 * pow(k - 1.0, 3.0) + 0.7 * pow(k - 1.0, 2.0)      # opens from the middle, a little too far, then back
	var r := Rect2(size.x * (1.0 - wide) / 2.0, 0.0, size.x * wide, size.y)
	if r.size.x < 8.0:
		return
	var glass := StyleBoxFlat.new()
	glass.bg_color = Config.value("d42_hint", "fill")
	glass.border_color = Config.value("d42_hint", "line")
	glass.set_border_width_all(int(f("line_width")))
	glass.set_corner_radius_all(int(f("round")))
	glass.anti_aliasing_size = 1.2
	draw_style_box(glass, r)
	# Bright corners.
	var c: Color = Config.value("d42_hint", "corner")
	c.a *= k
	var o := f("round")
	var arm := minf(f("arm"), r.size.y * 0.3)
	for q: Array in [[r.position, Vector2(1, 1)], [r.position + Vector2(r.size.x, 0), Vector2(-1, 1)], [r.end, Vector2(-1, -1)], [r.position + Vector2(0, r.size.y), Vector2(1, -1)]]:
		var d: Vector2 = q[1]
		var pts := PackedVector2Array([q[0] + Vector2(0, (o + arm) * d.y)])
		for i in 7:
			var a := PI / 2.0 * i / 6.0
			pts.append(q[0] + Vector2(o * (1.0 - cos(a)) * d.x, o * (1.0 - sin(a)) * d.y))
		pts.append(q[0] + Vector2((o + arm * 1.6) * d.x, 0))
		draw_polyline(pts, c, f("corner_width"), true)
	# A light runs along the upper and the lower line once.
	var run := (_t - f("open") * 0.6) / f("shine")
	if run > 0.0 and run < 1.0:
		for s: float in [0.0, 1.0]:
			var x := lerpf(r.position.x + o, r.end.x - o, run if s == 0.0 else 1.0 - run)
			var y := r.position.y + r.size.y * s
			for i in 6:
				var half := 46.0 * (1.0 - i / 6.0)
				draw_line(Vector2(maxf(x - half, r.position.x + o), y), Vector2(minf(x + half, r.end.x - o), y), Color(1, 1, 1, 0.22 * sin(run * PI)), 2.5, true)
