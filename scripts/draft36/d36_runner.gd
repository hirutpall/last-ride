class_name D36Runner
extends RefCounted
## Draft 36: how a rebel gets about on the island: over the roofs, wide apart from the others and a little away from Player 1, also when
## he walks in the street. He runs straight up walls, leaps over the alleys and roads and jumps down. In a fight one or two at a time come
## down, take somebody out by hand and run up again; from the roofs they shoot (D23Roofs.shoot). Where there is no roof he keeps his
## distance on the ground. D24Rebel.step asks `step`; false = he follows the old way (D22Mate). Numbers: [d36_runners].
##   _find a place, _plan the way there = legs {kind: run, climb, leap, vault; to, ...}, _go does them.

const EVER := 40.0        # so high the rays come down from

var me: D24Rebel
var story: D22Story
var walk: D22Walk
var goal := Vector3.INF
var legs: Array = []
var foe: D22Sentry
var counts := {"climb": 0, "leap": 0, "vault": 0, "dive": 0, "beside": 0, "no way": 0}      # tests

var _t := 0.0             # in this leg
var _from := Vector3.ZERO
var _think := 0.0
var _rest := 0.0          # until he comes down again
var _script := 0
var _stuck := 0.0
var _fails := 0
var _roll := 0.0
var _linger := 10.0        # so long he stays


static func f(key: String) -> float:
	if key in ["dive_every", "at_once"] and D41Fight.on():      # (Draft 41: they attack more)
		return D41Fight.f(key)
	return float(Config.value("d36_runners", key))


static func on() -> bool:
	return Config.has_value("d36_runners", "enabled") and bool(Config.value("d36_runners", "enabled"))


func _init(m: D24Rebel) -> void:
	me = m
	story = m.story
	walk = m.story.walk
	_think = 0.2 + 0.11 * m.number
	_rest = f("first_dive") + 2.0 * m.number


static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func step(delta: float) -> bool:
	if walk.flying:
		_drop_all()
		return false
	me.cur = story.base + maxi(story.frames.size() - 1, 0)
	if me._script != _script:      # (something else had him: from anew)
		_script = me._script
		_drop_all()
	me._path = []
	_think -= delta
	_rest -= delta
	_roll -= delta
	if legs.is_empty() or legs[0]["kind"] == "run":
		_decide()
		if me.scripted:      # (he takes somebody now)
			return true
	_go(delta)
	return true


func _drop_all() -> void:
	legs.clear()
	goal = Vector3.INF
	foe = null
	me._copying = false
	me.rig.in_air = false
	me.rig.anim.speed_scale = 1.0


# --- what he wants --------------------------------------------------------------------------------------------------------------------------------

func _decide() -> void:
	var at := walk.at
	var away := flat(me.position, at)
	if foe:
		if not _good(foe):
			foe = null
			legs.clear()
			goal = Vector3.INF
		elif flat(me.position, foe.position) < 2.6 and absf(me.position.y - foe.position.y) < 0.7:
			_strike()
			return
	if _think > 0.0:
		return
	_think = 0.45 + 0.05 * me.number
	if foe:
		if goal.distance_to(foe.position) > 1.2 or legs.is_empty():
			_set_off(foe.position)
		return
	if _rest <= 0.0:
		foe = _pick()
		if foe:
			counts["dive"] += 1
			_set_off(foe.position)
			if not legs.is_empty():
				return
			foe = null
		_rest = 1.5
	if away > f("lost") and _unseen(me.position):      # (he was much too fast: comes out from behind a house)
		var p := _find(true)
		if p != Vector3.INF:
			me.position = p
			_drop_all()
			goal = p
			counts["beside"] += 1
			return
	var g := goal if goal != Vector3.INF else me.position
	var far := flat(g, at + walk.facing * walk._speed * f("ahead") * 0.7)
	var bad := goal == Vector3.INF or far > f("far") or far < f("near") * 0.6
	if not legs.is_empty() and goal != Vector3.INF:      # (on his way he changes his mind only when it is no good at all)
		bad = far > f("far") * 1.35 and flat(g, at) > f("far")
	if not bad and legs.is_empty():
		for m in story.mates:      # (another one came too close)
			if m != me and m.number < me.number and not m.scripted and flat(m.position, me.position) < f("apart") * 0.5:
				bad = true
	if not bad and legs.is_empty() and story.watch.shootout == null and not walk.busy:      # (he does not stand about for ever, least of all where nobody sees him)
		_linger -= 0.5
		if _linger <= 0.0 or me.number < int(f("in_view")) and _linger < f("linger") * 1.5 - 2.0 and not _in_picture():
			bad = true
	if bad:
		_linger = f("linger") * randf_range(1.0, 1.5)
		var p := _find(false)
		if p != Vector3.INF:
			_set_off(p)


