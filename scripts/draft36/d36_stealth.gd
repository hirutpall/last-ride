class_name D36Stealth
extends RefCounted
## Draft 36: how a friend gets about while there are guards near: he does not walk behind Player 1 but looks for a place of his own, wide
## apart from the others, in cover where no guard sees him, and comes after from place to place. Arjun (the main friend) also decides by
## himself: is there a guard whom he can take without anybody noticing (`why_not`), he creeps up behind him and does it.
## D22Mate.step asks `step`; false = he follows the trail as always (also over walls, ladders and roofs). Numbers: [d36_stealth].

var me: D22Mate
var story: D22Story
var walk: D22Walk
var active := false
var goal := Vector3.INF
var normal := Vector3.ZERO      # away from his cover; ZERO = none
var tall := false
var foe: D22Sentry              # Arjun: whom he goes for
var took := 0                   # tests
var why := ""                   # tests: why he left the last one alone

var _path: Array = []
var _was := Vector3.INF
var _script := -1
var _think := 0.0
var _calm := 0.0
var _since := 0.0
var _rest := 3.0
var _watched := 0.0
var _look_at: D22Sentry         # whom Arjun has his eye on


static func f(key: String) -> float:
	return float(Config.value("d36_stealth", key))


static func on() -> bool:
	return Config.has_value("d36_stealth", "enabled") and bool(Config.value("d36_stealth", "enabled"))


static func steady() -> bool:
	return Config.has_value("d36_stealth", "steady") and bool(Config.value("d36_stealth", "steady"))


static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _init(m: D22Mate) -> void:
	me = m
	story = m.story
	walk = m.story.walk
	_think = 0.1 * m.number


func step(delta: float) -> bool:
	if me._script != _script or _was.distance_to(me.position) > 0.6:      # (something else had him, or he was put somewhere)
		_script = me._script
		_drop()
	_was = me.position
	if not _wanted(delta):
		if active:
			active = false
			_drop()
			if not me._copying:
				me._cross(int(me.cur))
		return false
	if not active:
		if me._copying or not me._path.is_empty() or story.frames[int(me.cur) - story.base]["busy"] or story.jump_between(int(me.cur)):      # (first he finishes that)
			return false
		active = true
	if walk.busy:      # (a move of Player 1: he waits where he is, then we shall see)
		_go(delta)
		_was = me.position
		return true
	if absf(walk.at.y - me.position.y) > 1.2 or _way(me.position, walk.at).is_empty() and flat(me.position, walk.at) > 1.5:
		_drop()      # (he climbed away: after him on the trail)
		active = false
		me._cross(int(me.cur))
		return false
	me.cur = story.base + story.frames.size() - 1
	_think -= delta
	_since += delta
	if me.who == 0 and not me is D24Rebel and bool(Config.value("d36_stealth", "arjun")):
		if _arjun(delta):
			_was = me.position
			return true
	if _think <= 0.0:
		_think = 0.3 + 0.03 * me.number
		if _bad():
			_find()
	_go(delta)
	_was = me.position
	return true


func _drop() -> void:
	goal = Vector3.INF
	normal = Vector3.ZERO
	foe = null
	_look_at = null
	_path = []


## Guards about, and nothing that needs them at his side.
func _wanted(delta: float) -> bool:
	var w := story.watch
	if walk.flying or walk.filmed or story.roofs or story.talking or story.solo or w.arena or w.blind and w.shootout == null:
		return false
	_calm -= delta
	var near := f("near")
	for g in w.guards:
		if g.alive() and g.visible and not g.held and absf(g.position.y - walk.at.y) < 3.2 and flat(g.position, walk.at) < near:
			_calm = f("calm")
			break
	return _calm > 0.0 and (active or absf(me.position.y - walk.at.y) < 1.2)


# --- his place ------------------------------------------------------------------------------------------------------------------------------------

func _guards(p: Vector3, far: float) -> Array:
	return story.watch.guards.filter(func(g: D22Sentry) -> bool: return g.alive() and not g.held and absf(g.position.y - p.y) < 3.2 and flat(g.position, p) < far)


## Does he see somebody who is bent low at `p` right now?
static func sees(w: D22Watch, g: D22Sentry, p: Vector3) -> bool:
	var to := (p - g.position) * Vector3(1, 0, 1)
	return to.length() < 1.0 or to.length() < D22Sentry._n("sight") and g.ahead().dot(to.normalized()) > 0.35 and w.ray(g.eye(), p + Vector3.UP * 0.95).is_empty()


