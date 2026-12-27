class_name D29Crowd
extends Node3D
## Draft 29.1: the streets of Gauhati full of people. Everybody within `reach` of Player 1 who is not one of the real bodies of
## D29People is a light figure here (scripts/tools/make_gauhati_crowd.gd; about 1150 triangles), one MultiMesh for each of the looks
## of [d27_people] gauhati, who walks by himself in shaders/d29_crowd.gdshader. Who comes near him is handed over to a real body of the same
## look (`_hand_over`), who goes away from him comes back (`take_back`). Numbers: [d29_crowd]; two = [LOW, MID and HIGH].

var walk: D22Walk
var people: D29People
var them: Array[Dictionary] = []     # {look, at (at t0), t0, speed, yaw, edge, dir, side, path, spot, on, step, shade}
var handed := 0                       # tests
var _mm: Array[MultiMesh] = []
var _mat: Array[ShaderMaterial] = []
var _size: Array = []
var _now := 0.0
var _turn := 0
var _was := Vector3.ZERO
var _near_edges: PackedInt32Array = []
var _near_len: PackedFloat32Array = []
var _spots: PackedInt32Array = []
var _look_t := 0.0
var _rng := RandomNumberGenerator.new()


static func on() -> bool:
	return Config.has_value("d29_crowd", "enabled") and bool(Config.value("d29_crowd", "enabled")) and D27People.on() and ResourceLoader.exists("res://assets/models/people/crowd_0.res")


static func n_(key: String) -> float:
	var v: Variant = Config.value("d29_crowd", key)
	return float((v as Array)[0 if D19Detail.low() else 1]) if v is Array else float(v)


func begin(p: D29People) -> void:
	people = p
	walk = p.walk
	_rng.seed = 91
	var looks: Array = Config.value("d27_people", "gauhati")
	var many := int(n_("many"))
	for l in looks.size():
		var each := many / looks.size() + (1 if l < many % looks.size() else 0)
		var look: Array = looks[l]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = load("res://assets/models/people/crowd_%d.res" % look[0])
		mm.instance_count = each
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/d29_crowd.gdshader")
		m.set_shader_parameter("picture", load(D27People.PICS % [look[0], "color", "_low"]))
		m.set_shader_parameter("orm", load(D27People.PICS % [look[0], "orm", "_low"]))
		m.set_shader_parameter("moves", load("res://assets/models/people/crowd_%d_moves.res" % look[0]))
		m.set_shader_parameter("one", D27People._quiet(look[1]))
		m.set_shader_parameter("two", D27People._quiet(look[2]))
		m.set_shader_parameter("edge", D27People._quiet(look[3]))
		m.set_shader_parameter("hair", look[4])
		var skin: Color = look[5] * float(D27People._c("skin_light"))
		m.set_shader_parameter("skin", Vector3(skin.r, skin.g, skin.b))
		m.set_shader_parameter("cloth", float(D27People._c("cloth_light")))
		m.set_shader_parameter("cycle", float(mm.mesh.get_meta("cycle")))
		m.set_shader_parameter("words", float(mm.mesh.get_meta("talk", 0.0)))
		var mi := MultiMeshInstance3D.new()
		mi.name = "Crowd_%d" % l
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-1e4, -10, -1e4), Vector3(2e4, 60, 2e4))
		add_child(mi)
		_mm.append(mm)
		_mat.append(m)
		_size.append(float(look[6]))
		for i in each:
			them.append({"look": l, "on": false, "at": Vector3.ZERO, "t0": 0.0, "speed": 0.0, "yaw": 0.0, "edge": -1, "dir": 1, "side": 1.0, "path": PackedVector3Array(), "spot": -1, "goal": 0.0, "step": _rng.randf(), "shade": _rng.randf_range(0.78, 1.12)})
	_find_near()
	for e in them:
		_place(e, 3.0)
	_was = walk.at
	print("[D29Crowd] %d light figures, %d there (d29_crowd.gd; [d29_crowd] many, reach, near)" % [them.size(), there()])


func there() -> int:
	return them.filter(func(e: Dictionary) -> bool: return e.on).size()


## Where is he now?
func at(e: Dictionary) -> Vector3:
	return e.at + Vector3(-sin(e.yaw), 0, -cos(e.yaw)) * float(e.speed) * maxf(_now - float(e.t0), 0.0)


## For the traffic: who of them is on the road within `far` of `p` (looked up for all of them bit by bit).
var _roaming := {}
var _ask := 0


func on_the_road(p: Vector3, far: float) -> Array:
	var o: Array = []
	for i: int in _roaming:
		var q := at(them[i])
		if them[i].on and q.distance_squared_to(p) < far * far:
			o.append(q)
	return o


func _who_is_on_the_road() -> void:
	for k in maxi(1, them.size() / 20):
		_ask = (_ask + 1) % them.size()
		var e := them[_ask]
		if e.on and float(e.speed) > 0.0 and (people.island as D29City).on_road(at(e)) > -0.2:
			_roaming[_ask] = true
		else:
			_roaming.erase(_ask)


