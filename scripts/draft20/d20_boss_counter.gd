class_name D20BossCounter
extends Node
## Draft 21 fixes: the mini boss turns one of Player 1's blows round ([d20_boss_counter]). A
## child of D20Boss, made by D4Player (try_turn) at the moment the blow would have landed.
##   caught  he catches the arm (or the weapon): close-up on the hands, slow motion
##   twisted what Player 1 holds is wrenched out of his hand, flies away and lies on the
##           roof; he can take it again by walking over it
##   struck  his fist in Player 1's face: close-up from below, slow motion; Player 1 is thrown back
## Never in Groom's Rage. The clips are "boss/turn" and "boss/turned" (D20BossMoves).

const LANDS := 0.86  # seconds in both clips
const TWIST := 0.5

var boss: D20Boss
var player: D4Player
var session: Node
var had := "none"

var _cam: Camera3D
var _flying: Array = []  # [model, from, to, seconds, kind, spot]
var _over := false

## For tests.
static var counts := {"turned": 0, "disarmed": 0}
static var force := false


static func on() -> bool:
	return Config.has_value("d20_boss_counter", "enabled") and bool(Config.value("d20_boss_counter", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d20_boss_counter", key))


## Does he turn this blow round? Then it never lands.
static func try_turn(b: D20Boss, p: D4Player) -> bool:
	if not on() or b.scripted or b.out or b.spent() or not b.state in [D4Driver.State.IDLE, D4Driver.State.REACT]:
		return false
	var s: Node = b.fight.get_parent()
	if p.unbreakable or b.fight.taunt_chain or b.fight.finisher_running or not s is D20RoofSession or (s.rage and s.rage.active):
		return false
	if not force and (b.turn_in > 0.0 or randf() >= f("chance")):
		return false
	var me := D20BossCounter.new()
	me.boss = b
	me.player = p
	me.session = s
	b.add_child(me)
	me._go()
	return true


func _go() -> void:
	counts.turned += 1
	boss.turn_in = f("every")
	var w: D20Weapon = session.weapon
	had = w.kind if w and not w.away else "none"
	boss.scripted = true
	boss._stop_tween()
	boss.velocity = Vector3.ZERO
	player._stop_tween()
	player._end_counter()
	player.state = D4Player.State.FREE
	player.start_execute("boss/turned")
	player._execute_length = INF
	boss.rig.play("boss/turn", 1.0, 0.0)
	var way := player.global_position - boss.global_position
	way.y = 0.0
	way = way.normalized() if way.length() > 0.05 else -boss.global_basis.z
	boss._face(way)
	player._face(-way)
	var from := player.global_position
	var to := boss.global_position + way * f("apart")
	session.hud.visible = false
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.top_level = true
	_cam.fov = 44.0
	D17GameSpeed.slow("d20_turn", f("slow"))
	AudioCues.play("stick_block" if had == "stick" else ("blade_clash" if had == "machete" else "blade_catch"), 0.85)
	AudioCues.play("fin_grab", 0.9)
	AudioCues.play("fight_slowmo_in")
	var hand := _wrist(player.rig, "r_wrist")
	if session.weapon and session.weapon._feel():
		session.weapon._feel().clash(hand, 1.2)
	var side := way.cross(Vector3.UP)
	if not session.roof.clear(player.global_position + side * 2.0):
		side = -side
	var t := 0.0
	var disarmed := false
	var struck := false
	while t < 1.5:
		await get_tree().physics_frame
		if _over or not is_instance_valid(boss) or player.state == D4Player.State.DEFEATED and not struck:
			_end()
			return
		t += get_physics_process_delta_time()
		if t < 0.12:
			player.global_position = from.lerp(to, smoothstep(0.0, 0.12, t))
		var mid := (player.global_position + boss.global_position) * 0.5
		if _cam == null:
			pass
		elif t < 0.62:  # the hands
			var at := mid + Vector3.UP * 1.32
			_cam.global_position = at + side * 1.25 + way * (0.55 - t * 0.5) + Vector3.UP * 0.12
			_cam.look_at(at, Vector3.UP.rotated(way, 0.08))
		elif not struck or t < LANDS + 0.2:  # his fist, from below beside Player 1
			var heads := _wrist(boss.rig, "head").lerp(_wrist(player.rig, "head"), 0.55)
			_cam.global_position = heads + side * 1.75 + way * 0.7 + Vector3.DOWN * 0.45
			_cam.look_at(heads + Vector3.DOWN * 0.08, Vector3.UP.rotated(way, -0.12))
		if _cam and not _cam.current:
			_cam.make_current()
		if t > 0.34 and not disarmed:
			D17GameSpeed.slow("d20_turn", f("slow_after"))
		if t >= TWIST and not disarmed:
			disarmed = true
			_disarm(side)
		if t >= LANDS and not struck:
			struck = true
			_strike(way)
		if t >= LANDS + 0.05:  # (the flash is gone: his face)
			if t < LANDS + 0.15:
				D17GameSpeed.slow("d20_turn", f("slow"))
			else:
				D17GameSpeed.clear("d20_turn")
		if t >= LANDS + 0.22:
			_give_back()
	_end()


## What he holds flies out of his hand (never while it "comes back": Rage).
func _disarm(side: Vector3) -> void:
	var w: D20Weapon = session.weapon
	AudioCues.play("fin_joint_crack", 1.1)
	if w == null or w.kind == "none" or w.away:
		return
	counts.disarmed += 1
	var spot: Array = []
	if w.kind == "stick":
		spot = w.stick.get_meta("spot", [])
	var kind := w.kind
	var from := _wrist(player.rig, "r_wrist")
	w.lose()
	var model: MeshInstance3D = D20Stick.make_model(w._f("long")) if kind == "stick" else D20Machete.blade_model()
	w.add_child(model)
	model.global_position = from
	var to := player.global_position + side * f("drop_far")
	for i in 20:
		if session.roof.clear(to):
			break
		to = player.global_position + side.rotated(Vector3.UP, 0.35 * i) * f("drop_far") * (1.0 - 0.03 * i)
	to.y = 0.06
	_flying = [model, from, to, 0.0, kind, spot]
	AudioCues.play("stick_take" if kind == "stick" else "blade_take", 1.25)
	print("[D20BossCounter] the %s is knocked out of his hand (d20_boss_counter.gd _disarm; [d20_boss_counter])" % kind)


func _physics_process(delta: float) -> void:
	if _flying.is_empty():
		return
	var time := f("drop_seconds")
	_flying[3] += delta
	var k := clampf(float(_flying[3]) / time, 0.0, 1.0)
	var m: MeshInstance3D = _flying[0]
	m.global_position = (_flying[1] as Vector3).lerp(_flying[2], k) + Vector3.UP * sin(k * PI) * 0.75
	m.global_basis = Basis(Vector3(0.3, 1, 0.2).normalized(), k * 15.0) * Basis(Vector3.RIGHT, k * 9.0)
	if k >= 1.0:
		_land()


func _land() -> void:
	if _flying.is_empty():
		return
	var w: D20Weapon = session.weapon
	var at: Vector3 = _flying[2]
	at.y = 0.0
	_flying[0].queue_free()
	if _flying[4] == "machete":
		w.lay_blade(at)
	else:
		var spot: Array = _flying[5]
		if spot.is_empty():
			spot = [at, null, INF]
			w.spots.append(spot)
		spot[0] = at
		w._lay(spot)
	AudioCues.play("stick_take", 0.75)
	_flying = []


func _strike(way: Vector3) -> void:
	var at := _wrist(player.rig, "head")
	player.state = D4Player.State.EXECUTE
	player.take_hit(boss, D4Builds.damage(boss.build) * f("damage"), true)
	AudioCues.play("heavy_hit")
	AudioCues.play("fin_punch_crunch")
	AudioCues.play("grab_grunt", 0.9)
	session.camera.shake(0.35)
	if session.weapon._feel():
		session.weapon._feel().clash(at, 0.6)
	if player.state == D4Player.State.DEFEATED:
		return
	player._face(-way)
	player.rig.play("boss/turned", 1.0, LANDS)
	player.state = D4Player.State.EXECUTE
	player.state_time = 0.0
	player._execute_length = 0.62
	var to := player.global_position + way * f("push")
	if session.roof.clear(to) and session.roof.clear(player.global_position + way * f("push") * 0.5):
		player._tween = player.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		player._tween.tween_property(player, "global_position", to, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func _wrist(rig: D4Rig, joint: String) -> Vector3:
	var j: Node3D = rig.joints.get(joint)
	return j.global_position if j else rig.global_position + Vector3.UP * 1.3


func _give_back() -> void:
	if _cam and is_instance_valid(_cam):
		session.hud.visible = true
		session.camera.make_current()
		_cam.queue_free()
	_cam = null


func _end() -> void:
	if _over:
		return
	_over = true
	D17GameSpeed.clear("d20_turn")
	_give_back()
	if is_instance_valid(boss) and boss.scripted:
		boss.scripted = false
		boss._set_state(D4Driver.State.IDLE)
		boss._set_mind(D4Driver.Mind.RETREATING)
		boss._wait = 1.1
		boss._row = 0
	if is_instance_valid(player) and player.state == D4Player.State.EXECUTE and player._execute_length == INF:
		player._execute_length = 0.0
	while not _flying.is_empty() and is_inside_tree():
		await get_tree().physics_frame
	queue_free()


## (RETRY, or the scene is left, in the middle of it)
func _exit_tree() -> void:
	if not _over:
		_over = true
		D17GameSpeed.clear("d20_turn")
		if is_instance_valid(session) and session.is_inside_tree():
			_give_back()
	if not _flying.is_empty() and is_instance_valid(_flying[0]):
		_flying[0].queue_free()
