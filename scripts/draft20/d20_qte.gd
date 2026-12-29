class_name D20Qte
extends Node
## Draft 20 step 6: the quick time event that ends the mini boss duel ([d20_qte]), filmed as in
## "Fight Like Anime! Sword Fight Practice, Toru x Fik-Shun Part 3": low, wide, tilted, close
## round the two, the blows right at the lens.
##   1 DODGE   he strikes, Player 1 bends backwards under it
##   2 ATTACK  Player 1 throws what he holds, takes his head, fast heavy blows
##   3 GRAB    drags him to the roof's edge, "Leave us alone and this is over"
##   4         he pulls a knife, Arjun catches the hand, the two throw him off the roof
## While a button shows the game runs at `slow`; button and timer run in real time. A miss
## costs `miss` of Player 1's health (never his last) and plays only that step again.
##
## Places are in the stage's own frame: x along the roof's edge, z from the edge inwards.

signal done
signal asked(what: String)
signal answered(what: String, hit: bool)

const EDGE := -20.7  # the wall's inner side, in the roof's frame
const FAR := 6.4  # here steps 1 and 2 play, metres from the edge

var duel: D20Duel
var roof: D20Roof
var session: D20RoofSession
var player: D4Player
var boss: D20Boss
var arjun: Node3D
var running := false
var step := 0
var misses := 0
## For tests: presses by itself: "" (nobody), "all", or how many misses come first in each step ("1").
var by_itself := ""
var cam: Camera3D

var _stage := Transform3D()
var _shot := Callable()
var _shot_t := 0.0
var _shake := 0.0
var _last_us := 0
var _ui: CanvasLayer
var _ring: Control
var _dark: ColorRect
var _bars: Array[ColorRect] = []
var _asking := ""
var _left := 1.0
var _hit := false
var _word := ""
var _knife: Node3D
var _awning: Node3D
var _move := Callable()  # every frame of game time
var _move_t := 0.0


