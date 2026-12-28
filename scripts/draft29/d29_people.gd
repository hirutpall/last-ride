class_name D29People
extends D24People
## Draft 29: the people of Gauhati: about twenty real bodies always near Player 1 (the many further away: D29Crowd; they change
## over at [d29_crowd] near and back), on the footpaths of a town without a grid, and at the
## places of D29Places.stands. During Bihu many wear a gamosa round the neck, women silk in cream, gold and red ([d27_people] gauhati).
## Running away, leaping aside: D24People. Numbers: [d29_people].

static var _scarf: Mesh


static func k_(key: String) -> float:
	return float(Config.value("d29_people", key))


var rides: D29Rides        # Draft 32: moves who waves for a ride ("hail", "come", "guest")
var crowd: D29Crowd        # Draft 29.1: everybody further away (null = switched off)
var list_ := "gauhati"     # which people ([d27_people]; D29Bihu: bihu_women, bihu_men)


func _who() -> String:
	return list_


func _say2(p: Dictionary, key: String) -> void:
	var words: Array = Config.value("d29_people", key)
	(p.word as Label3D).text = str(words[_rng.randi() % words.size()])
	p.said = 0.0


func body(i: int) -> D4Rig:
	var r := super(i)
	if i % 3 == 0 and int(r.get_meta("person", 0)) not in [5, 6, 7]:
		scarf(r)
	return r


## Where something hangs on a bone: `at` in the body's space, upright while he stands straight.
static func hang(r: D4Rig, joint: String, at: Vector3) -> Transform3D:
	var bone: BoneAttachment3D = r.joints[joint]
	return r.skeleton.get_bone_global_rest(r.skeleton.find_bone(bone.bone_name)).affine_inverse() * Transform3D(Basis(), at)


## A gamosa round the neck, both ends on the chest.
static func scarf(r: D4Rig) -> void:
	if _scarf == null:
		var g := D29Shapes.new()
		var line := [Vector3(0.085, -0.33, 0.165), Vector3(0.088, -0.2, 0.17), Vector3(0.09, -0.06, 0.15), Vector3(0.092, 0.05, 0.1), Vector3(0.09, 0.105, 0.02), Vector3(0.06, 0.11, -0.06), Vector3(0.0, 0.105, -0.085)]
		var all: Array = line.duplicate()
		for k in range(line.size() - 2, -1, -1):
			all.append(line[k] * Vector3(-1, 1, 1))
		var n := all.size() - 1
		for k in n:
			var t0: Vector3 = ((all[mini(k + 1, n)] - all[maxi(k - 1, 0)]) as Vector3).normalized()
			var t1: Vector3 = ((all[mini(k + 2, n)] - all[k]) as Vector3).normalized()
			var c := Vector3(0, -0.05, 0.02)
			var s0 := t0.cross(((all[k] as Vector3) - c) * Vector3(1, 0.4, 1)).normalized() * 0.047
			var s1 := t1.cross(((all[k + 1] as Vector3) - c) * Vector3(1, 0.4, 1)).normalized() * 0.047
			g.picture("cloth", Rect2(0, 0.96 * k / n, 0.5, 0.96 / n), all[k + 1] - s1, all[k + 1] + s1, all[k] + s0, all[k] - s0, true)
		_scarf = g.node().mesh
	var m := MeshInstance3D.new()
	m.name = "Gamosa"
	m.mesh = _scarf
	m.visibility_range_end = 45.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(r.joints["chest"] as Node3D).add_child(m)
	m.transform = hang(r, "chest", r._rest("Neck") + Vector3(0, -0.02, 0))


var pair := {}             # number of a place -> that of who talks with him


