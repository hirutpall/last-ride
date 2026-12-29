class_name D29Drive
extends D24Garage
## Draft 29: the vehicles of Gauhati. Getting in, driving, camera, buttons: D24Garage as on the island. New: they stand along the
## streets of the plan and at the places (D29Places.parked), and the townspeople drive along roads that are no grid: over ramps and
## flyovers, on the left, in the direction of one-way streets (`_send`, `_onward`). Numbers: [d29_drive].

const NO := -1

var rides: D29Rides        # Draft 32 (null = none): autos that take him along, people whom he takes along
var passenger := false     # he sits in `driving`, but somebody else drives
var thrown := false        # (while somebody pulls him out)
var pedal: D35Pedal        # Draft 35: he pedals a cycle rickshaw himself (null = no)
var metors: D29Metors      # Draft 29.5 (null = none): the traffic stops for who lies on the road, and for a fight


static func n_(key: String) -> float:
	return float(Config.value("d29_drive", key))


func begin(w: D24Watch) -> void:
	watch = w
	walk = w.walk
	island = w.palace
	w.garage = self
	_rng.seed = 77
	var colours: Array = Config.value("d24_car", "colours")
	for e: Array in (island as D29City).places.parked + _on_the_roads():
		var c := D29Car.new()
		add_child(c)
		c.number = cars.size()
		c.make(str(e[2]), colours[cars.size() % colours.size()])
		c.park(e[0] if e.size() > 3 else _off_the_path(e[0], (c.spec["size"] as Vector3).x), e[1])
		c.crashed.connect(_crash.bind(c))
		cars.append(c)
		if e.size() > 3:
			c.set_meta("place", e[3])
			_stands[e[3]] = c
			_movable.append(c)
	_make_ui()
	_lamp = SpotLight3D.new()       # (D24Garage moves it; it stays dark: it is day)
	add_child(_lamp)
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a := before.call() as Dictionary if before.is_valid() else {}
		return a if not a.is_empty() else _offer()
	entered.connect(func(c: D24Car) -> void:
		_lamp.visible = false
		if c.kind == "cycle":      # Draft 29.7: a cycle rickshaw has no engine
			AudioCues.stop("sc_eng_low")
			AudioCues.stop("engine_rev")
			if D35Pedal.on() and not passenger:
				pedal = D35Pedal.begin(c, walk.rig, _gas)
				c.rolls = 0.0
				watch.sniper.say(str(Config.value("d35_pedal", "hint"))))
	left.connect(func(c: D24Car) -> void:
		if pedal:
			pedal.end()
			pedal = null
			c.rolls = -1.0)
	_gas.pressed.connect(func() -> void:
		if pedal:
			pedal.tap())
	print("[D29Drive] %d vehicles parked (d29_drive.gd begin; [d29_drive] parked)" % cars.size())


## Places at the left rim of the roads, all over the town. There are far more of them than vehicles: those that stand far behind
## Player 1 are set down again ahead of him, out of his sight (`_park_again`).
var places_: Array = []            # [place, yaw]
var _stands := {}                    # number of a place -> the vehicle that stands there
var _movable: Array[D24Car] = []
var _look_at_ := 0
var _last_own: D24Car                  # the one he drove last stays where he leaves it


