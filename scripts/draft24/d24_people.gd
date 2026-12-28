class_name D24People
extends D19Street
## Draft 24: the people of the town. A dozen bodies (those of the city's streets: D19Street.body) are always near Player 1:
## they walk along the roads, stand and talk at fires and shops, smoke, telephone. Who is far away comes back somewhere else
## where he is not seen. Shots: they run. A vehicle comes at them: they leap aside. Numbers: [d24_people].

var walk: D22Walk
var watch: D24Watch
var island: D24Island
var spots: Array = []        # [place, look, what]: where one stands
var _slow := 0
var _fled := 0.0
var _hide := false


static func _n(key: String) -> float:
	return float(Config.value("d24_people", key))


func _who() -> String:
	return "island"


func begin(w: D24Watch) -> void:
	watch = w
	walk = w.walk
	island = w.palace
	_rng.seed = 5
	_find_spots()
	var most := int(_n("most_low" if D19Detail.low() else "most"))
	for i in most:
		var p := {"rig": body(i), "word": word(), "said": -1.0, "does": "off", "t": 0.0, "yaw": 0.0, "speed": 1.3, "at": Vector3.ZERO, "to": Vector2i.ZERO, "from": Vector2i.ZERO, "side": 1.0, "off": 2.9, "want": 2.9, "spot": -1, "wait": 0.0}
		D22Doings.give(p.rig)
		D19Moves.give(p.rig)
		people.append(p)
		_home(p, 8.0)
		await get_tree().process_frame
	print("[D24People] %d people, %d places to stand (d24_people.gd begin; [d24_people] most, most_low)" % [most, spots.size()])


## At the shops, the fires and the wells, two by two.
func _find_spots() -> void:
	for s: Array in island.stands:
		var m: Vector3 = s[0]
		var out: Vector3 = s[1]
		var side := out.cross(Vector3.UP)
		for q: float in [-1.6, 1.9]:
			var p := m + out * 1.25 + side * q
			spots.append([p, side * -signf(q), "talk"])
			spots.append([p - side * signf(q) * 1.1, side * signf(q), "talk"])
	for l: Dictionary in island.lamps:
		if l["level"] == 0 and l["at"].y < 2.6 and l["r"] > 2.6:   # a burning drum
			var f := Vector3(l["at"].x, 0, l["at"].z)
			if island.yards.any(func(y: Dictionary) -> bool: return (y["rect"] as Rect2).has_point(Vector2(f.x, f.z))):
				continue
			for k in 3:
				var d := Vector3.FORWARD.rotated(Vector3.UP, 0.6 + k * 1.9)
				spots.append([f + d * 1.15, -d, ["talk", "smoke", "stand"][k]])
	for i in 24:
		if D24Plan.kind(i) in ["homes", "slum", "site"]:
			var c := D24Plan.plot(i, 1, 1).get_center()
			spots.append([Vector3(c.x - 2.8, 0, c.y + 1.8), Vector3.RIGHT, ["smoke", "phone"][i % 2]])


func _process(delta: float) -> void:
	delta *= D35Sprint.world      # Draft 35: at SUPER SPRINT the others seem slower
	if walk == null or walk.ui == null or people.is_empty():
		return
	if _hide:
		return
	_slow = (_slow + 1) % people.size()
	_mind(people[_slow])
	_fled = maxf(_fled - delta, 0.0)
	if _fled <= 0.0 and watch.pistol and (watch.pistol.flash > 0.0 or watch.shootout):
		_fled = 1.0
		scare(walk.at, _n("scared"), true)
	for p in people:
		if p.does != "off":
			_go_on(p, delta)


## In a scene nobody of them is there.
func hide_all(yes: bool) -> void:
	_hide = yes
	for p in people:
		(p.rig as D4Rig).visible = not yes and p.does != "off"
		if yes:
			(p.word as Label3D).visible = false


