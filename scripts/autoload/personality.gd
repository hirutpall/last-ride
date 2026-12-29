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
var _guide: Control  # Draft 14 U7: the Combat Guide while open
var _gore: Control  # Draft 15: the GORE options page while open
var _banner_tween: Tween
var _palace_button: Button  # Draft 22, testing: to the palace and back
var _anew_button: Button     # Draft 24, testing: the island from the beginning (only there)
var _island_button: Button  # Draft 24, testing: to the island and back
var _icon: LevelIcon


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # the pause menu works while paused
	_build_ui()
	if not "--script" in OS.get_cmdline_args() and not "-s" in OS.get_cmdline_args():   # (tests start what they like)
		(func() -> void:
			await get_tree().process_frame
			D24Auto.offer(get_tree())).call_deferred()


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
	if LevelIcon.d14():  # Draft 14: no banner or level text; the icon pops on every point
		if value != old:
			_icon.pop(level_index(), signi(value - old))
		if now != before:
			AudioCues.play("level_sting")
			level_changed.emit(now)
		return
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
	if D27Graphics.on():
		add_child(D27Graphics.new())
		add_child(D27Counters.new())
	if D27Cheats.on():
		add_child(D27Cheats.new())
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
	var items: Array = []
	if D28Checkpoint.on():  # Draft 28
		items.append([D28Checkpoint._s("button"), _again.bind(false)])
		items.append([D28Checkpoint._s("button_scene"), _again.bind(true)])
	if Config.has_value("tutorial", "enabled") and bool(Config.value("tutorial", "enabled")):
		# Draft 14 U7: the Combat Guide and the tutorial replay.
		items.append_array([["COMBAT GUIDE", _open_guide], ["REPLAY TUTORIAL", replay_tutorial]])
	if Config.has_value("gore_menu", "enabled") and bool(Config.value("gore_menu", "enabled")):
		items.append(["GORE", _open_gore])  # Draft 15: the GORE options
	if Config.has_value("d18_skip", "enabled") and bool(Config.value("d18_skip", "enabled")):
		items.append([str(Config.value("d18_skip", "button")), _skip_area])  # Draft 18: for testing
	if Config.has_value("d22_test", "enabled") and bool(Config.value("d22_test", "enabled")):
		items.append([str(Config.value("d22_test", "button")), _palace])  # Draft 22: for testing, until the story goes there
	if D24Scene.on():
		items.append([str(Config.value("d24_island", "button")), _island])  # Draft 24: for testing
		items.append([str(Config.value("d24_island", "anew")), _island_anew])
	if D36Scene.on():
		items.append([str(Config.value("d36_port", "button")), _port])  # Draft 36: for testing
	if D29Scene.on():
		items.append([str(Config.value("d29_city", "to_menu")), _city_menu])  # Draft 29
	if D27Graphics.on():
		items.append([str(D27Graphics.c("button")), _open_settings])  # Draft 27: graphics (the street lights too), cheats
	elif D18StreetLights.on():
		items.append([D18StreetLights.button_text(), D18StreetLights.next_level])  # Draft 18
	if D34Credits.on():
		items.append([str(Config.value("d34_credits", "title")), _open_credits])  # Draft 34
	if not items.is_empty():
		var half := minf(160.0 + 45.0 * items.size(), 520.0)
		_pause_panel.offset_left = -260.0  # (offsets: it is already on screen)
		_pause_panel.offset_right = 260.0
		_pause_panel.offset_top = -half
		_pause_panel.offset_bottom = half
		box.add_theme_constant_override("separation", 18)
		# Draft 28: more lines than the screen is high: two columns.
		var two := items.size() > 7
		var holder: Container = box
		if two:
			holder = GridContainer.new()
			(holder as GridContainer).columns = 2
			holder.add_theme_constant_override("h_separation", 16)
			holder.add_theme_constant_override("v_separation", 14)
			holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			box.add_child(holder)
			half = minf(170.0 + 42.0 * ceili(items.size() / 2.0), 520.0)
			_pause_panel.offset_left = -450.0
			_pause_panel.offset_right = 450.0
			_pause_panel.offset_top = -half
			_pause_panel.offset_bottom = half
		for item: Array in items:
			var b := Button.new()
			b.text = item[0]
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(340, 70)
			b.add_theme_font_size_override("font_size", 28)
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			b.pressed.connect(item[1])
			if item[1] == _palace:
				b.name = "Palace"
				_palace_button = b
			if two:
				b.custom_minimum_size.x = 420
				b.add_theme_font_size_override("font_size", 25)
			if item[1] == _island_anew:
				b.name = "IslandAnew"
				_anew_button = b
			if item[1] == _city_menu:
				b.name = "CityMenu"
			if item[1] == _island:
				b.name = "IslandTest"
				_island_button = b
			if item[1] == D18StreetLights.next_level:
				b.name = "StreetLights"
				b.custom_minimum_size.x = 440
				b.pressed.connect(func() -> void: b.text = D18StreetLights.button_text())
			holder.add_child(b)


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
	if is_instance_valid(_guide):  # Draft 14 U7: Esc closes the guide first
		_close_guide()
		return
	if is_instance_valid(_settings):  # Draft 27: and the SETTINGS page
		_close_settings()
		return
	if is_instance_valid(_credits):  # Draft 34: and the CREDITS page
		_close_credits()
		return
	if is_instance_valid(_gore):  # Draft 15: and the GORE page
		_close_gore()
		return
	var tree := get_tree()
	tree.paused = not tree.paused
	_pause_panel.visible = tree.paused
	if _palace_button:
		_palace_button.text = str(Config.value("d22_test", "back" if _in_palace() else "button"))
	if _anew_button:
		_anew_button.visible = _on_island()
	if _island_button:
		_island_button.text = str(Config.value("d22_test", "back") if _on_island() else Config.value("d24_island", "button"))
	_pause_level.text = "Personality: %s" % level()
	_pause_level.visible = not LevelIcon.d14()  # Draft 14: no personality text


