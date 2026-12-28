class_name D20Throw
extends Node3D
## Draft 20 step 4: the machete flies out, turning, and comes back into his hand
## ([d20_machete]). Not physics: a set way, so it always ends the same. It flies at one part
## of the body (`parts`) and turns so that it arrives point first, goes `deep` metres in, stays
## in him for `stuck` seconds and is pulled out again. Whoever comes within `hit_radius` of its
## way is hit instead. With gore off the point only knocks against him.
## One throw knocks a normal enemy out.
## Button THROW (only while he holds the machete) or the key Z.
##   var t := D20Throw.new(); weapon.add_child(t); t.watch(weapon)

signal hit(who: Node3D)
signal caught

var weapon: D20Weapon
var player: D4Player
var fight: D4Fight
var wait := 0.0
var counts := {"thrown": 0, "hit": 0, "caught": 0}
var _button: TouchButton
var _label: Label
var _phase := ""  # "", "arm", "out", "stuck", "back"
var force_part := ""  # for tests
var part := ""  # the joint (D4Rig.joints) it flies at
var off_by := 0.0  # for tests: how far the point was from that joint when it hit (m)
var _off := Vector3.ZERO  # stuck: from the joint to the fist end
var _t := 0.0
var _model: MeshInstance3D
var _swish: D20Swish
var _target: D4Driver
var _way := Vector3.ZERO
var _end := Vector3.ZERO
var _left := 0.0
var _turn := 0.0
var _spins := false


static func _f(key: String) -> float:
	return float(Config.value("d20_machete", key))


func watch(w: D20Weapon) -> void:
	weapon = w
	player = w.player
	fight = w.fight
	process_physics_priority = 10
	if not InputMap.has_action("throw_weapon"):
		InputMap.add_action("throw_weapon")
		var k := InputEventKey.new()
		k.physical_keycode = OS.find_keycode_from_string(str(Config.value("d20_machete", "throw_key")))
		InputMap.action_add_event("throw_weapon", k)
	if w.hud:
		var at: Vector2 = Config.value("d20_machete", "button_offset")
		w.hud._add_button("THROW", _f("button_size"), Color(0.55, 0.62, 0.7), at, throw)
		_button = w.hud._root.get_child(-1)
		_button.visible = false
		for l in _button.get_children():
			if l is Label:
				_label = l


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("throw_weapon", false, true) and player.keyboard_enabled:
		throw()


func flying() -> bool:
	return _phase in ["out", "stuck", "back"]


func ready_now() -> bool:
	if weapon.katana:
		return false
	if weapon.kind != "machete" or not weapon.armed() or _phase != "" or wait > 0.0 or fight.over or player.locked or player.held:
		return false
	return player.state == D4Player.State.FREE or (player.state == D4Player.State.STRIKE and player._impact_done)


func throw() -> bool:
	if not ready_now():
		return false
	_target = fight.pick_target(player, player.move_direction(), player.view) as D4Driver
	if _target and D4Player.flat_distance(_target.global_position, player.global_position) > _f("throw_far"):
		_target = null
	player._stop_tween()
	player.state = D4Player.State.FREE
	if player.start_execute("blade/throw") <= 0.0:
		return false
	player.rig.play("blade/throw", 1.0, 0.03)
	player._execute_length = 0.46
	if _target:
		player._face(_target.global_position - player.global_position)
	elif player.move_direction().length() > 0.05:
		player._face(player.move_direction())
	_phase = "arm"
	_t = 0.0
	return true


func _physics_process(delta: float) -> void:
	wait = maxf(wait - delta, 0.0)
	if _button:
		_button.visible = weapon.kind == "machete" and not fight.over
		_button.modulate.a = 1.0 if ready_now() or flying() else 0.45
		_label.text = "THROW" if wait <= 0.0 else "THROW\n%d" % ceili(wait)
	if _phase == "":
		return
	_t += delta
	match _phase:
		"arm":
			if _target and is_instance_valid(_target):
				player._turn_to(_target, 28.0, delta)  # he looks at him until it leaves his hand
			if player.state != D4Player.State.EXECUTE:
				_phase = ""
			elif _t >= 0.24:
				_let_fly()
		"out":
			_fly_out(delta)
		"stuck":
			_stay(delta)
		"back":
			_fly_back(delta)


