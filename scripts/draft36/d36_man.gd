class_name D36Man
extends Node3D
## Draft 36: one person in a scripted part of the finale: a guard, a rebel, a friend. He is moved along lines and curves by awaits that
## end at once (false) when the part begins anew (`host.turn` has changed). His -z is where he looks. Moves of the rebels: climb, over,
## leap_on, choke, signal; speeds: [d36_cover].

var host: Node              # D36Mission: `turn`, signal tick(delta)
var rig: D4Rig
var home := Vector3.ZERO
var home_yaw := 0.0
var doing := "hg/watch"     # what a guard does at his place
var alive := true
var held := false           # a rebel has him
var steps: D36Steps

static var _lib: AnimationLibrary


static func c_(key: String) -> float:
	return float(Config.value("d36_cover", key))


static func make(h: Node, r: D4Rig, named: String) -> D36Man:
	var m := D36Man.new()
	m.host = h
	m.name = named
	m.rig = r
	h.add_child(m)
	m.add_child(r)
	return m


## The clips the parts of the finale need.
func moves() -> void:
	D24Rebel.give(rig)
	var c := D20Capture.new()
	c._give(rig)
	c.free()
	if _lib == null:
		_lib = AnimationLibrary.new()
		var up := {"spine": Vector3(0, 1, 0.12), "chest": Vector3(0, 1, 0.1), "neck": Vector3(0, 1, 0.05), "arm": [Vector3(0.3, -0.85, 0.3), Vector3(0.75, 0.35, 0.2)], "fore": [Vector3(-0.1, -0.5, 0.8), Vector3(0.05, 1, 0.05)]}
		var on := up.duplicate()
		on["arm"] = [Vector3(0.3, -0.85, 0.3), Vector3(0.2, 0.25, 1)]
		on["fore"] = [Vector3(-0.1, -0.5, 0.8), Vector3(0.05, 0.15, 1)]
		for e: Array in [["d36_up", up], ["d36_on", on]]:
			(e[1] as Dictionary).merge(D20Capture.LEGS["wide"])
			D19Moves.extra[e[0]] = e[1]
		_lib.add_animation("signal", D19Moves._clip(rig, [[0.0, "d36_up", [0, 0, 0]], [0.75, "d36_up", [0, 0, 0]], [0.95, "d36_on", [2, -10, 0]], [1.2, "d36_on", [0, 0, 0]], [1.45, "d36_on", [2, 0, 0]], [1.8, "d36_on", [0, 0, 0]]], false))
	D4Animations.more["d36"] = _lib
	if not rig.anim.has_animation_library("d36"):
		rig.anim.add_animation_library("d36", _lib)


func put(p: Vector3, yaw: float) -> void:
	position = p
	rotation = Vector3(0, yaw, 0)


## A guard at his place as in the beginning.
func reset() -> void:
	alive = true
	held = false
	visible = true
	put(home, home_yaw)
	rig.process_mode = Node.PROCESS_MODE_INHERIT
	rig.play(doing, 1.0, fmod(absf(home.x * 0.37 + home.z * 0.71), 1.4))


## Far off and nobody looks: he stands still and costs nothing.
func rest(yes: bool) -> void:
	rig.process_mode = Node.PROCESS_MODE_DISABLED if yes else Node.PROCESS_MODE_INHERIT


func head() -> Vector3:
	return position + Vector3.UP * (1.62 if alive else 0.3)


func face(to: Vector3) -> void:
	var d := to - position
	if Vector2(d.x, d.z).length() > 0.05:
		rotation.y = atan2(-d.x, -d.z)


# --- moving; every one of these gives false when the part began anew ----------------------------------------------------------------------

func wait(seconds: float) -> bool:
	var me: int = host.turn
	while seconds > 0.0:
		var d: float = await host.tick
		if host.turn != me:
			return false
		seconds -= d
	return true


## In `t` seconds to `to`; `bow`: so much higher in the middle.
func glide(to: Vector3, t: float, bow := 0.0) -> bool:
	var me: int = host.turn
	var from := position
	var k := 0.0
	while k < 1.0:
		var d: float = await host.tick
		if host.turn != me:
			return false
		k = minf(k + d / maxf(t, 0.01), 1.0)
		position = from.lerp(to, k) + Vector3.UP * bow * 4.0 * k * (1.0 - k)
	return true


func turn_to(p: Vector3, t: float) -> bool:
	var me: int = host.turn
	var from := rotation.y
	var d0 := p - position
	var goal := atan2(-d0.x, -d0.z)
	var k := 0.0
	while k < 1.0:
		var d: float = await host.tick
		if host.turn != me:
			return false
		k = minf(k + d / t, 1.0)
		rotation.y = lerp_angle(from, goal, smoothstep(0.0, 1.0, k))
	return true


