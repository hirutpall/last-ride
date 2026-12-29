class_name D22Disarm
extends Node
## Draft 22, open combat: Player 1 has no gun (none yet, or the empty one is thrown). His first attack on a guard
## with a gun takes it from him: he runs up to him, his left hand catches the wrist with the gun and turns it
## outwards, the right fist goes into his face, the right hand takes the gun; the guard falls on his back, gets up
## dazed and has only his fists. In Player 1's hand every gun is the silenced pistol. A guard without a gun gets the
## fist (`hit`): he falls, after [d22_disarm] blows of them he is dead.
## D22Take asks target() and calls go() (F, the red button); D22Pistol.shoot too, when the gun is thrown.

const SECONDS := 1.18
const STRIKE := 0.52
const GRAB := 0.76
## As D22Rush.KILLS: [when, metres from him, to his right]; left: [when, what he holds, how much, hand].
const ME := [[0.17, 0.98, -0.05], [0.34, 0.80, 0.0], [0.48, 0.60, -0.05], [0.60, 0.60, 0.0], [0.80, 0.60, 0.0], [1.18, 1.10, 0.0]]
const HE := [[0.17, 0.0, 0.0], [0.52, 0.0, 0.0], [0.66, -0.04, 0.0], [0.84, -0.04, 0.0]]
const LEFT := [[0.06, "wrist", 0.0, "open"], [0.18, "wrist", 1.0, "clutch"], [0.82, "wrist", 1.0, "clutch"], [0.94, "wrist", 0.0, "open"]]
const TOPS := {
	"cock": {"spine": Vector3(0, 1, 0.16), "chest": Vector3(0, 1, 0.14), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.55, -0.15, 0.85), Vector3(0.55, -0.55, -0.7)], "fore": [Vector3(0.35, 0.75, 0.5), Vector3(-0.1, 0.35, 1)]},
	"fist": {"spine": Vector3(0, 1, 0.26), "chest": Vector3(0, 1, 0.34), "neck": Vector3(0, 1, -0.05), "arm": [Vector3(0.55, -0.15, 0.85), Vector3(0.05, 0.1, 1)], "fore": [Vector3(0.35, 0.75, 0.5), Vector3(-0.12, 0.12, 1)]},
	"grab": {"spine": Vector3(0, 1, 0.2), "chest": Vector3(0, 1, 0.24), "neck": Vector3(0, 1, 0.1), "arm": [Vector3(0.55, -0.15, 0.85), Vector3(-0.2, -0.2, 1)], "fore": [Vector3(0.35, 0.75, 0.5), Vector3(-0.45, 0.35, 0.9)]},
	"pull": {"spine": Vector3(0, 1, 0.06), "chest": Vector3(0, 1, 0.04), "neck": Vector3(0, 1, 0.12), "arm": [Vector3(0.3, -0.5, 0.75), Vector3(0.45, -0.8, -0.2)], "fore": [Vector3(0.0, 0.3, 1), Vector3(-0.1, 0.5, 0.9)]},
	"v_turned": {"spine": Vector3(0.1, 1, -0.02), "chest": Vector3(0.2, 1, 0.0), "neck": Vector3(0.2, 1, 0.1), "arm": [Vector3(0.5, -0.8, 0.1), Vector3(0.85, 0.05, 0.6)], "fore": [Vector3(0.2, -0.5, 0.8), Vector3(0.6, 0.6, 0.55)]},
	"v_struck": {"spine": Vector3(0.05, 1, -0.2), "chest": Vector3(0.1, 1, -0.3), "neck": Vector3(0.1, 1, -0.85), "arm": [Vector3(0.8, -0.4, -0.1), Vector3(0.8, 0.05, 0.6)], "fore": [Vector3(0.4, 0.4, 0.5), Vector3(0.45, 0.55, 0.65)]},
}
const CLIPS := {
	"me": [[0.0, "@low", "r1", [4, 0, 0]], [0.17, "@ward", "step", [6, -14, 0]], [0.32, "@ward", "wide", [2, 8, 0]], [0.42, "cock", "wide", [0, -26, 0]], [STRIKE, "fist", "step", [7, 22, 0]], [0.60, "fist", "step", [7, 20, 0]],
		[0.70, "grab", "wide", [3, 6, 0]], [0.80, "grab", "wide", [2, 4, 0]], [0.94, "pull", "soft", [-3, -14, 0]], [SECONDS, "@stand", "soft", [0, 0, 0]]],
	"him": [[0.0, "@v_aim", "wide", [0, 0, 0]], [0.16, "@v_aim", "wide", [0, 0, 0]], [0.32, "v_turned", "wide", [-2, 10, 0]], [0.50, "v_turned", "wide", [-4, 12, 2]], [0.58, "v_struck", "soft", [-9, 8, 3]], [0.72, "v_struck", "soft", [-3, 6, 2]], [0.86, "v_struck", "soft", [-6, 0, 2]]],
	"hit": [[0.0, "@run_m", "step", [4, -10, 0]], [0.12, "cock", "wide", [0, -30, 0]], [0.24, "fist", "step", [8, 26, 0]], [0.34, "fist", "step", [8, 26, 0]], [0.6, "@stand", "soft", [0, 0, 0]]],
}

