class_name D22Arena
extends D20Roof
## Draft 22, step 4: Player 1 was seen. The 3 to 5 guards nearest to him attack, right there; the
## rest of the palace hears nothing. The whole fight system of the rooftop (D20RoofSession) is used;
## that code needs the floor at height 0, so upstairs the palace is lowered by whole storeys while
## the fight goes on and lifted again after it (its walls look the same on every floor).
## Won: he goes on from there, the men stay on the ground. Lost: RETRY at D22Watch.safe.
## Numbers: [d22_fight].

signal finished(won_: bool)

var watch: D22Watch
var walk: D22Walk
var level := 0
var base := 0.0
var box := Rect2()        # on the tower: he and they stay in it (no routes there)
var _nav: D22Nav
var _holder: Node
var _lights := 0.0
var _men: Array[D22Sentry] = []
var _more: Array[D22Sentry] = []   # who has fought already (D22Shootout): they are all in it
var _joins := 1.0
var _idle := {}                    # enemy -> [his punches, seconds without a new one]


static func on() -> bool:
	return Config.has_value("d22_fight", "enabled") and bool(Config.value("d22_fight", "enabled"))


static func _n(key: String) -> float:
	return float(Config.value("d22_fight", key))


func wants(_part: String) -> bool:
	return false  # no friends, no Rage, no stick taunts here


func stick_places() -> Array:
	return []


# --- who fights -------------------------------------------------------------------------------------------------------------

## `seen_by` and the nearest others: [[sentry, place], ...].
func _choose(seen_by: D22Sentry) -> Array:
	var r := watch.palace.routes
	var here := r.cell(level, walk.at)
	var mine := r.piece(level, here)
	var most := randi_range(int(_n("men_min")), int(_n("men_max")))
	if box.has_area():
		return [[seen_by, seen_by.position]]
	var room := 0  # a balcony has no place for five
	for x in range(-9, 10):
		for z in range(-9, 10):
			var o := here + Vector2i(x, z)
			if r.grids[level].is_in_boundsv(o) and not r.grids[level].is_point_solid(o) and r.piece(level, o) == mine:
				room += 1
	most = clampi(room / 24, 1, most)
	var list: Array[D22Sentry] = [seen_by]
	for g in _more:
		if g != seen_by and g.alive():
			list.append(g)
	for g in watch.nearest(walk.at, _n("radius")):
		if g != seen_by and list.size() < most:
			list.append(g)
	if list.size() < mini(most, int(_n("men_min"))):  # (never fewer: they come from a little further)
		for g in watch.nearest(walk.at, _n("radius") * 2.2):
			if g not in list and list.size() < mini(most, int(_n("men_min"))):
				list.append(g)
	var out: Array = []
	for g in list:
		var at := g.position
		var way := watch.way(g.level, at, level, walk.at) if g.level == level and r.piece(level, r.cell(level, at)) == mine else []
		if way.is_empty() or D22Routes.length(way) > _n("walk_far"):
			at = _door(here, mine)  # he comes in from the next corner
		out.append([g, at])
	return out


## A place some metres away, if possible out of sight, from which he comes.
func _door(here: Vector2i, mine: int) -> Vector3:
	var r := watch.palace.routes
	var best := r.place(level, here)
	var worth := -INF
	for i in 40:
		var a := randf() * TAU
		var o := here + Vector2i((Vector2(cos(a), sin(a)) * randf_range(8, 18)).round())
		if not r.grids[level].is_in_boundsv(o) or r.grids[level].is_point_solid(o) or r.piece(level, o) != mine:
			continue
		var p := r.place(level, o)
		var w := watch.way(level, p, level, walk.at)
		var far := D22Routes.length(w) if not w.is_empty() else INF
		if far > 16.0:
			continue
		var v := far + (6.0 if not watch.clear_line(level, p, walk.at) else 0.0)
		if v > worth:
			worth = v
			best = p
	return best


# --- it begins ---------------------------------------------------------------------------------------------------------------

