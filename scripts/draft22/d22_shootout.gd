class_name D22Shootout
extends Node3D
## Draft 22, step 5: seen, and cover is near: sometimes ([d22_shootout] chance) the 3 to 5 nearest guards do
## not come with their fists but take cover and shoot; always while he holds a guard before him. Nobody
## else hears of it. A guard hides, comes out, aims, shoots a few times, hides again, and now and then runs
## to other cover. Player 1: cover, AIM comes out, SHOOT without AIM is blind; one head or two body shots.
## All down = over; lost from sight long enough = they hunt for him. Shot down = the last quiet place.
## Open combat ([d22_shootout] open): seen with a gun it is always this. Guards with a gun take cover and shoot,
## guards without one ([d22_melee]) run up and strike (_charge, _strike); whoever sees the fight joins (_join).
## Has he no gun it is the same: they shoot, and he gets to one of them and takes his (D22Disarm). Only when he has
## none and none of them has one either it goes on with the fists (_mind_fists: D22Arena).

signal finished(won: bool)

const PRONE_HEAD := 0.72       # from his middle to his head when he lies

static var more := {}          # numbers of its own for a big fight (D23Roofs: [d23_roofs] fight); {} = [d22_shootout]
static var always := false     # the test scene's button: every time (if there is cover)

var watch: D22Watch
var walk: D22Walk
var pistol: D22Pistol
var men: Array[Man] = []

var _over := false
var _unseen := 0.0
var _left: Label
var _budget := 0
var _joins := 1.5
var _bare := 0.0          # seconds without a gun


class Man:
	var g: D22Sentry
	var state := "shock"   # shock, run, hide, peek, out, shoot, open; down: knocked over (D22Pistol._knock); fetch: to his gun on the floor
	var t := 0.0
	var way: Array = []
	var spot := {}         # {at, out (where he shoots from)}; real cover: {.., normal, tall, high, side (1 = the edge is on his right)}
	var gun := {}          # the entry of D22Pistol.lying: his own one
	var shots := 0
	var turns := 0
	var used := 0          # shots since he has reloaded
	var lost := 0          # times he came out and saw nothing
	var lean := 0.0
	var bad := 0.0         # seconds his cover has not covered him
	var plan := 0.0        # (without a gun) seconds until he looks for the way again
	var stuck := 0.0       # (without a gun) seconds there has been none
	var cuts := 0


## He is behind something and stays in that pose when a bullet hits him.
static func covered(g: D22Sentry) -> bool:
	var c := g.rig.current()
	return c == "pal/duck" or c == "pal/wall" or c.begins_with("pal/crouch") or c.begins_with("pal/prone")


static func _f(key: String) -> float:
	return float(more[key]) if more.has(key) else float(Config.value("d22_shootout", key))


static func _m(key: String) -> float:
	return float(Config.value("d22_melee", key))


static func open() -> bool:
	return Config.has_value("d22_shootout", "open") and bool(Config.value("d22_shootout", "open"))


static func allowed() -> bool:
	return Config.has_value("d22_shootout", "enabled") and bool(Config.value("d22_shootout", "enabled"))


## Player 1 needs bullets, and cover within a few steps.
static func wants(w: D22Watch, seen_by: D22Sentry = null) -> bool:
	if not allowed() or w.pistol == null or w.sniper == null or w.sniper.carrying:
		return false
	if open():
		return not w.pistol.bare() or w.pistol.disarm != null and (seen_by == null or seen_by.armed or w.nearest(w.walk.at, _f("join")).any(func(g: D22Sentry) -> bool: return g.armed))
	if w.pistol.bare():
		return false
	if w.sniper.on_top(w.walk.at):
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


## After a hint that went wrong (D22First): the same men where they stood. `list`: {g, spot}.
func resume(w: D22Watch, list: Array) -> void:
	_start(w)
	for e: Dictionary in list:
		var m := _add(e["g"])
		m.spot = e["spot"]
		if not m.spot.is_empty() and (e["g"] as D22Sentry).armed:
			m.state = "hide"
			m.t = randf_range(1.2, 2.2)
	print("[D22Shootout] goes on against %d (d22_shootout.gd resume)" % men.size())


