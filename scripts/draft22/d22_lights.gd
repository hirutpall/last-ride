class_name D22Lights
extends Node3D
## Draft 22, step 5: every lamp of the palace can be shot out (D22Pistol), for good: the glass flies, that
## place really goes dark, one or two guards near it come to look with a torch; after three in one house its
## guards keep their torches on. In the houses are switches on the walls too: free and quiet, but the
## guard who comes to look switches it on again. Numbers: [d22_lights].

signal broken(lamp: int)

var pistol: D22Pistol
var watch: D22Watch
var walk: D22Walk
var count := {}        # house -> broken lamps
var switches: Array = []  # {at (on the wall), stand, level, lamps, on, eye}

var _look := 0.0
var _rings: MultiMeshInstance3D  # faint red ones round what he can shoot out
var _ring_of: Array = []         # per ring: its lamp
var _state := []


static func _f(key: String) -> float:
	return float(Config.value("d22_lights", key))


static func allowed() -> bool:
	return Config.has_value("d22_lights", "enabled") and bool(Config.value("d22_lights", "enabled"))


static func free_line(w: D22Watch, a: Vector3, p: Vector3) -> bool:
	var h := w.ray(a, p)
	return h.is_empty() or (h["position"] as Vector3).distance_to(p) < 0.4


func begin(p: D22Pistol) -> void:
	pistol = p
	watch = p.watch
	walk = p.walk
	_make_switches()
	_make_rings()
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a: Dictionary = before.call() if before.is_valid() else {}
		return a if not a.is_empty() else _offer()


# --- red rings, tapping ------------------------------------------------------------------------------------------------------

func _make_rings() -> void:
	if _f("ring") <= 0.0:
		return
	var places: Array[Vector3] = []
	for i in watch.palace.lamps.size():
		var l: Dictionary = watch.palace.lamps[i]
		for p: Vector3 in l.get("bulbs", [l["at"] + Vector3.UP * (0.15 if l["post"] else 0.0)]):
			places.append(p)
			_ring_of.append(i)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d22_lamp_ring.gdshader")
	m.set_shader_parameter("strength", _f("ring"))
	m.set_shader_parameter("far", _f("ring_far"))
	q.material = m
	_rings = MultiMeshInstance3D.new()
	_rings.multimesh = MultiMesh.new()
	_rings.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_rings.multimesh.mesh = q
	_rings.multimesh.instance_count = places.size()
	for k in places.size():
		_rings.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * _f("ring_size") * 2.0 * (1.35 if watch.palace.lamps[_ring_of[k]]["post"] else 1.0)), places[k]))
	_state.resize(places.size())
	_state.fill(true)
	_rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rings.visible = false
	add_child(_rings)


## None round a lamp that is out.
func _mind_rings() -> void:
	if _rings == null:
		return
	_rings.visible = pistol.has
	for k in _state.size():
		var on: bool = watch.palace.lamps[_ring_of[k]]["on"]
		if on != _state[k]:
			_state[k] = on
			var t := _rings.multimesh.get_instance_transform(k)
			_rings.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * (_f("ring_size") * 2.0 if on else 0.0001)), t.origin))


## The lamp under a finger, that he can really hit from where he stands; -1 = none.
func under(p: Vector2) -> int:
	var cam := walk.cam
	var best := -1
	var least := _f("tap_px")
	for i in watch.palace.lamps.size():
		var l: Dictionary = watch.palace.lamps[i]
		if not l["on"]:
			continue
		for q: Vector3 in l.get("bulbs", [l["at"]]):
			if cam.is_position_behind(q) or cam.position.distance_to(q) > D22Pistol._f("range"):
				continue
			var d := cam.unproject_position(q).distance_to(p)
			if d < least and free_line(watch, cam.position, q) and free_line(watch, walk.at + Vector3.UP * 1.45, q):
				least = d
				best = i
	return best


# --- shot out ------------------------------------------------------------------------------------------------------------

