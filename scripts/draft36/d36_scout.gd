class_name D36Scout
extends Node3D
## Draft 36, M3, first half: on the high-rise. A few words, then the binoculars: he holds the picture on three things until each ring is
## full: the men on roofs and towers, the Mafia Boss who goes into the ship, the locked entrance. Then Basava gives him the silenced
## sniper rifle. Words and times: [d36_scout].

var mission: D36Mission
var boss: D36Man
var men: Array[D36Man] = []      # two with the boss
var looks := 0                   # Draft 41 (D41Guide): which of the three
var _open: MeshInstance3D        # the door of the ship while he goes in
var _cam: Camera3D
var _box: D18Box
var _gun: Node3D
var _mine: Node3D


static func s_(key: String) -> Variant:
	return Config.value("d36_scout", key)


func make() -> void:
	D22Doings.give(mission.scene.walk.rig)
	for i in 3:
		var r: D4Rig = D20Capture.golden_boss() if i == 0 else D22Guard._man(i + 30)
		var m := D36Man.make(mission, r, ["Boss", "BossMan1", "BossMan2"][i])
		m.moves()
		mission.scene.port.shape_light(r)
		m.visible = false
		m.rest(true)
		if i == 0:
			boss = m
		else:
			men.append(m)
	var b := BoxMesh.new()
	b.size = Vector3(2.2, 2.5, 0.06)
	_open = MeshInstance3D.new()
	_open.mesh = b
	_open.material_override = D18Shapes.material(Color(1.0, 0.72, 0.4), 0.9, 0.0, 1.2)
	_open.position = D36Plan.ENTRANCE + Vector3(0, 1.25, -0.52)
	_open.visible = false
	add_child(_open)
	_cam = Camera3D.new()
	_cam.fov = 44.0
	_cam.near = 0.08
	add_child(_cam)


func tidy() -> void:
	if _box:
		_box.queue_free()
		_box = null
	for m: D36Man in [boss] + men:
		m.visible = false
		m.rest(true)
	_open.visible = false
	for n: Node in [_gun, _mine]:
		if is_instance_valid(n):
			n.queue_free()
	for r in mission.rebels:
		r.rig.play("jl/stand")


func play() -> void:
	var me := mission.turn
	var walk := mission.scene.walk
	var eye := mission.eye
	mission.scene.show_test(false)
	mission.up_here(true)
	mission.cover.show_all()
	walk.put(D36Plan.START + Vector3(0, 0, 0.6), 0.0)
	walk.busy = true
	walk.filmed = true
	walk.ui.visible = false
	_cam.environment = walk.cam.environment
	_cam.far = walk.cam.far
	_cam.make_current()
	if not await _talk(s_("first"), me):
		return
	# --- the binoculars
	eye.start("glass", D36Plan.START + Vector3(0, 1.62, -0.5))
	mission.up_here(false)
	eye.look(Vector3(0, 6, 40))
	for k in 3:
		eye.say("", str((s_("tasks") as Array)[k]))
		if k == 1:
			_boss_goes()
		if not await _hold(k, me):
			return
		var l: Array = (s_("found") as Array)[k]
		eye.say(l[0], l[1])
		if k == 1 and not await _watch_him(me):
			return
		if not await boss.wait(float(s_("pause"))):
			return
	eye.stop()
	tidy()
	# --- the rifle
	mission.up_here(true)
	walk.busy = true
	walk.filmed = true
	walk.ui.visible = false
	_cam.make_current()
	_gun = D22Sniper.give_rifle(mission.rebels[0].rig)
	var lines: Array = s_("rifle")
	if not await _talk(lines.slice(0, 2), me):
		return
	if is_instance_valid(_gun):
		_gun.queue_free()
	_mine = D22Sniper.give_rifle(walk.rig)
	mission.scene.port.shape_light(walk.rig)
	AudioCues.play("stick_take", 0.7)
	if not await _talk(lines.slice(2), me):
		return
	if is_instance_valid(_mine):
		_mine.queue_free()


## Lines [who, words, seconds, to whom]; the camera over the shoulder of the one who listens.
func _talk(lines: Array, me: int) -> bool:
	_box = D18Box.new()
	add_child(_box)
	await get_tree().process_frame
	for l: Array in lines:
		if mission.turn != me or not is_inside_tree():
			return false
		var a := _who(l[0])
		var b := _who(l[3])
		var d := (b - a) * Vector3(1, 0, 1)
		_cam.global_position = a + Vector3.UP * 1.6 + d.normalized().rotated(Vector3.UP, 0.55) * minf(maxf(d.length(), 1.7), 2.4)
		_cam.look_at(a + Vector3.UP * 1.42)
		for e: Array in [[l[0], b, "jl/speak"], [l[3], a, "jl/stand"]]:
			if e[0] == "You":
				mission.scene.walk._face(((e[1] as Vector3) - mission.scene.walk.at) * Vector3(1, 0, 1))
				mission.scene.walk.rig.play("do/talk" if e[2] == "jl/speak" else "pal/tall")
			else:
				var m := _man(e[0])
				m.face(e[1])
				m.rig.play(e[2])
		_box.say(l[0], l[1], float(l[2]))
		await _box.done
	if mission.turn != me:
		return false
	_box.queue_free()
	_box = null
	return true


