class_name D29Drive
extends D24Garage
## Draft 29: the vehicles of Gauhati. Getting in, driving, camera, buttons: D24Garage as on the island. New: they stand along the
## streets of the plan and at the places (D29Places.parked), and the townspeople drive along roads that are no grid: over ramps and
## flyovers, on the left, in the direction of one-way streets (`_send`, `_onward`). Numbers: [d29_drive].

const NO := -1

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
		c.park(e[0], e[1])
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
			AudioCues.stop("engine_rev"))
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
		if e["deck"] or float(e["w"]) < 4.9 or float(e["len"]) < 34.0:
			continue
		var pts: PackedVector3Array = e["pts"]
		for s: float in ([1.0] if e["one"] else [1.0, -1.0]):
			var gone := 0.0
			var next := 14.0 + _rng.randf() * 8.0
			for i in range(1, pts.size()):
				var l := pts[i].distance_to(pts[i - 1])
				while next < gone + l and next < float(e["len"]) - 14.0:
					var way := (pts[i] - pts[i - 1]).normalized()
					var p := pts[i - 1] + way * (next - gone) - way.cross(Vector3.UP) * s * (float(e["w"]) / 2 + 0.15)
					next += n_("parked_gap") + _rng.randf() * _rng.randf() * 26.0
					p.y = 0.04
					if D29Plan.deck_height(p, 1.6) >= 0.0 or city.on_path(p) < 0.4 or city.sides and city.sides.taken(p, 3.2):
						continue
					places_.append([p, atan2(-way.x * s, -way.z * s)])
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
	for i: int in near.slice(0, many):
		out.append([places_[i][0], places_[i][1], kinds[out.size() % kinds.size()], i])
	print("[D29Drive] %d places to park, %d vehicles that move on with him" % [places_.size(), out.size()])
	return out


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
			var p: Vector3 = places_[i][0]
			var e := p.distance_to(walk.at)
			if _stands.has(i) or e > far or e < 12.0 or not jump and e < 85.0 and people and (people as D29People).in_view(p):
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
	var colours: Array = Config.value("d24_car", "colours")
	for i in int(D29City.pair("traffic")):
		var c := D29Car.new()
		add_child(c)
		c.number = i * 3 + 1
		c.make(kinds[i % kinds.size()], colours[(i * 3 + 1) % colours.size()])
		if c._view is D27Traffic:
			c._view.set_process(true)
		if c.open() and c.kind != "bus":
			var r := p.body(40 + i)
			D19Street.sleep(r, false)
			r.scale = Vector3.ONE
			r.reparent(c._view, false)
			r.sit("drive")
			r.position = (c.spec["seats"][0] as Vector3) - Vector3.UP * r.seated_hip_height()
			r.rotation = Vector3.ZERO
			c.rider = r
			D27Traffic.hold_bar(r, c._view, "auto" if c.kind == "erick" else c.kind)
			if c.kind == "cycle":
				r.position.z += 0.05
		town.append(c)
		_send(c, 12.0)
		await get_tree().process_frame


## Metres left of the middle where one drives.
static func lane_of(e: Dictionary, k := 0) -> float:
	var w: float = e["w"]
	if e["one"]:
		return w * (0.2 if k % 2 == 0 else -0.2) if w > 7.0 else 0.0
	if e["k"] == "under":
		return w / 2 - 2.5
	return w / 4 if w > 6.0 else w / 5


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
	for i in D29Plan.edges.size():
		var e: Dictionary = D29Plan.edges[i]
		if not (e.get_or_add("box", D29Crowd._box(e["pts"])) as Rect2).grow(most).has_point(Vector2(walk.at.x, walk.at.z)):
			continue
		all += float(e["len"]) * (0.25 if float(e["w"]) < 5.6 else 1.0 if float(e["w"]) < 9.0 else 1.8)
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
		if float(e["len"]) < 14.0:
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
		var line := pts.duplicate()
		if dir_ < 0:
			line.reverse()
			k = pts.size() - 2 - k
		line = D29Plan.beside(line, lane_of(e, me.number))
		me.edge = i
		me.dir = dir_
		me.lane = line.slice(k + 1)
		c.position = line[k].lerp(line[k + 1], 0.5)
		var way := line[k + 1] - line[k]
		c.rotation = Vector3(0, atan2(-way.x, -way.z), 0)
		c.speed = 3.0
		c.visible = true
		return


