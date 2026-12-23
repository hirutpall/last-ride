class_name D20Finish
extends Node3D
## Draft 20 step 4: the finishers with a weapon ([d20_finish]).
##   stick, normal    a blow on the head, he goes to his knees, the stick goes through his head
##                    into the roof, slanting, and holds him there (the stick is used up)
##   machete, normal  as if to hug him, through the belly, he lets him down slowly
##   stick, Level 2   thrown with all his strength through head, chest or belly: it carries him
##                    to the next wall and pins him there, or over the edge of the roof
##   machete, Level 2 thrown: a head, an arm or a leg comes off; the machete stays there
## Gore off: a heavy blow instead, he flies and stays down, no blood, nothing goes through him.
## The normal ones are begun by D4Player._begin_finisher, Level 2 by D15PowerL2 ("weapon").
## Also here: whoever goes over the edge (fall_off), used by the bare-handed throw.

signal done(what: String)

const PARTS := {"head": "Head", "left arm": "LeftArm", "right arm": "RightArm", "left leg": "LeftLeg", "right leg": "RightLeg"}

var session: D20RoofSession
var weapon: D20Weapon
var fight: D4Fight
var player: D4Player
var running := ""  # "stake", "hug", "knock", "hurl"
var victim: D4Driver
## For tests: force what is random. part: a key of PARTS, or "head", "chest", "spine"; end: "wall", "off".
var force := {}
var last := {}
var _t := 0.0
var _step := 0
var _dir := Vector3.FORWARD
var _spot := Vector3.ZERO
var _with := ""
var _l2: D15PowerL2
var _fly := {}
var _over: Array = []  # over the edge: [body, speed, what is in him, seconds]
var _loose: Array = []  # pieces in the air: [node, speed, turning, floor]
var _held: Array = []  # [body, joint, where that joint stays, seconds left]


