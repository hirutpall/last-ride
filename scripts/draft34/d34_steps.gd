class_name D34Steps
## Draft 34: footsteps by surface, left and right ([d34_steps] in data/draft4.cfg; audio/step_<surface>_<side>.wav).
## Surfaces: road, concrete, wood, gravel, grass. What is under the feet: `under(p)`: the place he walks in (`ground`, set by
## D22Walk.begin) answers with its `ground_kind(p)`; a wooden thing under him (a shape with the meta "wood") is wood.
##   D34Steps.Feet.new().walk(...)   the player: a step each time one of his feet comes down (seen from his bones)
##   D34Steps.any(p, pitch)          somebody without watched feet: left and right in turn
##   AudioCues.play("footstep")      goes here too (guards, scenes), so nothing plays the old single step any more
## enabled = false: the old audio/footstep.wav.

const SIDES := ["left", "right"]
const LAYER := 1      # (D22Palace.LAYER; no other class is named here: AudioCues is loaded first)

static var ground: Node          # the place (D22Palace, D24Island, D29City, D33School); null = `base`
static var walker: Node          # the D22Walk in it
static var base := "concrete"    # where no place answers (hangar, rooftop)
static var played := {}          # tests: surface -> how many steps
static var _turn := 0


static func on() -> bool:
	return Config.has_value("d34_steps", "enabled") and bool(Config.value("d34_steps", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d34_steps", key))


## What he stands on at `p`.
static func under(p: Vector3) -> String:
	if not is_instance_valid(ground) or not ground.is_inside_tree() or not ground.has_method("ground_kind"):
		return base
	return "wood" if _on_wood(p) else str(ground.call("ground_kind", p))


static func _on_wood(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.3, p + Vector3.DOWN * 0.5, LAYER)
	var h := (ground as Node3D).get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty() or not h["collider"] is CollisionObject3D:
		return false
	var c := h["collider"] as CollisionObject3D
	var shape := c.shape_owner_get_owner(c.shape_find_owner(h["shape"]))
	return shape is Node and (shape as Node).has_meta("wood")


static func cue(surface: String, side: int) -> String:
	return "step_%s_%s" % [surface, SIDES[side]]


## Draft 35: no two steps alike: while he runs higher or lower, louder or softer by chance (run_vary, run_vary_db).
static func pitch(running: bool) -> float:
	if not running:
		return randf_range(0.96, 1.04)
	var v: Array = Config.value("d34_steps", "run_vary")
	return f("run_pitch") * randf_range(float(v[0]), float(v[1]))


static func louder(running: bool) -> float:
	return randf_range(-f("run_vary_db"), f("run_vary_db")) if running else 0.0


static func step(surface: String, side: int, running := false, pitch_ := 1.0, db := 0.0) -> void:
	played[surface] = played.get(surface, 0) + 1
	AudioCues.play(cue(surface, side), pitch_ * pitch(running), f("volume_db") + (f("run_db") if running else 0.0) + louder(running) + db)


## A step of somebody whose feet nobody watches (`p` INF: where the player is).
static func any(p := Vector3.INF, pitch := 1.0, running := false, db := 0.0) -> void:
	if p == Vector3.INF and is_instance_valid(walker):
		p = walker.get("at")
	_turn = 1 - _turn
	step(under(p) if p != Vector3.INF else base, _turn, running, clampf(pitch, 0.85, 1.15), db)


## A sharp stop or turn.
static func scuff(p: Vector3) -> void:
	var s := under(p)
	if s == "road":
		s = "concrete"
	if s != "grass":
		AudioCues.play("step_scuff_" + s, randf_range(0.95, 1.05), f("scuff_db"))


## A hard landing on loose ground outdoors; `speed` in m/s.
static func land(p: Vector3, speed: float) -> void:
	if on() and speed >= f("land_speed") and under(p) in ["gravel", "grass"]:
		AudioCues.play("step_land_gravel", randf_range(0.95, 1.05), f("land_db"))


## Watches the two feet of a rig and says when one comes down.
class Feet:
	var _bones := [-1, -1]
	var _low := [0.0, 0.0]
	var _high := [0.0, 0.0]
	var _up := [false, false]
	var _way := 0.0      # metres since the last step
	var _wait := 0.0
	var _since := 9.0    # seconds since the last step that sounded
	var _round := [9.0, 9.0]     # seconds since this foot came down last
	var _beat := 0.0     # seconds between two steps: half the time until the same foot comes again
	var _late := -1      # Draft 35: this foot is down already, its step sounds in a moment
	var _last := 1
	var _skel: Skeleton3D
	var count := [0, 0]  # tests
	var spare := 0       # tests: steps that came by distance because no foot was seen

	## -1 = no step now, 0 left, 1 right. `metres`: how far he went since the last call.
	func seen(rig: Node3D, metres: float, delta: float) -> int:
		var bones: Skeleton3D = rig.get("skeleton")
		if bones != _skel:
			_skel = bones
			for i in 2:
				_bones[i] = _skel.find_bone("mixamorig_" + ["LeftFoot", "RightFoot"][i]) if _skel else -1
				_low[i] = 0.0
				_high[i] = 0.0
		_way += metres
		_wait -= delta
		_since += delta
		_round[0] += delta
		_round[1] += delta
		var out := -1
		for i in 2:
			if _bones[i] < 0:
				continue
			var h: float = (_skel.global_transform * _skel.get_bone_global_pose(_bones[i]).origin).y - rig.global_position.y
			# The highest and lowest point of the last strides; they forget slowly, so another gait is learnt.
			var mid: float = (_low[i] + _high[i]) * 0.5
			var k := 1.0 - exp(-1.2 * delta)
			_low[i] = minf(h, lerpf(_low[i], mid, k))
			_high[i] = maxf(h, lerpf(_high[i], mid, k))
			var lift: float = _high[i] - _low[i]
			if h > _low[i] + lift * 0.6:
				_up[i] = true
			elif _up[i] and h < _low[i] + lift * 0.28:
				_up[i] = false
				if lift > 0.035:
					out = i
		if out >= 0 and (_round[out] < 0.16 or _way < 0.2 and _since > 0.5):      # (the same foot trembles; he hardly moves)
			out = -1
		# Draft 35: in the run one foot always came a little sooner than the other: short, long, short, long, and that is what sounded
		# like a loop. The early one waits for an even beat ([d34_steps] even: 0 = as before .. 1 = quite even).
		if out >= 0:
			_beat = _round[out] * 0.5 if _round[out] < 1.4 else 0.0
			_round[out] = 0.0
			if _late < 0 and (_since < _beat * D34Steps.f("even") or _wait > 0.0):
				_late = out
				out = -1
			elif _late >= 0:      # (the other one is down already too)
				var next := out
				out = _late
				_late = next
		elif _late >= 0 and _wait <= 0.0 and _since >= _beat * D34Steps.f("even"):
			out = _late
			_late = -1
		if out < 0 and _late < 0 and _way > D34Steps.f("longest") and _since > 0.55:      # (a clip without lifted feet: by the distance then)
			out = 1 - _last
			spare += 1
		if out >= 0:
			_since = 0.0
			_way = 0.0
			_wait = 0.1
			_last = out
			count[out] += 1
		return out
