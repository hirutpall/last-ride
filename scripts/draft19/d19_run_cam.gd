class_name D19RunCam
extends RefCounted
## Draft 19 parkour: the camera behind the player, learned from the designer's
## videos ([d19_run_cam] in data/draft4.cfg). D19Parkour._step_camera asks it.
##   run     close and low behind him, swaying with his steps, wider when he is
##           fast; it leans into the curve
##   over    a little round him and tilted; low and near for a roll
##   jump    he leaves it behind, then (slow motion) it goes up and round him,
##           tilted, and looks down on him and the gap
##   down    out of the window: high over him, straight down on the roof below
##   land    down with him, a jolt, level again
##   climb   like a crane from the side: it comes after him softly, a hand holds it

const JUMP_SIDE := {"pk/sideflip": 1.0, "pk/spinkick": -0.9, "pk/splitkick": 1.2, "pk/crash": 0.45, "pk/frontflip": 0.9, "pk/leap": -0.8, "pk/gainer": -1.0, "pk/fly": 1.1}

var from := Vector3.ZERO
var to := Vector3.ZERO
var fov := 64.0
var roll := 0.0
var focus := Vector3.ZERO
var _yaw := 0.0
var _far := 4.4
var _up := 0.8
var _fov := 64.0
var _ahead := 1.6
var _dip := 0.0  # metres down after a landing, a spring
var _dip_v := 0.0
var _jolt := 0.0
var _round := 0.0  # seconds (real ones) of this jump's circling
var _clock := 0.0
var _steps := 0.0
var _side := 1.0
var front := false  # it looks back at him (over the edge of the alley)
var _above := 0.0  # 0..1: high over him, the street below
var _pool := 0.0  # 0..1: high over the hotel's pool
var _punch := 0.0  # wider for a moment: jumping off, landing