## It stops without a winner (D22First).
func drop() -> void:
	_over = true
	watch.shootout = null
	walk.fighting = false
	_left.queue_free()
	queue_free()


func begin(w: D22Watch, seen_by: D22Sentry) -> void:
	_start(w)
	var most := randi_range(int(_f("men_min")), int(_f("men_max")))
	var list: Array[D22Sentry] = [seen_by]
	for far: float in [_f("radius"), _f("radius") * 2.0] if not watch.sniper.on_top(walk.at) else []:
		for g in watch.nearest(walk.at, far):
			if g not in list and list.size() < (most if far == _f("radius") else int(_f("men_min"))) and not watch.way(g.level, g.position, walk.level(), walk.at).is_empty():
				list.append(g)
	for g in list:
		_add(g)
	AudioCues.play("fight_start")
	if not more.has("silent"):      # (Draft 36: 100 men, one fight after the other: D36Hundred says it once)
		watch.sniper.say(str(Config.value("d22_shootout", "hint_bare" if open() and pistol.bare() else "hint_open" if open() else "hint")))
	print("[D22Shootout] at %s against %d: %s (d22_shootout.gd begin; [d22_shootout] open, men_min, men_max, radius)" % [walk.at.snapped(Vector3.ONE * 0.1), men.size(), ", ".join(men.map(func(m: Man) -> String: return "%s %s" % [m.g.name, m.g.weapon]))])


func _add(g: D22Sentry) -> Man:
	g._rouse()
	g.mode = D22Sentry.Mode.SHOOT
	g._way.clear()
	g.notice = 0.0
	g.stun = 0.0
	if g.rig == null:
		g.make()
	D22Doings.hold(g.rig, "")
	g.arm(true)
	var m := Man.new()
	m.g = g
	m.t = _f("shock") * randf_range(0.6, 1.5) + g.position.distance_to(walk.at) * 0.02
	men.append(m)
	g._show("!", Color(1.0, 0.12, 0.08), 1.3)
	return m


func _start(w: D22Watch) -> void:
	watch = w
	walk = w.walk
	pistol = w.pistol
	watch.blind = true
	walk.fighting = true
	if watch.instinct:
		watch.instinct.off()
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


## Whoever sees the fight does not stand about: he comes in too, while there are not too many.
func _join(delta: float) -> void:
	_joins -= delta
	if _joins > 0.0:
		return
	_joins = 0.5
	for g in watch.nearest(walk.at, _f("join")):
		if men.size() >= int(_f("join_most")):
			return
		if g.held or g.mode == D22Sentry.Mode.SHOOT or g.doing() == "doze" or absf(g.position.y - walk.at.y) > 1.5 or g is D22SniperMan:
			continue
		if watch.ray(g.eye(), walk.at + Vector3.UP * 1.2).is_empty() and not watch.way(g.level, g.position, walk.level(), walk.at).is_empty():
			_add(g)
			print("[D22Shootout] %s (%s) joins (d22_shootout.gd _join; [d22_shootout] join, join_most)" % [g.name, g.weapon])


