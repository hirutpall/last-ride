class_name D22Watch
extends Node3D
## Draft 22, step 4: all guards of the palace. Makes their rounds (`_plan_rounds`), moves them (near
## ones every frame, far ones now and then), draws only those Player 1 could see, tells them what
## there is to hear, lets them find bodies (`_find_bodies`, then `_hunt`), and starts the fight
## (D22Arena) when one is sure. Numbers: [d22_watch], [d22_guard].

signal caught(guard: D22Sentry)
signal fight_over(won: bool)
signal body_found(body: D22Sentry, by: D22Sentry)

var walk: D22Walk
var palace: D22Palace
var guards: Array[D22Sentry] = []
var blind := false       # tests, and while a fight goes on
var light := 0.0
var take: D22Take
var arena: D22Arena
var instinct: D22Instinct
var sniper: D22Sniper
var calls: D22Calls    # the buttons over two guards and over one who passes a doorway
var pistol: D22Pistol      # step 5; null = switched off
var katana: D28Katana      # Draft 28 (null = none)
var first: D22First        # the hints when a new move is possible for the first time (null = none)
var story: D22Story        # the friends (null = none)
var alarm: D41Alarm        # Draft 41: a guard whose comrade falls beside him (null = off)
var silent: D41Silent      # rebels take whoever comes near
var order: D41Order        # the button over the man he aims at
var shootout: D22Shootout  # while one goes on
var safe := {}           # the last quiet place: {at, yaw}; RETRY brings him back there
var moves_along: Array = []  # what else lies lower with the palace while a fight goes on upstairs
var _made := 0
var _turn := 0
var _look_turn := 0
var _noise := 0.0
var _tidy := 1.0
var _bodies := 0.0
var _safe_wait := 0.0
var _fall := 0.0


static func _f(key: String) -> float:
	return float(Config.value("d22_watch", key))


static func on() -> bool:
	return Config.has_value("d22_watch", "enabled") and bool(Config.value("d22_watch", "enabled"))


func begin(w: D22Walk) -> void:
	walk = w
	palace = w.palace
	walk.noise.connect(hear)
	D28Senses.walk(self)
	fight_over.connect(func(won: bool) -> void:
		if won and walk.posture:
			walk.posture.wind_down())
	await _plan_rounds()
	take = D22Take.new()
	add_child(take)
	take.begin(self)
	instinct = D22Instinct.new()
	add_child(instinct)
	instinct.begin(self)
	if D22Sniper.allowed():
		sniper = _new_sniper()
		add_child(sniper)
		sniper.begin(self)
	if D22Pistol.allowed():
		pistol = D22Pistol.new()
		add_child(pistol)
		pistol.begin(self)
	if pistol and sniper and D22Dodge.allowed():
		var dodge := D22Dodge.new()
		add_child(dodge)
		dodge.begin(self)
	if pistol and D22Calls.allowed():
		calls = D22Calls.new()
		calls.begin(self)
	if pistol and D22First.allowed():
		first = D22First.new()
		add_child(first)
		first.begin(self)
	if D41Alarm.on():
		alarm = D41Alarm.new()
		alarm.watch = self
		add_child(alarm)
	if D41Silent.on():
		silent = D41Silent.new()
		silent.watch = self
		add_child(silent)
	if pistol and D41Order.on():
		order = D41Order.new()
		order.begin(self)
	safe = {"at": walk.at, "yaw": walk.yaw}


## (D24Watch: the player's health without a sniper)
func _new_sniper() -> D22Sniper:
	return D22Sniper.new()


## Draft 41 (D36Watch): somebody comes out of a closed house and is on his way to `to` (INF = to the round of a dead one); null = nobody.
func newcomer(_to: Vector3) -> D22Sentry:
	return null


# --- their rounds ---------------------------------------------------------------------------------------------------

