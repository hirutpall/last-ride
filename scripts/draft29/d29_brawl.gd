class_name D29Brawl
extends D22Arena
## Draft 29.5: the fight with a metor and his five friends (D29Metors) in the middle of Gauhati, where Player 1 stands. The whole fight
## system of the yard and the rooftop (D20RoofSession). As in Bengaluru with Driver A: after Player 1's first blow he hits back, steps
## away and telephones (D4Driver.lunge_back_and_call, nobody can hurt him so long); then the friends come on bikes and scooters
## (D29Metors.call_five) and get off to fight (`come_in`).
## The fight system needs a flat floor at height 0: on Kharghuli Hill the whole city is moved and tilted by the slope of the road while
## the fight goes on (`_frame`), and people and traffic stand still so long.
## Won: free roam goes on, they stay on the ground, the bikes may be taken. Lost: RETRY at the last quiet place.
## Numbers: [d29_metors] (fight_...), camera and glide: [d22_fight].

var metors: D29Metors
var first: D29Metors.Metor
var _frame := Transform3D()        # the floor of the fight in the city's own coordinates
var _moved := false
var _phase := ""                   # "", "called", "coming", "all"
var _on_way := 0
var _caller: D20Enemy
var _scare := 0.0
var _down_t := 0.0
var _shape: CapsuleShape3D
var _was_map := true
var kind := ""                     # Draft 32: "driver" (friends come in autos), "guest" (alone): D29Rides
var _pals: Array = []              # Draft 31: who fights with him from the beginning (D29Metors.Metor)


static func m_(key: String) -> Variant:
	return Config.value("d29_metors", key)


## A text of this fight ([d32_rides] driver_..., guest_... over those of the metors).
func t_(key: String) -> String:
	return str(Config.value("d32_rides", kind + "_" + key) if kind != "" else m_(key))


func fight_with(boss_: D29Metors, m: D29Metors.Metor, more: Array = []) -> void:
	_pals = more
	metors = boss_
	first = m
	watch = metors.watch
	walk = watch.walk
	name = "Brawl"
	watch.arena = self
	_holder = Node.new()       # (a plain Node: what the city does does not move the fight)
	watch.add_child(_holder)
	_holder.add_child(self)
	walk.busy = true
	walk.cover.leave()
	watch.safe = {"at": walk.at, "yaw": walk.yaw}      # (RETRY: here)
	_shape = CapsuleShape3D.new()
	_shape.radius = 0.24
	_shape.height = 1.2
	if m.rig.current() != "fight_idle":
		m.rig.play("fight_idle")
	await get_tree().create_timer(float(m_("fight_shock")), false).timeout
	walk.busy = false
	var scene := watch.get_parent() as Node3D
	_find_frame()
	var eye := walk.cam.global_transform
	if _moved:
		scene.transform = _frame.affine_inverse()
		eye = scene.transform * eye
		_still(true)
		# (what stands on the hill must be there for the walls' rays)
		await get_tree().physics_frame
	walk.process_mode = Node.PROCESS_MODE_DISABLED
	walk.ui.visible = false
	walk.visible = false
	if (scene as D29Scene).map:
		(scene as D29Scene).map.visible = false
	await get_tree().physics_frame
	session = D20RoofSession.new()
	session.name = "Fight"
	add_child(session)
	var at_ := low(walk.at)
	var from := low(m.stand.position)
	session.start_roof(self, at_, from)
	session.camera.environment = walk.cam.environment
	session.camera.far = walk.cam.far
	session.camera._distance = _n("cam_distance")
	session.camera._height = _n("cam_height")
	session.hud.left_text = t_("left_text")
	session.restart_requested.connect(retry)
	session.player.max_health *= float(m_("fight_health"))
	session.player.set_health(session.player.max_health * maxf(walk.health, 0.35))
	var b := session.fight.brain as D5Brain
	b._w.wave_gap = float(m_("fight_wave_gap"))
	b.gap_left = 0.8
	b._attackers = int(m_("fight_attackers"))
	var body := metors.hand_over(m)
	_caller = _enter_one(body, from, "", 0)
	if kind == "guest":
		_phase = "all"      # (he has nobody to call)
	else:
		_calls(_caller)
	var arms: Array = m_("weapons")
	for o: D29Metors.Metor in _pals:
		o.state = D29Metors.S.PARKED
		var p := low(o.stand.position)
		_enter_one(metors.hand_over(o), p, str(arms[enemies.size() % arms.size()]) if D19Detail.low() == false else "", enemies.size())
	session.fight.strike_landed.connect(func(d: Node3D, _heavy: bool) -> void: _struck(d))
	session.fight.counter_landed.connect(func(d: Node3D, _place: int) -> void: _struck(d))
	state = "fight"
	AudioCues.play("fight_start")
	if not _moved:
		metors.people.scare(walk.at, 7.0, true)
	print("[D29Brawl] fight at %s (height %.1f, city moved: %s) (d29_brawl.gd fight_with; [d29_metors])" % [walk.at.snapped(Vector3.ONE * 0.1), walk.at.y, _moved])
	D22Glide.fly(self, eye, session.camera, _n("glide"))


