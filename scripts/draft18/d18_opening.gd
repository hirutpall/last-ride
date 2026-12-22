class_name D18Opening
extends D16Intro
## Draft 18 M1: the wedding-day opening ([d18_opening] in data/draft4.cfg).
## Extends the Draft 16 intro (camera, SKIP, narration screen, boarding) and
## looks every setting up in [d18_opening] first, then in [d16_intro].
##   "hotel"  Player 1 and his four friends walk out; four supercars parked
##   "send"   the friends' lines ([d18_opening] send_lines)
##   "tocars" the friends walk to their cars; engines start
##   "reply"  Player 1: "Okay, don't worry, I'll be there."
##   "burn"   a very short burnout, then "launch": they shoot past the camera
##   "phone"  the SHAPIDO booking app (D17Phone, as before)
##   "tammy"  Tammy (Fiancee) calls while the auto pulls up
##   "driver" the driver's line, then "story" and "board" as in Draft 16.
## SKIP jumps to the ride from any of them.

var friends: Array[D4Rig] = []
var cars: Array[D18Supercar] = []
var box: D18Box
var _walks: Array = []  # {rig, from, to, wait, time}
var _sent := 0
var _answered := false
var _tammy_said := false
var _panning := false
var _pan := Quaternion()


static func on() -> bool:
	return Config.has_value("d18_opening", "enabled") and bool(Config.value("d18_opening", "enabled"))


func _f(key: String) -> float:
	return float(_v(key))


func _v(key: String) -> Variant:
	return Config.value("d18_opening" if Config.has_value("d18_opening", key) else "d16_intro", key)


func begin(m: Node) -> void:
	D17Phone.texts = _v("phone_texts")
	box = D18Box.new()
	add_child(box)
	super.begin(m)


func _build_office(d: float) -> Node3D:
	return D18Hotel.build(d, _f("office_front"))


func _go(s: String) -> void:
	match s:
		"exit":
			s = "hotel"  # (the Draft 16 names)
		"wait":
			s = "tammy"
	if s in ["phone", "story", "board"]:
		super._go(s)
		if s == "phone":
			D18Stand.play(actor)
			actor.phone.visible = true
		if s == "story":
			box.hide_caller()
		return
	stage = s
	_t = 0.0
	match s:
		"hotel":
			_make_people()
			_shot("shot_hotel", _f("hotel_push"))
		"send":
			_shot("shot_send", 0.3)
			for r: D4Rig in friends:
				_face(r, actor.global_position - r.global_position)
			_say_next_send()
		"tocars":
			_shot("shot_tocars", 0.8)
			for i in friends.size():
				var car := cars[i]
				_add_walk(friends[i], car.global_position + Vector3(-1.45, 0.0, 0.2), _f("friend_speed"), 0.1 * i)
		"reply":
			_face(actor, Track.point(_f("office_at") + 1.5, 4.0) - actor.global_position)
			_shot("shot_reply", 0.3)
			for i in friends.size():
				friends[i].visible = false
				var car := cars[i]
				car.after(0.25 * i, car.start_engine)
			AudioCues.play("door_slam")
			box.done.connect(_go.bind("burn"), CONNECT_ONE_SHOT)
			box.say(str(_v("player_name")), str(_v("player_line")), _f("line_seconds"))
		"burn":
			_shot("shot_burn", 0.8)
			for i in cars.size():
				var car := cars[i]
				car.merge = _f("park_side") - _f("lane_side")
				# The front car leaves first.
				car.after(_f("leave_gap") * i, car.burnout.bind(_f("burn_seconds")))
		"launch":
			_shot("shot_launch", 0.0)
		"tammy":
			D18Stand.play(actor)
			actor.phone.visible = true
			_face(actor, Track.point(_f("office_at") + 4.0, 5.0) - actor.global_position)
			_shot("shot_tammy", _f("call_push"))
			AudioCues.play("intro_ring")
			box.show_caller(str(_v("caller")), str(_v("ringing_text")))
			_auto.pull_over(_f("office_at") + _f("auto_stop_ahead"), main.ride._road.parking_side())
		"driver":
			actor.play("phone_call")
			_shot("shot_line", 0.0)
			_turn_driver(true)
			AudioCues.play("driver_yell")
			box.done.connect(func() -> void:
				if stage == "driver":
					_go("story"), CONNECT_ONE_SHOT)
			box.say(str(_v("driver_name")), str(_v("driver_line")), _f("line_seconds"))