func _seen(at_: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(at_) > 60.0:
		return false
	return cam.is_position_in_frustum(at_ + Vector3.UP) and walk._ray(cam.global_position, at_ + Vector3.UP * 1.4).is_empty()


## A new place for him, some way off and out of sight.
func _home(p: Dictionary, least := 24.0) -> void:
	p.spot = -1
	for tries in 6:
		if _rng.randf() < _n("stand"):
			var i := _rng.randi_range(0, spots.size() - 1)
			var s: Array = spots[i]
			var d := (s[0] as Vector3).distance_to(walk.at)
			if d < least or d > _n("far") * 0.8 or people.any(func(o: Dictionary) -> bool: return o.spot == i) or least > 20.0 and _seen(s[0]):
				continue
			if not walk._fits(s[0]):
				continue
			p.spot = i
			p.at = s[0]
			p.yaw = _yaw(s[1])
			_do(p, "stand")
			return
		var k := D24Plan.near_corner(walk.at + Vector3(_rng.randf_range(-50, 50), 0, _rng.randf_range(-50, 50)))
		var n := _next(k, Vector2i.ZERO)
		var a := D24Plan.corner(k.x, k.y)
		var b := D24Plan.corner(n.x, n.y)
		p.from = k
		p.to = n
		p.side = 1.0 if _rng.randf() < 0.5 else -1.0
		p.off = _n("beside")
		p.want = p.off
		p.at = a.lerp(b, _rng.randf_range(0.2, 0.8)) + _aside(a, b, p)
		var d: float = p.at.distance_to(walk.at)
		if d < least or d > _n("far") or least > 20.0 and _seen(p.at):
			continue
		p.speed = _rng.randf_range(1.05, 1.5)
		p.yaw = _yaw(b - a)
		_do(p, "walk")
		return
	_do(p, "off")


func _aside(a: Vector3, b: Vector3, p: Dictionary) -> Vector3:
	return (b - a).normalized().cross(Vector3.UP) * float(p.side) * float(p.off)


func _next(at_: Vector2i, not_: Vector2i) -> Vector2i:
	var list: Array[Vector2i] = []
	for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
		var q := at_ + d
		if d != not_ and q.x >= 0 and q.y >= 0 and q.x < D24Plan.ROADS_X.size() and q.y < D24Plan.ROADS_Z.size():
			list.append(q)
	return list[_rng.randi_range(0, list.size() - 1)]


## (the bodies of the street look along +z)
static func _yaw(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


func _do(p: Dictionary, what: String) -> void:
	p.does = what
	p.t = 0.0
	var r: D4Rig = p.rig
	D19Street.sleep(r, what == "off")
	(p.word as Label3D).visible = false
	D22Doings.hold(r, "")
	match what:
		"walk":
			r.play("walk", float(p.speed) / (1.4 * r.scale.y))
		"stand":
			var doing := str(spots[p.spot][2])
			if D22Doings.CLIPS.has(doing):
				r.play("do/" + doing, _rng.randf_range(0.9, 1.1))
				r.anim.seek(_rng.randf() * 3.0, true)
				D22Doings.hold(r, doing)
			else:
				r.play("idle")
		"flee":
			r.play("pk/sprint", 1.0)
		"aside":
			r.play("pk/roll", 1.2, 0.0)
			AudioCues.play("near_miss", _rng.randf_range(1.0, 1.2))
			_say2(p, "words_car")
	if what in ["walk", "stand", "flee"]:
		_put2(p)


func _put2(p: Dictionary) -> void:
	var r: D4Rig = p.rig
	r.position = p.at
	r.rotation.y = p.yaw


func _say2(p: Dictionary, key: String) -> void:
	var words: Array = Config.value("d24_people", key)
	(p.word as Label3D).text = str(words[_rng.randi() % words.size()])
	p.said = 0.0


## One of them, now and then: is he too far away, does something stand in his way?
func _mind(p: Dictionary) -> void:
	if p.does == "off":
		_home(p)
		return
	var far: float = p.at.distance_to(walk.at)
	if far > _n("far") and not _seen(p.at):
		_home(p)
		return
	if p.does == "walk":
		var d := Vector3(-sin(p.yaw), 0, -cos(p.yaw))
		var h := walk._ray(p.at + Vector3.UP * 0.7, p.at + Vector3.UP * 0.7 + d * 2.6)
		p.want = _n("round") if not h.is_empty() else _n("beside")
		var him := walk.at - Vector3(p.at)
		p.wait = 0.6 if him.length() < 1.3 and him.dot(d) > 0.2 else 0.0


func _go_on(p: Dictionary, delta: float) -> void:
	var r: D4Rig = p.rig
	p.t += delta
	if p.said >= 0.0:
		p.said += delta
		D19Street.show_word(p.word, r.position, p.said, 1.8)
		if p.said > 1.8:
			p.said = -1.0
	match p.does:
		"walk":
			if p.wait > 0.0:
				p.wait -= delta
				if r.current() != "idle":
					r.play("idle")
				return
			if r.current() != "walk":
				r.play("walk", float(p.speed) / (1.4 * r.scale.y))
			var a := D24Plan.corner(p.from.x, p.from.y)
			var b := D24Plan.corner(p.to.x, p.to.y)
			p.off = move_toward(p.off, p.want, delta * 1.3)
			var way := (b - a).normalized()
			var gone: float = (Vector3(p.at) - a).dot(way) + float(p.speed) * delta
			var before: Vector3 = p.at
			p.at = a + way * gone + _aside(a, b, p)
			if gone > a.distance_to(b) - (3.0 if p.off > 2.0 else 2.0):   # round the corner, on his side of the road
				var n := _next(p.to, p.from - p.to)
				p.from = p.to
				p.to = n
				var c := D24Plan.corner(p.from.x, p.from.y)
				var e := D24Plan.corner(n.x, n.y)
				var way2 := (e - c).normalized()
				# On the side on which he is already nearer.
				p.side = 1.0 if (Vector3(p.at) - c).dot(way2.cross(Vector3.UP)) > 0.0 else -1.0
				if absf(way.dot(way2)) < 0.1:
					p.turn = [p.at, c + way2 * 3.2 + _aside(c, e, p)]
					p.does = "turn"
					p.t = 0.0
					return
			var d := Vector3(p.at) - before
			p.yaw = lerp_angle(p.yaw, _yaw(d) if d.length() > 0.001 else p.yaw, 1.0 - exp(-7.0 * delta))
			_put2(p)
		"turn":
			var a: Vector3 = p.turn[0]
			var b: Vector3 = p.turn[1]
			var k := clampf(float(p.t) * float(p.speed) / maxf(a.distance_to(b), 0.1), 0.0, 1.0)
			p.at = a.lerp(b, k)
			p.yaw = lerp_angle(p.yaw, _yaw(b - a), 1.0 - exp(-6.0 * delta))
			_put2(p)
			if k >= 1.0:
				p.does = "walk"
		"flee":
			p.at = Vector3(p.at) + Vector3(p.run) * 5.6 * delta
			p.yaw = lerp_angle(p.yaw, _yaw(p.run), 1.0 - exp(-9.0 * delta))
			_put2(p)
			if int(p.t * 10.0) % 3 == 0:
				var h := walk._ray(p.at + Vector3.UP * 0.8, p.at + Vector3.UP * 0.8 + p.run * 1.2)
				if not h.is_empty():
					var n: Vector3 = h["normal"]
					p.run = (Vector3(p.run) - n * Vector3(p.run).dot(n)) * Vector3(1, 0, 1)
					p.run = Vector3(p.run).normalized() if Vector3(p.run).length() > 0.3 else n.cross(Vector3.UP).normalized()
			if p.t > 5.0 and not _seen(p.at) or p.t > 12.0:
				_home(p)
		"aside":
			var k := clampf(p.t / 0.55, 0.0, 1.0)
			p.at = Vector3(p.leap[0]).lerp(p.leap[1], 1.0 - (1.0 - k) * (1.0 - k))
			_put2(p)
			if p.t > 1.0:
				p.run = (Vector3(p.leap[1]) - Vector3(p.leap[0])).normalized()
				_do(p, "flee")


## Everybody within `far` of `at_` runs away (or, a horn, only starts).
func scare(at_: Vector3, far: float, run: bool) -> void:
	for p in people:
		if p.does in ["off", "flee", "aside", "knocked", "guest"]:
			continue
		var d := Vector3(p.at) - at_
		if d.length() > far or absf(d.y) > 5.0:
			continue
		if not run:
			p.want = _n("beside")
			continue
		d.y = 0.0
		p.run = d.normalized() if d.length() > 0.5 else Vector3.RIGHT
		if _rng.randf() < 0.4:
			_say2(p, "words_shots")
		_do(p, "flee")


## A vehicle at `at_` goes along `dir`: who is before it leaps out of the way.
func make_way(at_: Vector3, dir: Vector3, speed: float, size: Vector3) -> void:
	var see := size.z / 2 + 0.7 + speed * 0.42
	var side := dir.cross(Vector3.UP)
	for p in people:
		if p.does in ["off", "aside", "knocked", "guest"]:
			continue
		var to := Vector3(p.at) - at_
		if absf(to.y) > 1.5:
			continue
		var on := to.dot(dir)
		var off := to.dot(side)
		if on < -0.5 or on > see or absf(off) > size.x / 2 + 0.7:
			continue
		var s := 1.0 if off > 0.0 else -1.0
		for q: float in [s, -s]:   # to the side where there is room
			var goal := Vector3(p.at) + side * q * (size.x / 2 + 1.5 - absf(off) * (1.0 if q == s else -1.0))
			if walk._ray(p.at + Vector3.UP * 0.6, goal + Vector3.UP * 0.6 + side * q * 0.3).is_empty() or q == -s:
				p.leap = [p.at, goal]
				p.yaw = _yaw(side * q)
				_do(p, "aside")
				break


func near(at_: Vector3, far: float) -> Array:
	var out: Array = []
	for p in people:
		if p.does != "off" and Vector3(p.at).distance_squared_to(at_) < far * far:
			out.append(p.at)
	return out
