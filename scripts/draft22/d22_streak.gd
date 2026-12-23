class_name D22Streak
extends MeshInstance3D
## Draft 22: light trails behind him at full speed and in the parkour moves: from the head (hardly
## to be seen), both upper arms and both feet. Each is a clear band like running water that bends and blurs what is behind it, with a
## super thin glowing line (navy blue) in it (shaders/d22_streak.gdshader). One draw. Numbers: [d22_streak].

const FROM := ["Head", "LeftArm", "RightArm", "LeftFoot", "RightFoot"]

var rig: D4Rig
var wanted: Callable  # -> bool: now?
var step := 0.16   # a new place every so many metres
var bright := 1.0  # times [d22_streak] light and glow
var strength := 0.0
var _im := ImmediateMesh.new()
var _bones: Array[int] = []
var _was: Array[Array] = [[], [], [], [], []]  # per ribbon: [place, time], the newest last


## For any figure: D22Walk (full speed, parkour moves), D20Rage (while the Rage lasts).
static func on(parent: Node, r: D4Rig, when: Callable, bright_ := 1.0, step_ := 0.16) -> D22Streak:
	var s := D22Streak.new()
	s.rig = r
	s.wanted = when
	s.bright = bright_
	s.step = step_
	parent.add_child(s)
	return s


static func _k(key: String) -> float:
	return float(Config.value("d22_streak", key))


func _ready() -> void:
	mesh = _im
	top_level = true
	global_transform = Transform3D.IDENTITY  # (the places are the world's, not his)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 20.0
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d22_streak.gdshader")
	m.set_shader_parameter("colour", Color.html(str(Config.value("d22_streak", "colour"))))
	m.set_shader_parameter("line", _k("line") / _k("width"))
	for k: String in ["light", "glow", "warp", "smear", "blur", "liquid"]:
		m.set_shader_parameter(k, _k(k) * (bright if k in ["light", "glow"] else 1.0))
	material_override = m
	for b: String in FROM:
		_bones.append(rig.skeleton.find_bone(D19Moves.B + b))


## How long streak `i` is just now (s): it shoots out of the body and snaps back, again and again,
## each a little out of step.
func _reach(i: int, now: float) -> float:
	var k := fposmod(now / _k("pulse") + i * 0.37, 1.0)
	var out_ := 1.0 - pow(1.0 - k / 0.6, 3.0) if k < 0.6 else 1.0 - pow((k - 0.6) / 0.4, 2.0)
	return _k("seconds") * lerpf(_k("shortest"), 1.0, out_)


func clear() -> void:
	for l: Array in _was:
		l.clear()
	strength = 0.0


func _process(delta: float) -> void:
	if not bool(Config.value("d22_streak", "enabled")):
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(rig):
		return
	var yes: bool = wanted.call()
	strength = move_toward(strength, 1.0 if yes else 0.0, delta * (6.0 if yes else 3.0))
	_im.clear_surfaces()
	if strength <= 0.0:
		if not _was[0].is_empty():
			clear()
		return
	var now := Time.get_ticks_msec() / 1000.0
	var long := _k("seconds")
	var sk := rig.skeleton
	var eye := cam.global_position
	var begun := false
	for i in FROM.size():
		if _bones[i] < 0:
			continue
		var l := _was[i]
		var p := (sk.global_transform * sk.get_bone_global_pose(_bones[i])) * (Vector3(0, 0.12, 0) if i == 0 else Vector3.ZERO)
		if i in [1, 2]:  # from the shoulder a part of the way to the elbow
			var elbow := sk.find_bone(D19Moves.B + ("LeftForeArm" if i == 1 else "RightForeArm"))
			p = p.lerp((sk.global_transform * sk.get_bone_global_pose(elbow)).origin, _k("arm_at"))
		if not l.is_empty() and p.distance_to(l[-1][0]) > 3.0:
			l.clear()  # put somewhere else
		# (A new place only every `step`: the last one goes along with him.)
		if l.size() > 1 and (l[-1][0] as Vector3).distance_to(l[-2][0]) < step:
			l[-1] = [p, now]
		else:
			l.append([p, now])
		while l.size() > 2 and now - float(l[0][1]) > long:
			l.pop_front()
		if l.size() < 3:
			continue
		if not begun:
			_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			begun = true
		var wide := _k("width")
		var much := strength * (_k("head") if i == 0 else 1.0)
		var pts: Array[Vector3] = []
		for n in l.size():  # smoothed
			pts.append((l[maxi(n - 1, 0)][0] + l[n][0] * 2.0 + l[mini(n + 1, l.size() - 1)][0]) / 4.0)
		var reach := _reach(i, now)
		var a0 := Vector3.ZERO
		var b0 := Vector3.ZERO
		var d0 := Vector3.ZERO
		var y0 := 0.0
		for n in l.size():
			var q := pts[n]
			var dir := pts[mini(n + 1, l.size() - 1)] - pts[maxi(n - 1, 0)]
			var side := dir.cross(eye - q)
			side = side.normalized() if side.length() > 0.0001 else Vector3.UP
			var young := clampf(1.0 - (now - float(l[n][1])) / reach, 0.0, 1.0)
			side *= wide * (0.4 + 0.6 * young) / 2.0
			dir = dir.normalized() if dir.length() > 0.0001 else Vector3.UP
			if n > 0:
				for v: Array in [[a0, 0.0, y0, d0], [q + side, 0.0, young, dir], [q - side, 1.0, young, dir], [a0, 0.0, y0, d0], [q - side, 1.0, young, dir], [b0, 1.0, y0, d0]]:
					_im.surface_set_color(Color(1, 1, 1, much))
					_im.surface_set_normal(v[3])
					_im.surface_set_uv(Vector2(v[1], v[2]))
					_im.surface_add_vertex(v[0])
			a0 = q + side
			b0 = q - side
			d0 = dir
			y0 = young
	if begun:
		_im.surface_end()
