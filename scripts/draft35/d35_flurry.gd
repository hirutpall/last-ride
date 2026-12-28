class_name D35Flurry
extends Node
## Draft 35: whoever owns SUPER SPRINT has the button FLURRY (X) in the fist fights of Gauhati and the island (D20RoofSession): in a blue
## flash he is at the nearest enemy, a hail of quick punches, then at the next one. Nobody can hurt him meanwhile; then it needs a rest.
## Not for a man who can only be finished off (D4Driver.needs_finisher). The first time a hint, slowly (as D22First). Numbers: [d35_flurry].

var session: D20RoofSession
var fight: D4Fight
var player: D4Player
var wait := 0.0
var on_it := false
var landed := 0      # tests
var _button: TouchButton
var _flash: D35Flash
var _power := 0.0
var _hint: Label
var _hint_t := 0.0
var _t := 0.0


static func f(key: String) -> float:
	return float(Config.value("d35_flurry", key))


static func on(roof: D20Roof) -> bool:
	return Config.has_value("d35_flurry", "enabled") and bool(Config.value("d35_flurry", "enabled")) and roof is D22Arena and (roof as D22Arena).walk != null and (roof as D22Arena).walk.super_ != null and D35Sprint.owned()


func watch(s: D20RoofSession) -> void:
	name = "Flurry"
	session = s
	fight = s.fight
	player = s.player
	wait = f("first")
	D35Moves.give(player.rig)
	s.hud._add_button(str(Config.value("d35_flurry", "text")), f("button_size"), Config.value("d35_flurry", "colour"), Config.value("d35_flurry", "button_offset"), press)
	_button = s.hud._root.get_child(-1)
	_button.pivot_offset = Vector2.ONE * f("button_size") / 2
	_flash = D35Flash.new()
	add_child(_flash)
	_flash.make(player.rig, func() -> float: return _power)


func _unhandled_key_input(event: InputEvent) -> void:
	if player and player.keyboard_enabled and event.pressed and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_X:
		press()


func _foes() -> Array:
	var out := fight.drivers.filter(func(d: Node3D) -> bool:
		return is_instance_valid(d) and not d.is_out() and not d.is_down() and not d.needs_finisher() and not d.d7_opening_guard() and D4Player.flat_distance(d.global_position, player.global_position) < f("reach"))
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool: return D4Player.flat_distance(a.global_position, player.global_position) < D4Player.flat_distance(b.global_position, player.global_position))
	return out.slice(0, int(f("men")))


func ready_now() -> bool:
	if on_it or wait > 0.0 or fight.over or fight.finisher_running or fight.taunt_chain or player.locked or player.held:
		return false
	return (player.state == D4Player.State.FREE or player.state == D4Player.State.STRIKE and player._impact_done) and not _foes().is_empty()


func _process(delta: float) -> void:
	if fight == null:
		return
	var real := delta / maxf(Engine.time_scale, 0.05)
	_t += real
	wait = maxf(wait - delta, 0.0)
	_power = move_toward(_power, 0.75 if on_it else 0.0, real * 5.0)
	var yes := ready_now()
	_button.visible = not fight.over
	_button.modulate.a = 1.0 if yes or on_it else 0.35
	if yes and _hint == null and not D22First.knows("flurry"):
		_show_hint()
	if _hint:
		_hint_t += real
		_button.scale = Vector2.ONE * (1.0 + 0.1 * sin(_t * 9.0))
		_button.modulate = Color(1.35, 1.35, 1.6, 1.0)
		if _hint_t > 6.0 or fight.over:
			_no_hint()


func _show_hint() -> void:
	_hint = Label.new()
	_hint.text = str(Config.value("d35_flurry", "hint"))
	_hint.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hint.offset_top = 130
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 36)
	_hint.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0))
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override("outline_size", 12)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	session.hud._root.add_child(_hint)
	_hint_t = 0.0
	D17GameSpeed.slow("d35_flurry", f("hint_slow"))


func _no_hint() -> void:
	D17GameSpeed.clear("d35_flurry")
	D22First.learn("flurry")
	_button.scale = Vector2.ONE
	_button.modulate = Color.WHITE
	_hint.queue_free()
	_hint = null


func press() -> void:
	if not ready_now():
		return
	if _hint:
		_no_hint()
	var men := _foes()
	player._stop_tween()
	player.state = D4Player.State.FREE
	if player.start_execute("d35/blows") <= 0.0:
		return
	on_it = true
	wait = f("rest")
	player._execute_length = 6.0
	AudioCues.play("dash_whoosh", 0.9)
	AudioCues.play("sc_nitro_start", 1.6, -8.0)
	print("[D35Flurry] at %d men (d35_flurry.gd press; [d35_flurry])" % men.size())
	for e: Node3D in men:
		if not await _at(e):
			break
	on_it = false
	if is_instance_valid(player) and player.state == D4Player.State.EXECUTE:
		player._execute_length = 0.0


## One man: across to him, the punches. false: it is over.
func _at(e: Node3D) -> bool:
	if not _still() or not is_instance_valid(e) or e.is_out() or e.is_down():
		return _still()
	var way := (e.global_position - player.global_position) * Vector3(1, 0, 1)
	var to := e.global_position - way.normalized() * f("stands")
	to.y = 0.0
	player._face(way)
	player.rig.play("pk/sprint", 1.8, 0.03)
	player._tween = player.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var secs := clampf(way.length() / f("dash"), 0.05, 0.22)
	D28Solid.glide(player._tween, player, to, secs)
	await get_tree().create_timer(secs, false, true).timeout
	if not _still():
		return false
	player.rig.play("d35/blows", f("quick"), 0.03)
	for i in int(f("punches")):
		if not is_instance_valid(e) or e.is_out() or e.is_down():
			break
		var off := (e.global_position - player.global_position) * Vector3(1, 0, 1)
		if off.length() > 2.2:      # (somebody stood between them)
			break
		player._face(off)
		player.global_position += off.normalized() * clampf(off.length() - f("stands"), 0.0, 0.25)
		var clip := "strike_jab" if i % 2 == 0 else "strike_cross"
		player.move = clip
		player.target = e
		player._heavy = false
		e.take_strike(player, clip, false)
		player.stats.landed += 1
		player.combo += 1
		landed += 1
		fight.strike_landed.emit(e, false)
		await get_tree().create_timer(f("beat"), false, true).timeout
		if not _still():
			return false
	return true


func _still() -> bool:
	return is_inside_tree() and is_instance_valid(player) and player.state == D4Player.State.EXECUTE and not fight.over


func _exit_tree() -> void:
	D17GameSpeed.clear("d35_flurry")
