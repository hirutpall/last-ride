class_name D22Shootout
extends Node3D
## Draft 22, step 5: seen, and cover is near: sometimes ([d22_shootout] chance) the 3 to 5 nearest guards do
## not come with their fists but take cover and shoot; always while he holds a guard before him. Nobody
## else hears of it. A guard hides, comes out, aims, shoots a few times, hides again, and now and then runs
## to other cover. Player 1: cover, AIM comes out, SHOOT without AIM is blind; one head or two body shots.
## All down = over; lost from sight long enough = they hunt for him. Shot down = the last quiet place.

signal finished(won: bool)

static var always := false     # the test scene's button: every time (if there is cover)

var watch: D22Watch
var walk: D22Walk
var pistol: D22Pistol
var men: Array[Man] = []

var _over := false
var _unseen := 0.0
var _left: Label
var _budget := 0


class Man:
	var g: D22Sentry
	var state := "shock"   # shock, run, hide, out, shoot, open
	var t := 0.0
	var way: Array = []
	var spot := {}         # {at, out (where he shoots from)}
	var shots := 0
	var turns := 0
	var lost := 0          # times he came out and saw nothing
	var bad := 0.0         # seconds his cover has not covered him


static func _f(key: String) -> float:
	return float(Config.value("d22_shootout", key))


static func allowed() -> bool:
	return Config.has_value("d22_shootout", "enabled") and bool(Config.value("d22_shootout", "enabled"))


## Player 1 needs bullets, and cover within a few steps.
static func wants(w: D22Watch) -> bool:
	if not allowed() or w.pistol == null or not w.pistol.has or w.sniper == null or w.sniper.on_top(w.walk.at) or w.sniper.carrying:
		return false
	if w.pistol.shield and w.pistol.shield.guard:
		return true
	if w.pistol.loaded + w.pistol.spare < 2 or not always and randf() >= _f("chance"):
		return false
	return w.walk.cover.on or cover_near(w, _f("cover_steps"))


static func cover_near(w: D22Watch, far: float) -> bool:
	var at := w.walk.at
	var c := Vector2i(floori(at.x / 8.0), floori(at.z / 8.0))
	for x in range(-1, 2):
		for z in range(-1, 2):
			for e: Array in w.palace.covers[w.walk.level()].get(c + Vector2i(x, z), []):
				var r: Rect2 = e[0]
				var p := Vector2(clampf(at.x, r.position.x, r.end.x), clampf(at.z, r.position.y, r.end.y))
				if p.distance_to(Vector2(at.x, at.z)) < far:
					return true
	return false


func begin(w: D22Watch, seen_by: D22Sentry) -> void:
	watch = w
	walk = w.walk
	pistol = w.pistol
	watch.blind = true
	walk.fighting = true
	if watch.instinct:
		watch.instinct.off()
	var most := randi_range(int(_f("men_min")), int(_f("men_max")))
	var list: Array[D22Sentry] = [seen_by]
	for far: float in [_f("radius"), _f("radius") * 2.0]:
		for g in watch.nearest(walk.at, far):
			if g not in list and list.size() < (most if far == _f("radius") else int(_f("men_min"))) and not watch.way(g.level, g.position, walk.level(), walk.at).is_empty():
				list.append(g)
	for g in list:
		g._rouse()
		g.mode = D22Sentry.Mode.SHOOT
		g._way.clear()
		g.notice = 0.0
		g.stun = 0.0
		if g.rig == null:
			g.make()
		D22Doings.hold(g.rig, "")
		var m := Man.new()
		m.g = g
		m.t = _f("shock") * randf_range(0.6, 1.5) + g.position.distance_to(walk.at) * 0.02
		men.append(m)
		g._show("!", Color(1.0, 0.12, 0.08), 1.3)
	_left = Label.new()
	_left.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_left.offset_top = 92
	_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_left.add_theme_font_size_override("font_size", 34)
	_left.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
	_left.add_theme_color_override("font_outline_color", Color.BLACK)
	_left.add_theme_constant_override("outline_size", 10)
	_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	walk.ui.add_child(_left)
	AudioCues.play("fight_start")
	watch.sniper.say(str(Config.value("d22_shootout", "hint")))
	print("[D22Shootout] at %s against %d: %s (d22_shootout.gd begin; [d22_shootout] chance, men_min, men_max, radius)" % [walk.at.snapped(Vector3.ONE * 0.1), men.size(), ", ".join(men.map(func(m: Man) -> String: return str(m.g.name)))])