## The empty gun is thrown, his hand is empty: some seconds to get another one, less when somebody is at him,
## then it goes on with the fists. true = this is over.
func _mind_fists(delta: float) -> bool:
	if watch.palace.town:  # (D24: the fight with the fists needs the palace; here he takes a gun: D22Disarm)
		return false
	if not pistol.bare() or men.any(func(m: Man) -> bool: return m.g.armed or m.state in ["down", "fetch"]) or pistol.lying.any(func(e: Dictionary) -> bool: return e.has("gun") and e["n"] > 0 and (e["at"] as Vector3).distance_to(walk.at) < 6.0) and _bare < _f("fists_after"):
		_bare = _bare + delta if pistol.bare() and not men.any(func(m: Man) -> bool: return m.g.armed) else 0.0
		return false
	if walk.busy or not D22Arena.on():
		return false
	_bare += delta
	var near: D22Sentry = null
	for m in men:
		if near == null or m.g.position.distance_to(walk.at) < near.position.distance_to(walk.at):
			near = m.g
	if near == null or not (_bare > _f("fists_after") or _bare > _f("fists_soon") and near.stun <= 0.0 and near.position.distance_to(walk.at) < 2.2):
		return false
	var list: Array[D22Sentry] = []
	for m in men:
		m.g.stun = 0.0
		m.g.rig.anim.speed_scale = 1.0
		m.g._icon.visible = false
		list.append(m.g)
	print("[D22Shootout] no gun any more: fists against %d (d22_shootout.gd _mind_fists; [d22_shootout] fists_after, fists_soon)" % list.size())
	drop()
	pistol.drop_all()
	pistol._free_mouse()
	watch.arena = D22Arena.new()
	watch.arena.fight_here(watch, near, list)
	return true


func _process(delta: float) -> void:
	if _over or watch == null:
		return
	_budget = 14
	if watch.sniper._down:
		_end(false)
		return
	var rush := pistol.rush != null and pistol.rush.on or pistol.env != null and pistol.env.on  # (the gun taunt: it is over when he is behind cover again)
	if rush:
		_unseen = 0.0
	var seen := false
	for i in range(men.size() - 1, -1, -1):
		var m := men[i]
		if not is_instance_valid(m.g) or not m.g.alive():
			men.remove_at(i)
			continue
		if m.g.held:
			continue
		_step(m, delta)
		if m.stuck > _m("give_up"):  # there is no way to him: he looks for him again
			men.remove_at(i)
			m.g.mode = D22Sentry.Mode.ROUND
			m.g.roused = true
			m.g.hunt(walk.at, D22Watch._f("hunt_seconds"))
			continue
		if m.g.position.distance_to(walk.at) < 14.0 or m.state in ["out", "shoot"]:
			seen = true
	_left.text = str(Config.value("d22_shootout", "left")) % men.size() if watch.first == null or watch.first.now == "" else ""   # (a hint stands there)
	if men.is_empty():
		if not rush:
			_end(true)
		return
	if not rush:
		if _mind_fists(delta):
			return
		if open():
			_join(delta)
	if not open() and not rush and men.all(func(m: Man) -> bool: return not m.g.armed and m.g.stun <= 0.0 and m.state not in ["down", "fetch"]):
		_end(true)  # nobody has a gun any more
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
			m.g.arm(true)  # (another one out of his pocket)
			m.g.rig.anim.speed_scale = 1.0
			if won:
				m.g.hunt(walk.at, D22Watch._f("hunt_seconds"))
	_left.queue_free()
	if won and men.is_empty() and not more.has("silent"):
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
		if g.stun <= 0.0 and m.state in ["peek", "out", "shoot", "open"]:
			_hide(m)
		return
	m.t -= delta
	if m.state == "down":  # his gun lies on the floor: he gets it, if it is still there
		m.gun = pistol.gun_of(g)
		m.way = watch.way(g.level, g.position, g.level, m.gun["at"]) if not m.gun.is_empty() else []
		m.state = "fetch"
	match m.state:
		"fetch":
			if not pistol.lying.has(m.gun):
				m.gun = {}
				_go(m)
			elif _run(m, delta):
				pistol.guard_takes(m.gun, g)
				m.gun = {}
				_go(m)
		"shock":
			_turn(g, delta)
			_clip(g, "hg/alert")
			if m.t <= 0.0:
				g._icon.visible = false
				_go(m)
		"charge":
			_charge(m, delta)
		"strike":
			_strike(m)
			_turn(g, delta)
		"run":
			if _run(m, delta):
				_hide(m)
				m.t = randf_range(0.2, 0.8)
		"hide":
			var low := false
			var prone: bool = m.spot.get("prone", false)
			if prone:
				_lie(m, "at", delta)
			else:
				_slide(g, m.spot.get("at", g.position) - _lean(m, delta), delta)
			if prone:
				pass
			elif m.spot.has("normal"):  # his back to it, the gun up; now and then a look to the side
				low = not m.spot["tall"]
				_back_to(m, delta)
				var glance := fmod(m.t, 1.3) > 0.75
				D22Flinch.of(g.rig).look((-m.spot["side"] * 45.0 if m.spot["tall"] else 40.0 * signf(sin(m.t * 2.4))) if glance else 0.0)
			else:
				_turn(g, delta)
				_clip(g, "pal/duck")
			if not m.spot.is_empty() and _sees(g.position + Vector3.UP * (0.25 if prone else 0.55 if low else 0.8), false):
				m.bad += delta
			if m.bad > 0.7 or m.turns >= 2 and randf() < delta * 0.7:
				m.turns = 0
				m.bad = 0.0
				_go(m)
			elif m.t <= 0.0 and g.armed and _may_shoot():
				m.state = "out"
				m.t = _f("aim_seconds") * randf_range(0.85, 1.35)
				if m.spot.has("normal") and not prone:
					m.state = "peek"
					m.t = _f("peek_seconds")
				m.shots = randi_range(int(_f("burst_min")), int(_f("burst_max")))
				m.turns += 1
			elif m.t <= 0.0:
				m.t = 0.3
		"peek":
			if m.spot["tall"]:  # his back still to the wall, to its edge, the head round it
				var n: Vector3 = m.spot["normal"]
				_back_to(m, delta)
				_slide(g, m.spot.get("peek", m.spot["at"]) - _lean(m, delta), delta * 0.4)
				D22Flinch.of(g.rig).look(-m.spot["side"] * 80.0)
			else:  # he turns round to it, still low
				_turn(g, delta)
				_slide(g, m.spot["at"] - _lean(m, delta), delta)
				_clip(g, "pal/duck")
			if m.t <= 0.0:
				m.state = "out"
				m.t = maxf(_f("aim_seconds") * randf_range(0.85, 1.35) - _f("peek_seconds") * 0.5, 0.35)
		"out", "shoot":
			if m.spot.get("prone", false):
				_lie(m, "out", delta)
			else:
				_turn(g, delta)
				_stand_out(m, delta)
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
			m.used += 1
			m.t = _f("between") * randf_range(0.85, 1.2)
			m.state = "shoot"
			_shoot(g)