static var _lib: AnimationLibrary

var pistol: D22Pistol
var watch: D22Watch
var walk: D22Walk
var on := false
var last := {}           # for tests: how near the hands came


static func _f(key: String) -> float:
	return float(Config.value("d22_disarm", key))


static func allowed() -> bool:
	return Config.has_value("d22_disarm", "enabled") and bool(Config.value("d22_disarm", "enabled"))


static func give(rig: D4Rig) -> void:
	if _lib == null:
		_lib = AnimationLibrary.new()
		for k: String in CLIPS:
			var keys := []
			for e: Array in CLIPS[k]:
				var top := str(e[1])
				var pose := ((D22Rush.TOPS[top.substr(1)] if top.begins_with("@") else TOPS[top]) as Dictionary).duplicate()
				pose.merge(D22Rush.LEGS[e[2]] if D22Rush.LEGS.has(e[2]) else D20Capture.LEGS[e[2]])
				var named := "disarm_%s_%s" % [top.trim_prefix("@"), e[2]]
				D19Moves.extra[named] = pose
				keys.append([e[0], named, e[3]])
			_lib.add_animation(k, D19Moves._clip(rig, keys, false))
	D4Animations.more["disarm"] = _lib
	if not rig.anim.has_animation_library("disarm"):
		rig.anim.add_animation_library("disarm", _lib)


func begin(p: D22Pistol) -> void:
	pistol = p
	watch = p.watch
	walk = p.walk


func ready() -> bool:
	return allowed() and not on and pistol.bare() and watch.arena == null and not walk.busy and not walk.scoped and not walk.flying and walk.ui.visible and not (watch.sniper and (watch.sniper._down or watch.sniper.carrying))


## Whom he gets at now: before him, or close by; rather one with a gun.
func target() -> D22Sentry:
	if not ready():
		return null
	var best: D22Sentry = null
	var least := INF
	var ahead := walk.facing if walk._speed > 0.4 else Vector3.FORWARD.rotated(Vector3.UP, walk.yaw)
	for g in watch.guards:
		if not g.alive() or g.held or not g.shown or g.rig == null or g.stun > 0.0 or g is D22SniperMan or absf(g.position.y - walk.at.y) > 0.7:
			continue
		if not g.armed and g.mode != D22Sentry.Mode.SHOOT:
			continue
		var d := (g.position - walk.at) * Vector3(1, 0, 1)
		var far := d.length()
		if far > _f("reach") or far > 1.5 and d.normalized().dot(ahead) < 0.25:
			continue
		var worth := far + (0.0 if g.armed else 1.2)
		if worth < least and watch.ray(walk.at + Vector3.UP * 0.9, g.position + Vector3.UP * 0.9).is_empty() and D41Gap.can(walk, g):
			least = worth
			best = g
	return best


