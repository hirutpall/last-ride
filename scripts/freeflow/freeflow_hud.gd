class_name FreeflowHud
extends CanvasLayer
## On-screen controls and fight display for the Draft 3 freeflow fight.
##  - Left: the movement stick. Right side: drag to turn the camera.
##  - Right: ATTACK (big), COUNTER and DODGE buttons (placeholder layout).
##  - A red "!" at the screen edge points at any driver winding up an attack
##    who is off screen or behind the camera, so a hit from behind is never
##    a surprise (GDD "Off-screen attackers").
##  - Player 1's health bar, top left: the only health bar (drivers have
##    none). It turns red below 25%.
##  - The end screen (full screen) when the police arrive, with Restart.
##  - A small debug readout (under the health bar), filled in by the owner.
##  - "Drivers left: N", top right: drivers not yet out for good (plus any
##    on their way after the call).
##  - The 180 s countdown, top centre (red in the last 10 s).

signal attack_pressed
signal counter_pressed
signal dodge_pressed
signal restart_pressed

const EDGE_MARGIN := 70.0

var touch: TouchControls
var debug_label: Label
var fight: FreeflowFight
var camera: Camera3D

var _edge_icons := {}
var _root: Control
var _health_back: ColorRect
var _health_fill: ColorRect
var _health_text: Label
var _low_fraction := 0.25
var _end_screen: Control
var drivers_left_label: Label
var countdown_label: Label
var _warning_time := 10.0
const HEALTH_BAR_SIZE := Vector2(420, 30)


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	touch = TouchControls.new()
	_root.add_child(touch)

	_add_button("ATTACK", 230.0, Color(0.85, 0.2, 0.15), Vector2(-290, -300), func() -> void: attack_pressed.emit())
	_add_button("COUNTER", 170.0, Color(0.15, 0.45, 0.85), Vector2(-520, -230), func() -> void: counter_pressed.emit())
	_add_button("DODGE", 150.0, Color(0.3, 0.65, 0.3), Vector2(-230, -500), func() -> void: dodge_pressed.emit())

	_low_fraction = Config.value("player_health", "low_health_fraction")
	_health_back = ColorRect.new()
	_health_back.color = Color(0, 0, 0, 0.6)
	_health_back.position = Vector2(40, 30)
	_health_back.size = HEALTH_BAR_SIZE + Vector2(6, 6)
	_health_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_health_back)
	_health_fill = ColorRect.new()
	_health_fill.position = Vector2(3, 3)
	_health_fill.size = HEALTH_BAR_SIZE
	_health_fill.color = Color(0.2, 0.8, 0.3)
	_health_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health_back.add_child(_health_fill)
	_health_text = Label.new()
	_health_text.position = Vector2(12, 3)
	_health_text.add_theme_font_size_override("font_size", 20)
	_health_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_health_text.add_theme_constant_override("outline_size", 5)
	_health_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health_back.add_child(_health_text)

	drivers_left_label = Label.new()
	drivers_left_label.anchor_left = 1.0
	drivers_left_label.anchor_right = 1.0
	drivers_left_label.offset_left = -360
	drivers_left_label.offset_right = -40
	drivers_left_label.offset_top = 24
	drivers_left_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	drivers_left_label.add_theme_font_size_override("font_size", 34)
	drivers_left_label.add_theme_color_override("font_outline_color", Color.BLACK)
	drivers_left_label.add_theme_constant_override("outline_size", 8)
	drivers_left_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(drivers_left_label)

	_warning_time = Config.value("countdown", "warning_time")
	countdown_label = Label.new()
	countdown_label.anchor_left = 0.5
	countdown_label.anchor_right = 0.5
	countdown_label.offset_left = -120
	countdown_label.offset_right = 120
	countdown_label.offset_top = 14
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.add_theme_font_size_override("font_size", 52)
	countdown_label.add_theme_color_override("font_outline_color", Color.BLACK)
	countdown_label.add_theme_constant_override("outline_size", 10)
	countdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(countdown_label)

	debug_label = Label.new()
	debug_label.position = Vector2(40, 80)
	debug_label.add_theme_font_size_override("font_size", 22)
	debug_label.add_theme_color_override("font_outline_color", Color.BLACK)
	debug_label.add_theme_constant_override("outline_size", 6)
	debug_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(debug_label)


## Connects to a fight: edge icons for off-screen attackers, the health bar.
func watch(f: FreeflowFight, cam: Camera3D) -> void:
	fight = f
	camera = cam
	f.player_health_changed.connect(set_health)
	set_health(f.player.health, f.player.max_health)
	f.drivers_left_changed.connect(set_drivers_left)
	set_drivers_left(f.drivers_left())


