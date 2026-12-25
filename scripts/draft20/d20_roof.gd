class_name D20Roof
extends Node3D
## Draft 20: the rooftop fight ([d20_roof] in data/draft4.cfg), after the parkour's last
## scene (D19Parkour._face_off) or by itself (scenes/test/roof_arena.tscn).
##   it begins with everybody taking a stick (D20Grab)
##   11 enemies start: 6 mafia men, 2 drivers, the pedestrian, 2 of the mini boss's eight men
##   his other 6 wait beside him; `join_at_once` of them come whenever fewer than `join_below` still fight
##   all 17 out -> won; Player 1 beaten -> GAME OVER, RETRY starts only this fight again
##
##   roof.prepare()        the bodies, one a frame (hidden)
##   roof.begin(frame, boss, friends)   the fight; `frame`: the middle of the roof, -Z = away from the stairs
##
## Places are in the roof's own frame (`frame`): x across, z along (+z towards the start of
## the run). The fight scripts keep everybody at height 0, so the whole city is lifted or
## lowered until the roof lies there (D19Parkour does it).

signal won
signal lost
signal reserves_joined

const HALF := Vector2(21.0, 20.2)  # inside the low walls
## High things nobody gets over: [x, z, half width, half depth] (D19Course._last).
const SOLID := [[-15.4, 0.0, 2.7, 2.5], [17.5, 14.0, 1.0, 1.0], [17.5, 10.5, 1.0, 1.0], [-18.0, -14.0, 1.0, 1.0], [19.5, -9.0, 0.3, 0.3]]
## Low things Player 1 and the enemies vault over: [x, z, half width, half depth, height, what].
## what "" = already on the roof (D19Course._last). The ones near the middle only appear when
## the fight begins: in the scene before it people run there.
const LOW := [[17.2, -15.95, 3.3, 0.5, 0.9, ""], [-9.25, -9.6, 1.3, 0.65, 0.9, ""], [10.2, -3.65, 1.25, 0.7, 0.6, ""],
		[-5.6, -5.9, 1.5, 0.45, 0.85, "ac"], [5.6, -9.0, 1.8, 0.16, 0.45, "pipe"], [6.4, 1.6, 1.0, 0.6, 0.85, "crates"], [-4.4, 4.0, 1.4, 0.5, 0.75, "pallets"],
		[1.2, 7.8, 1.6, 0.45, 0.85, "ac"], [12.6, -10.0, 0.16, 1.9, 0.45, "pipe"], [-13.2, -13.0, 0.5, 1.5, 0.85, "crates"], [12.4, 7.4, 1.0, 0.6, 0.85, "crates"], [-8.6, 11.4, 1.8, 0.16, 0.45, "pipe"]]
const PLAYER_AT := Vector3(0, 0, -11.0)
const BOSS_AT := Vector3(-11.0, 0, 3.0)
const RESERVES_AT := [Vector3(-9.6, 0, 4.4), Vector3(-10.6, 0, 1.2), Vector3(-8.4, 0, 3.0), Vector3(-11.2, 0, 5.2), Vector3(-9.0, 0, 6.2), Vector3(-9.0, 0, 0.2)]
const FRIENDS_AT := [Vector3(2.4, 0, -17.6), Vector3(-2.2, 0, -17.8), Vector3(4.8, 0, -18.4), Vector3(-4.8, 0, -18.4)]
const ENEMIES_AT := [Vector3(0, 0, -5.2), Vector3(-2.6, 0, -4.8), Vector3(2.6, 0, -4.8), Vector3(-4.6, 0, -3.2), Vector3(4.8, 0, -3.6), Vector3(-1.3, 0, -2.6), Vector3(1.3, 0, -2.6),
		Vector3(6.6, 0, -1.6), Vector3(-6.6, 0, -1.6), Vector3(0, 0, -0.6), Vector3(2.8, 0, -0.4)]