func _process(delta: float) -> void:
	if _over or watch == null:
		return
	_budget = 14
	if watch.sniper._down:
		_end(false)
		return
	var seen := false
	for i in range(men.size() - 1, -1, -1):
		var m := men[i]
		if not is_instance_valid(m.g) or not m.g.alive():
			men.remove_at(i)
			continue
		if m.g.held:
			continue
		_step(m, delta)
		if m.g.position.distance_to(walk.at) < 14.0 or m.state in ["out", "shoot"]:
			seen = true
	_left.text = str(Config.value("d22_shootout", "left")) % men.size()
	if men.is_empty():
		_end(true)
		return
	_unseen = 0.0 if seen else _unseen + delta
	if _unseen > _f("lose_seconds"):
		print("[D22Shootout] they have lost him")
		_end(true)


func _end(won: bool) -> void:
	_over = true
	watch.blind = false
	watch.shootout = null
	walk.fighting = false
	if not pistol._held_mouse and not pistol.aiming:
		pistol._free_mouse()
	for m in men:
		if is_instance_valid(m.g) and m.g.alive() and not m.g.held:
			m.g.mode = D22Sentry.Mode.ROUND
			m.g.roused = true
			m.g.rig.anim.speed_scale = 1.0
			if won:
				m.g.hunt(walk.at, D22Watch._f("hunt_seconds"))
	_left.queue_free()
	if won and men.is_empty():
		watch.sniper.say(str(Config.value("d22_shootout", "won")))
	print("[D22Shootout] over, won: %s, health %.2f" % [won, walk.health])
	finished.emit(won)
	watch.fight_over.emit(won)
	queue_free()


# --- one guard ------------------------------------------------------------------------------------------------------------------

func _step(m: Man, delta: float) -> void:
	var g := m.g
	if g.stun > 0.0:
		g.stun -= delta
		if g.stun <= 0.0 and m.state in ["out", "shoot", "open"]:
			_hide(m)
		return
	m.t -= delta
	match m.state:
		"shock":
			_turn(g, delta)
			_clip(g, "hg/alert")
			if m.t <= 0.0:
				g._icon.visible = false
				_go(m)
		"run":
			if _run(m, delta):
				_hide(m)
				m.t = randf_range(0.2, 0.8)
		"hide":
			_turn(g, delta)
			_slide(g, m.spot.get("at", g.position), delta)
			_clip(g, "pal/duck")
			if not m.spot.is_empty() and _sees(g.position + Vector3.UP * 0.8, false):
				m.bad += delta
			if m.bad > 0.7 or m.turns >= 2 and randf() < delta * 0.7:
				m.turns = 0
				m.bad = 0.0
				_go(m)
			elif m.t <= 0.0 and _may_shoot():
				m.state = "out"
				m.t = _f("aim_seconds") * randf_range(0.85, 1.35)
				m.shots = randi_range(int(_f("burst_min")), int(_f("burst_max")))
				m.turns += 1
			elif m.t <= 0.0:
				m.t = 0.3
		"out", "shoot":
			_turn(g, delta)
			_slide(g, m.spot.get("out", g.position), delta)
			var to := walk.at.y + 1.2 - (g.position.y + 1.4)
			_clip(g, D22Moves.aim_clip(atan2(to, Vector2(walk.at.x - g.position.x, walk.at.z - g.position.z).length())))
			if m.t > 0.0:
				return
			if m.shots <= 0:
				_hide(m)
				return
			if not _worth_it(g):  # nothing but a wall before him: somewhere else
				m.lost += 1
				if m.lost > 1:
					_closer(m)
				else:
					_go(m)
				return
			m.lost = 0
			m.shots -= 1
			m.t = _f("between") * randf_range(0.85, 1.2)
			m.state = "shoot"
			_shoot(g)