func _stand_out(m: Man, delta: float) -> void:
	var g := m.g
	_slide(g, m.spot.get("out", g.position) - (_lean(m, delta, false) if m.spot.has("normal") and not m.spot["tall"] else Vector3.ZERO), delta)
	var to := walk.at.y + 1.2 - (g.position.y + 1.4)
	_clip(g, D22Moves.aim_clip(atan2(to, Vector2(walk.at.x - g.position.x, walk.at.z - g.position.z).length())))


## On his belly, the head at spot[where]: "at" = behind the thing, "out" = beside its end, from where he shoots.
func _lie(m: Man, where: String, delta: float) -> void:
	var out: Vector3 = m.spot["out"]
	m.g._face(atan2(-(walk.at.x - out.x), -(walk.at.z - out.z)), delta, 8.0)
	_clip(m.g, "pal/prone" if where == "out" else "pal/prone_low")
	_slide(m.g, (m.spot[where] as Vector3) - m.g.ahead() * PRONE_HEAD, delta * 0.6)


## So many shoot at once at most, so that there is time to come out.
func _may_shoot() -> bool:
	var n := 0
	for m in men:
		if m.state in ["peek", "out", "shoot"]:
			n += 1
	return n < int(_f("at_once"))


## So far to his cover that the shoulders are at it.
func _lean(m: Man, delta: float, arms := true) -> Vector3:
	if not m.spot.has("normal") or m.g.rig == null:
		return Vector3.ZERO
	m.lean = lerpf(m.lean, D22Cover.lean(m.g.rig, m.spot["normal"], _f("back_off"), arms), 1.0 - exp(-14.0 * delta))
	return m.spot["normal"] * m.lean