func _plan_rounds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_f("seed"))
	var t := Time.get_ticks_msec()
	var per_house: Array = Config.value("d22_watch", "houses")
	for i in per_house.size():
		var n := int(per_house[i])
		var floors := int(D22Plan.HOUSES[i][5])
		var roof := 0 if i == D22Fort.HOUSE else 2 if n >= 6 else 1
		var r := D22Plan.rect(i).grow(-0.6)
		for k in n:
			var l := floors if k < roof else (k - roof) % floors
			_add(rng, i, l, r, k % 3 == 1)
		await get_tree().process_frame
	var courts: Array = Config.value("d22_watch", "courts")
	for k in courts.size():
		var c: Vector2 = courts[k]
		_add(rng, -1, 0, Rect2(c - Vector2(9, 9), Vector2(18, 18)), false)
	await get_tree().process_frame
	_places(rng)
	_guard_the_fort()
	await _more()
	if D22Pistol.allowed() and D22Pistol.in_library() and D22Lesson.allowed():
		D22Lesson.place_guards(self)
	print("[D22Watch] %d guards, %d of them on roofs, rounds made in %d ms (d22_watch.gd _plan_rounds; [d22_watch] houses, courts)" % [guards.size(), guards.filter(func(g: D22Sentry) -> bool: return g.lamp).size(), Time.get_ticks_msec() - t])


## Draft 28 (designer): more of them, after the others, so that everybody else keeps his round.
func _more() -> void:
	if not Config.has_value("d22_watch", "more_houses"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_f("seed")) + 28
	var was := guards.size()
	var houses: Array = Config.value("d22_watch", "more_houses")
	for i in houses.size():
		var floors := int(D22Plan.HOUSES[i][5])
		for k in int(houses[i]):
			_add(rng, i, (k + i) % floors, D22Plan.rect(i).grow(-0.6), false)
	await get_tree().process_frame
	for c: Vector2 in Config.value("d22_watch", "more_courts"):
		_add(rng, -1, 0, Rect2(c - Vector2(9, 9), Vector2(18, 18)), false)
	await get_tree().process_frame
	print("[D22Watch] %d more guards (d22_watch.gd _more; [d22_watch] more_houses, more_courts)" % (guards.size() - was))


## The men at the doors of the interrogation building (D22Fort.posts): they stay there.
func _guard_the_fort() -> void:
	for e: Array in D22Fort.posts().slice(0, int(Config.value("d22_fort", "guards"))):
		var c := palace.routes.cell(0, e[0], 3)
		if c.x == 9999:
			continue
		var g := D22Sentry.new()
		add_child(g)
		g.setup(self, guards.size(), -1, 0, [[palace.routes.place(0, c), 60.0, e[1], "stand"]])
		g.visible = false
		guards.append(g)
		walk.enemies.append(g)


## One guard with a round of 2 to 4 places in `r`; `pair`: he stands with the one before him.
func _add(rng: RandomNumberGenerator, house: int, l: int, r: Rect2, pair: bool) -> void:
	var round_: Array = []
	var from := Vector3.INF
	var mate: D22Sentry = guards.back() if pair and not guards.is_empty() else null
	if mate and (mate.house != house or mate._level0 != l):
		mate = null
	for tries in 90:
		if round_.size() >= rng.randi_range(2, 4):
			break
		var p := Vector3(rng.randf_range(r.position.x, r.end.x), l * D22Plan.STORY, rng.randf_range(r.position.y, r.end.y))
		if mate and tries < 40:  # near the other: 3 to 5 are nearly everywhere together
			p = mate._round[0][0] + Vector3(rng.randf_range(-7, 7), 0, rng.randf_range(-7, 7))
			if not r.has_point(Vector2(p.x, p.z)):
				continue
		var c := palace.routes.cell(l, p, 2)
		if c.x == 9999:
			continue
		p = palace.routes.place(l, c)
		if house < 0 and _in_house(p) or p.distance_to(palace.start()) < _f("start_free") or absf(p.x - from.x) + absf(p.z - from.z) < 3.5 and from != Vector3.INF:
			continue
		if from != Vector3.INF:
			var w := palace.routes.grids[l].get_id_path(palace.routes.cell(l, from), c)
			if w.is_empty() or w.size() * D22Routes.CELL > 22.0:
				continue
		elif _tiny(l, c):
			continue
		round_.append([p, rng.randf_range(_f("stand_min"), _f("stand_max")), _open_way(rng, p), _something(rng)])
		from = p
	if round_.is_empty():
		push_warning("[D22Watch] no place for a guard in house %d, level %d" % [house, l])
		return
	var g := D22Sentry.new()
	add_child(g)
	g.lamp = house >= 0 and l == int(D22Plan.HOUSES[house][5])
	g.setup(self, guards.size(), house, l, round_)
	g.visible = false
	guards.append(g)
	walk.enemies.append(g)


func _something(rng: RandomNumberGenerator) -> String:
	var k := rng.randf()
	for what: String in ["check", "smoke"]:
		k -= _f("do_" + what)
		if k < 0.0:
			return what
	return "stand"