## So many shoot at once at most, so that there is time to come out.
func _may_shoot() -> bool:
	var n := 0
	for m in men:
		if m.state in ["out", "shoot"]:
			n += 1
	return n < int(_f("at_once"))


func _hide(m: Man) -> void:
	m.state = "hide"
	m.t = randf_range(_f("hide_min"), _f("hide_max"))


func hit(g: D22Sentry) -> void:
	for m in men:
		if m.g == g:
			m.shots = 0


## To the next cover (or, when there is none, to any place from which he sees him).
func _go(m: Man) -> void:
	var s := _find(m)
	if s.is_empty():
		_closer(m)
		return
	m.spot = s
	m.way = s["way"]
	m.state = "run"


## He sees him, or what he hides behind.
func _worth_it(g: D22Sentry) -> bool:
	var aim := walk.at + Vector3.UP * (0.6 if _low() else 1.25)
	var h := watch.ray(g.position + Vector3.UP * 1.43, aim)
	return h.is_empty() or (h["position"] as Vector3).distance_to(aim) < 1.6


## On the shortest way towards him until he sees him or is quite near.
func _closer(m: Man) -> void:
	m.lost = 0
	m.spot = {}
	m.way = watch.way(m.g.level, m.g.position, walk.level(), walk.at)
	var short: Array = []
	var last := m.g.position
	for e: Array in m.way:
		var n := maxi(ceili(last.distance_to(e[1])), 1)
		for i in range(1, n + 1):
			var p: Vector3 = last.lerp(e[1], float(i) / n)
			if p.distance_to(walk.at) < 2.5:
				break
			short.append([e[0], p])
			if p.distance_to(m.g.position) > 1.5 and p.distance_to(walk.at) < _f("far") and watch.ray(p + Vector3.UP * 1.43, walk.at + Vector3.UP * 1.25).is_empty():
				m.way = short
				m.state = "run"
				return
		last = e[1]
	m.way = short
	if m.way.is_empty():
		_hide(m)
		m.t = randf_range(0.3, 0.9)
		return
	m.state = "run"


func _find(m: Man) -> Dictionary:
	var r := watch.palace.routes
	var l := walk.level()
	var here := r.cell(l, walk.at, 6)
	if here.x == 9999:
		return {}
	var piece := r.piece(l, here)
	var eye := walk.at + Vector3.UP * 1.2
	var list: Array = []
	for i in 46:
		var a := randf() * TAU
		var p := walk.at + Vector3(cos(a), 0, sin(a)) * randf_range(_f("near"), _f("far"))
		if i % 2 == 0 and m.g.level == l:
			p = m.g.position + Vector3(cos(a), 0, sin(a)) * randf_range(0.5, 7.0)
		var c := Vector2i(roundi(p.x / D22Routes.CELL), roundi(p.z / D22Routes.CELL))
		if not r.grids[l].is_in_boundsv(c) or r.grids[l].is_point_solid(c) or r.piece(l, c) != piece:
			continue
		p = r.place(l, c)
		var far := p.distance_to(walk.at)
		if far < _f("near") or far > _f("far") + 3.0 or men.any(func(o: Man) -> bool: return o != m and o.spot.get("at", o.g.position).distance_to(p) < 1.6):
			continue
		var way := (walk.at - p).normalized()
		var out := Vector3.INF
		if not watch.ray(p + Vector3.UP * 0.75, eye).is_empty():  # hidden when he ducks
			if watch.ray(p + Vector3.UP * 1.5, eye).is_empty():
				out = p
			else:
				for s: float in [0.8, -0.8]:
					var q := p + way.cross(Vector3.UP) * s
					if watch.watch_free(l, q) and watch.ray(q + Vector3.UP * 1.5, eye).is_empty() and watch.clear_line(l, p, q):
						out = q
						break
		var worth := p.distance_to(m.g.position) + absf(far - 9.0) * 0.5 + randf() * 2.0
		if out == Vector3.INF:
			if not watch.ray(p + Vector3.UP * 1.5, eye).is_empty():
				continue
			out = p
			worth += 14.0  # in the open: only if there is nothing else
		list.append([worth, p, out])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in list.slice(0, 4):
		var w := watch.way(m.g.level, m.g.position, l, e[1])
		if not w.is_empty() and D22Routes.length(w) < 34.0:
			return {"at": e[1], "out": e[2], "way": w}
	return {}


