class_name D20Duel
extends Node
## Draft 20 step 6: Player 1 against the mini boss, one on one ([d20_duel]). Made by D20Roof
## when all of them are down; it goes on in the same D20RoofSession, so everybody who fell lies
## where he fell.
##   intro   he walks forward and draws his machetes; Player 1 gets back half of his lost health
##   fight   D20Boss; the friends stand back (D20Friends.watching)
##   qte     at 15 % of his health: D20Qte
##   lost    GAME OVER, RETRY starts only the duel again (restart)
##   won     he is off the roof: D20Roof.won

signal stage_changed(stage: String)

var roof: D20Roof
var session: D20RoofSession
var boss: D20Boss
var qte: D20Qte
var stage := ""
var tries := 0

var _rig: D4Rig
var _home: Node
var _home_at := Transform3D()
var _health := 0.0  # Player 1's, when the duel began
var _with := "none"  # what he held then
var _lay: Array = []  # machetes on the roof then
var _back: ColorRect
var _fill: ColorRect
var _late: ColorRect  # what he has just lost
var _name: Label
var _cam: Camera3D
var _t0 := 0


static func on() -> bool:
	return Config.has_value("d20_duel", "enabled") and bool(Config.value("d20_duel", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d20_duel", key))


func begin(r: D20Roof) -> void:
	name = "Duel"
	roof = r
	session = r.session
	_rig = r.boss
	_home = _rig.get_parent()
	_home_at = _rig.global_transform
	_build_bar()
	_start(true)


func _start(first: bool) -> void:
	tries += 1
	var p := session.player
	var f := session.fight
	_say_stage("intro")
	if first:
		var t := 0.0  # (his last finisher to its end)
		while (p.state != D4Player.State.FREE or f.finisher_running or session.power_l2 != null and session.power_l2.running != "") and t < 3.5:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		if stage != "intro":
			return
		var before := p.health
		p.set_health(p.health + (p.max_health - p.health) * _f("heal_share"))
		_health = p.health
		_with = session.weapon.kind if session.weapon else "none"
		_lay = session.weapon.lying.duplicate() if session.weapon else []
		print("[D20Duel] all of them are down: the duel. Health %.0f -> %.0f (d20_duel.gd _start; [d20_duel] heal_share)" % [before, p.health])
	if session.friends:
		session.friends.watching = true
	session.ending.is_over = false
	session.hud.left_text = "%s"
	session.hud.drivers_left_label.visible = false
	roof._shade(_rig, true)
	_rig.process_mode = Node.PROCESS_MODE_INHERIT
	_rig.visible = true
	D20BossMoves.give(p.rig)
	boss = D20Boss.new()
	boss.name = "MiniBoss"
	boss.setup_boss(_rig)
	f.add_driver(boss)
	boss.low.connect(_on_low)
	boss.wounded.connect(func(_s: float) -> void: pass)
	_back.visible = false
	await _intro(first)
	if stage != "intro" or not is_instance_valid(boss):
		return
	_back.visible = true
	_fill.size.x = _back.size.x - 6.0
	_late.size.x = _fill.size.x
	boss.scripted = false
	boss._wait = 0.8
	p.locked = false
	f.brain.enabled = true
	_say_stage("fight")
	AudioCues.play("fight_start")


func _say_stage(s: String) -> void:
	stage = s
	stage_changed.emit(s)


# --- the first seconds -----------------------------------------------------------------------------------

func _intro(first: bool) -> void:
	var p := session.player
	p.locked = true
	session.fight.brain.enabled = false
	boss.scripted = true
	# In front of Player 1, on the free side of the roof.
	var at := _place_for_him(p.global_position)
	boss.global_position = at
	boss._face(p.global_position - at)
	p._face(at - p.global_position)
	if not first:
		boss._loop("fight_idle", 1.0)
		await _wait(0.5)
		return
	session.hud.visible = false
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.fov = 60.0
	_t0 = Time.get_ticks_usec()
	_cam.make_current()
	_rig.play("walk")
	_rig.anim.speed_scale = 1.35  # (his feet stand still on the ground at this pace)
	var way := (p.global_position - at).normalized()
	var from := at - way * 1.9
	from.y = 0.0
	var side := way.cross(Vector3.UP)
	var t := 0.0
	var drawn := false
	var said := false
	var long := _f("intro_seconds")
	while t < long:
		if not is_inside_tree() or not is_instance_valid(boss):
			return
		var k := t / long
		boss.global_position = from.lerp(at, clampf(t / 1.1, 0.0, 1.0))
		if t >= 1.1 and not drawn:
			drawn = true
			_rig.play("boss/draw")
			AudioCues.play("blade_take", 0.8)
		if t >= 1.35 and not said:
			said = true
			AudioCues.play("blade_clash", 0.85)
			D16Bubble.say(self, _rig, str(Config.value("d20_boss", "name")), str(Config.value("d20_duel", "boss_line")), _f("line_seconds"))
		var turn := deg_to_rad(9.0) * (1.0 - k)
		if t < 1.1:  # low, his feet and the blades come at the lens
			_cam.global_position = boss.global_position + way * (2.3 - t * 0.3) + side * 0.75 + Vector3.UP * 0.35
			_cam.look_at(boss.global_position + Vector3.UP * 1.05, Vector3.UP.rotated(way, turn))
		else:  # over Player 1's shoulder
			_cam.global_position = p.global_position - way * (1.7 - k * 0.3) + side * 0.62 + Vector3.UP * 1.62
			_cam.look_at(at + Vector3.UP * 1.25, Vector3.UP.rotated(way, -turn * 0.5))
		_cam.fov = 60.0 if t < 1.1 else 46.0
		await get_tree().process_frame
		t += get_process_delta_time()
	session.hud.visible = true
	session.camera._yaw = p.rotation.y
	session.camera.make_current()
	_cam.queue_free()
	_cam = null


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()


## Some metres before Player 1, where nothing stands and nobody lies.
func _place_for_him(p: Vector3) -> Vector3:
	var best := p + (roof.frame.origin - p).normalized() * 4.0
	var least := INF
	for i in 16:
		var a := TAU * i / 16.0
		var way := Vector3(sin(a), 0, cos(a))
		var at := p + way * _f("begins_at")
		if not roof.clear(at) or not roof.clear(p + way * 2.5) or not roof.clear(at + way * 1.8):
			continue
		var cost := D4Player.flat_distance(at, roof.frame.origin) * 0.15
		for d: Node3D in session.fight.drivers:
			if d.out:
				cost += maxf(1.6 - D4Player.flat_distance(d.global_position, at), 0.0)
		if cost < least:
			least = cost
			best = at
	best.y = 0.0
	return best


# --- his health on the screen ------------------------------------------------------------------------------

func _build_bar() -> void:
	var size: Vector2 = Config.value("d20_duel", "bar_size")
	_back = ColorRect.new()
	_back.color = Color(0, 0, 0, 0.65)
	_back.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_back.offset_left = -size.x / 2.0
	_back.offset_right = size.x / 2.0
	_back.offset_top = 52.0
	_back.offset_bottom = 52.0 + size.y
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.visible = false
	session.hud._root.add_child(_back)
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color(1.0, 0.85, 0.6, 0.8) if i == 0 else Config.value("d20_duel", "bar_color")
		bar.position = Vector2(3, 3)
		bar.size = size - Vector2(6, 6)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_back.add_child(bar)
		if i == 0:
			_late = bar
		else:
			_fill = bar
	var mark := ColorRect.new()  # where the quick time event begins
	mark.color = Color(1, 1, 1, 0.75)
	mark.position = Vector2(3.0 + (size.x - 6.0) * D20Boss._c("quick_time_at"), 0)
	mark.size = Vector2(2, size.y)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.add_child(mark)
	_name = Label.new()
	_name.text = str(Config.value("d20_boss", "name"))
	_name.position = Vector2(0, -36)
	_name.size = Vector2(size.x, 32)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 26)
	_name.add_theme_color_override("font_outline_color", Color.BLACK)
	_name.add_theme_constant_override("outline_size", 8)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.add_child(_name)


func _process(delta: float) -> void:
	if _back and _back.visible and is_instance_valid(boss):
		var full := _back.size.x - 6.0
		_fill.size.x = full * clampf(boss.share(), 0.0, 1.0)
		_late.size.x = maxf(move_toward(_late.size.x, _fill.size.x, delta * full * 0.35), _fill.size.x)


# --- 15 % --------------------------------------------------------------------------------------------------------

func _on_low() -> void:
	if stage != "fight":
		return
	_say_stage("low")
	var p := session.player
	var t := 0.0
	while t < 4.0 and (t < _f("low_pause") or p.state != D4Player.State.FREE or session.fight.finisher_running
			or session.power_l2 != null and session.power_l2.running != "" or session.weapon != null and session.weapon.away):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	if stage != "low" or session.fight.over:
		return
	_say_stage("qte")
	_back.visible = false
	qte = D20Qte.new()
	add_child(qte)
	qte.done.connect(_on_thrown)
	qte.play(self)


func _on_thrown() -> void:
	if stage != "qte":
		return
	_say_stage("won")
	print("[D20Duel] the mini boss is off the roof (d20_duel.gd _on_thrown)")
	roof.duel_won()


## SKIP AREA: straight to the end.
func stop() -> void:
	_say_stage("won")
	if qte:
		qte.stop()
	session.player.locked = false
	session.hud.visible = true
	if _back:
		_back.visible = false


# --- again ----------------------------------------------------------------------------------------------------------

func lost() -> void:
	_say_stage("lost")


## RETRY: only the duel. Player 1 as he was when it began, the mini boss fresh.
func restart() -> void:
	if stage != "lost" and stage != "fight":
		return
	_say_stage("again")
	D17GameSpeed.reset()
	AudioCues.stop_all()
	var p := session.player
	var f := session.fight
	if session.rage:
		session.rage.stop()
	if is_instance_valid(boss):
		for s: Variant in session.blood._stains.get(boss, []):
			if is_instance_valid(s):
				s.queue_free()
		session.blood._stains.erase(boss)
		for n: Variant in [boss.held, boss.left_blade]:
			if is_instance_valid(n):
				n.free()
		if _rig.ragdoll:
			_rig.ragdoll.stop()
		_rig.injury = 0
		_rig.wobble = false
		_rig.position = Vector3.ZERO
		_rig.anim.speed_scale = 1.0
		_rig.reparent(self, true)
		f.drivers.erase(boss)
		p.forget(boss)
		f.brain.forget(boss)
		boss.queue_free()
	if session.weapon:
		var w := session.weapon
		if w.kind != "none":
			w.lose()
		for e: Array in w.lying.duplicate():
			if not _lay.has(e):
				if is_instance_valid(e[0]):
					e[0].queue_free()
				w.lying.erase(e)
	session.hud.clear_end_screen()
	for c in session.hud._root.get_children():
		if c is TouchButton:
			c.visible = true
	if p.rig.ragdoll:
		p.rig.ragdoll.stop()
	p._stop_tween()
	p.state = D4Player.State.FREE
	p.state_time = 0.0
	p.held = false
	p.charge_lock = false
	p.unbreakable = false
	p.rig.anim.speed_scale = 1.0
	p.rig.play("fight_idle", 1.0, 0.0)
	p.global_position = roof.frame * (D20Roof.PLAYER_AT + Vector3(0, 0, 2.0))
	f.over = false
	session.ending.is_over = false
	p.set_health(_health)
	if session.weapon and _with == "machete":
		session.weapon.take_blade()
	elif session.weapon and _with == "stick":
		session.weapon._again = true
		session.weapon.take()
	if session.friends:
		for a in session.friends.list:
			a.stood_down = false
	roof.state = "fight"
	print("[D20Duel] again, try %d (d20_duel.gd restart)" % (tries + 1))
	_start(false)


## His body back where it was (D20Roof makes a new session).
func give_back() -> void:
	if is_instance_valid(_rig) and is_instance_valid(_home):
		_rig.reparent(_home, true)
		_rig.global_transform = _home_at