func _good(g: D22Sentry) -> bool:
	return is_instance_valid(g) and g.alive() and not g.held and story.watch.shootout != null and flat(g.position, walk.at) < f("fight_far") + 6.0


## Whom he goes down (or up) for: nobody else's, under the open sky, where one may fight.
func _pick() -> D22Sentry:
	var s := story.watch.shootout
	if s == null:
		return null
	var busy := 0
	var taken := []
	for m in story.mates:
		var r: D36Runner = m.runner if m is D24Rebel else null
		if r and r != self and r.foe:
			busy += 1
			taken.append(r.foe)
	if busy >= int(f("at_once")):
		return null
	var best: D22Sentry = null
	var least := f("fight_far")
	for e: D22Shootout.Man in s.men:
		if not is_instance_valid(e.g) or e.g in taken or not _good(e.g) or e.g is D22SniperMan:
			continue
		var d := flat(e.g.position, me.position)
		if d < least and absf(top(e.g.position) - e.g.position.y) < 0.5:
			least = d
			best = e.g
	return best


## By hand (D22Story.choke), or he comes down on him with both feet.
func _strike() -> void:
	var g := foe
	foe = null
	goal = Vector3.INF
	legs.clear()
	_rest = f("dive_every") * randf_range(0.8, 1.3)
	me._copying = false
	me.rig.in_air = false
	story.choke(me, g)
	_script = me._script


# --- where he stands ------------------------------------------------------------------------------------------------------------------------------

## The highest solid thing there; -INF = nowhere to go (the sea, the temple).
func top(p: Vector3) -> float:
	var isle := story.watch.palace as D24Island
	if isle:
		if isle.holy.has_area() and isle.holy.grow(1.0).has_point(Vector2(p.x, p.z)) or isle.out_there(p.x, p.z) > 0.93:
			return -INF
	return walk._floor(Vector3(p.x, 0, p.z), EVER, 0.5)


func _find(hidden: bool) -> Vector3:
	var best := Vector3.INF
	var least := INF
	var at := walk.at + walk.facing * walk._speed * f("ahead")
	var look := Vector3(-sin(walk.yaw), 0, -cos(walk.yaw))
	var base := TAU * me.number / 4.0 + 0.6
	if me.number < int(f("in_view")):
		base = atan2(look.x, look.z) + (0.45 if me.number % 2 else -0.45)
	var on_ := f("before") if me.number < int(f("in_view")) else 0.0      # (farther ahead: nearer he would be above the picture)
	for k in int(f("tries")):
		var a := base + (randf_range(-0.35, 0.35) if me.number < int(f("in_view")) else randf_range(-0.75, 0.75)) + (0.0 if k < 12 else randf_range(-2.0, 2.0))
		var d := randf_range(f("near") + on_, maxf(f("far") * 0.85, f("near") + on_ + 3.0))
		var p := at + Vector3(sin(a), 0, cos(a)) * d
		var y := top(p)
		if y == -INF or y > f("highest"):
			continue
		p.y = y
		if y > 2.6:
			p = _to_the_edge(p, f("near") + on_)
		if not walk._fits(p) or hidden and not _unseen(p):
			continue
		var score := absf(flat(p, walk.at) - f("best") - on_) * (1.2 if on_ > 0.0 else 0.5) + flat(p, me.position) * 0.22 + absf(y - me.position.y) * 0.25
		if y < 2.6:
			score += f("ground_cost")
		for m in story.mates:
			if m != me:
				var r: D36Runner = m.runner if m is D24Rebel else null
				var q := r.goal if r and r.goal != Vector3.INF else m.position
				score += maxf(f("apart") - flat(p, q), 0.0) * 2.0
		if not walk._ray(walk.at + Vector3.UP * 1.6, p + Vector3.UP * 1.3).is_empty():
			score += f("unseen_cost")
		if me.number < int(f("in_view")):      # (the first ones where the player sees them)
			score += maxf(0.75 - ((p - walk.at) * Vector3(1, 0, 1)).normalized().dot(look), 0.0) * 22.0
		if score < least:
			least = score
			best = p
	return best


