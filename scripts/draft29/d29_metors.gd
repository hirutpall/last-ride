class_name D29Metors
extends Node3D
## Draft 29.5: the "metors": young men on motorbikes and scooters who race along the river between Uzan Bazar and Belle View Point,
## far too fast and without looking. They appear out of sight, weave through the traffic, now and then fall, run into cars, passers-by
## or Player 1, stop at the roadside to show off, and ride on.
## Whoever pushes one of them, or crashes with him, has a fight (D29Brawl): after the first blow he telephones, and five more come.
##   _spawn, _ride   appear and race on `ways` (a place is: metres along the way `s`, metres right of its middle `off`)
##   _crash, _lie, _get_up   he falls (D19Ragdoll), gets up, walks to his bike or, angry, to Player 1
##   offer, push, brawl_with   how a fight begins;   call_five, come_in   the friends arrive (D29Brawl asks for them)
## Draft 31: they race everywhere in the city (`_city_way`: a way along the roads near Player 1), do stunts (`_stunt`), and come back to fight
## when Player 1 shouts after them (`racing_by`, `mock`); those who stand about in groups: D29Gangs ([d31_gangs], [d31_stunts]).
## Numbers and texts: [d29_metors].

enum S { RIDE, STOP, WAIT, CRASH, LIE, UP, BACK, ANGRY, FIGHT, COME, PARKED, GANG }

class Metor extends RefCounted:
	var car: D29Car
	var rig: D4Rig
	var stand: Node3D          # carries his body while he is not on the bike
	var word: Label3D
	var said := -1.0
	var hum: AudioStreamPlayer3D
	var way := 0
	var s := 0.0
	var off := 0.0
	var off_to := 0.0
	var side_v := 0.0
	var v := 0.0
	var fast := 20.0
	var state := S.RIDE
	var t := 0.0
	var next := 0.0            # until he changes his line / thinks again
	var luck := {}             # what he has seen: id -> true = he does not take care of it
	var goal := INF            # STOP, COME: there he stops
	var stop_off := 0.0
	var angry := false
	var tilt := 0.0            # how far the bike lies on its side
	var spin := 0.0
	var bump := 0.0
	var gone := 0.0
	var near_block := false
	var behind := INF          # as fast as the one before him
	var careful := 0.0         # so long after a fall he looks where he goes
	var kind := ""             # Draft 32: "driver", "guest": no metor (D29Rides); `car` of a guest is null
	var along: Array = []      # bodies that ride with him
	var gang: Variant = null   # D29Gangs.Gang he stands with
	var home := Vector3.ZERO   # GANG: his place there, and what he does there
	var does := ""
	var mocked := false        # Player 1 has shouted after him: he stops and runs back
	var far := 0.0             # ANGRY: so far and so long he follows him (0 = gives_up)
	var patience := 22.0
	var stunt := ""            # "", "wheelie", "hands", "snake", "nose"
	var stunt_t := 0.0
	var pitch := 0.0
	var smoke: CPUParticles3D

var watch: D29Watch
var walk: D22Walk
var garage: D29Drive
var people: D29People
var city: D29City
var ways: Array = []           # [{pts, at (metres), len}, ...]: there and back
var them: Array[Metor] = []
var brawl: D29Brawl
var gangs: D29Gangs
var rides: D29Rides        # Draft 32: who fights over a ride (`foreign`; null = none)
var left_behind: Array = []    # after a fight: bodies and bikes that go when nobody sees it
var counts := {"rode": 0, "fell": 0, "hit_car": 0, "hit_people": 0, "hit_player": 0, "stopped": 0, "fights": 0, "called": 0, "came": 0}   # tests
var force := ""                # tests: "careless" (he sees nothing), "careful" (he sees all)
var quiet := false             # tests: no new ones
var _rng := RandomNumberGenerator.new()
var _wait := 4.0
var _bodies: Array[D4Rig] = []
var _number := 0
var _hit_wait := 0.0
var _hinted := false


static func n_(key: String) -> float:
	return float(Config.value("d29_metors", key))


static func pair(key: String) -> float:
	return float((Config.value("d29_metors", key) as Array)[0 if D19Detail.low() else 1])


static func on() -> bool:
	return Config.has_value("d29_metors", "enabled") and bool(Config.value("d29_metors", "enabled"))


func begin(w: D29Watch, g: D29Drive, p: D29People) -> void:
	name = "Metors"
	watch = w
	walk = w.walk
	garage = g
	people = p
	city = w.palace as D29City
	_rng.randomize()
	var via: Array = (Config.value("d29_metors", "route") as Array).map(func(p: Vector3) -> Vector3: return D29Plan.near(p)["at"])      # (right on the road)
	var line := PackedVector3Array()
	for i in range(1, via.size()):
		for q in D29Plan.way(via[i - 1], via[i]):
			if line.is_empty() or line[-1].distance_to(q) > 0.4:
				line.append(q)
	line = _straight(line)
	var back := line.duplicate()
	back.reverse()
	for l: PackedVector3Array in [line, back]:
		var at := PackedFloat32Array([0.0])
		for i in range(1, l.size()):
			at.append(at[-1] + l[i].distance_to(l[i - 1]))
		ways.append({"pts": l, "at": at, "len": at[-1]})
	D22Doings.give(walk.rig)      # (Player 1 chants, too)
	for i in int(pair("most")) + 1:      # (bodies cost time: some are made now)
		_bodies.append(_body())
		await get_tree().process_frame
	garage.metors = self
	if D29Gangs.on():
		for i in int(D29Gangs.pair("men") * D29Gangs.pair("most")):
			_bodies.append(_body())
			await get_tree().process_frame
		gangs = D29Gangs.new()
		add_child(gangs)
		gangs.begin(self)
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a := offer()
		return a if not a.is_empty() else (before.call() as Dictionary if before.is_valid() else {})
	print("[D29Metors] road of %.0f m from Uzan Bazar over Belle View Point (d29_metors.gd begin; [d29_metors])" % ways[0]["len"])