## Which streets and which places to stand are near Player 1 now?
func _find_near() -> void:
	_near_edges.clear()
	_near_len.clear()
	var far := n_("reach") * 0.95
	var sum := 0.0
	for i in D29Plan.edges.size():
		var e: Dictionary = D29Plan.edges[i]
		if e["deck"] or float(e["len"]) < 5.0:
			continue
		var pts: PackedVector3Array = e["pts"]
		if not (e.get_or_add("box", _box(pts)) as Rect2).grow(far).has_point(Vector2(walk.at.x, walk.at.z)):
			continue
		sum += float(e["len"]) * (2.2 if float(e["w"]) > 10.0 else 1.0)
		_near_edges.append(i)
		_near_len.append(sum)
	_spots.clear()
	for i in people.spots.size():
		if (people.spots[i][0] as Vector3).distance_to(walk.at) < far:
			_spots.append(i)


static func _box(pts: PackedVector3Array) -> Rect2:
	var r := Rect2(Vector2(pts[0].x, pts[0].z), Vector2.ZERO)
	for p in pts:
		r = r.expand(Vector2(p.x, p.z))
	return r


## Somebody walks there already (all go equally fast, so nobody walks through another later on).
func _crowded(e: Dictionary, p: Vector3) -> bool:
	for o in them:
		if o.on and o != e and float(o.speed) > 0.0 and at(o).distance_squared_to(p) < 1.7:
			return true
	return false