## Draft 29.8: nobody stands alone and looks at the ground: who only stood gets somebody to talk with a step before him; where there
## is no room for two he smokes. "shop": he talks with the shopkeeper.
func _find_spots() -> void:
	var city := island as D29City
	spots.clear()
	pair.clear()
	var alone := 0
	for s: Array in city.places.stands:
		var at_: Vector3 = s[0]
		var what := str(s[2])
		if at_.y < 1.0 and city.on_road(at_) > (-1.6 if what == "shop" else -1.75) or spots.any(func(o: Array) -> bool: return (o[0] as Vector3).distance_squared_to(at_) < 0.4):
			continue      # (in the way of those who walk there; or somebody stands there already)
		if what == "shop":
			spots.append([at_, s[1], "talk"])
			continue
		if what != "stand" and not (what == "phone" and spots.size() % 2 == 0):
			spots.append(s)
			continue
		var look: Vector3 = ((s[1] as Vector3) * Vector3(1, 0, 1)).normalized()
		var found := false
		for turn: float in [0.0, 0.9, -0.9, 1.7, -1.7, PI]:
			var d := look.rotated(Vector3.UP, turn)
			var q := at_ + d * k_("talk_far")
			if q.y < 1.0 and city.on_road(q) > -1.75 or not walk._fits(q + Vector3.UP * 0.08) or absf(walk._floor(q + Vector3.UP * 0.3, 0.3, 1.0) - at_.y) > 0.25:
				continue
			if spots.any(func(o: Array) -> bool: return (o[0] as Vector3).distance_squared_to(q) < 0.6) or city.places.stands.any(func(o: Array) -> bool: return o != s and (o[0] as Vector3).distance_squared_to(q) < 0.6):
				continue
			pair[spots.size()] = spots.size() + 1
			pair[spots.size() + 1] = spots.size()
			spots.append([at_, d, "talk"])
			spots.append([q, -d, "talk"])
			found = true
			break
		if not found:
			alone += 1
			spots.append([at_, look, "smoke"])
	print("[D29People] %d pairs who talk, %d alone (d29_people.gd _find_spots; [d29_people] talk_far)" % [pair.size() / 2, alone])


func begin(w: D24Watch) -> void:
	watch = w
	walk = w.walk
	island = w.palace
	_rng.seed = 5
	_find_spots()
	for i in int(D29City.pair("people")):
		var p := {"rig": body(i), "word": word(), "said": -1.0, "does": "off", "t": 0.0, "yaw": 0.0, "speed": 1.3, "at": Vector3.ZERO, "side": 1.0, "off": 2.9, "want": 2.9, "spot": -1, "wait": 0.0, "edge": -1, "dir": 1, "path": PackedVector3Array(), "look": i % (Config.value("d27_people", "gauhati") as Array).size()}
		D22Doings.give(p.rig)
		D19Moves.give(p.rig)
		people.append(p)
		if D29Crowd.on():
			_do(p, "off")
		else:
			_home(p, 5.0)
		await get_tree().process_frame
	if D29Crowd.on():
		crowd = D29Crowd.new()
		crowd.name = "Crowd"
		add_child(crowd)
		crowd.begin(self)
	print("[D29People] %d people, %d places to stand (d29_people.gd begin; [d29_city] people)" % [people.size(), spots.size()])


func in_view(p: Vector3) -> bool:
	return _seen(p)


func _home(p: Dictionary, least := 24.0) -> void:
	if crowd:       # (D29Crowd wakes him when one of them comes near)
		if p.does != "off":
			crowd.free_spot(p)
			p.spot = -1
			_do(p, "off")
		return
	p.spot = -1
	var far := k_("far")
	for tries in 10:
		if _rng.randf() < k_("stand"):
			var best: Array = []
			for i in spots.size():
				var d := (spots[i][0] as Vector3).distance_to(walk.at)
				if d < far * 0.85 and d > least * 0.5 and not people.any(func(o: Dictionary) -> bool: return o.spot == i):
					best.append(i)
			if best.is_empty():
				continue
			var i: int = best[_rng.randi() % best.size()]
			if least > 20.0 and _seen(spots[i][0]) or not walk._fits(spots[i][0] + Vector3.UP * 0.05):
				continue
			p.spot = i
			p.at = spots[i][0]
			p.yaw = _yaw(spots[i][1])
			_do(p, "stand")
			return
		var n := _rng.randi() % D29Plan.edges.size()
		for t in 12:      # (one near him: most of the town is far away)
			var q: PackedVector3Array = D29Plan.edges[n]["pts"]
			if not D29Plan.edges[n]["deck"] and Geometry3D.get_closest_point_to_segment(walk.at, q[0], q[-1]).distance_to(walk.at) < far * 0.8:
				break
			n = _rng.randi() % D29Plan.edges.size()
		var e: Dictionary = D29Plan.edges[n]
		if e["deck"]:
			continue
		p.edge = n
		p.dir = 1 if _rng.randf() < 0.5 else -1
		p.side = 1.0 if _rng.randf() < 0.5 else -1.0
		if D29Plan.no_path(n, p.dir, p.side):
			continue
		var line := _line(p)
		var k := _rng.randi_range(0, line.size() - 2)
		p.at = line[k].lerp(line[k + 1], _rng.randf())
		var d: float = p.at.distance_to(walk.at)
		if d < least or d > far or least > 20.0 and _seen(p.at) or not walk._fits(p.at + Vector3.UP * 0.05):
			continue
		p.path = line.slice(k + 1)
		p.speed = _rng.randf_range(1.05, 1.5)
		p.yaw = _yaw(line[k + 1] - line[k])
		_do(p, "walk")
		return
	_do(p, "off")


