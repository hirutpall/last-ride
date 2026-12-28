class_name D22Cover
extends Node
## Draft 22, step 3: cover (docs/draft22/DRAFT22_COVER_SHOOTOUT.md). One button (Q): near a wall,
## column, crate, table or jeep he snaps to it; the stick moves him along it, holding on at a
## corner takes him round it; with other cover in view (a glass shield over it) the button sends him there
## bent low; the stick away from it lets go. D22Walk calls step(), eye() and side().
## Numbers: [d22_cover].

const OFF := 0.36   # from his middle to the wall
var _lean := 0.0    # how much nearer his body is drawn

var walk: D22Walk
var on := false
var normal := Vector3.ZERO  # away from the cover
var tall := false
var high := 1.1     # of the thing he is behind (m)
var edge := 0       # -1 / 1: he is at an end of it and looks round there
var target := {}    # the next cover: {at, normal}

var _along := 1.0   # which way he looks along it
var _push := 0.0
var _pull := 0.0
var _speed := 0.0
var _press := 0.0   # just snapped: the stick must be let go or turned before it lets go of the cover
var _button: TouchButton
var _text: Label
var _mark: ColorRect
var _glass := ShaderMaterial.new()
var _seen_mark := 0.0
var _tap_t := -1.0          # Draft 28: seconds since the stick was pushed (-1: it rests)
var _tap_way := Vector3.ZERO
static var _palm: AudioStreamWAV


## Draft 28 ([d28_cover]): a tap towards the next cover, leaning out at a corner, the slap on the wall.
static func more() -> bool:
	return Config.has_value("d28_cover", "enabled") and bool(Config.value("d28_cover", "enabled"))


static func _m(key: String) -> float:
	return float(Config.value("d28_cover", key))


## How far his body reaches from its middle towards a wall with the normal `n` in the present
## pose (m). `arms`: the hands and forearms count as well.
const BODY := {"LeftArm": 0.075, "RightArm": 0.075, "Head": 0.12, "Spine2": 0.11, "Hips": 0.115, "LeftLeg": 0.065, "RightLeg": 0.065, "LeftFoot": 0.05, "RightFoot": 0.05, "LeftToeBase": 0.05, "RightToeBase": 0.05}
const ARMS := {"LeftForeArm": 0.045, "RightForeArm": 0.045, "LeftHand": 0.05, "RightHand": 0.05}

static func reach(rig: D4Rig, n: Vector3, arms := true) -> float:
	var sk := rig.skeleton
	var most := 0.0
	for part: Dictionary in ([BODY, ARMS] if arms else [BODY]):
		for b: String in part:
			var p := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(D4Rig.B + b)).origin
			most = maxf(most, float(part[b]) - (p - rig.global_position).dot(n))
	return most


## How far he has to go to the wall that is `off` from his middle, so that he leans on it.
static func lean(rig: D4Rig, n: Vector3, off: float, arms := true) -> float:
	return clampf(off - reach(rig, n, arms) - _k("gap"), -0.3, 0.24) if bool(Config.value("d22_cover", "lean")) else 0.0


static func _k(key: String) -> float:
	return float(Config.value("d22_cover", key))


func begin(w: D22Walk) -> void:
	walk = w
	if not bool(Config.value("d22_cover", "enabled")):
		return
	_button = walk._button(str(Config.value("d22_cover", "text_in")), 140.0, Color(0.72, 0.55, 0.12), Vector2(-420, -370), press)
	_text = _button.find_children("*", "Label", true, false)[0]
	_mark = ColorRect.new()
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.visible = false
	_glass.shader = load("res://shaders/d22_shield.gdshader")
	for k: String in ["glow", "warp", "clear"]:
		_glass.set_shader_parameter(k, _k("shield_" + k))
	_mark.material = _glass
	walk.ui.add_child(_mark)


## The way along the cover to the right of who looks at it.
func right() -> Vector3:
	return Vector3.UP.cross(normal)


# --- finding cover ------------------------------------------------------------------------------------------------