static func on() -> bool:
	return Config.has_value("d20_finish", "enabled") and bool(Config.value("d20_finish", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d20_finish", key))


func watch(s: D20RoofSession) -> void:
	session = s
	weapon = s.weapon
	fight = s.fight
	player = s.player
	process_physics_priority = 12  # after the fighters and D15PowerL2
	weapon.finish = self


func _gore() -> bool:
	return GoreSettings.blood_on()


func _joint(d: D4Driver, named: String) -> Vector3:
	var j: Node3D = d.rig.joints.get(named)
	if j == null:
		return d.global_position + Vector3.UP
	return j.global_position + (Vector3.UP * 0.1 if named == "head" else Vector3.ZERO)


## He stands still and does only what this finisher does to him.
func _take(d: D4Driver) -> void:
	D20Blade.give_victim(d.rig)
	d._stop_tween()
	if d.state != D4Driver.State.DOWN:
		d._set_state(D4Driver.State.REACT)
		d._state_length = INF
	d.velocity = Vector3.ZERO
	weapon.let_fall(d)
	if session.pulling:
		session.pulling.hold[d] = true  # (nobody drags him away)


## He is out, lying or hanging as `clip` has him from second `from`.
func _out(d: D4Driver, clip: String, from: float) -> void:
	if d.out:
		return
	d.strikes_taken += 1
	d.put_out(clip)
	d._play(clip, 1.0, from)


func _bleed(at: Vector3, big := 1.0) -> void:
	if _gore():
		session.execution._blood(at, _f("pool") * big, int(_f("drops") * big))


func _shake(much: float) -> void:
	if weapon.camera:
		weapon.camera.shake(much)


func _slow(factor: float, seconds: float) -> void:
	D17GameSpeed.slow("d20_finish", factor)
	get_tree().create_timer(seconds, true, false, true).timeout.connect(func() -> void: D17GameSpeed.clear("d20_finish"))


func _exit_tree() -> void:
	D17GameSpeed.clear("d20_finish")


# --- the normal ones ---------------------------------------------------------------------------------

## D4Player: he would now begin his finisher. True: this one instead.
func begin(d: Node3D, to: Vector3) -> bool:
	if not on() or not weapon.armed() or running != "" or not (d is D4Driver):
		return false
	victim = d
	_with = weapon.kind
	_dir = Vector3(to.x, 0, to.z).normalized() if Vector2(to.x, to.z).length() > 0.05 else -player.global_basis.z
	player._stop_tween()
	player.state = D4Player.State.FREE
	running = "knock" if not _gore() else ("stake" if _with == "stick" else "hug")
	var clip: String = {"stake": "stick/stake", "hug": "blade/hug", "knock": "stick/smash" if _with == "stick" else "blade/kick"}[running]
	if player.start_execute(clip) <= 0.0:
		running = ""
		return false
	player._execute_length = INF
	player._last_target = victim
	player.stats.strikes += 1
	_take(victim)
	fight.start_finisher(victim)
	D17GameSpeed.slow("finisher", _f("speed"))
	victim._loop("stunned", 1.0)
	player._face(_dir)
	victim._face(-_dir)
	_t = 0.0
	_step = 0
	_glide({"stake": 1.0, "hug": 0.8, "knock": 1.05}[running], 0.22)
	last = {"what": running, "with": _with}
	print("[D20Finish] %s on %s (d20_finish.gd begin; [d20_finish])" % [running, victim.name])
	return true


## Player 1 to `far` metres before him.
func _glide(far: float, seconds: float) -> void:
	var stop := victim.global_position - _dir * far
	stop.y = 0.0
	player._stop_tween()
	player._tween = player.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	player._tween.tween_property(player, "global_position", stop, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _landed(d: D4Driver) -> void:
	player.stats.landed += 1
	player.combo += 1
	fight.finisher_landed.emit(d)
	session.execution.finished.erase(d)  # (this was the execution)
	session.pulling.timed.erase(d)


func _over_now() -> void:
	var what := running
	var d := victim
	running = ""
	victim = null
	player.stats.finishers += 1
	var heal := float(Config.value("d4_finisher", "heal"))
	player.stats.healed += minf(heal, player.max_health - player.health)
	player.set_health(player.health + heal)
	player.chain_step = 0
	player._execute_length = 0.0
	fight.end_finisher()
	if is_instance_valid(d):
		session.execution.executed.emit(d)  # counts for Level 2, as an execution in the yard
	done.emit(what)


func _physics_process(delta: float) -> void:
	_step_over_edge(delta)
	_step_loose(delta)
	_step_held(delta)
	if running == "" or running == "hurl":
		return
	_t += delta
	if not is_instance_valid(victim) or player.state != D4Player.State.EXECUTE:
		if running != "":
			_over_now()
		return
	call("_do_" + running)


func _do_knock() -> void:
	var at := 0.52 if _with == "stick" else 0.4
	if _step == 0 and _t >= at:
		_step = 1
		AudioCues.play("stick_hit_heavy")
		_shake(0.25)
		victim.thrown = 2.2
		victim.strikes_taken += 1
		victim._set_state(D4Driver.State.REACT)
		victim.put_out()
		_landed(victim)
		if _with == "stick" and not weapon.unbreakable:
			weapon._wear_out("finisher")
	if _t >= at + 0.6:
		_over_now()


## Times: the clip "stick/stake" (0.4 the blow, 1.2 through), his own "vic/staked" from 0.4 on.
func _do_stake() -> void:
	var d := victim
	if _step == 0 and _t >= 0.4:
		_step = 1
		d._play("vic/staked", 1.0, 0.0)
		AudioCues.play("stick_hit_heavy")
		fight.body_hit.emit(d, player, "stick/smash", true, 0.0)
		_shake(0.18)
		_glide(1.05, 0.2)
	var side := _dir.cross(Vector3.UP)
	var way := (-side * 0.42 + _dir * 0.16 + Vector3.DOWN).normalized()
	var head := _joint(d, "head")
	var long := weapon._f("long")
	var deep := (head.y + 0.04) / -way.y  # from his head to a hand's breadth in the roof
	if _step >= 1 and _step < 3 and weapon.stick and _t > 0.8:
		var k := smoothstep(1.02, 1.2, _t)
		k = k * k
		var tip := head + way * lerpf(-0.16, deep, k)
		weapon.stick.aim = Transform3D(Basis(Quaternion(Vector3.BACK, way)), tip - way * long * 0.5)
		weapon.stick.aimed = smoothstep(0.8, 1.0, _t)
	if _step == 1 and _t >= 1.1:
		_step = 2
		_slow(_f("dip"), _f("dip_time"))
		AudioCues.play("blade_hit")
		AudioCues.play("fin_bone_crack")
		_bleed(head, 1.0)
		_shake(0.3)
	if _step == 2 and _t >= 1.2:
		_step = 3
		var to := Transform3D(Basis(Quaternion(Vector3.BACK, way)), head + way * (deep - long * 0.5))
		AudioCues.play("stick_block", 0.7)
		weapon.plant(to)
		_out(d, "vic/staked", _t - 0.4)
		_held.append([d, "head", head, 0.8])
		_landed(d)
		last["stick"] = to
	if _step == 3 and _t >= 1.5:
		_step = 4
		_glide(1.5, 0.45)  # he lets go and steps back
	if _t >= 2.1:
		_over_now()


## Times: "blade/hug" (0.55 through, 1.05 to 1.4 out of him), "vic/stabbed" from 0.5 on.
func _do_hug() -> void:
	var d := victim
	if _step == 0 and _t >= 0.3:
		_step = 1
		_glide(0.44, 0.24)
	var belly := _joint(d, "spine")
	if weapon.stick and _step >= 1 and _t < 1.45:
		var way := (_dir + Vector3.UP * 0.14).normalized()
		var fist := belly - way * (0.24 + 0.75 * (1.0 - smoothstep(0.4, 0.53, _t)) + 0.6 * smoothstep(1.1, 1.4, _t))
		weapon.stick.aim = Transform3D(Basis(Quaternion(Vector3.BACK, way)), fist)
		weapon.stick.aimed = smoothstep(0.34, 0.46, _t) * (1.0 - smoothstep(1.3, 1.45, _t))
	if _step == 1 and _t >= 0.5:
		_step = 2
		AudioCues.play("blade_hit", 0.9)
		AudioCues.play("fin_grab")
		_slow(_f("dip"), _f("dip_time"))
		fight.body_hit.emit(d, player, "blade/hug", true, 0.0)
		_bleed(belly, 0.6)
		_shake(0.2)
		_out(d, "vic/stabbed", 0.0)
		_landed(d)
	if _step == 2 and _t >= 1.2:
		_step = 3
		AudioCues.play("blade_hit", 1.25)
		_bleed(belly, 0.8)
	if _step == 3 and _t >= 2.75:
		_step = 4
		AudioCues.play("knockdown", 0.8)
		_bleed(d.global_position + _dir * 0.6 + Vector3.UP * 0.15, 1.3)
	if _t >= 2.9:
		if weapon.stick:
			weapon.stick.aimed = 0.0
		_over_now()


# --- Level 2 ------------------------------------------------------------------------------------------

## D15PowerL2 after the power-up and its pulse rings.
func l2_begin(d: D4Driver, l2: D15PowerL2) -> void:
	_l2 = l2
	victim = d
	running = "hurl"
	_with = weapon.kind
	_t = 0.0
	_step = 0
	_fly = {}
	_take(d)
	if d.state != D4Driver.State.DOWN:
		d._loop("stunned", 1.0)
	last = {"what": "hurl", "with": _with, "end": "", "part": ""}
	_plan(d)
	var far := D4Player.flat_distance(player.global_position, _spot)
	if far > 0.8:
		player.start_execute("fr/backflip" if player.rig.anim.has_animation("fr/backflip") else "dash")
		player.rig.play(player.rig.anim.current_animation, 1.0, 0.0)
		player._execute_length = INF
		player._face(d.global_position - player.global_position)
		var t := clampf(far / 13.0, 0.34, 0.6)
		player.rig.anim.speed_scale = 1.0
		_fly.leap = t
		player._stop_tween()
		player._tween = player.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		player._tween.tween_property(player, "global_position", _spot, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		fight.dashed.emit()
	else:
		_fly.leap = 0.0


## Where he throws from, and what lies behind the other one: the nearest wall or edge.
func _plan(d: D4Driver) -> void:
	var roof := session.roof
	var now := player.global_position - d.global_position
	now.y = 0.0
	now = now.normalized() if now.length() > 0.05 else Vector3.BACK
	var off: bool = _with == "stick" and _gore() and randf() < _f("off_share")
	if force.has("end"):
		off = force.end == "off"
	var best := INF
	_spot = d.global_position + now * _f("throw_from")
	_dir = -now
	for k: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.6, -1.6, 2.2, -2.2, 3.1]:
		var from := now.rotated(Vector3.UP, k)
		var spot := d.global_position + from * _f("throw_from")
		if not roof.clear(spot):
			continue
		var wall := roof.wall_on(d.global_position + Vector3.UP, -from)
		var cost := float(wall.far) + absf(k) * 1.6 + (6.0 if wall.low_between else 0.0) + (100.0 if off and wall.high else 0.0)
		if float(wall.far) < 1.6:
			cost += 20.0
		if cost < best:
			best = cost
			_spot = spot
			_dir = -from
			_fly.wall = wall
	_spot.y = 0.0
	if _fly.has("wall") and _fly.wall.high:
		off = false
	_fly.off = off


## D15PowerL2 asks every frame; true when Player 1 is through with it.
func l2_step(delta: float) -> bool:
	_t += delta
	var d := victim
	if _step == 0:
		if is_instance_valid(d):
			d._face(player.global_position - d.global_position)
		if _t < float(_fly.leap):
			return false
		_step = 1
		_t = 0.0
		player._stop_tween()
		player.state = D4Player.State.FREE
		player.start_execute("stick/hurl" if _with == "stick" else "blade/hurl")
		player._execute_length = INF
		if is_instance_valid(d):
			_dir = d.global_position - player.global_position
			_dir.y = 0.0
			_dir = _dir.normalized()
			player._face(_dir)
			d._face(-_dir)
		return false
	if _step == 1:
		if _t >= 0.45 and not _fly.has("slowed"):
			_fly.slowed = true
			_slow(_f("dip"), _f("dip_time"))
		if _t >= 0.66:
			_step = 2
			_release()
		return false
	if _step == 2:
		_fly_step(delta)
	if _step == 3 and _t >= 1.75:
		running = ""
		victim = null
		player._execute_length = 0.0
		done.emit("hurl")
		return true
	return false


func _release() -> void:
	var d := victim
	var from := weapon.stick.place().origin
	_fly.model = D20Stick.make_model(weapon._f("long")) if _with == "stick" else D20Machete.blade_model()
	fight.add_child(_fly.model)
	_fly.swish = D20Swish.new()
	fight.add_child(_fly.swish)
	_fly.at = from
	_fly.turn = -TAU * 1.75  # (it arrives across him, its middle at the joint)
	if _with == "stick":
		weapon.use_up()
		_fly.part = force.get("part", ["head", "chest", "spine"].pick_random())
		_fly.joint = _fly.part
	else:
		weapon.lose()
		_fly.part = force.get("part", PARTS.keys().pick_random())
		_fly.joint = {"head": "head", "left arm": "l_elbow", "right arm": "r_elbow", "left leg": "l_knee", "right leg": "r_knee"}[_fly.part]
	last.part = _fly.part
	AudioCues.play("blade_throw", 0.8)
	AudioCues.play("fin_throw_whoosh")
	_shake(0.25)
	print("[D20Finish] Level 2 %s: thrown at the %s of %s (d20_finish.gd _release; [d20_finish])" % [_with, _fly.part, d.name if is_instance_valid(d) else "?"])


func _place_model(delta: float, way: Vector3) -> void:
	var m: MeshInstance3D = _fly.model
	if _with == "stick":
		m.global_transform = Transform3D(Basis(Quaternion(Vector3.BACK, way)), _fly.at)
		(_fly.swish as D20Swish).draw(m.global_transform, 1.75, delta)
	else:
		if _fly.has("hit"):
			_fly.turn += delta * TAU * 7.0
		var side := way.cross(Vector3.UP).normalized()
		var flat: bool = not str(_fly.part).ends_with("arm")
		var up := side if flat else Vector3.UP  # flat like a saw through neck and knee, upright through an arm
		var z := way * cos(_fly.turn) + up * sin(_fly.turn)
		var axis := way.cross(up).normalized()
		m.global_transform = Transform3D(Basis(axis, z.cross(axis), z).orthonormalized(), _fly.at)
		(_fly.swish as D20Swish).draw(Transform3D(m.global_basis, m.global_position + m.global_basis.z * 0.3), 0.8, delta)


func _fly_step(delta: float) -> void:
	var d := victim
	var speed := _f("fly_speed")
	if not _fly.has("hit"):
		var to := (_aim_at(d) if is_instance_valid(d) else Vector3(_fly.at) + _dir) - Vector3(_fly.at)
		if _with == "machete":
			_fly.turn = lerpf(float(_fly.turn), TAU * 0.25, minf(speed * delta / maxf(to.length(), 0.001), 1.0))
		if to.length() > speed * delta:
			_fly.at += to.normalized() * speed * delta
			_place_model(delta, to.normalized())
			return
		_fly.at += to
		_place_model(delta, _dir)
		_fly.hit = true
		_strike()
		return
	if _with != "stick" or not _gore():
		_blade_on(delta)
		return
	_carry(delta)


## Where the fist end (machete) or the middle (stick) must be so that it really goes through
## him: the blade lies across the joint that comes off, the stick's end is just through him.
func _aim_at(d: D4Driver) -> Vector3:
	if _with == "stick":
		return _joint(d, _fly.joint) - _dir * (weapon._f("long") * 0.5 - 0.3)
	var at := _cut_at(d)
	var up := _dir.cross(Vector3.UP).normalized() if not str(_fly.part).ends_with("arm") else Vector3.UP
	return at - up * 0.42


## The joint itself: neck, shoulder or knee.
func _cut_at(d: D4Driver) -> Vector3:
	var sk := d.rig.skeleton
	return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(D4Rig.B + PARTS[_fly.part]))).origin


func _strike() -> void:
	var d := victim
	var at: Vector3 = _joint(d, _fly.joint) if _with == "stick" else _cut_at(d)
	if _with == "machete":
		var z: Vector3 = (_fly.model as Node3D).global_basis.z
		var from: Vector3 = _fly.at
		last.off_by = (at - from).slide(z).length()
	var gore := _gore()
	AudioCues.play("blade_hit")
	AudioCues.play("fin_punch_crunch")
	_shake(0.4)
	_slow(_f("dip"), _f("dip_time"))
	fight.body_hit.emit(d, player, "blade/hurl" if _with == "machete" else "stick/hurl", true, 0.0)
	_l2._shockwave(d, at)
	_l2._close(d.rig.joints.get("head" if _fly.joint == "head" else "chest"), Vector3.ZERO, _dir, "close_punch")
	if not gore:  # knocked over, that is all
		d.thrown = 3.0
		_l2._kill(d)
		_fly.wall = {"far": 1.5}
		return
	_bleed(at, 1.2)
	if _with == "stick":
		_l2._kill(d, "vic/flown")
		var wall: Dictionary = session.roof.wall_on(d.global_position + Vector3.UP, _dir)
		_fly.wall = wall
		_fly.from = d.global_position
		_fly.gone = 0.0
		_fly.high = at.y
		return
	var clip: String = "headless" if _fly.part == "head" else ("armless" if str(_fly.part).ends_with("arm") else "legless")
	AudioCues.play("fin_arm_tear")
	var piece := D20Cut.sever(d.rig, PARTS[_fly.part], self)
	last.piece = piece
	var side := _dir.cross(Vector3.UP)
	_loose.append([piece, _dir * randf_range(1.8, 3.0) + side * randf_range(-1.2, 1.2) + Vector3.UP * (3.6 if _fly.part == "head" else 2.6), Vector3(randf_range(-9, 9), randf_range(-3, 3), randf_range(-9, 9)), 0.1])
	_l2._kill(d, "vic/" + clip)


## The machete goes on a few metres, comes down and stays there; so does a stick with gore off.
func _blade_on(delta: float) -> void:
	if not _fly.has("fall"):
		_fly.fall = _dir * _f("fly_speed") * 0.42 + Vector3.UP * 0.8
	_fly.fall += Vector3.DOWN * 9.8 * delta
	var next: Vector3 = Vector3(_fly.at) + Vector3(_fly.fall) * delta
	if not session.roof.clear(next) and next.y < 1.2:
		_fly.fall = Vector3(-_fly.fall.x * 0.25, _fly.fall.y, -_fly.fall.z * 0.25)
		next = Vector3(_fly.at) + Vector3(_fly.fall) * delta
	_fly.at = next
	_place_model(delta, _dir)
	if next.y <= 0.06:
		if _with == "machete":
			weapon.lay_blade(next)
			AudioCues.play("blade_take", 0.8)
		else:
			AudioCues.play("stick_take", 0.8)
		_end_flight()


## The stick has him and does not stop: to the wall, or over the edge.
func _carry(delta: float) -> void:
	var d := victim
	if not is_instance_valid(d):
		_end_flight()
		return
	var wall: Dictionary = _fly.wall
	var far := float(wall.far)
	if d.is_physics_processing():
		d.set_physics_process(false)
		d._update_spark()
		d._update_icon()
	_fly.gone += _f("carry_speed") * delta
	var stop := far - 0.2
	var k := clampf(float(_fly.gone) / maxf(stop, 0.1), 0.0, 1.0)
	var over: bool = _fly.off
	var place: Vector3 = Vector3(_fly.from) + _dir * minf(float(_fly.gone), stop if not over else INF)
	var lift := (sin(k * PI) * 0.5 if wall.low_between else 0.12 * sin(k * PI)) if not over else 1.05 * smoothstep(0.1, 0.85, k)
	if wall.low_between:
		lift = maxf(lift, 0.95 * smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.85, 1.0, k) * (0.0 if over else 1.0)))
	d.global_position = Vector3(place.x, lift, place.z)
	_fly.at = _joint(d, _fly.joint) - _dir * lerpf(weapon._f("long") * 0.5 - 0.3, 0.25, clampf(float(_fly.gone) / 1.2, 0.0, 1.0))
	_place_model(delta, _dir)
	if over and float(_fly.gone) >= far + 0.9:
		var model: MeshInstance3D = _fly.model
		model.reparent(d.rig.joints.get(_fly.joint), true)
		_fly.model = null
		fall_off(d, _dir * _f("carry_speed") + Vector3.UP * 2.0)
		last.end = "off"
		_end_flight()
	elif not over and k >= 1.0:
		_pin(d, wall)
		_end_flight()