func _bad() -> bool:
	if goal == Vector3.INF:
		return true
	var on_way := not _path.is_empty()
	var d := flat(goal, walk.at + walk.facing * walk._speed * 1.2)
	if d > f("far") * (1.2 if on_way else 1.0) or flat(goal, walk.at) < 1.3:
		return true
	if _since < (1.2 if on_way else 2.0):
		return false
	for m in story.mates:
		if m != me and m.number < me.number and flat(_place_of(m), goal) < f("apart") * 0.75:
			return true
	return _guards(goal, 20.0).any(func(g: D22Sentry) -> bool: return sees(story.watch, g, goal))


func _place_of(m: D22Mate) -> Vector3:
	return m.hide.goal if m.hide and m.hide.active and m.hide.goal != Vector3.INF else m.position


## The faces of walls and crates round Player 1 and round himself, and a few open places; the best three are looked at closely.
func _find() -> void:
	var list: Array = []      # [place, normal, tall]
	var ahead := walk.at + walk.facing * walk._speed * 1.2
	for k in 14:
		var a := TAU * (k + randf()) / 14.0
		var d := Vector3(cos(a), 0, sin(a))
		var from := (walk.at if k % 2 else me.position) + Vector3.UP * 0.6
		var h := walk._ray(from, from + d * f("look"))
		if not h.is_empty() and absf(h["normal"].y) < 0.2:
			var c := walk.cover._stand(h["position"], h["normal"])
			if not c.is_empty():
				list.append([c["at"], c["normal"], c["tall"]])
			var n: Vector3 = h["normal"]      # (and a little further along the same wall)
			var on := Vector3.UP.cross(n) * (3.2 if k % 4 < 2 else -3.2)
			var h2 := walk._ray((h["position"] as Vector3) + n * 0.5 + on, (h["position"] as Vector3) - n * 0.3 + on)
			if not h2.is_empty() and walk._ray(h["position"] + n * 0.4, h["position"] + n * 0.4 + on).is_empty():
				c = walk.cover._stand(h2["position"], h2["normal"])
				if not c.is_empty():
					list.append([c["at"], c["normal"], c["tall"]])
		elif h.is_empty() or k % 3 == 0:
			var p := walk.at + d * randf_range(2.5, f("far") * 0.8)
			var y := walk._floor(p, 0.6, 0.6)
			if y > -INF:
				p.y = y
				if walk._fits(p):
					list.append([p, Vector3.ZERO, false])
	if goal != Vector3.INF:      # (where he is already: he leaves it only for something clearly better)
		list.append([goal, normal, tall])
	var danger := _guards(walk.at, f("near"))
	for e: Array in list:
		var p: Vector3 = e[0]
		var d := flat(p, walk.at)
		var cost := absf(flat(p, ahead) - f("best")) * 1.2 + (-3.0 if p == goal else 0.0) + flat(p, me.position) * 0.25 + (8.0 if d < 1.8 else 0.0) + (0.0 if e[1] != Vector3.ZERO else 3.0)
		var before := (p - walk.at).dot(walk.facing)
		if before > 6.0 or before < -3.5:      # (beside him, a little before or behind: where one sees them too)
			cost += 3.0
		for m in story.mates:
			if m != me:
				cost += maxf(f("apart") - flat(_place_of(m), p), 0.0) * 6.0
		var worst := 0.0
		for g: D22Sentry in danger:
			var to := flat(g.position, p)
			if to < 6.0:
				worst = maxf(worst, 10.0)
			if to < 22.0 and story.watch.ray(g.eye(), p + Vector3.UP * 0.95).is_empty():      # (he need only turn round)
				worst = maxf(worst, 14.0 if sees(story.watch, g, p) else 4.0)
		cost += worst
		e.append(cost)
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[3] < b[3])
	for e: Array in list.slice(0, 3):
		if e[0] == goal:
			_since = 0.0
			return
		var w := _way(me.position, e[0])
		if w.is_empty() or D22Routes.length(w) > flat(me.position, e[0]) * 2.0 + 6.0:
			continue
		goal = e[0]
		normal = e[1]
		tall = e[2]
		_path = w
		_since = 0.0
		return