const STICKS_AT := [Vector3(-3.4, 0, -13.2), Vector3(3.6, 0, -12.6), Vector3(-8.4, 0, -4.0), Vector3(8.0, 0, -7.0), Vector3(-6.4, 0, 6.8), Vector3(6.0, 0, 5.2), Vector3(12.8, 0, 3.4), Vector3(0.4, 0, 11.0)]
## Who they are: [kind, number of his look, what he holds].
const CAST := [["mafia", 1, "machete"], ["mafia", 2, "stick"], ["mafia", 3, "machete"], ["mafia", 4, "stick"], ["mafia", 5, "machete"], ["mafia", 6, "stick"],
		["driver", 0, ""], ["driver", 1, ""], ["npc", 0, ""], ["mafia", 7, "machete"], ["mafia", 8, "stick"], ["mafia", 9, "machete"],
		["mafia", 10, "stick"], ["mafia", 11, "machete"], ["mafia", 12, "stick"], ["mafia", 13, "machete"], ["mafia", 14, "stick"]]
const NEW := 9  # from here on they are the mini boss's own men (D19Mafia.newcomers)
const START := 11

static var _weapon_mesh := {}

var frame := Transform3D()
var session: D20RoofSession
var enemies: Array[D20Enemy] = []
var waiting: Array[D4Rig] = []  # the reserves' bodies, still beside the mini boss
var boss: D4Rig
var friends: Array[D4Rig] = []
var state := ""  # "", "ready", "fight", "won", "lost"
var tries := 0
var duel: D20Duel  # step 6, once all 12 are down
var capture: D20Capture  # step 7, once the mini boss is off the roof
var _bodies: Array[D4Rig] = []
var _join_left := -1.0
var _wall: StaticBody3D
var _low_far: MeshInstance3D  # the low things at the sides, there from the start
var _low_near: MeshInstance3D  # the ones in the middle


static func on() -> bool:
	return Config.has_value("d20_roof", "enabled") and bool(Config.value("d20_roof", "enabled"))


## Which parts of the rooftop fight are made (the palace leaves some out: D22Arena).
func wants(_part: String) -> bool:
	return true


static func _f(key: String) -> float:
	return float(Config.value("d20_roof", key))


# --- bodies and weapons ----------------------------------------------------------------------------

static func make_rig(kind: String, i: int) -> D5Rig:
	var r := D5Rig.new()
	match kind:
		"mafia":
			var white: Color = D19Mafia._c("white")
			var skins: Array = D19Mafia._c("skins")
			r.setup(HumanoidRig.Look.PLAYER, white, false, white.darkened(0.05))
			D19Mafia._dress_mafia(r, i, skins[i % skins.size()])
		"driver":
			r.setup(HumanoidRig.Look.DRIVER, Config.value("humanoid", "driver_shirt_color"), true, (Config.value("humanoid", "driver_trouser_colors") as Array)[i])
		_:
			r.setup(HumanoidRig.Look.PLAYER, D19Mafia._c("npc_shirt"), false, D19Mafia._c("npc_trousers"))
			D27Cast.one(r, "npcs", 0)
	return r


## What an enemy holds: a short stick or a machete, its end at -z.
static func weapon_mesh(what: String) -> Mesh:
	if not _weapon_mesh.has(what):
		var s := D18Shapes.new()
		if what == "stick":
			s.cyl("stick", 0.03, 1.1, Vector3(0, 0, -0.35), "z", 8)
			s.cyl("dark", 0.027, 0.2, Vector3(0, 0, 0.03), "z", 8)
		else:
			s.box("wood", Vector3(0.035, 0.045, 0.16), Vector3.ZERO)
			s.box("blade", Vector3(0.012, 0.095, 0.55), Vector3(0, 0.01, -0.33))
			s.box("blade", Vector3(0.012, 0.07, 0.14), Vector3(0, 0.035, -0.62), Basis(Vector3.RIGHT, -0.25))
		_weapon_mesh[what] = s.mesh({"stick": D18Shapes.material(Color(0.72, 0.5, 0.27), 0.7, 0.0, 0.06), "dark": D18Shapes.material(Color(0.05, 0.05, 0.06), 0.6),
				"wood": D18Shapes.material(Color(0.5, 0.35, 0.2), 0.85), "blade": D18Shapes.material(Color(0.82, 0.86, 0.9), 0.25, 0.3, 0.12)})
	return _weapon_mesh[what]