func _pin(d: D4Driver, wall: Dictionary) -> void:
	last.end = "high wall" if wall.high else "low wall"
	d.global_position.y = 0.0
	d._face(-_dir)
	d._play("vic/pinned_high" if wall.high else "vic/pinned_low", 1.0, 0.0)
	AudioCues.play("stick_hit_heavy", 0.8)
	AudioCues.play("knockdown")
	_shake(0.4)
	_bleed(Vector3(_fly.at), 0.8)
	var model: MeshInstance3D = _fly.model
	_fly.model = null
	# When he hangs there the stick is put exactly through him, its end in the wall.
	var joint: String = _fly.joint
	var way := (_dir + Vector3.DOWN * 0.12).normalized()
	var root := Vector3(_fly.from) + _dir * float(wall.far)
	var settle := func() -> void:
		if not is_instance_valid(d) or not is_instance_valid(model):
			return
		var at := _joint(d, joint)
		var deep := (root - at).dot(_dir) + 0.22
		var low_edge := at.y + way.y * deep
		var w := way
		if not wall.high and low_edge > 0.95:  # (the low wall ends there: steeper)
			w = (_dir * deep + Vector3.UP * (0.85 - at.y)).normalized()
		model.global_transform = Transform3D(Basis(Quaternion(Vector3.BACK, w)), at + w * (deep - weapon._f("long") * 0.5))
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(_k: float) -> void: settle.call(), 0.0, 1.0, 0.6)