func _many() -> int:
	if kind == "driver":
		return int(D29Rides.n_("friends"))
	return int(D29Gangs.pair("friends")) if not _pals.is_empty() else int(m_("friends"))


## This one telephones after Player 1's first blow (in a group: whom he hits first).
func _calls(who: D20Enemy) -> void:
	_bubble(who.markers, t_("call_text"))
	who.call_started.connect(func(_d: Node3D) -> void:
		session.fight.incoming = _many()
		AudioCues.play("phone_call"), CONNECT_ONE_SHOT)
	who.call_ended.connect(func(_d: Node3D) -> void: _friends(), CONNECT_ONE_SHOT)


## The speech bubble of the telephone: bigger than Driver A's, and the letters just so big that all lines lie inside its white.
func _bubble(marks: Node, text: String) -> void:
	var words := marks.get("_bubble_words") as Label3D
	var room := Vector2(206, 78)       # (pixels of its picture, 300 x 170: the white oval is 268 x 112)
	var font := words.font if words.font else ThemeDB.fallback_font
	var size := 48
	while size > 12:
		var is_ := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, room.x, size)
		if is_.x <= room.x and is_.y <= room.y:
			break
		size -= 1
	words.text = text
	words.font_size = size
	words.width = room.x + 2.0
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for part: Node3D in [words, marks.get("_bubble_back")]:
		part.set("pixel_size", float(part.get("pixel_size")) * float(m_("call_big")))


## Player 1's first blow: as Driver A (D4Reinforcements._on_first_strike).
func _struck(d: Node3D) -> void:
	if _phase != "" or session.fight.over or d != _caller and (_pals.is_empty() or not d is D20Enemy or (d as D20Enemy).out):
		return
	if d != _caller:
		_caller = d
		_calls(_caller)
	_phase = "called"
	_caller.lunge_back_and_call()


func _friends() -> void:
	if _phase != "called" or state != "fight":
		return
	_phase = "coming"
	_on_way = metors.call_five(high(session.player.global_position), not _pals.is_empty())
	session.fight.incoming = _on_way
	AudioCues.play("honk_auto", 1.3)
	print("[D29Brawl] %d friends are coming (d29_metors.gd call_five; [d29_metors] friends)" % _on_way)


## D29Metors: one of them has stopped here and is off his bike.
func come_in(m: D29Metors.Metor) -> void:
	_on_way -= 1
	if state != "fight":
		return
	var arms: Array = m_("weapons")
	var n := enemies.size()
	var p := low(m.stand.position)
	var best := p
	var least := INF
	for k in 12:          # beside his bike, on the side of the fight, where there is room
		var q := low(m.car.position if m.car else m.stand.position) + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 12) * 1.15
		var far := q.distance_to(session.player.global_position)
		if far < least and _room(q):
			least = far
			best = q
	var e := _enter_one(metors.hand_over(m), best, str(arms[n % arms.size()]), n)
	session.fight.incoming = maxi(_on_way, 0)
	(session.fight.brain as D5Brain)._attackers = int(m_("fight_attackers"))
	AudioCues.play("driver_yell", randf_range(0.95, 1.2))
	if _on_way <= 0:
		_phase = "all"
	print("[D29Brawl] %s joins, %d still on their way (d29_brawl.gd come_in)" % [e.name, _on_way])


func _enter_one(body: D4Rig, at_: Vector3, weapon: String, n: int) -> D20Enemy:
	D22Doings.hold(body, "")
	if body.ragdoll:
		body.ragdoll.stop()
	body.anim.speed_scale = 1.0
	if weapon != "":
		give_weapon(body, weapon)
	var e := MetorFoe.new()
	e.name = "Metor%d" % (n + 1)
	e.setup_rig("npc", t_("name_text").replace("%d", str(n + 1)), body, weapon)
	session.fight.add_driver(e)
	e.global_position = Vector3(at_.x, 0, at_.z)
	e.set_meta("at", e.global_position)
	e._face(session.player.global_position - e.global_position)
	enemies.append(e)
	return e


class MetorFoe extends D20Enemy:
	func _ready() -> void:
		super()
		_needed = Config.value("d29_metors", "strikes_needed")