## A stick or machete into his right hand (as D19Course.hand_over).
static func give_weapon(r: D4Rig, what: String) -> Node3D:
	var m := MeshInstance3D.new()
	m.name = "Held"
	m.mesh = weapon_mesh(what)
	var hand: BoneAttachment3D = r.joints["r_wrist"]
	hand.add_child(m)
	var wrist := r._rest("RightHand")
	var dir := (wrist - r._rest("RightForeArm")).normalized()
	m.transform = r.skeleton.get_bone_global_rest(r.skeleton.find_bone(hand.bone_name)).affine_inverse() * Transform3D(Basis(Vector3.UP, PI), wrist + dir * 0.07)
	return m


## All bodies of this try, one a frame, hidden. (Again for every RETRY: the old ones bled.)
func prepare() -> void:
	if _low_near == null:
		_make_low()
	for c: Array in CAST:
		var r := make_rig(c[0], c[1])
		if c[2] != "":
			give_weapon(r, c[2])
		add_child(r)
		r.visible = false
		r.process_mode = Node.PROCESS_MODE_DISABLED
		_bodies.append(r)
		await get_tree().process_frame
	if D20Parkour.on():
		if D19Moves._lib == null:  # (the arena: nobody ran over the rooftops)
			await D19Moves.prepare(_bodies[0], get_tree())
		for r in _bodies:
			D19Moves.give(r)
	if _wall == null:
		_wall = StaticBody3D.new()  # so that the camera does not go into the stair house
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(4.0, 3.0, 5.0)
		shape.shape = box
		shape.position = Vector3(-15.7, 1.5, 0)
		_wall.add_child(shape)
		for o: Array in SOLID.slice(1, 4):  # Draft 27: the water tanks too (the picture turned black in them)
			var tank := CollisionShape3D.new()
			var round := CylinderShape3D.new()
			round.radius = 1.0
			round.height = 3.4
			tank.shape = round
			tank.position = Vector3(o[0], 1.7, o[1])
			_wall.add_child(tank)
		add_child(_wall)


# --- the fight ---------------------------------------------------------------------------------------

## `boss_rig` and `friend_rigs` are put in their places; the friends fight (D20Friends), he looks on.
func begin(at: Transform3D, boss_rig: D4Rig, friend_rigs: Array[D4Rig]) -> void:
	frame = at
	global_transform = at
	boss = boss_rig
	friends = friend_rigs
	while _bodies.size() < CAST.size():  # (SKIP AREA: not all made yet)
		await get_tree().process_frame
	_start()


func _start() -> void:
	tries += 1
	_low_near.visible = true
	_join_left = -1.0
	enemies.clear()
	waiting.clear()
	_place(boss, BOSS_AT, PLAYER_AT, "")
	for i in friends.size():
		_place(friends[i], FRIENDS_AT[i], Vector3.ZERO, "fight_idle")
	session = D20RoofSession.new()
	session.name = "RoofFight%d" % tries
	add_child(session)
	# Draft 27: in the full game this roof is turned with the city. The fighters set their direction as
	# one of the world (rotation.y), so all of them, and the camera, were off by the turn of the roof:
	# Player 1 fought and ran sideways. The fight itself now stands straight in the world.
	session.top_level = true
	session.global_transform = Transform3D.IDENTITY
	session.start_roof(self, frame * PLAYER_AT, frame * Vector3.ZERO)
	session.restart_requested.connect(retry)
	for i in START:
		_enter(i, frame * ENEMIES_AT[i])
	for i in RESERVES_AT.size():
		var r := _bodies[START + i]
		waiting.append(r)
		_place(r, RESERVES_AT[i], PLAYER_AT, "pk/armed" if r.anim.has_animation("pk/armed") else "fight_idle")
	session.fight.incoming = waiting.size()
	if D19Detail.low():  # (four pictures of every shadow a frame are too much for a phone)
		for l: DirectionalLight3D in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			l.directional_shadow_mode = int(Config.value("d20_roof", "low_shadow_parts")) as DirectionalLight3D.ShadowMode
	state = "fight"
	if D20Grab.on():
		if tries == 1:
			var g := D20Grab.new()
			session.add_child(g)
			g.play(self)
		else:
			D20Grab.arm(self)
	AudioCues.play("fight_start")
	print("[D20Roof] fight %d: %d enemies, %d waiting (d20_roof.gd _start; [d20_roof])" % [tries, active(), waiting.size()])