static func on() -> bool:
	return Config.has_value("d20_qte", "enabled") and bool(Config.value("d20_qte", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d20_qte", key))


static func _s(key: String) -> String:
	return str(Config.value("d20_qte", key))


func play(d: D20Duel) -> void:
	duel = d
	name = "Qte"
	roof = d.roof
	session = d.session
	player = session.player
	boss = d.boss
	D28Gaze.scene(self, _eyes)
	running = true
	_last_us = Time.get_ticks_usec()
	_build_ui()
	cam = Camera3D.new()
	cam.near = 0.03
	add_child(cam)
	print("[D20Qte] begins (d20_qte.gd play; [d20_qte])")
	await _fade(1.0, 0.12)
	if not running:
		return
	_set_up()
	cam.make_current()
	_fade(0.0, 0.2)
	await _dodge()
	if running:
		await _attack()
	if running:
		await _grab()
	if running:
		await _throw()
	if running:
		running = false
		done.emit()


## SKIP AREA.
func stop() -> void:
	running = false
	_asking = ""
	_hands_off()
	D17GameSpeed.clear("d20_qte")
	if _ui:
		_ui.visible = false


func _exit_tree() -> void:
	D17GameSpeed.clear("d20_qte")


# --- the stage -----------------------------------------------------------------------------------------------

func _set_up() -> void:
	# Where along the edge the fewest lie and nothing stands.
	var best := 0.0
	var least := INF
	for x: float in [0.0, 1.5, -1.5, 3.0, -3.0]:
		var cost := absf(x) * 0.2
		for d: Node3D in session.fight.drivers:
			if d != boss:
				var at := roof.frame.affine_inverse() * d.global_position
				if absf(at.x - x) < 1.6 and at.z < EDGE + FAR + 2.5:
					cost += 1.0
		if cost < least:
			least = cost
			best = x
	_stage = roof.frame * Transform3D(Basis(), Vector3(best, 0, EDGE))
	_stage.origin.y = 0.0
	var i := 0
	for d: Node3D in session.fight.drivers:  # whoever still lies in the way is moved aside
		if d == boss:
			continue
		var at := _stage.affine_inverse() * d.global_position
		if absf(at.x) < 1.6 and at.z < FAR + 2.5:
			at.x = (2.6 + 0.4 * (i % 3)) * (1.0 if at.x >= 0.0 else -1.0)
			d.global_position = _stage * at
			i += 1
	session.hud.visible = false
	session.fight.brain.enabled = false
	if session.rage:
		session.rage.stop()
	player.locked = true
	player._stop_tween()
	player._end_counter()
	player.state = D4Player.State.EXECUTE
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	player.rig.anim.speed_scale = 1.0
	boss.scripted = true
	boss._stop_tween()
	boss._word.visible = false
	boss._glare.visible = false
	boss.icon.visible = false
	boss.spark.visible = false
	boss.rig.position.y = 0.0
	if boss.rig.ragdoll:
		boss.rig.ragdoll.stop()
	if player.rig.ragdoll:
		player.rig.ragdoll.stop()
	boss.rig.anim.speed_scale = 1.0
	boss.rig.injury = 0
	boss.rig.wobble = false
	boss._set_state(D4Driver.State.REACT)
	if GoreSettings.blood_on() and session.blood:
		session.blood.bloody(boss, 3)
	for r: D4Rig in [player.rig, boss.rig]:
		D20BossMoves.give(r)
	if session.friends:
		for f in session.friends.list:
			if f.number == 0:
				arjun = f
				f._drop_stick()
				f.set_physics_process(false)
			else:  # the others look on from the side
				f.global_position = _stage * Vector3(-5.0 - f.number * 0.9, 0, FAR - 1.5 + f.number * 1.3)
				f._face(boss.global_position - f.global_position, 1.0)
	elif not roof.friends.is_empty():
		arjun = roof.friends[0]
	if arjun:
		D20BossMoves.give(_rig_of(arjun))
		_put(arjun, Vector3(-4.6, 0, FAR - 1.0), Vector3(0, 0, FAR))
		_rig_of(arjun).anim.speed_scale = 1.0
		_rig_of(arjun).play("fight_idle")
	if not GoreSettings.blood_on():
		_make_awning()


func _rig_of(who: Node3D) -> D4Rig:
	return who as D4Rig if who is D4Rig else who.get("rig")


## Somebody at a place of the stage, looking at another.
func _put(who: Node3D, at: Vector3, look: Vector3) -> void:
	who.global_position = _stage * at
	var to := _stage.basis * (look - at)
	who.global_rotation = Vector3(0, atan2(-to.x, -to.z), 0)


func _head(r: D4Rig) -> Vector3:
	var j: Node3D = r.joints.get("head")
	return j.global_position + Vector3.UP * 0.08 if j else r.global_position + Vector3.UP * 1.6


func _joint(r: D4Rig, named: String) -> Vector3:
	var j: Node3D = r.joints.get(named)
	return j.global_position if j else r.global_position + Vector3.UP


# --- the hands (Draft 27) ----------------------------------------------------------------------------------------

## A place on him that moves with him: `joint` and an offset in metres as he stands (right, up, ahead).
func _on(r: D4Rig, joint: String, right: float, up: float, ahead: float) -> Callable:
	return func() -> Vector3:
		if not is_instance_valid(r) or not r.joints.has(joint):
			return Vector3.ZERO
		var sk := r.skeleton
		var bone := sk.find_bone(D20Contact.B + {"head": "Head", "chest": "Spine2", "spine": "Hips", "r_wrist": "RightHand", "l_wrist": "LeftHand"}[joint])
		var turn := sk.get_bone_global_pose(bone).basis.get_rotation_quaternion() * sk.get_bone_global_rest(bone).basis.get_rotation_quaternion().inverse()
		return sk.global_transform * (sk.get_bone_global_pose(bone).origin + turn * Vector3(-right, up, ahead))


func _eyes() -> Dictionary:
	if not running or not is_instance_valid(boss) or not is_instance_valid(player):
		return {}
	var out := {player.rig: boss.rig, boss.rig: player.rig}
	if arjun and is_instance_valid(arjun):
		out[_rig_of(arjun)] = boss.rig
	return out


func _hands_off() -> void:
	for r: D4Rig in [player.rig, boss.rig, _rig_of(arjun) if arjun else null]:
		if r and D27Grip.on():
			D27Grip.of(r).all_off()


# --- 1: DODGE -------------------------------------------------------------------------------------------------

func _dodge() -> void:
	step = 1
	while running:
		_put(player, Vector3(0, 0, FAR - 1.3), Vector3(0, 0, FAR))
		_put(boss, Vector3(0, 0, FAR), Vector3(0, 0, FAR - 1.0))
		player.rig.play("boss/idle", 1.0, 0.0)
		boss.rig.play("qte/swing", 1.0, 0.0)
		# His face and the arm that comes at the lens.
		_film(func(t: float) -> Array:
			return [_stage * Vector3(0.5 - t * 0.05, 1.42, FAR - 1.15 + t * 0.06), _head(boss.rig) + Vector3.DOWN * 0.06, 52.0, -10.0])
		await _pass(0.42)
		if not running:
			return
		var ok := await _ask("DODGE")
		if not running:
			return
		if ok:
			AudioCues.play("dodge_back")
			AudioCues.play("dodge_wind")
			D17GameSpeed.slow("d20_qte", _f("moment"))
			player.rig.play("qte/bend", 1.0, 0.0)
			# He comes to the blow with the bend.
			boss.rig.play("qte/swing", 1.0, 0.56)
			_film(func(t: float) -> Array:
				return [_stage * Vector3(1.75 - t * 0.12, 0.42, FAR - 1.55 + t * 0.22), _stage * Vector3(0, 1.12, FAR - 0.95), 62.0, 9.0 - t * 3.0])
			await _pass(0.22)
			AudioCues.play("blade_swing" if boss.blades() > 0 else "heavy_swing", 0.7)
			AudioCues.play("near_miss")
			_shake = 0.05
			await _pass(0.3)
			D17GameSpeed.clear("d20_qte")
			await _pass(0.42)
			return
		await _pass(0.3)
		_miss(boss, "hit_head", 0.8)
		await _pass(0.75)


# --- 2: ATTACK ------------------------------------------------------------------------------------------------

func _attack() -> void:
	step = 2
	while running:
		_put(player, Vector3(0, 0, FAR - 1.35), Vector3(0, 0, FAR))
		_put(boss, Vector3(0, 0, FAR), Vector3(0, 0, FAR - 1.0))
		if player.rig.current() != "qte/bend":
			player.rig.play("boss/idle", 1.0, 0.0)
		boss.rig.play("qte/back", 1.0, 0.0)
		_film(func(t: float) -> Array:  # behind Player 1, near the ground, round his legs
			return [_stage * Vector3(-1.05 + t * 0.14, 0.7, FAR - 2.35 + t * 0.08), _stage * Vector3(0.05, 1.3, FAR - 0.3), 66.0, 11.0])
		await _pass(0.36)
		if not running:
			return
		var ok := await _ask("ATTACK")
		if not running:
			return
		if ok:
			await _beat_him()
			return
		await _pass(0.38)
		_miss(boss, "hit_body", 0.8)
		await _pass(0.75)


func _beat_him() -> void:
	await _let_go_of_weapon()
	if not running:
		return
	player.rig.play("qte/beat", 1.0, 0.0)
	boss.rig.play("qte/beaten", 1.0, 0.0)
	AudioCues.play("dash_whoosh")
	_slide(player, Vector3(0, 0, FAR - 1.35), Vector3(0, 0, FAR - 0.8), 0.18)
	var mine := D27Grip.of(player.rig)
	mine.hold("Left", _on(boss.rig, "head", 0.16, 0.05, 0.04), 0.18, 0.08, boss.rig, Vector3(0, 0.6, -0.8))      # his hair, both hands
	mine.hold("Right", _on(boss.rig, "head", -0.16, 0.05, 0.04), 0.18, 0.08, boss.rig, Vector3(0, 0.6, -0.8))
	_film(func(t: float) -> Array:  # close on the hands that take his head
		return [_stage * Vector3(0.95 - t * 0.2, 1.62, FAR - 0.55 + t * 0.1), _head(boss.rig) + _stage.basis * Vector3(0, -0.02, -0.12), 42.0, -7.0])
	await _pass(0.18)
	AudioCues.play("fin_grab")
	_drop_his_blades()
	await _pass(0.37)
	if not running:
		return
	_film(func(t: float) -> Array:  # over the shoulder
		return [_stage * Vector3(0.98 - t * 0.1, 1.86 - t * 0.05, FAR - 1.3 + t * 0.06), _head(boss.rig) * 0.6 + (_stage * Vector3(0.05, 1.5, FAR - 0.1)) * 0.4, 52.0, 7.0 - t * 3.0])
	var now := 0.55
	for i in D20BossMoves.BEATS.size():
		var at: float = D20BossMoves.BEATS[i]
		mine.let_go("Right", 0.06)
		D22Hands.pose(player.rig, 1, "fist")
		await _pass(maxf(at - now - 0.09, 0.0))
		mine.strike("Right", _on(boss.rig, "head", 0.02, 0.05, 0.14), 0.085, 0.04, boss.rig)   # the fist in his face
		await _pass(minf(0.09, at - now))
		if not running:
			return
		now = at
		var last := i == D20BossMoves.BEATS.size() - 1
		_blow(last)
		if last:
			D17GameSpeed.slow("d20_qte", _f("moment"))
			await _pass(0.12)
			D17GameSpeed.clear("d20_qte")
			now += 0.12
	await _pass(0.5)
	D22Hands.pose(player.rig, 1, "rest")


func _blow(big: bool) -> void:
	var at := _head(boss.rig)
	AudioCues.play("fin_punch_crunch" if big else "player_punch", randf_range(0.9, 1.08))
	_shake = 0.09 if big else 0.045
	_bleed(at, _stage.basis * Vector3(randf_range(-0.6, 0.6), 0.2, 1.0), 4 if big else 2)
	var im := session.impact
	if im:
		im.hit_at(at.lerp(cam.global_position, 0.12), big)


## A stick falls beside him, a machete flies off and stays on the roof as a pickup.
func _let_go_of_weapon() -> void:
	var w := session.weapon
	if w == null or w.kind == "none" or w.stick == null:
		return
	var kind_ := w.kind
	var model: MeshInstance3D = D20Machete.blade_model() if kind_ == "machete" else D20Stick.make_model(w._f("long"))
	var from: Vector3 = w.stick.place().origin
	player.rig.play("blade/throw", 1.4, 0.0)
	await _pass(0.16)
	if not running:
		model.free()
		return
	w.lose()
	add_child(model)
	AudioCues.play("blade_throw")
	var to := _stage * Vector3(2.4, 0.05, FAR + 2.6)
	_move_t = 0.0
	_move = func(t: float) -> void:
		if not is_instance_valid(model):
			return
		var k := clampf(t / 0.55, 0.0, 1.0)
		model.global_position = from.lerp(to, k) + Vector3.UP * sin(PI * k) * 0.7
		model.global_rotation = Vector3(t * 16.0, t * 5.0, 0)
		if k >= 1.0:
			if kind_ == "machete":
				w.lay_blade(to)
				model.queue_free()
			else:
				model.global_rotation = Vector3(0, 0.7, 0)
				AudioCues.play("stick_take", 0.8)
			_move = Callable()
	await _pass(0.12)


func _drop_his_blades() -> void:
	var w := session.weapon
	for n: Variant in [boss.held, boss.left_blade]:
		if is_instance_valid(n):
			if w and D20Machete.on():
				w.lay_blade(_stage * Vector3(1.0 if n == boss.held else -1.1, 0, FAR + 0.6))
			(n as Node).queue_free()
	boss.held = null
	boss.left_blade = null
	boss.armed = ""


# --- 3: GRAB --------------------------------------------------------------------------------------------------

func _grab() -> void:
	step = 3
	while running:
		_hands_off()
		_put(player, Vector3(0, 0, FAR - 0.9), Vector3(0, 0, FAR))
		_put(boss, Vector3(0, 0, FAR), Vector3(0, 0, FAR - 1.0))
		boss.rig.play("boss/tired", 1.0, 0.0)
		player.rig.play("boss/idle", 1.0, 0.0)
		_film(func(t: float) -> Array:  # low between the two, his bent head big in it
			return [_stage * Vector3(-1.45 + t * 0.12, 1.0, FAR - 0.72), _head(boss.rig) + _stage.basis * Vector3(0.05, 0.05, -0.28), 58.0, -9.0])
		await _pass(0.45)
		if not running:
			return
		var ok := await _ask("GRAB")
		if not running:
			return
		if ok:
			await _drag()
			return
		boss.rig.play("qte/swing", 1.6, 0.4)
		await _pass(0.22)
		_miss(boss, "hit_head", 0.8)
		await _pass(0.75)


func _drag() -> void:
	AudioCues.play("fin_grab")
	AudioCues.play("driver_hurt", 1.0)
	player.rig.play("qte/drag", 1.0, 0.0)
	boss.rig.play("qte/dragged", 1.0, 0.0)
	var mine := D27Grip.of(player.rig)
	mine.let_go("Left", 0.1)   # (that arm swings as he walks)
	mine.hold("Right", _on(boss.rig, "chest", 0.02, 0.2, 0.12), 0.12, 0.09, boss.rig)    # behind him, by the collar
	var from := FAR - 0.9
	var to := 1.15
	var long := (from - to) / _f("drag_speed")
	var gone := [0.0]
	_put(player, Vector3(0, 0, from), Vector3.ZERO)
	_film(func(_t: float) -> Array:  # beside them, backwards ahead of them
		var z: float = gone[0]
		return [_stage * Vector3(2.15 - z * 0.12, 0.72, from - z - 1.25 + z * 0.1), _stage * Vector3(0, 1.0, from - z + 0.32), 60.0, 7.0])
	var t := 0.0
	var stepped := 0.0
	while t < long and running:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		stepped += dt
		if stepped > 0.36:
			stepped = 0.0
			AudioCues.play("footstep", randf_range(0.8, 0.95))
		gone[0] = (from - to) * smoothstep(0.0, 1.0, clampf(t / long, 0.0, 1.0)) * 0.35 + (from - to) * clampf(t / long, 0.0, 1.0) * 0.65
		player.global_position = _stage * Vector3(0, 0, from - gone[0])
		boss.global_position = _stage * Vector3(0, 0, from - gone[0] + 0.95)
	if not running:
		return
	# At the edge: round, by the collar, the drop beside them.
	_put(player, _P, _B)
	_put(boss, _B, _P)
	player.rig.play("qte/hold", 1.0, 0.0)
	boss.rig.play("qte/held", 1.0, 0.0)
	mine.hold("Left", _on(boss.rig, "chest", 0.08, 0.14, 0.2), 0.05, 0.09, boss.rig)
	mine.hold("Right", _on(boss.rig, "chest", -0.08, 0.14, 0.2), 0.05, 0.09, boss.rig)
	AudioCues.play("hit_cloth")
	_shake = 0.04
	_film(func(s: float) -> Array:  # past his ear on Player 1, the drop behind
		return [_stage * Vector3(-0.95 + s * 0.02, 2.2, 2.05 - s * 0.05), _head(player.rig) + _stage.basis * Vector3(-0.12, -0.12, -0.12), 48.0, -5.0])
	await _pass(0.25)
	if not running:
		return
	D16Bubble.say(self, player.rig, _s("you"), _s("line"), _f("line_seconds"))
	await _pass(_f("line_seconds"))

const _P := Vector3(0.42, 0, 0.8)
const _B := Vector3(-0.4, 0, 0.8)


# --- 4: the knife, Arjun, the throw --------------------------------------------------------------------------

func _throw() -> void:
	step = 4
	_give_knife()
	boss.rig.play("qte/knife", 1.0, 0.0)
	if arjun:
		_put(arjun, Vector3(-1.6, 0, 3.4), _B)
		_rig_of(arjun).play("run", 1.0, 0.0)
	_film(func(_s2: float) -> Array:  # his hand at the belt, and up with it
		var h := _joint(boss.rig, "r_wrist")
		return [_stage * Vector3(0.12, 1.28, 2.1), h, 38.0, 8.0])
	await _pass(0.42)
	if not running:
		return
	_knife.visible = true
	AudioCues.play("blade_take", 1.35)
	await _pass(0.3)
	if arjun:
		_slide(arjun, Vector3(-1.6, 0, 3.4), _A, 0.32)
	await _pass(0.28)
	if not running:
		return
	D17GameSpeed.slow("d20_qte", _f("moment"))
	if arjun:
		_put(arjun, _A, _B)
		_rig_of(arjun).play("qte/catch", 1.0, 0.0)
		if D28Apart.on():
			D27Grip.wrist(_rig_of(arjun), "Right", boss.rig, "Right", 0.05)
		else:
			D27Grip.of(_rig_of(arjun)).hold("Right", _on(boss.rig, "r_wrist", 0, 0, 0), 0.05, 0.07)
	AudioCues.play("blade_catch")
	AudioCues.play("fin_grab")
	_shake = 0.05
	_film(func(s: float) -> Array:  # the knife and the hand that stops it
		var h := _joint(boss.rig, "r_wrist")
		return [h + _stage.basis * Vector3(0.62 - s * 0.05, -0.12, 0.42), h + Vector3.UP * 0.02, 46.0, -8.0])
	await _pass(0.36)
	D17GameSpeed.clear("d20_qte")
	if not running:
		return
	await _pass(0.45)
	if not running:
		return
	# Both take him.
	_knife.queue_free()
	var wide := D28Apart.on()     # (Draft 28: beside him, not in him and not in each other)
	_put(player, Vector3(0.62, 0, 0.92) if wide else Vector3(0.42, 0, 1.0), Vector3(0.36, 0, 0.0) if wide else Vector3.ZERO)
	if arjun:
		_put(arjun, Vector3(-0.62, 0, 0.95) if wide else Vector3(-0.55, 0, 1.05), Vector3(-0.36 if wide else -0.1, 0, 0.0))
		_rig_of(arjun).play("qte/heave", 1.0, 0.0)
	player.rig.play("qte/heave", 1.0, 0.0)
	boss.rig.play("qte/thrown", 1.0, 0.0)
	var mine := D27Grip.of(player.rig)     # collar and belt, one side each (the side next to him), until he is out of their hands
	var q := -1.0 if wide else 1.0
	mine.hold("Left", _on(boss.rig, "chest", 0.14 * q, 0.1, 0.16), 0.1, 0.09, boss.rig)
	mine.hold("Right", _on(boss.rig, "spine", 0.2 * q, 0.02, 0.12), 0.1, 0.09, boss.rig)
	if arjun:
		var his := D27Grip.of(_rig_of(arjun))
		his.hold("Right", _on(boss.rig, "chest", -0.14 * q, 0.1, 0.16), 0.1, 0.09, boss.rig)
		his.hold("Left", _on(boss.rig, "spine", -0.2 * q, 0.02, 0.12), 0.1, 0.09, boss.rig)
	AudioCues.play("grab_grunt")
	_film(func(s: float) -> Array:  # from outside: the roof, the two, and he comes over
		var him := boss.global_position + Vector3.UP * 0.4
		var two := _stage * Vector3(-0.05, 1.3, 0.8)
		him = two + (him - two).limit_length(2.4)   # (not after him into the empty sky: the two at the wall stay in the picture)
		return [_stage * Vector3(3.7 - s * 0.25, 2.5 + s * 0.12, -3.9), two.lerp(him, smoothstep(0.5, 1.2, s) * 0.85), 60.0, -6.0])
	_fly_over()
	await _pass(0.5 if wide else 0.6)
	for r: D4Rig in [player.rig, _rig_of(arjun) if arjun else null]:
		if r:
			for side: String in ["Left", "Right"]:
				D27Grip.of(r).let_go(side, 0.05 if wide else 0.08)
	await _pass(0.22 if wide else 0.12)
	AudioCues.play("fin_throw_whoosh")
	D17GameSpeed.slow("d20_qte", _f("moment"))
	await _pass(0.2)
	D17GameSpeed.clear("d20_qte")
	await _pass(_f("fall_seconds"))
	if not running:
		return
	player.rig.play("qte/look")
	if arjun:
		_rig_of(arjun).play("qte/look")
	_film(func(s: float) -> Array:  # the two at the edge, from below
		return [_stage * Vector3(-0.6, 1.62 + s * 0.1, -2.5), _stage * Vector3(-0.05, 1.36, 0.95), 46.0, 0.0])
	await _pass(_f("last_seconds"))

const _A := Vector3(-0.42, 0, 1.75)


## Up, over the wall, down: `boss` along a throw. Gore off: onto the awning.
func _fly_over() -> void:
	var stops := not GoreSettings.blood_on()
	var hold := _stage * Vector3(0.0, 0, 0.55)
	var spin := [0.0]
	var landed := [false]
	boss.global_position = hold
	boss.global_basis = _stage.basis.rotated(Vector3.UP, PI)
	_move_t = 0.0
	_move = func(t: float) -> void:
		if landed[0]:
			return
		var at := Vector3(0, 0, 0.55)
		if t < 0.5:  # they swing him back
			at += Vector3(0, 0.1 * smoothstep(0.0, 0.5, t), 0.18 * smoothstep(0.0, 0.5, t))
		elif t < 0.78:
			var k := (t - 0.5) / 0.28
			at = Vector3(0, lerpf(0.1, 1.05, k), lerpf(0.73, -0.45, k))
		else:
			var f := t - 0.78
			var go := Vector2(2.3, 2.2) if stops else Vector2(_f("throw_out"), _f("throw_up"))  # (gore off: onto the awning)
			at = Vector3(0, 1.05 + go.y * f - 4.9 * f * f, -0.45 - go.x * f)
		var tilt := 0.0 if t < 0.5 else -minf((t - 0.5) * 3.4, PI / 2.0 if stops else 60.0)
		spin[0] = tilt
		var floor_y := -_f("awning_below") + 0.12
		if stops and t > 0.9 and at.y <= floor_y:
			landed[0] = true
			boss.rig.play("qte/lies", 1.0, 0.0)
			boss.global_basis = _stage.basis.rotated(Vector3.UP, PI * 0.5)
			boss.global_position = _stage * Vector3(0.2, floor_y, at.z)
			AudioCues.play("knockdown", 0.8)
			AudioCues.play("hit_cloth", 0.7)
			_shake = 0.08
			_dip()
			return
		boss.global_transform = _stage * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -tilt), at)
		if at.y < -_f("gone_below"):
			boss.visible = false