## [[level, place], ...] on the same floor; [] = none.
func _way(a: Vector3, b: Vector3) -> Array:
	var r := story.watch.palace.routes
	var l := D22Routes.level_of(b.y)
	var ca := r.cell(l, a, 3)
	var cb := r.cell(l, b, 3)
	if ca.x == 9999 or cb.x == 9999 or r.piece(l, ca) != r.piece(l, cb):
		return []
	var out := story.watch.way(l, a, l, b)
	if out.size() > 1:      # (the first square may lie behind him, the last one beside the place)
		out.pop_front()
		out.pop_back()
	out.append([l, b])
	return out


func _go(delta: float) -> void:
	var before := me.position
	var want := 0.0
	if not _path.is_empty():
		var left := flat(me.position, walk.at)
		want = f("hurry") if left > f("far") * 1.5 else f("run") if left > f("far") * 0.75 or walk.running else f("creep")
		if foe:
			want = f("run") * 0.8
		else:      # (not on the heels of whoever goes before him)
			var on: Vector3 = (_path[0][1] - me.position) * Vector3(1, 0, 1)
			for p: Vector3 in story.others(me):
				var to := (p - me.position) * Vector3(1, 0, 1)
				if to.length() < f("apart") * 0.8 and to.dot(on) > 0.0:
					want = minf(want, 1.0 if to.length() < f("apart") * 0.5 else 1.8)
	me._speed = move_toward(me._speed, want, delta * 14.0)
	while _path.size() > 1 and _straight(_path[1][1]):      # (not from square to square)
		_path.pop_front()
	var go := me._speed * delta
	while go > 0.0 and not _path.is_empty():
		var to: Vector3 = _path[0][1]
		var d := flat(me.position, to)
		me.position = me.position.move_toward(Vector3(to.x, me.position.y, to.z), go)
		if d > maxf(go, 0.12):
			break
		go -= d
		_path.pop_front()
	if me._speed > 0.5 and not _path.is_empty() and foe == null and flat(me.position, _path[-1][1]) > 1.2:      # (they walk side by side, not in one line)
		for p: Vector3 in [walk.at] + story.mates.filter(func(m: D22Mate) -> bool: return m != me).map(func(m: D22Mate) -> Vector3: return m.position):
			var to := (me.position - p) * Vector3(1, 0, 1)
			var d := to.length()
			if d > 0.05 and d < f("apart") and absf(me.position.y - p.y) < 1.2:
				var push := to / d * (1.0 - d / f("apart")) * 1.6 * delta
				if story.free_from(me.position, me.position + push * 8.0):
					me.position += push
	if me.position != before or _path.size() > 0:
		me.position += walk.out_of_walls(me.position, 0.2)
		var y := walk._floor(me.position, 0.6, 0.8)
		if y > -INF:
			me.position.y = move_toward(me.position.y, y, delta * 4.0)
	var gone := (me.position - before) * Vector3(1, 0, 1)
	me._still_t = me._still_t + delta if want > 0.0 and gone.length() < 0.2 * delta else 0.0
	if me._still_t > 1.0:      # (something is in the way: another place)
		me._still_t = 0.0
		goal = Vector3.INF
		_path = []
	me._show(gone, delta)


func _straight(to: Vector3) -> bool:
	var a := me.position + Vector3.UP * 0.4
	var d := (to - me.position) * Vector3(1, 0, 1)
	if d.length() < 0.05:
		return true
	if d.length() > 5.0:
		return false
	var side := d.normalized().cross(Vector3.UP) * 0.28
	return walk._ray(a + side, a + side + d).is_empty() and walk._ray(a - side, a - side + d).is_empty()


## He is at his place: which clip, and where he looks (D22Mate._show).
func pose(delta: float) -> String:
	if not _path.is_empty():      # (just setting off)
		return "pal/low"
	var d := walk.facing
	var near: D22Sentry = null
	for g: D22Sentry in _guards(me.position, 16.0):
		if near == null or flat(g.position, me.position) < flat(near.position, me.position):
			near = g
	if near:
		d = (near.position - me.position) * Vector3(1, 0, 1)
	if normal != Vector3.ZERO:
		if tall:
			d = normal
		else:      # (along his cover, towards them)
			var side := Vector3.UP.cross(normal)
			d = side if d.dot(side) >= 0.0 else -side
	if d.length() > 0.05:
		me.rig.rotation.y = lerp_angle(me.rig.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-5.0 * delta))
	return "pal/tall" if tall and normal != Vector3.ZERO else "pal/low"


# --- Arjun decides --------------------------------------------------------------------------------------------------------------------------------