func smash(i: int) -> void:
	var l: Dictionary = watch.palace.lamps[i]
	if not l["on"]:
		return
	l["on"] = false
	l["broken"] = true
	watch.palace._paint(i, 0.0)
	var at: Vector3 = l["at"]
	# What is left of it is black.
	for p: Vector3 in l.get("bulbs", [at + Vector3.UP * (0.15 if l["post"] else 0.0)]):
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.24, 0.28, 0.24) if l["post"] else Vector3.ONE * (0.22 if l.has("bulbs") else 0.15)
		m.mesh = b
		m.material_override = D18Shapes.material(Color(0.02, 0.02, 0.022), 0.4)
		m.position = p
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	pistol.puff(at, Vector3.DOWN, Color(1.0, 0.85, 0.5), 18, 0.5, 3.5, true)
	pistol.puff(at, Vector3.DOWN, Color(0.75, 0.85, 0.9, 0.8), 26, 0.9, 2.2, false, true)
	AudioCues.play("glass_break", 1.25)
	AudioCues.play("spark_zap", 1.2)
	var h: int = l["house"]
	count[h] = int(count.get(h, 0)) + 1
	print("[D22Lights] lamp %d shot out in house %d, %d there now (d22_lights.gd smash; [d22_lights])" % [i, h, count[h]])
	_went_out(at, int(l["level"]), Vector3(at.x, int(l["level"]) * D22Plan.STORY, at.z), _f("glass_heard"))
	if h >= 0 and count[h] == int(_f("torches_after")):
		for g in watch.guards:
			if g.house == h:
				g.lamp = true
	broken.emit(i)


## The nearest one or two who hear it or see the light go out come to look at `to`.
func _went_out(at: Vector3, level: int, to: Vector3, heard: float) -> void:
	if watch.blind:
		return
	var list: Array = []
	for g in watch.guards:
		if not g.alive() or g.held or g.mode in [D22Sentry.Mode.SEEN, D22Sentry.Mode.SHOOT] or absf(g.position.y - level * D22Plan.STORY) > 2.0:
			continue
		var d := g.position.distance_to(to)
		if d < heard * g.ear() or d < _f("seen_out") and g.doing() != "doze" and free_line(watch, g.eye(), at):
			list.append([d, g])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in list.slice(0, int(_f("come"))):
		(e[1] as D22Sentry).puzzle(to)


# --- switches ----------------------------------------------------------------------------------------------------------------

func _make_switches() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_f("seed"))
	var used := {}
	for i in D22Plan.HOUSES.size():
		var mine := range(watch.palace.lamps.size()).filter(func(k: int) -> bool: return watch.palace.lamps[k]["house"] == i and not watch.palace.lamps[k]["post"])
		var made := 0
		while made < int(_f("switches")) and not mine.is_empty():
			var k: int = mine.pop_at(rng.randi_range(0, mine.size() - 1))
			if not used.has(k) and _switch_for(k, used):
				made += 1


