class_name D4Hud
extends CanvasLayer
## On-screen controls and fight display for the Draft 4 fight.
## Milestone 2:
##  - Left: the movement stick. Right side: drag to turn the camera.
##  - Right: ATTACK (big), COUNTER and DASH buttons (placeholder layout).
##  - Milestone 5: an arrow on a ring around the screen centre for each
##    attacker whose
##    counter icon shows while he is off screen.
##  - Combo counter near the top left (display only; resets when Player 1
##    is hit).
##  - Milestone 9: Player 1's health bar, top left (the only health bar;
##    red below [d4_health] low_health_fraction), with the combo counter
##    under it; the full-screen end screen when the police arrive, with
##    Restart.
##  - A small debug readout, filled in by the owner.

signal attack_pressed
signal dash_pressed
signal counter_pressed
signal restart_pressed

const HEALTH_BAR_SIZE := Vector2(420, 30)

var touch: TouchControls
var debug_label: Label
var combo_label: Label
var _meter: D42Combo
## Milestone 7: "Drivers left: N", top right.
var drivers_left_label: Label
## Draft 20: "Enemies left: %d" on the roof.
var left_text := "Drivers left: %d"
## Milestone 10: the countdown, top centre (red in the last [countdown]
## warning_time seconds).
var countdown_label: Label
var _warning_time := 10.0
var player: D4Player
## For the edge arrows (Milestone 5).
var fight: D4Fight
var _edge: Control
var _edge_margin := 60.0

var _root: Control
var _health_back: ColorRect
var _health_fill: ColorRect
## Draft 7: the last health shown (a rise flashes the bar); flashes so far.
var _last_health := -1.0
var heal_flashes := 0
var _health_text: Label
var _low_fraction := 0.25
## Draft 14 ([d14_hud] health_glow): a glow (and a shake on damage) on the bar.
const _HUD_SCRIPT := preload("res://scripts/ui/hud.gd")
var _health_glow: Panel
var _health_glow_tween: Tween
var _health_shake_tween: Tween
var health_glows := 0  # for tests
var _end_screen: Control


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	touch = TouchControls.new()
	_root.add_child(touch)
	_add_button("ATTACK", 230.0, Color(0.85, 0.2, 0.15), Vector2(-290, -300), func() -> void: attack_pressed.emit())
	_add_button("COUNTER", 170.0, Color(0.95, 0.7, 0.1), Vector2(-500, -230), func() -> void: counter_pressed.emit())
	_add_button("DASH", 150.0, Color(0.3, 0.65, 0.3), Vector2(-230, -500), func() -> void: dash_pressed.emit())
	_edge_margin = Config.value("d4_counter", "edge_margin")
	_edge = Control.new()
	_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if D29Alarm.none():      # (Draft 30.1: nothing)
		pass
	elif D29Alarm.on():      # (Draft 29.8: one steady sign instead)
		_root.add_child(D29Alarm.fight(self))
	else:
		_edge.draw.connect(_draw_edge_arrows)
	_root.add_child(_edge)

	_make_health_bar()

	combo_label = Label.new()
	combo_label.position = Vector2(40, 75)
	combo_label.add_theme_font_size_override("font_size", 44)
	combo_label.add_theme_color_override("font_color", Color(1, 0.85, 0.2))
	combo_label.add_theme_color_override("font_outline_color", Color.BLACK)
	combo_label.add_theme_constant_override("outline_size", 10)
	combo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(combo_label)
	if D42Combo.on():      # Draft 42: the meter below
		combo_label.visible = false
		_meter = D42Combo.new()
		_root.add_child(_meter)

	drivers_left_label = Label.new()
	drivers_left_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	drivers_left_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	drivers_left_label.position = Vector2(-460, 30)
	drivers_left_label.size = Vector2(420, 60)
	drivers_left_label.add_theme_font_size_override("font_size", 40)
	drivers_left_label.add_theme_color_override("font_color", Color(1, 1, 1))
	drivers_left_label.add_theme_color_override("font_outline_color", Color.BLACK)
	drivers_left_label.add_theme_constant_override("outline_size", 10)
	drivers_left_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(drivers_left_label)

	countdown_label = Label.new()
	countdown_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.position = Vector2(-150, 20)
	countdown_label.size = Vector2(300, 70)
	countdown_label.add_theme_font_size_override("font_size", 56)
	countdown_label.add_theme_color_override("font_outline_color", Color.BLACK)
	countdown_label.add_theme_constant_override("outline_size", 12)
	countdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(countdown_label)
	_warning_time = float(Config.value("countdown", "warning_time"))

	debug_label = Label.new()
	debug_label.position = Vector2(40, 140)
	debug_label.add_theme_font_size_override("font_size", 22)
	debug_label.add_theme_color_override("font_outline_color", Color.BLACK)
	debug_label.add_theme_constant_override("outline_size", 6)
	debug_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(debug_label)
	# Draft 7 ([d7_hud] hide_debug_on_phone): no debug text on a phone
	if OS.has_feature("mobile") and bool(Config.value("d7_hud", "hide_debug_on_phone")):
		debug_label.visible = false


