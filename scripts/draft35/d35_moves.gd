class_name D35Moves
extends RefCounted
## Draft 35: Player 1's jog and his run at SUPER SPRINT (library "d35"), made key by key as in D19Moves:
##   "jog"     elbows bent about 90 degrees, the arms beside the body, swinging against the legs, hands loose, a slight lean
##   "super"   low and far forward, long strides, the arms pumping hard
##   "blows"   the quick punches of the flurry
## [d35_run] jog = false: the old "hg/run".

const POSES := {
	# The left foot comes down; is under him; pushes off; both feet are in the air.
	"j1": {"spine": Vector3(0, 1, 0.13), "chest": Vector3(0, 1, 0.17), "neck": Vector3(0, 1, 0.02), "arm": [Vector3(0.24, -0.85, -0.72), Vector3(0.17, -1, 0.42)], "fore": [Vector3(0.0, -0.42, 0.9), Vector3(-0.2, 0.42, 0.9)],
			"thigh": [Vector3(0.05, -0.86, 0.5), Vector3(0.05, -1, -0.16)], "shin": [Vector3(0, -1, 0.0), Vector3(0, -0.45, -1)]},
	"j2": {"spine": Vector3(0, 1, 0.15), "chest": Vector3(0, 1, 0.19), "neck": Vector3(0, 1, 0.02), "arm": [Vector3(0.24, -1, -0.38), Vector3(0.19, -1, 0.08)], "fore": [Vector3(-0.04, -0.16, 1), Vector3(-0.12, 0.12, 1)],
			"thigh": [Vector3(0.05, -1, 0.26), Vector3(0.05, -1, 0.2)], "shin": [Vector3(0, -1, -0.36), Vector3(0, -0.3, -1)]},
	"j3": {"spine": Vector3(0, 1, 0.15), "chest": Vector3(0, 1, 0.19), "neck": Vector3(0, 1, 0.02), "arm": [Vector3(0.18, -1, 0.2), Vector3(0.24, -0.95, -0.52)], "fore": [Vector3(-0.15, 0.25, 0.97), Vector3(-0.02, -0.28, 0.96)],
			"thigh": [Vector3(0.05, -1, -0.4), Vector3(0.05, -0.8, 0.66)], "shin": [Vector3(0, -1, -0.5), Vector3(0, -0.95, -0.5)]},
	"j4": {"hip": 0.985, "spine": Vector3(0, 1, 0.13), "chest": Vector3(0, 1, 0.17), "neck": Vector3(0, 1, 0.02), "arm": [Vector3(0.17, -1, 0.38), Vector3(0.24, -0.88, -0.68)], "fore": [Vector3(-0.2, 0.4, 0.92), Vector3(0.0, -0.4, 0.92)],
			"thigh": [Vector3(0.05, -1, -0.38), Vector3(0.05, -0.8, 0.68)], "shin": [Vector3(0, -0.72, -0.8), Vector3(0, -1, -0.12)]},
	# SUPER SPRINT.
	"s1": {"spine": Vector3(0, 0.9, 0.62), "chest": Vector3(0, 0.85, 0.72), "neck": Vector3(0, 1, 0.15), "arm": [Vector3(0.22, -0.35, -1), Vector3(0.12, -0.75, 0.95)], "fore": [Vector3(0.0, -0.95, 0.35), Vector3(-0.12, 0.85, 0.75)],
			"thigh": [Vector3(0.04, -0.7, 0.8), Vector3(0.04, -0.9, -0.5)], "shin": [Vector3(0, -1, 0.0), Vector3(0, -0.25, -1)]},
	"s2": {"spine": Vector3(0, 0.9, 0.66), "chest": Vector3(0, 0.85, 0.76), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.22, -0.95, -0.4), Vector3(0.18, -1, 0.1)], "fore": [Vector3(0.0, -0.35, 1), Vector3(-0.08, 0.15, 1)],
			"thigh": [Vector3(0.04, -1, 0.1), Vector3(0.04, -0.85, 0.5)], "shin": [Vector3(0, -1, -0.42), Vector3(0, -0.2, -1)]},
	"s3": {"spine": Vector3(0, 0.9, 0.64), "chest": Vector3(0, 0.85, 0.74), "neck": Vector3(0, 1, 0.14), "arm": [Vector3(0.12, -0.8, 0.85), Vector3(0.22, -0.4, -1)], "fore": [Vector3(-0.12, 0.8, 0.8), Vector3(0.0, -0.95, 0.35)],
			"thigh": [Vector3(0.04, -0.85, -0.75), Vector3(0.04, -0.3, 1)], "shin": [Vector3(0, -0.9, -0.7), Vector3(0, -1, -0.45)]},
	# The flurry: the hips low, one fist far out, the other at his chin.
	"b1": {"spine": Vector3(0, 1, 0.35), "chest": Vector3(0.05, 1, 0.5), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.05, 0.05, 1), Vector3(0.25, -0.9, 0.35)], "fore": [Vector3(-0.08, 0.06, 1), Vector3(-0.35, 0.85, 0.7)],
			"thigh": [Vector3(0.12, -0.75, 0.7), Vector3(0.14, -0.9, -0.35)], "shin": [Vector3(0, -1, -0.25), Vector3(0, -0.85, -0.7)]},
}
const CLIPS := {
	"jog": [[0.0, "j1", [0, 0, 0]], [0.095, "j2", [0, 0, 1]], [0.2, "j3", [0, 0, 0]], [0.27, "j4", [0, 0, 0]], [0.34, "-j1", [0, 0, 0]], [0.435, "-j2", [0, 0, -1]], [0.54, "-j3", [0, 0, 0]], [0.61, "-j4", [0, 0, 0]], [0.68, "j1", [0, 0, 0]]],
	"super": [[0.0, "s1", [6, 0, 0]], [0.07, "s2", [6, 0, 0]], [0.15, "s3", [6, 0, 0]], [0.21, "-s1", [6, 0, 0]], [0.28, "-s2", [6, 0, 0]], [0.36, "-s3", [6, 0, 0]], [0.42, "s1", [6, 0, 0]]],
	"blows": [[0.0, "b1", [0, -14, 0]], [0.09, "-b1", [0, 14, 0]], [0.18, "b1", [0, -14, 0]]],
}
const LOOPS := ["jog", "super", "blows"]
## The legs of these two are those of the filmed run ("run", "pk/sprint"), the upper body is that of the poses above:
## [legs, upper body, how much further the legs swing, degrees the hips lean]
const MIXED := {"jog": ["run", "jog", 1.0, 0.0], "super": ["pk/sprint", "super", 1.18, 4.0]}
const UPPER := ["Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand"]