## The few with something of their own: pairs who talk, TV sets with one or two before them,
## sleepers on chairs, men on the phone. The others go on walking their rounds.
func _places(rng: RandomNumberGenerator) -> void:
	var free := guards.filter(func(g: D22Sentry) -> bool: return not g.lamp)
	var used := {}
	var count := {"talk": 0, "tv": 0, "doze": 0, "phone": 0}
	for i in range(free.size() - 1, 0, -1):  # (shuffled, the same way every time)
		var j := rng.randi_range(0, i)
		var x: D22Sentry = free[i]
		free[i] = free[j]
		free[j] = x
	for g: D22Sentry in free:
		if used.has(g):
			continue
		var p: Vector3 = g._round[0][0]
		var mate: D22Sentry = null
		for m: D22Sentry in free:
			if m != g and not used.has(m) and m.house == g.house and m._level0 == g._level0 and m._round[0][0].distance_to(p) < 14.0:
				mate = m
		if count["tv"] < int(_f("do_tv")) and g.house >= 0 and g.house != 5:
			var tv := _tv_place(g._level0, p)
			if not tv.is_empty():
				count["tv"] += 1
				var to: Vector3 = tv["to"]
				D22Doings.furniture("tv", tv["at"], -to, self)
				_block(g._level0, tv["at"], 0.7)
				var side := to.cross(Vector3.UP) * 0.55
				_seat(g, tv["seat"] + (side if mate else Vector3.ZERO), to, "tv")
				used[g] = true
				if mate and watch_free(g._level0, tv["seat"] - side):
					_seat(mate, tv["seat"] - side, to, "tv")
					used[mate] = true
				continue
		if count["doze"] < int(_f("do_doze")) and g.house >= 0 and _clear_seat(g._level0, p):
			count["doze"] += 1
			_seat(g, p, g._round[0][2], "doze")
			used[g] = true
		elif count["phone"] < int(_f("do_phone")):
			count["phone"] += 1
			g._round[0][3] = "phone"
			g._round[0][1] = 25.0
			used[g] = true
		elif count["talk"] < int(_f("do_talk")) and mate:
			for i in 8:
				var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
				if watch_free(g._level0, p + d * 1.15) and clear_line(g._level0, p, p + d * 1.15):
					count["talk"] += 1
					used[g] = true
					used[mate] = true
					for e: Array in [[g, p, d], [mate, p + d * 1.15, -d]]:
						e[0]._round = [[e[1], 9.0, e[2], "talk"]]
						e[0].reset()
					break
	for g in guards:  # who now has a chair or a TV set on his round stands beside it
		for e: Array in g._round:
			if not e[3] in D22Doings.SITTING and _solid(g._level0, e[0]):
				var c := palace.routes.cell(g._level0, e[0], 4)
				if c.x != 9999:
					e[0] = palace.routes.place(g._level0, c)
					if e == g._round[0]:
						g.reset()
	print("[D22Watch] doing: ", count, " ([d22_watch] do_*)")


func _solid(l: int, p: Vector3) -> bool:
	return palace.routes.grids[l].is_point_solid(Vector2i(roundi(p.x / D22Routes.CELL), roundi(p.z / D22Routes.CELL)))


func watch_free(l: int, p: Vector3) -> bool:
	return clear_line(l, p, p)


func _clear_seat(l: int, p: Vector3) -> bool:
	return watch_free(l, p + Vector3(0.6, 0, 0)) and watch_free(l, p - Vector3(0.6, 0, 0)) and watch_free(l, p + Vector3(0, 0, 0.6)) and watch_free(l, p - Vector3(0, 0, 0.6))


## A wall some metres from `p`, seen squarely: {at, seat, to}.
func _tv_place(l: int, p: Vector3) -> Dictionary:
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var ok := true
		var far := 0.0
		for o: float in [-0.6, 0.0, 0.6]:
			var a := p + d.cross(Vector3.UP) * o
			for y: float in [0.4, 1.2, 2.6]:
				var h := ray(a + Vector3.UP * y, a + Vector3.UP * y + d * 6.0)
				if h.is_empty() or (far > 0.0 and absf(p.distance_to(Vector3(h["position"].x, p.y, h["position"].z)) - far) > 0.5):
					ok = false
					break
				far = maxf(far, a.distance_to(Vector3(h["position"].x, a.y, h["position"].z)))
		if ok and far > 2.6:
			var at := p + d * (far - 0.32)
			var seat := at - d * 2.3
			if _clear_seat(l, seat):
				return {"at": at, "seat": seat, "to": d}
	return {}


