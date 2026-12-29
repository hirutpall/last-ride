class_name D20Rage
extends Node
## Draft 20 step 5: Groom's Rage ([d20_rage]). The bar under Player 1's health fills with his
## hits (`per_hit`), counters (`per_counter`), team attacks and a successful taunt (D20Taunt).
## Full: the RAGE button (or the key) starts it. For `seconds` he is `faster`, every blow
## counts double (D20Enemy.take_strike asks `active`) and nothing breaks or counts on his
## stick (D20Weapon.unbreakable). A finisher holds the time still.
##   var r := D20Rage.new(); session.add_child(r); r.watch(session)

signal started
signal ended

var fight: D4Fight
var player: D4Player
var weapon: D20Weapon
var active := false
var full := 0.0  # 0 to 1
var left := 0.0
## For tests.
var times := 0
var _was := {}  # his numbers before
var _pace := 0.0
var _flames: D6Flames
var _button: TouchButton
var _back: ColorRect
var _bar: ColorRect
var _edge: TextureRect


static func on() -> bool:
	return Config.has_value("d20_rage", "enabled") and bool(Config.value("d20_rage", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d20_rage", key))


func watch(s: D20RoofSession) -> void:
	name = "Rage"
	fight = s.fight
	player = s.player
	weapon = s.weapon
	fight.strike_landed.connect(func(_d: Node3D, _heavy: bool) -> void: add(_f("per_hit")))
	fight.counter_landed.connect(func(_d: Node3D, _place: int) -> void: add(_f("per_counter")))
	_flames = D6Flames.new()
	player.add_child(_flames)
	if bool(Config.value("d22_streak", "in_rage")):  # Draft 22: the liquid light trails
		D22Streak.on(player, player.rig, func() -> bool: return active, float(Config.value("d22_streak", "rage_bright")), 0.06)
	if not InputMap.has_action("grooms_rage"):
		InputMap.add_action("grooms_rage")
		var k := InputEventKey.new()
		k.physical_keycode = OS.find_keycode_from_string(str(Config.value("d20_rage", "key")))
		InputMap.action_add_event("grooms_rage", k)
	s.hud._add_button("RAGE", _f("button_size"), Config.value("d20_rage", "color"), Config.value("d20_rage", "button_offset"), start)
	_button = s.hud._root.get_child(-1)
	_button.visible = false
	_back = ColorRect.new()
	_back.color = Color(0, 0, 0, 0.6)
	_back.position = Config.value("d20_rage", "bar_at")
	_back.size = Config.value("d20_rage", "bar_size")
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.hud._root.add_child(_back)
	_bar = ColorRect.new()
	_bar.position = Vector2(2, 2)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.add_child(_bar)
	if D42Tube.put(_back, "d42_rage", func() -> float: return _bar.size.x / maxf(_back.size.x - 4.0, 1.0)):      # Draft 42: yellow fire in a glass tube
		_back.color = Color(0, 0, 0, 0)
		_bar.self_modulate.a = 0.0
	# A red edge round the picture while it lasts.
	var g := Gradient.new()
	var red: Color = Config.value("d20_rage", "edge_color")
	g.set_color(0, Color(red, 0.0))
	g.set_color(1, red)
	g.set_offset(0, 0.62)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 128
	t.height = 72
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.08, 1.0)
	_edge = TextureRect.new()
	_edge.texture = t
	_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.visible = false
	s.hud._root.add_child(_edge)
	s.hud._root.move_child(_edge, 0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("grooms_rage", false, true) and player.keyboard_enabled:
		start()


func add(share: float) -> void:
	if active or fight.over:
		return
	var was := full
	full = minf(full + share, 1.0)
	if full >= 1.0 and was < 1.0:
		AudioCues.play("l2_ready")


func ready_now() -> bool:
	return not active and full >= 1.0 and not fight.over and not fight.finisher_running and not player.locked and not player.is_defeated()


func start() -> bool:
	if not ready_now():
		return false
	active = true
	times += 1
	left = _f("seconds")
	var by := _f("faster")
	for k: String in ["run_speed", "walk_speed", "strike_speed", "lunge_speed", "switch_dash_speed"]:
		_was[k] = player._n[k]
		player._n[k] = float(player._n[k]) * by
	for k: String in ["windup", "cooldown", "recovery"]:
		_was[k] = player._n[k]
		player._n[k] = float(player._n[k]) / by
	_pace = player.lunge_pace
	player.lunge_pace *= by
	player.hurry = by
	if weapon:
		weapon.unbreakable = true
		weapon._label()
	_flames.set_on(true)
	AudioCues.play("fin_powerup")
	if player.view is D4Camera:
		(player.view as D4Camera).shake(_f("shake"))
	D17GameSpeed.slow("d20_rage", _f("start_slow"))
	get_tree().create_timer(_f("start_slow_time"), true, false, true).timeout.connect(func() -> void: D17GameSpeed.clear("d20_rage"))
	started.emit()
	print("[D20Rage] Groom's Rage for %.0f s: %.2f times as fast, blows count double (d20_rage.gd start; [d20_rage])" % [left, by])
	return true


func stop() -> void:
	if not active:
		return
	active = false
	full = 0.0
	for k: String in _was:
		player._n[k] = _was[k]
	_was.clear()
	player.lunge_pace = _pace
	player.hurry = 1.0
	if weapon:
		weapon.unbreakable = false
		weapon._label()
	_flames.set_on(false)
	AudioCues.play("fin_slowmo_out")
	ended.emit()


func _physics_process(delta: float) -> void:
	if active and not fight.finisher_running:
		left -= delta
		if left <= 0.0 or fight.over:
			stop()


func _process(_delta: float) -> void:
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
	var color: Color = Config.value("d20_rage", "color")
	var share := left / _f("seconds") if active else full
	_bar.size = Vector2((_back.size.x - 4.0) * clampf(share, 0.0, 1.0), _back.size.y - 4.0)
	_bar.color = color.lightened(0.45 * beat) if active or full >= 1.0 else color
	_back.visible = not fight.over
	_button.visible = ready_now()
	_button.modulate = Color.WHITE.lerp(Color(1.5, 1.3, 1.1), beat)
	_edge.visible = active
	_edge.modulate.a = 0.65 + 0.35 * beat


func _exit_tree() -> void:
	D17GameSpeed.clear("d20_rage")
