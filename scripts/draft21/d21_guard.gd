class_name D21Guard
extends Node3D
## Draft 21: a man in black in the hangar ([d21_guards]). He walks his round, looks, hears.
##   ROUND   from point to point, a look at each
##   LOOK    "?": he turns to what he noticed      GO  he walks there      SEARCH  he looks about
##   CHASE   the big door is open: he runs at Player 1
##   DOWN    he sleeps on the floor
## `notice` 0 .. 1 grows while he sees Player 1; at `suspect` he comes to look, at 1 he has him
## (`spotted`). What he sees is drawn on the floor (_draw_sight).

signal spotted(guard: D21Guard)
signal puzzled(guard: D21Guard)

enum Mode { ROUND, LOOK, GO, SEARCH, CHASE, DOWN, STILL }

var hangar: D21Hangar
var place: D21Place
var rig: D4Rig
var number := 0
var has_key := false
var mode := Mode.ROUND
var notice := 0.0
var careful := false  # he has found somebody on the floor
var held := false  # Player 1 has him by the neck

var _round: Array = []  # [place, seconds, look towards]
var _at := 0
var _way: Array[Vector3] = []
var _t := 0.0
var _spot := Vector3.ZERO
var _base := 0.0  # where he looks at a stop
var _sight: MeshInstance3D
var _sight_mat: StandardMaterial3D
var _skip := 0
var _icon: Label3D
var _known: Array = []  # bodies he has seen
var _key: Label3D
var _steps := 0.0
var _chair := false  # (the first guard) he has seen the empty chair
var _swing := 1.3


static func _f(key: String) -> float:
	return float(Config.value("d21_guards", key))


func setup(h: D21Hangar, i: int, round_: Array, key: bool) -> void:
	hangar = h
	place = h.place
	number = i
	has_key = key
	_round = round_
	name = "Guard%d" % (i + 1)
	rig = D20Capture.hitman(i)
	add_child(rig)
	D20Capture._give_pistol(rig)
	D21Moves.give(rig)
	h._give_cap(rig)
	_sight = MeshInstance3D.new()
	_sight.mesh = ImmediateMesh.new()
	_sight_mat = StandardMaterial3D.new()
	_sight_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sight_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sight_mat.vertex_color_use_as_albedo = true
	_sight_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sight.material_override = _sight_mat
	_sight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sight.top_level = true
	add_child(_sight)
	_icon = _label(110, 2.35)
	if key:
		_key = _label(46, 2.05)
		_key.text = str(Config.value("d21_guards", "key_text"))
		_key.modulate = Color(1.0, 0.82, 0.25)
	reset()


func _label(size: int, up: float) -> Label3D:
	var l := Label3D.new()
	l.font_size = size
	l.outline_size = size / 4
	l.pixel_size = 0.0045
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 6
	l.outline_render_priority = 5
	l.position.y = up
	add_child(l)
	return l


## At the start of his round. (Who is down stays down: D21Hangar.retry.)
func reset(start := 0) -> void:
	if mode == Mode.DOWN:
		return
	held = false
	notice = 0.0
	D28Meter.hide_on(self)
	_known.clear()
	_chair = false
	careful = false
	_at = start % _round.size()
	position = _round[_at][0]
	mode = Mode.ROUND
	_t = 0.0
	_way.clear()
	_arrive()
	rotation.y = _base


## Another round (D21Hangar: after the cage is open nobody stares into it).
func new_round(r: Array) -> void:
	_round = r
	_at = 0
	if mode == Mode.ROUND:
		_back_to_round()


func eyes() -> Vector3:
	return position + Vector3.UP * 1.65


func ahead() -> Vector3:
	return -basis.z


func range_() -> float:
	return _f("sight") * (_f("careful_more") if careful else 1.0)


## Could he see something `p` that is as high as `high`?
func in_sight(p: Vector3, high: float) -> bool:
	var to := p - position
	to.y = 0.0
	var d := to.length()
	if d > range_():
		return false
	if d > 0.9 and ahead().dot(to / d) < cos(deg_to_rad(_f("angle") / 2.0)):
		return false
	if d <= 0.9 and ahead().dot(to / maxf(d, 0.01)) < 0.1:
		return false
	return place.sees(position, p, high)