func _let_fly() -> void:
	_phase = "out"
	counts.thrown += 1
	wait = _f("throw_wait")
	weapon.away = true
	weapon.stick.model.visible = false
	_model = D20Machete.blade_model()
	fight.add_child(_model)
	_swish = D20Swish.new()
	fight.add_child(_swish)
	var from := weapon.stick.place().origin
	_model.global_position = from
	_way = -player.global_basis.z
	if _target:
		_pick_part()
		var to := _goal() - from
		_way = to.normalized()
		_left = to.length() + 2.0
	else:
		_left = _f("throw_empty")
	_left = minf(_left, _free(from, _way))
	_turn = -TAU * maxf(1.0, roundf(_f("throw_turns") * _left / _f("throw_speed")))
	AudioCues.play("blade_throw")
	_spin(true)


## How far it can fly before a wall.
func _free(from: Vector3, way: Vector3) -> float:
	var s: Node = weapon.get_parent()
	return float((s.roof as D20Roof).wall_on(from, way).far) if s is D20RoofSession else 60.0


func _pick_part() -> void:
	part = force_part if force_part != "" else str((Config.value("d20_machete", "parts") as Array).pick_random())


func _joint() -> Vector3:
	var j: Node3D = _target.rig.joints.get(part)
	if j == null:
		return _target.global_position + Vector3.UP * 1.25
	return j.global_position + (Vector3.UP * 0.1 if part == "head" else Vector3.ZERO)


## How far the point goes past the joint; with gore off it stops at his skin.
func _deep() -> float:
	return _f("deep") if GoreSettings.blood_on() else -0.14


## Where the fist end is when the point is in him.
func _goal() -> Vector3:
	var at := _joint()
	return at - _model.global_position.direction_to(at) * (D20Machete.LENGTH - _deep())


func _place(delta: float, turn := true) -> void:
	if turn:
		_turn += TAU * _f("throw_turns") * delta
	var side := _way.cross(Vector3.UP).normalized()
	# It turns like a saw, a little leaning.
	var up := (Vector3.UP + side * 0.35).normalized()
	var ahead := up.cross(side).normalized()
	var z := ahead * cos(_turn) - up * sin(_turn)
	var axis := ahead.cross(up).normalized()
	_model.global_basis = Basis(z.cross(axis), z, axis).orthonormalized() if false else Basis(axis, z.cross(axis), z).orthonormalized()
	var mid := _model.global_transform
	mid.origin += mid.basis.z * 0.3
	_swish.draw(mid, 0.8, delta)
	if not _spins:
		_spin(true)      # (pulled out of him: on its way back)


## Draft 34: the sound of the turning blade, as long as it flies.
func _spin(yes: bool) -> void:
	_spins = yes
	if yes:
		AudioCues.play("blade_spin")
	else:
		AudioCues.stop("blade_spin")


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and _spins:
		_spin(false)      # (goes on by itself with the next metre it flies)


func _fly_out(delta: float) -> void:
	if _target and is_instance_valid(_target) and player.state == D4Player.State.EXECUTE:
		player._turn_to(_target, 20.0, delta)
	var step := minf(_f("throw_speed") * delta, _left)
	# Somebody else steps into its way: him then.
	for d: Node3D in fight.drivers:
		if d is D4Driver and d != _target and not d.out and d.can_be_hit():
			var on: Vector3 = d.global_position - _model.global_position
			on.y = 0.0
			if on.dot(_way) > 0.0 and on.length() < 1.3 and on.slide(_way).length() < _f("hit_radius"):
				_target = d
				_pick_part()
				break
	if _target and is_instance_valid(_target) and not _target.out and _target.can_be_hit():
		var goal := _goal()
		var far := _model.global_position.distance_to(goal)
		_way = _model.global_position.direction_to(_joint())
		var steps := maxf(far / maxf(_f("throw_speed") * delta, 0.001), 1.0)
		_turn = lerpf(_turn, 0.0, 1.0 / steps)  # (its last turn ends as it arrives: point first)
		if steps <= 1.0:
			_model.global_position = goal
			_turn = 0.0
			_place(delta, false)
			_strike(_target)
			return
		_model.global_position = _model.global_position.move_toward(goal, step)
		_place(delta, false)
		_left = maxf(_left - step, 0.05)
		return
	_model.global_position += _way * step
	_left -= step
	_place(delta)
	if _left <= 0.0:
		if _free(_model.global_position, _way) < 0.4:
			AudioCues.play("blade_clash")
			if weapon._feel():
				weapon._feel().clash(_model.global_position, 0.7)
		_phase = "back"


