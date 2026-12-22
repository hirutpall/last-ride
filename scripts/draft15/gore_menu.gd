class_name GoreMenu
extends PanelContainer
## Draft 15 (designer change): the GORE page of the pause menu. One on/off
## switch per GoreSettings option, a DEFAULTS button and BACK. Works while
## the game is paused; each change is saved at once.

signal back_pressed

var _checks := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_CENTER)
	var w := 620.0
	var h := 120.0 + 74.0 * GoreSettings.options().size() + 110.0
	offset_left = -w / 2.0
	offset_right = w / 2.0
	offset_top = -h / 2.0
	offset_bottom = h / 2.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.06, 0.07, 0.96)
	style.border_color = Color(0.75, 0.1, 0.08, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 26
	style.content_margin_right = 26
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	add_theme_stylebox_override("panel", style)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	var title := Label.new()
	title.text = "GORE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.9, 0.15, 0.1))
	v.add_child(title)
	var note := Label.new()
	note.text = str(Config.value("d18_age", "locked_note") if GoreSettings.locked() else Config.value("gore_menu", "note"))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 20)
	note.modulate = Color(1, 1, 1, 0.7)
	v.add_child(note)
	for o: Array in GoreSettings.options():
		var c := CheckButton.new()
		c.text = String(o[1])
		c.focus_mode = Control.FOCUS_NONE
		c.custom_minimum_size = Vector2(0, 62)
		c.add_theme_font_size_override("font_size", 28)
		c.button_pressed = GoreSettings.gore() if String(o[0]) == "gore" else GoreSettings.on(String(o[0]))
		c.disabled = GoreSettings.locked()
		var key := String(o[0])
		c.toggled.connect(func(value: bool) -> void: GoreSettings.set_on(key, value); _refresh())
		v.add_child(c)
		_checks[key] = c
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	v.add_child(row)
	var defaults := _button("DEFAULTS")
	defaults.pressed.connect(_defaults)
	row.add_child(defaults)
	var back := _button("BACK")
	back.pressed.connect(func() -> void: back_pressed.emit())
	row.add_child(back)


func _defaults() -> void:
	GoreSettings.reset()
	_refresh()


## Shows what each switch does now (the master GORE switch turns others off).
func _refresh() -> void:
	for k: String in _checks:
		(_checks[k] as CheckButton).set_pressed_no_signal(GoreSettings.gore() if k == "gore" else GoreSettings.on(k))


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(220, 64)
	b.add_theme_font_size_override("font_size", 26)
	return b