func _quiet() -> bool:
	var w := story.watch
	return w.shootout == null and not w.blind and not w.take.at_it and not walk.running and (w.first == null or w.first.now == "")


## true = he is after somebody.
func _arjun(delta: float) -> bool:
	_rest -= delta
	if foe:
		why = why_not(foe) if is_instance_valid(foe) else "gone"
		if why == "" and flat(me.position, foe.position) < 1.7 and foe.ahead().dot(((foe.position - me.position) * Vector3(1, 0, 1)).normalized()) > 0.3 and story.free_from(me.position, foe.position):
			var g := foe
			_drop()
			_rest = f("rest")
			took += 1
			_say("arjun_goes")
			_strike(g)
			return true
		if why != "":      # (it has become too dangerous: back into cover)
			print("[D36Stealth] Arjun leaves %s: %s (d36_stealth.gd why_not)" % [foe.name, why])
			_drop()
			_rest = 2.0
			return false
		_watched -= delta
		if _watched <= 0.0:
			_watched = 0.35
			_path = _way(me.position, _behind(foe))
			if _path.is_empty():
				_drop()
				return false
		goal = _behind(foe)
		normal = Vector3.ZERO
		_go(delta)
		return true
	if _rest > 0.0 or not _quiet() or not _path.is_empty():
		return false
	if _look_at and (not is_instance_valid(_look_at) or why_not(_look_at) != ""):
		_look_at = null
	if _look_at:      # (he watches him for a moment first)
		_watched += delta
		if _watched > f("think"):
			foe = _look_at
			_look_at = null
			_watched = 0.0
			print("[D36Stealth] Arjun goes for %s (d36_stealth.gd _arjun; [d36_stealth] arjun)" % foe.name)
		return false
	if _think > 0.0:
		return false
	var least := INF
	for g: D22Sentry in _guards(me.position, f("arjun_reach")):
		var d := flat(g.position, me.position)
		if d < least and why_not(g) == "":
			least = d
			_look_at = g
			_watched = 0.0
	return false


func _strike(g: D22Sentry) -> void:
	var host := story
	await host.choke(me, g)
	if is_instance_valid(host) and not host.watch.blind:
		_say("arjun_done")


func _say(key: String) -> void:
	var l: Array = Config.value("d36_stealth", key)
	story.watch.sniper.say("%s:  %s" % [l[0], l[1]])


func _behind(g: D22Sentry) -> Vector3:
	return g.position - g.ahead() * 1.0


## "" = he can be taken and nobody will notice; else what speaks against it.
func why_not(g: D22Sentry) -> String:
	var w := story.watch
	if not g.alive() or g.held or g is D22SniperMan or g.lying():
		return "gone"
	if g.mode != D22Sentry.Mode.ROUND or g.notice > 0.05 or g.awake():
		return "on his guard"
	if not _quiet():
		return "not quiet"
	if w.take.victim == g or w.take.second == g:
		return "Player 1 has him"
	if absf(g.position.y - me.position.y) > 0.8 or flat(g.position, me.position) > f("arjun_reach") or flat(g.position, walk.at) > f("arjun_with"):
		return "too far"
	if not story.free_from(g.position, _behind(g)):
		return "a wall behind him"
	if sees(w, g, me.position):
		return "looks at Arjun"
	for o: D22Sentry in w.guards:
		if o == g or not o.alive() or o.held or absf(o.position.y - g.position.y) > 3.2:
			continue
		var d := flat(o.position, g.position)
		if d > 45.0:
			continue
		if d < f("close"):
			return "%s is beside him" % o.name
		if sees(w, o, g.position) or sees(w, o, _behind(g)) or sees(w, o, me.position):
			return "%s would see it" % o.name
		if _comes_by(o, g.position):
			return "%s would find him" % o.name
	return ""


## Does his round bring him to where he sees somebody lie at `p`?
func _comes_by(o: D22Sentry, p: Vector3) -> bool:
	var eye := Vector3.UP * 1.6
	for i in o._round.size():
		var a: Vector3 = o._round[i][0]
		var b: Vector3 = o._round[(i + 1) % o._round.size()][0]
		var n := clampi(int(a.distance_to(b) / 5.0), 1, 8)
		for k in n:
			var q := a.lerp(b, float(k) / n)
			if absf(q.y - p.y) < 1.5 and flat(q, p) < f("found") and story.watch.ray(q + eye, p + Vector3.UP * 0.35).is_empty():
				return true
	return false
