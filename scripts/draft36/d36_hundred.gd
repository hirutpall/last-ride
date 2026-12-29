class_name D36Hundred
extends Node3D
## Draft 36, M5: "boss" = they see the Jailer again (Mini Boss 2): he locks the cruise with the golden keys and goes into the hangar;
## "hundred" = 100 guards on the way there. Unseen he may walk in. Seen: the hangar shuts and all of them come, never more than `alive` at
## once, the next out of a door Player 1 does not look at (_come_out). A checkpoint in the middle. Words, places, numbers: [d36_hundred].

const POOL := 12

var mission: D36Mission
var scene: D36Scene
var watch: D36Watch
var walk: D22Walk
var sneak: D36Sneak
var jailer: D36Man
var men: Array[D22Sentry] = []
var fallen := 0                 # of the 100
var half := false               # the checkpoint in the middle is reached
var alarm := false              # they know of him: all of them come
var most := 0                   # tests: alive at once
var popped := 0                 # tests: came out before his eyes
var falls := 0                  # tests: he was shot down
var _saved := 0
var _gone := {}                 # man -> seconds since he fell
var _off: Array[D22Sentry] = [] # waiting behind the doors
var _next := 0.0
var _call := 0.0
var _filled := 0
var _left: Label
var _squad: Squad
var _shutter: StaticBody3D
var _back_door: StaticBody3D
var _leaf: Node3D
var _dark: MeshInstance3D
var _keys: Node3D
var _was_down := false
var _lamp: OmniLight3D          # for the lock and the faces, in the film
var _hidden: Array[Node3D] = []
var _spread: Array = []         # Draft 41: the rounds of all 100 (D41Spread)


class Squad extends D24Crew.Squad:
	func shoot(delta: float) -> void:
		super(delta * float(D36Hundred.h_("friends")) / D24Watch._g("friends"))


static func h_(key: String) -> Variant:
	return Config.value("d36_hundred", key)


static func on() -> bool:
	return Config.has_value("d36_hundred", "enabled") and bool(h_("enabled"))


static func most_alive() -> int:
	if D41Spread.on():
		return int(h_("many"))
	return mini(int(h_("alive_low" if D19Detail.low() else "alive")), POOL)


func make(m: D36Mission) -> void:
	mission = m
	scene = m.scene
	watch = scene.watch
	walk = scene.walk
	sneak = m.sneak
	var tale := D23Jailer.new()
	jailer = D36Man.make(m, tale._jailer(), "Jailer")
	tale.free()
	jailer.moves()
	scene.port.shape_light(jailer.rig)
	_keys = _golden_keys(jailer.rig)
	_hide_jailer()
	if D41Spread.on():
		_spread = D41Spread.rounds(watch, int(h_("many")), [D36Plan.INSIDE, h_("goal"), h_("half_at")])
	for i in most_alive() if D41Spread.on() else POOL:
		var g := D22Sentry.new()
		watch.add_child(g)
		g.setup(watch, 40 + i, -1, 0, _round(i))
		g.visible = false
		men.append(g)
	_doors()
	_lamp = OmniLight3D.new()
	_lamp.omni_range = 6.0
	_lamp.light_color = Color(1.0, 0.86, 0.66)
	_lamp.light_energy = float(h_("film_light"))
	_lamp.visible = false
	add_child(_lamp)
	_left = Label.new()
	_left.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_left.offset_top = 92
	_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_left.add_theme_font_size_override("font_size", 34)
	_left.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))
	_left.add_theme_color_override("font_outline_color", Color.BLACK)
	_left.add_theme_constant_override("outline_size", 10)
	_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.visible = false
	walk.ui.add_child(_left)


## His round while nobody knows of Player 1: [[place, seconds, looks to (degrees), what he does], ...].
func _round(i: int) -> Array:
	if not _spread.is_empty():
		return _spread[i]
	return ((h_("rounds") as Array)[i] as Array).map(func(e: Array) -> Array: return [e[0], e[1], Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(e[2])), e[3]])


