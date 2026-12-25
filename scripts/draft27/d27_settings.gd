class_name D27Settings
extends PanelContainer
## Draft 27: the SETTINGS page of the pause menu: GRAPHICS (D27Graphics) on the left, CHEATS (D27Cheats) on the right.
## Every button goes one step on; each change counts at once. Words: [d27_graphics], [d27_cheats].

signal back_pressed

var _rows := {}
var _said: Label
var _field: LineEdit
var _presets: Array[Button] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_CENTER)
	var w := 1560.0 if D27Cheats.on() else 800.0
	offset_left = -w / 2.0
	offset_right = w / 2.0
	offset_top = -500.0
	offset_bottom = 500.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.06, 0.07, 0.96)
	style.border_color = Color(0.75, 0.55, 0.15, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(24)
	add_theme_stylebox_override("panel", style)
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 40)
	add_child(both)
	var left := _column(both, str(D27Graphics.c("title")))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	left.add_child(row)
	for named: String in D27Graphics.c("presets"):
		var b := _button(named, 170)
		b.set_meta("named", named)
		b.pressed.connect(func() -> void:
			D27Graphics.preset(named)
			_fill())
		row.add_child(b)
		_presets.append(b)
	for k: String in D27Graphics.KEYS:
		var b := _button("", 720)
		b.name = k
		b.pressed.connect(func() -> void:
			D27Graphics.put(k, (D27Graphics.value(k) + 1) % (D27Graphics.c(k) as Array).size())
			_fill())
		left.add_child(b)
		_rows[k] = b
	left.add_child(_label(str(D27Graphics.c("note")), 20))
	var back := _button("BACK", 260)
	back.name = "Back"
	back.pressed.connect(func() -> void: back_pressed.emit())
	left.add_child(back)
	if D27Cheats.on():
		_cheats(_column(both, str(D27Cheats.c("title"))))
	_fill()


func _cheats(v: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	_field = LineEdit.new()
	_field.placeholder_text = str(D27Cheats.c("field"))
	_field.custom_minimum_size = Vector2(480, 64)
	_field.add_theme_font_size_override("font_size", 28)
	_field.text_submitted.connect(func(_s: String) -> void: _typed())
	row.add_child(_field)
	var ok := _button("OK", 200)
	ok.name = "Ok"
	ok.pressed.connect(_typed)
	row.add_child(ok)
	_said = _label(str(D27Cheats.c("hint")), 24)
	_said.custom_minimum_size.y = 60
	_said.modulate = Color(1.0, 0.85, 0.4)
	v.add_child(_said)


func _typed() -> void:
	_said.text = D27Cheats.me.type(_field.text)
	_field.text = ""
	_field.release_focus()


func _fill() -> void:
	for k: String in _rows:
		(_rows[k] as Button).text = "%s:  %s" % [str((D27Graphics.c("names") as Dictionary)[k]), str((D27Graphics.c(k) as Array)[D27Graphics.value(k)][0])]
	var now := D27Graphics.preset_now()
	for b in _presets:
		b.modulate = Color(1.0, 0.8, 0.3) if b.get_meta("named") == now else Color.WHITE


func _column(on_: Node, title: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size.x = 720
	on_.add_child(v)
	var l := _label(title, 40)
	l.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
	v.add_child(l)
	return v


func _label(s: String, size_: int) -> Label:
	var l := Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size_)
	return l


func _button(s: String, wide: float) -> Button:
	var b := Button.new()
	b.text = s
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(wide, 64)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 27)
	return b