## Draft 28: from the last checkpoint, or from the last cinematic (D28Checkpoint).
func _again(film: bool) -> void:
	get_tree().paused = false
	_pause_panel.visible = false
	if get_tree().current_scene is D36Scene:  # Draft 36: the port
		D36Scene.restart(get_tree(), film)
		return
	if get_tree().current_scene is D33Scene:  # Draft 33: the inside of the school, from its gate
		D22Swap.again(get_tree())
		return
	if get_tree().current_scene is D29Scene:  # Draft 29: the checkpoints belong to Bengaluru; here: from where he was
		D29Scene.leaving(get_tree())
		D22Swap.again(get_tree())
		return
	D28Checkpoint.restart(get_tree(), film)


## Draft 18 (testing): on to the next area (skip_area of the scene: main.gd, D28PalaceSteps, D24Scene).
func _skip_area() -> void:
	get_tree().paused = false
	_pause_panel.visible = false
	var scene := get_tree().current_scene
	if scene and scene.has_method("skip_area"):
		scene.skip_area()


## Draft 29: back to the city menu, from wherever he is.
func _city_menu() -> void:
	D24Auto.leaving(get_tree())
	D29Scene.leaving(get_tree())
	get_tree().paused = false
	_pause_panel.visible = false
	D17GameSpeed.reset()
	AudioCues.stop_all()
	D18Story.suit = false
	D16LocationMenu.shown = false
	D22Swap.to(get_tree(), "res://scenes/main.tscn")


func _in_palace() -> bool:
	if get_tree().current_scene == null:
		return false
	var path := get_tree().current_scene.scene_file_path
	return path == str(Config.value("d22_test", "scene")) or D23Wake.on() and path == str(Config.value("d23_wake", "scene"))  # Draft 23


func _island_anew() -> void:
	get_tree().paused = false
	_pause_panel.visible = false
	D24Save.forget()
	D24Scene.go(get_tree())


func _on_island() -> bool:
	return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == str(Config.value("d24_island", "scene"))


## Draft 24 (testing): to the island, or from there back to the start of the game.
func _island() -> void:
	var back := _on_island()
	D29Scene.leaving(get_tree())
	if back:
		D24Auto.leaving(get_tree())
	get_tree().paused = false
	_pause_panel.visible = false
	if back:
		D17GameSpeed.reset()
		AudioCues.stop_all()
		D18Story.suit = false
		D22Swap.to(get_tree(), "res://scenes/main.tscn")
	else:
		D24Scene.go(get_tree())


## Draft 36 (testing): to the port, or from there back to the start of the game.
func _port() -> void:
	if get_tree().current_scene is D36Scene:
		_city_menu()
		return
	D24Auto.leaving(get_tree())
	D29Scene.leaving(get_tree())
	get_tree().paused = false
	_pause_panel.visible = false
	D36Scene.go(get_tree())


## Draft 22 (testing): to the palace, or from there back to the start of the game.
func _palace() -> void:
	D24Auto.leaving(get_tree())
	D29Scene.leaving(get_tree())
	var to := "res://scenes/main.tscn" if _in_palace() else str(Config.value("d22_test", "scene"))
	get_tree().paused = false
	_pause_panel.visible = false
	D17GameSpeed.reset()
	AudioCues.stop_all()
	if to == "res://scenes/main.tscn":
		D18Story.suit = false
	D22Swap.to(get_tree(), to)