## Shows the countdown as MM:SS (rounded up, so it reads 03:00 at the start
## and 00:00 only when time is really up).
func set_countdown(seconds: float) -> void:
	var whole := ceili(maxf(seconds, 0.0))
	countdown_label.text = "%02d:%02d" % [whole / 60, whole % 60]
	countdown_label.add_theme_color_override("font_color",
			Color(1, 0.25, 0.2) if seconds <= _warning_time else Color.WHITE)


func set_drivers_left(count: int) -> void:
	drivers_left_label.text = "Drivers left: %d" % count


## Fills Player 1's health bar.
func set_health(health: float, max_health: float) -> void:
	var share := clampf(health / max_health, 0.0, 1.0) if max_health > 0.0 else 0.0
	_health_fill.size.x = HEALTH_BAR_SIZE.x * share
	_health_fill.color = Color(0.9, 0.2, 0.15) if share < _low_fraction else Color(0.2, 0.8, 0.3)
	_health_text.text = "PLAYER 1   %d / %d" % [roundi(health), roundi(max_health)]


## The health bar's fill share (for tests).
func health_share() -> float:
	return _health_fill.size.x / HEALTH_BAR_SIZE.x


## True once the end screen is showing.
func is_end_screen_shown() -> bool:
	return _end_screen != null and _end_screen.visible


## Full-screen end screen (police arrived): title, text and a Restart button.
## The fight buttons are hidden.
func show_end_screen(title: String, text: String) -> void:
	for child in _root.get_children():
		if child is TouchButton or child == touch:
			child.visible = false
	_end_screen = ColorRect.new()
	(_end_screen as ColorRect).color = Color(0, 0, 0, 0.75)
	_end_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_end_screen)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_screen.add_child(centre)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 30)
	centre.add_child(box)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 64)
	t.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	box.add_child(t)
	var body := Label.new()
	body.text = text
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_size_override("font_size", 30)
	box.add_child(body)
	var again := Button.new()
	again.text = "  RESTART  "
	again.add_theme_font_size_override("font_size", 36)
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	again.custom_minimum_size = Vector2(300, 90)
	for look in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.85, 0.2, 0.15) if look != "pressed" else Color(0.6, 0.12, 0.1)
		style.set_corner_radius_all(16)
		again.add_theme_stylebox_override(look, style)
	again.pressed.connect(func() -> void: restart_pressed.emit())
	box.add_child(again)


func _add_button(text: String, size: float, color: Color, offset: Vector2, on_press: Callable) -> void:
	var b := TouchButton.new()
	b.setup(text, size, color)
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = offset.x
	b.offset_top = offset.y
	b.offset_right = offset.x + size
	b.offset_bottom = offset.y + size
	b.pressed.connect(on_press)
	_root.add_child(b)


func _process(_delta: float) -> void:
	if fight == null or camera == null or D29Alarm.none():
		return
	var view := _root.get_viewport_rect().size
	for d in fight.drivers:
		var icon: Label = _edge_icons.get(d)
		if icon == null:
			icon = _make_edge_icon()
			_edge_icons[d] = icon
		var head := d.global_position + Vector3.UP * 2.0
		var behind := camera.is_position_behind(head)
		var screen := camera.unproject_position(head)
		var on_screen := not behind and Rect2(Vector2.ZERO, view).grow(-20).has_point(screen)
		icon.visible = d.is_counterable() and not on_screen
		if icon.visible:
			# Point from the screen centre towards him, pinned to the edge.
			var centre := view / 2.0
			var dir := screen - centre
			if behind:
				dir = -dir
			if dir.length() < 1.0:
				dir = Vector2(0, 1)
			var scale := minf((centre.x - EDGE_MARGIN) / maxf(absf(dir.x), 0.001),
					(centre.y - EDGE_MARGIN) / maxf(absf(dir.y), 0.001))
			icon.position = centre + dir * scale - icon.size / 2.0


func _make_edge_icon() -> Label:
	var icon := Label.new()
	icon.text = "!"
	icon.size = Vector2(80, 100)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 90)
	icon.add_theme_color_override("font_color", Color(1, 0.2, 0.1))
	icon.add_theme_color_override("font_outline_color", Color.BLACK)
	icon.add_theme_constant_override("outline_size", 12)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.visible = false
	_root.add_child(icon)
	return icon