## The nearest face of something high enough round him: {at, normal, tall}.
func _near() -> Dictionary:
	var best := {}
	var least := INF
	for i in 16:
		var d := walk.facing.rotated(Vector3.UP, TAU * i / 16.0)
		var h := walk._ray(walk.at + Vector3.UP * 0.6, walk.at + Vector3.UP * 0.6 + d * _k("snap_fast" if walk.running else "snap"))
		if h.is_empty() or absf(h["normal"].y) > 0.2:
			continue
		var far: float = walk.at.distance_to(h["position"]) * (1.35 - 0.35 * d.dot(walk.facing))  # (rather before him)
		if far < least:
			var c := _stand(h["position"], h["normal"])
			if not c.is_empty():
				least = far
				best = c
	return best


func _stand(p: Vector3, n: Vector3) -> Dictionary:
	n = Vector3(n.x, 0, n.z).normalized()
	var spot := Vector3(p.x, walk.at.y, p.z) + n * OFF
	var y := walk._floor(spot, 0.6, 0.9)
	if y == -INF:
		return {}
	spot.y = y
	if not walk._fits(spot + n * 0.02):
		return {}
	return {"at": spot, "normal": n, "tall": _is_tall(spot, n)}


func _is_tall(p: Vector3, n: Vector3) -> bool:
	return not walk._ray(p + Vector3.UP * 1.45, p + Vector3.UP * 1.45 - n * (OFF + 0.35)).is_empty()


func _measure(p: Vector3, n: Vector3) -> void:
	tall = _is_tall(p, n)
	if not tall:
		var y := walk._floor(p - n * (OFF + 0.2), 1.5, 0.3)
		if y > p.y + 0.3:
			high = move_toward(high, y - p.y, 0.4)


## Is there still something to lean on at `p`?
func _wall(p: Vector3) -> Dictionary:
	for q: float in [0.0, 0.1, -0.1]:  # (three: between two crates is a thin gap)
		var a := p + Vector3.UP * 0.6 + right() * q
		var h := walk._ray(a + normal * 0.1, a - normal * (OFF + 0.3))
		if not h.is_empty() and (h["normal"] as Vector3).dot(normal) > 0.9:
			return h
	return {}


## Called a few times a second: the best cover he could run to, where the camera looks.
func look_out() -> void:
	if _button == null:
		return
	target = _find_target()
	var near := on or not _near().is_empty()
	_button.modulate.a = 1.0 if near or not target.is_empty() else 0.3
	_text.text = str(Config.value("d22_cover", "text_go" if on and not target.is_empty() else "text_out" if on else "text_in"))


func _find_target(tapped := Vector3.ZERO) -> Dictionary:
	var l := walk.level()
	# Where the stick points, else where the camera looks.
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, walk.yaw)
	var wish := walk._wish()
	if tapped != Vector3.ZERO:
		ahead = tapped
	elif on and wish.length() > 0.6:
		ahead = wish.normalized()
	var far := _k("dash") if tapped == Vector3.ZERO else _m("tap_far")
	var list: Array = []
	var seen := {}
	var c := Vector2i(floori(walk.at.x / 8.0), floori(walk.at.z / 8.0))
	for x in range(-1, 2):
		for z in range(-1, 2):
			for e: Array in walk.palace.covers[l].get(c + Vector2i(x, z), []):
				var r: Rect2 = e[0]
				if seen.has(r):
					continue
				seen[r] = true
				# The face that looks at him, the place on it nearest to where he looks.
				var m := r.get_center()
				var to := Vector2(walk.at.x, walk.at.z) - m
				var n := Vector3(signf(to.x), 0, 0) if absf(to.x) - r.size.x / 2 > absf(to.y) - r.size.y / 2 else Vector3(0, 0, signf(to.y))
				var w := Vector2(walk.at.x, walk.at.z) + Vector2(ahead.x, ahead.z) * to.length()
				var p := Vector3(clampf(w.x, r.position.x + 0.3, maxf(r.end.x - 0.3, r.position.x + 0.3)), l * D22Plan.STORY, clampf(w.y, r.position.y + 0.3, maxf(r.end.y - 0.3, r.position.y + 0.3)))
				if n.x != 0.0:
					p.x = m.x + n.x * (r.size.x / 2 + OFF)
				else:
					p.z = m.y + n.z * (r.size.y / 2 + OFF)
				var way := p - walk.at
				way.y = 0.0
				var d := way.length()
				if d < 1.6 or d > far or minf(r.size.x, r.size.y) > 40.0:
					continue
				var look := ahead.dot(way / d)
				if look < 0.8:
					continue
				list.append([d + (1.0 - look) * 30.0, p, n])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in list.slice(0, 4):
		var p: Vector3 = e[1]
		if not walk._fits(p + e[2] * 0.03) or walk._floor(p, 0.5, 0.5) == -INF:
			continue
		if not walk._ray(walk.at + Vector3.UP * 1.6, p + Vector3.UP * 1.3 + e[2] * 0.1).is_empty() and not walk._ray(walk.cam.position, p + Vector3.UP * 0.9 + e[2] * 0.1).is_empty():
			continue
		if _plan({"at": p, "normal": e[2]}).is_empty():
			continue
		var h := walk._ray(p + Vector3.UP * 0.6, p + Vector3.UP * 0.6 - e[2] * 0.8)
		if h.is_empty():
			continue
		return {"at": p, "normal": e[2]}
	return {}


