extends Node
## Global "Personality" (autoload), Draft 6 Milestone 7: the personality
## meter, 0 to 100, what Player 1 becomes (GDD "Personality meter"). It has
## no effect on gameplay yet; it is saved for later drafts.
##
##   Before the snap (main.gd -> pre_snap()): every option moves it, never
##     below 0, capped at [d6_personality] pre_snap_cap (39):
##       calm reply -1, snappy reply +4 (a timed-out reply counts as the
##       one picked), cigarettes for the driver -1, FOR YOU (or the driver
##       option locked) +2, a forced stop +3.
##   The snap (snap()): 40 + half the points so far (rounded down).
##   The fight (watch()): it never goes down; each execution adds 4, the
##     first lifts it to at least 60, executions stop at 79; the last
##     driver out (his finisher) or the countdown reaching 0 sets 100
##     (Criminal). A defeat leaves it as it is.
##
## The player sees only the level name: a short banner when the level
## changes (with the level_sting sound) and the pause menu (Esc or the
## pause button). Every number is in [d6_personality].

## The level changed (the banner shows it).
signal level_changed(level: String)

var value := 0
## Kept for later drafts: the meter at the snap (the points before it),
## and the number of executions.
var pre_snap_points := 0
var executions := 0
var snapped := false
## Draft 7 Milestone 7: the rage link has fired this game.
var rage_linked := false
## For tests: every reason the meter moved, in order ("snappy +4", ...).
var history: Array[String] = []

var _banner: Label
var _pause_button: Button
var _pause_panel: PanelContainer
var _pause_level: Label
var _banner_tween: Tween
var _icon: LevelIcon


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # the pause menu works while paused
	_build_ui()


## A new game: back to Civilian (main.gd _ready, and the test arena).
func reset() -> void:
	value = 0
	pre_snap_points = 0
	executions = 0
	snapped = false
	history.clear()
	rage_linked = false
	if not Meters.rage.changed.is_connected(_on_rage):
		Meters.rage.changed.connect(_on_rage)  # Draft 7 Milestone 7
	_banner.visible = false
	if _icon:
		_icon.show_change(0, 0)
	_save()


## The level's name for `v` (the current value by default).
func level(v: int = -1) -> String:
	if v < 0:
		v = value
	var names: Array = Config.value("d6_personality", "level_names")
	var starts: Array = Config.value("d6_personality", "level_starts")
	var i := 0
	for k in starts.size():
		if v >= int(starts[k]):
			i = k
	return String(names[i])


## The level's number, 0 (Civilian) to 4 (Criminal).
func level_index() -> int:
	return (Config.value("d6_personality", "level_names") as Array).find(level())


## A choice before the snap. `what`: calm, snappy, offer, for_you,
## forced_stop (the [d6_personality] key of its points).
func pre_snap(what: String) -> void:
	if snapped:
		return
	var points := int(Config.value("d6_personality", what))
	_move_to(clampi(value + points, 0, int(Config.value("d6_personality", "pre_snap_cap"))), "%s %+d" % [what, points])


## The driver snaps: 40 + half the points collected before it.
func snap() -> void:
	if snapped:
		return
	snapped = true
	pre_snap_points = value
	_move_to(int(Config.value("d6_personality", "snap_base")) + int(floor(value * float(Config.value("d6_personality", "snap_share")))), "snap")


## Hooks the fight: executions, the last driver out, the countdown at 0.
func watch(fight: D4Fight, execution: D5Execution, ending: D4Ending) -> void:
	if execution:
		execution.executed.connect(func(_d: Node3D) -> void: on_execution())
	fight.driver_out.connect(func(_d: Node3D) -> void:
		if fight.drivers_left() == 0 and not fight.player.is_defeated():
			criminal("last finisher"))
	if ending:
		ending.police_called.connect(func(why: String) -> void:
			if why == "time_up":
				criminal("time up"))


## An execution: +4, the first one to at least 60, never above 79.
func on_execution() -> void:
	executions += 1
	var v := value + int(Config.value("d6_personality", "execution"))
	if executions == 1:
		v = maxi(v, int(Config.value("d6_personality", "first_execution_min")))
	v = mini(v, int(Config.value("d6_personality", "execution_cap")))
	_move_to(maxi(v, value), "execution %d" % executions)


