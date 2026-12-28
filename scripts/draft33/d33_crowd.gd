class_name D33Crowd
extends Node3D
## Draft 33: the pupils, teachers and Fathers as light figures (made by scripts/tools/make_school_crowd.gd, drawn by
## shaders/d33_school.gdshader): one drawing for each kind of person, only those near Player 1 and before the camera.
##   add(...)            somebody at a place              walker(...)   somebody who goes to and fro and stops before Player 1
##   begin(walk)         afterwards; `rooms` of D33Building: who sits in a class is there only while Player 1 is at its door or in it
## The nearest are solid (group "solid_people", D28People). Nobody can hurt them: no fight ever looks for them.
## Numbers: [d33_crowd]; looks: [d27_people] school. Used on the campuses of the city too (D33Campus).

const BOY := 0
const GIRL := 1
const FATHER := 2
const SIR := 3
const MADAM := 4
const SAREE := 5

var folk: Array[Dictionary] = []      # {at, turn, look, clip, z, shade, room, in, size, way (walkers), s, dir, stop}
var rooms: Array[Dictionary] = []
var walk: D22Walk
var drawn := 0                        # tests
var _kinds := {}                      # look -> {out, in, clips, size}
var _now := 0.0
var _look := 0.0
var _near: Array[Dictionary] = []
var _solid: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()


static func n_(key: String) -> float:
	return float(Config.value("d33_crowd", key))


static func pair(key: String) -> float:
	return float((Config.value("d33_crowd", key) as Array)[0 if D19Detail.low() else 1])


## How high the hips are over the ground when they sit (the chairs are built after it).
static func seat() -> float:
	return 0.47


func _init() -> void:
	_rng.seed = 330


func add(at: Vector3, turn: float, look: int, clip: String, room := -1, size := 1.0, in_ := false) -> Dictionary:
	var e := {"at": at, "turn": turn, "look": look, "clip": clip, "z": _rng.randf(), "shade": _rng.randf_range(0.94, 1.04), "room": room, "in": in_ or room >= 0, "size": size * _rng.randf_range(0.97, 1.03)}
	folk.append(e)
	return e


func walker(way: PackedVector3Array, look: int, in_ := false, size := 1.0) -> void:
	var e := add(way[0], 0.0, look, "walk", -1, size, in_)
	e["way"] = way
	e["leg"] = 0
	e["dir"] = 1
	e["stop"] = _rng.randf_range(0.0, 3.0)
	e["speed"] = _rng.randf_range(0.95, 1.2)


func begin(w: D22Walk) -> void:
	walk = w
	for e in folk:
		if not _kinds.has(e["look"]):
			_kinds[e["look"]] = _kind(e["look"])
	for i in 8:
		var m := Node3D.new()
		m.add_to_group(D28People.GROUP)
		m.visible = false
		add_child(m)
		_solid.append(m)