## On the wall nearest to that lamp; it works the lamps round it.
func _switch_for(k: int, used: Dictionary) -> bool:
	var l: Dictionary = watch.palace.lamps[k]
	var level: int = l["level"]
	var c := Vector3(l["at"].x, level * D22Plan.STORY, l["at"].z)
	var best := {}
	var least := 9.0
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		for o: float in [0.0, 1.4, -1.4]:
			var a := c + d.cross(Vector3.UP) * o
			var h := watch.ray(a + Vector3.UP * 1.35, a + Vector3.UP * 1.35 + d * 9.0)
			var h2 := watch.ray(a + Vector3.UP * 2.3, a + Vector3.UP * 2.3 + d * 9.0)
			var h3 := watch.ray(a + Vector3.UP * 0.4, a + Vector3.UP * 0.4 + d * 9.0)
			if h.is_empty() or h2.is_empty() or h3.is_empty() or (h["normal"] as Vector3).dot(d) > -0.9:
				continue
			var far: float = a.distance_to(Vector3(h["position"].x, a.y, h["position"].z))
			if far > least or absf(far - a.distance_to(Vector3(h2["position"].x, a.y, h2["position"].z))) > 0.1 or absf(far - a.distance_to(Vector3(h3["position"].x, a.y, h3["position"].z))) > 0.1:
				continue
			var stand := a + d * (far - 0.5)
			if watch.watch_free(level, stand) or watch.watch_free(level, a + d * (far - 0.7)):
				least = far
				best = {"at": h["position"], "stand": stand, "level": level, "out": -d}
	if best.is_empty():
		return false
	var lamps: Array = []
	for i in watch.palace.lamps.size():
		var o: Dictionary = watch.palace.lamps[i]
		if o["house"] == l["house"] and o["level"] == level and not used.has(i) and o["at"].distance_to(l["at"]) < _f("switch_reach"):
			lamps.append(i)
			used[i] = true
	best["lamps"] = lamps
	best["on"] = true
	var s := D18Shapes.new()
	s.box("plate", Vector3(0.13, 0.19, 0.03), Vector3.ZERO)
	s.box("key", Vector3(0.05, 0.08, 0.04), Vector3(0, 0, 0.015))
	var m := MeshInstance3D.new()
	m.mesh = s.mesh({"plate": D18Shapes.material(Color(0.82, 0.78, 0.66), 0.5), "key": D18Shapes.material(Color(0.2, 0.17, 0.12), 0.4)})
	m.position = best["at"] + best["out"] * 0.02
	m.basis = Basis.looking_at(-(best["out"] as Vector3))
	add_child(m)
	var eye := MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = 0.014
	b.height = 0.028
	b.radial_segments = 8
	b.rings = 4
	eye.mesh = b
	eye.position = Vector3(0, 0.072, 0.02)
	eye.material_override = D18Shapes.material(Color(0.3, 1.0, 0.4), 0.5, 0.0, 3.0)
	m.add_child(eye)
	best["eye"] = eye
	switches.append(best)
	return true


func _offer() -> Dictionary:
	for s: Dictionary in switches:
		if absf(s["stand"].y - walk.at.y) < 0.8 and Vector2(s["stand"].x - walk.at.x, s["stand"].z - walk.at.z).length() < _f("reach") and (s["lamps"] as Array).any(func(i: int) -> bool: return not watch.palace.lamps[i].has("broken")):
			return {"kind": "do", "text": str(Config.value("d22_lights", "text_off" if s["on"] else "text_on")), "do": _press.bind(s)}
	return {}


func _press(s: Dictionary) -> void:
	walk._face(-(s["out"] as Vector3))
	walk.rig.play("hg/use", 1.9)
	await get_tree().create_timer(0.3).timeout
	turn(s, not s["on"])
	if not s["on"]:
		_went_out(s["at"], s["level"], s["stand"], 0.0)
	await get_tree().create_timer(0.2).timeout


func turn(s: Dictionary, on: bool) -> void:
	s["on"] = on
	AudioCues.play("choice_tick", 0.6)
	for i: int in s["lamps"]:
		if not watch.palace.lamps[i].has("broken"):
			watch.palace.lamps[i]["on"] = on
			watch.palace._paint(i, 1.0 if on else 0.0)
	(s["eye"] as MeshInstance3D).material_override = D18Shapes.material(Color(0.3, 1.0, 0.4) if on else Color(1.0, 0.25, 0.15), 0.5, 0.0, 3.0)


## A guard who has come to look at a dark place switches the light on again.
func _process(delta: float) -> void:
	if watch and _look - delta <= 0.0:
		_mind_rings()
	_look -= delta
	if _look > 0.0 or watch == null:
		return
	_look = 0.4
	if watch.blind:
		return
	for s: Dictionary in switches:
		if s["on"]:
			continue
		for g in watch.guards:
			if g.alive() and not g.held and g.mode in [D22Sentry.Mode.SEARCH, D22Sentry.Mode.HUNT] and g._t > 1.2 and absf(g.position.y - s["stand"].y) < 1.0 and g.position.distance_to(s["stand"]) < 1.7:
				turn(s, true)
				break