func step(delta: float) -> void:
	if mode == Mode.DOWN or held:
		return
	_t += delta
	if mode != Mode.CHASE and mode != Mode.STILL:
		_watch(delta)
	match mode:
		Mode.ROUND:
			if _way.is_empty():
				var swing := sin(_t * 1.1) * deg_to_rad(_f("look_about"))
				_face(_base + swing, delta, 3.0)
				_play("watch")
				if _t > float(_round[_at][1]):
					_at = (_at + 1) % _round.size()
					_way = place.way(position, _round[_at][0])
					if _way.is_empty():
						_arrive()
			elif _walk(delta, _f("walk"), "round"):
				_arrive()
		Mode.LOOK:
			_face(_to(_spot), delta, 5.0)
			_play("alert")
			if _t > _f("think"):
				mode = Mode.GO
				_t = 0.0
				_way = place.way(position, _spot)
		Mode.GO:
			if _way.is_empty() or _walk(delta, _f("walk") * 1.15, "search") or position.distance_to(_spot) < 1.0:
				mode = Mode.SEARCH
				_t = 0.0
				_base = rotation.y
		Mode.SEARCH:
			_face(_base + sin(_t * 1.5) * _swing, delta, 3.5)
			_play("alert")
			if _t > _f("search"):
				_back_to_round()
		Mode.CHASE:
			_spot = hangar.at
			if _t < _f("react"):  # he must understand it first
				_face(_to(_spot), delta, 6.0)
				_play("alert")
				return
			if Engine.get_physics_frames() % 12 == number % 12 or _way.is_empty():
				_way = place.way(position, _spot)
			_walk(delta, _f("chase"), "run")
	_step_sight()


func _back_to_round() -> void:
	mode = Mode.ROUND
	_t = 0.0
	notice = 0.0
	_way = place.way(position, _round[_at][0])
	if _way.is_empty():
		_arrive()


func _arrive() -> void:
	_t = 0.0
	_way.clear()
	_base = _yaw(_round[_at][2])


static func _yaw(v: Vector3) -> float:
	return atan2(-v.x, -v.z)


func _to(p: Vector3) -> float:
	return _yaw(p - position) if position.distance_to(p) > 0.1 else rotation.y


func _face(y: float, delta: float, speed: float) -> void:
	rotation.y = lerp_angle(rotation.y, y, 1.0 - exp(-speed * delta))


func _play(clip: String) -> void:
	if rig.current() != "hg/" + clip:
		rig.play("hg/" + clip)


## One step on the way; true: he is there.
func _walk(delta: float, speed: float, clip: String) -> bool:
	if _way.is_empty():
		return true
	var to := _way[0] - position
	to.y = 0.0
	if to.length() < speed * delta + 0.02:
		position = Vector3(_way[0].x, 0, _way[0].z)
		_way.pop_front()
		return _way.is_empty()
	_face(_yaw(to), delta, 7.0)
	# He turns first, then goes.
	var turned := clampf(ahead().dot(to.normalized()), 0.15, 1.0)
	position += to.normalized() * speed * turned * delta
	if rig.current() != "hg/" + clip:
		rig.play("hg/" + clip, speed / float(D21Moves.PACE[clip]))
	_steps -= speed * turned * delta
	if _steps < 0.0:
		_steps = 0.75
		hangar.sound_at("footstep", position, 0.8, 9.0)
	return false


# --- what he notices ----------------------------------------------------------------------------------------

