class_name D34Credits
extends PanelContainer
## Draft 34: the CREDITS page of the pause menu ([d34_credits] lines). The ZapSplat line is required by its licence, word for word.

signal back_pressed


static func on() -> bool:
	return Config.has_value("d34_credits", "enabled") and bool(Config.value("d34_credits", "enabled"))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(900, 320)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.06, 0.07, 0.96)
	style.border_color = Color(0.75, 0.1, 0.08, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(28)
	add_theme_stylebox_override("panel", style)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 26)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(v)
	_text(v, str(Config.value("d34_credits", "title")), 44, Color(0.9, 0.15, 0.1))
	for l: String in Config.value("d34_credits", "lines"):
		_text(v, l, 28, Color.WHITE)
	var back := Button.new()
	back.text = "BACK"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size = Vector2(220, 64)
	back.add_theme_font_size_override("font_size", 26)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func() -> void: back_pressed.emit())
	v.add_child(back)


func _text(to: Node, s: String, size_: int, c: Color) -> void:
	var l := Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", c)
	to.add_child(l)
