class_name D36Crowd
extends Node3D
## Draft 36: stand-ins for the 50 men of RAGE (M8), to find out on a real phone what it can carry, before the scene is made.
## `show_(n)`: 0 nobody; 1 all are light figures (one MultiMesh for each look, shaders/d29_crowd.gdshader); 2 the nearest are real
## bodies, the rest light; 3 all are real bodies. Men on the roofs round them are always light. Numbers: [d36_crowd].

const LOOKS := [0, 1, 3, 4, 6]      # the men among the light figures

var spots: Array = []               # [place, yaw], the nearest to the middle first
var real: Array[D4Rig] = []
var _light: Array = []              # [MultiMesh, number in it] for each spot
var _time := 0.0
var _mats: Array[ShaderMaterial] = []


static func c_(key: String) -> Variant:
	var v: Variant = Config.value("d36_crowd", key)
	return v


static func two(key: String) -> int:
	return int((c_(key) as Array)[0 if D19Detail.low() else 1])


## Evenly spread round the middle, so that 50 signs over 50 heads do not cover each other.
static func ring() -> Array:
	var out: Array = []
	var n := int(c_("men"))
	var from := float(c_("from"))
	var to := float(c_("to"))
	for i in n:
		var r := sqrt(lerpf(from * from, to * to, (i + 0.5) / n))
		var a := i * 2.39996
		out.append([D36Plan.APRON + Vector3(sin(a) * r, 0, cos(a) * r), a])      # (he looks at the middle)
	return out


static func roofs() -> Array:
	var out: Array = []
	for e: Array in D36Plan.HOUSES:
		var r: Rect2 = (e[0] as Rect2).grow(-1.2)
		for k in int(c_("on_each_roof")):
			var x := clampf(D36Plan.APRON.x, r.position.x, r.end.x)
			var z := clampf(D36Plan.APRON.z, r.position.y, r.end.y)
			var near := Vector3(x, float(e[1]), z)
			var along := Vector3.RIGHT if absf(z - D36Plan.APRON.z) > absf(x - D36Plan.APRON.x) else Vector3.BACK
			var q := near + along * (k * 4.0 - 6.0)
			q = Vector3(clampf(q.x, r.position.x, r.end.x), q.y, clampf(q.z, r.position.y, r.end.y))
			var d := D36Plan.APRON - q
			out.append([q, atan2(-d.x, -d.z)])
	return out


func begin() -> void:
	spots = ring()
	var all := spots + roofs()
	var groups: Array = []
	for l in LOOKS.size():
		groups.append([])
	for i in all.size():
		(groups[i % LOOKS.size()] as Array).append(i)
	_light.resize(all.size())
	for l in LOOKS.size():
		var n: int = LOOKS[l]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = load("res://assets/models/people/crowd_%d.res" % n)
		mm.instance_count = (groups[l] as Array).size()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/d29_crowd.gdshader")
		m.set_shader_parameter("picture", load(D27People.PICS % [n, "color", "_low"]))
		m.set_shader_parameter("orm", load(D27People.PICS % [n, "orm", "_low"]))
		m.set_shader_parameter("moves", load("res://assets/models/people/crowd_%d_moves.res" % n))
		m.set_shader_parameter("one", (c_("shirts") as Array)[l % (c_("shirts") as Array).size()])
		m.set_shader_parameter("two", c_("trousers"))
		m.set_shader_parameter("cycle", float(mm.mesh.get_meta("cycle")))
		m.set_shader_parameter("words", float(mm.mesh.get_meta("talk", 0.0)))
		_mats.append(m)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(D36Plan.APRON - Vector3(130, 5, 130), Vector3(260, 40, 260))
		add_child(mi)
		for k in mm.instance_count:
			_light[groups[l][k]] = [mm, k, all[groups[l][k]]]
			mm.set_instance_custom_data(k, Color(0, -1.0, fmod(k * 0.37, 1.0), 0.8))
	show_(0)


## The real ones are made when they are first asked for, one a frame.
func _make(n: int) -> void:
	while real.size() < n:
		var r := D22Guard._man(real.size())
		add_child(r)
		r.position = spots[real.size()][0]
		r.rotation.y = spots[real.size()][1]
		r.play("idle")
		r.anim.seek(fmod(real.size() * 0.61, 2.0), true)
		real.append(r)
		await get_tree().process_frame


func show_(n: int) -> void:
	var many: int = [0, 0, two("real"), spots.size()][n]
	await _make(many)
	visible = n > 0
	for i in real.size():
		D19Street.sleep(real[i], n == 0 or i >= many)
	for i in _light.size():
		var e: Array = _light[i]
		var on := i >= spots.size() or i >= many
		(e[0] as MultiMesh).set_instance_transform(e[1], Transform3D(Basis(Vector3.UP, e[2][1]) if on else Basis().scaled(Vector3.ONE * 0.0001), e[2][0]))


func _process(delta: float) -> void:
	if visible:
		_time += delta
		for m in _mats:
			m.set_shader_parameter("now", _time)