func _end_flight() -> void:
	for n: Variant in [_fly.get("model"), _fly.get("swish")]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_fly.erase("model")
	_step = 3


# --- in the air ---------------------------------------------------------------------------------------

## `d` (out already) goes over the edge with this speed and falls out of sight.
func fall_off(d: D4Driver, speed: Vector3) -> void:
	d.set_physics_process(false)
	d._update_spark()
	d._update_icon()
	_over.append([d, speed, 0.0])
	var spot := d.rig.find_child("Blob", true, false) as Node3D
	if spot:
		spot.visible = false
	AudioCues.play("driver_death", 0.9)


## Thrown off the roof with all his strength (D20Hurl): `speed` = (along `way`, up) in m/s when
## he lets go. From then on only his weight pulls at him, over the wall and down to the street.
func hurl(d: D4Driver, way: Vector3, speed: Vector2, skel: Transform3D) -> void:
	way.y = 0.0
	way = way.normalized()
	d.rig.in_air = true
	fall_off(d, way * speed.x + Vector3.UP * speed.y)
	_over[-1].append_array([way, skel, d.global_position.y + d.rig.position.y])
	d.rig.position.y = 0.0
	d.global_position.y = float(_over[-1][5])
	d._face(-way)
	session.power_l2._ring(d.global_position, Basis(Quaternion(Vector3.UP, way)), 2.2, 6.0, 0.35)
	d.spark.visible = false
	d.markers.visible = false
	AudioCues.play("pk_land_heavy", 1.2)
	AudioCues.play("fin_throw_whoosh", 0.75)
	_shake(D20Hurl.f("shake"))
	last["hurled"] = [speed, 0.0]
	print("[D20Finish] thrown at %.1f m/s, %.0f degrees up (d20_finish.gd hurl; [d20_hurl] strength, weight)" % [speed.length(), rad_to_deg(speed.angle())])