func _watch(delta: float) -> void:
	var seen := hangar.can_be_seen() and in_sight(hangar.at, hangar.cover_needed())
	if seen:
		var d := position.distance_to(hangar.at)
		var k := clampf((d - 2.0) / maxf(range_() - 2.0, 0.1), 0.0, 1.0)
		var secs := lerpf(_f("near_seconds"), _f("far_seconds"), k) * (1.0 if not hangar.running else 0.6)
		notice = minf(notice + delta / secs, 1.0)
		if notice >= 1.0:
			_show("!", Color(1.0, 0.12, 0.08))
			spotted.emit(self)
			return
		if notice > _f("suspect") and mode in [Mode.ROUND, Mode.SEARCH]:
			puzzle(hangar.at)
		elif mode in [Mode.LOOK, Mode.GO]:
			_spot = hangar.at
	else:
		notice = maxf(notice - delta * _f("forget"), 0.0)
	for g: D21Guard in hangar.guards:  # somebody on the floor
		if g.mode == Mode.DOWN and not _known.has(g) and in_sight(g.position, 0.6):
			_known.append(g)
			careful = true
			puzzle(g.position + (position - g.position).normalized() * 0.9)
	if number == 0 and not _chair and hangar.can_be_seen() and mode == Mode.ROUND and in_sight(D21Place.CHAIR, 0.9):
		_chair = true  # nobody on the chair: he goes there, his back to the hall
		puzzle(D21Place.CHAIR + Vector3(1.1, 0, 0))
		_swing = 0.35
	if notice > 0.05 or mode in [Mode.LOOK, Mode.GO, Mode.SEARCH]:
		D28Meter.show_on(self, notice, 2.35)
		_show("?", Color(1.0, 0.85, 0.2).lerp(Color(1.0, 0.3, 0.1), notice))
		_icon.scale = Vector3.ONE * (0.6 + 0.6 * maxf(notice, 0.45))
	else:
		_icon.visible = false
		D28Meter.show_on(self, 0.0, 2.35)


func puzzle(at: Vector3) -> void:
	if mode in [Mode.DOWN, Mode.CHASE, Mode.STILL] or held:
		return
	if mode == Mode.ROUND or mode == Mode.SEARCH:
		AudioCues.play("choice_tick", 0.7)
		puzzled.emit(self)
	_swing = 1.3
	_spot = place.push_out(at, 0.4)
	mode = Mode.LOOK
	_t = 0.0


func hear(at: Vector3, far: float) -> void:
	if position.distance_to(at) <= far:
		puzzle(at)


func _show(text: String, color: Color) -> void:
	_icon.text = text
	_icon.modulate = color
	_icon.visible = true
	if text == "!":
		_icon.scale = Vector3.ONE * 1.5


func chase() -> void:
	if mode == Mode.DOWN:
		return
	mode = Mode.CHASE
	_t = 0.0
	hide_sight()
	_way.clear()
	_show("!", Color(1.0, 0.12, 0.08))


func aim(at: Vector3) -> void:
	if mode == Mode.DOWN:
		return
	mode = Mode.STILL
	rotation.y = _to(at)
	rig.play("cap/aim", 1.0, 0.0)
	hide_sight()


func put_down() -> void:
	D28Meter.hide_on(self)
	mode = Mode.DOWN
	held = false
	_icon.visible = false
	if _key:
		_key.visible = false
	hide_sight()


func hide_sight() -> void:
	(_sight.mesh as ImmediateMesh).clear_surfaces()


# --- the light on the floor ------------------------------------------------------------------------------------

func _step_sight() -> void:
	_skip -= 1
	if _skip > 0:
		return
	_skip = 2 if not D19Detail.low() else 3
	var m := _sight.mesh as ImmediateMesh
	m.clear_surfaces()
	if mode == Mode.CHASE:
		return
	var color: Color = Config.value("d21_guards", "sight_color")
	color = color.lerp(Config.value("d21_guards", "sight_red"), notice if notice > 0.05 else (0.35 if mode != Mode.ROUND else 0.0))
	var clear_ := Color(color, 0.0)
	var n := int(_f("sight_parts_low" if D19Detail.low() else "sight_parts"))
	var half := deg_to_rad(_f("angle") / 2.0)
	var from := position
	var far := range_()
	var last := Vector3.ZERO
	var last_k := 0.0
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n + 1:
		var way := ahead().rotated(Vector3.UP, lerpf(-half, half, i / float(n)))
		var end := from + way * far
		var k := place.reach(from, end, hangar.cover_needed())
		end = from + way * far * k
		end.x = clampf(end.x, -D21Place.HALF.x, D21Place.HALF.x)
		end.z = clampf(end.z, -D21Place.HALF.y, D21Place.HALF.y)
		if i > 0:
			for v: Array in [[from, color], [last, color.lerp(clear_, last_k * 0.8)], [end, color.lerp(clear_, k * 0.8)]]:
				m.surface_set_color(v[1])
				m.surface_add_vertex(hangar.global_transform * ((v[0] as Vector3) + Vector3.UP * 0.035))
		last = end
		last_k = k
	m.surface_end()
