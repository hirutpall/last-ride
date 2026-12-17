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
##  - A small debug readout, filled in by the owner.

signal attack_pressed
signal dash_pressed
signal counter_pressed

var touch: TouchControls
var debug_label: Label
var combo_label: Label
var player: D4Player
## For the edge arrows (Milestone 5).
var fight: D4Fight
var _edge: Control
var _edge_margin := 60.0

var _root: Control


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
	_edge.draw.connect(_draw_edge_arrows)
	_root.add_child(_edge)

	combo_label = Label.new()
	combo_label.position = Vector2(40, 30)
	combo_label.add_theme_font_size_override("font_size", 44)
	combo_label.add_theme_color_override("font_color", Color(1, 0.85, 0.2))
	combo_label.add_theme_color_override("font_outline_color", Color.BLACK)
	combo_label.add_theme_constant_override("outline_size", 10)
	combo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(combo_label)

	debug_label = Label.new()
	debug_label.position = Vector2(40, 100)
	debug_label.add_theme_font_size_override("font_size", 22)
	debug_label.add_theme_color_override("font_outline_color", Color.BLACK)
	debug_label.add_theme_constant_override("outline_size", 6)
	debug_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(debug_label)


func _process(_delta: float) -> void:
	if player:
		combo_label.text = "%d HITS" % player.combo if player.combo >= 2 else ""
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