## The awning gives under him.
func _dip() -> void:
	if not is_instance_valid(_awning):
		return
	var tw := create_tween()
	for y: float in [-0.35, 0.1, -0.05, 0.0]:
		tw.tween_property(_awning, "position:y", _awning.position.y + y, 0.13).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(boss, "global_position:y", boss.global_position.y + y, 0.13).set_trans(Tween.TRANS_SINE)


func _make_awning() -> void:
	var s := D18Shapes.new()
	var stripes := 10
	for i in stripes:
		s.box("red" if i % 2 == 0 else "white", Vector3(0.62, 0.06, 2.9), Vector3((i - stripes / 2.0 + 0.5) * 0.62, 0, -1.75), Basis(Vector3.RIGHT, 0.0))
		s.box("red" if i % 2 == 0 else "white", Vector3(0.62, 0.3, 0.04), Vector3((i - stripes / 2.0 + 0.5) * 0.62, -0.14, -3.2))
	for x: float in [-3.0, 3.0]:
		s.cyl("steel", 0.04, 2.9, Vector3(x, -0.06, -1.75), "z", 6)
	_awning = MeshInstance3D.new()
	(_awning as MeshInstance3D).mesh = s.mesh({"red": D18Shapes.material(Color(0.75, 0.12, 0.1), 0.9, 0.0, 0.05), "white": D18Shapes.material(Color(0.9, 0.88, 0.8), 0.9, 0.0, 0.05), "steel": D18Shapes.material(Color(0.4, 0.42, 0.45), 0.5, 0.4)})
	add_child(_awning)
	_awning.global_transform = _stage * Transform3D(Basis(), Vector3(0, -_f("awning_below"), 0.0))


