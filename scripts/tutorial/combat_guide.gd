class_name CombatGuide
extends PanelContainer
## Draft 14 U7: the Combat Guide, opened from the pause menu ([combat_guide]
## in data/draft4.cfg). One card per mechanic: an icon, its name, two lines
## of English and the real control (TutorialUI.label_for: the touch button
## on a phone, the key from the input map on a computer). At the bottom:
## "Replay tutorial" and "Back". It works while the game is paused.

signal back_pressed
signal replay_pressed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 40.0
	offset_right = -40.0
	offset_top = 30.0
	offset_bottom = -30.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.06, 0.07, 0.96)
	style.border_color = Color(1, 0.85, 0.2, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	add_theme_stylebox_override("panel", style)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var title := Label.new()
	title.text = str(Config.value("combat_guide", "title"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	v.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	for c: Array in Config.value("combat_guide", "cards"):
		grid.add_child(_card(c))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	v.add_child(row)
	var replay := _button("REPLAY TUTORIAL")
	replay.pressed.connect(func() -> void: replay_pressed.emit())
	row.add_child(replay)
	var back := _button("BACK")
	back.pressed.connect(func() -> void: back_pressed.emit())
	row.add_child(back)


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(260, 64)
	b.add_theme_font_size_override("font_size", 26)
	return b


## One card: [name, line 1, line 2, control, colour, icon].
func _card(c: Array) -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.13, 0.15, 1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", style)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	card.add_child(h)
	var icon := GuideIcon.new()
	icon.color = c[4] if c.size() > 4 else Color.GRAY
	icon.kind = str(c[5]) if c.size() > 5 else ""
	icon.custom_minimum_size = Vector2(64, 64)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)
	var name_ := Label.new()
	name_.text = str(c[0])
	name_.add_theme_font_size_override("font_size", 22)
	name_.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	v.add_child(name_)
	for i in [1, 2]:
		var l := Label.new()
		l.text = str(c[i])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 16)
		v.add_child(l)
	var ctrl := str(c[3])
	if ctrl != "":
		var l := Label.new()
		l.text = "Control: " + (TutorialUI.label_for(ctrl) if TutorialUI.CONTROLS.has(ctrl) else ctrl)
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", Color(0.6, 0.85, 1))
		v.add_child(l)
	return card


## A small drawn icon on a coloured disc (no font glyphs needed).
class GuideIcon extends Control:
	var color := Color.GRAY
	var kind := ""

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0 - 2.0
		draw_circle(c, r, color)
		draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, 0.8), 2.5, true)
		var w := Color.WHITE
		var s := r * 0.55
		match kind:
			"target":
				draw_arc(c, s, 0.0, TAU, 32, w, 3.0, true)
				draw_circle(c, s * 0.3, w)
			"fist":
				draw_rect(Rect2(c - Vector2(s * 0.8, s * 0.55), Vector2(s * 1.6, s * 1.1)), w)
				for i in 4:
					draw_line(c + Vector2(-s * 0.8 + s * 0.4 * i, -s * 0.55), c + Vector2(-s * 0.8 + s * 0.4 * i, s * 0.1), color, 2.0)
			"bang", "bang2":
				var xs := [0.0] if kind == "bang" else [-s * 0.45, s * 0.45]
				for x: float in xs:
					draw_rect(Rect2(c + Vector2(x - s * 0.15, -s), Vector2(s * 0.3, s * 1.3)), w)
					draw_circle(c + Vector2(x, s * 0.75), s * 0.18, w)
			"dash":
				for x in [-0.5, 0.2]:
					draw_polyline(PackedVector2Array([c + Vector2(s * x, -s * 0.7), c + Vector2(s * (x + 0.5), 0), c + Vector2(s * x, s * 0.7)]), w, 4.0, true)
			"switch":
				draw_line(c + Vector2(-s, -s * 0.35), c + Vector2(s, -s * 0.35), w, 3.0)
				draw_polyline(PackedVector2Array([c + Vector2(s * 0.6, -s * 0.7), c + Vector2(s, -s * 0.35), c + Vector2(s * 0.6, 0)]), w, 3.0)
				draw_line(c + Vector2(s, s * 0.35), c + Vector2(-s, s * 0.35), w, 3.0)
				draw_polyline(PackedVector2Array([c + Vector2(-s * 0.6, 0), c + Vector2(-s, s * 0.35), c + Vector2(-s * 0.6, s * 0.7)]), w, 3.0)
			"down":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 0.5), c + Vector2(s, -s * 0.5), c + Vector2(0, s * 0.7)]), w)
			"star":
				var pts := PackedVector2Array()
				for i in 10:
					var a := -PI / 2.0 + i * PI / 5.0
					pts.append(c + Vector2(cos(a), sin(a)) * (s if i % 2 == 0 else s * 0.45))
				draw_colored_polygon(pts, w)
			"smoke":
				draw_line(c + Vector2(-s, s * 0.5), c + Vector2(s * 0.5, s * 0.5), w, 5.0)
				draw_circle(c + Vector2(s * 0.7, s * 0.5), s * 0.15, Color(1, 0.4, 0.1))
				for i in 3:
					draw_arc(c + Vector2(-s * 0.4 + i * s * 0.3, -s * 0.1 - i * s * 0.25), s * 0.25, PI, TAU, 10, w, 2.0)
			"blade":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.2, s * 0.3), c + Vector2(-s * 0.2, s * 0.3)]), w)
				draw_line(c + Vector2(-s * 0.5, s * 0.35), c + Vector2(s * 0.5, s * 0.35), w, 4.0)
				draw_line(c + Vector2(0, s * 0.35), c + Vector2(0, s), w, 4.0)
			"pull":
				draw_line(c + Vector2(s, 0), c + Vector2(-s, 0), w, 4.0)
				draw_polyline(PackedVector2Array([c + Vector2(-s * 0.4, -s * 0.5), c + Vector2(-s, 0), c + Vector2(-s * 0.4, s * 0.5)]), w, 4.0)
			"phone":
				draw_rect(Rect2(c - Vector2(s * 0.45, s), Vector2(s * 0.9, s * 2.0)), w)
				draw_rect(Rect2(c - Vector2(s * 0.3, s * 0.75), Vector2(s * 0.6, s * 1.2)), color)
			"ally":
				draw_rect(Rect2(c - Vector2(s, s * 0.2), Vector2(s * 2.0, s * 0.4)), w)
				draw_rect(Rect2(c - Vector2(s * 0.2, s), Vector2(s * 0.4, s * 2.0)), w)
			"heart":
				draw_circle(c + Vector2(-s * 0.4, -s * 0.2), s * 0.45, w)
				draw_circle(c + Vector2(s * 0.4, -s * 0.2), s * 0.45, w)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.85, 0), c + Vector2(s * 0.85, 0), c + Vector2(0, s * 0.9)]), w)
			"clock":
				draw_arc(c, s, 0.0, TAU, 32, w, 3.0, true)
				draw_line(c, c + Vector2(0, -s * 0.7), w, 3.0)
				draw_line(c, c + Vector2(s * 0.5, 0), w, 3.0)
			"flag":
				draw_line(c + Vector2(-s * 0.6, -s), c + Vector2(-s * 0.6, s), w, 3.0)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.6, -s), c + Vector2(s * 0.8, -s * 0.6), c + Vector2(-s * 0.6, -s * 0.2)]), w)
			"hud":
				draw_rect(Rect2(c - Vector2(s, s * 0.7), Vector2(s * 2.0, s * 1.4)), w, false, 3.0)
				draw_line(c + Vector2(-s * 0.8, -s * 0.4), c + Vector2(-s * 0.1, -s * 0.4), w, 3.0)
				draw_circle(c + Vector2(s * 0.6, -s * 0.4), s * 0.15, w)
			"person":
				draw_circle(c + Vector2(0, -s * 0.45), s * 0.35, w)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.6, s * 0.9), c + Vector2(s * 0.6, s * 0.9), c + Vector2(s * 0.4, 0), c + Vector2(-s * 0.4, 0)]), w)