func fight_here(w: D22Watch, seen_by: D22Sentry, more: Array[D22Sentry] = []) -> void:
	_more = more
	watch = w
	walk = w.walk
	name = "PalaceFight"
	_holder = Node.new()  # (a plain Node: what the palace does does not move the fight)
	watch.add_child(_holder)
	_holder.add_child(self)
	watch.instinct.off()
	while walk.busy or not (walk.body.is_on_floor() or walk.cover.on):
		await get_tree().physics_frame
	await get_tree().create_timer(_n("shock"), true, false, true).timeout
	while walk.busy:
		await get_tree().physics_frame
	walk.cover.leave()
	level = walk.level()
	base = level * D22Plan.STORY
	if watch.sniper and watch.sniper.on_top(walk.at):
		box = watch.sniper.roof()
		base = watch.sniper.height()
	var r := watch.palace.routes
	var start := walk.at
	if not box.has_area():
		var c := r.cell(level, walk.at)
		if r.grids[level].is_point_solid(Vector2i(roundi(start.x / D22Routes.CELL), roundi(start.z / D22Routes.CELL))) and c.x != 9999:
			start = r.place(level, c)
	var chosen := _choose(seen_by)
	for e: Array in chosen:
		_men.append(e[0])
		(e[0] as D22Sentry).held = true
	var eye := walk.cam.global_transform
	_put_low(base)
	eye.origin.y -= base
	walk.process_mode = Node.PROCESS_MODE_DISABLED
	walk.ui.visible = false
	walk.visible = false
	await get_tree().physics_frame
	await get_tree().physics_frame
	session = D20RoofSession.new()
	session.name = "Fight"
	add_child(session)
	session.start_roof(self, Vector3(start.x, 0, start.z), Vector3(seen_by.position.x, 0, seen_by.position.z))
	_nav = D22Nav.new()
	_nav.watch = watch
	_nav.level = level
	session.add_child(_nav)
	if not box.has_area():
		session.fight.nav = _nav
	session.camera.environment = walk.cam.environment
	session.camera.far = walk.cam.far
	session.camera._distance = _n("cam_distance")
	session.camera._height = _n("cam_height")
	session.hud.left_text = str(Config.value("d22_fight", "left_text"))
	session.restart_requested.connect(retry)
	watch.palace.shape_light(session.player.rig)
	# Hard: little health, no waiting between their waves, more of them at once.
	session.player.max_health *= _n("health")
	session.player.set_health(session.player.max_health * walk.health)
	var b := session.fight.brain as D5Brain
	b._w.wave_gap = _n("wave_gap")
	b.gap_left = _n("first_gap")
	b._attackers = maxi(int(_n("attackers")), chosen.size())
	b._fill_delay = _n("fill_delay")
	var arms: Array = Config.value("d22_fight", "weapons")
	for i in chosen.size():
		_enter_man(chosen[i][0], chosen[i][1], str(arms[(chosen[i][0] as D22Sentry).number % arms.size()]))
	state = "fight"
	AudioCues.play("fight_start")
	print("[D22Arena] fight on level %d at %s against %d: %s (d22_arena.gd fight_here; [d22_fight])" % [level, start.snapped(Vector3.ONE * 0.1), _men.size(), ", ".join(_men.map(func(g: D22Sentry) -> String: return str(g.name)))])
	D22Glide.fly(self, eye, session.camera, _n("glide"))


func _put_low(y: float) -> void:
	for n: Node3D in [watch.palace, watch, walk] + watch.moves_along:
		n.position.y = -y


func _enter_man(g: D22Sentry, at: Vector3, weapon: String) -> void:
	if g.rig == null:
		g.make()
	g._icon.visible = false
	g._torch.visible = false
	var body := g.rig
	g.rig = null
	g.visible = false
	g.shown = false
	D22Doings.hold(body, "")
	for m in D22Instinct.parts(body):
		m.material_overlay = null
	g.set_meta("red", false)
	body.anim.speed_scale = 1.0
	var gun := body.find_child("Pistol", true, false)
	if gun:
		gun.queue_free()
	D19Moves.give(body)
	var had := body.find_child("Held", true, false)
	if had:
		had.get_parent().remove_child(had)
		had.queue_free()
	if g.weapon in ["stick", "machete"]:
		weapon = g.weapon
	if weapon != "":
		give_weapon(body, weapon)
	var e := D22Foe.new()
	e.sentry = g
	e.setup_rig("mafia", str(g.name), body, weapon)
	session.fight.add_driver(e)
	e.global_position = Vector3(at.x, 0, at.z)
	e._face(session.player.global_position - e.global_position)
	enemies.append(e)