static var _lib: AnimationLibrary
static var _mixed := {}


static func on(key: String) -> bool:
	return Config.has_value("d35_run", key) and bool(Config.value("d35_run", key))


static func f(key: String) -> float:
	return float(Config.value("d35_run", key))


## The clip with which he jogs, and the pace at which its feet stand still on the ground.
static func jog() -> String:
	return "d35/jog" if on("jog") else "hg/run"


static func jog_pace() -> float:
	return f("jog_pace") if on("jog") else float(D21Moves.PACE["run"])


## Only for Player 1.
static func give(rig: D4Rig) -> void:
	if _lib == null:
		_lib = AnimationLibrary.new()
		for k: String in POSES:
			D19Moves.extra["d35_" + k] = POSES[k]
		for k: String in CLIPS:
			var made := D19Moves._clip(rig, (CLIPS[k] as Array).map(func(e: Array) -> Array:
				var n := str(e[1])
				return [e[0], "-d35_" + n.trim_prefix("-") if n.begins_with("-") else "d35_" + n, e[2]]), k in LOOPS)
			_lib.add_animation(k, made)
	for k: String in MIXED:      # (the legs of "super" are there after D19Moves.prepare)
		if not _mixed.has(k) and rig.anim.has_animation(MIXED[k][0]):
			_mixed[k] = true
			var whole := _mix(rig, _lib.get_animation(k), MIXED[k])
			_lib.remove_animation(k)
			_lib.add_animation(k, whole)
	if not rig.anim.has_animation_library("d35"):
		rig.anim.add_animation_library("d35", _lib)