func _on_the_roads() -> Array:
	var city := island as D29City
	for e: Dictionary in D29Plan.edges:
		if e["deck"] or float(e["w"]) < 8.0 or float(e["len"]) < 34.0:      # (narrower ones have no room for it: Draft 29.8)
			continue
		var pts: PackedVector3Array = e["pts"]
		for s: float in ([1.0] if e["one"] else [1.0, -1.0]):
			var gone := 0.0
			var next := 14.0 + _rng.randf() * 8.0
			for i in range(1, pts.size()):
				var l := pts[i].distance_to(pts[i - 1])
				while next < gone + l and next < float(e["len"]) - 14.0:
					var way := (pts[i] - pts[i - 1]).normalized()
					var p := pts[i - 1] + way * (next - gone) - way.cross(Vector3.UP) * s * (float(e["w"]) / 2 - 0.2)
					next += n_("parked_gap") + _rng.randf() * _rng.randf() * 26.0
					p.y = 0.04
					if D29Plan.deck_height(p, 1.6) >= 0.0 or city.on_path(p) < 0.4 or city.on_road(p - way.cross(Vector3.UP) * s * 1.1) > -0.5 or city.sides and city.sides.taken(p, 3.2):
						continue
					places_.append([p, atan2(-way.x * s, -way.z * s), way.cross(Vector3.UP) * s, float(e["w"])])      # (the rim of the road, which way, into the road, its width)
				gone += l
	for i in range(places_.size() - 1, 0, -1):
		var k := _rng.randi() % (i + 1)
		var x: Array = places_[i]
		places_[i] = places_[k]
		places_[k] = x
	var kinds: Array = Config.value("d29_drive", "parked")
	var many := int(D29City.pair("parked_many"))
	var out: Array = []
	var near: Array = range(places_.size()).filter(func(i: int) -> bool: return (places_[i][0] as Vector3).distance_to(walk.at) < n_("parked_far"))
	for i: int in near:
		if out.size() >= many:
			break
		if _walked(i):
			continue
		var kind: String = kinds[out.size() % kinds.size()]
		if kind == "bus" and float(places_[i][3]) < 12.0:
			kind = "auto"
		out.append([_beside_rim(i, _wide(kind)), places_[i][1], kind, i])
	print("[D29Drive] %d places to park, %d vehicles that move on with him" % [places_.size(), out.size()])
	return out


## A vehicle set by hand (D29Places.parked) that would stand on a footpath stands at the rim of the road instead.
func _off_the_path(p: Vector3, wide: float) -> Vector3:
	var city := island as D29City
	for t in 12:
		var on := city.on_road(p)
		if p.y > 1.0 or on < -2.6 - wide / 2 or on > wide / 2 + 0.1:
			return p
		var way := Vector3(city.on_road(p + Vector3.RIGHT) - city.on_road(p + Vector3.LEFT), 0, city.on_road(p + Vector3.BACK) - city.on_road(p + Vector3.FORWARD))
		if way.length() < 0.1:
			return p
		p += way.normalized() * 0.4
	return p


## Draft 29.8: a vehicle stands wholly inside the road, so that the footpath is free for the people.
func _beside_rim(i: int, wide: float) -> Vector3:
	return (places_[i][0] as Vector3) + (places_[i][2] as Vector3) * wide / 2


static func _wide(kind: String) -> float:
	var own: Dictionary = Config.value("d29_drive", "kinds")
	if own.has(kind) and (own[kind] as Dictionary).has("size"):
		return (own[kind]["size"] as Vector3).x
	return ((Config.value("d24_car", "kinds") as Dictionary)[D29Car.SPARE.get(kind, kind)]["size"] as Vector3).x


var _in_way := {}


## Does the way of the people of another road lead over this place to park? (at crossings; looked up once a place)
func _walked(i: int) -> bool:
	if _in_way.has(i):
		return _in_way[i]
	var to: Vector3 = places_[i][2]
	var at_: Vector3 = (places_[i][0] as Vector3) * Vector3(1, 0, 1) + to
	var way := to.cross(Vector3.UP)
	var long := 5.2 if float(places_[i][3]) >= 12.0 else 2.7
	var bad := false
	for e in D29Plan.edges_near(at_, 26.0):
		if bad:
			break
		if D29Plan.edges[e]["deck"] or not (D29Plan.edges[e]["box"] as Rect2).grow(float(D29Plan.edges[e]["w"]) / 2 + 8.0).has_point(Vector2(at_.x, at_.z)):
			continue
		for side: float in [1.0, -1.0]:
			if D29Plan.no_path(e, 1, side):
				continue
			var line := D29Plan.footpath(e, 1, side)
			for k in range(1, line.size()):
				for t in int(line[k].distance_to(line[k - 1]) / 0.8) + 1:
					var d := line[k - 1].move_toward(line[k], t * 0.8) - at_
					if absf(d.dot(to)) < 1.2 and absf(d.dot(way)) < long:
						bad = true
	_in_way[i] = bad
	return bad