func _enter(i: int, at: Vector3) -> D20Enemy:
	var c: Array = CAST[i]
	var e := D20Enemy.new()
	_shade(_bodies[i], true)
	e.setup_rig(c[0], str(Config.value("d20_roof", "names")[i]), _bodies[i], c[2])
	session.fight.add_driver(e)
	e.global_position = Vector3(at.x, 0.0, at.z)
	e._face(session.player.global_position - e.global_position)
	enemies.append(e)
	return e


## Who only stands and looks on throws no moving shadow (the soft spot under his feet stays):
## a third fewer triangles for him ([d20_roof] onlooker_shadows).
func _shade(r: D4Rig, on: bool) -> void:
	for m: GeometryInstance3D in r.find_children("*", "GeometryInstance3D", true, false):
		if on and m.has_meta("d20_shade"):
			m.cast_shadow = m.get_meta("d20_shade")
			m.remove_meta("d20_shade")
		elif not on and not m.has_meta("d20_shade"):
			m.set_meta("d20_shade", m.cast_shadow)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _place(r: D4Rig, at: Vector3, look: Vector3, clip: String) -> void:
	if r == null:
		return
	if not bool(Config.value("d20_roof", "onlooker_shadows")):
		_shade(r, false)
	r.visible = true
	r.process_mode = Node.PROCESS_MODE_INHERIT
	r.global_position = frame * at
	var to := frame.basis * (look - at)
	r.global_rotation = Vector3(0, atan2(-to.x, -to.z), 0)
	if clip == "":
		D18Stand.play(r)
	else:
		r.play(clip)
		r.anim.seek(randf(), true)


## Enemies who still fight (a man on the ground who will get up counts).
func active() -> int:
	return enemies.filter(func(e: D20Enemy) -> bool: return is_instance_valid(e) and not e.out).size()


func stick_places() -> Array:
	return STICKS_AT.map(func(p: Vector3) -> Vector3: return frame * p)


func _physics_process(delta: float) -> void:
	if session == null or state not in ["fight", "won", "lost"]:
		return
	if state == "fight" and not waiting.is_empty() and not session.fight.finisher_running:
		if _join_left < 0.0 and active() < int(_f("join_below")):
			_join_left = _f("join_wait")
			AudioCues.play("driver_yell", 0.85)
		elif _join_left >= 0.0:
			_join_left -= delta
			if _join_left < 0.0:
				_join()
	if duel and duel.stage in ["qte", "won"]:
		return  # (the quick time event moves them, over the edge too)
	var p := session.player
	_keep_on_roof(p, p.parkour != null and p.parkour.over_it() or p.state == D4Player.State.DASH_IN or (session.weapon != null and session.weapon.pick != null and session.weapon.pick.bursting()))
	for d: Node3D in session.fight.drivers:
		_keep_on_roof(d, d is D20Enemy and (d as D20Enemy).over_it())
	if session.friends:
		for f in session.friends.list:
			_keep_on_roof(f, f.over_it())


## Some of those beside the mini boss come in.
func _join(all := false) -> void:
	for i in (waiting.size() if all else mini(int(_f("join_at_once")), waiting.size())):
		var r: D4Rig = waiting.pop_front()
		_enter(_bodies.find(r), r.global_position)
	_join_left = -1.0
	session.fight.incoming = waiting.size()
	reserves_joined.emit()
	print("[D20Roof] the reserves join: %d enemies active (d20_roof.gd _join; [d20_roof] join_below)" % active())


## Nobody goes over the low walls or into what stands on the roof, whatever moves him.
func _keep_on_roof(who: Node3D, over := false) -> void:
	var body := who as D4Driver
	if who == null or (body and body.out):
		return
	var at := frame.affine_inverse() * who.global_position
	var to := Vector3(clampf(at.x, -HALF.x + 0.4, HALF.x - 0.4), at.y, clampf(at.z, -HALF.y + 0.4, HALF.y - 0.4))
	for s: Array in SOLID:
		to = _out_of(to, s[0], s[1], s[2] + 0.35, s[3] + 0.35)
	if D20Parkour.on() and not over:
		for s: Array in LOW:
			to = _out_of(to, s[0], s[1], s[2] + 0.3, s[3] + 0.3)
	if boss and duel == null:
		to = _out_of(to, BOSS_AT.x, BOSS_AT.z, 0.5, 0.5)
	for i in (0 if D20Friends.on() else friends.size()):
		to = _out_of(to, FRIENDS_AT[i].x, FRIENDS_AT[i].z, 0.45, 0.45)
	if not to.is_equal_approx(at):
		who.global_position = frame * to