## In him: it goes with that part of his body, then comes out.
func _stay(delta: float) -> void:
	if not is_instance_valid(_target) or _t >= _f("stuck") or _deep() < 0.0:
		_phase = "back"
		_turn = 0.0
		if is_instance_valid(_target) and _deep() > 0.0:
			_bleed(_joint(), 2)
			AudioCues.play("blade_hit", 1.25)
		return
	_model.global_position = _joint() + _off
	_swish.draw(_model.global_transform, 0.8, delta)


func _bleed(at: Vector3, sprays: int) -> void:
	var blood: Variant = weapon.get_parent().get("blood")
	if blood is D6Blood and GoreSettings.blood_on():
		for i in sprays:
			blood._spray(at, (_way * (1.0 if i % 2 else -1.0) + Vector3(randf_range(-0.7, 0.7), randf_range(0.0, 0.6), randf_range(-0.7, 0.7))).normalized(), 1.0)
		var s: Variant = weapon.get_parent()
		s.execution._blood(at, _f("throw_pool"), int(_f("throw_drops")))
		var j: Node3D = _target.rig.joints.get(part)
		if j:  # the wound stays on him
			blood._stain(_target, j, -_way, 1.0)


func _strike(d: D4Driver) -> void:
	counts.hit += 1
	_phase = "stuck"
	_spin(false)
	_t = 0.0
	_off = _model.global_position - _joint()
	off_by = (_model.global_position + _model.global_basis.z * (D20Machete.LENGTH - _deep())).distance_to(_joint())
	_bleed(_joint(), 3)
	D17GameSpeed.slow("d20_throw", _f("hit_slow"))
	get_tree().create_timer(_f("hit_slow_time"), true, false, true).timeout.connect(func() -> void: D17GameSpeed.clear("d20_throw"))
	var away := d.global_position - player.global_position
	away.y = 0.0
	fight.body_hit.emit(d, player, "blade/throw", true, 0.0)
	AudioCues.play("blade_hit")
	if weapon.camera:
		weapon.camera.shake(0.2)
	player.combo += 1
	player.stats.landed += 1
	d.strikes_taken += 1
	if d is D20Enemy and (d as D20Enemy).tough:
		d.take_strike(player, "blade/throw", true)  # (step 6: the mini boss does not go down at once)
	else:
		d._face(-away)
		d.put_out()
	hit.emit(d)
	print("[D20Throw] the machete hits the %s of %s, he is out (d20_throw.gd _strike; [d20_machete] parts)" % [part, d.name])


func _fly_back(delta: float) -> void:
	var hand := player.global_position + Vector3.UP * 1.3
	var to := hand - _model.global_position
	var step := _f("back_speed") * delta
	_way = to.normalized()
	# Round to his right a little, not back on the same line.
	var bend := _way.cross(Vector3.UP).normalized() * minf(to.length() * 0.35, 1.5)
	_model.global_position += (to + bend).normalized() * step
	_place(delta)
	if player.is_defeated() or fight.over and player.state == D4Player.State.DEFEATED:
		weapon.lay_blade(_model.global_position)
		_gone()
		weapon.lose()
		return
	if to.length() <= step + 0.45:
		_gone()
		weapon.away = false
		if weapon.stick:
			weapon.stick.model.visible = true
		counts.caught += 1
		AudioCues.play("blade_catch")
		if player.state == D4Player.State.FREE:
			player.rig.play("blade/catch", 1.0, 0.0)
		caught.emit()


func _exit_tree() -> void:
	if _spins:
		_spin(false)
	D17GameSpeed.clear("d20_throw")


func _gone() -> void:
	_phase = ""
	_spin(false)
	for n: Node in [_model, _swish]:
		if is_instance_valid(n):
			n.queue_free()
	_model = null