func _step_over_edge(delta: float) -> void:
	for e: Array in _over.duplicate():
		var d: Variant = e[0]
		if not is_instance_valid(d):
			_over.erase(e)
			continue
		e[1] += Vector3.DOWN * 9.8 * delta
		e[2] += delta
		d.global_position += e[1] * delta
		if e.size() > 3:  # he turns over and over, feet first
			var turned := float(e[2]) * TAU * D20Hurl.f("turns")
			d.rig.skeleton.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 - turned) * Basis(Vector3.UP, turned * 0.35), Vector3.ZERO) * (e[4] as Transform3D)
		else:
			d.rig.rotation.x += 2.4 * delta
		if d.global_position.y < -_f("gone_below"):
			d.visible = false
			_over.erase(e)


func _step_loose(delta: float) -> void:
	for e: Array in _loose.duplicate():
		var n: Node3D = e[0] if is_instance_valid(e[0]) else null
		if n == null:
			_loose.erase(e)
			continue
		e[1] += Vector3.DOWN * 9.8 * delta
		n.global_position += e[1] * delta
		n.global_basis = (Basis.from_euler(e[2] * delta) * n.global_basis).orthonormalized()
		if n.global_position.y < float(e[3]) and e[1].y < 0.0:
			n.global_position.y = e[3]
			if e[1].y < -1.6:
				e[1] = Vector3(e[1].x * 0.5, -e[1].y * 0.3, e[1].z * 0.5)
				e[2] *= 0.45
			else:
				_loose.erase(e)


## Whoever hangs on something stays there while he sinks into his last pose.
func _step_held(delta: float) -> void:
	for e: Array in _held.duplicate():
		if not is_instance_valid(e[0]) or e[3] <= 0.0:
			_held.erase(e)
			continue
		e[3] -= delta
		var off: Vector3 = (e[2] as Vector3) - _joint(e[0], e[1])
		off.y = 0.0
		(e[0] as Node3D).global_position += off