static func _out_of(p: Vector3, x: float, z: float, w: float, d: float) -> Vector3:
	var dx := p.x - x
	var dz := p.z - z
	if absf(dx) >= w or absf(dz) >= d:
		return p
	if w - absf(dx) < d - absf(dz):
		p.x = x + w * (1.0 if dx >= 0.0 else -1.0)
	else:
		p.z = z + d * (1.0 if dz >= 0.0 else -1.0)
	return p


# --- the end -------------------------------------------------------------------------------------------

## D4Ending: "all_out" or "defeated".
func over(why: String) -> void:
	if state != "fight":
		return
	if why == "defeated":
		state = "lost"
		session.fight.end_fight()
		var cfg := func(k: String) -> String: return str(Config.value("d20_roof", k))
		session.hud.show_end_screen(cfg.call("lost_title"), str(Config.value("d20_duel", "lost_text")) if duel else cfg.call("lost_text"), cfg.call("retry_text"))
		if duel:
			duel.lost()
		lost.emit()
	elif D20Duel.on() and duel == null and boss:
		start_duel()
	else:
		state = "won"
		session.fight.end_fight()
		won.emit()


## All of them are down: Player 1 against the mini boss (D20Duel).
func start_duel() -> void:
	if duel or state != "fight":
		return
	duel = D20Duel.new()
	session.add_child(duel)
	duel.begin(self)


func duel_won() -> void:
	if state != "fight" or capture:
		return
	session.fight.end_fight()
	if D20Capture.on():
		capture = D20Capture.new()
		add_child(capture)
		capture.done.connect(_all_over)
		capture.take(self)
	else:
		_all_over()


func _all_over() -> void:
	if state != "fight":
		return
	state = "won"
	won.emit()


## Only the rooftop fight again (in the duel: only the duel).
func retry() -> void:
	if state not in ["fight", "lost"]:
		return
	if duel:
		duel.restart()
		return
	state = "ready"
	D17GameSpeed.reset()
	AudioCues.stop_all()
	for r in waiting:
		if r.get_parent() == self:
			r.queue_free()
	if session.friends:
		session.friends.leave(session.blood)
	session.queue_free()
	session = null
	_bodies.clear()
	await prepare()
	_start()


## SKIP AREA and the arena's key: everybody is out.
func skip() -> void:
	if state == "fight":
		if duel:
			duel.stop()
		if capture:
			capture.stop()
			capture._dark.color = Color.BLACK
			_all_over()
		else:  # (the fight or the duel: on to the Mafia Boss, step 7)
			duel_won()


# --- the low things --------------------------------------------------------------------------------------