## On which road does it go on? Not back, if there is another way; rather straight on, rather a wide one.
func _onward(c: D29Car) -> void:
	var e: Dictionary = D29Plan.edges[c.edge]
	var node: int = e["b"] if c.dir > 0 else e["a"]
	var here := -c.basis.z
	var best: Array = []
	var most := -INF
	for o: Array in D29Plan.out(node):
		var x: Dictionary = D29Plan.edges[o[0]]
		if x["one"] and o[1] < 0:
			continue
		var p: PackedVector3Array = x["pts"]
		var way := (p[1] - p[0]) if o[1] > 0 else (p[-2] - p[-1])
		var v := way.normalized().dot(here) + _rng.randf() * 1.5 + minf(float(x["w"]), 12.0) * 0.09 - (3.0 if o[0] == c.edge else 0.0) - (0.8 if D29Plan.out(x["b"] if o[1] > 0 else x["a"]).size() == 1 else 0.0)
		if v > most:
			most = v
			best = o
	if best.is_empty():
		_send(c, 45.0)
		return
	var n: Dictionary = D29Plan.edges[best[0]]
	var pts: PackedVector3Array = (n["pts"] as PackedVector3Array).duplicate()
	if best[1] < 0:
		pts.reverse()
	pts = D29Plan.beside(pts, lane_of(n, c.number))
	if pts.size() > 1 and pts[0].distance_to(pts[1]) > 6.0:      # round the corner, not through its middle
		pts[0] = pts[0].move_toward(pts[1], minf(3.4, float(n["w"]) * 0.4))
	c.edge = best[0]
	c.dir = best[1]
	c.lane = pts


func _step_town(delta: float) -> void:
	_turn += 1
	_park_again()
	for i in town.size():
		var c := town[i] as D29Car
		var d := c.position.distance_to(walk.at)
		if d > n_("traffic_far"):
			_send(c, 14.0 if d > n_("traffic_far") * 3.0 else 48.0)      # (much further: he was set somewhere else)
			continue
		if c.lane.is_empty():
			_onward(c)
		if (_turn + i) % 6 == 0:
			c.set_meta("free", _is_free(c))
		c.follow(delta, c.get_meta("free", true))


func _is_free(c: D24Car) -> bool:
	var fwd := -c.basis.z
	var side := fwd.cross(Vector3.UP)
	var long: float = (c.spec["size"] as Vector3).z / 2
	var half: float = (c.spec["size"] as Vector3).x / 2
	var see := long + 1.6 + c.speed * 0.7
	var wait := float(c.get_meta("waits", 0.0))
	var passing := false
	for o in town:
		if o == c:
			continue
		var to := o.position - c.position
		var on := to.dot(fwd)
		if absf(to.y) < 2.0 and on > 0.3 and on < see + (o.spec["size"] as Vector3).z / 2 and absf(to.dot(side)) < half + (o.spec["size"] as Vector3).x / 2 + 0.15:
			if fwd.dot(-o.basis.z) < -0.4 or wait > 3.5:     # (two who wait for each other: one goes on)
				c.set_meta("waits", wait + 0.1 if wait < 6.0 else 0.0)
				if wait > 3.5:
					passing = true
					continue
			c.set_meta("waits", wait + 0.1)
			return false
	var others: Array = [walk.at if driving == null else driving.position]
	if people:
		others.append_array(people.near(c.position, see + 2.0))
	if metors:
		others.append_array(metors.on_road(c.position, see + 7.0))
		if metors.brawl:
			see += 5.0
	for p: Vector3 in others:
		var to := p - c.position
		if absf(to.y) < 1.6 and to.dot(fwd) > 0.3 and to.dot(fwd) < see and absf(to.dot(side)) < half + (0.45 if driving == null else 1.0):
			return false
	if not passing:      # (while it passes, its turn goes on)
		c.set_meta("waits", 0.0)
	return true


func _exit_tree() -> void:
	D29Car.home_signs()
