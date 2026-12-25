class_name D22Guard
extends Node3D
## Draft 22: a guard of the palace ([d22_guard]). He walks his round, sees far in the light and
## little in the dark, hears running, comes to look with his torch. No cone on the floor.
##   ROUND  LOOK "?"  GO  SEARCH  SEEN "!"  DOWN

signal spotted(guard: D22Guard)

enum Mode { ROUND, LOOK, GO, SEARCH, SEEN, DOWN }

var play: D22Stealth
var ground: D22Ground
var rig: D4Rig
var mode := Mode.ROUND
var notice := 0.0
var held := false
var number := 0

var _round: Array = []  # [place, seconds, look towards]
var _at := 0
var _way: Array[Vector3] = []
var _t := 0.0
var _spot := Vector3.ZERO
var _base := 0.0
var _icon: Label3D
var _torch: Node3D
var _beam: SpotLight3D
var _steps := 0.0


static func _f(key: String) -> float:
	return float(Config.value("d22_guard", key))


func setup(p: D22Stealth, i: int, round_: Array) -> void:
	play = p
	ground = p.hall.ground
	number = i
	_round = round_
	name = "Guard%d" % (i + 1)
	rig = _man(i)
	add_child(rig)
	D20Capture._give_pistol(rig)
	D21Moves.give(rig)
	var c := D20Capture.new()
	c._give(rig)
	c.free()
	_icon = Label3D.new()
	_icon.font_size = 90
	_icon.outline_size = 22
	_icon.pixel_size = 0.0042
	_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icon.no_depth_test = true
	_icon.position.y = 2.2
	_icon.visible = false
	add_child(_icon)
	_make_torch()
	reset()


## Light shirt, dark trousers: he stands out from the dark.
static func _man(i: int) -> D4Rig:
	var shirt: Color = (Config.value("d22_guard", "shirts") as Array)[i % (Config.value("d22_guard", "shirts") as Array).size()]
	var trousers := Color(0.05, 0.055, 0.075)
	var r := D4Rig.new()
	r.setup(HumanoidRig.Look.PLAYER, shirt, false, trousers)
	if D27Cast.one(r, "guards", i):  # Draft 27: a real body
		return r
	var skin := D18Shapes.material((Config.value("d19_mafia", "skins") as Array)[(i * 2 + 1) % 3], 0.8)
	for piece: MeshInstance3D in r._pieces:
		var m := piece.material_override as StandardMaterial3D
		if m and m.albedo_color.is_equal_approx(Config.value("humanoid", "skin_color")):
			piece.material_override = skin
	r.scale = Vector3.ONE * (1.0 + 0.02 * (i % 3))
	return r


func _make_torch() -> void:
	var t := torch(self)
	_torch = t[0]
	_beam = t[1]


## A torch before `who`: [the node, its light].
static func torch(who: Node3D) -> Array:
	var _torch := Node3D.new()
	_torch.position = Vector3(0.18, 1.28, -0.5)
	_torch.rotation_degrees.x = -9
	who.add_child(_torch)
	var _beam := SpotLight3D.new()
	_beam.spot_range = 13.0
	_beam.spot_angle = 13.0
	_beam.spot_angle_attenuation = 3.0
	_beam.spot_attenuation = 0.7
	_beam.light_color = Color(0.9, 0.95, 1.0)
	_beam.light_energy = _f("torch")
	_beam.shadow_enabled = not D19Detail.low()
	if Config.has_value("d22_guard", "torch_shadow"):  # (each shadow draws all people near it once more)
		_beam.distance_fade_enabled = true
		_beam.distance_fade_begin = 90.0
		_beam.distance_fade_shadow = _f("torch_shadow")
		_beam.distance_fade_length = 4.0
	_torch.add_child(_beam)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		var p: Array = []
		for k in 2:
			var a := TAU * (i + k) / 16.0
			var d := Vector3(cos(a), sin(a), 0)
			p.append([d * 0.02, d, 1.0])
			p.append([d * 0.72 + Vector3(0, 0, -5.0), d, 0.0])
		for j: int in [0, 1, 2, 2, 1, 3]:
			st.set_color(Color(1, 1, 1, p[j][2]))
			st.set_normal(p[j][1])
			st.add_vertex(p[j][0])
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/d22_shaft.gdshader")
	mat.set_shader_parameter("color", Color(0.85, 0.92, 1.0))
	mat.set_shader_parameter("strength", 0.35)
	mat.set_shader_parameter("soft", 1.2)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_torch.add_child(m)
	var bulb := MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = 0.03
	b.height = 0.06
	b.radial_segments = 8
	b.rings = 4
	bulb.mesh = b
	bulb.material_override = D18Shapes.material(Color(1, 1, 1), 0.5, 0.0, 6.0)
	_torch.add_child(bulb)
	return [_torch, _beam]


func reset() -> void:
	mode = Mode.ROUND
	held = false
	notice = 0.0
	_at = 0
	_way.clear()
	position = _round[0][0]
	_arrive()
	rotation.y = _base
	_icon.visible = false


func ahead() -> Vector3:
	return -basis.z


## How far he sees Player 1 there: far in the light, a third of it in the dark; near his torch as in the light.
func range_() -> float:
	var far := _f("sight")
	var lit := play.light
	if _torch.visible and ahead().dot((play.at - position).normalized()) > 0.96:
		lit = 1.0
	return far * lerpf(_f("dark_share"), 1.0, lit)