## On a roof: to its edge on Player 1's side, where one sees him against the sky.
func _to_the_edge(p: Vector3, near: float) -> Vector3:
	var d := ((walk.at - p) * Vector3(1, 0, 1)).normalized() * 0.8
	for i in 14:
		var q := p + d
		if flat(q, walk.at) < near or absf(top(q) - p.y) > 0.25 or not walk._fits(q):
			break
		p = q
	return p


## Behind the camera, or a house stands between.
func _unseen(p: Vector3) -> bool:
	if _behind_the_camera(p):
		return true
	var eye := walk.get_viewport().get_camera_3d().global_position
	return not walk._ray(eye, p + Vector3.UP * 0.4).is_empty() and not walk._ray(eye, p + Vector3.UP * 1.9).is_empty()


func _in_picture() -> bool:
	var cam := walk.get_viewport().get_camera_3d()
	return cam == null or cam.is_position_in_frustum(me.position + Vector3.UP)


func _behind_the_camera(p: Vector3) -> bool:
	var cam := walk.get_viewport().get_camera_3d()
	return cam == null or cam.is_position_behind(p + Vector3.UP) and cam.is_position_behind(p + Vector3.UP * 3.0)


# --- the way there --------------------------------------------------------------------------------------------------------------------------------

func _set_off(to: Vector3) -> void:
	goal = to
	var way := _plan(me.position, to)
	var straight := flat(me.position, to)
	if way["cost"] > straight * 1.9 + 9.0:      # a detour?
		var side := (to - me.position).cross(Vector3.UP).normalized() * f("detour")
		for q: float in [1.0, -1.0]:
			var via := (me.position + to) / 2.0 + side * q
			var y := top(via)
			if y == -INF:
				continue
			via.y = y
			var one := _plan(me.position, via)
			if one["cost"] < way["cost"]:
				var two := _plan(via, to)
				if one["cost"] + two["cost"] < way["cost"]:
					way = {"cost": one["cost"] + two["cost"], "legs": one["legs"] + two["legs"]}
	if way["cost"] == INF:
		legs.clear()
		_fails += 1
		_think = 0.12
		counts["no way"] += 1
		if _fails > 5 and flat(me.position, walk.at) > f("far") and _behind_the_camera(me.position):
			_fails = 0
			var p := _find(true)
			if p != Vector3.INF:
				me.position = p
				counts["beside"] += 1
		elif foe == null:
			goal = Vector3.INF
		return
	_fails = 0
	legs = way["legs"]
	_begin()