func _kind(look: int) -> Dictionary:
	var l: Array = Config.value("d27_people", "school")[look]
	var end := "_low" if D19Detail.low() else ""
	var file := "res://assets/models/people/school_%d%s" % [l[0], end]
	var mesh: ArrayMesh = load(file + ".res")
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d33_school.gdshader")
	m.set_shader_parameter("picture", load(D27People.PICS % [l[0], "color", "_low"]))
	m.set_shader_parameter("orm", load(D27People.PICS % [l[0], "orm", "_low"]))
	m.set_shader_parameter("moves", load(file + "_moves.res"))
	m.set_shader_parameter("turns", load(file + "_turns.res"))
	m.set_shader_parameter("one", D27People._quiet(l[1]))
	m.set_shader_parameter("two", D27People._quiet(l[2]))
	m.set_shader_parameter("edge", D27People._quiet(l[3]))
	m.set_shader_parameter("hair", l[4])
	var skin: Color = l[5] * float(Config.value("d27_people", "skin_light"))
	m.set_shader_parameter("skin", Vector3(skin.r, skin.g, skin.b))
	m.set_shader_parameter("cloth", float(Config.value("d27_people", "cloth_light")))
	var out := {"clips": mesh.get_meta("clips"), "size": float(l[6]), "stuff": m}
	for where: String in ["out", "in"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = int(pair("most"))
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.custom_aabb = AABB(Vector3(-5000, -100, -5000), Vector3(12000, 300, 12000))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if where == "in":
			mi.layers = D33Building.IN
		add_child(mi)
		out[where] = mi
	return out


## Is Player 1 in the room, or near enough to its door to look in?
func room_seen(r: Dictionary, p: Vector3) -> bool:
	if absf(p.y - float(r["y"])) > 2.2:
		return false
	if p.x > r["x0"] - 0.3 and p.x < r["x1"] + 0.3 and p.z > r["z0"] - 0.3 and p.z < r["z1"] + 0.3:
		return true
	return p.distance_to(r["door"]) < pair("door")


func _choose() -> void:
	var p := walk.at
	var seen := PackedByteArray()
	for r in rooms:
		seen.append(1 if room_seen(r, p) else 0)
	var far := pair("far")
	var near: Array = []
	for e in folk:
		var room: int = e["room"]
		var l := (e["at"] as Vector3).distance_to(p)
		if room >= 0 and seen[room] == 0 or room < 0 and (l > far or e["in"] and absf((e["at"] as Vector3).y - p.y) > 5.0):
			continue
		near.append([l, e])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_near.clear()
	for q: Array in near.slice(0, int(pair("most"))):
		_near.append(q[1])
	var i := 0
	for e in _near:
		if i >= _solid.size() or (e["at"] as Vector3).distance_to(p) > 5.0:
			break
		if e["clip"] in ["write", "hear", "hand"]:      # (they sit: their desk is solid)
			continue
		_solid[i].position = e["at"]
		_solid[i].visible = true
		e["mark"] = _solid[i]
		i += 1
	for k in range(i, _solid.size()):
		_solid[k].visible = false


func _go(e: Dictionary, delta: float) -> void:
	if float(e["stop"]) > 0.0:
		e["stop"] = float(e["stop"]) - delta
		e["clip"] = "talk"
		return
	var way: PackedVector3Array = e["way"]
	var to := way[int(e["leg"])]
	var off := to - (e["at"] as Vector3)
	if off.length() < 0.15:
		e["leg"] = int(e["leg"]) + int(e["dir"])
		if int(e["leg"]) < 0 or int(e["leg"]) >= way.size():
			e["dir"] = -int(e["dir"])
			e["leg"] = clampi(int(e["leg"]), 0, way.size() - 1)
			e["stop"] = _rng.randf_range(2.0, 7.0)
		return
	var way_ := off.normalized()
	var ahead := walk.at - (e["at"] as Vector3)
	if absf(ahead.y) < 1.5 and ahead.length() < 1.5 and ahead.normalized().dot(way_) > 0.1:      # Player 1 stands in the way
		e["stop"] = 0.8
		e["turn"] = atan2(ahead.x, ahead.z)
		return
	e["clip"] = "walk"
	e["turn"] = lerp_angle(float(e["turn"]), atan2(way_.x, way_.z), 1.0 - exp(-7.0 * delta))
	e["at"] = (e["at"] as Vector3) + way_ * minf(float(e["speed"]) * delta, off.length())


func _process(delta: float) -> void:
	if walk == null or walk.cam == null:
		return
	_now += delta
	for e in folk:
		if e.has("way") and (e["at"] as Vector3).distance_squared_to(walk.at) < 3600.0:
			_go(e, delta)
			if e.has("mark") and is_instance_valid(e["mark"]) and (e["mark"] as Node3D).position.distance_to(e["at"]) < 0.5:
				(e["mark"] as Node3D).position = e["at"]
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		_choose()
	var cam := walk.cam.global_transform
	var count := {}
	drawn = 0
	for e in _near:
		var at: Vector3 = e["at"]
		var v := cam.affine_inverse() * at
		if v.z > 2.0 or absf(v.x) > 3.0 - v.z * 1.25 or absf(v.x) < 0.7 and v.z > -1.7 and v.z < 0.5 and v.y > -2.4:      # (not in the picture, or right before the lens)
			continue
		var k: Dictionary = _kinds[e["look"]]
		var where := "in" if e["in"] else "out"
		var mm: MultiMesh = (k[where] as MultiMeshInstance3D).multimesh
		var i: int = count.get(mm, 0)
		var c: Array = k["clips"][e["clip"]]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(e["turn"]) + PI).scaled(Vector3.ONE * float(e["size"]) * float(k["size"])), at))
		mm.set_instance_custom_data(i, Color(float(c[0]), float(c[1]) + minf(float(c[2]), 99.0) / 100.0, e["z"], e["shade"]))
		count[mm] = i + 1
		drawn += 1
	for l: int in _kinds:
		var k: Dictionary = _kinds[l]
		(k["stuff"] as ShaderMaterial).set_shader_parameter("now", _now)
		for where: String in ["out", "in"]:
			var mm: MultiMesh = (k[where] as MultiMeshInstance3D).multimesh
			mm.visible_instance_count = count.get(mm, 0)