func _back_to(m: Man, delta: float) -> void:
	var n: Vector3 = m.spot["normal"]
	m.g._face(atan2(-n.x, -n.z), delta, 11.0)
	_clip(m.g, "pal/wall" if m.spot["tall"] else D22Moves.crouch_clip(m.spot["high"]))


## Real cover next to `p` against Player 1: he stands or crouches right at it ({} = none).
func _cover_at(p: Vector3, eye: Vector3) -> Dictionary:
	var way := ((walk.at - p) * Vector3(1, 0, 1)).normalized()
	var h := watch.ray(p + Vector3.UP * 0.7, p + Vector3.UP * 0.7 + way * 1.9)
	if h.is_empty() or absf(h["normal"].y) > 0.3:
		return {}
	var n: Vector3 = (h["normal"] * Vector3(1, 0, 1)).normalized()
	if n.dot(-way) < 0.4:
		return {}
	var base: Vector3 = h["position"] + n * _f("back_off")
	base.y = p.y
	var free := func(a: Vector3, b: Vector3, y: float) -> bool: return watch.ray(a + Vector3.UP * y, b + Vector3.UP * y).is_empty()
	var high := 1.7
	for i in 11:
		var y := 0.6 + i * 0.1
		if free.call(base, base - n * 0.8, y):
			high = y - 0.04
			break
	var r := n.cross(Vector3.UP)  # to his right when his back is to it
	if high < 0.82:
		return {}
	if high < 1.38:  # low: he crouches, and stands up to shoot over it
		if free.call(base + r * 0.24, base + r * 0.24 - n * 0.8, 0.55) or free.call(base - r * 0.24, base - r * 0.24 - n * 0.8, 0.55):
			return {}
		if not watch.ray(base + Vector3.UP * 1.5, eye).is_empty() or watch.ray(base + Vector3.UP * 0.6, eye).is_empty():
			return {}
		base = _clear(base)
		if base == Vector3.INF:
			return {}
		return {"at": base, "out": base, "normal": n, "tall": false, "high": high, "side": 1.0}
	for s: float in ([1.0, -1.0] if randf() < 0.5 else [-1.0, 1.0]):  # tall: round its nearest edge
		for i in 14:
			var d := i * 0.1
			var q := base + r * s * d
			if not free.call(base, q + r * s * 0.15, 0.9):
				break
			if not free.call(q, q - n * 0.8, 1.1):
				continue
			var at := base + r * s * (d - 0.3)
			for o: float in [0.2, 0.35, 0.5, 0.65]:
				var out := q + r * s * o
				if not free.call(q, out + r * s * 0.2, 0.9) or not free.call(q, out + r * s * 0.2, 0.4) or walk._floor(out, 0.4, 0.4) == -INF:
					break
				if watch.ray(out + Vector3.UP * 1.5, eye).is_empty() and not watch.ray(at + Vector3.UP * 1.2, eye).is_empty() and free.call(base, at, 0.9):
					var clear_ := _clear(at)
					if clear_ == Vector3.INF:
						break
					var peek := _clear(clear_ + r * s * 0.14)
					return {"at": clear_, "peek": peek if peek != Vector3.INF else clear_, "out": out, "normal": n, "tall": true, "high": high, "side": s}
			break
	return {}


## The place moved so far that nothing beside it (a pilaster, a door frame) sticks into his shoulder. INF: too narrow.
func _clear(p: Vector3) -> Vector3:
	var up := Vector3.UP * watch.global_position.y
	var push := walk.out_of_walls(p + up, 0.27)
	return p + push if push.length() < 0.4 and walk.out_of_walls(p + push + up, 0.24).length() < 0.03 else Vector3.INF