## Straight from `a` to `b` over whatever is there: {cost, legs}.
func _plan(a: Vector3, b: Vector3) -> Dictionary:
	var out: Array = []
	var cost := 0.0
	var p := a
	var none := {"cost": INF, "legs": []}
	for i in 110:
		var left := (b - p) * Vector3(1, 0, 1)
		var far := left.length()
		if far < 0.35:
			if absf(p.y - b.y) > 0.9:
				return none
			return {"cost": cost, "legs": out}
		var d := left / far
		var go := minf(0.7, far)
		var q := p + d * go
		var hit := walk._ray(p + Vector3.UP * 0.6, q + d * 0.35 + Vector3.UP * 0.6)
		if hit.is_empty():
			hit = walk._ray(p + Vector3.UP * 1.5, q + d * 0.35 + Vector3.UP * 1.5)
		if not hit.is_empty():      # --- a wall
			var n: Vector3 = (hit["normal"] as Vector3) * Vector3(1, 0, 1)
			if n.length() < 0.3 or n.normalized().dot(d) > -0.2:      # (almost along it: a little away from it)
				p += (n.normalized() if n.length() > 0.3 else d.cross(Vector3.UP)) * 0.5 + d * 0.1
				cost += 1.5
				continue
			n = n.normalized()
			var on_it: Vector3 = hit["position"] - n * 0.2
			var y := top(on_it)
			if y == -INF or y - p.y > f("highest") or y < p.y - 0.3:
				return none
			var foot: Vector3 = hit["position"] + n * 0.42
			foot.y = p.y
			if y - p.y < 1.45:      # over it, or on to it
				var over := foot - n * 1.5
				var y2 := top(over)
				if y2 == -INF or absf(y2 - y) > 0.3 and absf(y2 - p.y) > 0.8 or not walk._fits(Vector3(over.x, y2, over.z)):
					over = foot - n * 0.75
					y2 = y
				over.y = y2
				out.append({"kind": "run", "to": foot})
				out.append({"kind": "vault", "to": over, "over": y})
				cost += flat(p, over) + 1.0
				p = over
				continue
			if not walk._ray(foot + Vector3.UP * 0.5, Vector3(foot.x, y + 1.2, foot.z)).is_empty():      # (something sticks out above him)
				var aside := Vector3.INF
				for u: float in [0.9, -0.9, 1.6, -1.6, 2.3, -2.3]:      # (up beside it)
					var c := foot + n.cross(Vector3.UP) * u
					if walk._ray(c + Vector3.UP * 0.5, Vector3(c.x, y + 1.2, c.z)).is_empty() and walk._ray(foot + Vector3.UP * 0.6, c + Vector3.UP * 0.6).is_empty() and walk._fits(c + Vector3.UP * 0.05) and absf(top(c - n * 0.62) - y) < 0.1:
						aside = c
						break
				if aside == Vector3.INF:
					return none
				foot = aside
			var up := foot - n * 1.0
			up.y = y
			var y3 := top(up)
			if y3 != -INF and absf(y3 - y) < 1.2:      # (a low wall round the roof)
				up.y = y3
			else:
				up = foot - n * 0.6
				up.y = y
			out.append({"kind": "run", "to": foot})
			out.append({"kind": "climb", "to": up, "out": n, "high": y})
			cost += flat(p, foot) + (y - p.y) * 0.8 + 2.0
			p = up
			continue
		var y := walk._floor(q, 0.65, 0.65)
		if y != -INF:
			q.y = y
			if not out.is_empty() and out[-1]["kind"] == "run" and absf(y - p.y) < 0.03 and out[-1].get("d", Vector3.ZERO).dot(d) > 0.999:
				out[-1]["to"] = q
			else:
				out.append({"kind": "run", "to": q, "d": d})
			cost += go + (4.0 if foe == null and flat(q, walk.at) < 3.5 and absf(q.y - walk.at.y) < 2.0 else 0.0)      # (not right past him)
			p = q
			continue
		# --- an edge: over to the next roof, or down
		var land := Vector3.INF
		var k := 1.2
		while k < f("leap_far") and k < far + 0.3:
			var c := p + d * k
			if top(c) != -INF:
				var y1 := walk._floor(c, 2.6, 3.2)
				if y1 != -INF and walk._fits(Vector3(c.x, y1, c.z)):
					land = Vector3(c.x, y1, c.z)
					break
			k += 0.5
		var cheap := far < k      # (what he wants lies before the next roof)
		if land != Vector3.INF and walk._ray(p + Vector3.UP * 1.5, land + Vector3.UP * 1.5).is_empty() and not (cheap and b.y < p.y - 2.0):
			out.append({"kind": "leap", "to": land})
			cost += k + 1.0
			p = land
			continue
		var down := Vector3.INF
		for e: float in [1.3, 1.9, 2.6]:
			var c := p + d * minf(e, maxf(far, 0.8))
			var y1 := walk._floor(c, 0.3, EVER)
			if y1 != -INF and top(c) != -INF and walk._fits(Vector3(c.x, y1, c.z)):
				down = Vector3(c.x, y1, c.z)
				break
		if down == Vector3.INF:
			return none
		out.append({"kind": "leap", "to": down})
		cost += 2.0 + (p.y - down.y) * 0.4
		p = down
	return none


# --- going ----------------------------------------------------------------------------------------------------------------------------------------

func _begin() -> void:
	_t = 0.0
	_stuck = 0.0
	_from = me.position
	me._copying = not legs.is_empty() and legs[0]["kind"] != "run"
	me.rig.in_air = me._copying
	if not me._copying:
		return
	var leg: Dictionary = legs[0]
	var d: Vector3 = (leg["to"] - _from) * Vector3(1, 0, 1)
	if leg["kind"] == "climb":
		d = -leg["out"]
	if d.length() > 0.05:
		me.look(d.normalized())
	me.rig.anim.speed_scale = 1.0
	counts[leg["kind"]] += 1
	var pace := clampf(flat(me.position, walk.at) / f("best"), 1.0, f("hurry"))      # (he is behind: everything quicker)
	match leg["kind"]:
		"climb":
			me.rig.play("pk/wallrun", pace * f("climb") / 3.8)
			leg["secs"] = maxf(leg["high"] - 1.0 - _from.y, 0.1) / f("climb") / pace
			_sound("dash_whoosh", 1.15)
		"vault":
			me.rig.play("pk/vault", 1.5, 0.1)
			leg["secs"] = 0.42 / pace
		"leap":
			var far := flat(_from, leg["to"])
			var fall: float = _from.y - leg["to"].y
			leg["bow"] = 0.5 + far * 0.13
			leg["secs"] = clampf(maxf(far / f("leap_speed") / pace, 0.42 + sqrt(maxf(fall, 0.0) * 0.16)), 0.45, 1.7)
			var clip := "pk/frontflip" if far > 5.0 and randf() < 0.4 else "pk/leap"
			me.rig.play(clip, me.rig.length_of(clip) / float(leg["secs"]), 0.0)
			_sound("dash_whoosh", 1.0)