## The last finisher or the countdown at 0: Criminal (100).
func criminal(why: String) -> void:
	_move_to(int(Config.value("d6_personality", "criminal")), why)


func _move_to(v: int, why: String) -> void:
	var before := level()
	var old := value
	value = clampi(v, 0, 100)
	history.append("%s -> %d" % [why, value])
	_save()
	var now := level()
	if now != before:
		_icon.show_change(level_index(), signi(value - old))  # the HUD icon (level changes only)
		_show_banner(now)
		AudioCues.play("level_sting")
		level_changed.emit(now)


## Saved for later drafts and missions ([d6_personality] save_path).
func _save() -> void:
	var f := ConfigFile.new()
	f.set_value("personality", "value", value)
	f.set_value("personality", "level", level())
	f.set_value("personality", "pre_snap_points", pre_snap_points)
	f.set_value("personality", "executions", executions)
	f.save(String(Config.value("d6_personality", "save_path")))


# --- banner and pause menu -----------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50  # above the HUDs
	add_child(layer)

	_banner = Label.new()
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.position = Vector2(-400, float(Config.value("d6_personality", "banner_y")))
	_banner.size = Vector2(800, 90)
	_banner.add_theme_font_size_override("font_size", int(Config.value("d6_personality", "banner_font")))
	_banner.add_theme_color_override("font_color", Color(Config.value("d6_personality", "banner_color")))
	_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override("outline_size", 10)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	layer.add_child(_banner)

	var size := float(Config.value("d6_personality", "pause_button_size"))
	_pause_button = Button.new()
	_pause_button.text = "II"
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	var at: Array = Config.value("d6_personality", "pause_button_from_top_right")
	_pause_button.position = Vector2(-float(at[0]) - size, float(at[1]))
	_pause_button.size = Vector2(size, size)
	_pause_button.add_theme_font_size_override("font_size", int(size * 0.45))
	_pause_button.pressed.connect(toggle_pause)
	layer.add_child(_pause_button)

	# Designer change: the level icon on the HUD, left of the pause button.
	var icon_size := float(Config.value("d6_personality", "icon_size"))
	_icon = LevelIcon.new()
	_icon.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_icon.position = Vector2(-float(at[0]) - size - float(Config.value("d6_personality", "icon_gap")) - icon_size, float(at[1]) + (size - icon_size) / 2.0)
	_icon.size = Vector2(icon_size, icon_size)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_icon)
	_icon.show_change(0, 0)

	_pause_panel = PanelContainer.new()
	_pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	_pause_panel.position = Vector2(-260, -150)
	_pause_panel.size = Vector2(520, 300)
	_pause_panel.visible = false
	layer.add_child(_pause_panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 24)
	_pause_panel.add_child(box)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	box.add_child(title)
	_pause_level = Label.new()
	_pause_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_level.add_theme_font_size_override("font_size", 36)
	_pause_level.add_theme_color_override("font_color", Color(Config.value("d6_personality", "banner_color")))
	box.add_child(_pause_level)
	var resume := Button.new()
	resume.text = "RESUME"
	resume.focus_mode = Control.FOCUS_NONE
	resume.custom_minimum_size = Vector2(260, 80)
	resume.add_theme_font_size_override("font_size", 32)
	resume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	resume.pressed.connect(toggle_pause)
	box.add_child(resume)


func _show_banner(text: String) -> void:
	_banner.text = text.to_upper()
	_banner.visible = true
	_banner.modulate.a = 1.0
	if _banner_tween and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = create_tween().set_ignore_time_scale(true)
	_banner_tween.tween_interval(float(Config.value("d6_personality", "banner_time")))
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.4)
	_banner_tween.tween_callback(func() -> void: _banner.visible = false)


## Esc or the pause button: pauses the game and shows the level.
func toggle_pause() -> void:
	var tree := get_tree()
	tree.paused = not tree.paused
	_pause_panel.visible = tree.paused
	_pause_level.text = "Personality: %s" % level()


## Read by tests: the banner's text if it is showing, else "".
func banner_text() -> String:
	return _banner.text if _banner.visible else ""


func is_menu_open() -> bool:
	return _pause_panel.visible


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		toggle_pause()
		get_viewport().set_input_as_handled()