## Draft 14 U7: the Combat Guide over the pause menu.
func _open_guide() -> void:
	if is_instance_valid(_guide):
		return
	var layer := CanvasLayer.new()  # above everything, the tutorial's subtitles too
	layer.layer = 110
	layer.name = "CombatGuideLayer"
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_guide = load("res://scripts/tutorial/combat_guide.gd").new()
	_guide.name = "CombatGuide"
	layer.add_child(_guide)
	_pause_panel.visible = false
	_guide.back_pressed.connect(_close_guide)
	_guide.replay_pressed.connect(replay_tutorial)


func _close_guide() -> void:
	if is_instance_valid(_guide):
		_guide.get_parent().queue_free()  # (its layer)
	_guide = null
	_pause_panel.visible = get_tree().paused


## Draft 15: the GORE options page over the pause menu.
func _open_gore() -> void:
	if is_instance_valid(_gore):
		return
	var layer := CanvasLayer.new()
	layer.layer = 110
	layer.name = "GoreMenuLayer"
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_gore = load("res://scripts/draft15/gore_menu.gd").new()
	_gore.name = "GoreMenu"
	layer.add_child(_gore)
	_pause_panel.visible = false
	_gore.back_pressed.connect(_close_gore)


func _close_gore() -> void:
	if is_instance_valid(_gore):
		_gore.get_parent().queue_free()
	_gore = null
	_pause_panel.visible = get_tree().paused


var _settings: D27Settings

## Draft 27: graphics and cheats.
func _open_credits() -> void:
	if is_instance_valid(_credits):
		return
	var layer := CanvasLayer.new()
	layer.layer = 110
	layer.name = "CreditsLayer"
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_credits = D34Credits.new()
	layer.add_child(_credits)
	_pause_panel.visible = false
	_credits.back_pressed.connect(_close_credits)


func _close_credits() -> void:
	_credits.get_parent().queue_free()
	_credits = null
	_pause_panel.visible = get_tree().paused


var _credits: D34Credits


func _open_settings() -> void:
	if is_instance_valid(_settings):
		return
	var layer := CanvasLayer.new()
	layer.layer = 110
	layer.name = "SettingsLayer"
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_settings = D27Settings.new()
	_settings.name = "Settings"
	layer.add_child(_settings)
	_pause_panel.visible = false
	_settings.back_pressed.connect(_close_settings)


func _close_settings() -> void:
	if is_instance_valid(_settings):
		_settings.get_parent().queue_free()
	_settings = null
	_pause_panel.visible = get_tree().paused


## Read by tests: the GORE page is open.
func gore_open() -> bool:
	return _gore != null and is_instance_valid(_gore)


## Read by tests: the guide is open.
func guide_open() -> bool:
	return _guide != null and is_instance_valid(_guide)