## Draft 28: he taps the stick towards something near: the same wall behind a door or a gap, else another thing.
func _tapped(delta: float, wish: Vector3) -> bool:
	if wish.length() > 0.5:
		if _tap_t < 0.0:
			_tap_t = 0.0
		_tap_t += delta
		_tap_way = wish.normalized()
		return false
	var short := _tap_t > 0.0 and _tap_t < _m("tap_seconds") and wish.length() < 0.3
	if wish.length() < 0.3:
		_tap_t = -1.0
	if not short:
		return false
	var t := _over_the_gap(_tap_way)
	if t.is_empty():
		t = _find_target(_tap_way)
	if t.is_empty() or walk.at.distance_to(t["at"]) > _m("tap_far") + 0.5:
		return false
	target = t
	_run_to(t, true)
	return true


func _over_the_gap(d: Vector3) -> Dictionary:
	var v := d.dot(right())
	if absf(v) < 0.75:
		return {}
	var way := right() * signf(v)
	var gap := false
	for i in range(2, int(_m("tap_far") / 0.2) + 1):
		var p := walk.at + way * i * 0.2
		if _wall(p).is_empty():
			gap = true
		elif gap:
			p += way * 0.4
			if _wall(p).is_empty() or not walk._fits(p + normal * 0.03) or walk._floor(p, 0.4, 0.4) == -INF or not _straight(walk.at + normal * 0.06, p + normal * 0.06):
				return {}
			return {"at": p, "normal": normal}
	return {}


# --- in and out ------------------------------------------------------------------------------------------------------

func press() -> void:
	if walk.busy or walk.tame or _button == null:
		return
	if walk.gun and walk.gun.aiming:
		if walk.gun.shield and walk.gun.shield.guard:
			return
		await walk.gun.lowered()
	target = _find_target()
	if on:
		if target.is_empty():
			leave()
		else:
			await _run_to(target)
		return
	var c := _near()
	if not c.is_empty():
		await _snap(c)
	elif not target.is_empty():
		await _run_to(target)


func leave() -> void:
	on = false
	edge = 0


func _snap(c: Dictionary) -> void:
	walk.busy = true
	var d: float = walk.at.distance_to(c["at"])
	var hard := walk.running or walk._speed > 3.5
	_enter(c)
	walk.rig.anim.speed_scale = 1.0
	walk.rig.play("pk/sprint" if d > 1.1 else _clip(false), 1.6 if d > 1.1 else 1.0, 0.0)
	_turn(0.08)
	AudioCues.play("dash_whoosh", 1.25)
	await _throw_to(c["at"], clampf(d / _k("snap_speed"), 0.05, 0.22))
	_thud(hard)
	walk.busy = false


## Faster and faster until he hits it.
func _throw_to(to: Vector3, t: float) -> void:
	var from := walk.at
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(k: float) -> void:
		walk.at = from.lerp(to, k * k * 0.6 + k * 0.4)
		walk.rig.position = walk.at, 0.0, 1.0, t)
	await tw.finished