func _give_knife() -> void:
	var s := D18Shapes.new()
	s.box("dark", Vector3(0.026, 0.034, 0.11), Vector3.ZERO)
	s.box("steel", Vector3(0.007, 0.034, 0.17), Vector3(0, 0.002, -0.14))
	var m := MeshInstance3D.new()
	m.mesh = s.mesh({"dark": D18Shapes.material(Color(0.05, 0.05, 0.06), 0.6), "steel": D18Shapes.material(Color(0.9, 0.93, 0.96), 0.2, 0.4, 0.2)})
	var r := boss.rig
	var hand: BoneAttachment3D = r.joints["r_wrist"]
	hand.add_child(m)
	var wrist := r._rest("RightHand")
	var dir := (wrist - r._rest("RightForeArm")).normalized()
	m.transform = r.skeleton.get_bone_global_rest(r.skeleton.find_bone(hand.bone_name)).affine_inverse() * Transform3D(Basis(Vector3.UP, PI), wrist + dir * 0.07)
	m.visible = false
	_knife = m


# --- a miss --------------------------------------------------------------------------------------------------------

## His blow lands: a little health, never the last of it.
func _miss(from: Node3D, clip: String, speed: float) -> void:
	misses += 1
	player.rig.play(clip, speed, 0.0)
	AudioCues.play("player_hit")
	AudioCues.play("heavy_hit", 0.9)
	_shake = 0.08
	_bleed(_head(player.rig), _stage.basis * Vector3(0.3, 0.2, -1.0), 2)
	player.set_health(maxf(player.health - player.max_health * _f("miss"), 1.0))
	var tw := create_tween()
	_dark.color = Color(0.7, 0.0, 0.0, 0.35)
	tw.tween_property(_dark, "color", Color(0, 0, 0, 0), 0.4)
	print("[D20Qte] missed step %d, health %.0f; the step again (d20_qte.gd _miss; [d20_qte] miss)" % [step, player.health])
	if is_instance_valid(from):
		_shot_t = 0.0


