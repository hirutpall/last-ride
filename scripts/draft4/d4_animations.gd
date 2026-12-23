class_name D4Animations
extends RefCounted
## Draft 4 animations: the Mixamo moves (assets/animations/mixamo/), turned
## into one library by scripts/tools/import_mixamo.gd. Every D4Rig (Fat,
## Normal, Thin, Player 1) plays the same library on its own bone lengths.
##
## Each animation may carry metadata from the import tool:
##   "hit_time"     seconds into a strike when it lands (strikes only);
##   "root_motion"  how far the original move slid the body (metres, in the
##                  Mixamo frame: +Z forward). The game moves bodies itself.

## Every move in showcase order: [name, what it is, who uses it].
const LIST := [
	["idle", "standing, relaxed", "Drivers / Player 1"],
	["fight_idle", "fighting stance", "All"],
	["walk", "walking", "All"],
	["run", "running", "All"],
	["strafe_left", "side step left", "All"],
	["strafe_right", "side step right", "All"],
	["step_back", "walking backwards", "All"],
	["dash", "quick dash", "Player 1"],
	["strike_jab", "chain strike: jab", "Player 1"],
	["strike_cross", "chain strike: cross", "Player 1"],
	["strike_hook", "chain strike: hook", "Player 1"],
	["strike_uppercut", "chain strike: uppercut", "Player 1"],
	["strike_body", "chain strike: body punches", "Player 1"],
	["strike_elbow", "chain strike: elbow", "Player 1"],
	["strike_front_kick", "chain strike: front kick", "Player 1"],
	["strike_roundhouse", "chain strike: roundhouse kick", "Player 1"],
	["strike_knee", "chain strike: knee", "Player 1"],
	["dodge_back", "counter / chain dodge: dodge back", "Player 1"],
	["counter_strike", "counter strike", "Player 1"],
	["driver_punch", "driver's attack", "Drivers"],
	["driver_block", "driver blocks", "Drivers"],
	["driver_counter", "driver counters", "Drivers"],
	["hit_head", "hit in the head", "All"],
	["hit_body", "hit in the body", "All"],
	["hit_heavy", "big hit, staggers back", "All"],
	["stunned", "dizzy (finisher ready)", "Drivers"],
	["knockdown", "knocked down", "Drivers"],
	["get_up", "gets up alone", "Drivers"],
	["helped_up", "pulled up by a helper", "Drivers"],
	["help_up", "helps a driver up", "Drivers"],
	["finisher", "finisher", "Player 1"],
	["finisher_react", "hit by the finisher", "Drivers"],
	["phone_call", "phone call", "Drivers"],
	["defeated", "defeated", "Player 1"],
]

static var _library: AnimationLibrary


## The shared library (loaded once).
static func library() -> AnimationLibrary:
	if _library == null:
		_library = load(Config.value("d4_animations", "library"))
		# Draft 5: the designer's new knockdown stands still for its first
		# second and travels 1.5 m as it falls; trim and pin it ([d4_animations]
		# trim_start, pin_hips), then line up the clips that follow it
		# (align_to_end).
		var trims: Dictionary = Config.value("d4_animations", "trim_start")
		for clip: String in trims:
			_trim(_library, clip, float(trims[clip]))
		for clip: String in Config.value("d4_animations", "pin_hips"):
			_pin_hips(_library, clip)
		for clip: String in Config.value("d4_animations", "align_to_stance"):
			_align(_library, clip, "fight_idle")
		var ends: Dictionary = Config.value("d4_animations", "align_to_end")
		for clip: String in ends:
			_align(_library, clip, String(ends[clip]), true)
	return _library


## The skeleton: [bone name, parent name, rest Transform3D] per bone.
static func bones() -> Array:
	return library().get_meta("bones")


## Draft 20: clips kept in a library of their own ("stick/smash"), by library name.
static var more := {}