## A place on the floor behind something low against Player 1: he lies there and shoots past its end ({} = none).
func _prone_at(p: Vector3, eye: Vector3) -> Dictionary:
	var way := ((walk.at - p) * Vector3(1, 0, 1)).normalized()
	var h := watch.ray(p + Vector3.UP * 0.32, p + Vector3.UP * 0.32 + way * 1.9)
	if h.is_empty() or absf(h["normal"].y) > 0.3:
		return {}
	var n: Vector3 = (h["normal"] * Vector3(1, 0, 1)).normalized()
	if n.dot(-way) < 0.5:
		return {}
	var base: Vector3 = h["position"] + n * _f("back_off")
	base.y = p.y
	var free := func(a: Vector3, b: Vector3, y: float) -> bool: return watch.ray(a + Vector3.UP * y, b + Vector3.UP * y).is_empty()
	var high := 1.7
	for i in 13:
		if free.call(base, base - n * 0.8, 0.3 + i * 0.1):
			high = 0.26 + i * 0.1
			break
	if high < 0.34 or high > 1.38:
		return {}
	var r := n.cross(Vector3.UP)
	for s: float in ([1.0, -1.0] if randf() < 0.5 else [-1.0, 1.0]):
		for i in range(1, 19):
			var q := base + r * s * i * 0.1
			if not free.call(base, q + r * s * 0.45, 0.3):
				break
			if not free.call(q, q - n * 0.9, 0.3):
				continue
			var out := q + r * s * 0.3
			var at := q - r * s * 0.4 + n * 0.12
			var back := ((out - walk.at) * Vector3(1, 0, 1)).normalized()
			if watch.ray(out + Vector3.UP * 0.36, eye).is_empty() and not watch.ray(at + Vector3.UP * 0.3, eye).is_empty() and _room_to_lie(out, back) and _room_to_lie(at, back):
				return {"at": at, "out": out, "normal": n, "tall": false, "high": high, "side": s, "prone": true, "base": base}
			break
	return {}


func _room_to_lie(head: Vector3, back: Vector3) -> bool:
	return watch.ray(head + Vector3.UP * 0.25, head + Vector3.UP * 0.25 + back * 1.8).is_empty() and walk._floor(head, 0.2, 0.2) > -INF and walk._floor(head + back * 0.9, 0.2, 0.2) > -INF and walk._floor(head + back * 1.7, 0.2, 0.2) > -INF


func _hide(m: Man) -> void:
	m.state = "hide"
	m.t = randf_range(_f("hide_min"), _f("hide_max"))
	if m.used >= int(D22Reload._f("guard_shots")) and m.g.armed and m.g.rig and D22Reload.allowed():  # behind cover he reloads
		var gun := m.g.rig.find_child("Pistol", true, false) as MeshInstance3D
		if gun:
			m.used = 0
			var kind := D22Reload.gun_kind(gun)
			D22Reload.of(m.g.rig).start(kind, gun, D22Reload._f(kind))
			m.t = maxf(m.t, D22Reload._f(kind) + 0.15)


func hit(g: D22Sentry) -> void:
	for m in men:
		if m.g == g:
			m.shots = 0
			if m.state == "strike":  # (the bullet has stopped his blow)
				m.state = "charge"
				m.t = 0.35


## The empty gun has hit his head: when he is up again he goes for his own.
func knocked(g: D22Sentry) -> void:
	for m in men:
		if m.g == g:
			m.state = "down"
			m.shots = 0