func _bleed(at: Vector3, way: Vector3, sprays: int) -> void:
	if not GoreSettings.blood_on() or session.blood == null:
		return
	for i in sprays:
		session.blood._spray(at, (way + Vector3(randf_range(-0.4, 0.4), randf_range(-0.1, 0.5), randf_range(-0.4, 0.4))).normalized(), 0.8)


# --- a button --------------------------------------------------------------------------------------------------------

## Shows `what`; everything else slows. True: pressed in time.
func _ask(what: String) -> bool:
	if not on():
		return true
	_asking = what
	_word = _s(what.to_lower())
	_left = 1.0
	_hit = false
	_ring.visible = true
	_ring.queue_redraw()
	D17GameSpeed.slow("d20_qte", _f("slow"))
	AudioCues.play("fight_slowmo_in")
	asked.emit(what)
	var long := _f("seconds")
	var from := Time.get_ticks_usec()
	var t := 0.0
	var tests_wait := 0.5
	while t < long and not _hit and running:
		await get_tree().process_frame
		t = (Time.get_ticks_usec() - from) / 1000000.0
		_left = clampf(1.0 - t / long, 0.0, 1.0)
		_ring.queue_redraw()
		if by_itself != "" and t > tests_wait and (by_itself == "all" or misses >= step * int(by_itself)):
			_hit = true
	_asking = ""
	_ring.visible = false
	D17GameSpeed.clear("d20_qte")
	AudioCues.play("fight_slowmo_out")
	if running:
		answered.emit(what, _hit)
	return _hit