func _park_again() -> void:
	if driving:
		_last_own = driving
	if _movable.is_empty() or places_.is_empty():
		return
	for t in 4:
		_look_at_ = (_look_at_ + 1) % _movable.size()
		var c := _movable[_look_at_]
		var far := n_("parked_far")
		var d := c.position.distance_to(walk.at)
		if d < far * 1.15 or c == _last_own or c == driving:
			continue
		var jump := d > far * 2.5       # (he was set somewhere else)
		for tries in 24:
			var i := _rng.randi() % places_.size()
			if c.kind == "bus" and float(places_[i][3]) < 12.0:
				continue
			var p := _beside_rim(i, (c.spec["size"] as Vector3).x)
			var e := p.distance_to(walk.at)
			if _stands.has(i) or _walked(i) or e > far or e < 12.0 or not jump and e < 85.0 and people and (people as D29People).in_view(p):
				continue
			if town.any(func(o: D24Car) -> bool: return o.position.distance_to(p) < 5.0) or cars.any(func(o: D24Car) -> bool: return o != c and o.position.distance_to(p) < 5.5):
				continue
			_stands.erase(c.get_meta("place"))
			_stands[i] = c
			c.set_meta("place", i)
			c.park(p, places_[i][1])
			break


# --- the traffic ------------------------------------------------------------------------------------------------------------------------------

func make_town(p: D24People) -> void:
	people = p
	var kinds: Array = Config.value("d29_drive", "traffic")
	for i in int(D29City.pair("traffic")):
		add_town(i, str(kinds[i % kinds.size()]))
		await get_tree().process_frame


## One more of the townspeople's vehicles.
func add_town(i: int, kind: String, far := 12.0) -> void:
	var colours: Array = Config.value("d24_car", "colours")
	var c := D29Car.new()
	add_child(c)
	c.number = i * 3 + 1
	c.make(kind, colours[(i * 3 + 1) % colours.size()])
	if c._view is D27Traffic:
		c._view.set_process(true)
	if c.open() and c.kind != "bus":
		var look := 40 + i
		if D29Rides.on() and kind in ["auto", "erick"]:      # Draft 32: he may have to fight (D29Rides)
			var men: Array = Config.value("d32_rides", "drivers")
			look = int(men[i % men.size()])
		var r := people.body(look)
		c.set_meta("look", look)
		D19Street.sleep(r, false)
		r.scale = Vector3.ONE
		r.reparent(c._view, false)
		r.sit("drive")
		r.position = (c.spec["seats"][0] as Vector3) - Vector3.UP * r.seated_hip_height()
		r.rotation = Vector3.ZERO
		c.rider = r
		D27Traffic.hold_bar(r, c._view, "auto" if c.kind == "erick" and not D29Bar.on() else c.kind)
		if c.kind == "cycle":
			r.position.z += 0.05
	town.append(c)
	_send(c, far)


# --- Draft 32: he is the passenger (D29Rides) ----------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not passenger or driving == null:
		super(delta)
		return
	_step_town(delta)
	_motor(delta)
	var c := driving
	if c == null:
		return
	walk.at = c.position
	walk._fall_from = -INF
	var b := (c.global_transform * c._view.transform).basis
	walk.rig.position = c.seat(1) - b.y * walk.rig.seated_hip_height()
	walk.rig.basis = b


func _seat_all(c: D24Car) -> void:
	super(c)
	if rides:
		rides.seat_guest(c)


## Draft 35: W or the arrow up on the keyboard: one tap each time it goes down.
func _unhandled_key_input(event: InputEvent) -> void:
	super(event)
	if pedal and walk.keyboard and event.is_action_pressed("move_forward") and not event.is_echo():
		pedal.tap()


## Only BRAKE (or the stick pulled back) comes through; ahead it goes by taps.
func _own_gas(c: D24Car, gas: float, delta: float) -> float:
	if pedal == null or c != pedal.car:
		return gas
	pedal.step(delta)
	return minf(gas, 0.0) if not _gas.held or _brake.held else 0.0


func leave() -> void:
	if passenger:
		rides.get_out()
	else:
		super()


func throw_out() -> void:
	thrown = true
	super()
	thrown = false