func _run(m: Man, delta: float) -> bool:
	var g := m.g
	var go := _f("run") * delta
	while go > 0.0 and not m.way.is_empty():
		var to: Vector3 = m.way[0][1] - g.position
		if to.length() <= go + 0.02:
			go -= to.length()
			g.position = m.way[0][1]
			g.level = m.way[0][0]
			m.way.pop_front()
			continue
		if Vector2(to.x, to.z).length() > 0.01:
			g._face(atan2(-to.x, -to.z), delta, 12.0)
		g.position += to.normalized() * go
		break
	_clip(g, "hg/run", _f("run") / float(D21Moves.PACE["run"]))
	g._steps -= _f("run") * delta
	if g._steps < 0.0:
		g._steps = 1.2
		if g.shown and g.position.distance_to(walk.at) < 14.0:
			AudioCues.play("footstep", D22Walk._w("step_pitch") * randf_range(1.0, 1.15))
	return m.way.is_empty()


func _turn(g: D22Sentry, delta: float) -> void:
	g._face(g._to(walk.at), delta, 10.0)


func _slide(g: D22Sentry, to: Vector3, delta: float) -> void:
	if g.position.distance_to(to) < 1.6:
		g.position = g.position.move_toward(to, delta * 2.8)


func _clip(g: D22Sentry, clip: String, speed := 1.0) -> void:
	if g.rig and g.rig.current() != clip:
		g.rig.play(clip, speed)


# --- their bullets -----------------------------------------------------------------------------------------------------------------------

func _low() -> bool:
	return walk.cover.on and not pistol.aiming


## From there one sees (`body`: hits) Player 1.
func _sees(from: Vector3, body: bool) -> bool:
	for h: float in ([0.55, 0.9] if _low() else [1.3, 0.8]):
		if watch.ray(from, walk.at + Vector3.UP * h).is_empty():
			return true
		if body:
			break
	return false


func _shoot(g: D22Sentry) -> void:
	var from := g.position + Vector3.UP * 1.43 + g.ahead() * 0.55
	var aim := walk.at + Vector3.UP * (0.6 if _low() else 1.25)
	var far := from.distance_to(aim)
	AudioCues.play("pool_boom", randf_range(1.9, 2.1))
	g._show("!", Color(1.0, 0.12, 0.08), 0.01)
	g._icon.visible = false
	var h := watch.ray(from, aim)
	if h.is_empty() or (h["position"] as Vector3).distance_to(aim) < 0.3:
		if pistol.shield and pistol.shield.stops(from) and randf() < 0.75:
			pistol.trace(from, D22Pistol.chest(pistol.shield.guard), Color(1.0, 0.8, 0.45, 0.8), 1.0)
			pistol.shield.hit()
			return
		var chance := _f("hit") * clampf(1.25 - far / 28.0, 0.3, 1.0)
		if walk.running or walk.busy:
			chance *= _f("moving")
		if randf() < chance:
			pistol.trace(from, aim, Color(1.0, 0.8, 0.45, 0.8), 1.0)
			watch.sniper.hurt(_f("damage"), "shot_text")
			return
	# Past him, or into what he is behind.
	var d := (aim - from).normalized()
	if h.is_empty():
		d = d.rotated(Vector3.UP, (0.3 + randf()) * 0.75 / maxf(far, 3.0) * (1.0 if randf() < 0.5 else -1.0)).normalized()
		d.y += randf_range(-0.01, 0.05)
	else:
		d = d.rotated(Vector3.UP, randf_range(-0.012, 0.012))
	var e := watch.ray(from, from + d * 40.0)
	var end: Vector3 = e["position"] if not e.is_empty() else from + d * 40.0
	pistol.trace(from, end, Color(1.0, 0.8, 0.45, 0.8), 1.0)
	if not e.is_empty():
		pistol.at_wall(end, e["normal"])
	if randf() < 0.5:
		AudioCues.play("dodge_wind", 1.7)