static func clip_of(anim_name: String) -> Animation:
	var lib := library()
	if anim_name.contains("/"):
		lib = more.get(anim_name.get_slice("/", 0))
		anim_name = anim_name.get_slice("/", 1)
	return lib.get_animation(anim_name) if lib and lib.has_animation(anim_name) else null


## Seconds into `anim_name` when the strike lands (0 if not a strike).
static func hit_time(anim_name: String) -> float:
	var a := clip_of(anim_name)
	return a.get_meta("hit_time", 0.0) if a else 0.0


## Some imported clips start turned and moved away from the frame every
## other clip uses (finisher_react starts about 90 degrees round and 1.5 m
## off), so the model snaps round when it starts. This works out how far
## the clip's first frame is turned about the vertical (and moved across
## the ground) from `stance`'s first frame, and turns and moves every hips
## key back by that much: the clip then starts exactly as he stands, facing
## the way he faces, and plays on from there. (In memory only; the file on
## disk is unchanged.)
static func _align(lib: AnimationLibrary, clip: String, stance: String, to_end := false) -> void:
	var anim := lib.get_animation(clip)
	var ref := lib.get_animation(stance)
	if anim == null or ref == null or anim.has_meta("aligned"):
		return
	var rot := _hips_track(anim, Animation.TYPE_ROTATION_3D)
	var pos := _hips_track(anim, Animation.TYPE_POSITION_3D)
	var ref_rot := _hips_track(ref, Animation.TYPE_ROTATION_3D)
	var ref_pos := _hips_track(ref, Animation.TYPE_POSITION_3D)
	if rot < 0 or ref_rot < 0:
		return
	# The turn between the two first frames, about the vertical only.
	var q0: Quaternion = anim.track_get_key_value(rot, 0)
	# (Draft 5: or with `stance`'s LAST frame, for a clip that follows it,
	# like get_up after knockdown.)
	var r0: Quaternion = ref.track_get_key_value(ref_rot, ref.track_get_key_count(ref_rot) - 1 if to_end else 0)
	var facing: Vector3 = Basis(q0 * r0.inverse()) * Vector3.FORWARD
	var yaw := atan2(-facing.x, -facing.z)
	# A designer turn on top ([d4_animations] align_extra_turn, degrees, +
	# = to his left).
	var extra: Dictionary = Config.value("d4_animations", "align_extra_turn")
	var undo := Quaternion(Vector3.UP, -yaw + deg_to_rad(float(extra.get(clip, 0.0))))
	for i in anim.track_get_key_count(rot):
		anim.track_set_key_value(rot, i, (undo * (anim.track_get_key_value(rot, i) as Quaternion)).normalized())
	if pos >= 0:
		var p0: Vector3 = anim.track_get_key_value(pos, 0)
		var start := Vector3(p0.x, 0.0, p0.z)
		var home := Vector3.ZERO
		if ref_pos >= 0:
			var rp: Vector3 = ref.track_get_key_value(ref_pos, ref.track_get_key_count(ref_pos) - 1 if to_end else 0)
			home = Vector3(rp.x, 0.0, rp.z)
		for i in anim.track_get_key_count(pos):
			var p: Vector3 = anim.track_get_key_value(pos, i)
			anim.track_set_key_value(pos, i, undo * (p - start) + home)
	anim.set_meta("aligned", rad_to_deg(yaw))



## Draft 5: cuts the first `seconds` off `clip` (in memory only).
static func _trim(lib: AnimationLibrary, clip: String, seconds: float) -> void:
	var anim := lib.get_animation(clip)
	if anim == null or anim.has_meta("trimmed") or seconds <= 0.0 or seconds >= anim.length:
		return
	for t in anim.get_track_count():
		var type := anim.track_get_type(t)
		var first: Variant
		if type == Animation.TYPE_ROTATION_3D:
			first = anim.rotation_track_interpolate(t, seconds)
		elif type == Animation.TYPE_POSITION_3D:
			first = anim.position_track_interpolate(t, seconds)
		else:
			continue
		var keep := []
		for k in anim.track_get_key_count(t):
			var at := anim.track_get_key_time(t, k)
			if at > seconds:
				keep.append([at - seconds, anim.track_get_key_value(t, k)])
		while anim.track_get_key_count(t) > 0:
			anim.track_remove_key(t, 0)
		anim.track_insert_key(t, 0.0, first)
		for k: Array in keep:
			anim.track_insert_key(t, k[0], k[1])
	anim.length -= seconds
	anim.set_meta("trimmed", seconds)