## Only what is near enough to be heard.
func _sound(cue: String, pitch: float) -> void:
	if D36Steps.on() or flat(me.position, walk.at) < 14.0:
		D36Steps.cue(cue, pitch, me.position, walk.at)


func _next() -> void:
	legs.pop_front()
	_begin()


func _go(delta: float) -> void:
	if legs.is_empty():
		_stand(delta)
		return
	var leg: Dictionary = legs[0]
	if leg["kind"] == "run":
		_run(leg, delta)
		return
	_t += delta
	var k := clampf(_t / float(leg["secs"]), 0.0, 1.0)
	var to: Vector3 = leg["to"]
	match leg["kind"]:
		"climb":
			var high: float = leg["high"] - 1.0
			if k < 1.0:
				me.position = Vector3(_from.x, lerpf(_from.y, high, k), _from.z)
				return
			if not leg.has("over"):
				leg["over"] = true
				me.rig.play("pk/mantle", 1.4, 0.4)
			var m := clampf((_t - float(leg["secs"])) / (0.46 if flat(me.position, walk.at) < f("far") else 0.3), 0.0, 1.0)
			me.position = Vector3(_from.x, 0, _from.z).lerp(Vector3(to.x, 0, to.z), smoothstep(0.35, 1.0, m)) + Vector3.UP * (lerpf(high, leg["high"] + 0.05, minf(m / 0.6, 1.0)) if m < 0.6 else lerpf(leg["high"] + 0.05, to.y, (m - 0.6) / 0.4))
			if m >= 1.0:
				me.position = to
				_next()
		"vault":
			me.position = _from.lerp(to, k) + Vector3.UP * maxf(float(leg["over"]) + 0.12 - lerpf(_from.y, to.y, k), 0.25) * sin(PI * k)
			if k >= 1.0:
				_next()
		"leap":
			me.position = _from.lerp(to, k)
			var fall: float = _from.y - to.y
			me.position.y = _from.y - fall * (k * k if fall > 1.5 else k) + float(leg["bow"]) * 4.0 * k * (1.0 - k)
			if k >= 1.0:
				_sound("pk_land", 1.0)
				if fall > 2.5:
					_roll = 0.45
					me.rig.play("pk/roll", 1.6, 0.0)
				_next()


func _run(leg: Dictionary, delta: float) -> void:
	var away := flat(me.position, walk.at)
	var want := f("speed") * (f("hurry") if away > f("best") or foe else 1.0) * (1.35 if away > f("far") + 6.0 else 1.0)
	if walk.bent and away < f("far"):
		want = f("quiet_speed")
	for m in story.mates:      # (not one on the other's heels)
		if m != me and m.number < me.number and not m.scripted and m._speed > 1.0 and m.position.distance_to(me.position) < 3.6:
			want *= 0.3
	me._speed = move_toward(me._speed, want, delta * 26.0)
	var before := me.position
	var go := me._speed * delta
	while go > 0.0 and not legs.is_empty() and legs[0]["kind"] == "run":
		var to: Vector3 = legs[0]["to"]
		var d := me.position.distance_to(to)
		me.position = me.position.move_toward(to, go)
		if d > go:
			break
		go -= d
		legs.pop_front()
	var gone := Vector3(me.position.x - before.x, 0, me.position.z - before.z)
	if _roll > 0.0:
		me.rig.anim.speed_scale = 1.0
	else:
		me._show(gone, delta)
	if legs.is_empty() or legs[0]["kind"] != "run":
		_begin()


## At his place: his eyes on Player 1, on one knee when it is quiet; in a fight he aims.
func _stand(delta: float) -> void:
	me._speed = 0.0
	if _roll > 0.0:
		return
	me._show(Vector3.ZERO, delta)
	if story.watch.shootout == null:
		var d := walk.at - me.position
		if me.position.y > 2.6 and me.rig.current() == "idle":
			me.rig.play("pal/low")
		if Vector2(d.x, d.z).length() > 1.0:
			me.rig.rotation.y = lerp_angle(me.rig.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-3.0 * delta))