func _process(_delta: float) -> void:
	_step_tube()
	if _meter:
		_meter.player = player
	if player:
		combo_label.text = "%d HITS" % player.combo if player.combo >= 2 else ""
		set_health(player.health, player.max_health)
	if fight:
		drivers_left_label.text = left_text % fight.drivers_left()
	if not D29Alarm.on():
		_edge.queue_redraw()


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


## An arrow for each off-screen driver whose counter icon shows, on a ring
## around the middle of the screen, pointing his way as seen from above
## (behind Player 1 = the bottom of the ring), clear of the buttons.
func _draw_edge_arrows() -> void:
	if fight == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var size := _edge.size
	var centre := size / 2.0
	var ring := centre - Vector2.ONE * _edge_margin
	ring.x = minf(ring.x, ring.y * 1.4)
	var color: Color = Config.value("d4_counter", "icon_color")
	var right := cam.global_transform.basis.x
	right.y = 0.0
	var forward := -cam.global_transform.basis.z
	forward.y = 0.0
	for d: Node3D in fight.drivers:
		var light: bool = d.light_open()
		if not d.counter_open() and not light:
			continue
		var at: Vector3 = d.spark.global_position if light else d.icon.global_position
		var col: Color = Config.value("d4_attacks", "light_spark_color") if light else color
		if not cam.is_position_behind(at) and Rect2(Vector2.ZERO, size).has_point(cam.unproject_position(at)):
			continue
		var to: Vector3 = d.global_position - (fight.player.global_position if fight.player else cam.global_position)
		var dir := Vector2(to.dot(right.normalized()), -to.dot(forward.normalized()))
		if dir.length() < 0.01:
			dir = Vector2.DOWN
		dir = dir.normalized()
		var spot := centre + dir * ring
		var side := Vector2(-dir.y, dir.x)
		_edge.draw_circle(spot, 30.0, Color(0.1, 0.05, 0.0, 0.8))
		_edge.draw_circle(spot, 26.0, col)
		_edge.draw_colored_polygon(PackedVector2Array([spot + dir * 48.0, spot + dir * 28.0 + side * 14.0, spot + dir * 28.0 - side * 14.0]), col)
		if not light:
			_edge.draw_string(ThemeDB.fallback_font, spot + Vector2(-6, 12), "!", HORIZONTAL_ALIGNMENT_CENTER, -1, 34, Color(0.1, 0.05, 0.0))


## Milestone 9: the health bar, top left.
func _make_health_bar() -> void:
	_low_fraction = float(Config.value("d4_health", "low_health_fraction"))
	_health_back = ColorRect.new()
	_health_back.color = Color(0, 0, 0, 0.6)
	_health_back.position = Vector2(40, 30)
	_health_back.size = HEALTH_BAR_SIZE + Vector2(6, 6)
	_health_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Config.has_value("d14_hud", "health_glow") and bool(Config.value("d14_hud", "health_glow")):
		_health_glow = _HUD_SCRIPT._make_glow(_health_back.position, _health_back.size)
		_root.add_child(_health_glow)  # (behind the bar)
	_root.add_child(_health_back)
	_health_fill = ColorRect.new()
	_health_fill.position = Vector2(3, 3)
	_health_fill.size = HEALTH_BAR_SIZE
	_health_fill.color = Color(0.2, 0.8, 0.3)
	_health_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health_back.add_child(_health_fill)
	_tube = D42Tube.put(_health_back, "d42_health", health_share)      # Draft 42: a glass tube with a red liquid
	if _tube:
		_health_back.color = Color(0, 0, 0, 0)
		_health_fill.self_modulate.a = 0.0
		_text_shown = bool(Config.value("d42_health", "show_text"))
	_health_text = Label.new()
	_health_text.position = Vector2(10, 0)
	_health_text.size = HEALTH_BAR_SIZE
	_health_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_health_text.add_theme_font_size_override("font_size", 20)
	_health_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_health_text.add_theme_constant_override("outline_size", 6)
	_health_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health_text.visible = _text_shown
	_health_back.add_child(_health_text)