## May somebody appear there? (behind him or far off)
func _unseen(p: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam == null or cam.global_position.distance_to(p) > n_("pops") or not cam.is_position_in_frustum(p + Vector3.UP)


func _place(e: Dictionary, least: float) -> bool:
	_give_spot(e)
	e.on = false
	if there() > them.size() * D29Cool.people():      # (the phone is hot: fewer)
		return false
	var far := n_("reach")
	for tries in 4:
		if _spots.size() > 0 and _rng.randf() < n_("stand"):
			var i := _spots[_rng.randi() % _spots.size()]
			var p: Vector3 = people.spots[i][0]
			var d := p.distance_to(walk.at)
			if _busy(i) or d < least or d > far or least > 5.0 and not _unseen(p):
				continue
			_taken[i] = true
			_sit(e, i)
			if people.pair.has(i) and not _busy(people.pair[i]):      # (Draft 29.8: who he talks with)
				for o in them:
					if not o.on and o != e:
						_give_spot(o)
						_taken[people.pair[i]] = true
						_sit(o, people.pair[i])
						break
			return true
		if _near_edges.is_empty():
			return false
		var n := clampi(_near_len.bsearch(_rng.randf() * _near_len[-1]), 0, _near_edges.size() - 1)
		e.edge = _near_edges[n]
		e.dir = 1 if _rng.randf() < 0.5 else -1
		e.side = 1.0 if _rng.randf() < 0.5 else -1.0
		if D29Plan.no_path(e.edge, e.dir, e.side):
			continue
		var line := people._line(e)
		if line.size() < 2:
			continue
		var k := _rng.randi_range(0, line.size() - 2)
		var p := line[k].lerp(line[k + 1], _rng.randf())
		var d := p.distance_to(walk.at)
		if d < least or d > far or least > 5.0 and not _unseen(p) or _crowded(e, p):
			continue
		e.path = line.slice(k + 1)
		e.on = true
		_set_out(e, p, n_("speed"))
		return true
	return false


## He stands at the place number `i`; "talk" there: speed -1 for the shader.
func _sit(e: Dictionary, i: int) -> void:
	e.spot = i
	e.at = people.spots[i][0]
	e.yaw = D24People._yaw(people.spots[i][1])
	e.speed = 0.0
	e.t0 = _now
	e.on = true
	_show(e)


## Does somebody stand there, or has a real body the place?
func _busy(i: int) -> bool:
	return _taken.has(i) or them.any(func(o: Dictionary) -> bool: return o.on and int(o.spot) == i) or people.people.any(func(p: Dictionary) -> bool: return p.does == "stand" and int(p.spot) == i)


var _taken := {}      # number of a place to stand -> true


func _give_spot(e: Dictionary) -> void:
	if int(e.spot) >= 0:
		_taken.erase(e.spot)
		e.spot = -1


## From `p` on to the next corner of his way.
func _set_out(e: Dictionary, p: Vector3, speed: float) -> void:
	var path: PackedVector3Array = e.path
	while not path.is_empty() and Vector2(path[0].x - p.x, path[0].z - p.z).length() < 0.4:
		path.remove_at(0)
	if path.is_empty():
		people._turn_off(_as_he_is(e, p))
		path = e.path
		while path.size() > 1 and Vector2(path[0].x - p.x, path[0].z - p.z).length() < 0.4:
			path.remove_at(0)
	e.path = path
	e.step = fposmod(float(e.step) + float(e.speed) * maxf(_now - float(e.t0), 0.0) / (1.4 * 1.03), 1.0)
	var to: Vector3 = path[0] - p
	e.at = Vector3(p.x, 0.0, p.z)
	e.speed = speed
	e.t0 = _now
	e.yaw = D24People._yaw(to)
	e.goal = _now + Vector2(to.x, to.z).length() / speed
	_show(e)


func _as_he_is(e: Dictionary, p: Vector3) -> Dictionary:
	e.at = p
	return e


func _show(_e: Dictionary) -> void:
	_new = true


var _new := true
var _drawn_for := Basis()
var _draw_t := 0.0
var drawn := 0                        # tests


## Only who stands before the camera (with room at the sides) is handed to the graphics card; looked at again when somebody changes,
## when the camera has turned a little, and four times a second.
func _draw_them(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_draw_t -= delta
	var look := cam.global_basis
	if not _new and _draw_t > 0.0 and look.z.dot(_drawn_for.z) > 0.997:
		return
	_new = false
	_draw_t = 0.25
	_drawn_for = look
	var eye := cam.global_position
	var fwd := -look.z
	var wide := cos(deg_to_rad(minf(cam.fov * 0.5 * maxf(1.0, get_viewport().get_visible_rect().size.aspect()) + 16.0, 85.0)))
	var n := PackedInt32Array()
	n.resize(_mm.size())
	drawn = 0
	for e in them:
		if not e.on:
			continue
		var to := at(e) + Vector3.UP - eye
		var far := to.length()
		if far > 9.0 and to.dot(fwd) < far * wide:
			continue
		var l: int = e.look
		_mm[l].set_instance_transform(n[l], Transform3D(Basis(Vector3.UP, e.yaw).scaled(Vector3.ONE * float(_size[l])), e.at))
		_mm[l].set_instance_custom_data(n[l], Color(e.t0, -1.0 if int(e.spot) >= 0 and people.spots[e.spot][2] == "talk" else float(e.speed) / float(_size[l]), e.step, e.shade))
		n[l] += 1
		drawn += 1
	for l in _mm.size():
		_mm[l].visible_instance_count = n[l]


func _process(delta: float) -> void:
	if walk == null:
		return
	_now += delta
	for m in _mat:
		m.set_shader_parameter("now", _now)
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 1.0
		_find_near()
	var far := n_("reach")
	var near := n_("near")
	if _was.distance_to(walk.at) > 40.0:      # (he was set somewhere else: the start, the map, a restart)
		_find_near()
		for e in them:
			if at(e).distance_to(walk.at) > far or not e.on:
				_place(e, 3.0)
			if not e.on:
				_show(e)
	_was = walk.at
	for e in them:      # (who has come to his corner; cheap: one comparison each)
		if e.on and float(e.speed) > 0.0 and _now >= float(e.goal):
			_set_out(e, at(e), e.speed)
	var many := maxi(1, them.size() / 12)
	var placed := 0
	for k in many:
		_turn = (_turn + 1) % them.size()
		var e := them[_turn]
		if not e.on:
			if placed < 2:
				placed += 1
				_place(e, near + 6.0)
			continue
		var p := at(e)
		var d := p.distance_to(walk.at)
		if d > far * 1.1 or D29Cool.people() < 1.0 and d > near * 1.5 and _turn > them.size() * D29Cool.people() and _unseen(p):
			e.on = false
			_give_spot(e)
			_show(e)
		elif d < near:
			_hand_over(e, p)
	_who_is_on_the_road()
	_draw_them(delta)


## He comes near: a real body with the same clothes goes on for him.
func _hand_over(e: Dictionary, p: Vector3) -> bool:
	for q in people.people:
		if q.does != "off" or int(q.look) != int(e.look):
			continue
		q.at = Vector3(p.x, float(people.spots[e.spot][0].y) if int(e.spot) >= 0 else 0.0, p.z)
		q.yaw = e.yaw
		if int(e.spot) >= 0:
			q.spot = e.spot
			people._do(q, "stand")
		else:
			q.spot = -1
			q.edge = e.edge
			q.dir = e.dir
			q.side = e.side
			q.path = e.path
			q.speed = e.speed
			people._do(q, "walk")
		e.spot = -1       # (the place stays taken: it is the body's now)
		e.on = false
		_show(e)
		handed += 1
		return true
	return false


## A real body has gone away from Player 1: from here on he is a light figure again (false: none of his look is free).
func take_back(q: Dictionary) -> bool:
	for e in them:
		if e.on or int(e.look) != int(q.look):
			continue
		e.on = true
		if int(q.spot) >= 0 and q.does == "stand":
			e.spot = q.spot
			e.at = q.at
			e.yaw = q.yaw
			e.speed = 0.0
			e.t0 = _now
			_show(e)
		else:
			if int(q.edge) < 0:
				e.on = false
				return false
			e.spot = -1
			e.edge = q.edge
			e.dir = q.dir
			e.side = q.side
			e.path = q.path
			_set_out(e, q.at, q.speed)
		return true
	return false


## The real body leaves its place for good (it ran away).
func free_spot(q: Dictionary) -> void:
	if int(q.spot) >= 0:
		_taken.erase(q.spot)
