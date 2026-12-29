class_name D22Story
extends Node3D
## Draft 22, step 6 (first half): the friends. Arjun and Kiran sit tied on chairs; Player 1 frees
## Arjun, who tells him where Kiran is, about the interrogation building (D22Fort) and the sniper,
## and gets a silenced gun. Freed friends follow (D22Mate, along `frames`, the trail of Player 1).
## Two guards together: `partner`, `chain`, `he_shot` (Arjun takes the second one). Up the tower with
## them (D22Climb); three parachutes (`packs`); when the sniper is dead the roof door opens.
## Numbers and words: [d22_story]. The order of the goals: D22Plan.GOALS, D22Guide.

signal freed(who: String)
signal finished

var watch: D22Watch
var walk: D22Walk
var guide: D22Guide
var mates: Array[D22Mate] = []   # who follows, Arjun first
var held := {}                   # goal number -> {mate, chair, ropes, at, to}
var frames: Array[Dictionary] = []
var base := 0
var clock := 0.0
var go_now := true               # false: the friend waits behind his man until Player 1 is at the other
var _jump := -1                  # the trail where he left the ground for the long way down
var _jump_t := 0.0
var solo := false                # what he does now nobody copies
var talking := false
var ended := false

var _was := Vector3.ZERO
var _paused := false
var _dist := 0.0
var _packs: Array[Node3D] = []
var _dressed := false
var _shot_wait := 1.0
var _door_said := false
var roofs: D23Roofs              # Draft 23: all five over the roofs (null = not yet)
var first_film := 0              # Draft 28 (D28PalaceSteps): 0 the jailer, 1 the escape, 2 none, straight over the roofs
var stash: D22Stash              # Kiran knows of it (null = none)


static func _f(key: String) -> float:
	return float(Config.value("d22_story", key))


static func _s(key: String) -> String:
	return str(Config.value("d22_story", key))


static func allowed() -> bool:
	return Config.has_value("d22_story", "enabled") and bool(Config.value("d22_story", "enabled"))


func begin(w: D22Watch, g: D22Guide) -> void:
	watch = w
	D22Shootout.more = {}
	walk = w.walk
	guide = g
	w.story = self
	for i in D22Plan.GOALS.size():
		if D22Plan.GOALS[i][3] == "friend":
			_sit(i)
			await get_tree().process_frame
	var before := walk.extra
	walk.extra = func() -> Dictionary:
		var a := _offer()
		return a if not a.is_empty() else before.call() if before.is_valid() else {}
	if D22Climb.allowed():
		var c := D22Climb.new()
		c.name = "Climb"
		add_child(c)
		c.begin(w, self)
	if D22Stash.allowed():
		stash = D22Stash.new()
		stash.name = "Stash"
		add_child(stash)
		stash.begin(w)
	D28Downed.start(self)
	_was = walk.at
	print("[D22Story] %d friends tied up (d22_story.gd; [d22_story])" % held.size())


# --- on their chairs ------------------------------------------------------------------------------------------------------