func _seat(g: D22Sentry, p: Vector3, to: Vector3, what: String) -> void:
	D22Doings.furniture("chair", p, to, self)
	_block(g._level0, p, 0.3)
	g._round = [[p, 9.0, to, what]]
	g.reset()


## Nobody walks through what stands there now.
func _block(l: int, p: Vector3, r: float) -> void:
	for x in range(-2, 3):
		for z in range(-2, 3):
			var c := Vector2i(roundi(p.x / D22Routes.CELL) + x, roundi(p.z / D22Routes.CELL) + z)
			if Vector2(c.x * D22Routes.CELL - p.x, c.y * D22Routes.CELL - p.z).length() <= r and palace.routes.grids[l].is_in_boundsv(c):
				palace.routes.block(l, c)


func _in_house(p: Vector3) -> bool:
	for i in D22Plan.HOUSES.size():
		if D22Plan.rect(i).grow(0.5).has_point(Vector2(p.x, p.z)):
			return true
	return false


## A closet or a ledge is no place for a round.
func _tiny(l: int, c: Vector2i) -> bool:
	var n := 0
	for x in range(-3, 4):
		for z in range(-3, 4):
			var o := c + Vector2i(x, z)
			if palace.routes.grids[l].is_in_boundsv(o) and not palace.routes.grids[l].is_point_solid(o):
				n += 1
	return n < 14


## Where there is most to see.
func _open_way(rng: RandomNumberGenerator, p: Vector3) -> Vector3:
	var best := Vector3.FORWARD
	var most := -1.0
	var turn := rng.randf() * TAU
	for i in 8:
		var d := Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * i / 8.0)
		var h := ray(p + Vector3.UP * 1.5, p + Vector3.UP * 1.5 + d * 14.0)
		var far: float = 14.0 if h.is_empty() else p.distance_to(h["position"])
		far += rng.randf() * 3.0
		if far > most:
			most = far
			best = d
	return best


# --- tools ------------------------------------------------------------------------------------------------------------

## As D22Walk._ray, in the palace's own metres (it lies lower while a fight goes on upstairs).
func ray(a: Vector3, b: Vector3) -> Dictionary:
	var off := Vector3.UP * global_position.y
	var h := walk._ray(a + off, b + off)
	if not h.is_empty():
		h["position"] -= off
	return h


## [level, place] points; a guard takes stairs, but he climbs no ladder.
func way(la: int, a: Vector3, lb: int, b: Vector3) -> Array:
	var r := palace.routes
	var ca := r.cell(la, a)
	var cb := r.cell(lb, b)
	if ca.x == 9999 or cb.x == 9999:
		return []
	var out: Array = []
	if la == lb and r.piece(la, ca) == r.piece(lb, cb):
		for c: Vector2i in r.grids[la].get_id_path(ca, cb):
			out.append([la, r.place(la, c)])
	else:
		out = r.way(la, a, lb, b)
		for i in range(1, out.size()):
			var d: Vector3 = out[i][1] - out[i - 1][1]
			if out[i][0] != out[i - 1][0] and Vector2(d.x, d.z).length() < 3.0:
				out.resize(i)
				break
	return _straight(out)


## Leaves out the points between which he can go straight on.
func _straight(w: Array) -> Array:
	if w.size() < 3:
		return w
	var out: Array = [w[0]]
	var i := 0
	while i < w.size() - 1:
		var k := i + 1
		while k < w.size() - 1 and k - i < 24 and w[k + 1][0] == w[i][0] and clear_line(w[i][0], w[i][1], w[k + 1][1]):
			k += 1
		out.append(w[k])
		i = k
	return out