func go(g: D22Sentry) -> void:
	if on or g == null:
		return
	on = true
	g.remove_meta("dying")
	walk.busy = true
	walk.running = false
	walk.cover.leave()
	var armed := g.armed
	if watch.first:
		watch.first.done("disarm" if armed else "fist")
	give(walk.rig)
	give(g.rig)
	D22Rush.give(walk.rig)
	D22Rush.give(g.rig)
	D22Reload.of(g.rig).stop()
	D22Doings.hold(g.rig, "")
	g._rouse()
	g._way.clear()
	g.held = true
	g._icon.visible = false
	walk.rig.anim.speed_scale = 1.0
	g.rig.anim.speed_scale = 1.0
	await _run_up(g, 1.15 if armed else 0.95)
	if not _stopped(g):
		if armed:
			await _take_it(g)
		else:
			await _hit(g)
	D22Reload.of(walk.rig).let_go()
	D22Hands.pose(walk.rig, 0, "rest")
	if is_instance_valid(g):
		D22Reload.of(g.rig).let_go()
		if g.alive() and g.held and g.mode != D22Sentry.Mode.DOWN and not g.has_meta("dying"):
			g.held = false
	on = false
	if not watch.sniper._down:
		D41Gap.rescue(walk)
		walk._after()


func _stopped(g: D22Sentry) -> bool:
	return watch.sniper._down or not is_instance_valid(g) or not g.alive()


func _run_up(g: D22Sentry, short: float) -> void:
	await D41Gap.over(walk, g, short)      # (he is on another roof)
	walk.rig.play("rush/rush", 1.25, 0.08)
	AudioCues.play("dash_whoosh", 1.2)
	var t := 0.0
	while t < 1.0 and not _stopped(g):
		var d := (g.position - walk.at) * Vector3(1, 0, 1)
		if d.length() <= short + 0.03:
			break
		walk._face(d.normalized())
		walk.facing = d.normalized()
		walk.at += d.normalized() * minf(_f("run") * get_physics_process_delta_time(), d.length() - short)
		walk.rig.position = walk.at
		g.rotation.y = lerp_angle(g.rotation.y, atan2(d.x, d.z), 0.2)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()