func in_sight() -> bool:
	var to := play.at - position
	to.y = 0.0
	var d := to.length()
	if d > range_():
		return false
	if ahead().dot(to / maxf(d, 0.01)) < cos(deg_to_rad(_f("angle") / 2.0)) and d > 0.8:
		return false
	return ground.sees(position, play.at, play.cover_needed())


func step(delta: float) -> void:
	if mode == Mode.DOWN or held:
		_torch.visible = false
		return
	_t += delta
	_torch.visible = mode in [Mode.GO, Mode.SEARCH] or play.hall.light_at(position) < 0.3
	if mode == Mode.SEEN:
		_face(_to(play.at), delta, 9.0)
		return
	_watch(delta)
	match mode:
		Mode.ROUND:
			if _way.is_empty():
				_face(_base + sin(_t * 1.0) * 0.4, delta, 2.5)
				_clip("watch")
				if _t > float(_round[_at][1]):
					_at = (_at + 1) % _round.size()
					_way = ground.way(position, _round[_at][0])
					if _way.is_empty():
						_arrive()
			elif _walk(delta, _f("walk"), "round"):
				_arrive()
		Mode.LOOK:
			_face(_to(_spot), delta, 5.0)
			_clip("alert")
			if _t > _f("think"):
				mode = Mode.GO
				_t = 0.0
				_way = ground.way(position, _spot)
		Mode.GO:
			if _way.is_empty() or _walk(delta, _f("walk"), "search") or position.distance_to(_spot) < 0.9:
				mode = Mode.SEARCH
				_t = 0.0
				_base = rotation.y
		Mode.SEARCH:
			_face(_base + sin(_t * 1.4) * 1.2, delta, 3.0)
			_clip("alert")
			if _t > _f("search"):
				mode = Mode.ROUND
				_t = 0.0
				_way = ground.way(position, _round[_at][0])


func _watch(delta: float) -> void:
	if play.can_be_seen() and in_sight():
		var k := clampf(position.distance_to(play.at) / range_(), 0.0, 1.0)
		notice = minf(notice + delta / lerpf(_f("near_seconds"), _f("far_seconds"), k) * (1.5 if play.running else 1.0), 1.0)
		if notice >= 1.0:
			mode = Mode.SEEN
			_clip("alert")
			_show("!", Color(1.0, 0.12, 0.08), 1.4)
			spotted.emit(self)
			return
		if notice > _f("suspect"):
			if mode in [Mode.ROUND, Mode.SEARCH]:
				puzzle(play.at)
			else:
				_spot = play.at
	else:
		notice = maxf(notice - delta * _f("forget"), 0.0)
	if notice > 0.05 or mode != Mode.ROUND:
		_show("?", Color(1.0, 0.9, 0.4).lerp(Color(1.0, 0.35, 0.1), notice), 0.6 + 0.6 * notice)
	else:
		_icon.visible = false


func puzzle(p: Vector3) -> void:
	if mode in [Mode.DOWN, Mode.SEEN] or held:
		return
	if mode in [Mode.ROUND, Mode.SEARCH]:
		AudioCues.play("choice_tick", 0.7)
	_spot = ground.push_out(p, 0.4)
	mode = Mode.LOOK
	_t = 0.0


func hear(p: Vector3, far: float) -> void:
	if position.distance_to(p) < far:
		puzzle(p)


func _show(text: String, color: Color, size: float) -> void:
	_icon.text = text
	_icon.modulate = color
	_icon.scale = Vector3.ONE * size
	_icon.visible = true


func put_down() -> void:
	mode = Mode.DOWN
	held = false
	_icon.visible = false
	_torch.visible = false
	rig.play("hg/asleep")


func _arrive() -> void:
	_t = 0.0
	_way.clear()
	var v: Vector3 = _round[_at][2]
	_base = atan2(-v.x, -v.z)


func _to(p: Vector3) -> float:
	var v := p - position
	return atan2(-v.x, -v.z) if v.length() > 0.1 else rotation.y


func _face(y: float, delta: float, speed: float) -> void:
	rotation.y = lerp_angle(rotation.y, y, 1.0 - exp(-speed * delta))


func _clip(clip: String, speed := 1.0) -> void:
	if rig.current() != "hg/" + clip:
		rig.play("hg/" + clip, speed)


func _walk(delta: float, speed: float, clip: String) -> bool:
	if _way.is_empty():
		return true
	var to := _way[0] - position
	to.y = 0.0
	if to.length() < speed * delta + 0.02:
		position = Vector3(_way[0].x, 0, _way[0].z)
		_way.pop_front()
		return _way.is_empty()
	_face(atan2(-to.x, -to.z), delta, 6.0)
	var turned := clampf(ahead().dot(to.normalized()), 0.1, 1.0)
	position += to.normalized() * speed * turned * delta
	_clip(clip, speed / float(D21Moves.PACE[clip]))
	_steps -= speed * turned * delta
	if _steps < 0.0:
		_steps = 0.75
		if position.distance_to(play.at) < 10.0:
			AudioCues.play("footstep", D22Walk._w("step_pitch") * randf_range(0.95, 1.05))
	return false