## Nothing stands between the two on that floor.
func clear_line(l: int, a: Vector3, b: Vector3) -> bool:
	var g := palace.routes.grids[l]
	var n := maxi(int(Vector2(a.x - b.x, a.z - b.z).length() / 0.25), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var c := Vector2i(roundi(p.x / D22Routes.CELL), roundi(p.z / D22Routes.CELL))
		if not g.is_in_boundsv(c) or g.is_point_solid(c):
			return false
	return true


## A place within `far` of `c` that he can walk to from `from`; Vector3.INF = none.
func random_near(l: int, from: Vector3, c: Vector3, far: float) -> Vector3:
	var r := palace.routes
	var mine := r.piece(l, r.cell(l, from))
	for i in 12:
		var a := randf() * TAU
		var o := r.cell(l, c + Vector3(cos(a), 0, sin(a)) * randf_range(far * 0.3, far), 3)
		if o.x != 9999 and r.piece(l, o) == mine and r.place(l, o).distance_to(from) > 2.0:
			return r.place(l, o)
	return Vector3.INF


func can_be_seen() -> bool:
	return not blind and not (pistol and pistol.rush and pistol.rush.dashing) and not walk.flying and walk.ui != null and not (pistol and pistol.lesson and pistol.lesson.quiet)


func sees_player(eye: Vector3) -> bool:
	var low: bool = (walk.bent and not walk.running or walk.cover.on and not walk.cover.tall) and not (pistol and pistol.aiming)
	for h: float in ([1.0, 0.5] if low else [1.55, 0.95]):
		if ray(eye, walk.at + Vector3.UP * h).is_empty():
			return true
	return false


## New bodies are made one at a time.
func may_make() -> bool:
	if _made > 0:
		return false
	_made += 1
	return true


func nearest(p: Vector3, far: float) -> Array[D22Sentry]:
	var out: Array[D22Sentry] = []
	for g in guards:
		if g.alive() and not g.held and g.position.distance_to(p) < far:
			out.append(g)
	out.sort_custom(func(a: D22Sentry, b: D22Sentry) -> bool: return _far(a, p) < _far(b, p))
	return out


static func _far(g: D22Sentry, p: Vector3) -> float:
	var d := g.position - p
	return Vector2(d.x, d.z).length() + absf(d.y) * 2.0


# --- every frame ----------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if walk == null or walk.ui == null or guards.is_empty():
		return
	_made = 0
	light = maxf(walk.light, sniper.shine(walk.at) if sniper else 0.0)
	if pistol and pistol.flash > 0.0:
		light = 1.0  # (the shot lights him up for a moment)
	_turn = (_turn + 1) % 8
	var here := walk.at
	for i in guards.size():
		var g := guards[i]
		g._owed += delta
		if g.position.distance_squared_to(here) < 1600.0 or g.shown or i % 8 == _turn:
			g.step(minf(g._owed, 1.0))
			g._owed = 0.0
	for k in int(_f("look_low" if D19Detail.low() else "look")) * (3 if walk.scoped else 1):
		_look_turn = (_look_turn + 1) % guards.size()
		var g := guards[_look_turn]
		g.show_him(_worth(g))
	if instinct:
		instinct.step(delta)
	_tidy -= delta
	if _tidy <= 0.0:
		_tidy = 1.0
		_take_away()
	if blind:
		return
	_listen(delta)
	_bodies -= delta
	if _bodies <= 0.0:
		_bodies = 0.25
		_find_bodies()
	_remember(delta)


## Could he be seen from the camera?
func _worth(g: D22Sentry) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	if sniper and sniper.scoped():
		return sniper.in_scope(g.position)
	var from := cam.global_position - Vector3.UP * global_position.y
	var d := g.position.distance_to(from)
	if d < 7.0 or instinct and instinct.on and instinct.reaches(g.position):
		return true
	if d > _f("draw_low" if D19Detail.low() else "draw"):
		return false
	if g._torch and g._torch.visible and d < 24.0:
		return true  # (his light comes round the corner before him)
	var side := (g.position - from).cross(Vector3.UP).normalized() * 0.7
	for o: Vector3 in [Vector3(0, 1.6, 0), Vector3(0, 0.9, 0) + side, Vector3(0, 0.9, 0) - side]:
		if ray(from, g.position + o).is_empty():
			return true
	return false


# --- what there is to hear -----------------------------------------------------------------------------------------------

func hear(p: Vector3, far: float) -> void:
	if blind or pistol and pistol.lesson and pistol.lesson.quiet:
		return
	for g in guards:
		if not g.alive() or g.held:
			continue
		var d := g.position - p
		if Vector2(d.x, d.z).length() + absf(d.y) * _f("floor_dulls") < far * g.ear():
			g.puzzle(p)


func _listen(delta: float) -> void:
	_noise -= delta
	if walk.running and not walk.busy and _noise <= 0.0:
		_noise = 0.5
		hear(walk.at, _heard())


static func _heard() -> float:
	return float(Config.value("d22_player", "sprint_heard"))


# --- bodies ----------------------------------------------------------------------------------------------------------------

## Dead men whose area he has left, and whom he cannot see, are gone ([d22_watch] bodies_gone).
func _take_away() -> void:
	var far := _f("bodies_gone")
	if far <= 0.0:
		return
	for g in guards:
		if not g.alive() and not g.gone and not g.held and not g.shown and g.position.distance_to(walk.at) > far:
			g.vanish()


func _find_bodies() -> void:
	var far := _f("body_seen") * _f("body_seen")
	for b in guards:
		if b.alive() or b.found or b.gone or b.has_meta("silent"):
			continue
		var light_ := -1.0
		for g in guards:
			if not g.alive() or g.held or g.mode == D22Sentry.Mode.SEEN or g.doing() == "doze":
				continue
			var to := b.position - g.position
			if to.length_squared() > far:  # (most of them: nothing to work out)
				continue
			if light_ < 0.0:  # (goes through all the lamps: once for a body, not for every guard)
				light_ = palace.light_at(b.position)
			var lit := maxf(light_, 1.0 if g._torch and g._torch.visible else 0.0)
			if to.length() > _f("body_seen") * lerpf(0.45, 1.0, lit) or absf(to.y) > 5.0:
				continue
			if g.ahead().dot(Vector3(to.x, 0, to.z).normalized()) < 0.45 and to.length() > 1.0:
				continue
			if ray(g.eye(), b.position + Vector3.UP * 0.35).is_empty():
				_hunt(b, g)
				break


## He calls; the nearest few come and look for whoever did it, the rest of the house stays awake.
func _hunt(b: D22Sentry, by: D22Sentry) -> void:
	b.found = true
	var n := 1
	by.hunt(b.position, _f("hunt_seconds"))
	var near := nearest(b.position, _f("hunt_radius"))  # those on his floor first
	near = near.filter(func(g: D22Sentry) -> bool: return absf(g.position.y - b.position.y) < 1.0) + near.filter(func(g: D22Sentry) -> bool: return absf(g.position.y - b.position.y) >= 1.0)
	for g in near:
		if g == by or g == b:
			continue
		if n < int(_f("hunters")) and not way(g.level, g.position, D22Routes.level_of(b.position.y), b.position).is_empty():
			n += 1
			g.hunt(b.position, _f("hunt_seconds") * randf_range(0.85, 1.1))
		else:
			g.careful = maxf(g.careful, _f("hunt_seconds"))
	for g in guards:
		if g.alive() and g.house == b.house and b.house >= 0:
			g.careful = maxf(g.careful, _f("hunt_seconds") + _f("careful"))
	if walk.at.distance_to(b.position) < 30.0:
		AudioCues.play("driver_yell", 0.8)
	print("[D22Watch] %s found the body of %s: %d hunt for %d s (d22_watch.gd _hunt; [d22_watch] hunters, hunt_radius, hunt_seconds)" % [by.name, b.name, n, int(_f("hunt_seconds"))])
	body_found.emit(b, by)


# --- caught ---------------------------------------------------------------------------------------------------------------------

func spotted(g: D22Sentry) -> void:
	if blind:
		return
	if first and first.spoils(g):  # (a hint went wrong: back to where it began)
		return
	print("[D22Watch] seen by %s at %s, light %.1f ([d22_guard] near_seconds, far_seconds, dark_share)" % [g.name, walk.at.snapped(Vector3.ONE * 0.1), light])
	AudioCues.play("heavy_warning", 0.9)
	caught.emit(g)
	if D22Shootout.wants(self, g) or story and story.shoots_with_us(g):
		shootout = D22Shootout.new()
		add_child(shootout)
		shootout.begin(self, g)
		return
	if pistol:
		pistol.drop_all()
	if D22Arena.on():
		blind = true
		arena = D22Arena.new()
		arena.fight_here(self, g)


## The last quiet place is where RETRY starts.
func _remember(delta: float) -> void:
	_safe_wait -= delta
	if _safe_wait > 0.0 or walk.busy or not walk.body.is_on_floor():
		return
	_safe_wait = 1.0
	for g in guards:
		if g.alive() and (g.notice > 0.0 or g.mode != D22Sentry.Mode.ROUND) and g.position.distance_to(walk.at) < 30.0 or g.alive() and g.position.distance_to(walk.at) < _f("quiet"):
			return
	safe = {"at": walk.at, "yaw": walk.yaw}