## Metres left of the middle where one drives.
static func lane_of(e: Dictionary, k := 0) -> float:
	var w: float = e["w"]
	if e["one"]:
		return w * (0.18 if k % 2 == 0 else -0.18) if w > 10.0 else 0.0
	if e["k"] == "under":
		return w / 2 - 5.0
	return (w / 2 - 2.0) / 2 if w > 8.0 and not e["deck"] else w / 4      # (Draft 29.8: at the rim stand vehicles)


## The roads round him, wide ones count more; worked out again when he has gone 25 m.
var _roads: PackedInt32Array = []
var _roads_sum: PackedFloat32Array = []
var _roads_at := Vector3.INF


func _roads_near(most: float) -> void:
	if _roads_at.distance_to(walk.at) < 25.0:
		return
	_roads_at = walk.at
	_roads.clear()
	_roads_sum.clear()
	var all := 0.0
	for i in D29Plan.edges_near(walk.at, most):
		var e: Dictionary = D29Plan.edges[i]
		all += float(e["len"]) * (0.25 if float(e["w"]) < 7.0 else 1.0 if float(e["w"]) < 12.0 else 1.8)
		_roads.append(i)
		_roads_sum.append(all)


func _send(c: D24Car, far: float) -> void:
	var me := c as D29Car
	var most := n_("traffic_far") * 0.92
	_roads_near(most)
	for tries in 24:
		if _roads.is_empty():
			return
		var i := _roads[clampi(_roads_sum.bsearch(_rng.randf() * _roads_sum[-1]), 0, _roads.size() - 1)]
		var e: Dictionary = D29Plan.edges[i]
		if float(e["len"]) < 14.0 or c.kind == "bus" and float(e["w"]) < 11.0 and not e["deck"]:
			continue
		var pts: PackedVector3Array = e["pts"]
		var k := _rng.randi_range(0, pts.size() - 2)
		var p := pts[k].lerp(pts[k + 1], _rng.randf())
		var d := p.distance_to(walk.at)
		if d < far or d > most or town.any(func(o: D24Car) -> bool: return o != c and o.position.distance_to(p) < 11.0):
			continue
		if far > 20.0 and d < 90.0 and people and (people as D29People).in_view(p):
			continue
		var dir_ := 1 if e["one"] or _rng.randf() < 0.5 else -1
		me.edge = i
		me.dir = dir_
		me.after = _choose(me)
		var line := _lane(me, 0.0)
		k = _rng.randi_range(0, line.size() - 2)
		me.lane = line.slice(k + 1)
		c.position = line[k].lerp(line[k + 1], 0.5)
		if c.position.distance_to(walk.at) < far or town.any(func(o: D24Car) -> bool: return o != c and o.position.distance_to(c.position) < 11.0):
			continue
		_let_go(me)
		me.blocked = 0.0
		var way := line[k + 1] - line[k]
		c.rotation = Vector3(0, atan2(-way.x, -way.z), 0)
		c.speed = 3.0
		c.visible = true
		return
	_let_go(me)      # (no room now: away with it, tried again soon)
	me.lane.clear()
	me.after = []
	c.position = Vector3(0, -900, 0)
	c.visible = false


## On which road does it go on? Not back, if there is another way; rather straight on, rather a wide one. [] = none.
func _choose(c: D29Car) -> Array:
	if rides:
		var o := rides.next_for(c)
		if not o.is_empty():
			return o
	var e: Dictionary = D29Plan.edges[c.edge]
	var node: int = e["b"] if c.dir > 0 else e["a"]
	var here := -D29Plan.leaves(c.edge, -c.dir)
	var best: Array = []
	var most := -INF
	for o: Array in D29Plan.out(node):
		var x: Dictionary = D29Plan.edges[o[0]]
		if x["one"] and o[1] < 0:
			continue
		var v := D29Plan.leaves(o[0], o[1]).dot(here) + _rng.randf() * 1.5 + minf(float(x["w"]), 18.0) * 0.06 - (4.0 if o[0] == c.edge else 0.0) - (3.0 if c.kind == "bus" and float(x["w"]) < 11.0 and not x["deck"] else 0.0) - (0.8 if D29Plan.out(x["b"] if o[1] > 0 else x["a"]).size() == 1 else 0.0)
		if v > most:
			most = v
			best = o
	return best