## The bunch of keys in his right hand (the ones at his hip are D23Jailer's).
func _golden_keys(r: D4Rig) -> Node3D:
	var gold := D18Shapes.material(Color(1.0, 0.76, 0.22), 0.25, 0.7, 0.9)
	var s := D18Shapes.new()
	for k in 4:
		s.box("g", Vector3(0.02, 0.13, 0.008), Vector3(0.028 * (k - 1.5), -0.09, 0), Basis(Vector3.BACK, 0.22 * (k - 1.5)))
	s.box("g", Vector3(0.09, 0.02, 0.012), Vector3(0, -0.02, 0))
	var m := MeshInstance3D.new()
	m.mesh = s.mesh({"g": gold})
	var hand: BoneAttachment3D = r.joints["r_wrist"]
	hand.add_child(m)
	var wrist := r._rest("RightHand")
	var dir := (wrist - r._rest("RightForeArm")).normalized()
	m.transform = r.skeleton.get_bone_global_rest(r.skeleton.find_bone(hand.bone_name)).affine_inverse() * Transform3D(Basis.IDENTITY, wrist + dir * 0.1)
	m.visible = false
	return m


func _hide_jailer() -> void:
	jailer.visible = false
	jailer.rest(true)


# --- doors that move -------------------------------------------------------------------------------------------------------------------------------

func _doors() -> void:
	var r := D36Plan.HANGAR
	var z := r.get_center().y
	_shutter = _slab(Vector3(0.16, 8.0, 12.0), Vector3(r.position.x + 0.2, 4.0, z), Color(0.3, 0.33, 0.36))
	_back_door = _slab(Vector3(0.14, 2.6, 1.6), Vector3(r.end.x - 0.2, 1.3, z), Color(0.2, 0.09, 0.07))
	_shut(false, true)
	# The door of the ship: a dark hole and a leaf before the painted one.
	var e := D36Plan.ENTRANCE
	_dark = _plate(Vector3(2.2, 2.5, 0.02), e + Vector3(0, 1.25, -0.57), Color(0.01, 0.01, 0.015))
	_leaf = Node3D.new()
	_leaf.position = e + Vector3(-1.1, 0, -0.52)
	add_child(_leaf)
	var v := _plate(Vector3(2.2, 2.5, 0.07), Vector3(1.1, 1.25, 0), Color(0.22, 0.1, 0.08))
	v.reparent(_leaf, false)
	var lock := _plate(Vector3(0.2, 0.26, 0.05), Vector3(1.95, 1.2, 0.06), Color(1.0, 0.76, 0.22), 0.7)
	lock.reparent(_leaf, false)
	_dark.visible = false