func _sit(i: int) -> void:
	var goal: Array = D22Plan.GOALS[i]
	var l := int(goal[2])
	var r := watch.palace.routes
	var p := r.place(l, r.cell(l, D22Guide.place(i), 8))
	for k in 60:  # room on all sides
		if watch._clear_seat(l, p):
			break
		var c := r.cell(l, D22Guide.place(i) + Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * k * 0.08, 3)
		if c.x != 9999:
			p = r.place(l, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = i
	var to := watch._open_way(rng, p)
	var m := D22Mate.new()
	add_child(m)
	m.make(self, (Config.value("d22_story", "names") as Array).find(str(goal[4]).capitalize()))
	m.position = p
	m.look(to)
	m.rig.play("hg/tied")
	var chair := D22Doings.furniture("chair", p, to, self)
	watch._block(l, p, 0.3)
	var ropes: Array = []
	for k in 3:
		var t := TorusMesh.new()
		t.inner_radius = 0.215
		t.outer_radius = 0.245
		t.rings = 20
		t.ring_segments = 6
		var rope := MeshInstance3D.new()
		rope.mesh = t
		rope.material_override = D18Shapes.material(Color(0.55, 0.42, 0.25), 0.9)
		rope.scale = Vector3(1.0, 1.0, 0.86)
		rope.position = p + to * 0.03 + Vector3.UP * (0.82 + k * 0.08)
		rope.rotation = Vector3(0.05 * (k - 1), atan2(-to.x, -to.z), 0.06)
		add_child(rope)
		ropes.append(rope)
	held[i] = {"mate": m, "chair": chair, "ropes": ropes, "at": p, "to": to}
	guide.moved[i] = p
	_men_round(p, l, int((Config.value("d22_story", "guards") as Array)[held.size() - 1]))


## Guards of his own; two of them stand together and talk.
func _men_round(p: Vector3, l: int, n: int) -> void:
	var places: Array = []
	for k in 40:
		if places.size() >= n:
			break
		var a := k * 2.4
		var q := p + Vector3(cos(a), 0, sin(a)) * (3.4 + 0.05 * k)
		if places.size() % 2 == 1:
			q = places[-1][0] + Vector3(cos(a), 0, sin(a)) * 1.15
		if watch.watch_free(l, q) and watch.clear_line(l, p + (q - p).normalized() * 0.8, q) and (places.size() % 2 == 0 or watch.clear_line(l, places[-1][0], q)):
			places.append([q])
	for k in places.size():
		var q: Vector3 = places[k][0]
		var pair := places.size() > (k ^ 1)
		var d: Vector3 = ((places[k ^ 1][0] - q) if pair else (q - p)).normalized()
		if not pair:  # alone: not with his face to the wall
			var rng := RandomNumberGenerator.new()
			rng.seed = 7 + k
			d = watch._open_way(rng, q)
		var g := D22Sentry.new()
		watch.add_child(g)
		g.setup(watch, watch.guards.size(), -1, l, [[q, 60.0, d, "talk" if pair else "stand"]])
		g.visible = false
		watch.guards.append(g)
		walk.enemies.append(g)


## The blue button beside a friend on his chair.
func _offer() -> Dictionary:
	for i: int in held:
		var h: Dictionary = held[i]
		if i in guide.open() and walk.at.distance_to(h["at"]) < _f("reach") and not walk.run_on:
			return {"kind": "do", "text": _s("text_free"), "do": _free.bind(i)}
	return {}


func _free(i: int) -> void:
	var h: Dictionary = held[i]
	var m: D22Mate = h["mate"]
	solo = true
	var was_blind := watch.blind
	watch.blind = true
	var to: Vector3 = h["to"]
	var d: Vector3 = (h["at"] - walk.at) * Vector3(1, 0, 1)
	walk._face(d.normalized())
	walk.rig.play("hg/use")
	AudioCues.play("cloth_change", 1.0)
	await get_tree().create_timer(0.75, false).timeout
	for r: Node3D in h["ropes"]:
		r.queue_free()
	AudioCues.play("hit_cloth", 0.8)
	m.rig.play("hg/free")
	await get_tree().create_timer(1.1, false).timeout
	walk.rig.play("idle")
	held.erase(i)
	# He stands up, a step from Player 1.
	var stand: Vector3 = h["at"]
	var least := INF
	for k in 16:
		var q := walk.at + Vector3(1.4, 0, 0).rotated(Vector3.UP, TAU * k / 16.0)
		if watch.watch_free(walk.level(), q) and free_from(walk.at, q) and q.distance_to(h["at"]) < least:
			least = q.distance_to(h["at"])
			stand = q
	var tw := m.create_tween()
	tw.tween_property(m, "position", stand, 0.3)
	m.rig.play("pal/tall")
	await tw.finished
	m.look(((walk.at - stand) * Vector3(1, 0, 1)).normalized())
	walk._face(((stand - walk.at) * Vector3(1, 0, 1)).normalized())
	guide.reach(i)
	await _talk(m, "lines_" + m.name.to_lower())
	if m.who == 0 and D22Pistol.allowed():
		m.take_gun()
		AudioCues.play("fin_joint_crack", 1.5)
		watch.sniper.say(_s("hint_chain"))
	elif m.who == 3 and stash:
		stash.tell()
	_join(m)
	solo = false
	watch.blind = was_blind
	watch.hear(walk.at, 0.0)
	freed.emit(str(m.name))
	print("[D22Story] %s is free (d22_story.gd _free)" % m.name)


func _join(m: D22Mate) -> void:
	m.follows = true
	m.number = mates.size()
	mates.append(m)
	if frames.is_empty():
		_note(false)
	m.join()


## Tests and the test scene's button: both are free at once and with him.
func free_all() -> void:
	guide.reach(0)
	for i: int in held.keys():
		free_one(i)
	if stash:
		stash.tell()
	place_mates()


## Free at once and with him, without a scene.
func free_one(i: int) -> void:
	var h: Dictionary = held[i]
	for r: Node3D in h["ropes"]:
		r.queue_free()
	held.erase(i)
	guide.reach(i)
	_join(h["mate"])
	if (h["mate"] as D22Mate).who == 0:
		(h["mate"] as D22Mate).take_gun()


# --- talking --------------------------------------------------------------------------------------------------------------------

## [who, words, seconds, what one sees meanwhile]. A tap goes on.
func _talk(m: D22Mate, key: String) -> void:
	talking = true
	walk.ui.visible = false
	var eye := walk.cam.global_transform
	var cam := Camera3D.new()
	cam.environment = walk.cam.environment
	cam.far = walk.cam.far
	cam.near = 0.08
	cam.fov = 48.0
	add_child(cam)
	var box := D18Box.new()
	add_child(box)
	await get_tree().process_frame
	for l: Array in Config.value("d22_story", key):
		_shot(cam, m, str(l[3]), str(l[0]) == "YOU")
		if str(l[3]) != "" and m.gun == null and str(l[3]) == "gun":
			m.take_gun()
			AudioCues.play("fin_joint_crack", 1.5)
		walk.rig.play("do/talk" if str(l[0]) == "YOU" else "pal/tall")
		m.rig.play("pal/tall" if str(l[0]) == "YOU" else "do/talk")
		box.say(str(l[0]), str(l[1]), float(l[2]))
		await box.done
	box.queue_free()
	walk.rig.play("idle")
	walk.lights_at = Vector3.INF
	walk.ui.visible = true
	D22Glide.fly(walk, cam.global_transform if cam.global_position.distance_to(walk.at) < 6.0 else eye, walk.cam, 0.6)
	cam.queue_free()
	talking = false


func _shot(cam: Camera3D, m: D22Mate, what: String, mine: bool) -> void:
	var list: Dictionary = Config.value("d22_story", "shots")
	if what.begins_with("stash") and stash:
		var b := stash.boxes[int(what.right(1)) - 1]
		var n: Node3D = b["node"]
		var look: Vector3 = n.position + Vector3.UP * 0.5
		var far := look
		for q: float in [0.5, -0.5, 0.0, 0.9, -0.9]:  # from its front, where there is most room
			var way := (-n.basis.z).rotated(Vector3.UP, q) * 4.2 + Vector3.UP * 1.3
			var h := walk._ray(look + Vector3.UP * 0.3, look + way)
			var p: Vector3 = look + way if h.is_empty() else look + (h["position"] - look) * 0.85
			if p.distance_to(look) > far.distance_to(look) + 0.2:
				far = p
		cam.make_current()
		cam.global_position = far
		cam.look_at(look)
		walk.lights_at = n.position
		return
	cam.make_current()
	if list.has(what):
		var e: Array = list[what]
		cam.global_position = e[0]
		cam.look_at(e[1])
		walk.lights_at = e[1] * Vector3(1, 0, 1)
		return
	walk.lights_at = Vector3.INF
	# Over the shoulder of the one who listens, on the side with more room.
	var a := walk.at if mine else m.position
	var b := m.position if mine else walk.at
	var d := ((a - b) * Vector3(1, 0, 1)).normalized()
	var mid := (a + b) / 2 + Vector3.UP * 1.45
	var best := mid
	for q: float in [0.75, -0.75, 1.2, -1.2, 1.6, -1.6]:
		var way := (-d).rotated(Vector3.UP, q) * 2.0
		var h := walk._ray(mid, mid + way)
		var p: Vector3 = mid + way if h.is_empty() else mid + (h["position"] - mid) * 0.85
		if p.distance_to(mid) > best.distance_to(mid) + 0.15:
			best = p
	cam.global_position = best + Vector3.UP * 0.12
	cam.look_at(a.lerp(mid, 0.3) * Vector3(1, 0, 1) + Vector3.UP * (mid.y - 0.05))


## Said on the way, without stopping: [who, words], ...
func chat(key: String) -> void:
	for l: Array in Config.value("d22_story", key):
		watch.sniper.say("%s:  %s" % [l[0], l[1]])
		await get_tree().create_timer(2.4, false).timeout


# --- the trail -------------------------------------------------------------------------------------------------------------------------

func new_trail() -> void:
	base += frames.size()
	frames.clear()
	_was = walk.at
	_note(false)


func _note(busy: bool) -> void:
	var anim := walk.rig.anim
	var clip := String(anim.assigned_animation)
	var c := walk.chute
	var p := walk.rig.position if busy else walk.at
	if not frames.is_empty():
		_dist += p.distance_to(frames[-1]["p"])
	frames.append({"p": p, "b": walk.rig.basis, "clip": clip, "pos": anim.current_animation_position if anim.is_playing() else 999.0, "busy": busy, "dist": _dist, "t": clock, "fly": walk.flying, "wing": c._wing.transform if c and c._wing and c.state == D22Chute.State.GLIDE else null})
	if frames.size() > 5400:
		frames = frames.slice(1800)
		base += 1800


## Gun taunt, close kill, finisher, taking a gun: that is his alone, the friends do not play it after him.
func _he_kills() -> bool:
	var p := watch.pistol
	return p != null and (p.rush != null and (p.rush.on or p.rush.solo) or p.env != null and p.env.on or p.disarm != null and p.disarm.on)


## Is there a jump or a climb between his place on the trail and the end of it?
func jump_between(i: int) -> bool:
	var f := frames[i - base]
	for k in range(frames.size() - 1, i - base, -6):
		if frames[k]["busy"]:
			return true
		if frames[k]["dist"] - f["dist"] < 0.1:
			break
	return false


func others(me: D22Mate) -> Array:
	var out: Array = [walk.at]
	for m in mates:
		if m != me and m.number < me.number:
			out.append(m.position)
	return out


## Can one step from `a` to `b`?
func free_from(a: Vector3, b: Vector3) -> bool:
	var up := Vector3.UP * 0.8
	return walk._ray(a + up, b + up + (b - a).normalized() * 0.3).is_empty() and walk._floor(b, 0.4, 0.4) > -INF


## Beside him at once (he was put somewhere).
## Which side of him, how far out: 1, -1, 2, -2.
static func slot(i: int) -> float:
	return [1.0, -1.0, 2.0, -2.0][i % 4]


## Friend `i` does a move so many seconds after him.
func late(i: int) -> float:
	return (D23Roofs._f("late") if roofs else _f("late")) * (i + 1)


func place_mates() -> void:
	new_trail()
	for m in mates:
		if m.scripted:
			m.begin_script()
			m.scripted = false
		m._drop_wing()
		var to := walk.at
		for k: float in [2.6, -2.6, 1.6, -1.6, 0.8, -0.8]:
			var q := walk.at + walk.facing.rotated(Vector3.UP, k * signf(slot(m.number))) * (1.1 if m.number < 2 else 2.0)
			if free_from(walk.at, q):
				to = q
				break
		m.position = to
		m._aside = to - walk.at
		m.look(walk.facing)
		m.cur = base
		m._copying = false
		m._path = []
		m._off = Vector3.ZERO


func near(far: float) -> Array:
	return mates.filter(func(m: D22Mate) -> bool: return m.follows and not m.scripted and m.position.distance_to(walk.at) < far)


func at_tower() -> bool:
	return mates.size() >= 2


func _physics_process(delta: float) -> void:
	if watch == null or walk.ui == null:
		return
	clock += delta
	var away := watch.arena != null
	for m in mates:
		m.visible = not away
	if away:
		_paused = true
		return
	if _paused:
		_paused = false
		place_mates()
	var p := walk.at
	if not walk.busy and not walk.flying and p.distance_to(_was) > 2.5:
		place_mates()
	_was = p
	var clip := String(walk.rig.anim.assigned_animation)
	var alone := solo or watch.take.at_it and (clip.begins_with("hg/") or clip.begins_with("rush/") or clip.begins_with("pal/")) or watch.sniper and watch.sniper._down or _he_kills()
	if walk.flying:  # the jump, the parachute, the dive: always for all three
		alone = false
		if _jump < 0:
			_jump = base + frames.size()
			_jump_t = clock
	else:
		_jump = -1
	if not alone:
		if walk.busy or frames.is_empty() or frames[-1]["busy"] or p.distance_to(frames[-1]["p"]) > 0.03:   # (he stands still after a move: the move is over for them too)
			_note(walk.busy)
	for m in mates:
		if _jump >= base and _jump < base + frames.size() and m.follows and clock - _jump_t > late(m.number) + 0.5 and (m.scripted or m.cur < _jump or not m._path.is_empty()):
			m.jump_after(_jump)
		m.step(delta)
		if D36Steps.on() and m.follows and not m._copying and not walk.flying:
			if m.steps == null:
				m.steps = D36Steps.new(str(m.name))
			m.steps.hear(m.rig, m.position, p, delta)
	_with_the_gun(delta)


func _process(_delta: float) -> void:
	if watch == null or walk.ui == null:
		return
	var cam := get_viewport().get_camera_3d()
	for m in mates:
		m.rig.visible = cam == null or cam.global_position.distance_to(m.position + Vector3.UP * 1.3) > 0.6 or talking
	_mind_the_sniper()
	var fort := watch.palace.fort
	if not ended and fort and fort.open_ and D22Fort.inside(walk.at):
		_end()


# --- two at once -------------------------------------------------------------------------------------------------------------------------

func _gunman() -> D22Mate:
	for m in mates:
		if m.gun and not m.scripted and not m._copying and m.position.distance_to(walk.at) < _f("chain_far"):
			return m
	return null


## Who takes `g`: a friend who can run straight to him, else Arjun, who has a gun.
func _helper(g: D22Sentry) -> D22Mate:
	for m in mates:
		if m.follows and not m.scripted and not m._copying and m.position.distance_to(walk.at) < _f("chain_far") and not _run_to(m, g).is_empty():
			return m
	return _gunman()


## His way to him: straight, or not far round through a door. [] = none.
func _run_to(m: D22Mate, g: D22Sentry) -> Array:
	if absf(m.position.y - g.position.y) > 0.8:
		return []
	if watch.ray(m.position + Vector3.UP, g.position + Vector3.UP).is_empty():
		return [[g.level, g.position]]
	var w := watch.way(D22Routes.level_of(m.position.y), m.position, g.level, g.position)
	return w if not w.is_empty() and D22Routes.length(w) < _f("chain_far") else []


## The guard who stands beside `g`, when a friend can take him.
func partner(g: D22Sentry) -> D22Sentry:
	if mates.is_empty():
		return null
	var best: D22Sentry = null
	var least := _f("chain_reach")
	for o in watch.guards:
		if o == g or not o.alive() or o.held or o is D22SniperMan or absf(o.position.y - g.position.y) > 0.8:
			continue
		var d := o.position.distance_to(g.position)
		if d < least and watch.ray(g.position + Vector3.UP * 1.5, o.position + Vector3.UP * 1.5).is_empty():
			least = d
			best = o
	return best if best and _helper(best) else null


## While Player 1 takes one by hand: a friend does the same; Arjun shoots from above, or when he cannot get there.
func chain(g: D22Sentry, from_above: bool) -> void:
	var m := _gunman() if from_above else _helper(g)
	if m == null:
		return
	watch.sniper.say(_s("chain_said"))
	_hold(g)
	var way := _run_to(m, g)
	if m.gun and (from_above or way.is_empty()):
		await get_tree().create_timer(0.35, false).timeout
		await _shoot(m, g)
		return
	await choke(m, g, way)


func _hold(g: D22Sentry) -> void:
	g.held = true
	if g.rig == null:
		g.make()
	g.show_him(true)
	g.rig.anim.speed_scale = 1.0
	D22Doings.hold(g.rig, "")
	g.rig.play("hg/alert")


## `m` runs in behind him, an arm round his neck (as D22Take._choke).
func choke(m: D22Mate, g: D22Sentry, round_ := []) -> void:
	var was := m.scripted
	m.begin_script()
	_hold(g)
	var way := g.ahead()
	var spot := g.position - way * 0.4
	if not free_from(g.position, spot - way * 0.1):  # (a wall behind him: from the other side)
		way = -way
		spot = g.position - way * 0.4
	for e: Array in round_.slice(0, -1):  # through a door first
		var leg: Vector3 = e[1] - m.position
		if leg.length() > 0.2 and Vector2(leg.x, leg.z).length() > 0.05:
			m.look((leg * Vector3(1, 0, 1)).normalized())
			m.rig.play("pk/sprint", 1.4)
			var walk_ := m.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			walk_.tween_property(m, "position", e[1], leg.length() / 8.5)
			await walk_.finished
	var from := m.position
	var d := (spot - from) * Vector3(1, 0, 1)
	var secs := clampf(d.length() / 8.5, 0.1, 0.8)
	if d.length() > 0.3:
		m.look(d.normalized())
		m.rig.play("pk/sprint", 1.4)
		AudioCues.play("dash_whoosh", 1.1)
	var tw := m.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(m, "position", spot, secs)
	await tw.finished
	m.look(way)
	if not go_now:  # he waits for Player 1: both at the same moment
		m.rig.play("pal/tall")
		var until := clock + 3.0
		while not go_now and clock < until:
			await get_tree().physics_frame
	g.rotation.y = atan2(-way.x, -way.z)
	g.position = spot + way * 0.4
	var fast := D22Walk._p("takedown_speed")
	m.rig.play("hg/choke", fast, 0.0)
	g.rig.play("hg/choked", fast, 0.0)
	AudioCues.play("fin_grab", 0.95)
	await get_tree().create_timer(0.6 / fast, false).timeout
	AudioCues.play("grab_grunt", 0.7)
	await get_tree().create_timer(1.3 / fast, false).timeout
	AudioCues.play("knockdown", 0.6)
	await get_tree().create_timer(0.45 / fast, false).timeout
	g.put_down()
	g.rig.play("hg/asleep")
	if watch.pistol:
		watch.pistol.leave_ammo(g)
	if not was:
		m.end_script()
	print("[D22Story] %s took %s down (d22_story.gd choke; [d22_story] chain_reach)" % [m.name, g.name])


## Player 1 has shot one: Arjun shoots the other.
func he_shot(g: D22Sentry) -> void:
	var o := partner(g)
	var m := _gunman()
	if o == null or m == null or watch.pistol == null:
		return
	o.stun = 0.6  # (he looks at the one who falls)
	watch.sniper.say(_s("chain_said"))
	await get_tree().create_timer(_f("chain_shot"), false).timeout
	if is_instance_valid(o) and o.alive() and not o.held:
		await _shoot(m, o)


func _shoot(m: D22Mate, g: D22Sentry) -> void:
	var was := m.scripted
	m.begin_script()
	var chest := g.position + Vector3.UP * 1.3
	if not watch.ray(m.position + Vector3.UP * 1.45, chest).is_empty():  # one step to where Player 1 sees him from
		for q: float in [0.7, -0.7, 0.0]:
			var p := walk.at + walk.facing.cross(Vector3.UP) * q
			if watch.ray(p + Vector3.UP * 1.45, chest).is_empty() and (q == 0.0 or free_from(walk.at, p)):
				m.position = p
				break
	var d := ((chest - m.position) * Vector3(1, 0, 1)).normalized()
	m.look(d)
	m.rig.play(D22Moves.aim_clip(atan2(chest.y - m.position.y - 1.4, chest.distance_to(m.position))), 1.0, 0.0)
	await get_tree().create_timer(0.12, false).timeout
	if g.rig == null:
		g.make()
	AudioCues.play("sc_blowoff_1", 2.2)
	watch.pistol.trace(m.muzzle(), chest, Color(1.0, 0.85, 0.5, 0.35), 0.35)
	watch.pistol._blood(chest)
	D22Wounds.hit(g.rig, "chest", watch.to_global(chest), d)
	if g.alive():
		watch.pistol.kill(g, false)
	print("[D22Story] %s shot %s (d22_story.gd _shoot)" % [m.name, g.name])
	await get_tree().create_timer(0.4, false).timeout
	m.shot()
	if not was:
		m.end_script()


## With Arjun beside him a fight is a shoot-out: he has a gun, and he uses it.
func shoots_with_us(g: D22Sentry) -> bool:
	return _gunman() != null and not g is D22SniperMan and D22Shootout.allowed() and watch.pistol and watch.pistol.has and watch.pistol.loaded + watch.pistol.spare > 0 and watch.sniper and not watch.sniper.carrying and walk.at.y < 12.0


func _with_the_gun(delta: float) -> void:
	if roofs:
		roofs.shoot(delta)
		return
	if watch.shootout == null:
		_shot_wait = _f("first_shot")
		return
	_shot_wait -= delta
	var m := _gunman()
	if m == null or _shot_wait > 0.0:
		return
	_shot_wait = _f("shot_every") * randf_range(0.8, 1.3)
	for e: D22Shootout.Man in watch.shootout.men:
		if is_instance_valid(e.g) and e.g.alive() and not e.g.held and watch.ray(m.position + Vector3.UP * 1.45, e.g.position + Vector3.UP * 1.3).is_empty():
			if randf() < _f("shot_hits"):
				_shoot(m, e.g)
			else:
				_miss(m, e.g)
			return


func _miss(m: D22Mate, g: D22Sentry) -> void:
	m.begin_script()
	var to := g.position + Vector3(randf_range(-0.8, 0.8), randf_range(1.2, 2.1), randf_range(-0.8, 0.8))
	m.look(((to - m.position) * Vector3(1, 0, 1)).normalized())
	m.rig.play("pal/aim2", 1.0, 0.0)
	await get_tree().create_timer(0.12, false).timeout
	AudioCues.play("sc_blowoff_1", 2.2)
	var a := m.muzzle()
	var b := a + (to - a).normalized() * 30.0
	var h := watch.ray(a, b)
	watch.pistol.trace(a, h.get("position", b), Color(1.0, 0.85, 0.5, 0.35), 0.35)
	if h.has("position"):
		watch.pistol.at_wall(h["position"], h["normal"])
	await get_tree().create_timer(0.4, false).timeout
	m.shot()
	m.end_script()


# --- the sniper is dead --------------------------------------------------------------------------------------------------------------------

func _mind_the_sniper() -> void:
	var s := watch.sniper
	if s == null or s.man == null or s.man.alive() or s.man.held:
		return
	var i := _goal("sniper")
	if not guide.done.has(i):
		for k in i:
			if D22Plan.GOALS[k][3] == "tower":
				guide.done[k] = true
		guide.reach(i)
		if watch.palace.fort:
			watch.palace.fort.open()
		if mates.size() > 0:
			chat("lines_roof")
	if s.chute == null:
		return
	if s.chute.pack and s.chute.pack.visible and _packs.is_empty() and mates.size() > 0 and not _dressed:
		_lay_packs(s)
	if s.chute.worn and not _dressed and mates.size() > 0:
		_dressed = true
		_dress()
	if _dressed and landed() and not s.chute.worn:
		_dressed = false
		if walk.at.y < D22Lake.TOP + 3.0 and D22Plan.rect(D22Fort.HOUSE).has_point(Vector2(walk.at.x, walk.at.z)) and walk.at.y > D22Lake.TOP - 1.0 and not _door_said:
			_door_said = true
			chat("lines_door")


static func _goal(kind: String) -> int:
	for i in D22Plan.GOALS.size():
		if D22Plan.GOALS[i][3] == kind:
			return i
	return -1


## Nobody is in the air (nor in the water) any more.
func landed() -> bool:
	return not walk.flying


## The first one lies somewhere else now: theirs too (_mind_the_sniper).
func lay_again() -> void:
	for n in _packs:
		n.queue_free()
	_packs.clear()


## One for each friend, beside the first.
func _lay_packs(s: D22Sniper) -> void:
	var c := (D22Tower.AT - s.chute.pack.position) * Vector3(1, 0, 1)
	c = c.normalized() if c.length() > 0.3 else Vector3.RIGHT
	for m in mates:
		var n := MeshInstance3D.new()
		n.mesh = D22Chute._pack()
		add_child(n)
		var p := s.chute.pack.position - Vector3.UP * 0.08 + c.rotated(Vector3.UP, [0.9, -0.5, 2.1, -1.7][m.number % 4]) * (1.25 + 0.2 * m.number)
		n.position = (p if s.chute.is_low() else s.on_roof(p)) + Vector3.UP * 0.08
		n.basis = Basis(Vector3.UP, 0.5 + m.number) * Basis(Vector3.RIGHT, -PI / 2)
		_packs.append(n)


## Each to his own, and on with it.
func _dress() -> void:
	for i in mates.size():
		_put_on(mates[i], _packs[i] if i < _packs.size() else null)
	_packs.clear()


func _put_on(m: D22Mate, n: Node3D) -> void:
	if n and not walk.flying and m.position.distance_to(n.position) < 14.0:
		m.begin_script()
		var mine := m._script
		var to := n.position - Vector3.UP * 0.08
		var d := (to - m.position) * Vector3(1, 0, 1)
		if d.length() > 0.2:
			m.look(d.normalized())
			m.rig.play("hg/run")
			var tw := m.create_tween()
			tw.tween_property(m, "position", to, clampf(d.length() / 5.0, 0.1, 1.6))
			while tw.is_running() and m._script == mine:
				await get_tree().process_frame
			tw.kill()
		if m._script == mine:
			m.rig.play("pk/pickup")
			await get_tree().create_timer(0.45, false).timeout
			AudioCues.play("cloth_change", 1.2)
		if m._script == mine:
			m.end_script()
	if n:
		n.queue_free()
	if m.pack == null:
		m._wear()


## Does he want to the pool on the roof? (D22Chute flies there by itself in the end.)
func to_pool() -> bool:
	if roofs:  # (this time out of the palace: D23Roofs)
		return true
	return (not guide.done.has(_goal("door")) or watch.sniper.chute.from_lift) and mates.size() > 0 and not watch.sniper.man.alive()


static func _black(on: Node) -> ColorRect:
	var c := ColorRect.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.color = Color.BLACK
	c.modulate.a = 0.0
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(c)
	return c


# --- the door on the roof: as far as it goes now -------------------------------------------------------------------------------------------------

func _end() -> void:
	ended = true
	guide.reach(_goal("door"))
	print("[D22Story] through the roof door: the next part begins here (d22_story.gd _end)")
	if D23Jailer.allowed() or D23Escape.allowed():  # Draft 23
		var dark_ := D22Story._black(walk.ui)
		await create_tween().tween_property(dark_, "modulate:a", 1.0, 0.5).finished
		if D23Jailer.allowed() and first_film < 1:  # event 1
			await D23Jailer.in_palace(self)
		if D23Escape.allowed() and first_film < 2:  # event 2 goes straight on from it
			await D23Jailer.in_palace(self, D23Escape.new())
		if D23Escape.allowed() and D23Roofs.allowed():  # and on over the roofs, with full control
			roofs = D23Roofs.new()
			add_child(roofs)
			await roofs.begin(self, dark_)
			dark_.queue_free()
			return
		dark_.queue_free()
	var dark := ColorRect.new()
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.color = Color(0, 0, 0, 0)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	walk.ui.add_child(dark)
	var l := Label.new()
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.text = _s("end_title")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 72)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.add_child(l)
	dark.modulate.a = 0.0
	dark.color.a = 0.85
	AudioCues.play("counter_success", 0.6)
	var tw := create_tween()
	tw.tween_property(dark, "modulate:a", 1.0, 0.8)
	tw.tween_interval(_f("end_seconds"))
	tw.tween_property(dark, "modulate:a", 0.0, 0.8)
	tw.tween_callback(dark.queue_free)
	finished.emit()