## His line along the piece of road he is on: on the footpath, on his side.
func _line(p: Dictionary) -> PackedVector3Array:
	return D29Plan.footpath(p.edge, int(p.dir), float(p.side))


## At a crossing he goes on round the corner, on the same footpath: he never walks into the traffic (Draft 29.8). At the end of a road
## that leads nowhere he turns round.
func _turn_off(p: Dictionary) -> void:
	var k := D29Plan.kerb(p.edge, int(p.dir), float(p.side))
	if k[0] == p.edge and int(k[1]) == -int(p.dir):
		p.side = -float(p.side)
	p.edge = k[0]
	p.dir = k[1]
	p.path = _line(p)


func _mind(p: Dictionary) -> void:
	if p.does in ["hail", "come", "guest"]:
		return
	if p.does == "off":
		_home(p)
		return
	var far: float = p.at.distance_to(walk.at)
	if crowd and p.does in ["walk", "stand"] and far > D29Crowd.n_("near") + 7.0:
		if crowd.take_back(p):
			p.spot = -1
			_do(p, "off")
			return
	if far > k_("far") and not _seen(p.at) or far > k_("far") * 1.7:
		_home(p)
		return
	if p.does == "walk":
		var d := Vector3(-sin(p.yaw), 0, -cos(p.yaw))
		var h := walk._ray(p.at + Vector3.UP * 0.7, p.at + Vector3.UP * 0.7 + d * 2.0)
		p.want = 1.0 if not h.is_empty() else 0.0
		var him := walk.at - Vector3(p.at)
		if him.length() < 1.3 and him.dot(d) > 0.2:      # (round Player 1; he does not stop before him and look at the ground)
			p.want = 1.0
		p.wait = 0.0


## A metor (D29Metors) has run into him: down, up again after a while, and away.
func knock(p: Dictionary, v: Vector3) -> void:
	if p.does in ["off", "knocked"]:
		return
	if crowd:
		crowd.free_spot(p)
	p.spot = -1
	_do(p, "knocked")
	var r: D4Rig = p.rig
	r.anim.speed_scale = 1.0
	p.fly = v
	if D19Ragdoll.fall(r, null, v, 0.0, r.global_position.y, 1.0):
		r.ragdoll.gets_up = true
	else:
		r.play("knockdown", 1.3)
	AudioCues.play("npc_hit", _rng.randf_range(0.95, 1.15))


func _knocked(p: Dictionary) -> void:
	var r: D4Rig = p.rig
	if p.t < k_("lies"):
		return
	if r.current() != "get_up":
		if r.ragdoll and r.ragdoll.holds():
			var h := r.ragdoll.hips()
			var y := walk._floor(Vector3(h.x, r.position.y, h.z), 1.0, 1.5)
			if y > -INF and walk._ray(Vector3(p.at) + Vector3.UP * 0.6, Vector3(h.x, r.position.y + 0.6, h.z)).is_empty():
				p.at = Vector3(h.x, y, h.z)
		_put2(p)
		r.play("get_up", 1.15)
		p.up = p.t
	elif p.t - float(p.up) > r.length_of("get_up") / 1.15 - 0.1:
		p.run = (Vector3(p.fly) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP) * float(p.side)
		_say2(p, "words_knocked")
		_do(p, "flee")


func _go_on(p: Dictionary, delta: float) -> void:
	if p.does == "knocked":
		p.t += delta
		_knocked(p)
		return
	if p.does != "walk":      # (hail, come, guest: only the words over his head)
		super(p, delta)
		return
	var r: D4Rig = p.rig
	p.t += delta
	if p.said >= 0.0:
		p.said += delta
		D19Street.show_word(p.word, r.position, p.said, 1.8)
		if p.said > 1.8:
			p.said = -1.0
	if p.wait > 0.0:
		p.wait -= delta
		if r.current() != "idle":
			r.play("idle")
		return
	if r.current() != "walk":
		r.play("walk", float(p.speed) / (1.4 * r.scale.y))
	if (p.path as PackedVector3Array).is_empty():
		_turn_off(p)
	var to: Vector3 = (p.path[0] - Vector3(p.at)) * Vector3(1, 0, 1)
	if to.length() < 0.5:
		var rest: PackedVector3Array = p.path
		rest.remove_at(0)
		p.path = rest
		return
	p.yaw = lerp_angle(p.yaw, _yaw(to), 1.0 - exp(-6.0 * delta))
	var go := to.normalized()
	if float(p.want) > 0.5:       # something stands there: round it, on the side of the road
		go = (go + go.cross(Vector3.UP) * float(p.side) * 1.1).normalized()
		p.yaw = lerp_angle(p.yaw, _yaw(go), 1.0 - exp(-6.0 * delta))
	p.at = Vector3(p.at) + go * float(p.speed) * delta
	_put2(p)