## Draft 5: keeps the hips over the same spot on the ground for the whole
## clip (the body falls where he stands; the game moves him itself).
static func _pin_hips(lib: AnimationLibrary, clip: String) -> void:
	var anim := lib.get_animation(clip)
	var pos := _hips_track(anim, Animation.TYPE_POSITION_3D) if anim else -1
	if pos < 0 or anim.has_meta("pinned"):
		return
	var p0: Vector3 = anim.track_get_key_value(pos, 0)
	for k in anim.track_get_key_count(pos):
		var p: Vector3 = anim.track_get_key_value(pos, k)
		anim.track_set_key_value(pos, k, Vector3(p0.x, p.y, p0.z))
	anim.set_meta("pinned", true)

static func _hips_track(anim: Animation, kind: int) -> int:
	for t in anim.get_track_count():
		if anim.track_get_type(t) == kind and str(anim.track_get_path(t)).ends_with("mixamorig_Hips"):
			return t
	return -1


## Milestone 8 (designer report: the finisher's blows didn't connect).
## Where each blow of `clip` lands, measured from the clip itself. `hints` is
## [[clip seconds, bone], ...] from [d4_finisher] blows; the exact contact is
## the moment within `search` seconds of each hint when that hand (or knee:
## the "Leg" bone starts at the knee) is furthest forward. Returns one
## {time, forward, left, up} per blow: clip seconds, and metres from the
## character's root in his own frame (forward = the way he faces, left = to
## his left). Cached on the clip.
static func blows(clip: String, hints: Array, search: float) -> Array:
	var anim := library().get_animation(clip)
	if anim == null:
		return []
	if anim.has_meta("blows"):
		return anim.get_meta("blows")
	var out := []
	var step := 1.0 / 120.0
	for h: Array in hints:
		var bone: String = "mixamorig_" + String(h[1])
		var best := -INF
		var best_t: float = h[0]
		var at := Vector3.ZERO
		var t: float = maxf(0.0, float(h[0]) - search)
		while t <= minf(anim.length, float(h[0]) + search):
			var p: Vector3 = _pose(anim, t)[bone].origin
			if p.z > best:
				best = p.z
				best_t = t
				at = p
			t += step
		# Mixamo characters face +Z with their left at +X.
		out.append({"time": best_t, "forward": at.z, "left": at.x, "up": at.y, "bone": String(h[1])})
	anim.set_meta("blows", out)
	return out


## Every bone's pose in skeleton space at time `t` (forward kinematics over
## the shared skeleton).
static func _pose(anim: Animation, t: float) -> Dictionary:
	var tracks := {}
	for i in anim.get_track_count():
		tracks[[String(anim.track_get_path(i).get_concatenated_subnames()), anim.track_get_type(i)]] = i
	var out := {}
	for b: Array in bones():
		var rest: Transform3D = b[2]
		var pos := rest.origin
		var rot := rest.basis.get_rotation_quaternion()
		var pk := [b[0], Animation.TYPE_POSITION_3D]
		var rk := [b[0], Animation.TYPE_ROTATION_3D]
		if tracks.has(pk):
			pos = anim.position_track_interpolate(tracks[pk], t)
		if tracks.has(rk):
			rot = anim.rotation_track_interpolate(tracks[rk], t)
		var local := Transform3D(Basis(rot), pos)
		out[b[0]] = out[b[1]] * local if b[1] != "" else local
	return out