## Draft 29.8: the lane of its piece of road, from `s0` metres on, up to where it begins to turn into the next one (`after`); then the
## bend itself, so that it keeps to its side of the road and off the footpath.
func _lane(c: D29Car, s0: float) -> PackedVector3Array:
	var e: Dictionary = D29Plan.edges[c.edge]
	var line := D29Plan.beside(D29Plan.along(c.edge, c.dir), lane_of(e, c.number))
	var long := 0.0
	for i in range(1, line.size()):
		long += Vector2(line[i].x - line[i - 1].x, line[i].z - line[i - 1].z).length()
	s0 = minf(s0, long * 0.5)
	c.from = 0.0
	if c.after.is_empty():
		return D29Plan.piece(line, s0, long - 0.1)
	var n: Dictionary = D29Plan.edges[c.after[0]]
	var node: Vector3 = D29Plan.nodes[e["b"] if c.dir > 0 else e["a"]]
	var u := D29Plan.leaves(c.edge, -c.dir)
	var v := D29Plan.leaves(c.after[0], c.after[1])
	var next := D29Plan.beside(D29Plan.along(c.after[0], c.after[1]), lane_of(n, c.number))
	var m := D29Plan.meet(node, u, u.cross(Vector3.UP) * lane_of(e, c.number), v, -v.cross(Vector3.UP) * lane_of(n, c.number), long * 0.4, float(n["len"]) * 0.4)
	var bend := absf(u.signed_angle_to(-v, Vector3.UP))
	var r := lerpf(1.5, 4.5, clampf(bend / 1.5, 0.0, 1.0))
	var s1 := clampf(long - maxf(float(m[0]) + r, 0.3), s0 + 0.2, long)
	c.from = clampf(float(m[1]) + r, 0.3, float(n["len"]) * 0.45)
	var o := D29Plan.piece(line, s0, s1)
	var q := D29Plan.piece(next, c.from, c.from + 0.5)
	if o.is_empty() or q.is_empty():
		return _over_foot(o)
	if c.after[0] == c.edge:      # (the end of the road: round, on its width)
		o.append(node + u * 3.0 + u.cross(Vector3.UP) * lane_of(e, c.number))
		o.append(node + u * 1.0)
	else:
		var a := o[-1]
		var mid := Vector3(m[2].x, (a.y + q[0].y) / 2, m[2].z)
		for t: float in [0.2, 0.4, 0.6, 0.8]:
			o.append(a.lerp(mid, t).lerp(mid.lerp(q[0], t), t))
	o.append(q[0])
	return _over_foot(o)


## Draft 33: where a lane on the ground crosses the very foot of a ramp, it goes over it, not through it.
func _over_foot(o: PackedVector3Array) -> PackedVector3Array:
	for i in o.size():
		if o[i].y < 1.2:
			var h := D29Plan.deck_height(o[i])
			if h > o[i].y and h < 1.2:
				o[i].y = h
	return o


func _onward(c: D29Car) -> void:
	if c.after.is_empty():
		_send(c, 45.0)
		return
	var from := c.from
	c.edge = c.after[0]
	c.dir = c.after[1]
	c.after = _choose(c)
	c.lane = _lane(c, from)


# --- one after the other over the crossings (Draft 29.8) ------------------------------------------------------------------------------------

var _held := {}          # node -> the vehicle that is on it
var _rooms := {}         # node -> how far from its middle the others wait (0 = no crossing)


func _room(node: int) -> float:
	if not _rooms.has(node):
		var most := 0.0
		var o: Array = D29Plan.out(node)
		for e: Array in o:
			most = maxf(most, float(D29Plan.edges[e[0]]["w"]) / 2)
		_rooms[node] = minf(most, 9.0) + 2.0 if o.size() > 2 else 0.0
	return _rooms[node]


func _let_go(c: D29Car) -> void:
	for n: int in _held.keys():
		if _held[n] == c:
			_held.erase(n)