## To the next cover (or, when there is none, to any place from which he sees him).
func _go(m: Man) -> void:
	if not m.g.armed and open():
		m.state = "charge"
		m.t = 0.0
		m.plan = 0.0
		m.way = []
		return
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
	var h := watch.ray(_from(g), aim)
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
	var close: Array = []  # with something right before them: real cover, perhaps
	var real := bool(Config.value("d22_shootout", "back_to"))
	var lies := real and randf() < _f("prone") and not m.g is D22SniperMan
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
		if out != Vector3.INF:
			worth += 7.0 if real else 0.0  # (hidden, but nothing at his back: when there is no real cover)
		if real and (not watch.ray(p + Vector3.UP * 0.7, p + Vector3.UP * 0.7 + way * 1.9).is_empty() or lies and not watch.ray(p + Vector3.UP * 0.32, p + Vector3.UP * 0.32 + way * 1.9).is_empty()):
			close.append([worth - (7.0 if out != Vector3.INF else 0.0), p])
		if out == Vector3.INF:
			if not watch.ray(p + Vector3.UP * 1.5, eye).is_empty():
				continue
			out = p
			worth += 14.0  # in the open: only if there is nothing else
		list.append([worth, p, out])
	close.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in close.slice(0, 9):  # (only the best: each costs some rays)
		var c := _prone_at(e[1], eye) if lies else {}
		if c.is_empty():
			c = _cover_at(e[1], eye)
		if c.is_empty() or men.any(func(o: Man) -> bool: return o != m and o.spot.get("at", o.g.position).distance_to(c["at"]) < 1.3):
			continue
		var w := watch.way(m.g.level, m.g.position, l, e[1])
		if not w.is_empty() and D22Routes.length(w) < 34.0:
			w.append([l, c["at"]])
			c["way"] = w
			return c
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in list.slice(0, 4):
		var w := watch.way(m.g.level, m.g.position, l, e[1])
		if not w.is_empty() and D22Routes.length(w) < 34.0:
			return {"at": e[1], "out": e[2], "way": w}
	return {}


func _run(m: Man, delta: float, pace := 0.0) -> bool:
	var g := m.g
	if pace <= 0.0:
		pace = _f("run")
	var go := pace * delta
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
	_clip(g, "hg/run", pace / float(D21Moves.PACE["run"]))
	g._steps -= pace * delta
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


# --- without a gun ---------------------------------------------------------------------------------------------------------------------

## He runs up to him, wherever he is, and strikes.
func _charge(m: Man, delta: float) -> void:
	var g := m.g
	var to := (walk.at - g.position) * Vector3(1, 0, 1)
	var level_ := absf(walk.at.y - g.position.y) < 1.0
	var straight := level_ and watch.ray(g.position + Vector3.UP * 0.9, walk.at + Vector3.UP * 0.9).is_empty()
	if straight and to.length() < _m("reach"):
		m.stuck = 0.0
		m.way = []
		m.plan = 0.0
		_turn(g, delta)
		if m.t <= 0.0 and not _untouched():
			m.state = "strike"
			m.cuts += 1
			var clip := "driver_punch" if g.weapon not in ["stick", "machete"] else "arm/chop" if m.cuts % 2 else "arm/cut"
			g.rig.play(clip, D4Animations.hit_time(clip) / _m("windup"), 0.08)
			m.t = _m("windup")
			m.shots = 1
			AudioCues.play("dodge_wind", 1.1)
		else:
			_clip(g, "hg/alert")
		return
	m.plan -= delta
	if m.plan <= 0.0 or m.way.is_empty():
		m.plan = 0.35
		var goal := walk.at - to.normalized() * 0.9
		if straight and g.level == walk.level() and watch.clear_line(g.level, g.position, goal):
			m.way = [[g.level, goal]]
		else:
			m.way = watch.way(g.level, g.position, walk.level(), walk.at)
		var side := Vector3.ZERO  # not into one another
		for o in men:
			if o != m and o.state in ["charge", "strike"] and o.g.position.distance_to(g.position) < 0.9:
				side = (g.position - o.g.position) * Vector3(1, 0, 1)
		if side.length() > 0.02 and watch.clear_line(g.level, g.position, g.position + side.normalized() * 0.5):
			m.way.push_front([g.level, g.position + side.normalized() * 0.5])
	if m.way.is_empty():
		m.stuck += delta
		_turn(g, delta)
		_clip(g, "hg/alert")
		return
	m.stuck = 0.0
	_run(m, delta, _m("run"))


