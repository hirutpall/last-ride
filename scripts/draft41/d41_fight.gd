class_name D41Fight
extends RefCounted
## Draft 41: in a fight a friend does not walk behind Player 1: he looks for a place of his own from where he sees the enemies, wide apart from
## the others, goes on to another one after a while, shoots from there (D23Roofs.shoot) and now and then takes one by hand. When it is
## over he comes back to Player 1. (Rebels do it over the roofs: D36Runner.) D22Mate.step asks `step`; false = as always. [d41_fight].

var me: D22Mate
var story: D22Story
var walk: D22Walk
var active := false
var goal := Vector3.INF
var places := 0               # tests
var hands := 0
var _path: Array = []
var _think := 0.0
var _stay := 0.0
var _rest := 3.0
var _sees := 0.0
var _script := -1


static func on() -> bool:
	return Config.has_value("d41_fight", "enabled") and bool(Config.value("d41_fight", "enabled"))


static func f(key: String) -> float:
	return float(Config.value("d41_fight", key))


func _init(m: D22Mate) -> void:
	me = m
	story = m.story
	walk = m.story.walk
	_think = 0.13 * m.number
	_rest = 2.0 + 1.5 * m.number


func step(delta: float) -> bool:
	var s := story.watch.shootout
	if s == null or walk.flying or walk.filmed or story.solo or story.roofs != null and not story.roofs is D24Crew.Squad:
		if active:
			active = false
			goal = Vector3.INF
			_path = []
			me._cross(story.base + story.frames.size() - 1)      # (together again)
		return false
	if not active:
		if me._copying or story.frames[int(me.cur) - story.base]["busy"]:
			return false
		active = true
		me._path = []
	if me._script != _script:
		_script = me._script
		_path = []
	me.cur = story.base + story.frames.size() - 1
	_think -= delta
	_stay -= delta
	_rest -= delta
	var men := _men(s)
	if men.is_empty():
		_go(delta)
		return true
	if _rest <= 0.0:
		for g in men:
			if D41Hand.flat(g.position, me.position) < f("hand") and absf(g.position.y - me.position.y) < 0.8 and story.free_from(me.position, g.position):
				_rest = f("hand_rest")
				hands += 1
				_strike(g)
				return true
	if _think <= 0.0:
		_think = 0.35
		var sees := men.any(func(g: D22Sentry) -> bool: return _sight(me.position, g))
		_sees = 0.0 if sees else _sees + 0.35
		if goal == Vector3.INF or _path.is_empty() and (_stay <= 0.0 or me.gun and _sees > 1.6):
			_find(men)
	_go(delta)
	return true


func _strike(g: D22Sentry) -> void:
	await story.choke(me, g)


func _men(s: D22Shootout) -> Array[D22Sentry]:
	var out: Array[D22Sentry] = []
	for e in s.men:
		if is_instance_valid(e.g) and e.g.alive() and not e.g.held:
			out.append(e.g)
	return out


func _sight(p: Vector3, g: D22Sentry) -> bool:
	return story.watch.ray(p + Vector3.UP * 1.45, g.position + Vector3.UP * 1.3).is_empty()


func _find(men: Array[D22Sentry]) -> void:
	_stay = f("stay") * randf_range(0.7, 1.3)
	_sees = 0.0
	var r := story.watch.palace.routes
	var l := D22Routes.level_of(me.position.y)
	var mine := r.piece(l, r.cell(l, me.position, 3))
	var best := Vector3.INF
	var least := INF
	var foe := men[me.number % men.size()]
	for k in 18:
		var a := TAU * (k + randf()) / 18.0
		var c := foe.position if k % 3 else walk.at
		var p := c + Vector3(cos(a), 0, sin(a)) * (f("foe") * randf_range(0.7, 1.3) if k % 3 else randf_range(f("near"), f("far") * 0.7))
		var q := r.cell(l, p, 3)
		if q.x == 9999 or r.piece(l, q) != mine:
			continue
		p = r.place(l, q)
		var d := D41Hand.flat(p, walk.at)
		var cost := maxf(f("near") - d, 0.0) * 3.0 + maxf(d - f("far"), 0.0) * 2.0 + D41Hand.flat(p, me.position) * 0.2
		for m in story.mates:
			if m != me:
				var o: Vector3 = m.fight.goal if m.fight and m.fight.goal != Vector3.INF else m.position
				cost += maxf(f("apart") - D41Hand.flat(o, p), 0.0) * 4.0
		var seen := 0
		for g in men.slice(0, 5):
			seen += int(_sight(p, g))
			cost += maxf(5.0 - D41Hand.flat(g.position, p), 0.0) * 3.0
		cost += (8.0 if seen == 0 else 1.5 * (seen - 1)) if me.gun else seen * 6.0
		var h := walk._ray(p + Vector3.UP * 0.6, p + Vector3.UP * 0.6 + (foe.position - p).normalized() * 1.4)      # (something low before him)
		if not h.is_empty():
			cost -= 4.0
		if cost < least:
			least = cost
			best = p
	if best == Vector3.INF:
		return
	var w := story.watch.way(l, me.position, l, best)
	if w.is_empty():
		return
	if w.size() > 1:
		w.pop_front()
	goal = best
	places += 1
	_path = w


func _go(delta: float) -> void:
	var before := me.position
	var want := f("run") if not _path.is_empty() else 0.0
	me._speed = move_toward(me._speed, want, delta * 16.0)
	var go := me._speed * delta
	while go > 0.0 and not _path.is_empty():
		var to: Vector3 = _path[0][1]
		var d := D41Hand.flat(me.position, to)
		me.position = me.position.move_toward(Vector3(to.x, me.position.y, to.z), go)
		if d > maxf(go, 0.12):
			break
		go -= d
		_path.pop_front()
	if want > 0.0:
		me.position += walk.out_of_walls(me.position, 0.2)
		var y := walk._floor(me.position, 0.6, 0.8)
		if y > -INF:
			me.position.y = move_toward(me.position.y, y, delta * 4.0)
	var gone := (me.position - before) * Vector3(1, 0, 1)
	me._still_t = me._still_t + delta if want > 0.0 and gone.length() < 0.2 * delta else 0.0
	if me._still_t > 0.8:      # (something is in the way)
		me._still_t = 0.0
		goal = Vector3.INF
		_path = []
	me._show(gone, delta)