# --- the floor ---------------------------------------------------------------------------------------------------------------------------------

## From the city's coordinates into those of the fight, and back.
func low(p: Vector3) -> Vector3:
	var q := _frame.affine_inverse() * p if _moved else p
	return Vector3(q.x, 0, q.z)


func high(p: Vector3) -> Vector3:
	return _frame * p if _moved else p


## How high and how steep is the ground here? Almost flat and at height 0: nothing has to be moved.
func _find_frame() -> void:
	var c := walk.at
	var hs: Array[float] = []
	for d: Vector3 in [Vector3(4, 0, 0), Vector3(-4, 0, 0), Vector3(0, 0, 4), Vector3(0, 0, -4)]:
		var y := walk._floor(c + d, 1.6, 2.4)
		hs.append(y if y > -INF and absf(y - c.y) < 1.2 else NAN)
	var pair_ := func(a: float, b: float) -> float:
		if is_nan(a) and is_nan(b):
			return 0.0
		if is_nan(a):
			return (c.y - b) / 4.0
		if is_nan(b):
			return (a - c.y) / 4.0
		return (a - b) / 8.0
	var way := D29Plan.near(c)      # along the road its own slope is the best one to know
	var pts: PackedVector3Array = D29Plan.edges[way["edge"]]["pts"]
	var t := pts[way["i"]] - pts[int(way["i"]) - 1]
	var up := Vector3(-pair_.call(hs[0], hs[1]), 1.0, -pair_.call(hs[2], hs[3])).normalized()
	if way["off"] < 8.0 and Vector2(t.x, t.z).length() > 0.5:
		var side := (t * Vector3(1, 0, 1)).normalized().cross(Vector3.UP)
		up = side.cross(t.normalized()).normalized()
		if up.y < 0.0:
			up = -up
	_moved = absf(c.y) > 0.12 or up.y < cos(deg_to_rad(1.0))
	if not _moved:
		return
	var turn := Basis(Quaternion(Vector3.UP, up)) if up.y < 0.99999 else Basis()
	_frame = Transform3D(turn, c) * Transform3D(Basis(), Vector3(-c.x, 0, -c.z))


## While the city is moved the people and the traffic stand still (their rays would look in the wrong place).
func _still(yes: bool) -> void:
	var p := metors.people
	p.set_process(not yes)
	if p.crowd:
		p.crowd.set_process(not yes)
		p.crowd.set_physics_process(not yes)
	metors.garage.set_physics_process(not yes)
	if yes:
		for q in p.people:
			if q.does in ["walk", "flee", "turn"]:
				(q.rig as D4Rig).play("idle")
	else:
		for q in p.people:
			if q.does == "flee":
				(q.rig as D4Rig).play("pk/sprint")


## Is there room for somebody (fight's coordinates), and ground under him?
func _room(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape
	q.transform.origin = Vector3(p.x, 1.05, p.z)
	q.collision_mask = D22Palace.LAYER
	q.exclude = [walk.body.get_rid()]
	if not walk.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
		return false
	return walk._floor(Vector3(p.x, 0, p.z), 0.6, 0.6) > -INF


func _physics_process(delta: float) -> void:
	if session == null or session.player == null:
		return
	_keep(session.player)
	for d: Node3D in session.fight.drivers:
		_keep(d)
	if state != "fight":
		return
	_blade(delta)
	_nobody_waits(delta)
	# He is out before he could telephone (a finisher): the others come all the same.
	if _phase in ["", "called"] and _caller.out and not _caller.is_calling():
		_down_t += delta
		if _down_t > 1.0:
			_phase = "called"
			session.fight.incoming = _many()
			_friends()
	elif _phase == "" and _caller.is_out():
		session.fight.incoming = 1
	_scare -= delta
	if _scare <= 0.0 and not _moved:
		_scare = 1.2
		metors.people.scare(session.player.global_position, 6.0, true)


## Nobody goes through a wall, a vehicle or over an edge, whatever moves him.
func _keep(who: Node3D) -> void:
	if who == null or not is_instance_valid(who):
		return
	var p := who.global_position
	var last: Vector3 = who.get_meta("at", p)
	if not _room(last) and not _room(p):      # inside something (a bike that has just stopped): out of it, the shortest way, and nowhere else
		var goal: Vector3 = who.get_meta("out", Vector3.INF)
		if goal == Vector3.INF or not _room(goal) or goal.distance_to(last) > 3.2:
			goal = Vector3.INF
			for k in 96:
				var o := last + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 12.0) * (0.2 + 0.25 * (k / 12))
				if _room(o):
					goal = o
					break
			who.set_meta("out", goal)
		if goal != Vector3.INF:
			var q := Vector3(last.x, p.y, last.z).move_toward(Vector3(goal.x, p.y, goal.z), 0.06)
			who.global_position = q
			who.set_meta("at", q)
		return
	if p.distance_squared_to(last) < 0.000001:
		return
	var a := Vector3(last.x, 0.95, last.z)
	var b := Vector3(p.x, 0.95, p.z)
	if (a.distance_to(b) < 0.3 or walk._ray(a, b).is_empty()) and _room(p):
		who.set_meta("at", p)
		return
	for q: Vector3 in [Vector3(p.x, p.y, last.z), Vector3(last.x, p.y, p.z)]:      # along the wall
		if q.distance_to(last) > 0.002 and q.distance_to(last) < 0.5 and _room(q):
			who.global_position = q
			who.set_meta("at", q)
			return
	who.global_position = Vector3(last.x, p.y, last.z)


