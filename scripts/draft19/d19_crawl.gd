class_name D19Crawl
extends RefCounted
## Draft 19 M5 (designer's wish): everyone crawls out of the wrecks
## ([d19_crawl] in data/draft4.cfg). There is no Mixamo crawl, so the poses are
## made here, the way D4Rig.sit makes the seated one: each limb points where
## POSES says, and the hips are as high as the lowest limb needs.
##   kick   on his back, two kicks against the door (D19Door), only with `door`
##   out    hands first through the side window, over the sill, down on the road
##   crawl  on hands and knees away from the car
##   rise   one knee, then up; after that D19Blockade lets him walk
##
##   var m := D19Crawl.start(rig, points)   # points: on the ground, drive's frame
##   var m := D19Crawl.start(rig, points, {"car": car, "side": -1.0})   # kicks it open first
##   if D19Crawl.step(m, delta): ...        # true = he stands

const B := D4Rig.B
const HIDE := 4.0  # a moment under the road while his pose changes (made invisible he would show his rest pose for a frame)
const SEAT := 0.3  # he lies on the seats, so high over the road
const BLOWS := [0.38, 1.07]  # when his foot meets the door (s of the clip "kick")
## Directions in his own frame: x = his left, y = up, z = ahead. For arms and
## legs [left, right]; the right side's x is mirrored.
const POSES := {
	"cock": {"spine": Vector3(0, 0.16, -1), "neck": Vector3(0, 0.6, 0.8), "arm": [Vector3(0.7, -0.05, -0.3), Vector3(0.7, -0.05, -0.3)], "fore": [Vector3(0.2, 0, 0.8), Vector3(0.2, 0, 0.8)],
			"thigh": [Vector3(0.12, 0.7, 0.6), Vector3(0.1, 0.9, 0.4)], "shin": [Vector3(0, -0.9, 0.2), Vector3(0, -0.9, 0.3)]},
	"hit": {"spine": Vector3(0, 0.12, -1), "neck": Vector3(0, 0.6, 0.8), "arm": [Vector3(0.7, -0.05, -0.3), Vector3(0.7, -0.05, -0.3)], "fore": [Vector3(0.2, 0, 0.8), Vector3(0.2, 0, 0.8)],
			"thigh": [Vector3(0.12, 0.7, 0.6), Vector3(0.05, 0.14, 1)], "shin": [Vector3(0, -0.9, 0.2), Vector3(0, 0.05, 1)]},
	"reach": {"spine": Vector3(0, 0.05, 1), "neck": Vector3(0, 0.4, 1), "arm": [Vector3(0.25, 0.05, 1), Vector3(0.3, -0.05, 0.7)], "fore": [Vector3(0, -0.2, 1), Vector3(-0.1, -0.1, 1)],
			"thigh": [Vector3(0.08, -0.05, -1), Vector3(0.1, -0.1, -1)], "shin": [Vector3(0, 0.05, -1), Vector3(0, 0.1, -1)]},
	"in": {"spine": Vector3(0, 0.75, 1), "neck": Vector3(0, 0.6, 1), "arm": [Vector3(0.2, -0.1, 1), Vector3(0.2, -0.3, 1)], "fore": [Vector3(0, 0.1, 1), Vector3(0, 0.0, 1)],
			"thigh": [Vector3(0.1, -0.5, 0.8), Vector3(0.1, -0.5, 0.6)], "shin": [Vector3(0, -0.5, -0.9), Vector3(0, -0.5, -0.9)]},
	"over": {"spine": Vector3(0, -0.3, 1), "neck": Vector3(0, 0.8, 1), "arm": [Vector3(0.2, -1, 0.45), Vector3(0.2, -1, 0.15)], "fore": [Vector3(0, -1, 0.3), Vector3(0, -1, 0.1)],
			"thigh": [Vector3(0.05, 0.1, -1), Vector3(0.08, -0.1, -1)], "shin": [Vector3(0, 0.1, -1), Vector3(0, 0.3, -1)]},
	"a": {"spine": Vector3(0.05, 0.22, 1), "neck": Vector3(0, 1, 0.75), "arm": [Vector3(0.2, -0.8, 0.6), Vector3(0.25, -1, -0.25)], "fore": [Vector3(0, -1, 0.45), Vector3(0, -1, 0.25)],
			"thigh": [Vector3(0.12, -1, -0.3), Vector3(0.12, -0.9, 0.5)], "shin": [Vector3(0, 0.0, -1), Vector3(0, -0.12, -1)]},
	"b": {"spine": Vector3(0, 0.18, 1), "neck": Vector3(0, 1, 0.95), "arm": [Vector3(0.22, -1, 0.15), Vector3(0.3, -0.6, 0.45)], "fore": [Vector3(0, -1, 0.35), Vector3(0, -0.7, 0.8)],
			"thigh": [Vector3(0.12, -0.8, 0.25), Vector3(0.12, -1, 0.1)], "shin": [Vector3(0, 0.15, -1), Vector3(0, 0.0, -1)]},
	"knee": {"spine": Vector3(0, 1, 0.45), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.25, -0.8, 0.6), Vector3(0.25, -1, 0.1)], "fore": [Vector3(-0.1, -0.35, 1), Vector3(0, -1, 0.4)],
			"thigh": [Vector3(0.12, -0.2, 1), Vector3(0.1, -1, -0.05)], "shin": [Vector3(0, -1, -0.05), Vector3(0, 0.0, -1)]},
	"half": {"spine": Vector3(0, 1, 0.55), "neck": Vector3(0, 1, 0.3), "arm": [Vector3(0.25, -1, 0.35), Vector3(0.25, -1, 0.2)], "fore": [Vector3(0, -1, 0.4), Vector3(0, -1, 0.4)],
			"thigh": [Vector3(0.1, -1, 0.65), Vector3(0.1, -1, 0.4)], "shin": [Vector3(0, -1, -0.2), Vector3(0, -1, -0.55)]},
}
## The clips: [time, pose] ("-x" = pose x with left and right changed).
const CLIPS := {
	"kick": [[0.0, "cock"], [0.3, "cock"], [0.4, "hit"], [0.52, "hit"], [0.85, "cock"], [1.0, "cock"], [1.09, "hit"], [1.4, "hit"], [1.65, "cock"]],
	"out_low": [[0.0, "reach"], [0.55, "reach"], [1.1, "over"], [1.35, "over"], [1.9, "a"]],
	"out": [[0.0, "in"], [0.55, "over"], [1.25, "over"], [1.9, "a"]],
	"crawl": [[0.0, "a"], [0.3, "b"], [0.6, "-a"], [0.9, "-b"], [1.2, "a"]],
	"rise": [[0.0, "a"], [0.55, "knee"], [0.95, "knee"], [1.5, "half"]],
}


