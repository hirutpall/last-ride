class_name D35Flash
extends Node3D
## Draft 35: how SUPER SPRINT looks (D35Sprint), everything blue:
##   lightning   jagged streaks behind head, hands, back and feet (one draw; shaders/d35_bolt.gdshader): the only thing on LOW
##   afterimages a few standing copies of him, made once and used again and again (HIGH; shaders/d35_ghost.gdshader)
##   the picture its sides rush outwards and bend, a ring at the start; the middle stays clear (HIGH; shaders/d23_rush.gdshader)
## Numbers: [d35_flash].

const FROM := ["Head", "LeftHand", "RightHand", "Spine2", "LeftFoot", "RightFoot"]

var sprint: D35Sprint      # null: the flurry (D35Flurry) shines
var power := Callable()    # 0 .. 1
var rig: D4Rig
var _im := ImmediateMesh.new()
var _bolt: MeshInstance3D
var _bones: Array[int] = []
var _was: Array[Array] = [[], [], [], [], [], []]
var _tick := 0
var _tick_t := 0.0
var _screen: ColorRect
var _ring := 0.0
var _k := 0.0
var _ghosts: Array = []      # [node, sources, seconds left]
var _ghost_t := 0.0
var _next := 0
var _spray: CPUParticles3D
var _wet := 0.0


static func f(key: String) -> float:
	return float(Config.value("d35_flash", key))


func begin(s: D35Sprint) -> void:
	sprint = s
	make(s.walk.rig, s.much)


func make(r: D4Rig, how: Callable) -> void:
	rig = r
	power = how
	top_level = true
	global_transform = Transform3D.IDENTITY
	for b: String in FROM:
		_bones.append(rig.skeleton.find_bone(D4Rig.B + b))
	_bolt = MeshInstance3D.new()
	_bolt.mesh = _im
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.extra_cull_margin = 30.0
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d35_bolt.gdshader")
	_bolt.material_override = m
	add_child(_bolt)
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	_screen = ColorRect.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.visible = false
	var p := ShaderMaterial.new()
	p.shader = load("res://shaders/d23_rush.gdshader")
	p.set_shader_parameter("tint", Color(0.25, 0.55, 1.0, 1.0))
	p.set_shader_parameter("edges", 0.0)
	p.set_shader_parameter("clear", f("clear"))
	_screen.material = p
	layer.add_child(_screen)
	_spray = D23Place._puffs(int(f("spray")), 0.7, 0.3, Color(0.86, 0.93, 1.0, 0.5), 2.4)
	_spray.local_coords = false
	_spray.gravity = Vector3(0, -7, 0)
	_spray.emitting = false
	add_child(_spray)


## He breaks away: a ring through the picture, dust.
func burst() -> void:
	_ring = 1.0
	sprint._dust(true)


func splash(at: Vector3, big: float) -> void:
	_spray.global_position = at + Vector3.UP * 0.1
	_spray.direction = Vector3.UP
	_spray.initial_velocity_max = 3.0 * big
	_spray.emitting = true
	_wet = 0.25


func wake(at: Vector3, dir: Vector3) -> void:
	_spray.global_position = at - dir * 0.6 + Vector3.UP * 0.1
	_spray.direction = (Vector3.UP - dir * 0.6).normalized()
	_spray.initial_velocity_max = 5.0
	_spray.emitting = true
	_wet = 0.12


func _process(delta: float) -> void:
	if rig == null or not is_instance_valid(rig):
		return
	_wet -= delta
	if _wet <= 0.0 and _spray.emitting:
		_spray.emitting = false
	var to: float = power.call()
	if sprint and sprint.on and sprint.mode == D35Sprint.M.WALL:
		to = maxf(to, 0.5)
	_k = move_toward(_k, to, delta * 4.0)
	_ring = move_toward(_ring, 0.0, delta * 2.2)
	_step_screen()
	_step_ghosts(delta)
	_step_bolts(delta)


func _step_screen() -> void:
	var yes := not D19Detail.low() and (_k > 0.02 or _ring > 0.01)
	_screen.visible = yes
	if not yes:
		return
	var m := _screen.material as ShaderMaterial
	m.set_shader_parameter("strength", _k * f("blur") + _ring * 0.05)
	m.set_shader_parameter("streaks", maxf(_k - 0.2, 0.0) * f("lines"))
	m.set_shader_parameter("warp", _k * f("warp") + _ring * 0.05)
	m.set_shader_parameter("ripple", _ring)
	m.set_shader_parameter("ripple_power", f("ripple"))


# --- the afterimages ---------------------------------------------------------------------------------------------------------------

func _make_ghosts() -> void:
	for i in int(f("ghosts")):
		var from: Array = rig._pieces.filter(func(p: Variant) -> bool: return is_instance_valid(p) and p.layers != 0 and p.is_visible_in_tree())
		var g := D20Trail.copy(rig)
		add_child(g)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/d35_ghost.gdshader")
		var srcs: Array = []
		var n := 0
		for c: Node in g.get_children():
			if c is Skeleton3D:
				srcs.append([c, rig.skeleton])
			else:
				srcs.append([c, from[n]])
				n += 1
		for c: Node in g.find_children("*", "MeshInstance3D", true, false):
			(c as MeshInstance3D).material_override = m
		g.visible = false
		_ghosts.append([g, srcs, 0.0, m])