var _tube: D42Tube
var _text_shown := true


func _step_tube() -> void:
	if _tube:
		_tube.low = 1.0 if health_share() < _low_fraction else 0.0
		var lit: Color = _health_fill.modulate - Color(1, 1, 1, 0)      # (the flash of a cure)
		_tube.flash = Color(maxf(lit.r, 0.0), maxf(lit.g, 0.0), maxf(lit.b, 0.0), 0.35)


## Fills Player 1's health bar.
func set_health(health: float, max_health: float) -> void:
	var share := clampf(health / max_health, 0.0, 1.0) if max_health > 0.0 else 0.0
	_health_fill.size.x = HEALTH_BAR_SIZE.x * share
	_health_fill.color = Color(0.9, 0.2, 0.15) if share < _low_fraction else Color(0.2, 0.8, 0.3)
	# Draft 7 ([d7_hud] health_shown_max): the same health, shown on a smaller
	# scale (800 shows as 100); rounded up, so it reads 0 only when he is down
	var shown_max := float(Config.value("d7_hud", "health_shown_max"))
	if shown_max > 0.0 and max_health > 0.0:
		_health_text.text = "PLAYER 1   %d / %d" % [ceili(share * shown_max - 0.001), roundi(shown_max)]
	else:
		_health_text.text = "PLAYER 1   %d / %d" % [roundi(health), roundi(max_health)]
	# Draft 7 Milestone 4: a short flash when health goes up ([d7_heal]).
	if health > _last_health + 0.5 and _last_health >= 0.0:
		var t := float(Config.value("d7_heal", "flash_time"))
		_health_fill.modulate = Config.value("d7_heal", "flash_color") * 2.0
		create_tween().tween_property(_health_fill, "modulate", Color.WHITE, t)
		heal_flashes += 1
	if _health_glow and _last_health >= 0.0 and absf(health - _last_health) > 0.5 and max_health > 0.0:
		_glow_health(health - _last_health, max_health)
	_last_health = health


## The health bar's fill share (for tests).
func health_share() -> float:
	return _health_fill.size.x / HEALTH_BAR_SIZE.x


## True once the end screen is showing.
func is_end_screen_shown() -> bool:
	return _end_screen != null and _end_screen.visible


## Full-screen end screen (the police arrived): title, text and a Restart
## button. The fight buttons and stick are hidden.
func show_end_screen(title: String, text: String, button := "RESTART") -> void:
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
	again.text = "  %s  " % button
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


## Milestone 10: shows the countdown ("2:59"), red near the end.
func set_countdown(seconds: float) -> void:
	countdown_label.text = clock(seconds)
	countdown_label.add_theme_color_override("font_color", Color(1, 0.25, 0.2) if seconds <= _warning_time else Color.WHITE)


## Seconds as m:ss, rounded up (it shows 0:00 only when time is up).
static func clock(seconds: float) -> String:
	var s := ceili(maxf(seconds, 0.0))
	return "%d:%02d" % [s / 60, s % 60]


## Draft 14: health changed by `change`: a green glow on a heal, a red glow and
## a small shake on damage, stronger for bigger changes (on the 100 scale).
func _glow_health(change: float, max_health: float) -> void:
	var full := maxf(float(Config.value("d14_hud", "health_glow_full_at")), 0.01)
	var strength := clampf(0.35 + absf(change) / max_health * 100.0 / full, 0.35, 1.0)
	var color: Color = Config.value("d14_hud", "health_heal_color" if change > 0.0 else "health_damage_color")
	_health_glow_tween = _HUD_SCRIPT.flash_glow(_health_glow, color, strength, float(Config.value("d14_hud", "health_glow_time")), _health_glow_tween)
	health_glows += 1
	if change < 0.0:
		if _health_shake_tween and _health_shake_tween.is_valid():
			_health_shake_tween.kill()
		var home := Vector2(40, 30)
		var amp := float(Config.value("d14_hud", "health_shake")) * strength
		_health_shake_tween = create_tween()
		for i in 4:
			_health_shake_tween.tween_property(_health_back, "position", home + Vector2(amp * (1.0 if i % 2 == 0 else -1.0), 0.0), 0.04)
		_health_shake_tween.tween_property(_health_back, "position", home, 0.04)


## Draft 18: a retry without a new fight (D18Escape): the end screen goes.
func clear_end_screen() -> void:
	if _end_screen:
		_end_screen.queue_free()
		_end_screen = null
	touch.visible = true