func _take_it(g: D22Sentry) -> void:
	var way := ((g.position - walk.at) * Vector3(1, 0, 1)).normalized()
	var right := way.cross(Vector3.UP)
	var stood := g.position
	var off := walk.at - stood
	var mine: Array = [[0.0, -off.dot(way), off.dot(right)]] + ME
	var me := D22Reload.of(walk.rig)
	var he := D22Reload.of(g.rig)
	var from := walk.rig.rotation.y
	var his := g.rotation.y
	var t := 0.0
	var caught := false
	var struck := false
	var taken := false
	last = {"wrist": INF, "fist": INF, "gun": INF}
	pistol.rush.solo = true  # (the camera goes to the side, as in the kills of D22Rush)
	pistol.rush.men = [g] as Array[D22Sentry]
	pistol.rush._now = g
	pistol.rush._look(way, 1.0)
	walk.rig.play("disarm/me", 1.0, 0.1)
	g.rig.play("disarm/him", 1.0, 0.08)
	print("[D22Disarm] takes the gun of %s (d22_disarm.gd _take_it; [d22_disarm])" % g.name)
	while t < SECONDS and not _stopped(g):
		await get_tree().process_frame
		if _stopped(g):
			break
		t += get_process_delta_time()
		var y := walk.at.y
		walk.at = stood - way * D22Reload._num(mine, t, 1) + right * D22Reload._num(mine, t, 2)
		walk.at.y = y
		walk.rig.position = walk.at
		walk.rig.rotation.y = lerp_angle(from, atan2(-way.x, -way.z), smoothstep(0.0, 0.14, t))
		if t < GRAB + 0.1:
			g.position = stood - way * D22Reload._num(HE, t, 1) + right * D22Reload._num(HE, t, 2)
			g.rotation.y = lerp_angle(his, atan2(way.x, way.z), smoothstep(0.0, 0.16, t))
		pistol.rush._my_left(g, me, LEFT, t)
		var face := watch.to_global(D22Pistol.head(g)) - way * 0.13
		var hand := (g.rig.joints["r_wrist"] as Node3D).global_position
		var fist := smoothstep(STRIKE - 0.12, STRIKE - 0.03, t) * (1.0 - smoothstep(STRIKE + 0.03, STRIKE + 0.10, t))
		var grab := smoothstep(GRAB - 0.14, GRAB - 0.03, t) * (1.0 - smoothstep(GRAB + 0.03, GRAB + 0.16, t))
		# The left hand pulls the hand with the gun in between them, there the right one gets at it.
		he.hold_right(watch.to_global(walk.at + way * 0.44 - right * 0.16 + Vector3.UP * 1.28), smoothstep(STRIKE + 0.02, GRAB - 0.06, t) * (1.0 - smoothstep(GRAB + 0.02, GRAB + 0.12, t)))
		me.hold_right(face if fist > 0.0 else hand + way * 0.05, maxf(fist, grab))
		D22Hands.pose(walk.rig, 1, "grip" if t > GRAB or fist > 0.0 else "open" if t > STRIKE + 0.1 else "grip")
		var palm := (walk.rig.joints["r_wrist"] as Node3D).global_position
		last["wrist"] = minf(last["wrist"], (walk.rig.joints["l_wrist"] as Node3D).global_position.distance_to(hand))
		if absf(t - STRIKE) < 0.08:
			last["fist"] = minf(last["fist"], palm.distance_to(face))
		if absf(t - GRAB) < 0.08:
			last["gun"] = minf(last["gun"], palm.distance_to(hand))
		if t > 0.2 and not caught:
			caught = true
			AudioCues.play("fin_grab", 1.2)
			walk.jolt(0.08, 1.5)
			he.hit(way, 7.0)
		if t > STRIKE and not struck:
			struck = true
			AudioCues.play("hit_cloth", 0.7)
			AudioCues.play("driver_hurt", 1.05)
			walk.jolt(0.14, 2.0)
			D22Flinch.of(g.rig).hit("head", way, 1.0)
			pistol._blood(D22Pistol.head(g))
		if t > GRAB and not taken:
			taken = true
			g.arm(false)
			pistol.gets(int(_f("bullets")))
			pistol._gun.visible = true
			AudioCues.play("stick_take", 1.2)
			AudioCues.play("fin_joint_crack", 1.5)
		if t > GRAB + 0.1 and g.held:
			g.held = false
			pistol._knock(g, way)
	pistol.rush.solo = false
	pistol.rush._now = null
	if is_instance_valid(g):
		g.visible = g.shown


func _hit(g: D22Sentry) -> void:
	var way := ((g.position - walk.at) * Vector3(1, 0, 1)).normalized()
	walk._face(way)
	walk.rig.play("disarm/hit", 1.0, 0.06)
	var me := D22Reload.of(walk.rig)
	var t := 0.0
	var struck := false
	while t < 0.6 and not _stopped(g):
		await get_tree().process_frame
		if _stopped(g):
			break
		t += get_process_delta_time()
		me.hold_right(watch.to_global(D22Pistol.head(g)) - way * 0.13, smoothstep(0.14, 0.24, t) * (1.0 - smoothstep(0.28, 0.36, t)))
		if t > 0.24 and not struck:
			struck = true
			var n := int(g.get_meta("blows", 0)) + 1
			g.set_meta("blows", n)
			AudioCues.play("hit_cloth", 0.7)
			if n >= int(_f("blows")):
				g.set_meta("blows", 0)
				g.set_meta("dying", true)
				pistol.falls(g)
			else:
				g.held = false
				pistol._knock(g, way)