func _make_low() -> void:
	var far := D18Shapes.new()
	var near := D18Shapes.new()
	for o: Array in LOW:
		var at := Vector3(o[0], 0, o[1])
		var size := Vector3(o[2] * 2.0, o[4], o[3] * 2.0)
		var s := far if absf(at.x) > 9.0 else near
		match str(o[5]):
			"ac":
				s.box("white", Vector3(size.x, size.y - 0.08, size.z), at + Vector3.UP * (size.y / 2.0 + 0.02))
				s.box("dark", Vector3(size.x - 0.2, 0.1, size.z - 0.2), at + Vector3.UP * 0.04)
				s.box("steel", Vector3(size.x + 0.05, 0.05, size.z + 0.05), at + Vector3.UP * (size.y - 0.02))
				for i in 2:
					for e: float in [-1.0, 1.0]:
						var c := at + Vector3((i - 0.5) * size.x * 0.5, size.y * 0.52, e * (size.z / 2.0 + 0.005))
						s.cyl("dark", size.y * 0.34, 0.03, c, "z", 18)
						s.cyl("steel", size.y * 0.09, 0.05, c, "z", 10)
			"pipe":
				var along := "x" if size.x > size.z else "z"
				var long := maxf(size.x, size.z)
				var way := Vector3.RIGHT if along == "x" else Vector3.BACK
				s.cyl("rust", 0.14, long, at + Vector3.UP * (size.y - 0.14), along, 12)
				for e: float in [-0.5, 0.0, 0.5]:
					s.cyl("steel", 0.165, 0.08, at + Vector3.UP * (size.y - 0.14) + way * e * long * 0.94, along, 12)
					s.box("dark", Vector3(0.12, size.y - 0.25, 0.12), at + Vector3.UP * (size.y - 0.25) / 2.0 + way * e * long * 0.8)
			"crates":
				var n := 2
				for i in n:
					var c := at + (Vector3.RIGHT if size.x > size.z else Vector3.BACK) * (i - 0.5) * maxf(size.x, size.z) / n
					var one := Vector3(size.x / n if size.x > size.z else size.x, size.y, size.z if size.x > size.z else size.z / n) - Vector3(0.05, 0, 0.05)
					s.box("ply", one - Vector3(0.05, 0.05, 0.05), c + Vector3.UP * size.y / 2.0)
					for x: float in [-0.5, 0.5]:
						for z: float in [-0.5, 0.5]:
							s.box("wood", Vector3(0.09, size.y, 0.09), c + Vector3(x * (one.x - 0.09), size.y / 2.0, z * (one.z - 0.09)))
						for y: float in [0.05, size.y - 0.05]:
							s.box("wood", Vector3(one.x, 0.09, 0.05), c + Vector3(0, y, x * (one.z - 0.02)))
							s.box("wood", Vector3(0.05, 0.09, one.z), c + Vector3(x * (one.x - 0.02), y, 0))
			"pallets":
				var n := int(size.y / 0.15)
				for i in n:
					var top := (i + 1) * size.y / n
					for b in 4:
						s.box("ply" if i % 2 else "wood", Vector3(size.x, 0.03, size.z / 4.0 * 0.82), at + Vector3(0, top - 0.015, size.z * ((b + 0.5) / 4.0 - 0.5)))
					for e: float in [-0.46, 0.0, 0.46]:
						s.box("wood", Vector3(0.1, size.y / n - 0.03, size.z), at + Vector3(e * size.x, top - 0.03 - (size.y / n - 0.03) / 2.0, 0))
	var mats := {"white": D18Shapes.material(Color(0.78, 0.8, 0.82), 0.6), "dark": D18Shapes.material(Color(0.08, 0.08, 0.1), 0.7), "steel": D18Shapes.material(Color(0.55, 0.58, 0.62), 0.4, 0.4),
			"rust": D18Shapes.material(Color(0.62, 0.3, 0.16), 0.75), "ply": D18Shapes.material(Color(0.7, 0.5, 0.3), 0.85), "wood": D18Shapes.material(Color(0.5, 0.33, 0.18), 0.85)}
	_low_far = MeshInstance3D.new()
	_low_far.mesh = far.mesh(mats)
	add_child(_low_far)
	_low_near = MeshInstance3D.new()
	_low_near.mesh = near.mesh(mats)
	_low_near.visible = false
	add_child(_low_near)


## The low thing in front of somebody at `from` who goes `dir` (world), its near side within
## `reach`: {near, far, high} in metres along his way, or {} (also when he would only graze it).
func obstacle(from: Vector3, dir: Vector3, reach: float) -> Dictionary:
	if not D20Parkour.on():
		return {}
	var at := frame.affine_inverse() * from
	var way := (frame.basis.inverse() * dir).normalized()
	var best := {}
	for o: Array in LOW:
		var cut := _cut(at, way, o)
		if cut.is_empty() or cut[0] > reach or cut[0] < 0.0 or cut[1] - cut[0] > 2.3 or cut[1] - cut[0] < 0.2:
			continue
		if best.is_empty() or cut[0] < float(best.near):
			best = {"near": cut[0], "far": cut[1], "high": o[4]}
	return best


## Where the line enters and leaves the box: [in, out] in metres, or [].
static func _cut(at: Vector3, way: Vector3, o: Array) -> Array:
	var t0 := -INF
	var t1 := INF
	for a in 2:
		var p := (at.x if a == 0 else at.z) - float(o[a])
		var v := way.x if a == 0 else way.z
		var h := float(o[2 + a])
		if absf(v) < 0.001:
			if absf(p) > h:
				return []
			continue
		var x := (-h - p) / v
		var y := (h - p) / v
		t0 = maxf(t0, minf(x, y))
		t1 = minf(t1, maxf(x, y))
	return [t0, t1] if t1 > t0 and t1 > 0.0 else []


