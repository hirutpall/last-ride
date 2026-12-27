class_name D16LocationMenu
extends CanvasLayer
## Draft 16: the menu at the start of the game: four large city buttons
## ([d16_menu] cities: [name, playable, Kannada-free subtitle]). A playable
## city (Bengaluru) starts the game (signal chosen); the others flash
## "COMING SOON" and do nothing. Shown once per launch: restarts and the
## tutorial's own reload skip it (static shown).

signal chosen(city: String)

static var shown := false

var _soon: Label
var _soon_tween: Tween
var buttons := {}


## True when the menu should open now ([d16_menu] enabled, not yet shown
## since the game was opened).
static func wanted() -> bool:
	return Config.has_value("d16_menu", "enabled") and bool(Config.value("d16_menu", "enabled")) and not shown


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var shade := ColorRect.new()
	shade.color = Config.value("d16_menu", "backdrop")
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 26)
	root.add_child(v)
	var title := Label.new()
	title.text = str(Config.value("d16_menu", "title"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", Config.value("d16_menu", "title_color"))
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	v.add_child(title)
	var pick := Label.new()
	pick.text = str(Config.value("d16_menu", "prompt"))
	pick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pick.add_theme_font_size_override("font_size", 36)
	v.add_child(pick)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 30)
	v.add_child(grid)
	var size: Vector2 = Config.value("d16_menu", "button_size")
	for c: Array in Config.value("d16_menu", "cities"):
		grid.add_child(_city(String(c[0]), bool(c[1]), String(c[2]), size))
	_soon = Label.new()
	_soon.text = str(Config.value("d16_menu", "soon_text"))
	_soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_soon.add_theme_font_size_override("font_size", 64)
	_soon.add_theme_color_override("font_color", Config.value("d16_menu", "soon_color"))
	_soon.add_theme_constant_override("outline_size", 12)
	_soon.add_theme_color_override("font_outline_color", Color.BLACK)
	_soon.modulate.a = 0.0
	v.add_child(_soon)


func _city(city: String, playable: bool, sub: String, size: Vector2) -> Button:
	if city == "Gauhati" and not D29Scene.on():  # Draft 29: [d29_city] enabled = false: COMING SOON as before
		playable = false
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = size
	b.text = ""
	var color: Color = Config.value("d16_menu", "city_color" if playable else "locked_color")
	for state: String in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = color.darkened(0.25 if state == "pressed" else (0.0 if state == "normal" else -0.1))
		s.border_color = Color(1, 1, 1, 0.85) if playable else Color(1, 1, 1, 0.3)
		s.set_border_width_all(4)
		s.set_corner_radius_all(18)
		b.add_theme_stylebox_override(state, s)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var name_l := Label.new()
	name_l.text = city.to_upper()
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.add_theme_font_size_override("font_size", 54)
	name_l.add_theme_constant_override("outline_size", 8)
	name_l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_l)
	var sub_l := Label.new()
	sub_l.text = sub if playable else str(Config.value("d16_menu", "soon_tag"))
	sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_l.add_theme_font_size_override("font_size", 26)
	sub_l.modulate = Color(1, 1, 1, 0.85)
	sub_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sub_l)
	if not playable:
		name_l.modulate = Color(1, 1, 1, 0.55)
	b.pressed.connect(func() -> void: press(city))
	b.set_meta("playable", playable)
	buttons[city] = b
	return b


## A city button pressed (tests call this too).
func press(city: String) -> void:
	var b: Button = buttons.get(city)
	if b == null:
		return
	if not bool(b.get_meta("playable")):
		AudioCues.play("choice_tick")
		_flash_soon()
		return
	AudioCues.play("convo_start")
	shown = true
	chosen.emit(city)
	queue_free()


func _flash_soon() -> void:
	if _soon_tween and _soon_tween.is_valid():
		_soon_tween.kill()
	_soon.modulate.a = 1.0
	_soon.scale = Vector2.ONE
	_soon_tween = create_tween().set_ignore_time_scale(true)
	_soon_tween.tween_interval(float(Config.value("d16_menu", "soon_time")))
	_soon_tween.tween_property(_soon, "modulate:a", 0.0, 0.4)


## Read by tests: "COMING SOON" is showing.
func soon_showing() -> bool:
	return _soon.modulate.a > 0.0
