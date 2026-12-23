class_name D20Team
extends Node3D
## Draft 20 step 5: the friend team attack ([d20_team]). Every now and then a friend with
## empty hands gets behind the man he fights and holds his arms, for `hold` seconds. The
## button TEAM ATTACK (or the key) shows: Player 1 rushes there and lands one big blow
## (`moves`: by what he holds); the friend jumps aside. It is a whole knockdown at once, and
## so is any ordinary blow of Player 1 that hits a man who is held. Nobody comes: he breaks free.
##   var t := D20Team.new(); session.add_child(t); t.watch(session)

signal holding(friend: D20Friend, enemy: D20Enemy)
signal struck(enemy: D20Enemy)

var session: D20RoofSession
var fight: D4Fight
var player: D4Player
var friend: D20Friend
var enemy: D20Enemy
var left := 0.0  # of the hold
var wait := 0.0  # until the next one
## For tests.
var with_button := false  # (the designer took the button and its key away)
var counts := {"held": 0, "struck": 0, "free": 0}
var _button: TouchButton
var _mark: Label3D
var _blow := -1.0  # seconds until the blow lands (-1: none)
var _clip := ""
var _from := Vector3.ZERO
var _t := 0.0


static func on() -> bool:
	return Config.has_value("d20_team", "enabled") and bool(Config.value("d20_team", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d20_team", key))


func watch(s: D20RoofSession) -> void:
	name = "Team"
	session = s
	fight = s.fight
	player = s.player
	process_physics_priority = 12  # (after the enemies and friends)
	wait = _f("first")
	with_button = bool(Config.value("d20_team", "button"))
	if with_button and not InputMap.has_action("team_attack"):
		InputMap.add_action("team_attack")
		var k := InputEventKey.new()
		k.physical_keycode = OS.find_keycode_from_string(str(Config.value("d20_team", "key")))
		InputMap.action_add_event("team_attack", k)
	s.hud._add_button("TEAM\nATTACK", _f("button_size"), Config.value("d20_team", "color"), Config.value("d20_team", "button_offset"), press)
	_button = s.hud._root.get_child(-1)
	_button.visible = false
	_mark = Label3D.new()
	_mark.text = str(Config.value("d20_team", "mark"))
	_mark.font_size = 96
	_mark.outline_size = 28
	_mark.pixel_size = 0.0026
	_mark.modulate = (Config.value("d20_team", "color") as Color).lightened(0.35)
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.no_depth_test = true
	_mark.render_priority = 10
	_mark.outline_render_priority = 9
	_mark.visible = false
	add_child(_mark)


func _unhandled_input(event: InputEvent) -> void:
	if with_button and event.is_action_pressed("team_attack", false, true) and player.keyboard_enabled:
		press()


func is_held(e: Node3D) -> bool:
	return enemy != null and enemy == e


func ready_now() -> bool:
	if enemy == null or _blow >= 0.0 or _t < 0.3 or fight.over or fight.finisher_running or player.locked or player.held:
		return false
	if fight.taunt_chain or (session.weapon and session.weapon.away):
		return false
	return player.state == D4Player.State.FREE or (player.state == D4Player.State.STRIKE and player._impact_done)


func _physics_process(delta: float) -> void:
	if enemy == null:
		wait -= delta
		if wait <= 0.0:
			wait = 0.5
			_look()
	else:
		_hold(delta)
	_button.visible = with_button and enemy != null and _blow < 0.0 and not fight.over
	_button.modulate.a = 1.0 if ready_now() else 0.45


## A friend who can do it now: his man stands near him, and Player 1 is not far.
func _look() -> void:
	if session.friends == null or fight.over or fight.finisher_running or fight.taunt_chain or not fight.brain.enabled:
		return
	var best: D20Friend = null
	var near := _f("near")
	for f: D20Friend in session.friends.list:
		var e := f.foe
		if e == null or not is_instance_valid(e) or f.armed() or f.over_it() or not f.act in [D20Friend.Act.FREE, D20Friend.Act.STRIKE]:
			continue
		if e.tough or e.out or e.needs_finisher() or e.over_it() or not e.state in [D4Driver.State.IDLE, D4Driver.State.REACT] or e.is_helping() or e.has_meta("taunt_proof"):
			continue
		if D4Player.flat_distance(f.global_position, e.global_position) > 2.6:
			continue
		var d := D4Player.flat_distance(e.global_position, player.global_position)
		if d < near:
			near = d
			best = f
	if best:
		grab(best)


func grab(f: D20Friend) -> void:
	friend = f
	enemy = f.foe
	left = _f("hold")
	_t = 0.0
	_blow = -1.0
	counts.held += 1
	_from = f.global_position
	enemy.stun(true)
	enemy._loop("pk/seized", 1.0)
	f._set_act(D20Friend.Act.HOLD)
	f._loop("pk/holding", 1.0)
	f.velocity = Vector3.ZERO
	AudioCues.play("fin_grab")
	holding.emit(f, enemy)
	print("[D20Team] %s holds %s (d20_team.gd grab; [d20_team])" % [f.name, enemy.name])


func _hold(delta: float) -> void:
	if not is_instance_valid(enemy) or enemy.out or enemy.state != D4Driver.State.STUNNED or friend.act != D20Friend.Act.HOLD or friend.foe != enemy or fight.over or fight.finisher_running:
		let_go()
		return
	_t += delta
	# The held one faces Player 1; the friend stands close behind him.
	enemy.slow = 1.0
	enemy.rig.anim.speed_scale = enemy._anim_speed
	var to := player.global_position - enemy.global_position
	enemy.rotation.y = lerp_angle(enemy.rotation.y, atan2(-to.x, -to.z), clampf(delta * 5.0, 0.0, 1.0))
	var behind := enemy.global_position + enemy.global_basis.z * _f("behind")
	friend.global_position = _from.lerp(behind, smoothstep(0.0, 0.22, _t)) if _t < 0.22 else behind
	friend.rotation.y = lerp_angle(friend.rotation.y, enemy.rotation.y, clampf(delta * 14.0, 0.0, 1.0))
	friend._loop("pk/holding", 1.0)
	_mark.visible = _blow < 0.0
	_mark.global_position = enemy.global_position + Vector3.UP * (2.25 + 0.06 * sin(_t * 8.0))
	if _blow >= 0.0:
		_blow -= delta
		if player.state != D4Player.State.EXECUTE:
			_blow = -1.0
		elif _blow <= 0.0:
			_land()
		return
	left -= delta
	if left <= 0.0:
		counts.free += 1
		var f := friend
		let_go()
		if f.act == D20Friend.Act.FREE:  # thrown off him
			f._do("hit_body", 1.2)
			f._set_act(D20Friend.Act.HURT, 0.5)


## The button.
func press() -> bool:
	if not ready_now():
		return false
	var moves: Dictionary = Config.value("d20_team", "moves")
	_clip = str(moves[session.weapon.kind if session.weapon and session.weapon.armed() else "none"])
	player._stop_tween()
	player.state = D4Player.State.FREE
	if player.start_execute(_clip) <= 0.0:
		return false
	var to := enemy.global_position - player.global_position
	to.y = 0.0
	player._face(to)
	var hit := D4Animations.hit_time(_clip)
	var way := maxf(to.length() - player._stop_distance(_clip), 0.0)
	var pace := _f("pace")
	_blow = maxf(way / pace, minf(hit, 0.45))
	var speed := clampf(hit / _blow, 0.7, 1.7)
	_blow = hit / speed
	player.rig.play(_clip, speed, 0.0)
	player._execute_length = _blow + 0.35
	player._tween = player.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	player._tween.tween_property(player, "global_position", enemy.global_position - to.normalized() * player._stop_distance(_clip), _blow * 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	AudioCues.play("feel_dash")
	return true


func _land() -> void:
	var e := enemy
	player.move = _clip
	player.target = e
	player._heavy = true
	e.thrown = maxf(e.thrown, _f("throw"))
	counts.struck += 1
	e.take_strike(player, _clip, true, true)  # (it lets him go: D20Enemy.take_strike)
	player.stats.landed += 1
	player.combo += 1
	fight.strike_landed.emit(e, true)
	if session.rage:
		session.rage.add(_f("rage"))
	AudioCues.play("heavy_hit")
	if session.camera:
		session.camera.shake(_f("shake"))
	D17GameSpeed.slow("d20_team", _f("slow"))
	get_tree().create_timer(_f("slow_time"), true, false, true).timeout.connect(func() -> void: D17GameSpeed.clear("d20_team"))
	struck.emit(e)
	print("[D20Team] team attack with %s on %s (d20_team.gd _land; [d20_team] moves)" % [_clip, e.name])


## Both are free again; `aside`: the blow is coming, the friend gets out of the way.
func let_go(aside := false) -> void:
	var f := friend
	var e := enemy
	friend = null
	enemy = null
	_blow = -1.0
	_mark.visible = false
	wait = randf_range(_f("every_min"), _f("every_max"))
	if is_instance_valid(e) and e.state == D4Driver.State.STUNNED:
		e.stun(false)
	if is_instance_valid(f) and f.rig and f.act == D20Friend.Act.HOLD:
		f._set_act(D20Friend.Act.FREE)
		f._rest = 0.6
		if aside:
			var side := f.global_basis.x * (1.0 if f.number % 2 else -1.0)
			f.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(f, "global_position", f.global_position + side * 1.25, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _exit_tree() -> void:
	D17GameSpeed.clear("d20_team")