# --- the palace's walls ----------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if session == null or session.player == null:
		return
	_keep(session.player)
	for d: Node3D in session.fight.drivers:
		_keep(d)
	if state == "fight":
		_blade(delta)
		_late_ones(delta)
		_nobody_waits(delta)
	_lights += delta
	if _lights > 0.05:
		var p := session.player.global_position + Vector3.UP * base
		watch.palace.step_lights(p, _lights)
		var cam := get_viewport().get_camera_3d()
		if cam:
			watch.palace.rim.basis = Basis.from_euler(Vector3(deg_to_rad(-14.0), cam.global_rotation.y + 1.9, 0))
		_lights = 0.0


## Guards who see the fight come in too, as long as there is room for one more.
func _late_ones(delta: float) -> void:
	_joins -= delta
	if _joins > 0.0 or box.has_area():
		return
	_joins = 0.6
	var up := 0
	for e: D4Driver in enemies:
		up += 0 if e.out else 1
	var most := int(_n("join_most"))
	if up == 0 or up >= most:
		return
	var p := session.player.global_position + Vector3.UP * base
	for g in watch.nearest(p, _n("join")):
		if g.held or not g.alive() or g.level != level or g in _men or g is D22SniperMan or g.doing() == "doze" or not watch.clear_line(level, g.position, p):
			continue
		_men.append(g)
		g._rouse()
		g.held = true
		var arms: Array = Config.value("d22_fight", "weapons")
		_enter_man(g, g.position, str(arms[g.number % arms.size()]))
		(session.fight.brain as D5Brain)._attackers = maxi(int(_n("attackers")), up + 1)
		print("[D22Arena] %s joins (d22_arena.gd _late_ones; [d22_fight] join, join_most)" % g.name)
		return


## Draft 29.5: he wears the katana: he has it in his hand in this fight, too, and gets it back at once if he loses it.
var _blade_t := 0.0


func _blade(delta: float) -> void:
	var w := session.weapon
	if w == null or watch.katana == null or not watch.katana.equipped or not D28Katana.stays():
		return
	w.katana = true
	_blade_t = _blade_t + delta if w.kind == "none" else 0.0
	if _blade_t > 0.4 and session.player.state == D4Player.State.FREE:
		_blade_t = 0.0
		w.take_blade()


## Whoever has not struck for a while, though he could, strikes now, whatever the waves say.
func _nobody_waits(delta: float) -> void:
	var f := session.fight
	if _n("idle_most") <= 0.0 or f.over or f.finisher_running or not f.brain.enabled or (f.brain as D5Brain).held or f.player.is_defeated():
		return
	for e: D4Driver in enemies:
		var i: Array = _idle.get_or_add(e, [e.punches, 0.0])
		if e.punches != i[0] or not e.can_fight() or e.state != D4Driver.State.IDLE:
			_idle[e] = [e.punches, 0.0]
			continue
		i[1] += delta
		if i[1] > _n("idle_most") and e.mind != D4Driver.Mind.ATTACKING and not e.hit_locked() and not f.player.is_queued(e):
			i[1] = _n("idle_most") * 0.4
			e.has_slot = true
			e._begin_attack(false)