## What ends the way from `from` towards `dir`: {far: metres, high: a wall (stair house, tank)
## or the low one round the roof, low_between: something low stands in between}.
func wall_on(from: Vector3, dir: Vector3) -> Dictionary:
	var at := frame.affine_inverse() * from
	var way := frame.basis.inverse() * dir
	way.y = 0.0
	way = way.normalized()
	var far := INF
	for a in 2:
		var v := way.x if a == 0 else way.z
		if absf(v) > 0.001:
			far = minf(far, ((HALF.x if a == 0 else HALF.y) * signf(v) - (at.x if a == 0 else at.z)) / v)
	var out := {"far": maxf(far, 0.0), "high": false, "low_between": false}
	for o: Array in SOLID:
		if float(o[2]) < 0.6:
			continue  # (the mast)
		var cut := _cut(at, way, o)
		if not cut.is_empty() and cut[0] > 0.0 and cut[0] < float(out.far):
			out.far = cut[0]
			out.high = true
	for o: Array in LOW:
		var cut := _cut(at, way, o)
		if not cut.is_empty() and cut[1] > 0.0 and cut[0] < float(out.far):
			out.low_between = true
	return out


## Metres to a high wall ahead (stair house, tanks) for the wall flip; 0 = none within `reach`,
## or he looks at it too much from the side.
func wall_ahead(from: Vector3, dir: Vector3, reach: float) -> float:
	var at := frame.affine_inverse() * from
	var way := (frame.basis.inverse() * dir).normalized()
	for o: Array in SOLID:
		if float(o[2]) < 0.6:
			continue  # (the mast)
		var cut := _cut(at, way, o)
		if not cut.is_empty() and cut[0] > 0.0 and cut[0] < reach and maxf(absf(way.x), absf(way.z)) > 0.8:
			return cut[0]
	return 0.0


## Somebody on foot wants to go `dir` (world, any length) and something stands in the way that he
## does not jump over: the way round it, along its side. `side` (-1, 1) = which end he takes if
## he walks straight at it. `kept` (his own, {} at first) remembers the end he has chosen, or
## he would turn round half-way, where the other end is nearer to the one he wants.
func way_round(from: Vector3, dir: Vector3, side: float, kept: Dictionary) -> Vector3:
	var at := frame.affine_inverse() * from
	var v := frame.basis.inverse() * dir
	v.y = 0.0
	var speed := v.length()
	if speed < 0.05:
		return dir
	var next := at + v / speed * 0.5
	for o: Array in SOLID + LOW + ([] if duel else [[BOSS_AT.x, BOSS_AT.z, 0.2, 0.2]]):
		var w := float(o[2]) + 0.42
		var h := float(o[3]) + 0.42
		if absf(next.x - float(o[0])) >= w or absf(next.z - float(o[1])) >= h:
			continue
		var dx := at.x - float(o[0])
		var dz := at.z - float(o[1])
		var beside_x := absf(dx) - w > absf(dz) - h  # he stands at its left or right side
		var along := v.z if beside_x else v.x
		var way := signf(along) if absf(along) > speed * 0.35 else side
		# Not into the edge of the roof or the next thing.
		var out := signf(dx if beside_x else dz)
		var end := Vector3(float(o[0]) + out * (w + 0.1), 0, float(o[1]) + way * (h + 0.5)) if beside_x else Vector3(float(o[0]) + way * (w + 0.5), 0, float(o[1]) + out * (h + 0.1))
		if not clear(frame * end):
			way = -way
		var now := Time.get_ticks_msec()
		var face := "%s %s %s" % [o[0], o[1], beside_x]
		if kept.get("face", "") == face and now - int(kept.at) < 700:
			way = kept.way
		kept.merge({"face": face, "at": now, "way": way}, true)
		var go := Vector3(out * 0.25, 0, way) if beside_x else Vector3(way, 0, out * 0.25)
		return frame.basis * (go.normalized() * speed)
	return dir


## Is there room to land?
func clear(where: Vector3) -> bool:
	var p := frame.affine_inverse() * where
	if absf(p.x) > HALF.x - 0.4 or absf(p.z) > HALF.y - 0.4:
		return false
	for o: Array in SOLID + LOW:
		if absf(p.x - float(o[0])) < float(o[2]) + 0.3 and absf(p.z - float(o[1])) < float(o[3]) + 0.3:
			return false
	return true
