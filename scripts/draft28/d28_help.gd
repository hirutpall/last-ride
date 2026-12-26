class_name D28Help
extends Control
## Draft 28: the HELP sign over a friend who is down: a red disc with a white cross, his name and how far; is he out of the picture,
## then at its edge with an arrow towards him. Used by D28Downed (palace, island) and D28RoofHelp (rooftop fight).
##   help.at = {name: place in the world}; empty = nothing is drawn. Numbers: [d28_downed].

var at := {}
var done := 0.0           # 0 .. 1 of a revive: the ring round the sign
var _font: Font


static func make(on: Node) -> D28Help:
	var h := D28Help.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(h)
	if on.get_child_count() > 1:
		on.move_child(h, 0)
	return h


func _process(_delta: float) -> void:
	if not at.is_empty() or visible:
		visible = not at.is_empty()
		queue_redraw()


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _font == null:
		_font = ThemeDB.fallback_font
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	for who: String in at:
		var p: Vector3 = at[who]
		var s := cam.unproject_position(p)
		var behind := cam.is_position_behind(p)
		var mid := size / 2.0
		var room := Rect2(Vector2(90, 130), size - Vector2(180, 330))
		var out := behind or not room.has_point(s)
		var way := (s - mid).normalized() * (-1.0 if behind else 1.0)
		if out:
			if way.length() < 0.5:
				way = Vector2.DOWN
			var half := room.size / 2.0
			s = room.get_center() + way * minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
		var r := 30.0
		for i in 3:
			draw_arc(s, r + 6.0 + i * 6.0 + beat * 8.0, 0, TAU, 40, Color(1.0, 0.15, 0.1, (0.5 - i * 0.14) * beat), 6.0, true)
		draw_circle(s, r, Color(0.85, 0.06, 0.05))
		draw_arc(s, r, 0, TAU, 40, Color.WHITE, 3.0, true)
		draw_rect(Rect2(s - Vector2(5, 17), Vector2(10, 34)), Color.WHITE)
		draw_rect(Rect2(s - Vector2(17, 5), Vector2(34, 10)), Color.WHITE)
		if done > 0.0:
			draw_arc(s, r + 9.0, -PI / 2, -PI / 2 + TAU * done, 40, Color(0.3, 1.0, 0.45), 9.0, true)
		if out:
			var side := way.orthogonal()
			draw_colored_polygon(PackedVector2Array([s + way * (r + 34.0), s + way * (r + 12.0) + side * 13.0, s + way * (r + 12.0) - side * 13.0]), Color(1.0, 0.2, 0.12))
		var t := "%s  %s  %d m" % [str(Config.value("d28_downed", "sign")), who, int(cam.global_position.distance_to(p))]
		var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var q := Vector2(clampf(s.x - w / 2.0, 10.0, size.x - w - 10.0), s.y - r - 24.0 if not out else s.y + r + 40.0)
		draw_string_outline(_font, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Color.BLACK)
		draw_string(_font, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.9, 0.85))