## Read by tests: the icon's level (0-4) and its last change arrow (+1 up,
## -1 down, 0 none showing).
func icon_state() -> Array:
	return [_icon.level, _icon.arrow if _icon.arrow_left > 0.0 else 0]


# --- the HUD icon ----------------------------------------------------------------

## Designer change: the personality level as an icon on the HUD: a round
## badge in the level's colour ([d6_personality] icon_colors) with one rank
## chevron per level above Civilian. Whenever the level changes (designer
## change: not for moves inside a level) it pulses and an arrow shows beside it for
## change_time seconds: up (red, more criminal) or down (green). The number
## stays hidden.
class LevelIcon extends Control:
	var level := 0
	var arrow := 0
	var arrow_left := 0.0
	var _pulse := 0.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func show_change(new_level: int, direction: int) -> void:
		level = maxi(new_level, 0)
		arrow = direction
		arrow_left = float(Config.value("d6_personality", "change_time")) if direction != 0 else 0.0
		_pulse = 1.0 if direction != 0 else 0.0
		queue_redraw()

	func _process(delta: float) -> void:
		if arrow_left > 0.0 or _pulse > 0.0:
			# real time, so slow motion and pausing don't stretch it
			var real := delta / maxf(Engine.time_scale, 0.01) if not get_tree().paused else delta
			arrow_left = maxf(arrow_left - real, 0.0)
			_pulse = maxf(_pulse - real * 3.0, 0.0)
			queue_redraw()

	func _draw() -> void:
		var colors: Array = Config.value("d6_personality", "icon_colors")
		var c := Color(colors[clampi(level, 0, colors.size() - 1)])
		var r := size.x * 0.5
		var mid := size * 0.5
		var grow := 1.0 + 0.18 * _pulse
		draw_circle(mid, r * grow, Color(0, 0, 0, 0.55))
		draw_circle(mid, r * 0.86 * grow, c)
		draw_arc(mid, r * 0.86 * grow, 0.0, TAU, 40, Color.BLACK, 3.0, true)
		# one chevron per level above Civilian, stacked from the bottom up;
		# Civilian gets a plain dot
		if level == 0:
			draw_circle(mid, r * 0.18, Color(0, 0, 0, 0.75))
		var w := r * 0.95
		var h := r * 0.28
		var step := r * 0.3
		var top := mid.y - step * (level - 1) * 0.5 - h * 0.5
		for i in level:
			var y := top + step * i
			draw_polyline(PackedVector2Array([Vector2(mid.x - w * 0.5, y), Vector2(mid.x, y + h), Vector2(mid.x + w * 0.5, y)]), Color(0, 0, 0, 0.8), r * 0.12, true)
		# the change arrow, beside the badge (left)
		if arrow_left > 0.0 and arrow != 0:
			var a := clampf(arrow_left / 0.4, 0.0, 1.0)
			var x := -r * 0.45
			var col := Color(0.95, 0.2, 0.15, a) if arrow > 0 else Color(0.3, 0.9, 0.35, a)
			var tip := mid.y - r * 0.45 if arrow > 0 else mid.y + r * 0.45
			var base := mid.y + r * 0.25 if arrow > 0 else mid.y - r * 0.25
			var pts := PackedVector2Array([Vector2(x, tip), Vector2(x - r * 0.35, base), Vector2(x + r * 0.35, base)])
			draw_colored_polygon(pts, col)
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(0, 0, 0, a), 2.0, true)


## Draft 7 Milestone 7: the rage link ([d7_personality]). The first time the
## driver's rage reaches rage_link before the snap, the meter rises to at
## least `floor` (Bad Civilian; the banner shows through _move_to).
func _on_rage(new_value: float, _old_value: float) -> void:
	if snapped or rage_linked or not bool(Config.value("d7_personality", "enabled")):
		return
	if new_value < float(Config.value("d7_personality", "rage_link")):
		return
	rage_linked = true
	var floor_value := int(Config.value("d7_personality", "floor"))
	print("[Personality] rage reached %d: meter %d -> at least %d (personality.gd _on_rage; [d7_personality])" % [int(new_value), value, floor_value])
	if value < floor_value:
		_move_to(floor_value, "rage %d" % int(Config.value("d7_personality", "rage_link")))