func _man(who: String) -> D36Man:
	for m: D36Man in mission.friends + mission.rebels:
		if m.name == who:
			return m
	return mission.ramanna


func _who(who: String) -> Vector3:
	return mission.scene.walk.at if who == "You" else _man(who).position


func spot(k: int) -> Vector3:
	match k:
		0:
			if D41Stir.on() and mission.cover.guards.has([0, "before", 0]):      # (Draft 41: he walks about up there)
				return (mission.cover.guards[[0, "before", 0]] as D36Man).position + Vector3.UP
			return Vector3(D36Plan.TOWERS[2].x, D36Plan.TOWER_HIGH + 1.0, D36Plan.TOWERS[2].y)
		1:
			return boss.position + Vector3.UP * 1.2
	return D36Plan.ENTRANCE + Vector3(0, 1.3, -0.6)


## The picture glides near it, he brings it into the middle and holds it there.
func _hold(k: int, me: int) -> bool:
	var eye := mission.eye
	looks = k
	eye.near_ = float((s_("wide") as Array)[k])
	eye.pan(spot(k) + Vector3(float(s_("beside")), 0, 0))
	var full := [0.0]
	eye.rings = [{"at": spot.bind(k), "k": 0.0, "color": D36Eye.GOLD}]
	while full[0] < 1.0:
		var d: float = await mission.tick
		if mission.turn != me:
			return false
		var a := D36Eye.angles(eye.cam.position, spot(k))
		eye.focus = spot(k)
		var off := Vector2(angle_difference(eye.yaw, a.x), eye.pitch - a.y).length()
		var in_ := off < deg_to_rad(eye.near_ * float(s_("near")))
		full[0] = clampf(full[0] + (d / float(s_("hold")) if in_ else -d * 0.3), 0.0, 1.0)
		if in_ and k == 1:      # (he walks: the picture goes with him)
			eye.yaw = lerp_angle(eye.yaw, a.x, 1.0 - exp(-3.0 * d))
			eye.pitch = lerpf(eye.pitch, a.y, 1.0 - exp(-3.0 * d))
		eye.rings[0]["k"] = full[0]
	eye.rings.clear()
	AudioCues.play("counter_success", 1.2)
	return true


## Along the quay, up the gangway, in; the door shuts.
func _boss_goes() -> void:
	var z := D36Plan.QUAY
	var up := D36Plan.ENTRANCE.y
	boss.put(Vector3(-9, 0, z + 5.0), 0.0)
	men[0].put(Vector3(-10.6, 0, z + 4.3), 0.0)
	men[1].put(Vector3(-10.4, 0, z + 5.9), 0.0)
	var all: Array[D36Man] = [boss, men[0], men[1]]
	for m in all:
		m.visible = true
		m.rest(false)
	_open.visible = true
	for i in 3:
		_go_in(all[i], i, z, up)


func _go_in(m: D36Man, i: int, z: float, up: float) -> void:
	var side := [0.0, -0.6, 0.6][i] as float
	var speed := float(s_("boss_speed"))
	if not await m.wait(i * 0.7):
		return
	if await m.go([Vector3(side, 0, z + 3.0), Vector3(side, 0, z + 1.2), Vector3(side, up, z - 4.2), Vector3(side * 0.6, up, D36Plan.ENTRANCE.z - 0.4)], speed, "walk"):
		m.visible = false
		m.rest(true)
		if i == 2:
			_open.visible = false


func _watch_him(me: int) -> bool:
	var eye := mission.eye
	eye.free = false
	while _open.visible:
		var d: float = await mission.tick
		if mission.turn != me:
			eye.free = true
			return false
		var at := spot(1) if boss.visible else spot(2)
		var a := D36Eye.angles(eye.cam.position, at)
		eye.focus = at
		eye.yaw = lerp_angle(eye.yaw, a.x, 1.0 - exp(-3.0 * d))
		eye.pitch = lerpf(eye.pitch, a.y, 1.0 - exp(-3.0 * d))
	eye.free = true
	AudioCues.play("shop_door", 0.6)
	return true
