class_name D18Fight
extends Node
## Draft 18 M4 + M5: the wedding fight's story, round the normal fight
## (D5Session). [d18_fight] in data/draft4.cfg. Made by main.gd
## (_start_draft4_fight); the tutorial never has one.
##
## Opening: every button and the stick are locked; the driver walks up and
## kicks Player 1 once (kick_share of his health); "Oops sorry!" says the
## DRIVER; the flowers (if bought) fall; slow motion ("d18_opening" in
## D17GameSpeed) and a glowing ATTACK that waits until it is pressed. That
## strike reaches the driver from any distance; from then on the Draft 17
## fight runs (his stun charge, the call, the autos).
## Ending: no countdown and no police. It ends when all six drivers are dead
## (won), or when Player 1 is beaten (the RETRY screen; main._retry_fight).

signal won

enum Stage { WAIT, WALK, KICK, HOLD, DONE }

var stage := Stage.WAIT
var session: D5Session
var driver: D4Driver
var bubble: D16Bubble
var flowers: D18Props
var _t := 0.0
var _kicked := false
var _glow: Control
var _dimmed: Array = []


static func on() -> bool:
	return Config.has_value("d18_fight", "enabled") and bool(Config.value("d18_fight", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d18_fight", key))


func begin(s: D5Session) -> void:
	session = s
	var p := s.player
	driver = s.fight.drivers[0]
	s.ending.story_end = _on_end
	s.ending.counting = false
	s.hud.countdown_label.visible = false
	p.locked = true
	s.fight.brain.enabled = false
	s.fight.drivers_defend = false
	driver.set_physics_process(false)
	driver._face(p.global_position - driver.global_position)
	driver.rig.play("fight_idle")
	for c in s.hud._root.get_children():
		if c is TouchButton or c is D5TauntButton:
			_dimmed.append(c)
			(c as Control).modulate.a = _f("locked_alpha")
	if D18Story.flowers:
		flowers = D18Props.bouquet()
		s.add_child(flowers)
		var at: Vector3 = D18Stops.c("flowers_hold")
		if D26Mallige.on():  # Draft 26: the bigger bouquet, below his raised fist: his face stays free
			at += Config.value("d26_mallige", "fight_shift")
		flowers.hold(p.rig, "r_wrist", at)
	p.locked_attack.connect(_on_attack)


func _process(delta: float) -> void:
	if session == null or stage == Stage.DONE:
		return
	_t += delta
	var p := session.player
	match stage:
		Stage.WAIT:
			if _t >= _f("wait"):
				_go(Stage.WALK)
		Stage.WALK:
			var to := p.global_position - driver.global_position
			to.y = 0.0
			driver._face(to)
			if to.length() <= _f("kick_from") or _t > _f("walk_max"):
				var hit := D4Animations.hit_time("strike_front_kick")
				driver.rig.play("strike_front_kick", _f("kick_speed"), maxf(hit - 0.45 * _f("kick_speed"), 0.0))
				_go(Stage.KICK)
				return
			if driver.rig.current() != "walk":
				driver.rig.play("walk")
			driver.global_position += to.normalized() * _f("walk_speed") * delta
		Stage.KICK:
			if not _kicked and _t >= 0.45:
				_kicked = true
				_land_kick()
			elif _kicked and _t >= 0.45 + _f("slow_after"):
				_go(Stage.HOLD)
				D17GameSpeed.slow("d18_opening", _f("slow"))
				_light_attack()
		Stage.HOLD:
			if _glow:
				_glow.queue_redraw()


func _go(s: Stage) -> void:
	stage = s
	_t = 0.0


func _land_kick() -> void:
	var p := session.player
	var away := p.global_position - driver.global_position
	away.y = 0.0
	away = away.normalized()
	# (take_hit multiplies by [d7_difficulty] damage_scale: exactly kick_share)
	p.take_hit(driver, p.max_health * _f("kick_share") / float(Config.value("d7_difficulty", "damage_scale")), true)
	var t := p.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(p, "global_position", p.global_position + away * _f("knock_back"), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	bubble = D16Bubble.say(session, driver, str(Config.value("d18_fight", "speaker")), str(Config.value("d18_fight", "line")), 0.0)
	if flowers:
		flowers.drop(away * 1.3 + Vector3.UP * 2.0)
		AudioCues.play("flowers_fall")


## The ATTACK button lights up and pulses (in real time).
func _light_attack() -> void:
	for c: Control in _dimmed:
		if c is TouchButton and not (c is D5TauntButton) and _text_of(c) == "ATTACK":
			c.modulate.a = 1.0
			_glow = Control.new()
			_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
			_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_glow.draw.connect(func() -> void:
				var wave := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 1.6)
				var r := _glow.size.x / 2.0
				var col: Color = Config.value("d18_fight", "glow_color")
				for i in 4:
					_glow.draw_arc(_glow.size / 2.0, r + 6.0 + 9.0 * i + 10.0 * wave, 0, TAU, 48, Color(col, (0.9 - 0.2 * i) * (0.5 + 0.5 * wave)), 9.0, true))
			c.add_child(_glow)


static func _text_of(c: Control) -> String:
	for l in c.find_children("*", "Label", true, false):
		return (l as Label).text
	return ""


## ATTACK while locked: only the waiting slow motion hears it.
func _on_attack() -> void:
	if stage != Stage.HOLD:
		return
	stage = Stage.DONE
	D17GameSpeed.clear("d18_opening")
	if is_instance_valid(bubble):
		bubble.free_bubble()
	if _glow:
		_glow.queue_free()
		_glow = null
	for c: Control in _dimmed:
		if is_instance_valid(c):
			c.modulate.a = 1.0
	var p := session.player
	p.locked = false
	driver.set_physics_process(true)
	session.fight.brain.enabled = true
	session.fight.forced_target = driver
	session.reinforcements.triggered.connect(func() -> void:
		session.fight.forced_target = null
		session.fight.drivers_defend = true, CONNECT_ONE_SHOT)
	if p.state != D4Player.State.FREE:
		p._buffered_attack = false
		p._finish()
	p.attack()


## D4Ending, instead of the police: "all_out" or "defeated".
func _on_end(why: String) -> void:
	while is_instance_valid(session) and (session.fight.finisher_running or (session.power_l2 and session.power_l2.running != "")):
		await get_tree().process_frame
	if not is_instance_valid(session):
		return
	session.fight.end_fight()
	if why == "all_out":
		won.emit()
		return
	session.hud.show_end_screen(str(Config.value("d18_fight", "lost_title")), str(Config.value("d18_fight", "lost_text")), str(Config.value("d18_fight", "retry")))