static func on() -> bool:
	return Config.has_value("d19_run_cam", "enabled") and bool(Config.value("d19_run_cam", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d19_run_cam", key))


func start(p: Vector3) -> void:
	focus = p + Vector3(0, 1.15, 0)
	_yaw = 0.0
	_far = _f("far") + 1.2
	_up = _f("up") + 0.6
	_dip = 0.0
	_dip_v = 0.0
	_jolt = 0.0
	_above = 0.0
	_pool = 0.0
	front = false
	_punch = 0.0
	roll = 0.0


## A new move of the player.
func phase(m: Dictionary) -> void:
	_round = 0.0
	if m.get("air", false) or m.has("how"):
		_punch = 1.0


func landed(hard: bool) -> void:
	_dip_v -= _f("landing") * (2.6 if hard else 1.5)
	_jolt = 1.0 if hard else 0.5


## From very high into the water: the hardest blow there is.
func crashed() -> void:
	_dip_v -= _f("landing") * 5.0
	_jolt = 1.9
	_punch = 1.7


func step(r: D19Runner, drag: float, delta: float, real: float) -> void:
	_clock += real
	_jolt = move_toward(_jolt, 0.0, real * 2.4)
	_punch = move_toward(_punch, 0.0, real * 2.6)
	var m: Dictionary = r.phases[0] if r.busy() else {}
	var clip := str(m.get("clip", "")).trim_suffix("_r")
	var tilt := deg_to_rad(_f("tilt"))
	var fast := clampf(r.v / D19Parkour._f("run_speed"), 0.0, 1.0)
	# What this moment wants.
	var yaw := -r.steer * 0.1
	var far := _f("far")
	var up := _f("up")
	var ahead := 1.6
	var lean := -r.steer * tilt * 0.35 * fast
	var wide := _f("fov") + _f("speed_fov") * fast
	var quick := 4.5
	var rise := 8.0
	var hand := 0.35
	var zone: Array = D19Course.ALLEY
	if m.get("alley", false):  # low in the alley, looking up at him, leaning with him
		_side = -1.0 if r.p.x < 0.0 else 1.0
		far = 4.7
		up = -1.5
		yaw = -0.16 * _side
		ahead = 0.6
		wide = 68.0
		quick = 5.0
		rise = 5.5
		lean = -_side * tilt * 1.2
		hand = 0.8
	elif m.get("plunge", false):  # after him through the hole, straight down
		far = 1.7
		up = 3.0
		yaw = 0.25
		ahead = 0.25
		wide = 76.0
		quick = 9.0
		rise = 16.0
		lean = tilt * 1.3
	elif m.get("dive", false):  # after him out of the window: the pool far below
		var on := smoothstep(0.1, 1.0, r.k) if clip != "pk/crashout" else 0.0
		yaw = 0.3
		far = 3.1
		up = lerpf(1.3, 3.3, on)
		ahead = 1.3
		wide = 76.0
		quick = 6.0
		rise = 15.0
		lean = tilt * 1.3 * sin(on * 5.0)
	elif m.get("sunk", false):  # (it looks from high above meanwhile: _pool)
		yaw = -0.35
		far = 4.0
		up = 2.0
		ahead = 0.6
		wide = 64.0
		rise = 14.0
	elif m.get("wet", false):  # out over the edge
		yaw = -0.35
		far = 4.0
		up = 1.5
		ahead = 0.6
		wide = 62.0
	elif r._climbing:
		_side = -1.0 if r.p.x >= 0.0 else 1.0
		far = _f("climb_far") - (1.2 if clip == "pk/sideleap" else 0.0)
		yaw = 0.5 * _side
		up = 1.3 if r.p.y > 1.8 or r.p.z > 330.0 else -0.5
		ahead = 0.0
		wide = 58.0
		quick = 2.4
		rise = 2.6
		lean = _side * tilt * 0.2
		hand = 1.0
	elif m.get("fall", false):
		pass
	elif m.has("jump"):
		_round += real
		var on := smoothstep(0.05, 1.1, _round)
		_side = float(JUMP_SIDE.get(clip, 0.8))
		yaw = _side * lerpf(0.25, 0.75, on)
		far = lerpf(3.6, 4.4, on)
		up = lerpf(0.4, 2.1, on)
		ahead = 0.3
		lean = _side * tilt * on
		wide = 60.0
		rise = 5.0
		var land: Vector3 = m.to
		if land.y < r._from.y - 2.5:  # far down: from right above
			yaw *= 0.3
			far = 3.0
			up = lerpf(1.2, 3.0, on)
			ahead = 0.9
			rise = 11.0
	elif clip in ["pk/roll", "pk/recover", "pk/rollout", "pk/hero", "pk/gather", "pk/kong"]:
		far = 3.6
		up = 0.45 if clip != "pk/kong" else 0.95
		yaw = _side * 0.22
		lean = _side * tilt * 0.45
		wide = _f("fov") + 2.0
	elif clip == "pk/dive":  # beside him, low: he flies past
		far = 3.7
		up = 0.35
		yaw = _side * 0.85
		ahead = 0.9
		lean = _side * tilt * 0.6
		quick = 7.5
	elif not m.is_empty():
		_side = 1.0 if r._side == 0 else -1.0
		far = 3.8
		up = 0.95
		yaw = _side * 0.3
		lean = _side * tilt * 0.4
	if m.get("how", "") == "boxspin":  # low and close behind: he spins right before it
		far = 3.1
		up = 0.85
		yaw = 0.26
		ahead = 0.3
		quick = 7.0
	if m.is_empty() and r.p.z > float(zone[0]) and r.p.z < float(zone[1]) and r.p.y < -5.0:  # close and low between the walls
		far = 3.7
		up = 0.35
		wide += 6.0
		lean += sin(_steps * 0.5) * tilt * 0.35
	var strip: Array = D19Course.STRIP
	var high := r.p.z > float(strip[0]) - 3.0 and r.p.z < float(strip[1]) + 5.2
	_above = move_toward(_above, 1.0 if high else 0.0, real * (1.5 if high else 2.6))
	var hall: bool = D19Course.inside(r.p.z) and r.p.y < 0.5 and not m.get("plunge", false)
	if hall:
		far = minf(far, 3.8)
		up = minf(up, 0.8)
		yaw *= 0.5
	# Softly there; in slow motion it goes on moving.
	var dt := lerpf(delta, real, 0.4)
	var soft := 1.0 - exp(-quick * dt)
	_yaw = lerpf(_yaw, yaw, soft)
	_far = lerpf(_far, far, soft)
	_up = lerpf(_up, up, soft)
	_fov = lerpf(_fov, wide, soft)
	_ahead = lerpf(_ahead, ahead, soft)
	roll = lerpf(roll, lean, soft)
	var want := r.p + Vector3(0, 1.15, 0)
	focus.x = lerpf(focus.x, want.x, 1.0 - exp(-8.0 * delta))
	focus.z = lerpf(focus.z, want.z, 1.0 - exp(-13.0 * delta))
	focus.y = lerpf(focus.y, want.y, 1.0 - exp(-rise * delta))
	focus.y = clampf(focus.y, want.y - 1.5, want.y + 1.5)
	# The landing pushes it down, a spring brings it back.
	_dip_v += (-_dip * 130.0 - _dip_v * 15.0) * minf(delta, 0.04)
	_dip = clampf(_dip + _dip_v * minf(delta, 0.04), -0.45, 0.3)
	# Steps, a hand that is never quite still, and the jolt.
	if not r.busy():
		_steps += r.v * delta * 2.1
	var bob := _f("sway") * fast * (0.0 if r.busy() else 1.0)
	var still := _f("sway") * hand
	var off := Vector3(cos(_steps) * 0.03 * bob + sin(_clock * 1.3) * 0.07 * still, -absf(sin(_steps)) * 0.05 * bob + sin(_clock * 1.9 + 1.0) * 0.06 * still + _dip, 0)
	off += Vector3(sin(_clock * 61.0), sin(_clock * 47.0 + 2.0), 0) * 0.035 * _jolt * _jolt * _f("shake")
	var a := _yaw + drag
	from = focus + Vector3(sin(a) * _far, _up, -cos(a) * _far) + off
	to = focus + Vector3(off.x * 0.4, 0.15 + off.y * 0.5, _ahead * cos(drag))
	fov = _fov + _punch * _f("punch")
	if _above > 0.0:  # over his head, out over the street: how high he is
		var on := smoothstep(0.0, 1.0, _above)
		var sway := sin(_clock * 0.9) * 0.35
		from = from.lerp(r.p + Vector3(-2.7 + sway, _f("above"), -3.4) + off, on)
		to = to.lerp(r.p + Vector3(-1.7, 0.0, 1.3), on)
		fov = lerpf(fov, 66.0, on)
	# The pool: from high outside, all of it, until he is up at its edge.
	var swims: bool = m.get("sunk", false) and (r.k > 0.1 if not m.has("strokes") else r.k < 0.88)
	_pool = move_toward(_pool, 1.0 if swims else 0.0, real * (1.5 if swims else 1.35))
	if m.get("sunk", false) or _pool > 0.0:  # it stays over the water
		from.y = maxf(from.y, D19Pool.WATER + 1.5)
		to.y = maxf(to.y, D19Pool.WATER - 0.4)
	if _pool > 0.0:
		var on := smoothstep(0.0, 1.0, _pool)
		from = from.lerp(Vector3(-3.4 + 0.5 * sin(_clock * 0.5), D19Pool.DECK + 15.5, 295.2) + off, on)
		to = to.lerp(Vector3(0.7, D19Pool.WATER, 311.5), on)
		fov = lerpf(fov, 66.0, on)
	front = m.get("front", false)
	if front:  # low on the roof, the moon behind him
		var on := clampf(r.k * 0.5 + (0.5 if clip == "pk/situp" else 0.0), 0.0, 1.0)
		from = Vector3(r.p.x + 0.9, r.p.y + lerpf(0.4, 0.62, on), float(zone[1]) + lerpf(6.6, 8.4, on)) + off
		to = r.p + Vector3(-0.25, 0.75, 0)
		fov = 50.0


## The roll it has now, with the sway of the steps.
func tilt_now() -> float:
	return (deg_to_rad(4.0) * _above + roll * (1.0 - _above) * (1.0 - _pool)) * (0.0 if front else 1.0) + deg_to_rad(0.35) * _f("sway") * sin(_steps) + deg_to_rad(0.8) * _jolt * sin(_clock * 53.0) * _f("shake")