static func on() -> bool:
	return Config.has_value("d19_crawl", "enabled") and bool(Config.value("d19_crawl", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d19_crawl", key))


# --- the clips -----------------------------------------------------------------------------

static func make(rig: D4Rig) -> void:
	if rig.anim.has_animation("d19/out"):
		return
	var lib := AnimationLibrary.new()
	for k: String in CLIPS:
		lib.add_animation(k, _clip(rig, CLIPS[k], k == "crawl"))
	rig.anim.add_animation_library("d19", lib)


static func _clip(rig: D4Rig, keys: Array, loop: bool) -> Animation:
	var idle := rig.anim.get_animation("idle")
	var out := Animation.new()
	out.length = float((keys[-1] as Array)[0])
	out.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tracks := {}
	var hips := -1
	for t in idle.get_track_count():
		var type := idle.track_get_type(t)
		var bone := String(idle.track_get_path(t)).get_slice(":", 1)
		if type == Animation.TYPE_ROTATION_3D or (type == Animation.TYPE_POSITION_3D and bone == B + "Hips"):
			var n := out.add_track(type)
			out.track_set_path(n, idle.track_get_path(t))
			if type == Animation.TYPE_ROTATION_3D:
				tracks[bone] = n
			else:
				hips = n
	for key: Array in keys:
		var rot := _pose(rig, str(key[1]))
		for bone: String in tracks:
			out.rotation_track_insert_key(tracks[bone], key[0], (rot[bone] as Quaternion).normalized())
		out.position_track_insert_key(hips, key[0], Vector3(0, _height(rig, rot) / rig.skeleton.motion_scale, 0))
	return out


static func _pose(rig: D4Rig, named: String) -> Dictionary:
	var swap := named.begins_with("-")
	var p: Dictionary = POSES[named.trim_prefix("-")]
	var rot := {}
	var idle := rig.anim.get_animation("idle")
	for t in idle.get_track_count():
		if idle.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			rot[String(idle.track_get_path(t)).get_slice(":", 1)] = idle.track_get_key_value(t, 0)
	var spine := (p.spine as Vector3) * Vector3(-1.0 if swap else 1.0, 1, 1)
	for pair: Array in [["Hips", "Spine"], ["Spine", "Spine1"], ["Spine1", "Spine2"]]:
		rig._aim_bone(rot, B + pair[0], B + pair[1], spine.normalized())
	rig._aim_bone(rot, B + "Neck", B + "Head", (p.neck as Vector3).normalized())
	for i in 2:
		var side: String = ["Left", "Right"][i]
		var k := 1 - i if swap else i
		var mirror := Vector3(1.0 if i == 0 else -1.0, 1, 1)
		var shin: Vector3 = p.shin[k]
		var foot := Vector3(0, -0.15, -1) if shin.z < -0.7 else Vector3(0, -0.15, 1)
		for a: Array in [["Arm", "ForeArm", p.arm[k]], ["ForeArm", "Hand", p.fore[k]], ["UpLeg", "Leg", p.thigh[k]], ["Leg", "Foot", shin], ["Foot", "ToeBase", foot]]:
			rig._aim_bone(rot, B + side + str(a[0]), B + side + str(a[1]), ((a[2] as Vector3) * mirror).normalized())
	return rot


## How high the hips are when his lowest hand, knee or foot is on the ground.
static func _height(rig: D4Rig, rot: Dictionary) -> float:
	var sk := rig.skeleton
	var places := {}
	var low := INF
	for i in sk.get_bone_count():
		var bone := sk.get_bone_name(i)
		var parent := sk.get_bone_parent(i)
		var turn := Basis((rot.get(bone, sk.get_bone_rest(i).basis.get_rotation_quaternion()) as Quaternion).normalized())
		var here := Transform3D(turn, Vector3.ZERO if parent < 0 else sk.get_bone_rest(i).origin)
		if parent >= 0:
			here = (places[parent] as Transform3D) * here
		places[i] = here
		low = minf(low, here.origin.y)
	return 0.075 - low


# --- one person ------------------------------------------------------------------------------

## `points` on the ground: [in the car, outside the window, ..., where he rises].
static func start(rig: D4Rig, points: Array, door := {}) -> Dictionary:
	rig.position = points[0]
	var to: Vector3 = points[1] - points[0]
	rig.rotation.y = atan2(-to.x, -to.z)
	rig.visible = true
	rig.process_mode = Node.PROCESS_MODE_INHERIT
	rig._last_position = rig.global_position
	if not door.is_empty():
		var way := to.normalized()
		var seat: Vector3 = points[0] - way * 0.42
		rig.position = seat + Vector3.UP * (SEAT - HIDE)
		_snap(rig, "d19/kick")
		return {"rig": rig, "points": points.slice(1), "phase": "kick", "t": 0.0, "from": points[0], "seat": seat, "door": door, "blows": 0, "up": SEAT}
	if D19Door.on():  # the door is open already
		rig.position.y -= HIDE
		_snap(rig, "d19/out_low")
		return {"rig": rig, "points": points.slice(1), "phase": "out", "t": 0.0, "from": points[0], "up": SEAT}
	rig.play("d19/out", 1.0, 0.0)
	return {"rig": rig, "points": points.slice(1), "phase": "out", "t": 0.0, "from": points[0]}


## A clip at once, without D4Rig's blending (from his back to his front that would lift him
## through the roof).
static func _snap(rig: D4Rig, clip: String) -> void:
	rig.play(clip)
	rig.anim.stop()
	rig.anim.play(clip, 0.0)
	rig.anim.advance(0.0)


static func step(m: Dictionary, delta: float) -> bool:
	var r: D4Rig = m.rig
	m.t += delta
	match str(m.phase):
		"kick":
			while int(m.blows) < 2 and m.t >= float(BLOWS[m.blows]):
				m.blows += 1
				D19Door.kick(m.door.car, m.door.side, m.blows)
				if m.door.has("blow"):
					(m.door.blow as Callable).call(m.blows)
			r.position = (m.seat as Vector3).lerp(m.from, 1.2 * smoothstep(0.98, 1.09, m.t) * (1.0 - smoothstep(1.4, 1.65, m.t))) + Vector3.UP * SEAT
			if m.t < 0.1 or m.t > 1.62:  # (in the dark he turns over: hands first next)
				r.position.y -= HIDE
			if m.t >= 1.85:
				m.phase = "out"
				m.t = 0.0
				_snap(r, "d19/out_low")
		"out":
			r.position = (m.from as Vector3).lerp(m.points[0], smoothstep(0.1, 1.9, m.t)) + Vector3.UP * float(m.get("up", 0.0)) * (1.0 - clampf((m.t - 0.55) / 0.55, 0.0, 1.0))
			if m.has("up") and m.t < 0.1:
				r.position.y -= HIDE
			if m.t >= 1.9:
				(m.points as Array).pop_front()
				m.phase = "crawl"
				r.play("d19/crawl", _f("speed") / 0.75)
		"crawl":
			var to: Vector3 = (m.points as Array)[0] - r.position
			to.y = 0.0
			var go := _f("speed") * delta
			if to.length() <= go:
				(m.points as Array).pop_front()
				if (m.points as Array).is_empty():
					m.phase = "rise"
					m.t = 0.0
					r.play("d19/rise")
				return false
			r.position += to.normalized() * go
			r.rotation.y = lerp_angle(r.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-3.5 * delta))
		"rise":
			return m.t >= 1.5
	return false
