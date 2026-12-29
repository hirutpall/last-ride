class_name D41Alarm
extends Node
## Draft 41: a guard who stands right beside a comrade who is killed: frightened, he looks for Player 1 at a run for some seconds ("scared"); if he
## does not find him he runs for three others ("fetch"); all four look at the dead man ("look"), one phones ("phone"), three more come
## ("more"), and all of them search. If he sees Player 1 meanwhile it is a fight as always. The men are moved by `_drive` (D22Sentry.task).
## Also: now and then a new man comes out of a closed house where Player 1 has already been (D36Watch.newcomer). Numbers: [d41_alarm].

var watch: D22Watch
var state := ""                 # tests
var body: D22Sentry
var men: Array[D22Sentry] = []  # who takes part, the witness first
var cases := 0                  # tests
var came := 0                   # tests: newcomers
var _t := 0.0
var _alive := {}
var _look := 0.0
var _called: D22Sentry
var _new := 0.0
var _place := Vector3.ZERO
var _caller: D22Sentry


static func on() -> bool:
	return Config.has_value("d41_alarm", "enabled") and bool(Config.value("d41_alarm", "enabled"))


static func a_(key: String) -> float:
	return float(Config.value("d41_alarm", key))


func _quiet() -> bool:
	return watch.shootout == null and not watch.blind and watch.arena == null


func _process(delta: float) -> void:
	if watch.walk == null or watch.guards.is_empty():
		return
	_t += delta
	if state != "":
		if not _quiet():
			stop()
		else:
			_step(delta)
	_look -= delta
	if _look <= 0.0:
		_look = 0.1
		_who_fell()
	_new -= delta
	if _new <= 0.0:
		_new = a_("every") * randf_range(0.7, 1.3)
		if _quiet() and watch.newcomer(Vector3.INF) != null:
			came += 1


## Everybody back to what he did.
func stop() -> void:
	for g in men:
		if is_instance_valid(g):
			g.task = Callable()
			g.rush = 0.0
			g._hunt = minf(g._hunt, 20.0)
			if g.has_meta("d41_there"):
				g.remove_meta("d41_there")
	men.clear()
	state = ""
	body = null
	_called = null


func _who_fell() -> void:
	var quiet := _quiet()
	for g in watch.guards:
		var yes := g.alive()
		var was: bool = _alive.get(g, false)
		_alive[g] = yes
		if was and not yes and quiet and state == "" and not g.gone and not g.has_meta("silent") and not g is D22SniperMan:
			_witness(g)


func _witness(b: D22Sentry) -> void:
	var best: D22Sentry = null
	var least := a_("near")
	for g in watch.guards:
		if g == b or not g.alive() or g.held or g is D22SniperMan or g.mode == D22Sentry.Mode.SEEN or g.doing() == "doze" or absf(g.position.y - b.position.y) > 1.5:
			continue
		var d := g.position.distance_to(b.position)
		if d < least and watch.ray(g.eye(), b.position + Vector3.UP * 0.9).is_empty():
			least = d
			best = g
	if best == null:
		return
	cases += 1
	body = b
	b.found = true
	_place = b.position
	men = [best]
	state = "scared"
	_t = 0.0
	_join(best)
	best._show(str(Config.value("d41_alarm", "text_scared")), Color(1.0, 0.25, 0.1), 1.3)
	if watch.walk.at.distance_to(_place) < 30.0:
		AudioCues.play("driver_yell", 0.95)
	print("[D41Alarm] %s saw %s die: looks for him at a run for %.0f s (d41_alarm.gd _witness; [d41_alarm] near, scared)" % [best.name, b.name, a_("scared")])


func _join(g: D22Sentry) -> void:
	g.hunt(_place, 120.0)      # (awake: sees farther, is sure sooner)
	g._way.clear()
	if g.has_meta("d41_there"):
		g.remove_meta("d41_there")
	g.rush = a_("rush")
	g.task = _drive


## The nearest who can get there. `n`: at most.
func _others(n: int) -> Array[D22Sentry]:
	var out: Array[D22Sentry] = []
	for g in watch.nearest(_place, a_("far")):
		if out.size() >= n:
			break
		if g in men or g is D22SniperMan or g.mode in [D22Sentry.Mode.SEEN, D22Sentry.Mode.SHOOT] or watch.way(g.level, g.position, D22Routes.level_of(_place.y), _place).is_empty():
			continue
		out.append(g)
	while out.size() < n:      # (nobody left out here: out of the houses)
		var g := watch.newcomer(_place)
		if g == null:
			break
		came += 1
		out.append(g)
	return out