## His weight against it: a thud, the camera jolts, a ripple bends the picture.
func _thud(hard := false) -> void:
	if hard and more():      # Draft 28: his palm slaps it, the jacket is pushed together, dust
		if _palm == null:
			_palm = _slap()
		var a := AudioStreamPlayer.new()
		a.stream = _palm
		a.volume_db = _m("slap_db")
		a.pitch_scale = randf_range(0.94, 1.06)
		a.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		add_child(a)
		a.play()
		a.finished.connect(a.queue_free)
		if walk.limbs:
			walk.limbs.pressed = 1.0
		D28Puff.at(walk, walk.palace.to_global(walk.at - normal * (OFF - 0.06) + Vector3.UP * (1.3 if tall else 0.7)), normal, false, false)
	walk.rig.play(_clip(false), 1.0, 0.0)
	AudioCues.play("pk_land_heavy", 1.25)
	AudioCues.play("hit_cloth", 0.85)
	walk.jolt(_k("jolt"), _k("pinch"))
	var q := MeshInstance3D.new()
	var m := QuadMesh.new()
	m.size = Vector2.ONE * _k("snap_warp_size")
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/d22_snap.gdshader")
	s.set_shader_parameter("bend", _k("snap_warp"))
	m.material = s
	q.mesh = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.position = walk.at - normal * (OFF - 0.1) + Vector3.UP * (1.15 if tall else 0.65)
	walk.palace.add_child(q)
	var tw := q.create_tween()
	tw.tween_method(func(k: float) -> void: s.set_shader_parameter("t", k), 0.0, 1.0, _k("snap_warp_seconds"))
	tw.tween_callback(q.queue_free)