func _process(delta: float) -> void:
	super._process(delta)
	if stage == "" or _ended or get_tree().paused:
		return
	_step_walks(delta)
	match stage:
		"hotel":
			if _walks.is_empty() and _t >= _f("hotel_time"):
				_go("send")
		"tocars":
			if _t >= _f("tocars_time"):
				_go("reply")
		"burn":
			if _t >= _f("burn_seconds") + _f("burn_cut"):
				_go("launch")
		"launch":
			_pan_after(cars[-1], delta)
			if _t >= _f("launch_time"):
				for car in cars:
					car.queue_free()
				cars.clear()
				_go("phone")
		"tammy":
			if not _answered and _t >= _f("ring_time"):
				_answered = true
				AudioCues.stop("intro_ring")
				actor.play("phone_call")
				box.caller_status(str(_v("on_call_text")))
				box.done.connect(func() -> void: _tammy_said = true, CONNECT_ONE_SHOT)
				box.say(str(_v("caller")), str(_v("tammy_line")), _f("tammy_seconds"))
			if _tammy_said and not _auto.driving:
				_go("driver")


## The launch camera whips round after the last car as it shoots past.
func _pan_after(car: D18Supercar, delta: float) -> void:
	var to := car.global_position + Vector3.UP * 0.6 - cam.global_position
	if _panning or (car.state == "launch" and to.length() < _f("pan_near")):
		if not _panning:
			_panning = true
			_pan = cam.global_transform.basis.get_rotation_quaternion()
		_pan = _pan.slerp(Basis.looking_at(to, Vector3.UP).get_rotation_quaternion(), 1.0 - exp(-_f("pan_speed") * delta))
		cam.global_transform = Transform3D(Basis(_pan), cam.global_position)


func _make_people() -> void:
	var at := _f("office_at")
	var door := _f("office_front")
	var shirts: Array = _v("friend_shirts")
	var trousers: Array = _v("friend_trousers")
	var stands: Array = _v("friend_stands")
	actor.global_position = Track.point(at, door + 1.6)
	_add_walk(actor, Track.point(at, _f("stand_side")), _f("walk_speed"), 0.0)
	var looks: Array = Config.value("d18_cars", "cars")
	var spots: Array = _v("car_spots")
	for i in stands.size():
		var r := D4Rig.new()
		r.setup(HumanoidRig.Look.PLAYER, shirts[i], false, trousers[i])
		r.name = "Friend%d" % (i + 1)
		main.add_child(r)
		D18Suit.friend(r, i)
		var st: Vector2 = stands[i]
		r.global_position = Track.point(at + st.x * 0.45, door + 0.9 + 0.8 * (i % 2))
		_add_walk(r, Track.point(at + st.x, st.y), _f("walk_speed"), 0.2 + 0.15 * i)
		friends.append(r)
		var car := D18Supercar.make(looks[i])
		main.add_child(car)
		car.global_position = Track.point(at + float(spots[i]), _f("park_side"))
		cars.append(car)


func _say_next_send() -> void:
	var lines: Array = _v("send_lines")
	if _sent >= lines.size():
		_go("tocars")
		return
	var l: Array = lines[_sent]
	_sent += 1
	box.done.connect(_say_next_send, CONNECT_ONE_SHOT)
	box.say(str(l[0]), str(l[1]), _f("line_seconds"))


func _add_walk(r: D4Rig, to: Vector3, speed: float, wait: float) -> void:
	_walks.append({"rig": r, "from": r.global_position, "to": to, "wait": wait,
			"time": maxf(r.global_position.distance_to(to) / speed, 0.1), "t": 0.0})
	_face(r, to - r.global_position)


func _step_walks(delta: float) -> void:
	for w: Dictionary in _walks.duplicate():
		w.wait -= delta
		if w.wait > 0.0:
			continue
		var r: D4Rig = w.rig
		if r.current() != "walk":
			r.play("walk")
		w.t += delta
		r.global_position = (w.from as Vector3).lerp(w.to, clampf(w.t / w.time, 0.0, 1.0))
		if w.t >= w.time:
			_walks.erase(w)
			D18Stand.play(r)
			if stage == "hotel":
				_face(r, Track.point(_f("office_at"), _f("stand_side") + 0.6) - r.global_position if r != actor else Vector3(-1, 0, 0))


func skip() -> void:
	if box.speaking:
		for c: Dictionary in box.done.get_connections():
			box.done.disconnect(c.callable)
	super.skip()


func _end() -> void:
	if _ended:
		return
	for r in friends:
		if is_instance_valid(r):
			r.queue_free()
	for car in cars:
		if is_instance_valid(car):
			car.queue_free()
	friends.clear()
	cars.clear()
	_walks.clear()
	box.queue_free()
	D17Phone.texts = {}
	super._end()