## Draft 14 U7: replay the tutorial: the scene reloads (as a restart) and the
## tutorial runs first.
func replay_tutorial() -> void:
	load("res://scripts/tutorial/tutorial_mode.gd").replay_next = true
	_close_guide()
	get_tree().paused = false
	_pause_panel.visible = false
	var scene := get_tree().current_scene
	if scene and scene.has_method("_restart"):
		scene._restart()
	else:
		AudioCues.stop_all()
		D22Swap.again(get_tree())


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
	# Draft 14 ([d14_hud] personality_icon): a pop and a tint on every point change.
	var _pop := 0.0  # seconds left of the pop
	var _tint := 0.0  # 1 -> 0 as the tint settles
	var _tint_dir := 0

	static func d14() -> bool:
		return Config.has_value("d14_hud", "personality_icon") and bool(Config.value("d14_hud", "personality_icon"))

	## Draft 14: the meter moved (any amount): pop, tint green (down) or red (up).
	func pop(new_level: int, direction: int) -> void:
		level = maxi(new_level, 0)
		_pop = float(Config.value("d14_hud", "icon_pop_time"))
		_tint = 1.0
		_tint_dir = direction
		queue_redraw()

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func show_change(new_level: int, direction: int) -> void:
		level = maxi(new_level, 0)
		arrow = direction
		arrow_left = float(Config.value("d6_personality", "change_time")) if direction != 0 else 0.0
		_pulse = 1.0 if direction != 0 else 0.0
		queue_redraw()

	func _process(delta: float) -> void:
		if _pop > 0.0 or _tint > 0.0:
			var dt := delta / maxf(Engine.time_scale, 0.01) if not get_tree().paused else delta
			_pop = maxf(_pop - dt, 0.0)
			_tint = maxf(_tint - dt / maxf(float(Config.value("d14_hud", "icon_tint_time")), 0.01), 0.0)
			queue_redraw()
		if arrow_left > 0.0 or _pulse > 0.0:
			# real time, so slow motion and pausing don't stretch it
			var real := delta / maxf(Engine.time_scale, 0.01) if not get_tree().paused else delta
			arrow_left = maxf(arrow_left - real, 0.0)
			_pulse = maxf(_pulse - real * 3.0, 0.0)
			queue_redraw()

	func _draw() -> void:
		if d14():
			_draw_d14()
			return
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



	## Draft 14: five stylised level icons drawn from shapes, on the level's
	## badge colour: 0 Civilian (a person), 1 Bad Civilian (a fist),
	## 2 Cracked Civilian (a cracked disc), 3 Dangerous (a warning sign),
	## 4 Criminal (a skull). It pops 1.0 -> icon_pop_scale -> 1.0 over
	## icon_pop_time s and is tinted green (down) or red (up) while it settles.
	func _draw_d14() -> void:
		var colors: Array = Config.value("d6_personality", "icon_colors")
		var c := Color(colors[clampi(level, 0, colors.size() - 1)])
		if _tint > 0.0 and _tint_dir != 0:
			var t: Color = Config.value("d14_hud", "icon_up_color" if _tint_dir > 0 else "icon_down_color")
			c = c.lerp(t, _tint)
		var total := maxf(float(Config.value("d14_hud", "icon_pop_time")), 0.01)
		var k := 1.0 - _pop / total  # 0 -> 1 over the pop
		var s := 1.0 + (float(Config.value("d14_hud", "icon_pop_scale")) - 1.0) * sin(k * PI) if _pop > 0.0 else 1.0
		var mid := size * 0.5
		draw_set_transform(mid * (1.0 - s), 0.0, Vector2(s, s))
		var r := size.x * 0.5
		if _tint > 0.0 and _tint_dir != 0:  # the glow ring while it settles
			draw_circle(mid, r * 1.12, Color(c.r, c.g, c.b, 0.45 * _tint))
		draw_circle(mid, r, Color(0, 0, 0, 0.55))
		draw_circle(mid, r * 0.86, c)
		draw_arc(mid, r * 0.86, 0.0, TAU, 40, Color.BLACK, 3.0, true)
		var ink := Color(0, 0, 0, 0.85)
		match level:
			0:  # a person: head and shoulders
				draw_circle(mid + Vector2(0, -r * 0.22), r * 0.2, ink)
				var sh := PackedVector2Array()
				for i in 13:
					var a := PI + PI * i / 12.0
					sh.append(mid + Vector2(cos(a) * r * 0.42, r * 0.45 + sin(a) * r * 0.38))
				draw_colored_polygon(sh, ink)
			1:  # a fist: a block with four knuckles and a thumb
				draw_rect(Rect2(mid + Vector2(-r * 0.38, -r * 0.12), Vector2(r * 0.76, r * 0.5)), ink)
				for i in 4:
					draw_circle(mid + Vector2(-r * 0.285 + r * 0.19 * i, -r * 0.16), r * 0.1, ink)
				draw_rect(Rect2(mid + Vector2(-r * 0.46, r * 0.02), Vector2(r * 0.14, r * 0.3)), ink)
			2:  # a cracked disc
				draw_arc(mid, r * 0.45, 0.0, TAU, 32, ink, r * 0.12, true)
				draw_polyline(PackedVector2Array([mid + Vector2(-r * 0.1, -r * 0.6), mid + Vector2(r * 0.08, -r * 0.2),
						mid + Vector2(-r * 0.08, r * 0.05), mid + Vector2(r * 0.12, r * 0.6)]), ink, r * 0.09, true)
			3:  # a warning sign: a triangle with "!"
				var tri := PackedVector2Array([mid + Vector2(0, -r * 0.55), mid + Vector2(r * 0.55, r * 0.42), mid + Vector2(-r * 0.55, r * 0.42)])
				draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), ink, r * 0.1, true)
				draw_rect(Rect2(mid + Vector2(-r * 0.05, -r * 0.25), Vector2(r * 0.1, r * 0.38)), ink)
				draw_circle(mid + Vector2(0, r * 0.26), r * 0.06, ink)
			_:  # a skull
				draw_circle(mid + Vector2(0, -r * 0.08), r * 0.4, ink)
				draw_rect(Rect2(mid + Vector2(-r * 0.22, r * 0.18), Vector2(r * 0.44, r * 0.28)), ink)
				draw_circle(mid + Vector2(-r * 0.16, -r * 0.08), r * 0.11, c)
				draw_circle(mid + Vector2(r * 0.16, -r * 0.08), r * 0.11, c)
				for i in 3:
					draw_rect(Rect2(mid + Vector2(-r * 0.14 + r * 0.11 * i, r * 0.3), Vector2(r * 0.04, r * 0.16)), c)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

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