## May it go on to the crossing before it?
func _may_cross(c: D29Car) -> bool:
	var long: float = (c.spec["size"] as Vector3).z / 2
	for n: int in _held.keys():
		if _held[n] == c and c.position.distance_to(D29Plan.nodes[n]) > _room(n) + long + 0.5 and n != c.ahead():
			_held.erase(n)
	var n := c.ahead()
	var room := _room(n)
	if room == 0.0:
		return true
	var d := c.position.distance_to(D29Plan.nodes[n])
	if d > room + long + 2.0 + c.speed * 0.8:
		return true
	var o: Variant = _held.get(n)
	if o != null and is_instance_valid(o) and o != c and (o as D29Car).position.distance_to(D29Plan.nodes[n]) < room + 12.0:
		return d < room * 0.6      # (it is on it already)
	_held[n] = c
	return true


func _step_town(delta: float) -> void:
	_turn += 1
	_park_again()
	for i in town.size():
		var c := town[i] as D29Car
		if D42Crash.now and D42Crash.now.holds(c):
			continue
		if rides and rides.drives(c, delta):
			continue
		var d := c.position.distance_to(walk.at)
		if not c.visible and (_turn + i) % 20 != 0:
			continue
		if d > n_("traffic_far"):
			_send(c, 14.0 if d > n_("traffic_far") * 3.0 else 48.0)      # (much further: he was set somewhere else)
			continue
		if c.lane.is_empty():
			_onward(c)
		if (_turn + i) % 6 == 0:
			var free := _is_free(c) and _may_cross(c)
			c.set_meta("free", free)
			c.blocked = 0.0 if free else c.blocked + 6.0 * delta
			if c.blocked > n_("gives_up") and (d > 90.0 or not (people as D29People).in_view(c.position)):
				_send(c, 48.0)      # (two who wait for each other: one is gone when nobody looks)
				continue
		c.follow(delta, c.get_meta("free", true))


## Where it will be: the middle of its way, a point for every metre, from its nose on.
func _ahead_of(c: D29Car, see: float) -> PackedVector3Array:
	var o := PackedVector3Array()
	var p := c.position
	var gone := 0.0
	var next: float = (c.spec["size"] as Vector3).z / 2 - 0.2
	for q in c.lane:
		var l := p.distance_to(q)
		while next <= gone + l and next < see:
			o.append(p.lerp(q, (next - gone) / maxf(l, 0.01)))
			next += 1.0
		gone += l
		p = q
		if next >= see:
			return o
	var fwd := (c.lane[-1] - (c.lane[-2] if c.lane.size() > 1 else c.position)).normalized() if not c.lane.is_empty() else -c.basis.z
	while next < see:
		o.append(p + fwd * (next - gone))
		next += 1.0
	return o


func _is_free(car: D24Car) -> bool:
	var c := car as D29Car
	var half: float = (c.spec["size"] as Vector3).x / 2
	var see := (c.spec["size"] as Vector3).z / 2 + 1.8 + c.speed * 0.8
	var path := _ahead_of(c, see)
	var others: Array = town.duplicate()
	if driving:
		others.append(driving)
	elif _last_own and is_instance_valid(_last_own):
		others.append(_last_own)
	for o: D24Car in others:
		if o == c or o.position.distance_squared_to(c.position) > (see + 8.0) * (see + 8.0):
			continue
		if c.blocked > n_("passes") and o in town and o.get_index() > c.get_index():      # (the very last resort: before his eyes nobody vanishes)
			continue
		var size: Vector3 = o.spec["size"]
		for p in path:
			var to := p - o.position
			if absf(to.y) < 2.2 and absf(to.dot(o.basis.z)) < size.z / 2 + 0.35 and absf(to.dot(o.basis.x)) < size.x / 2 + half + 0.12:
				return false
	var who: Array = []
	if driving == null:
		who.append(walk.at)
	if people:
		who.append_array(people.near(c.position, see + 2.0))
		if (people as D29People).crowd:
			who.append_array((people as D29People).crowd.on_the_road(c.position, see + 2.0))
	if metors:
		who.append_array(metors.on_road(c.position, see + 7.0))
		if metors.brawl:
			path = _ahead_of(c, see + 5.0)
	for w: Vector3 in who:
		for p in path:
			var to := w - p
			if absf(to.y) < 1.6 and to.x * to.x + to.z * to.z < (half + 0.45) * (half + 0.45):
				return false
	return true


func _exit_tree() -> void:
	D29Car.home_signs()