## Along these places with a running or walking clip.
func go(points: Array, speed: float, clip: String, pace := 1.0) -> bool:
	rig.play(clip, pace)
	for p: Vector3 in points:
		if position.distance_to(p) < 0.05:
			continue
		face(p)
		if not await glide(p, position.distance_to(p) / speed):
			return false
	return true


## Straight up the wall at x of the back of a roof, running; then he hangs from the edge, only his eyes could look over.
func climb(x: float, r: Rect2, high: float) -> bool:
	var z := r.end.y + 0.42
	if not await go([Vector3(x, 0, z)], c_("run"), "pk/sprint"):
		return false
	rotation.y = 0.0
	rig.in_air = true
	rig.play("pk/wallrun", 1.6)
	if not await glide(Vector3(x, high - 1.15, z), (high - 1.15) / c_("climb")):
		return false
	rig.play("pk/hang")
	return true


## Over the low wall and down behind it without a sound.
func over(r: Rect2, high: float) -> bool:
	rig.play("pk/mantle", 1.35, 0.4)
	if not await glide(Vector3(position.x, high + 0.9, r.end.y - 0.1), 0.42):
		return false
	rig.in_air = false
	rig.play("pal/low")
	return await glide(Vector3(position.x, high, r.end.y - 1.2), 0.24, 0.1)


## The other way: over the wall and down the ladder, faster than one falls asleep.
func down(x: float, r: Rect2, high: float) -> bool:
	if not await go([Vector3(x, high, r.end.y - 1.2)], c_("run"), "pk/sprint"):
		return false
	rig.play("pk/vault", 1.5, 0.1)
	if not await glide(Vector3(x, high, r.end.y + 0.42), 0.4, 1.1):
		return false
	rotation.y = 0.0
	rig.in_air = true
	rig.play("pk/hang")
	if not await glide(Vector3(x, 0.05, r.end.y + 0.42), high / c_("slide_down")):
		return false
	rig.in_air = false
	position.y = 0.0
	return true


## Behind him: an arm round his neck; both go down together, so that the body makes no sound.
func choke(g: D36Man) -> bool:
	if not g.alive:
		return true
	g.held = true
	var way := -g.basis.z
	var fast := c_("choke")
	rotation.y = g.rotation.y
	rig.play("hg/choke", fast, 0.0)
	g.rig.play("hg/choked", fast, 0.0)
	if not await glide(g.position - way * 0.4, 0.14):
		return false
	if not await wait(2.0 / fast):
		return false
	g.lie()
	rig.play("pal/low")
	return true


## From the higher roof on to him.
func leap_on(g: D36Man, t: float, clip: String) -> bool:
	if g.alive:
		g.held = true
	var to := g.position
	face(to)
	rig.in_air = true
	rig.play(clip, rig.length_of(clip) / t, 0.0)
	if not await glide(to + Vector3.UP * (0.7 if g.alive else 0.0), t, c_("leap_high")):
		return false
	rig.in_air = false
	if not g.alive:
		rig.play("pk/roll", 1.4)
		return await wait(0.5)
	g.rotation.y = rotation.y
	g.rig.play("hg/choked", 2.0, 0.72)
	rig.play("hg/choke", 1.3, 0.72)
	if not await glide(to + basis.z * 0.35, 0.12) or not await wait(0.75):
		return false
	g.lie()
	rig.play("pal/low")
	return true


func lie() -> void:
	alive = false
	held = false
	rig.play("hg/asleep")


## From a roof or a wall down to the ground, on both feet, a roll.
func jump(to: Vector3) -> bool:
	face(to)
	rig.in_air = true
	var fall := position.y - to.y
	var t := 0.45 + sqrt(maxf(fall, 0.0)) * 0.24
	rig.play("pk/leap", rig.length_of("pk/leap") / t, 0.0)
	var me: int = host.turn
	var from := position
	var k := 0.0
	while k < 1.0:
		var d: float = await host.tick
		if host.turn != me:
			return false
		k = minf(k + d / t, 1.0)
		position = Vector3(lerpf(from.x, to.x, minf(k * 1.3, 1.0)), from.y - fall * k * k + 0.9 * 4.0 * k * (1.0 - k), lerpf(from.z, to.z, minf(k * 1.3, 1.0)))
	rig.in_air = false
	D36Steps.cue("pk_roll", 0.8, position, host.scene.walk.at)
	rig.play("pk/roll", 1.5, 0.0)
	return await wait(0.42)


## Hit by the silenced rifle.
func shot() -> void:
	alive = false
	rig.process_mode = Node.PROCESS_MODE_INHERIT
	rig.play("hg/choked", 2.6, 1.05)
	await host.get_tree().create_timer(0.5, false).timeout
	if not alive:
		rig.play("hg/asleep")