## Nobody goes through a wall or over an edge, whatever moves him.
func _keep(who: Node3D) -> void:
	if who == null or not is_instance_valid(who):
		return
	var p := who.global_position
	if box.has_area():
		who.global_position = Vector3(clampf(p.x, box.position.x, box.end.x), p.y, clampf(p.z, box.position.y, box.end.y))
		return
	var r := watch.palace.routes
	var c := Vector2i(roundi(p.x / D22Routes.CELL), roundi(p.z / D22Routes.CELL))
	var g := r.grids[level]
	if g.is_in_boundsv(c) and not g.is_point_solid(c):
		var last: Vector3 = who.get_meta("d22_at", p)
		if last.distance_to(p) < 0.9 or watch.clear_line(level, last, p):  # (not through a thin wall in one step)
			who.set_meta("d22_at", p)
			return
	var back: Vector3 = who.get_meta("d22_at", p)
	c = r.cell(level, p, 2)
	if c.x != 9999:
		var o := r.place(level, c)
		var q := Vector3(clampf(p.x, o.x - 0.24, o.x + 0.24), p.y, clampf(p.z, o.z - 0.24, o.z + 0.24))
		if watch.clear_line(level, back, q) or back == p:
			who.global_position = q
			who.set_meta("d22_at", q)
			return
	who.global_position = Vector3(back.x, p.y, back.z)


func obstacle(_from: Vector3, _dir: Vector3, _reach: float) -> Dictionary:
	return {}


func wall_on(from: Vector3, dir: Vector3) -> Dictionary:
	dir.y = 0.0
	var a := Vector3(from.x, 1.0, from.z)
	var h := walk._ray(a, a + dir.normalized() * 30.0)
	return {"far": 30.0 if h.is_empty() else a.distance_to(h["position"]), "high": not h.is_empty(), "low_between": false}


func wall_ahead(from: Vector3, dir: Vector3, reach: float) -> float:
	var a := Vector3(from.x, 1.3, from.z)
	var h := walk._ray(a, a + dir.normalized() * reach)
	return 0.0 if h.is_empty() or -(h["normal"] as Vector3).dot(dir.normalized()) < 0.8 else a.distance_to(h["position"])


func way_round(_from: Vector3, dir: Vector3, _side: float, _kept: Dictionary) -> Vector3:
	return dir  # (D22Nav has done it)


func clear(where: Vector3) -> bool:
	if box.has_area():
		return box.has_point(Vector2(where.x, where.z))
	return watch.watch_free(level, where) and (session == null or watch.clear_line(level, session.player.global_position, where))


# --- the end ------------------------------------------------------------------------------------------------------------------------

func over(why: String) -> void:
	if state != "fight":
		return
	session.fight.end_fight()
	if why == "defeated":
		state = "lost"
		var t := func(k: String) -> String: return str(Config.value("d22_fight", k))
		session.hud.show_end_screen(t.call("lost_title"), t.call("lost_text"), t.call("retry_text"))
		lost.emit()
		return
	state = "won"
	won.emit()
	print("[D22Arena] won, health %d of %d" % [session.player.health, session.player.max_health])
	var p := session.player.global_position + Vector3.UP * base
	var yaw := session.camera.global_rotation.y
	var eye := session.camera.global_transform
	eye.origin.y += base
	walk.health = clampf(session.player.health / session.player.max_health, 0.05, 1.0)
	for e in enemies:  # they stay where they lie
		var g := (e as D22Foe).sentry
		g.position = Vector3(e.global_position.x, base, e.global_position.z)
		g.level = level
		e.collision_layer = 0
		e.reparent(watch, true)
		e.process_mode = Node.PROCESS_MODE_DISABLED
		g.corpse = e
		g.put_down()
	D17GameSpeed.reset()
	session.hud.visible = false
	_put_low(0.0)
	walk.process_mode = Node.PROCESS_MODE_INHERIT
	walk.visible = true
	walk.ui.visible = true
	walk.put(p, yaw)
	D22Glide.fly(watch, eye, walk.cam, _n("glide"))
	_leave(true)


func retry() -> void:
	if state != "lost":
		return
	state = ""
	D17GameSpeed.reset()
	_put_low(0.0)
	for g in _men:
		g.reset()
	for g in watch.guards:
		if g.alive():
			g.reset()
	walk.health = 1.0
	walk.process_mode = Node.PROCESS_MODE_INHERIT
	walk.visible = true
	walk.ui.visible = true
	walk.put(watch.safe["at"], watch.safe["yaw"])
	walk.cam.make_current()
	_leave(false)


func _leave(won_: bool) -> void:
	watch.blind = false
	watch.arena = null
	finished.emit(won_)
	watch.fight_over.emit(won_)
	_holder.queue_free()