## Round what stands in the way (parked bikes, poles).
func way_round(from: Vector3, v: Vector3, side: float, _kept: Dictionary) -> Vector3:
	if v.length() < 0.3:
		return v
	for k: float in [0.0, 0.45, -0.45, 0.9, -0.9, 1.35, -1.35, 1.8, -1.8]:
		var d := v.rotated(Vector3.UP, k * side)
		var way := d.normalized()
		var free := true
		for o: float in [-0.26, 0.26]:
			var a := Vector3(from.x, 0.6, from.z) + way.cross(Vector3.UP) * o
			free = free and walk._ray(a, a + way * 1.0).is_empty()
		if free:
			return d
	return -v * 0.5


func clear(where: Vector3) -> bool:
	if not _room(where):
		return false
	if session == null or session.player == null:
		return true
	var p := session.player.global_position
	return walk._ray(Vector3(p.x, 0.9, p.z), Vector3(where.x, 0.9, where.z)).is_empty()


## For the traffic: who stands where (the city's coordinates).
func fighters() -> Array:
	var out: Array = []
	if session and session.player:
		out.append(high(session.player.global_position))
	for e in enemies:
		if is_instance_valid(e):
			out.append(high(e.global_position))
	return out


# --- the end -----------------------------------------------------------------------------------------------------------------------------------------

func over(why: String) -> void:
	if state != "fight":
		return
	if why != "defeated" and _phase != "all":      # (his friends are still on their way)
		return
	session.fight.end_fight()
	if why == "defeated":
		state = "lost"
		session.hud.show_end_screen(str(m_("lost_title")), str(t_("lost_text") if _pals.is_empty() else Config.value("d31_gangs", "lost_text")), str(m_("retry_text")))
		lost.emit()
		return
	state = "won"
	won.emit()
	print("[D29Brawl] won, health %d of %d (d29_brawl.gd over)" % [session.player.health, session.player.max_health])
	var p := high(session.player.global_position * Vector3(1, 0, 1))
	var way := -session.camera.global_basis.z
	var eye := session.camera.global_transform
	walk.health = clampf(session.player.health / session.player.max_health, 0.1, 1.0)
	var scene := watch.get_parent() as Node3D
	for e in enemies:
		e.collision_layer = 0
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.reparent(metors, true)      # (back up the hill with the city)
	_put_back()
	if _moved:
		eye = _frame * eye
		way = _frame.basis * way
	D17GameSpeed.reset()
	session.hud.visible = false
	_player_back(p, atan2(-way.x, -way.z))
	D22Glide.fly(scene, eye, walk.cam, _n("glide"))
	metors.fight_over(true, enemies.duplicate())
	watch.sniper.say(t_("won_text"))
	_end(true)


func _put_back() -> void:
	if _moved:
		(watch.get_parent() as Node3D).transform = Transform3D()
		_still(false)


func _player_back(p: Vector3, yaw: float) -> void:
	walk.process_mode = Node.PROCESS_MODE_INHERIT
	walk.visible = true
	walk.ui.visible = true
	var s := watch.get_parent() as D29Scene
	if s.map:
		s.map.visible = true
	walk.busy = false
	walk.rig.play("idle")
	walk.put(p + Vector3.UP * 0.05, yaw)


func retry() -> void:
	if state != "lost":
		return
	state = ""
	D17GameSpeed.reset()
	_put_back()
	walk.health = 1.0
	_player_back(watch.safe["at"], watch.safe["yaw"])
	walk.cam.make_current()
	metors.fight_over(false, [])
	_end(false)


func _end(won_: bool) -> void:
	watch.arena = null
	finished.emit(won_)
	watch.fight_over.emit(won_)
	_holder.queue_free()