func _plate(size: Vector3, at: Vector3, c: Color, glow := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = D18Shapes.material(c, 0.6, 0.3, glow)
	m.position = at
	add_child(m)
	return m


func _slab(size: Vector3, at: Vector3, c: Color) -> StaticBody3D:
	var s := StaticBody3D.new()
	s.collision_layer = D22Palace.LAYER
	s.collision_mask = 0
	s.position = at
	add_child(s)
	var b := BoxShape3D.new()
	b.size = size
	var k := CollisionShape3D.new()
	k.shape = b
	s.add_child(k)
	_plate(size, Vector3.ZERO, c).reparent(s, false)
	return s


## The big shutter of the hangar.
func _shut(yes: bool, at_once := false) -> void:
	_shutter.collision_layer = D22Palace.LAYER if yes else 0
	var y := 4.0 if yes else 12.1
	if at_once:
		_shutter.position.y = y
		_shutter.visible = yes
		return
	_shutter.visible = true
	AudioCues.play("stick_hit_heavy", 0.5)
	var tw := create_tween()
	tw.tween_property(_shutter, "position:y", y, 1.6).set_trans(Tween.TRANS_QUAD)
	if not yes:
		tw.tween_property(_shutter, "visible", false, 0.0)


# --- the film: he is alive ------------------------------------------------------------------------------------------------------------------------

func boss(from_checkpoint: bool) -> void:
	watch.wake(false)
	sneak.open_door(true)
	if from_checkpoint or sneak.company == null:
		sneak._put(D36Plan.INSIDE, 0.0)
		sneak._rebels("rebels_in")
	_shut(false, true)
	sneak._film(true)
	var e := D36Plan.ENTRANCE
	var j := jailer
	j.visible = false
	j.rest(false)
	j.put(e + Vector3(0.1, 0, -0.95), PI)
	j.rig.play("jl/stand")
	_leaf.rotation.y = 0.0
	_dark.visible = true
	_shot(0)
	walk.lights_at = e
	_lamp.visible = true
	_lamp.position = e + Vector3(1.6, 2.7, 2.2)
	_talk("words_first")
	if not await j.wait(1.2):
		return
	AudioCues.play("shop_door", 0.55)
	_swing(-1.9, 0.8)
	if not await j.wait(0.45):
		return
	j.visible = true
	if not await j.go([e + Vector3(0.1, 0, 1.35)], 1.25, "walk"):
		return
	j.rig.play("jl/stand")
	if not await j.turn_to(e + Vector3(0.6, 0, -1.0), 0.5):
		return
	AudioCues.play("shop_door", 0.5)
	_swing(0.0, 0.5)
	if not await j.wait(0.5) or not await j.go([e + Vector3(0.55, 0, 0.25)], 1.25, "walk"):
		return
	_dark.visible = false
	j.rotation.y = 0.0
	_shot(1)
	_keys.visible = true
	j.rig.play("hg/use")
	for k in 2:
		if not await j.wait(0.6):
			return
		AudioCues.play("stick_block", 1.7 - 0.3 * k)
	if not await j.wait(0.7):
		return
	_shot(2)
	var z := D36Plan.QUAY
	if not await j.go([Vector3(0.3, e.y, z - 4.2), Vector3(0.3, 0, z + 1.1), Vector3(1.5, 0, z + 4.0), Vector3(5.0, 0, z + 9.0)], 2.1, "walk", 1.5):
		return
	_keys.visible = false
	var g := D36Plan.HANGAR
	var door := Vector3(g.position.x, 0, g.get_center().y)
	j.put(door + Vector3(-9.0, 0, 1.0), 0.0)
	walk.lights_at = door
	_lamp.position = door + Vector3(-7.0, 3.2, 3.0)
	_shot(3)
	if not await j.go([door + Vector3(7.0, 0, 0)], 2.1, "walk", 1.5):
		return
	_hide_jailer()
	await _faces()


func _swing(to: float, t: float) -> void:
	create_tween().tween_property(_leaf, "rotation:y", to, t).set_trans(Tween.TRANS_SINE)


## The camera of the film: [from, looks at, how wide].
func _shot(k: int) -> void:
	var c: Array = (h_("camera") as Array)[k]
	sneak._cam.fov = c[2]
	sneak._cam.global_position = c[0]
	sneak._cam.look_at(c[1])


## Arjun, then Ramanna, from the front.
func _faces() -> void:
	walk.lights_at = walk.at
	var c := sneak.company
	for l: Array in h_("words"):
		var who: Node3D = null
		for m in c.mates + mission.rebels:
			if m.name == l[0] and m.visible:
				who = m
		if who:
			var ahead := -who.global_basis.z
			var side := ahead.cross(Vector3.UP)
			sneak._cam.fov = 40.0
			sneak._cam.global_position = who.global_position + Vector3.UP * (1.62 if who is D22Mate else 1.35) + ahead * 1.5 + side * 0.45
			sneak._cam.look_at(who.global_position + Vector3.UP * (1.52 if who is D22Mate else 1.05))
			_lamp.position = sneak._cam.global_position + Vector3.UP * 0.7
			_show_all()
			for o: Node3D in [walk.rig] + c.mates:      # nobody stands in the picture before him
				if o.visible and o != who and D36Runner.flat(o.global_position, sneak._cam.global_position) < D36Runner.flat(who.global_position, sneak._cam.global_position) + 0.15:
					o.visible = false
					_hidden.append(o)
		sneak.say(l)
		if not await jailer.wait(float(l[2])):
			return
	_show_all()


func _show_all() -> void:
	for o in _hidden:
		o.visible = true
	_hidden.clear()


func _talk(key: String) -> void:
	var me := mission.turn
	for l: Array in h_(key):
		sneak.say(l)
		await get_tree().create_timer(float(l[2]), false).timeout
		if mission.turn != me:
			return
	if walk.filmed:
		sneak.say(["", ""])


# --- the way to the hangar ------------------------------------------------------------------------------------------------------------------------

func hundred(from_checkpoint: bool, from: Dictionary) -> void:
	if from_checkpoint:
		half = bool(from.get("half", false))
		_saved = int(from.get("fallen", 0))
		sneak.gather()
	if walk.filmed:
		sneak._film(false)
	_hide_jailer()
	_show_all()
	_lamp.visible = false
	sneak.open_door(true)
	_with_the_rebels()
	watch.use(men)
	watch.fights = true
	watch.sniper.tough = float(h_("tough"))
	D22Shootout.more = h_("fight")
	_set_up(from_checkpoint)
	_talk("hints")
	var goal: Vector3 = h_("goal")
	var me := mission.turn
	while true:
		var d: float = await mission.tick
		if mission.turn != me:
			return
		if watch.sniper._down:
			_was_down = true
			continue
		if _was_down:      # (it is dark: everything as at the last checkpoint)
			_was_down = false
			falls += 1
			_set_up(true)
			sneak.say(["", h_("again")])
			continue
		_mind(d)
		var middle := int(h_("many")) / 2      # on the way, or of the men
		if not half and walk.at.z < float(h_("half_z")) and walk.at.y < 2.0 or _saved < middle and fallen >= middle:
			half = true
			_saved = fallen
			_keep()
			sneak.say(["", h_("half_said")])
		if not walk.busy and not alarm and D36Runner.flat(walk.at, goal) < 2.4 and walk.at.y < 2.0:
			break
	AudioCues.play("counter_success", 1.0)
	stop()


func _keep() -> void:
	D36Mission.keep("hundred", 0, {"half": half, "fallen": _saved})
	watch.safe = {"at": h_("half_at") if half else D36Plan.INSIDE, "yaw": 0.0}


## As at the checkpoint: so many are left, and nobody knows of him.
func _set_up(put: bool) -> void:
	fallen = _saved
	alarm = false
	_gone.clear()
	_off.clear()
	_filled = fallen / int(h_("refill_every"))
	_shut(false, true)
	if watch.shootout:
		watch.shootout._end(false)
	watch.wake(true)
	_keep()
	if put:
		sneak._put(watch.safe["at"], 0.0)
		walk.health = 1.0
	var out := {}      # (Draft 41: who does not stand outside: the fallen, nearest to him, and the few in the houses)
	if D41Spread.on():
		var at: Vector3 = watch.safe["at"]
		var all := range(men.size())
		all.sort_custom(func(a: int, b: int) -> bool: return (_round(a)[0][0] as Vector3).distance_to(at) < (_round(b)[0][0] as Vector3).distance_to(at))
		for i: int in all.slice(0, fallen):
			out[i] = true
		var inside := mini(int(D41Spread.p_("inside")), _in_stock())
		for k in inside:
			out[all[fallen + int((k + 0.5) * _in_stock() / inside)]] = true
	for i in men.size():
		var g := men[i]
		g._round = _round(i)
		g.reset()
		if D41Spread.on():
			if out.has(i):
				_away(g)
			continue
		if i >= mini(most_alive(), _in_stock()) or put and g.position.distance_to(walk.at) < float(h_("free")):
			_away(g)
	sneak._show_ring(h_("goal"))
	_left.visible = true
	_count()


## He is behind a door until he comes out.
func _away(g: D22Sentry) -> void:
	g.reset()
	g.mode = D22Sentry.Mode.DOWN
	g.gone = true
	g.show_him(false)
	g.shown = false
	g.visible = false
	g.position = Vector3(0, -30, 0)
	if not g in _off:
		_off.append(g)


func _in_stock() -> int:
	return int(h_("many")) - fallen


func _alive() -> int:
	return men.filter(func(g: D22Sentry) -> bool: return g.alive()).size()


func _count() -> void:
	_left.text = str(h_("left")) % _in_stock()


## Every frame of this part.
func _mind(delta: float) -> void:
	if watch.shootout and not alarm:
		_alarm()
	if watch.shootout and is_instance_valid(watch.shootout._left):
		watch.shootout._left.visible = false      # (his own count is there)
	sneak.company.roofs = _squad if watch.shootout else null      # (with it they shoot, without it they stay in cover)
	most = maxi(most, _alive())
	for g in men:
		if g in _off or g.alive() or g.held:
			continue
		if not _gone.has(g):
			_gone[g] = 0.0
			fallen += 1
			_count()
			if fallen >= int(h_("many")):
				_all_down()
		_gone[g] += delta
		var t: float = _gone[g] - float(h_("lies"))
		if t > 0.0:      # he sinks away, and is free for the next one
			g.position.y = -minf(t / 1.2, 1.0) * 0.55
			if g.has_meta("pool"):
				if is_instance_valid(g.get_meta("pool")):
					(g.get_meta("pool") as Node).queue_free()
				g.remove_meta("pool")
		if t > 1.2:
			_gone.erase(g)
			_away(g)
			_tidy_guns()
	_next -= delta
	if _next <= 0.0 and not _off.is_empty() and _alive() < mini(most_alive(), _in_stock()):
		if D41Spread.on() and not alarm:      # (D41Alarm asks for one now and then)
			_next = 1.0
		else:
			_next = float(h_("every_loud" if alarm else "every_quiet"))
			_come_out(_off.pop_front())
	if alarm:
		_call -= delta
		if _call <= 0.0:
			_call = 0.6
			_all_come()
		if fallen / int(h_("refill_every")) > _filled:
			_filled = fallen / int(h_("refill_every"))
			_bullets()


func _alarm() -> void:
	alarm = true
	_shut(true)
	sneak._show_ring(Vector3.INF)
	_bullets()
	_talk("loud")
	print("[D36Hundred] seen: all %d come (d36_hundred.gd _alarm; [d36_hundred] alive, every_loud)" % _in_stock())


func _all_down() -> void:
	alarm = false
	_shut(false)
	sneak._show_ring(h_("goal"))
	_talk("won")


## Bullets from the friends, so that he does not have to pick up every single gun.
func _bullets() -> void:
	var p := watch.pistol
	if p == null or not p.has:
		return
	p.loaded = maxi(p.loaded, int(D22Pistol._f("magazine")))
	p.spare = maxi(p.spare, int(h_("spare")))


## Whoever does not know where he is runs there; whoever sees him is in the fight, up to so many.
func _all_come() -> void:
	var s := watch.shootout
	if D41Spread.on():
		_from_everywhere(s)
		return
	for g in men:
		if not g.alive() or g.held or g.mode in [D22Sentry.Mode.SHOOT, D22Sentry.Mode.SEEN]:
			continue
		if s and not s._over and s.men.size() < most_alive() and g.position.distance_to(walk.at) < float(h_("joins")) and watch.ray(g.eye(), walk.at + Vector3.UP * 1.2).is_empty():
			s._add(g)
		elif g.mode != D22Sentry.Mode.HUNT or g._way.is_empty():
			g.hunt(walk.at, 20.0)


## Draft 41: they stand all over the port: the nearest run to him, always so many, the others keep their places until it is their turn.
func _from_everywhere(s: D22Shootout) -> void:
	var near := watch.nearest(walk.at, 400.0)
	var coming := near.filter(func(g: D22Sentry) -> bool: return g.mode in [D22Sentry.Mode.SHOOT, D22Sentry.Mode.HUNT]).size()
	var new := 0
	for g in near:
		if g.mode in [D22Sentry.Mode.SHOOT, D22Sentry.Mode.SEEN]:
			continue
		if s and not s._over and s.men.size() < int(D41Spread.p_("most")) and g.position.distance_to(walk.at) < float(h_("joins")) and watch.ray(g.eye(), walk.at + Vector3.UP * 1.2).is_empty():
			s._add(g)
			continue
		if g.mode == D22Sentry.Mode.HUNT and not g._way.is_empty() and g.rush > 0.0:
			continue
		if g.mode != D22Sentry.Mode.HUNT:
			if coming >= int(D41Spread.p_("coming")) or new >= 3:
				continue
			coming += 1
			new += 1
		g.hunt(walk.at, 20.0)
		g.rush = D41Spread.p_("rush")


## D41Alarm: one of those in the houses; `to` = INF: on his own round, where Player 1 is not.
func newcomer(to: Vector3) -> D22Sentry:
	if _off.is_empty() or alarm or _alive() >= _in_stock():
		return null
	for g in _off:
		var r := _round(men.find(g))
		var goal: Vector3 = r[0][0] if to == Vector3.INF else to
		if to == Vector3.INF and goal.distance_to(walk.at) < D41Alarm.a_("door_far"):
			continue
		var best: Array = []
		var least := INF
		for e: Array in D36Plan.doors() + D36Plan.BACK_DOORS:
			var p: Vector3 = e[0] + (e[1] as Vector3) * 0.6
			if p.distance_to(goal) < least and p.distance_to(walk.at) > float(h_("free")) and not _seen(p):
				least = p.distance_to(goal)
				best = e
		if best.is_empty():
			return null
		_off.erase(g)
		watch.come_out(g, best, r)
		if to != Vector3.INF:
			g._go_to(0, to)
		return g
	return null


## Out of a door: not before his eyes, in a fight one near him, else the one nearest to his round.
func _come_out(g: D22Sentry) -> void:
	var i := men.find(g)
	var to: Vector3 = walk.at if alarm else _round(i)[0][0]
	var best: Array = []
	var least := INF
	for e: Array in D36Plan.doors() + D36Plan.BACK_DOORS:
		var p: Vector3 = e[0] + (e[1] as Vector3) * 0.6
		var far := p.distance_to(walk.at)
		var cost := p.distance_to(to) + randf() * 6.0 + (60.0 if far < float(h_("free")) else 0.0) + (200.0 if _seen(p) else 0.0)
		if men.any(func(o: D22Sentry) -> bool: return o.alive() and o.position.distance_to(p) < 1.2):
			cost += 100.0
		if cost < least:
			least = cost
			best = e
	var at: Vector3 = best[0] + (best[1] as Vector3) * 0.6
	popped += int(_seen(at))
	g._round = _round(i)
	g.reset()
	g.gone = false
	g.position = at
	g.rotation.y = atan2(-(best[1] as Vector3).x, -(best[1] as Vector3).z)
	if alarm:
		g.hunt(walk.at, 20.0)
		if D41Spread.on():
			g.rush = D41Spread.p_("rush")
	else:
		g._go_to(0, g._round[0][0])


## Would he stand in the picture there?
func _seen(p: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	for y: float in [0.3, 1.6]:
		if cam.is_position_in_frustum(p + Vector3.UP * y) and watch.ray(cam.global_position, p + Vector3.UP * y).is_empty():
			return true
	return false


## Of 100 guns on the floor only the nearest few stay.
func _tidy_guns() -> void:
	var p := watch.pistol
	while p and p.lying.size() > int(h_("guns")):
		var worst: Dictionary = p.lying[0]
		for e: Dictionary in p.lying:
			if (e["at"] as Vector3).distance_to(walk.at) > (worst["at"] as Vector3).distance_to(walk.at):
				worst = e
		if p.fetch == worst:
			return
		p.lying.erase(worst)
		if is_instance_valid(worst["node"]):
			(worst["node"] as Node).queue_free()


## The rebels come along over the roofs, as on the island (D24Rebel, D36Runner), and everybody but Ramanna has a gun.
func _with_the_rebels() -> void:
	var c := sneak.company
	if _squad:
		return
	_squad = Squad.new()
	_squad.name = "Squad"
	_squad.story = c
	_squad.watch = watch
	_squad.walk = walk
	c.add_child(_squad)
	for i in 4:
		var man := mission.rebels[i]
		D19Street.sleep(man.rig, false)
		var m := D24Rebel.new()
		m.story = c
		m.who = i
		m.number_ = i
		m.data = (Config.value("d24_quests", "rebels") as Array)[i]
		m.name = str(man.name)
		c.add_child(m)
		m.position = man.position
		m.rig = man.rig
		man.rig.reparent(m, false)
		m.rig.transform = Transform3D(Basis(Vector3.UP, man.rotation.y), Vector3.ZERO)
		m.rig.in_air = false
		man.visible = false
		c._join(m)
	for m in c.mates:
		_squad._wait[m] = 1.0 + 0.7 * m.number
		if m.name != mission.ramanna.name:
			m.take_gun()


## The part is over or skipped.
func stop() -> void:
	watch.fights = false
	alarm = false
	if watch.alarm:
		watch.alarm.stop()
	if watch.shootout:
		watch.shootout._end(false)
	for g in men:
		_away(g)
	watch.wake(false)
	watch.sniper.tough = 1.0
	if sneak.company:
		sneak.company.roofs = null
	_left.visible = false
	_show_all()
	_lamp.visible = false
	_shut(false, true)
	sneak._show_ring(Vector3.INF)
	_hide_jailer()
	_leaf.rotation.y = 0.0
	_dark.visible = false


## At the door of the hangar (M6 comes next).
func at_goal(from_checkpoint: bool) -> void:
	if from_checkpoint:
		sneak._put(h_("goal"), -PI / 2)
		_with_the_rebels()
	stop()