## A flat palm on stone: a very short crack and a dull knock under it. Made here.
static func _slap() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.14)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var soft := 0.0
	for i in n:
		var t := float(i) / rate
		soft = lerpf(soft, rng.randf_range(-1.0, 1.0), 0.55)
		var x := soft * exp(-t * 95.0) * 1.1 + sin(TAU * 170.0 * t) * exp(-t * 42.0) * 0.5
		data.encode_s16(i * 2, int(clampf(x, -1.0, 1.0) * 31000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	return s


func _enter(c: Dictionary) -> void:
	_tap_t = 9.0      # (a stick that is still held is no tap)
	on = true
	if walk.gun and walk.gun.watch.first and walk.gun.watch.shootout:
		walk.gun.watch.first.done("cover")
	normal = c["normal"]
	_measure(c["at"], normal)
	_along = 1.0 if right().dot(walk.facing) >= 0.0 else -1.0
	edge = 0
	_push = 0.0
	_pull = 0.0
	_speed = 0.0
	_press = 0.35


func _straight(a: Vector3, b: Vector3) -> bool:
	return walk._room(a, (b - a).normalized(), a.distance_to(b)) >= a.distance_to(b) - 0.2


## How he gets to the next cover: {way, over = the place behind his own low cover, or none}.
func _plan(t: Dictionary) -> Dictionary:
	var l := walk.level()
	var way: Array[Vector3] = []
	var from := walk.at
	if _straight(from + (normal * 0.06 if on else Vector3.ZERO), t["at"]):
		return {"way": [t["at"]]}
	# Straight over what he is behind; he need not go round it.
	if on and not tall and normal.dot(t["at"] - from) < 0.0:
		var d: Vector3 = (t["at"] - from).normalized()
		for deep in range(4, 14):
			var p := from + d * (OFF + deep * 0.2)
			if from.distance_to(p) > from.distance_to(t["at"]):
				break
			if walk._floor(p, 0.4, 0.4) > -INF and walk._fits(p) and walk._ray(from + Vector3.UP * (high + 0.3), p + Vector3.UP * (high + 0.3)).is_empty():
				if from.distance_to(t["at"]) < from.distance_to(p) + 0.5 or _straight(p, t["at"]):
					return {"way": [t["at"]], "over": p}
				break
	if true:
		var pts := walk.palace.routes.way(l, from, l, t["at"] + t["normal"] * 0.2)
		if pts.is_empty() or D22Routes.length(pts) > from.distance_to(t["at"]) * 2.0 + 2.5:
			return {}
		for i in range(1, pts.size()):
			var a: Vector3 = pts[i - 1][1] - (pts[i - 2][1] if i > 1 else from)
			var b: Vector3 = pts[i][1] - pts[i - 1][1]
			if a.normalized().dot(b.normalized()) < 0.99:
				way.append(pts[i - 1][1])
		way.append(t["at"])
	return {"way": way}


## At once and fast to the next cover: over his own low one, else straight, else round it.
func _run_to(t: Dictionary, bent := false) -> void:
	var plan := _plan(t)
	if plan.is_empty():
		return
	on = false
	walk.busy = true
	var quick := _m("tap_speed") if bent else _k("dash_speed")
	if walk.posture and bent:
		walk.posture.crouch = true      # (Draft 28: low, his back bent)
	AudioCues.play("dash_whoosh", 0.9)
	if plan.has("over"):
		var p: Vector3 = plan["over"]
		var go := p - walk.at
		walk._face(Vector3(go.x, 0, go.z).normalized())
		walk.rig.anim.speed_scale = 1.0
		walk.rig.play("pk/kong" if go.length() > 1.7 else "pk/vault", 1.0 / clampf(go.length() / _k("dash_speed"), 0.25, 0.5), 0.0)
		await walk._glide(p, clampf(go.length() / _k("dash_speed"), 0.25, 0.5), maxf(high - 0.5, 0.3))
	walk.rig.play(D35Moves.jog())
	walk.rig.anim.speed_scale = quick / D35Moves.jog_pace()
	for p: Vector3 in plan["way"]:
		var d := Vector3(p.x - walk.at.x, 0, p.z - walk.at.z)
		if d.length() < 0.05:
			continue
		walk._face(d.normalized())
		await walk._glide(Vector3(p.x, walk.at.y, p.z), d.length() / quick, 0.0)
	if walk.posture:
		walk.posture.crouch = false
	_enter(t)
	walk.rig.anim.speed_scale = 1.0
	_turn(0.08)
	_thud(true)
	walk.busy = false


# --- in cover ----------------------------------------------------------------------------------------------------------

func _clip(going: bool) -> String:
	if tall:  # his back to it: his left is `right()` of who looks at it, reversed
		return "pal/tall" + ("_go" if going else "") + ("" if _along > 0.0 else "_r")
	return D22Moves.cover_clip(high, going) + ("" if _along > 0.0 else "_r")


func _looks() -> Vector3:
	return normal if tall else right() * _along


func _turn(t: float) -> void:
	var d := _looks()
	var goal := atan2(-d.x, -d.z)
	walk.facing = right() * _along
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: walk.rig.rotation.y = lerp_angle(walk.rig.rotation.y, goal, k), 0.2, 1.0, t)


func step(delta: float, wish: Vector3) -> void:
	var h := _wall(walk.at)
	if h.is_empty():  # broken, or gone
		leave()
		return
	if more() and _tapped(delta, wish):
		return
	var r := right()
	var v := wish.dot(r)
	_press = maxf(_press - delta, 0.0) if wish.length() > 0.2 else 0.0
	# Away from it: he lets go.
	_pull = _pull + delta if wish.dot(normal) > 0.65 and _press == 0.0 else 0.0
	if _pull > _k("let_go"):
		leave()
		return
	var way := signf(v) if absf(v) > 0.3 else 0.0
	if way != 0.0:
		_along = way
	var go := way != 0.0
	edge = int(_along) if _wall(walk.at + r * _along * (_k("rim") + 0.04)).is_empty() else 0
	if go and _wall(walk.at + r * way * _k("rim")).is_empty():
		go = false
		_push += delta
		if _push > _k("round") and absf(v) > 0.8:
			_round(way)
			return
	elif go:
		var stop := walk._ray(walk.at + Vector3.UP * 0.6, walk.at + Vector3.UP * 0.6 + r * way * (OFF + 0.08))
		if not stop.is_empty() and absf(stop["normal"].y) < 0.2:  # an inner corner
			go = false
			_push += delta
			if _push > _k("round") * 0.6:
				var c := _stand(stop["position"], stop["normal"])
				_push = 0.0
				if not c.is_empty():
					_snap(c)
				return
		else:
			_push = 0.0
	else:
		_push = 0.0
	_speed = move_toward(_speed, _k("speed") * absf(v) if go else 0.0, delta * 12.0)
	var off: float = Vector2(walk.at.x - h["position"].x, walk.at.z - h["position"].z).length() - OFF
	walk.body.velocity = r * _along * _speed - normal * off * 8.0 + Vector3.DOWN * 1.5
	var was := walk.at
	walk.body.move_and_slide()
	if walk.at.y < was.y - 0.6:
		leave()
		return
	_measure(walk.at, normal)
	walk.running = false
	walk._speed = 0.0
	var clip := _clip(_speed > 0.15)
	var blind := walk.gun.blind_clip() if walk.gun else ""
	if blind != "":
		clip = blind
	if walk.rig.current() != clip:
		walk.rig.play(clip)
	walk.rig.anim.speed_scale = maxf(_speed / D22Moves.PACE["tall_go" if tall else "cover_go"], 0.5) if _speed > 0.15 else 1.0
	var d := _looks() if blind == "" else Vector3.FORWARD.rotated(Vector3.UP, walk.yaw)
	walk.facing = r * _along
	walk.rig.rotation.y = lerp_angle(walk.rig.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-12.0 * delta))
	walk.rig.position = walk.at