func _step_ghosts(delta: float) -> void:
	for e: Array in _ghosts:
		if e[2] > 0.0:
			e[2] -= delta
			(e[3] as ShaderMaterial).set_shader_parameter("power", maxf(e[2] / f("ghost_time"), 0.0) * f("ghost"))
			(e[0] as Node3D).visible = e[2] > 0.0
	if D19Detail.low() or _k < 0.15 or not rig.visible:
		return
	if _ghosts.is_empty():
		_make_ghosts()
	_ghost_t -= delta
	if _ghost_t > 0.0 or _ghosts.is_empty():
		return
	_ghost_t = f("ghost_time") / _ghosts.size()
	var e: Array = _ghosts[_next]
	_next = (_next + 1) % _ghosts.size()
	for s: Array in e[1]:
		if not is_instance_valid(s[1]):
			continue
		(s[0] as Node3D).global_transform = (s[1] as Node3D).global_transform
		if s[0] is Skeleton3D:
			for i in rig.skeleton.get_bone_count():
				s[0].set_bone_pose(i, rig.skeleton.get_bone_pose(i))
	e[2] = f("ghost_time")


# --- the lightning -------------------------------------------------------------------------------------------------------------------

func _step_bolts(delta: float) -> void:
	_im.clear_surfaces()
	if _k <= 0.01 or not rig.visible:
		for l in _was:
			l.clear()
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_tick_t -= delta
	if _tick_t <= 0.0:
		_tick_t = 0.045
		_tick += 1
	var eye := cam.global_position
	var sk := rig.skeleton
	var long := lerpf(1.0, f("long"), _k)
	var begun := false
	for i in FROM.size():
		if _bones[i] < 0:
			continue
		var l := _was[i]
		var p := sk.global_transform * sk.get_bone_global_pose(_bones[i]).origin
		if not l.is_empty() and p.distance_to(l[-1]) > 12.0:
			l.clear()
		if l.size() > 1 and (l[-1] as Vector3).distance_to(l[-2]) < 0.42:
			l[-1] = p
		else:
			while not l.is_empty() and p.distance_to(l[-1]) > 0.9 and l.size() < 60:      # (at 45 m/s a frame is most of a metre)
				l.append((l[-1] as Vector3).move_toward(p, 0.45))
			l.append(p)
		var all := 0.0
		for n in range(l.size() - 1, 0, -1):
			all += (l[n] as Vector3).distance_to(l[n - 1])
			if all > long:
				l.assign(l.slice(n - 1))
				break
		if l.size() < 3:
			continue
		if not begun:
			_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			begun = true
		var pts: Array[Vector3] = []
		var count := l.size()
		for n in count:
			var j := Vector3(_r(i, n, 1), _r(i, n, 2), _r(i, n, 3)) * f("jag") * minf(float(count - 1 - n) * 0.35, 1.0)
			pts.append(l[n] + j)
		_band(pts, eye, f("glow_wide"), 0.0, 0.8 * _k)
		_band(pts, eye, f("line_wide"), 1.0, _k)
		if not D19Detail.low() and (_tick + i) % 3 == 0:      # a short branch
			var n := 1 + absi(hash(Vector2i(i, _tick))) % (count - 2)
			var a := pts[n]
			var o := Vector3(_r(i, n, 7), _r(i, n, 8), _r(i, n, 9))
			_band([a, a + o * 0.35 + Vector3.UP * 0.05, a + o * 0.55 + Vector3(_r(i, n, 4), _r(i, n, 5), _r(i, n, 6)) * 0.25], eye, f("line_wide") * 0.7, 1.0, _k)
	if begun:
		_im.surface_end()


func _r(i: int, n: int, w: int) -> float:
	return float(absi(hash(Vector4i(i, n, w, _tick))) % 2000) / 1000.0 - 1.0


func _band(pts: Array, eye: Vector3, wide: float, core: float, much: float) -> void:
	var a0 := Vector3.ZERO
	var b0 := Vector3.ZERO
	var y0 := 0.0
	for n in pts.size():
		var q: Vector3 = pts[n]
		var way: Vector3 = pts[mini(n + 1, pts.size() - 1)] - pts[maxi(n - 1, 0)]
		var side := way.cross(eye - q)
		side = side.normalized() * wide / 2 if side.length() > 0.0001 else Vector3.UP * wide / 2
		var y := float(n) / (pts.size() - 1) * much
		if n > 0:
			for e: Array in [[a0, 0.0, y0], [q + side, 0.0, y], [q - side, 1.0, y], [a0, 0.0, y0], [q - side, 1.0, y], [b0, 1.0, y0]]:
				_im.surface_set_color(Color(1, 1, 1, e[2]))
				_im.surface_set_uv(Vector2(e[1], core))
				_im.surface_add_vertex(e[0])
		a0 = q + side
		b0 = q - side
		y0 = y