## `top`'s upper body on the legs of a filmed run, in step: when his left knee is ahead his right arm is.
static func _mix(rig: D4Rig, top: Animation, how: Array) -> Animation:
	var out := rig.anim.get_animation(how[0]).duplicate(true) as Animation
	var shift := _left_ahead(rig, out) / out.length - _left_ahead(rig, top) / top.length
	for t in out.get_track_count():
		if out.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := String(out.track_get_path(t)).get_slice(":", 1).trim_prefix(D4Rig.B)
		var n := out.track_get_key_count(t)
		if bone in UPPER:
			var from := top.find_track(out.track_get_path(t), Animation.TYPE_ROTATION_3D)
			if from < 0:
				continue
			for k in n:
				var at := fposmod(out.track_get_key_time(t, k) / out.length - shift, 1.0) * top.length
				out.track_set_key_value(t, k, top.rotation_track_interpolate(from, at))
		elif bone == "Hips" and float(how[3]) != 0.0:
			for k in n:
				out.track_set_key_value(t, k, (Quaternion(Vector3.RIGHT, deg_to_rad(float(how[3]))) * (out.track_get_key_value(t, k) as Quaternion)).normalized())
		elif float(how[2]) != 1.0 and bone.trim_prefix("Left").trim_prefix("Right") == "UpLeg":
			var sum := Vector4.ZERO
			var first: Quaternion = out.track_get_key_value(t, 0)
			for k in n:
				var q: Quaternion = out.track_get_key_value(t, k)
				q = -q if q.dot(first) < 0.0 else q
				sum += Vector4(q.x, q.y, q.z, q.w)
			var mean := Quaternion(sum.x, sum.y, sum.z, sum.w).normalized()
			for k in n:
				out.track_set_key_value(t, k, mean.slerpni(out.track_get_key_value(t, k), float(how[2])).normalized())
	_look_ahead(rig, out)
	return out


## The chest turns with the arms, the head does not: neck and head turn back.
static func _look_ahead(rig: D4Rig, a: Animation) -> void:
	var sk := rig.skeleton
	var chain := [sk.find_bone(D4Rig.B + "Head")]
	while sk.get_bone_parent(chain[0]) >= 0:
		chain.push_front(sk.get_bone_parent(chain[0]))
	var tracks := chain.map(func(b: int) -> int:
		for t in a.get_track_count():
			if a.track_get_type(t) == Animation.TYPE_ROTATION_3D and String(a.track_get_path(t)).get_slice(":", 1) == sk.get_bone_name(b):
				return t
		return -1)
	var whole := func(count: int, time: float) -> Basis:
		var b := Basis()
		for i in count:
			b *= Basis(a.rotation_track_interpolate(tracks[i], time) if tracks[i] >= 0 else sk.get_bone_rest(chain[i]).basis.get_rotation_quaternion())
		return b
	for part: Array in [[chain.size() - 1, 0.5], [chain.size(), 1.0]]:      # neck, then head
		var n: int = part[0]
		var t: int = tracks[n - 1]
		if t < 0:
			continue
		var new := []
		for k in a.track_get_key_count(t):
			var time := a.track_get_key_time(t, k)
			var now: Basis = whole.call(n, time)
			var before: Basis = whole.call(n - 1, time)
			var ahead := now * sk.get_bone_global_rest(chain[n - 1]).basis.inverse() * Vector3.BACK
			new.append((before.inverse() * Basis(Vector3.UP, -atan2(ahead.x, ahead.z) * float(part[1])) * now).get_rotation_quaternion())
		for k in new.size():
			a.track_set_key_value(t, k, new[k])


## The time in a clip at which his left knee is furthest ahead.
static func _left_ahead(rig: D4Rig, a: Animation) -> float:
	var sk := rig.skeleton
	var shin := sk.get_bone_rest(sk.find_bone(D4Rig.B + "LeftLeg")).origin
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D and String(a.track_get_path(t)).ends_with(D4Rig.B + "LeftUpLeg"):
			var best := -INF
			var at := 0.0
			for k in a.track_get_key_count(t):
				var z := ((a.track_get_key_value(t, k) as Quaternion) * shin).z
				if z > best:
					best = z
					at = a.track_get_key_time(t, k)
			return at
	return 0.0