func _strike(m: Man) -> void:
	if m.t > 0.0:
		return
	if m.shots > 0:  # now it lands, or not
		m.shots = 0
		m.t = _m("recover")
		var to := (walk.at - m.g.position) * Vector3(1, 0, 1)
		if to.length() < _m("reach") + 0.35 and absf(walk.at.y - m.g.position.y) < 1.0 and not _untouched():
			AudioCues.play({"stick": "stick_hit_heavy", "machete": "blade_hit"}.get(m.g.weapon, "hit_cloth"))
			D22Flinch.of(walk.rig).hit("chest", to.normalized(), _m("shove"))
			watch.sniper.hurt(_m(m.g.weapon if m.g.weapon != "gun" else "fists"), "struck_text")
		return
	m.state = "charge"
	m.t = randf_range(_m("again_min"), _m("again_max"))


## In a move of his own nobody strikes him.
func _untouched() -> bool:
	return walk.busy or pistol.rush != null and pistol.rush.on or pistol.env != null and pistol.env.on or pistol.disarm != null and pistol.disarm.on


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


## Where his eyes are when he shoots.
func _from(g: D22Sentry) -> Vector3:
	return g.position + (g.ahead() * PRONE_HEAD + Vector3.UP * 0.36 if g.lying() else Vector3.UP * 1.43)


## The end of his barrel.
func _muzzle(g: D22Sentry, else_: Vector3) -> Vector3:
	var gun := g.rig.find_child("Pistol", true, false) as MeshInstance3D if g.rig else null
	if gun == null or gun.mesh == null or not gun.is_visible_in_tree():
		return else_
	return watch.to_local(gun.global_transform * Vector3(0, 0.045, gun.mesh.get_aabb().position.z))


func _shoot(g: D22Sentry) -> void:
	var from := _from(g) + g.ahead() * (0.2 if g.lying() else 0.55)
	var aim := walk.at + Vector3.UP * (0.6 if _low() else 1.25)
	var out := _muzzle(g, from)  # (what one sees of the bullet starts at his gun)
	var far := from.distance_to(aim)
	var bang := func() -> void:
		AudioCues.play("pool_boom", randf_range(1.9, 2.1))
		if is_instance_valid(g):
			g._show("!", Color(1.0, 0.12, 0.08), 0.01)
			g._icon.visible = false
	if walk.dodge and not (pistol.shield and pistol.shield.stops(from)):
		var share := _f("hit") * clampf(1.25 - far / 28.0, 0.3, 1.0) * (_f("moving") if walk.running or walk.busy else 1.0)
		if pistol.rush and pistol.rush.on or pistol.env and pistol.env.on or pistol.disarm and pistol.disarm.on:
			share = 0.0
		walk.dodge.shot(g, from, func() -> Vector3: return _muzzle(g, from) if is_instance_valid(g) else from, share, _f("damage"), _low(), bang)
		return
	bang.call()
	var h := watch.ray(from, aim)
	if h.is_empty() or (h["position"] as Vector3).distance_to(aim) < 0.3:
		if pistol.shield and pistol.shield.stops(from) and randf() < 0.75:
			pistol.trace(out, pistol.shield.hit(from), Color(1.0, 0.8, 0.45, 0.8), 1.0)
			return
		var chance := _f("hit") * clampf(1.25 - far / 28.0, 0.3, 1.0)
		if walk.running or walk.busy:
			chance *= _f("moving")
		if randf() < chance and not (pistol.rush and pistol.rush.on) and not (pistol.env and pistol.env.on) and not (pistol.disarm and pistol.disarm.on and randf() < 0.7):
			pistol.trace(out, aim, Color(1.0, 0.8, 0.45, 0.8), 1.0)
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
	pistol.trace(out, end, Color(1.0, 0.8, 0.45, 0.8), 1.0)
	if not e.is_empty():
		pistol.at_wall(end, e["normal"])
	if randf() < 0.5:
		AudioCues.play("dodge_wind", 1.7)