## Without the little spikes where two ways were joined (there and back again).
static func _straight(l: PackedVector3Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	for q in l:
		while o.size() > 1 and ((o[-1] - o[-2]) * Vector3(1, 0, 1)).normalized().dot(((q - o[-1]) * Vector3(1, 0, 1)).normalized()) < -0.5:
			o.remove_at(o.size() - 1)
		if o.is_empty() or o[-1].distance_to(q) > 0.3:
			o.append(q)
	return o


# --- anywhere in the city (Draft 31) -----------------------------------------------------------------------------------------------------------

## A way along the roads past the place nearest to `p`: `back` metres before it, `ahead` metres after it. -1: none. `other`: not on this one.
## `lawless`: against a one-way street, too. The numbers 0 and 1 are the road along the river; the others are used again.
func _city_way(p: Vector3, back: float, ahead: float, lawless := false, sign_ := 0, keep := -1) -> int:
	var least := float(Config.value("d31_stunts", "road"))
	var found: Array = []
	for i in D29Plan.edges_near(p, n_("reach")):
		var e: Dictionary = D29Plan.edges[i]
		if float(e["w"]) >= least:
			found.append(i)
	var best := {}
	var most := INF
	for i: int in found:
		var pts: PackedVector3Array = D29Plan.edges[i]["pts"]
		for k in range(1, pts.size()):
			var q := Geometry3D.get_closest_point_to_segment(p, pts[k - 1], pts[k])
			var l := ((q - p) * Vector3(1, 3, 1)).length()
			if l > n_("reach"):
				break
			l += (_rng.randf() * 25.0 if not lawless else 0.0)
			if l < most:
				most = l
				best = {"edge": i, "i": k, "at": q}
	if best.is_empty():
		return -1
	var one: bool = D29Plan.edges[best["edge"]]["one"]
	var s := sign_ if sign_ != 0 else (1 if _rng.randf() < 0.5 else -1)
	if one and not lawless:
		s = 1
	var a := _chain(best, s, ahead, 1, lawless)
	var b := _chain(best, -s, back, -1, lawless)
	var line := b[0] as PackedVector3Array
	line.reverse()
	line.append_array(a[0])
	line = _straight(line)
	if line.size() < 2:
		return -1
	var at_ := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		at_.append(at_[-1] + line[i].distance_to(line[i - 1]))
	var way := {"pts": line, "at": at_, "len": at_[-1], "wide": minf(a[1], b[1]) / 2.0 - 1.0}
	for w in range(2, ways.size()):
		if w != keep and not them.any(func(m: Metor) -> bool: return m.way == w):
			ways[w] = way
			return w
	ways.append(way)
	return ways.size() - 1


## From `n` (D29Plan.near) on along the roads for `long` metres, rather straight on, rather on wide ones: [points, the narrowest road].
## `t` = -1: he comes from there (one-way streets the other way round).
func _chain(n: Dictionary, s: int, long: float, t: int, lawless: bool) -> Array:
	var pts := D29Plan._part(n, s)
	var e: int = n["edge"]
	var dir_ := s
	var narrow: float = D29Plan.edges[e]["w"]
	var gone := 0.0
	for i in range(1, pts.size()):
		gone += pts[i].distance_to(pts[i - 1])
	for step in 40:
		if gone > long:
			break
		var x: Dictionary = D29Plan.edges[e]
		var here := -D29Plan.leaves(e, -dir_)
		var best: Array = []
		var most := -INF
		for o: Array in D29Plan.out(x["b"] if dir_ > 0 else x["a"]):
			var y: Dictionary = D29Plan.edges[o[0]]
			if o[0] == e or not lawless and y["one"] and int(o[1]) * t < 0 or float(y["w"]) < float(Config.value("d31_stunts", "road")):
				continue
			var turn := D29Plan.leaves(o[0], o[1]).dot(here)
			var v := turn * 1.5 + _rng.randf() + minf(float(y["w"]), 18.0) * 0.05
			if turn > -0.4 and v > most:
				most = v
				best = o
		if best.is_empty():
			break
		e = best[0]
		dir_ = best[1]
		narrow = minf(narrow, D29Plan.edges[e]["w"])
		pts.append_array(D29Plan.along(e, dir_).slice(1))
		gone += float(D29Plan.edges[e]["len"])
	return [pts, narrow]


## How far from the middle of the road he may ride there.
func _wide(w: int) -> float:
	return minf(n_("wide"), float(ways[w].get("wide", 99.0)))


## Who races near Player 1 now: not yet `before` metres away, not more than `after` metres past him.
func racing_by(before: float, after: float) -> Array:
	var out: Array = []
	var p := him()
	for m in them:
		if m.state != S.RIDE or m.mocked or m.v < 7.0 or absf(m.car.position.y - p.y) > 5.0:
			continue
		var to := p - m.car.position
		if to.length() < (before if to.dot(-m.car.basis.z) > 0.0 else after):
			out.append(m)
	return out


## Player 1 has shouted after them: they brake, get off and run back to him. The fight begins when the first one is there.
func mock(who: Array) -> void:
	for m: Metor in who:
		if m not in them or m.state != S.RIDE or brawl:
			continue
		m.mocked = true
		m.careful = 9.0
		m.goal = m.s + m.v * m.v / (2.0 * n_("brake")) + 3.0
		m.stop_off = clampf(m.off, -_wide(m.way), _wide(m.way))
		_sound(m, "brake_screech", _rng.randf_range(1.0, 1.2))


## He has stopped: off the bike, and back to Player 1.
func _run_back(m: Metor) -> void:
	_off(m)
	var side := 1.0 if m.car.basis.x.dot(him() - m.car.position) > 0.0 else -1.0
	var p := m.car.position + m.car.basis.x * side * 0.8
	p.y = _ground(p)
	m.stand.position = p
	m.rig.transform = Transform3D()
	m.rig.play("run")
	m.angry = true
	m.mocked = false
	m.far = float(Config.value("d31_gangs", "mock_far"))
	m.patience = 30.0
	_say(m, "mocked", "d31_gangs")
	AudioCues.play("driver_yell", _rng.randf_range(1.0, 1.2))
	_go(m, S.ANGRY)


# --- stunts (Draft 31) ------------------------------------------------------------------------------------------------------------------------

static func st(key: String) -> float:
	return float(Config.value("d31_stunts", key))


func _stunt(m: Metor, delta: float, bend: float) -> void:
	if not bool(Config.value("d31_stunts", "enabled")):
		return
	var far := m.car.position.distance_to(him())
	if m.stunt == "":
		if m.goal < INF or m.near_block or m.careful > 0.0 or brawl or bend > 0.02 or m.v < 10.0 or far > st("near") or _rng.randf() > st("often") * delta:
			_pitch(m, 0.0, delta)
			return
		var list: Array = Config.value("d31_stunts", "kinds")
		_begin_stunt(m, str(list[_rng.randi() % list.size()]))
	m.stunt_t -= delta
	if m.stunt_t <= 0.0 or m.near_block or bend > 0.035 or m.goal < INF or brawl:
		_end_stunt(m)
		return
	match m.stunt:
		"wheelie":
			_pitch(m, deg_to_rad(st("wheelie")) * (1.0 + 0.1 * sin(m.stunt_t * 5.0)), delta)
		"snake":
			m.off_to = _wide(m.way) * 0.8 * (1.0 if fmod(m.stunt_t, st("snake")) < st("snake") / 2.0 else -1.0)
			_pitch(m, 0.0, delta)
		_:
			_pitch(m, 0.0, delta)


func _begin_stunt(m: Metor, what: String) -> void:
	m.stunt = what
	m.stunt_t = _rng.randf_range(st("least"), st("most"))
	counts.stunts = int(counts.get("stunts", 0)) + 1
	if what == "hands":
		D27Traffic.let_bar(m.rig)
		m.rig.sit("spread")
	elif what == "wheelie":
		_sound(m, "engine_rev", 1.5)
	if _rng.randf() < 0.35:
		_say(m, "words", "d31_stunts")


func _end_stunt(m: Metor) -> void:
	if m.stunt == "hands":
		D27Traffic.hold_bar(m.rig, m.car._view, m.car.kind)
	m.stunt = ""


## The bike round its back wheel (front up, + ) or round its front wheel (back up, - ).
func _pitch(m: Metor, to: float, delta: float) -> void:
	if m.pitch == 0.0 and to == 0.0:
		return
	m.pitch = move_toward(lerpf(m.pitch, to, 1.0 - exp(-4.5 * delta)), to, 0.02 * delta)
	var hub := Vector3(0, 0, st("wheel") * (1.0 if m.pitch > 0.0 else -1.0))
	m.car._view.rotation.x = m.pitch
	m.car._view.position = hub - Basis(Vector3.RIGHT, m.pitch) * hub


func _flat_bike(m: Metor) -> void:
	m.stunt = ""
	m.pitch = 0.0
	if m.car == null or m.kind != "":
		return
	m.car._view.rotation.x = 0.0
	m.car._view.position = Vector3.ZERO
	if m.smoke:
		m.smoke.emitting = false


## He stands and lets the back wheel spin: smoke, and the bike's tail swings.
func _burn(m: Metor) -> void:
	if not bool(Config.value("d31_stunts", "enabled")):
		return
	var k := fmod(m.t, st("burn_every"))
	var yes := k > 1.2 and k < 1.2 + st("burn") and brawl == null
	if yes and m.smoke == null:
		m.smoke = CPUParticles3D.new()
		m.smoke.amount = 14
		m.smoke.lifetime = 1.3
		m.smoke.local_coords = false
		m.smoke.direction = Vector3(0, 0.5, 1)
		m.smoke.spread = 28.0
		m.smoke.gravity = Vector3(0, 0.6, 0)
		m.smoke.initial_velocity_min = 0.7
		m.smoke.initial_velocity_max = 1.6
		m.smoke.scale_amount_min = 3.0
		m.smoke.scale_amount_max = 7.0
		var q := QuadMesh.new()
		q.size = Vector2(0.12, 0.12)
		q.material = D22Doings._puff()
		m.smoke.mesh = q
		m.smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.car.add_child(m.smoke)
		m.smoke.position = Vector3(0, 0.1, st("wheel") + 0.1)
	if m.smoke and m.smoke.emitting != yes:
		m.smoke.emitting = yes
		if yes:
			_sound(m, "sc_skid", 1.2)
			counts.stunts = int(counts.get("stunts", 0)) + 1
	m.car._view.rotation.y = lerp_angle(m.car._view.rotation.y, sin(m.t * 5.0) * 0.14 if yes else 0.0, 0.12)


# --- places on the way ----------------------------------------------------------------------------------------------------------------------

func at(w: int, s: float) -> Vector3:
	var pts: PackedVector3Array = ways[w]["pts"]
	var a: PackedFloat32Array = ways[w]["at"]
	s = clampf(s, 0.0, float(ways[w]["len"]) - 0.01)
	var i := clampi(a.bsearch(s, false), 1, pts.size() - 1)
	return pts[i - 1].lerp(pts[i], (s - a[i - 1]) / maxf(a[i] - a[i - 1], 0.001))


## The way there, over some metres (so that corners are round).
func dir(w: int, s: float) -> Vector3:
	var d := at(w, s + 3.0) - at(w, s - 2.0)
	return d.normalized() if d.length() > 0.1 else Vector3.FORWARD


func place(w: int, s: float, off: float) -> Vector3:
	var m := (at(w, s - 1.2) + at(w, s) + at(w, s + 1.2)) / 3.0
	return m + (dir(w, s) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP) * off


## Metres along the way where it is nearest to `p`.
func nearest(w: int, p: Vector3) -> float:
	var pts: PackedVector3Array = ways[w]["pts"]
	var a: PackedFloat32Array = ways[w]["at"]
	var best := 0.0
	var least := INF
	for i in range(1, pts.size()):
		var q := Geometry3D.get_closest_point_to_segment(p, pts[i - 1], pts[i])
		var d := q.distance_squared_to(p)
		if d < least:
			least = d
			best = a[i - 1] + q.distance_to(pts[i - 1])
	return best


## (his own bike and body must not count)
func _seen(p: Vector3) -> bool:
	p = global_transform * p      # (while they fight on the hill the city is moved)
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(p) > n_("unseen"):
		return false
	return cam.is_position_in_frustum(p + Vector3.UP) and walk._ray(cam.global_position, p + Vector3.UP * 1.4).is_empty()


## Where Player 1 is (in the vehicle, too).
func him() -> Vector3:
	return garage.driving.position if garage.driving else walk.at


# --- who they are ------------------------------------------------------------------------------------------------------------------------------

func _body() -> D4Rig:
	var r := D5Rig.new()
	r.setup(HumanoidRig.Look.PLAYER, Color.WHITE, false)
	var looks: Array = Config.value("d29_metors", "looks")
	D27Cast.person(r, looks[_number % looks.size()])
	_number += 1
	add_child(r)
	D19Moves.give(r)
	D22Doings.give(r)
	D19Street.sleep(r, true)
	return r


## Draft 32: somebody else who is angry and may fight (D29Rides): `rig` stands at `p`.
func foreign(rig: D4Rig, p: Vector3, yaw: float, car: D29Car, kind: String) -> Metor:
	var m := Metor.new()
	m.kind = kind
	m.car = car
	m.stand = Node3D.new()
	add_child(m.stand)
	m.stand.position = p
	m.stand.rotation.y = yaw
	m.rig = rig
	D19Street.sleep(rig, false)
	rig.reparent(m.stand, false)
	rig.transform = Transform3D()
	rig.play("idle")
	m.word = people.word()
	m.word.reparent(self, false)
	m.word.pixel_size = 0.0034
	them.append(m)
	return m


## He is gone; his vehicle stays.
func drop(m: Metor) -> void:
	them.erase(m)
	m.word.queue_free()
	m.stand.queue_free()


func _make(way_: int, s: float, kind := "", body: D4Rig = null) -> Metor:
	var m := Metor.new()
	var kinds: Array = Config.value("d29_metors", "kinds")
	var colours: Array = Config.value("d24_car", "colours")
	m.car = D29Car.new()
	add_child(m.car)
	m.car.number = _number + _rng.randi() % 5
	m.car.make(str(kinds[_rng.randi() % kinds.size()]) if kind == "" else kind, colours[_rng.randi() % colours.size()])
	if m.car._view is D27Traffic:
		m.car._view.set_process(true)
	m.stand = Node3D.new()
	add_child(m.stand)
	m.rig = body if body else _bodies.pop_back() if not _bodies.is_empty() else _body()
	m.word = people.word()
	m.word.reparent(self, false)
	m.word.pixel_size = 0.0034
	D19Street.sleep(m.rig, false)
	_mount(m)
	m.hum = AudioStreamPlayer3D.new()
	m.hum.stream = AudioCues.stream_of("sc_eng_mid" if m.car.kind == "motorbike" else "sc_eng_high")
	m.hum.bus = "SFX"
	m.hum.unit_size = n_("sound_size")
	m.hum.max_distance = 140.0
	m.hum.attenuation_filter_db = -10.0
	m.car.add_child(m.hum)
	m.hum.finished.connect(m.hum.play)
	m.hum.play(_rng.randf() * 0.8)
	m.way = way_
	m.s = s
	m.off = -_rng.randf_range(0.4, 1.8)
	m.off_to = m.off
	m.fast = _rng.randf_range(n_("fast_min"), n_("fast_max"))
	m.v = m.fast * 0.8
	them.append(m)
	return m


## On the bike.
func _mount(m: Metor) -> void:
	m.rig.reparent(m.car._view, false)
	m.rig.scale = Vector3.ONE
	m.rig.sit("drive")
	m.rig.position = (m.car.spec["seats"][0] as Vector3) - Vector3.UP * m.rig.seated_hip_height()
	m.rig.rotation = Vector3.ZERO
	D27Traffic.hold_bar(m.rig, m.car._view, m.car.kind)


## Off it, as he sits: from now on `stand` carries him.
func _off(m: Metor) -> void:
	D27Traffic.let_bar(m.rig)
	var g := m.rig.global_transform.orthonormalized()
	m.stand.global_transform = Transform3D(Basis(Vector3.UP, m.car.global_rotation.y), g.origin)
	m.rig.reparent(m.stand, false)
	m.rig.transform = Transform3D()


func _remove(m: Metor) -> void:
	them.erase(m)
	_flat_bike(m)
	m.word.queue_free()
	if is_instance_valid(m.rig) and m.rig != null:
		if m.rig.ragdoll:
			m.rig.ragdoll.stop()
		D27Traffic.let_bar(m.rig)
		D22Doings.hold(m.rig, "")
		m.rig.remove_from_group(D28People.GROUP)
		m.rig.reparent(self, false)
		D19Street.sleep(m.rig, true)
		_bodies.append(m.rig)
	m.stand.queue_free()
	if is_instance_valid(m.car):
		m.car.queue_free()


func _say(m: Metor, key: String, section := "d29_metors") -> void:
	var words: Array = Config.value(section, key)
	m.word.text = str(words[_rng.randi() % words.size()])
	m.said = 0.0


# --- they come and go -----------------------------------------------------------------------------------------------------------------------------

func _spawn() -> void:
	var p := him()
	var river := at(0, nearest(0, p)).distance_to(p) < n_("reach")
	var city_ := bool(Config.value("d31_stunts", "whole_city"))
	if not river and not city_:
		return
	for tries in 10 if river else 4:
		var w := _rng.randi() % 2
		if city_ and (not river or _rng.randf() < 0.4):
			w = _city_way(p, n_("from_max") + 20.0, 280.0)
			if w < 0:
				return
		var here := nearest(w, p)
		var s := here - _rng.randf_range(n_("from_min"), n_("from_max"))
		if s < 2.0:
			continue
		var q := place(w, s, -1.0)
		if _seen(q) or garage.town.any(func(c: D24Car) -> bool: return c.position.distance_to(q) < 9.0) or q.distance_to(p) < 30.0:
			continue
		var m := _make(w, s)
		_put(m, 0.0)
		counts.rode += 1
		if _rng.randf() < n_("stops") and here + 60.0 < float(ways[w]["len"]):      # he will stop near him to show off
			var g := here + _rng.randf_range(-14.0, 22.0)
			if _free_side(w, g):
				m.goal = g
				m.stop_off = -n_("stop_off")
		if _rng.randf() < n_("two"):            # two race each other
			var o := _make(w, maxf(s - _rng.randf_range(5.0, 9.0), 1.0))
			o.off = minf(0.9, _wide(w))
			o.off_to = o.off
			o.fast = m.fast + 0.8
			_put(o, 0.0)
			counts.rode += 1
		if not _hinted and not bool(D29Save.value("metors", false)):
			_hinted = true
			D29Save.put({"metors": true})
			watch.sniper.say(str(Config.value("d29_metors", "hint")))
		return


func _free_side(w: int, s: float) -> bool:
	var q := place(w, s, -n_("stop_off"))
	return not garage.cars.any(func(c: D24Car) -> bool: return c.position.distance_to(q) < 3.2) and _may_fight(q) and walk._fits(q + Vector3.UP * 0.1)


## No fights at the temples, the mosque and the church (the brief of Draft 29).
func _may_fight(p: Vector3) -> bool:
	if D33Campus.at(p):      # (Draft 33: nor on the grounds of a school or a college)
		return false
	for n: String in Config.value("d29_metors", "not_at"):
		if city.places.spots.has(n) and (city.places.spots[n] as Vector3).distance_to(p) < n_("not_near"):
			return false
	return true


func _physics_process(delta: float) -> void:
	delta *= D35Sprint.world      # Draft 35
	if walk == null or walk.ui == null or ways.is_empty():
		return
	_hit_wait = maxf(_hit_wait - delta, 0.0)
	if brawl == null and not quiet:
		_wait -= delta
		if _wait <= 0.0:
			_wait = _rng.randf_range(n_("wait_min"), n_("wait_max"))
			if them.filter(func(o: Metor) -> bool: return o.gang == null).size() < int(pair("most")):
				_spawn()
	for m: Metor in them.duplicate():
		m.t += delta
		if m.said >= 0.0:
			m.said += delta
			var up := m.stand.position if m.rig.get_parent() == m.stand else m.car.position + Vector3.UP * 0.35
			D19Street.show_word(m.word, up, m.said, 1.8)
			if m.said > 1.8:
				m.said = -1.0
		match m.state:
			S.RIDE:
				_ride(m, delta)
			S.STOP:
				_stopped(m, delta)
			S.WAIT, S.PARKED:
				pass
			S.COME:
				_coming(m, delta)
			S.CRASH:
				_slide(m, delta)
			S.LIE:
				_lie(m)
			S.UP:
				if m.t > m.rig.length_of("get_up") / 1.25:
					_go(m, S.ANGRY if m.angry else S.BACK)
					_say(m, "words_angry" if m.angry else "words_fell")
			S.BACK:
				_back(m, delta)
			S.ANGRY:
				_angry(m, delta)
		if m.state != S.FIGHT and m.hum:
			m.hum.pitch_scale = clampf(0.55 + m.v / 20.0, 0.5, 1.7)
			var loud := clampf(0.25 + m.v / 16.0, 0.12, 1.0) * smoothstep(0.3, 2.5, m.v) if m.state in [S.RIDE, S.STOP, S.WAIT, S.COME] else 0.0      # (Draft 33: silent when it stands)
			m.hum.volume_db = linear_to_db(maxf(loud, 0.001)) + n_("sound_db")
			m.hum.stream_paused = loud <= 0.0
	_tidy()


func _go(m: Metor, s: S) -> void:
	m.state = s
	m.t = 0.0


## Bodies and bikes of a fight that is over: away, once he is far off and does not look.
func _tidy() -> void:
	if left_behind.is_empty() or brawl or Engine.get_physics_frames() % 40 != 0:
		return
	for e: Array in left_behind.duplicate():
		var n: Node3D = e[0]
		if not is_instance_valid(n):
			left_behind.erase(e)
			continue
		if n is D24Car and (n == garage.driving or n == garage._last_own):
			continue
		var d := n.global_position.distance_to(him())
		if d > n_("tidy") and not _seen(n.global_position) or d > n_("tidy") * 4.0:
			left_behind.erase(e)
			if n is D24Car:
				garage.cars.erase(n)
			n.queue_free()


# --- riding ----------------------------------------------------------------------------------------------------------------------------------------

func _put(m: Metor, delta: float) -> void:
	var d := dir(m.way, m.s)
	var flat := (d * Vector3(1, 0, 1)).normalized()
	m.car.position = place(m.way, m.s, m.off)
	var turn := atan2(m.side_v, maxf(m.v, 4.0)) if m.v > 0.3 else 0.0
	m.car.rotation = Vector3(atan2(d.y, Vector2(d.x, d.z).length()), atan2(-flat.x, -flat.z) - turn, 0)
	m.car.speed = m.v
	if delta > 0.0:
		var a := dir(m.way, m.s + m.v * 0.25)
		var bend := flat.signed_angle_to((a * Vector3(1, 0, 1)).normalized(), Vector3.UP) / maxf(m.v * 0.25, 0.5)
		var lean := clampf(atan(bend * m.v * m.v / 9.8), -0.75, 0.75) + clampf((m.side_v - m.gone) / delta / 9.8, -0.5, 0.5) * -1.0
		m.gone = m.side_v
		m.car._view.rotation.z = lerpf(m.car._view.rotation.z, lean, 1.0 - exp(-7.0 * delta))


## What is near him: [place, half its width along the road, id, kind].
func _things(m: Metor, far: float) -> Array:
	var out: Array = []
	var p := m.car.position
	for c in garage.town:
		if c.position.distance_squared_to(p) < far * far:
			out.append([c.position, c, "car"])
	for c in garage.cars:
		if c.position.distance_squared_to(p) < far * far:
			out.append([c.position, c, "player" if c == garage.driving else "car"])
	for o in them:
		if o != m and o.car and o.car.position.distance_squared_to(p) < far * far:
			out.append([o.car.position, o.car, "metor"])
	for q in people.people:
		if q.does != "off" and q.does != "knocked" and (q.at as Vector3).distance_squared_to(p) < far * far:
			out.append([q.at, q, "man"])
	if garage.driving == null and walk.at.distance_squared_to(p) < far * far and not watch.sniper._down:
		out.append([walk.at, walk, "player"])
	return out


## Half the width of `e` across and along `d`.
static func _half(e: Array, d: Vector3) -> Vector2:
	if not e[1] is D24Car:
		return Vector2(0.28, 0.28)
	var c := e[1] as D24Car
	var s: Vector3 = c.spec["size"]
	var k := absf(d.dot(c.basis.z))
	var x := sqrt(maxf(1.0 - k * k, 0.0))
	return Vector2(s.x * k + s.z * x, s.z * k + s.x * x) / 2


func _careless(m: Metor, e: Array) -> bool:
	if force != "":
		return force == "careless"
	if m.careful > 0.0:
		return false
	var id: int = (e[1] as Object).get_instance_id() if e[1] is Object else ((e[1] as Dictionary).rig as Object).get_instance_id()
	if not m.luck.has(id):
		m.luck[id] = _rng.randf() < n_({"player": "careless_player", "man": "careless_people", "car": "careless_car", "metor": "careless_car"}[e[2]])
	return m.luck[id]


func _ride(m: Metor, delta: float) -> void:
	var d := (dir(m.way, m.s) * Vector3(1, 0, 1)).normalized()
	var right := d.cross(Vector3.UP)
	var wide := _wide(m.way)
	m.next -= delta
	m.careful = maxf(m.careful - delta, 0.0)
	if m.next <= 0.0:
		m.next = 0.1
		var things := _things(m, 8.0 + m.v * 1.3)
		var near: Array = []
		var best := m.off_to
		var least := INF
		m.near_block = false
		m.behind = INF
		for e: Array in things:
			var to := (e[0] as Vector3) - m.car.position
			var on := to.dot(d)
			var h := _half(e, d)
			if on < -0.5 or absf(to.y) > 2.5 or _careless(m, e):
				continue
			# How long until he is there? Who drives away from him or comes towards him counts as it is.
			var goes := -(e[1] as D24Car).basis.z.dot(d) * (e[1] as D24Car).speed if e[1] is D24Car else 0.0
			var gap := on - h.y - 1.0
			var shut := m.v - goes
			if shut < 0.3 and gap > 0.5:
				continue
			near.append([gap, m.off + to.dot(right), h.x + 0.7, maxf(gap, 0.0) / maxf(shut, 0.3), maxf(goes, 0.0)])
		if _rng.randf() < 0.1 * n_("weave"):       # for no reason to the other side of the road
			m.off_to = _rng.randf_range(-wide, wide)
			if _rng.randf() < 0.3:
				_honk(m)
		for k in 11:
			var o := lerpf(-wide, wide, k / 10.0)
			var worth := absf(o - m.off_to) * 0.35 + absf(o - m.off) * 0.2
			for q: Array in near:
				if absf(o - float(q[1])) < float(q[2]):
					worth += 9.0 / (float(q[3]) + 0.25)
			if worth < least:
				least = worth
				best = o
		if m.goal < INF and m.goal - m.s < 30.0:
			best = m.stop_off
		if best != m.off_to and least > 0.5 and _rng.randf() < 0.12:
			_honk(m)
		m.off_to = best
		for q: Array in near:
			# (he can no longer get past it, or the gap he wants is not free: he brakes, late and hard)
			var go := maxf(m.v - float(q[4]), 0.0)
			var blocked := absf(best - float(q[1])) < float(q[2])
			if (absf(m.off - float(q[1])) < float(q[2]) or blocked) and float(q[0]) < go * go / (2.0 * n_("brake")) * (1.15 if blocked else 0.75) + 1.2:
				m.near_block = true
				m.behind = minf(m.behind, float(q[4]))
	# As fast as the bend allows, and a little faster.
	var bend := absf(d.signed_angle_to((dir(m.way, m.s + 9.0) * Vector3(1, 0, 1)).normalized(), Vector3.UP)) / 9.0
	var most := minf(m.fast, sqrt(n_("grip") / maxf(bend, 0.001)))
	if m.near_block:
		most = minf(most, m.behind)
	if m.goal < INF:
		most = minf(most, sqrt(2.0 * n_("brake") * maxf(m.goal - m.s, 0.0)) + 0.4)
	m.v = move_toward(m.v, most, (n_("pull") if most > m.v else n_("brake") * 1.5) * delta)
	var want := clampf((m.off_to - m.off) * 3.2, -n_("swerve"), n_("swerve")) * clampf(m.v / 6.0, 0.2, 1.0)
	m.side_v = move_toward(m.side_v, want, 22.0 * delta)
	m.off = clampf(m.off + m.side_v * delta, -wide - 0.6, wide + 0.6)
	m.s += m.v * delta
	_put(m, delta)
	_stunt(m, delta, bend)
	if m.goal < INF and m.v > 3.0 and m.goal - m.s < 9.0 and not m.mocked and bool(Config.value("d31_stunts", "enabled")):
		_pitch(m, -deg_to_rad(st("nose")), delta * 2.0)      # (he brakes so hard that the back wheel comes up)
	if m.goal < INF and m.s > m.goal - 0.5:
		_end_stunt(m)
		_flat_bike(m)
		m.v = 0.0
		m.side_v = 0.0
		_put(m, 0.0)
		m.car._view.rotation.z = 0.0
		if m.mocked and brawl == null:
			_run_back(m)
			return
		m.mocked = false
		m.next = _rng.randf_range(n_("stop_min"), n_("stop_max"))
		_go(m, S.WAIT if brawl else S.STOP)
		if brawl == null:
			counts.stopped += 1
			_say(m, "words_stop")
		return
	if brawl == null:
		if _rng.randf() < n_("falls") * delta * m.v / 20.0 * (2.5 if bend > 0.03 else 1.0) * (st("falls") if m.stunt != "" else 1.0) and force != "careful" and m.careful <= 0.0:
			_crash(m, d * m.v, false)
			return
		_touching(m, d, right)
		if m.state != S.RIDE:
			return
		if m.v > 9.0:
			_make_way(m, d)
	var away := m.car.position.distance_to(him())
	if m.s > float(ways[m.way]["len"]) - 3.0 or away > n_("gone") and not _seen(m.car.position):
		_remove(m)


func _honk(m: Metor) -> void:
	var h := AudioStreamPlayer3D.new()
	h.stream = AudioCues.stream_of("honk_auto")
	h.bus = "SFX"
	h.unit_size = n_("sound_size")
	h.pitch_scale = _rng.randf_range(1.15, 1.45)
	m.car.add_child(h)
	h.finished.connect(h.queue_free)
	h.play()


## Passers-by leap aside if they still can (not all of them see him).
func _make_way(m: Metor, d: Vector3) -> void:
	if Engine.get_physics_frames() % 8 == 0 and _rng.randf() < n_("leap"):
		people.make_way(m.car.position, d, m.v, Vector3(0.7, 1.2, 1.9))


## Does he run into somebody or something now?
func _touching(m: Metor, d: Vector3, right: Vector3) -> void:
	for e: Array in _things(m, 7.0):
		var to := (e[0] as Vector3) - m.car.position
		if absf(to.y) > 1.6:
			continue
		var h := _half(e, d)
		if absf(to.dot(d)) > h.y + 0.85 or absf(to.dot(right)) > h.x + (0.16 if e[1] is D24Car else 0.32):
			continue
		var v := d * m.v
		match e[2]:
			"man":
				counts.hit_people += 1
				people.knock(e[1], v * 0.45 + Vector3.UP * 1.5)
				_crash(m, v, false)
			"player":
				if garage.driving:
					var c := garage.driving
					v = v * 0.5 - c.basis.z * c.speed * 0.8
					counts.hit_player += 1
					if D42Crash.now:      # Draft 42: by weight
						var share := D42Crash.mass(m.car) / (D42Crash.mass(c) + D42Crash.mass(m.car))
						var into := (d * m.v + c.basis.z * c.speed).length()
						c.velocity = c.velocity.lerp(d * m.v, share * 0.7)
						_crash(m, v, true, true)
						garage._crash(m.car.position + Vector3.UP * 0.6, maxf(into * share * 1.2, 2.3), c)
						return
					garage._crash(m.car.position + Vector3.UP * 0.6, 7.0, c)
					c.velocity *= 0.6
					_crash(m, v, true)
				elif walk.busy or _hit_wait > 0.0 or walk.flying:
					return
				else:
					counts.hit_player += 1
					_hit_wait = 6.0
					_crash(m, v, true)
					_throw_him(v * n_("throw") + Vector3.UP * 2.2)
			_:
				if m.v < 7.0 or m.careful > 0.0:      # (slow, or he looks: he stops behind it and squeezes past)
					if to.dot(d) > 0.0:
						m.v = minf(m.v, 1.2)
					continue
				counts.hit_car += 1
				var c := e[1] as D24Car
				c.set_meta("free", false)
				_crash(m, v * 0.5, false, m.v > 11.0)
				if D42Crash.now and e[2] == "car":      # Draft 42: what he hits gives way a little
					var give := D42Crash.mass(m.car) / (D42Crash.mass(c) + D42Crash.mass(m.car)) * 1.2
					D42Crash.now.shove(c, -c.basis.z * c.speed + v * give, m.car.position, v.length() * 0.5)
				if e[2] == "metor":
					for o in them:
						if o.car == c and o.state == S.RIDE:
							_crash(o, -c.basis.z * o.v, false)
		return


# --- he falls ------------------------------------------------------------------------------------------------------------------------------------------

## `hard` (Draft 42): a vehicle has hit him: he and his bike fly far.
func _crash(m: Metor, v: Vector3, angry: bool, hard := false) -> void:
	counts.fell += 1
	if force == "tell":
		print("T28 fell: %.1f m/s, block %s behind %.1f careful %.1f, %s" % [m.v, m.near_block, m.behind, m.careful, _things(m, 6.0).map(func(e: Array) -> String: return "%s %s" % [e[2], ((e[0] as Vector3) - m.car.position).snapped(Vector3.ONE * 0.1)])])
	m.angry = angry
	m.goal = INF
	m.spin = _rng.randf_range(-2.4, 2.4)
	m.car.set_meta("side", 1.0 if _rng.randf() < 0.5 else -1.0)
	m.mocked = false
	_off(m)
	_flat_bike(m)
	m.stand.position = Vector3(m.stand.position.x, m.car.position.y, m.stand.position.z)
	m.rig.position.y = 0.0
	var fly := v.limit_length(n_("fly")) + Vector3.UP * n_("fly_up")
	hard = hard and D42Crash.now != null
	if hard:
		fly = v.limit_length(D42Crash.n("fly")) + Vector3.UP * (n_("fly_up") + v.length() * D42Crash.n("fly_up"))
	if D19Ragdoll.fall(m.rig, m.stand, fly, 0.0, m.car.position.y, 1.2):
		m.rig.ragdoll.gets_up = true
	else:
		m.rig.play("knockdown", 1.3)
	m.v = minf(v.length(), m.v)
	_sound(m, "car_crash_2", 1.25)
	if m.v > 7.0:
		_sound(m, "sc_skid", 1.1)
	if watch.pistol:
		watch.pistol.puff(m.car.position + Vector3.UP * 0.2, Vector3.UP, Color(1.0, 0.75, 0.35), 12, 0.4, 4.0, true)
	people.scare(m.car.position, 5.0, true)
	_go(m, S.CRASH)
	if hard:
		D42Crash.now.shove(m.car, v * 0.8, m.car.position - v.normalized() + m.car.basis.z * 0.3, v.length())
		D42Crash.now.lies_as(m.car)


func _sound(m: Metor, cue: String, pitch: float) -> void:
	var h := AudioStreamPlayer3D.new()
	h.stream = AudioCues.stream_of(cue)
	h.bus = "SFX"
	h.unit_size = n_("sound_size") * 1.4
	h.pitch_scale = pitch
	m.car.add_child(h)
	h.finished.connect(h.queue_free)
	h.play()
	if AudioCues.LOOPING_CUES.has(cue):      # Draft 33: these repeat until somebody stops them; here they are short
		var tw := h.create_tween()
		tw.tween_interval(0.7)
		tw.tween_property(h, "volume_db", -50.0, 0.35)
		tw.tween_callback(h.queue_free)


## The bike slides on, on its side.
func _slide(m: Metor, delta: float) -> void:
	if D42Crash.now and D42Crash.now.holds(m.car):      # Draft 42: it flies and slides by itself
		m.tilt = 1.0
		m.v = 0.0
		m.goal = -INF
		return
	if m.goal == -INF:
		m.goal = INF
		m.tilt = 1.0
		m.s = nearest(m.way, m.car.position)
		m.off = (m.car.position - at(m.way, m.s)).dot((dir(m.way, m.s) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP))
		_go(m, S.LIE)
		return
	m.v = move_toward(m.v, 0.0, n_("slide") * delta)
	var ahead := place(m.way, m.s + m.v * delta + 1.1, m.off)
	if garage.town.any(func(c: D24Car) -> bool: return c.position.distance_to(ahead) < 1.9) or garage.cars.any(func(c: D24Car) -> bool: return c.position.distance_to(ahead) < 1.7):
		m.v = 0.0
	m.s += m.v * delta
	m.side_v = 0.0
	var yaw := m.car.rotation.y
	_put(m, 0.0)
	m.car.rotation.y = yaw + m.spin * delta * clampf(m.v / 8.0, 0.0, 1.0)
	m.tilt = move_toward(m.tilt, 1.0, delta * 3.6)
	_lay(m)
	if m.v <= 0.05 and m.t > 0.8:
		m.v = 0.0
		_go(m, S.LIE)


## The bike between standing (0) and lying on its side (1).
func _lay(m: Metor) -> void:
	var side: float = m.car.get_meta("side", 1.0)
	m.car._view.rotation.z = side * m.tilt * 1.32
	m.car._view.position.y = 0.26 * m.tilt
	m.car.speed = m.v


func _lie(m: Metor) -> void:
	if m.t < n_("lies"):
		return
	m.stand.position.y = _ground(m.stand.position)
	if m.rig.ragdoll:
		m.rig.ragdoll.floor_y = m.stand.global_position.y
	m.rig.play("get_up", 1.25)
	_go(m, S.UP)


func _ground(p: Vector3) -> float:
	var y := walk._floor(p, 1.4, 2.5)
	return y if y > -INF else p.y


## Afoot to `to`. True: he is there. (Round what stands in his way; a wall he cannot pass: he gives up after some seconds.)
func _afoot(m: Metor, to: Vector3, fast: float, near: float, delta: float) -> bool:
	var d := (to - m.stand.position) * Vector3(1, 0, 1)
	if d.length() < near:
		return true
	var go := d.normalized()
	var a := m.stand.position + Vector3.UP * 0.7
	for k: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		var q := go.rotated(Vector3.UP, k)
		var h := walk._ray(a, a + q * minf(0.9, d.length()))
		if h.is_empty() or h["collider"] == m.car or h["collider"] == walk.body:
			go = q
			break
		if k == -1.8:
			go = Vector3.ZERO
	var clip := "run" if fast > 2.6 else "walk"
	if m.rig.current() != clip:
		m.rig.play(clip, fast / (4.2 if clip == "run" else 1.4))
	m.stand.position += go * fast * delta
	m.stand.position.y = move_toward(m.stand.position.y, _ground(m.stand.position), 2.5 * delta)
	if go != Vector3.ZERO:
		m.stand.rotation.y = lerp_angle(m.stand.rotation.y, atan2(-go.x, -go.z), 1.0 - exp(-8.0 * delta))
	return false


## To his bike, up with it, and on.
func _back(m: Metor, delta: float) -> void:
	if m.kind != "":
		rides.gave_up(m)
		return
	if m.gang != null:      # (Draft 31: he stands with his friends)
		_go(m, S.GANG)
		return
	if m.tilt > 0.0 and not _afoot(m, m.car.position + m.car.basis.x * 0.62, 1.7, 0.35, delta) and m.t < 14.0:
		return
	if m.rig.current() != "idle" and m.tilt == 1.0:
		m.rig.play("idle")
	m.tilt = move_toward(m.tilt, 0.0, delta * 1.3)
	_lay(m)
	if m.tilt <= 0.0:
		m.car._view.transform = Transform3D()
		_mount(m)
		m.angry = false
		m.luck.clear()
		m.careful = n_("careful")
		m.off_to = clampf(m.off, -n_("wide"), n_("wide"))
		_go(m, S.RIDE)


# --- at the roadside --------------------------------------------------------------------------------------------------------------------------------------

func _stopped(m: Metor, delta: float) -> void:
	_burn(m)
	if brawl == null and garage.driving == null and not walk.busy and _near_him(m) < n_("bump_near") and Vector2(walk.body.velocity.x, walk.body.velocity.z).length() > 0.4 and (walk.facing as Vector3).dot((m.car.position - walk.at).normalized()) > 0.35:
		m.bump += delta
		if m.bump > n_("bump_time"):       # Player 1 walks into him
			m.bump = 0.0
			provoke(m)
			return
	else:
		m.bump = maxf(m.bump - delta, 0.0)
	if garage.driving:
		var c := garage.driving
		var l := c.to_local(m.car.position)
		var s: Vector3 = c.spec["size"]
		if absf(c.speed) > 2.0 and absf(l.x) < s.x / 2 + 0.6 and absf(l.z) < s.z / 2 + 0.9:
			counts.hit_player += 1
			m.v = absf(c.speed) * 0.5
			garage._crash(m.car.position + Vector3.UP * 0.6, 6.0, c)
			_crash(m, -c.basis.z * c.speed * 0.8, true)
			return
	if m.t > m.next:
		_flat_bike(m)
		m.car._view.rotation.y = 0.0
		m.goal = INF
		m.luck.clear()
		_go(m, S.RIDE)


## Metres from Player 1 to the side of his bike.
func _near_him(m: Metor) -> float:
	var l := m.car.to_local(walk.at) if absf(m.car.position.y - walk.at.y) < 1.2 else Vector3(9, 0, 9)
	return Vector2(maxf(absf(l.x) - 0.35, 0.0), maxf(absf(l.z) - 0.95, 0.0)).length()


# --- Player 1 and he ----------------------------------------------------------------------------------------------------------------------------------------

## PUSH on the action button: one who stands there, or one who comes past within arm's reach.
func offer() -> Dictionary:
	if brawl or garage.driving or watch.sniper._down or walk.flying:
		return {}
	for m in them:
		if m.car == null or m.kind != "" or not _may_fight(m.car.position):
			continue
		if m.state == S.STOP and _near_him(m) < n_("push_near") or m.state == S.RIDE and m.car.position.distance_to(walk.at) < n_("push_past") and absf(m.car.position.y - walk.at.y) < 1.2:
			return {"kind": "do", "text": str(Config.value("d29_metors", "text_push")), "do": push.bind(m)}
	return gangs.offer() if gangs else {}


func push(m: Metor) -> void:
	var to := (m.car.position - walk.at) * Vector3(1, 0, 1)
	walk._face(to.normalized())
	walk.rig.play(str(Config.value("d29_metors", "push_clip")), 1.5)
	AudioCues.play("hit_cloth", 0.9)
	await get_tree().create_timer(0.16, false).timeout
	if m not in them:
		return
	if m.state == S.RIDE and m.car.position.distance_to(walk.at) < n_("push_past") * 2.2:
		var d := dir(m.way, m.s)
		m.off_to = m.off
		_crash(m, d * m.v + to.normalized() * 2.5, true)
	elif m.state == S.STOP:
		provoke(m)
	await get_tree().create_timer(0.3, false).timeout


## One who stands there has been pushed or struck: off the bike, and the fight is on.
func provoke(m: Metor) -> void:
	if brawl or m.state != S.STOP:
		return
	_flat_bike(m)
	_off(m)
	var away := (m.car.position - walk.at) * Vector3(1, 0, 1)
	var side := signf(m.car.basis.x.dot(walk.at - m.car.position))
	var p := m.car.position + m.car.basis.x * side * 0.75 - m.car.basis.z * 0.3
	p.y = _ground(p)
	m.stand.position = p
	m.rig.transform = Transform3D()
	m.stand.rotation.y = atan2(away.x, away.z)
	m.rig.play("hit_heavy")
	AudioCues.play("driver_yell", 1.1)
	_say(m, "words_angry")
	m.angry = true
	_go(m, S.ANGRY)


## He is on his feet and wants to fight: to Player 1 (out of his vehicle, if he sits in one).
func _angry(m: Metor, delta: float) -> void:
	if m.t < 0.55:
		return
	var p := him()
	var far := m.stand.position.distance_to(p)
	if far > maxf(n_("gives_up"), m.far) or m.t > m.patience or brawl or not _may_fight(p) or absf(p.y - m.stand.position.y) > 2.5:
		m.angry = false
		m.far = 0.0
		m.patience = 22.0
		if m.tilt == 0.0:
			m.tilt = 0.01
		_go(m, S.BACK)
		return
	if not _afoot(m, p, 3.6 if m.far == 0.0 else float(Config.value("d31_gangs", "mock_run")), 2.1 if garage.driving == null else 1.9, delta):
		return
	if garage.driving:
		if absf(garage.driving.speed) < 3.0:
			garage.throw_out()
			AudioCues.play("driver_yell", 1.0)
		m.t = 0.3
		return
	if m.rig.current() != "fight_idle":
		m.rig.play("fight_idle")
	if walk.busy or walk.filmed or walk.flying or watch.sniper._down or not walk.body.is_on_floor() or (watch.jet and watch.jet.on()):
		return
	brawl_with(m)


## He runs into Player 1, who is on foot: he is thrown down, loses some health and gets up.
func _throw_him(v: Vector3) -> void:
	walk.busy = true
	walk.cover.leave()
	watch.sniper.hurt(n_("hurt"), "shot_text")
	if watch.sniper._down:
		return
	var from := walk.at
	var holder := Node3D.new()      # (D19Ragdoll moves it along with him)
	add_child(holder)
	holder.global_position = walk.at
	var loose := D19Ragdoll.fall(walk.rig, null, v, 0.0, walk.at.y, 1.0)
	if loose:
		walk.rig.ragdoll.gets_up = true
	else:
		walk.rig.play("knockdown", 1.2)
	var t := 0.0
	while t < n_("he_lies"):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if loose and walk.rig.ragdoll.state in ["fall", "rest"]:
			var h := walk.rig.ragdoll.hips()
			var p := Vector3(h.x, from.y, h.z)
			var y := walk._floor(p, 1.2, 2.0)
			if y > -INF:
				p.y = y
				if walk._ray(from + Vector3.UP * 0.6, p + Vector3.UP * 0.6).is_empty() and walk._fits(p + Vector3.UP * 0.05):
					walk.at = p
					walk.rig.position = p
	holder.queue_free()
	if watch.sniper._down:
		return
	if walk.rig.ragdoll:
		walk.rig.ragdoll.body = null
	walk.rig.position = walk.at
	walk.rig.play("get_up", 1.6)
	await get_tree().create_timer(walk.rig.length_of("get_up") / 1.6, false).timeout
	walk._after()


# --- the fight ----------------------------------------------------------------------------------------------------------------------------------------------------

func brawl_with(m: Metor) -> void:
	if brawl:
		return
	counts.fights += 1
	_go(m, S.FIGHT)
	m.word.visible = false
	m.said = -1.0
	# Draft 31: who stands with him, or runs up with him, fights from the beginning.
	var more: Array = []
	var g: Variant = m.gang
	for o in them:
		if o != m and o.rig and o.kind == "" and m.kind == "" and (o.state == S.ANGRY or o.state == S.GANG and g != null and o.gang == g) and o.stand.position.distance_to(m.stand.position) < 45.0:
			more.append(o)
	for o: Metor in more + [m]:
		D22Doings.hold(o.rig, "")
		o.rig.remove_from_group(D28People.GROUP)
		o.rig.play("fight_idle")
		o.word.visible = false
		o.said = -1.0
		_go(o, S.FIGHT)
	if g != null:
		gangs.fought(g)
	brawl = D29Brawl.new()
	# The others: who would come past stops before it and looks on; they are the first of the five.
	for o in them:
		if o == m or m.kind != "" or at(o.way, nearest(o.way, walk.at)).distance_to(walk.at) > 14.0:
			continue
		if o.state in [S.RIDE, S.STOP]:
			var gap := nearest(o.way, walk.at) - o.s
			if gap > 14.0 and gap < 160.0:
				o.goal = o.s + maxf(gap - 24.0, n_("stop_least"))
				if o.state == S.STOP:
					_go(o, S.RIDE)
	brawl.kind = m.kind
	if m.kind != "":
		rides.fight_began(m)
	brawl.fight_with(self, m, more)


## The call is over: they come from both sides, as fast as they can ([d29_metors] friends).
func call_five(where: Vector3, more := false) -> int:
	counts.called += 1
	if brawl and brawl.kind == "driver":
		return rides.call_autos(where)
	var many := int(D29Gangs.pair("friends")) if more else int(n_("friends"))
	var n := 0
	var two := [0, 1]      # (the ways they come along: the river road, or the roads through this place)
	if at(0, nearest(0, where)).distance_to(where) > 14.0:
		two = _ways_to(where)
	for o in them:                  # who has stopped to look on
		if n < many and o.state in [S.RIDE, S.WAIT] and o.goal < INF:
			_send_in(o, where, n)
			n += 1
	while n < many:
		var w: int = two[n % 2]
		var here := nearest(w, where)
		var s := here - n_("friends_from")
		if s < 4.0:
			w = two[1 - n % 2]
			here = nearest(w, where)
			s = here - n_("friends_from")
		for k in 14:               # out of sight, if there is such a place
			if s - k * 6.0 > 2.0 and not _seen(place(w, s - k * 6.0, 0.0)):
				s -= k * 6.0
				break
		var m := _make(w, maxf(s - (n / 2) * 5.0, 1.0))
		m.v = n_("friends_fast")
		_put(m, 0.0)
		_send_in(m, where, n)
		n += 1
	return n


## Two ways to a place in the city, from both sides, as long as possible (they do not care about one-way streets).
func _ways_to(where: Vector3) -> Array:
	var two: Array = []
	for s: int in [1, -1]:
		var best := -1
		var long := 0.0
		for tries in 4:
			var w := _city_way(where, n_("friends_from") + 90.0, 30.0, true, s, two[0] if two.size() > 0 else -1)
			if w < 0:
				break
			best = w      # (the same place in `ways` is used again: the last try stays)
			long = nearest(w, where)
			if long > n_("friends_from") + 20.0:
				break
		two.append(best)
	if two[0] < 0:
		return [0, 1]
	if two[1] < 0:
		two[1] = two[0]
	return two


## (from both sides, one behind the other, by turns at the left and right edge of the road)
func _send_in(m: Metor, where: Vector3, n: int) -> void:
	m.goal = nearest(m.way, where) - 4.6 - (n / 2) * 2.3
	m.stop_off = -1.9 if (n / 2) % 2 == 0 else 1.3
	m.fast = n_("friends_fast")
	if m.goal < m.s + 1.0:
		m.goal = m.s + 1.0
	_go(m, S.COME)


func _coming(m: Metor, delta: float) -> void:
	var rest := maxf(m.goal - m.s, 0.0)
	var most := minf(m.fast, sqrt(2.0 * n_("brake") * 1.3 * rest) + 0.3)
	if m.v > most and m.v > 6.0 and not m.near_block:
		m.near_block = true
		_sound(m, "brake_screech", _rng.randf_range(1.0, 1.2))
	m.v = move_toward(m.v, most, (n_("pull") * 1.4 if most > m.v else 60.0) * delta)
	var want := clampf((m.stop_off - m.off) * 2.4, -4.0, 4.0) * clampf(m.v / 5.0, 0.0, 1.0)
	m.side_v = move_toward(m.side_v, want, 16.0 * delta)
	m.off += m.side_v * delta
	m.s += m.v * delta
	_put(m, delta)
	if rest < 0.25 or m.t > 14.0:
		m.v = 0.0
		m.side_v = 0.0
		_put(m, 0.0)
		m.car._view.transform = Transform3D()
		counts.came += 1
		_off(m)
		_go(m, S.PARKED)
		if brawl:
			brawl.come_in(m)
			for r: D4Rig in m.along:      # Draft 32: who sat behind him
				var side := -1.0 if r.position.x < 0.0 else 1.0
				var p := m.car.to_global(Vector3(side * ((m.car.spec["size"] as Vector3).x / 2 + 0.5), 0, 0.5))
				var o := foreign(r, p, m.car.rotation.y, null, "driver")
				_go(o, S.PARKED)
				brawl.come_in(o)
			m.along.clear()


## His bike stays; his body is the fight's now (D29Brawl gives it back as something that lies there).
func hand_over(m: Metor) -> D4Rig:
	var r := m.rig
	m.rig = null
	return r


## After the fight. `won`: they stay on the ground and the bikes can be ridden; otherwise all are gone.
func fight_over(won: bool, bodies: Array) -> void:
	brawl = null
	_wait = n_("after_fight")
	for m: Metor in them.duplicate():
		_flat_bike(m)
		if m.state in [S.FIGHT, S.PARKED]:
			them.erase(m)
			m.word.queue_free()
			if m.hum:
				m.hum.queue_free()
			m.stand.queue_free()
			if m.car == null:
				continue
			if won:
				m.car._view.transform = Transform3D()
				m.car.speed = 0.0
				if m.car._view is D27Traffic:
					m.car._view.set_process(false)
				garage.cars.append(m.car)
				m.car.crashed.connect(garage._crash.bind(m.car))
				left_behind.append([m.car])
			else:
				m.car.queue_free()
		elif m.state in [S.WAIT, S.COME, S.RIDE]:
			m.goal = INF
			m.near_block = false
			_go(m, S.RIDE)
	for b: Node3D in bodies:
		left_behind.append([b])


## For the traffic (D29Drive._is_free): who and what of them lies or stands on the road within `far` of `p`, and who fights there.
func on_road(p: Vector3, far: float) -> Array:
	var out: Array = []
	for m in them:
		if m.car and m.state != S.RIDE and m.car.position.distance_squared_to(p) < far * far:
			out.append(m.car.position)
		if m.rig and m.rig.get_parent() == m.stand and m.stand.position.distance_squared_to(p) < far * far:
			out.append(m.stand.position)
	if brawl:
		out.append_array(brawl.fighters())
	return out