## Round an outer corner to the next side of the same thing.
func _round(way: float) -> void:
	_push = 0.0
	var t := right() * way
	var out := walk.at + t * (_k("rim") + 0.75)
	var q := out - normal * (OFF + 0.35) + Vector3.UP * 0.6
	var h := walk._ray(q, q - t * 1.4)
	if h.is_empty() or (h["normal"] as Vector3).dot(t) < 0.9:
		return
	var c := _stand(h["position"], h["normal"])
	if c.is_empty():
		return
	walk.busy = true
	var corner := Vector3(h["position"].x, walk.at.y, h["position"].z) + t * (OFF + 0.04)
	corner += normal * (walk.at - corner).dot(normal)
	walk.rig.play(_clip(true))
	walk._face(t)
	await walk._glide(corner, 0.2, 0.0)
	_enter(c)
	_along = way
	_turn(0.2)
	await walk._glide(c["at"], 0.25, 0.0)
	walk.busy = false


# --- for the camera and the screen ----------------------------------------------------------------------------------------

func eye() -> float:
	return walk._c("up") if tall else _k("eye")


## How far beside him the camera stands: out to the open side at an end, so that one sees round it.
func side() -> float:
	var see := right().dot(Vector3.RIGHT.rotated(Vector3.UP, walk.yaw))
	var s := signf(_along * see) if absf(see) > 0.3 else 1.0
	return s * (_k("peek") if edge != 0 else walk._c("side"))


## The shoulder right at the wall: only the body goes there, he himself stays where he is.
func _close(delta: float) -> void:
	if walk == null or walk.rig == null or walk.busy:
		_lean = 0.0
		return
	var at_it := on and not (walk.gun and walk.gun.aiming)
	if not at_it and _lean == 0.0:
		return
	_lean = lerpf(_lean, lean(walk.rig, normal, OFF) if at_it else 0.0, 1.0 - exp(-14.0 * delta))
	if not at_it and absf(_lean) < 0.004:
		_lean = 0.0
	walk.rig.position = walk.at - normal * _lean


## A shield of glass over the next cover: it bends what is behind it and glows a little.
func _process(delta: float) -> void:
	_close(delta)
	if _mark == null:
		return
	var yes := not target.is_empty() and not walk.busy
	_seen_mark = move_toward(_seen_mark, 1.0 if yes else 0.0, delta * 6.0)
	_mark.visible = _seen_mark > 0.0
	if target.is_empty() or not _mark.visible:
		return
	var p: Vector3 = target["at"] - target["normal"] * 0.3 + Vector3.UP * 1.45
	if walk.cam.is_position_behind(p):
		_mark.visible = false
		return
	var s := clampf(_k("shield_size") * 5.0 / maxf(walk.cam.position.distance_to(p), 1.0), 84.0, _k("shield_size") * 1.2)
	_mark.size = Vector2.ONE * s
	_mark.position = walk.cam.unproject_position(p) - _mark.size / 2
	_glass.set_shader_parameter("seen", _seen_mark)
