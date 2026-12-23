class_name D20Grab
extends Node
## Draft 20 (designer): the rooftop fight begins with Player 1 and his four friends running to
## five sticks on the ground and snatching them up ([d20_grab]). Made by D20Roof._start on the
## first try; after a RETRY everybody has his stick at once (`arm`).
##   run     they come from the edge of the roof; low camera behind the sticks
##   pick    everybody snatches his up, a moment of slow motion on Player 1's hands
##   ready   from behind the five, the enemies in front; then the fight's own camera
## These sticks are extra ones: a broken one does not come back.
##   var g := D20Grab.new(); session.add_child(g); g.play(roof)

signal done

const AT := [Vector3(0, 0, -13.8), Vector3(2.1, 0, -14.3), Vector3(-2.1, 0, -14.3), Vector3(4.1, 0, -14.9), Vector3(-4.1, 0, -14.9)]
const FROM_Z := -18.9

var roof: D20Roof
var session: D20RoofSession
var stage := ""
var _who: Array = []  # [node, rig, his model on the ground, has it]
var _cam: Camera3D


static func on() -> bool:
	return Config.has_value("d20_grab", "enabled") and bool(Config.value("d20_grab", "enabled")) and D20Weapon.on()


static func _f(key: String) -> float:
	return float(Config.value("d20_grab", key))


## Sticks into everybody's hands without the scene.
static func arm(r: D20Roof) -> void:
	r.session.weapon._again = true  # (no dance)
	r.session.weapon.take()
	if r.session.friends:
		for f in r.session.friends.list:
			_give(f)


static func _give(f: D20Friend) -> void:
	if f.armed():
		return
	f.stick = D20Stick.new()
	f.stick.hold(f.rig)
	f.stick.set_meta("spot", [])
	f.stick_hits = 0
	f.stick_blocks = 0
	f.counts.sticks += 1


func play(r: D20Roof) -> void:
	name = "Grab"
	roof = r
	session = r.session
	stage = "run"
	var p := session.player
	session.fight.brain.enabled = false
	p.start_execute("run")
	p._execute_length = INF
	p.locked = true
	session.hud.visible = false
	_who = [[p, p.rig, null, false]]
	if session.friends:
		for f in session.friends.list:
			f._set_act(D20Friend.Act.HOLD)
			_who.append([f, f.rig, null, false])
	var turn := roof.frame.basis.get_euler().y + PI  # they run towards +z
	for i in _who.size():
		var w: Array = _who[i]
		var n: Node3D = w[0]
		n.global_position = roof.frame * Vector3(AT[i].x * 0.8, 0, FROM_Z - 0.25 * (i % 3))
		n.global_rotation.y = turn
		var m := D20Stick.make_model(float(Config.value("d20_stick", "long")))
		add_child(m)
		m.global_position = roof.frame * (AT[i] + Vector3(0, 0.03, 0.3))
		m.global_rotation.y = turn + PI / 2.0 + [0.12, -0.2, 0.25, -0.1, 0.18][i]
		w[2] = m
		_clip(w, "run", _f("run_speed") / 4.4)
	_cam = Camera3D.new()
	add_child(_cam)
	_look(Vector3(1.5, 0.35, -11.4), Vector3(0, 0.75, -16.5), 58.0)
	_cam.make_current()
	AudioCues.play("driver_yell", 1.1)
	await _run()
	if _over():
		return
	stage = "pick"
	for i in _who.size():
		_clip(_who[i], "stick/take", float(Config.value("d20_stick", "take_speed")))
	D17GameSpeed.slow("grab", _f("slow"))
	var t := 0.0
	while t < _f("pick_seconds") and not _over():
		var k := t / _f("pick_seconds")
		if t > 0.16:
			for w: Array in _who:
				_take(w)
		if k > 0.45:
			D17GameSpeed.clear("grab")
		_look(Vector3(1.25 - 0.4 * k, 0.45 + 0.75 * k, -11.7 - 0.2 * k), Vector3(0, 0.4 + 0.65 * smoothstep(0.1, 0.7, k), -13.9), 46.0 + 8.0 * k)
		await get_tree().process_frame
		t += get_process_delta_time()
	D17GameSpeed.clear("grab")
	if _over():
		return
	stage = "ready"
	for w: Array in _who:
		_clip(w, "stick/idle", 1.0)
	t = 0.0
	while t < _f("ready_seconds") and not _over():
		var k := smoothstep(0.0, 1.0, t / _f("ready_seconds"))
		_look(Vector3(1.6 - 1.1 * k, 0.7 + 1.5 * k, -17.4 - 0.4 * k), Vector3(0, 1.25 - 0.2 * k, -9.0), 55.0 + 10.0 * k)
		await get_tree().process_frame
		t += get_process_delta_time()
	if not _over():
		_end()


## Everybody to his stick.
func _run() -> void:
	var on_way := true
	while on_way and not _over():
		on_way = false
		var step := _f("run_speed") * get_process_delta_time()
		for i in _who.size():
			var n: Node3D = _who[i][0]
			var to: Vector3 = roof.frame * AT[i] - n.global_position
			to.y = 0.0
			n.global_position += to.limit_length(step)
			if to.length() > 0.05:
				on_way = true
		await get_tree().process_frame


func _clip(w: Array, clip: String, speed: float) -> void:
	if w[0] is D20Friend:
		(w[0] as D20Friend)._do(clip, speed)
	else:
		(w[1] as D4Rig).play(clip, speed, 0.0)


func _take(w: Array) -> void:
	if w[3]:
		return
	w[3] = true
	if is_instance_valid(w[2]):
		w[2].queue_free()
	if w[0] is D20Friend:
		_give(w[0])
	else:
		session.weapon._again = true
		session.weapon.take()


func _look(from: Vector3, to: Vector3, fov: float) -> void:
	_cam.global_position = roof.frame * from
	_cam.look_at(roof.frame * to)
	_cam.fov = fov


## The duel or SKIP AREA in the middle of it.
func _over() -> bool:
	if stage == "" or not is_inside_tree():
		return true
	if session.fight.over or roof.duel or roof.state != "fight":
		_end()
		return true
	return false


func _end() -> void:
	if stage == "":
		return
	stage = ""
	D17GameSpeed.clear("grab")
	for w: Array in _who:
		_take(w)
		if w[0] is D20Friend and w[0].act == D20Friend.Act.HOLD:
			w[0]._set_act(D20Friend.Act.FREE)
	var p := session.player
	p.locked = false
	if p.state == D4Player.State.EXECUTE:
		p.state = D4Player.State.FREE
		p.state_time = 0.0
	if not session.fight.over:
		session.fight.brain.enabled = true
		session.hud.visible = true
	session.camera._yaw = p.rotation.y
	session.camera._focus = p.global_position + Vector3.UP * 1.0
	session.camera.make_current()
	_cam.queue_free()
	done.emit()
	print("[D20Grab] everybody has a stick (d20_grab.gd; [d20_grab])")
