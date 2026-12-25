class_name D27Opening
extends D18Opening
## Draft 27: the wedding-day opening at The Grand Mysuru ([d27_opening], then [d18_opening],
## then [d16_intro] in data/draft4.cfg). The stages are those of D18Opening; different here:
##   "hotel"  they come out of the glass doors and down the steps on the red carpet; after
##            hotel_cut s the camera goes to the foot of the steps
##   "tocars" the friends walk to the four cars round the fountain
##   "burn", "launch"  each car drives its own bend out of the forecourt (D27Supercar)
##   "phone"  Player 1 now waits at the kerb; from here on as before.
## The hotel itself is part of the street (RoadBuilder, D27Hotel).

var _cut := false
var _cut_at := 0.0  # (the second shot of "hotel" begins here)


func _v(key: String) -> Variant:
	return Config.value("d27_opening", key) if Config.has_value("d27_opening", key) else super._v(key)


func _build_office(_d: float) -> Node3D:
	return Node3D.new()  # (it already stands there)


## A place in the hotel's own space: x out from the doors, z along the road; on the ground.
func _spot(p: Vector2) -> Vector3:
	return D27Hotel.now.to_global(Vector3(p.x, D27Hotel.ground(p.x) - 0.02, p.y))


func _go(s: String) -> void:
	if s == "phone":  # he has walked out to the kerb while the cars drove off
		actor.global_position = Track.point(_f("office_at"), _f("stand_side"))
	super._go(s)
	match stage:
		"hotel":
			_cut = false
		"tocars":
			_walks.clear()
			_to_cars()
		"reply":
			_face(actor, _spot(Vector2(16.0, -1.6)) - actor.global_position)
		"burn":
			_start_cars()


func _process(delta: float) -> void:
	super._process(delta)
	if stage == "hotel" and not _cut and _t >= _f("hotel_cut"):
		_cut = true
		_cut_at = _t
		_shot("shot_steps", _f("steps_push"))


func _move_camera() -> void:
	if stage != "hotel" or not _cut:
		super._move_camera()
		return
	var k := smoothstep(0.0, 1.0, clampf((_t - _cut_at) / _cam_time, 0.0, 1.0))
	cam.global_transform = _cam_from.interpolate_with(_cam_to, k)


func _make_people() -> void:
	var starts: Array = _v("starts")
	var vias: Array = _v("vias")
	var stands: Array = _v("stands")
	var shirts: Array = _v("friend_shirts")
	var trousers: Array = _v("friend_trousers")
	for i in starts.size():
		var r := actor
		if i > 0:
			r = D4Rig.new()
			r.setup(HumanoidRig.Look.PLAYER, shirts[i - 1], false, trousers[i - 1])
			r.name = "Friend%d" % i
			main.add_child(r)
			D18Suit.friend(r, i - 1)
			friends.append(r)
		r.global_position = _spot(starts[i])
		_add_way(r, [_spot(vias[i]), _spot(stands[i])], _f("walk_speed"))
	var names: Array = D27Hotel.v("cars")
	for i in names.size():
		var car := D27Supercar.create(names[i], D27Hotel.now)
		main.add_child(car)
		var a := deg_to_rad(float((D27Hotel.v("car_turns") as Array)[i]))
		var ring := float(D27Hotel.v("ring"))
		car.global_position = D27Hotel.now.to_global(Vector3(float(D27Hotel.v("ring_at")) - ring * cos(a), 0.0, -ring * sin(a)))
		car.global_rotation.y = -a * 0.86 - PI / 2.0
		cars.append(car)


## A walk through several places, one after the other.
func _add_way(r: D4Rig, way: Array, speed: float) -> void:
	_add_walk(r, way[0], speed, 0.0)
	_walks[-1]["next"] = way.slice(1)
	_walks[-1]["speed"] = speed


## As in D18Opening, but the feet follow the steps, and a walk can have more than one part.
func _step_walks(delta: float) -> void:
	for w: Dictionary in _walks.duplicate():
		var r: D4Rig = w.rig
		if r.current() != "walk":
			r.play("walk")
		w.t += delta
		var p := (w.from as Vector3).lerp(w.to, clampf(w.t / w.time, 0.0, 1.0))
		p.y = D27Hotel.now.position.y + D27Hotel.ground(D27Hotel.now.to_local(p).x) - 0.02
		r.global_position = p
		var next: Array = w.next
		if w.t < w.time:
			continue
		if not next.is_empty():
			w.from = r.global_position
			w.to = next.pop_front()
			w.time = maxf((w.from as Vector3).distance_to(w.to) / float(w.speed), 0.1)
			w.t = 0.0
			_face(r, (w.to as Vector3) - (w.from as Vector3))
			continue
		_walks.erase(w)
		D18Stand.play(r)
		if stage == "hotel":
			_face(r, (actor.global_position if r != actor else _spot(Vector2.ZERO)) - r.global_position)  # (he turns round to them)


## Everybody to the door of his car on the side where he stands, round the other cars.
func _to_cars() -> void:
	for i in friends.size():
		var car := cars[i]
		var side := signf(car.to_local(friends[i].global_position).x)
		var door := car.to_global(Vector3(side * 1.32, 0.0, 0.1))
		var z := D27Hotel.now.to_local(door).z
		var way: Array = [door]
		if absf(z) > 5.0:  # the outer cars: past the nose of the inner one
			way.push_front(_spot(Vector2(14.9, signf(z) * 2.7)))
		_add_way(friends[i], way, _f("friend_speed"))


## Each car gets its bend from where it stands into the lane, and its moment to start.
func _start_cars() -> void:
	var at := _f("office_at")
	for i in cars.size():
		var car := cars[i] as D27Supercar
		var how: Vector3 = (D27Hotel.v("car_ways") as Array)[i]
		var a := car.global_position
		var b := a - car.global_basis.z * how.x
		var d := Track.point(at + how.z, _f("lane_side"))
		var c := Track.point(at + how.z - how.y, _f("lane_side"))
		car.hold = float((D27Hotel.v("car_waits") as Array)[i])
		car.route.clear()
		for k in 41:
			var p := a.bezier_interpolate(b, c, d, k / 40.0)
			p.y = lerpf(0.0, D27Hotel.now.position.y, smoothstep(8.0, 11.0, -p.x))
			car.route.append(p)


func _pan_after(_car: D18Supercar, delta: float) -> void:
	super._pan_after(cars[int(_f("last_car"))], delta)