func _step(_delta: float) -> void:
	for i in range(men.size() - 1, -1, -1):
		if not is_instance_valid(men[i]) or not men[i].alive():
			men.remove_at(i)
	if men.is_empty():      # (he was faster than their shouting)
		print("[D41Alarm] nobody is left who could tell (d41_alarm.gd)")
		stop()
		return
	match state:
		"scared":
			if _t > a_("scared") and men[0].mode == D22Sentry.Mode.HUNT:
				var l := _others(1)
				if l.is_empty():
					_all_look()
					return
				_called = l[0]
				state = "fetch"
				_t = 0.0
		"fetch":
			if not is_instance_valid(_called) or not _called.alive():
				state = "scared"
				return
			if D41Hand.flat(men[0].position, _called.position) < 3.0 or _t > 14.0:
				for g in _others(int(a_("fetch"))):
					men.append(g)
					_join(g)
				if watch.walk.at.distance_to(men[0].position) < 30.0:
					AudioCues.play("driver_yell", 0.8)
				print("[D41Alarm] %s has fetched %d (d41_alarm.gd _step; [d41_alarm] fetch)" % [men[0].name, men.size() - 1])
				_all_look()
		"look":
			if _there() >= mini(men.size(), 3) and _t > a_("look") or _t > 20.0:
				state = "phone"
				_t = 0.0
				_caller = men[mini(1, men.size() - 1)]
		"phone":
			if _t > a_("phone"):
				var l := _others(int(a_("more")))
				for g in l:
					men.append(g)
					_join(g)
				state = "more"
				_t = 0.0
				print("[D41Alarm] one has phoned, %d more come (d41_alarm.gd _step; [d41_alarm] more)" % l.size())
		"more":
			if _there() >= men.size() and _t > a_("look") or _t > 18.0:
				var all := men.duplicate()
				stop()
				for g: D22Sentry in all:
					g.hunt(_place, a_("hunt") * randf_range(0.85, 1.15))


func _all_look() -> void:
	state = "look"
	_t = 0.0


func _there() -> int:
	return men.filter(func(g: D22Sentry) -> bool: return D41Hand.flat(g.position, _place) < 3.4).size()


## D22Sentry.step while he hunts: what this one does now.
func _drive(g: D22Sentry, delta: float) -> void:
	var i := men.find(g)
	if i < 0:
		g.task = Callable()
		g.rush = 0.0
		return
	g._hunt = maxf(g._hunt, 5.0)
	var here := g._way.is_empty()
	match state:
		"scared":
			if _t < 0.7:      # (the fright)
				g._face(g._to(_place), delta, 12.0)
				g._clip("alert", 1.6)
			elif here:
				var c := watch.walk.at if watch.walk.at.distance_to(_place) < 25.0 else _place
				var p := watch.random_near(g.level, g.position, c, 6.0)
				if p != Vector3.INF:
					g._go_to(g.level, p)
			else:
				g._walk(delta)
			return
		"fetch":
			if i == 0 and is_instance_valid(_called):
				if here or fmod(_t, 0.8) < delta:
					g._go_to(_called.level, _called.position)
				g._walk(delta)
			return
	var a := TAU * i / 7.0 + 0.6
	var spot := _place + Vector3(cos(a), 0, sin(a)) * (1.5 if i % 2 else 2.1)
	if D41Hand.flat(g.position, spot) > 1.2 and not g.has_meta("d41_there"):
		if here:
			g._go_to(D22Routes.level_of(_place.y), spot)
			if g._way.is_empty():
				g._go_to(D22Routes.level_of(_place.y), _place)
			if g._way.is_empty():
				g.set_meta("d41_there", true)
				return
		if g._walk(delta) or D41Hand.flat(g.position, _place) < 1.4:
			g.set_meta("d41_there", true)
			g._way.clear()
		return
	g.set_meta("d41_there", true)
	g._face(g._to(_place) + (0.0 if i % 3 else sin(_t * 1.6) * 1.1), delta, 5.0)
	if g.rig == null or not g.shown:
		return
	var clip := "hg/alert"
	if state == "phone" and g == _caller:
		clip = "do/phone"
	elif i % 3 == 1 and state != "more":      # (down on one knee beside him)
		clip = "pal/low"
	elif i % 3 == 2:
		clip = "hg/watch"
	if g.rig.current() != clip:
		D22Doings.hold(g.rig, "phone" if clip == "do/phone" else "")
		g.rig.play(clip)