func press() -> void:
	if _asking != "":
		_hit = true


func _input(event: InputEvent) -> void:
	if _asking == "":
		return
	if event.is_action_pressed({"DODGE": "dodge", "ATTACK": "attack", "GRAB": "block"}[_asking]) and not event is InputEventMouseButton:
		_hit = true
		get_viewport().set_input_as_handled()
	elif (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed):
		if event.position.distance_to(_middle()) < _f("size") * 0.75:
			_hit = true
			get_viewport().set_input_as_handled()


## Where the button is: right, at the thumb.
func _middle() -> Vector2:
	var size := _ring.size
	return Vector2(size.x - _f("from_right"), size.y - _f("from_bottom"))


var _disc: D42Glass


func _draw_ring() -> void:
	var at := _middle()
	var r := _f("size") * 0.5
	var beat := 1.0 + 0.05 * sin(Time.get_ticks_msec() * 0.018)
	var color: Color = Config.value("d20_qte", _asking.to_lower() + "_color") if _asking != "" else Color.WHITE
	if _disc == null:
		_disc = D42Glass.behind(_ring)      # Draft 42: glass
	if _disc:
		_disc.put(at, r * 1.8 * beat, color, 0.0, 0.3)
	else:
		_ring.draw_circle(at, r * 1.12, Color(0, 0, 0, 0.55))
		_ring.draw_circle(at, r * 0.86 * beat, color)
		_ring.draw_arc(at, r, 0.0, TAU, 64, Color(1, 1, 1, 0.2), r * 0.13, true)
	if _left > 0.0:
		_ring.draw_arc(at, r, -PI / 2.0, -PI / 2.0 + TAU * _left, 64, Color(1, 1, 1) if _left > 0.35 else Color(1.0, 0.3, 0.2), r * (0.07 if _disc else 0.15), true)
	var font := ThemeDB.fallback_font
	var fs := int(r * 0.42)
	var w := font.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_ring.draw_string_outline(font, at + Vector2(-w / 2.0, fs * 0.36), _word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, Color(0, 0, 0, 0.8))
	_ring.draw_string(font, at + Vector2(-w / 2.0, fs * 0.36), _word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	if not OS.has_feature("mobile"):
		var key := "[%s]" % _s(_asking.to_lower() + "_key") if _asking != "" else ""
		var kw := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		_ring.draw_string_outline(font, at + Vector2(-kw / 2.0, -r * 1.3), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 8, Color.BLACK)
		_ring.draw_string(font, at + Vector2(-kw / 2.0, -r * 1.3), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)


# --- the screen, the camera, time ------------------------------------------------------------------------------------

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 40
	add_child(_ui)
	for i in 2:  # a film's black bars
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		b.offset_top = 0.0 if i == 0 else -_f("bars")
		b.offset_bottom = _f("bars") if i == 0 else 0.0
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(b)
		_bars.append(b)
	_ring = Control.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.visible = false
	_ring.draw.connect(_draw_ring)
	_ui.add_child(_ring)
	_dark = ColorRect.new()
	_dark.color = Color(0, 0, 0, 0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_dark)


func _fade(to: float, seconds: float) -> void:
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(_dark, "color", Color(0, 0, 0, to), seconds)
	await tw.finished


## A shot: called every frame with its real seconds, it gives [from, to, lens, tilt in degrees].
func _film(shot: Callable) -> void:
	_shot = shot
	_shot_t = 0.0
	_aim_camera(0.0)


func _aim_camera(dt: float) -> void:
	if not _shot.is_valid() or cam == null:
		return
	var s: Array = _shot.call(_shot_t)
	var from: Vector3 = s[0]
	var to: Vector3 = s[1]
	_shake = maxf(_shake - dt * 0.22, 0.0)
	var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake
	if from.distance_to(to) < 0.05:
		return
	var way := (to - from).normalized()
	cam.global_position = from + off
	cam.look_at(to + off * 0.5, Vector3.UP.rotated(way, deg_to_rad(float(s[3]))))
	cam.fov = s[2]


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real := clampf((now - _last_us) / 1000000.0, 0.0, 0.1)
	_last_us = now
	if _move.is_valid():
		_move_t += delta
		_move.call(_move_t)
	_shot_t += real
	_aim_camera(real)


## Game seconds.
func _pass(seconds: float) -> void:
	var t := 0.0
	while t < seconds and running:
		await get_tree().process_frame
		t += get_process_delta_time()


func _slide(who: Node3D, from: Vector3, to: Vector3, seconds: float) -> void:
	who.global_position = _stage * from
	create_tween().tween_property(who, "global_position", _stage * to, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
