class_name D41Silent
extends Node
## Draft 41: while nobody knows of Player 1 the rebels take whoever begins to see him or comes too near, without a sound: nobody hears it, and
## the dead are not found. Who gets there: D41Hand. Numbers: [d41_silent].

var watch: D22Watch
var took := 0                 # tests
var _on := {}                 # guard -> who goes for him
var _last := {}               # guard -> metres to Player 1 a moment ago
var _t := 0.0
var _rest := 0.0


static func on() -> bool:
	return Config.has_value("d41_silent", "enabled") and bool(Config.value("d41_silent", "enabled"))


static func s_(key: String) -> float:
	return float(Config.value("d41_silent", key))


func _quiet() -> bool:
	return watch.shootout == null and not watch.blind and watch.arena == null and not watch.walk.filmed


func _process(delta: float) -> void:
	_rest -= delta
	_t -= delta
	for g: D22Sentry in _on.keys():      # (nearly there, and he is about to be sure: he stands still)
		if is_instance_valid(g) and g.alive() and not g.held and g.notice > s_("hold") and is_instance_valid(_on[g]) and D41Hand.flat(g.position, _on[g].position) < s_("hold_near"):
			watch.story._hold(g)
	if _t > 0.0 or watch.walk == null or watch.story == null:
		return
	_t = 0.15
	if not _quiet() or _rest > 0.0 or _on.size() >= int(s_("at_once")):
		return
	var rebels := D41Hand.idle(watch).filter(func(m: Node3D) -> bool: return m is D24Rebel or m is D36Man)
	if rebels.is_empty():
		return
	var at := watch.walk.at
	var best: D22Sentry = null
	var most := 0.0
	for g in watch.guards:
		if not g.alive() or g.held or _on.has(g) or g is D22SniperMan or g.position.distance_to(at) > 45.0 or watch.take and g in [watch.take.victim, watch.take.second]:
			continue
		var d := g.position.distance_to(at)
		var comes: bool = d < s_("near") and d < float(_last.get(g, d)) - 0.02 and absf(g.position.y - at.y) < 3.0
		_last[g] = d
		var bad := g.notice * 2.0 + (0.8 if g.mode in [D22Sentry.Mode.LOOK, D22Sentry.Mode.GO] and d < 20.0 else 0.0) + (0.4 if comes else 0.0)
		if (g.notice > s_("notice") or bad >= 0.4) and bad > most:
			most = bad
			best = g
	if best == null:
		return
	var who: Node3D = null
	var least := s_("reach")
	for m: Node3D in rebels:
		if m in _on.values() or D41Hand.flat(m.position, best.position) > least:
			continue
		var d := D41Hand.far(watch, m, best)
		if d < least:
			least = d
			who = m
	if who:
		_take(who, best)


func _take(m: Node3D, g: D22Sentry) -> void:
	_on[g] = m
	g.set_meta("silent", true)      # (D41Alarm: nobody is startled; D22Watch: nobody finds him)
	print("[D41Silent] %s goes for %s, notice %.2f, %.0f m from Player 1 (d41_silent.gd; [d41_silent])" % [m.name, g.name, g.notice, g.position.distance_to(watch.walk.at)])
	var got := await D41Hand.go(watch, m, g, s_("speed"), _quiet)
	if not is_instance_valid(self):
		return
	if is_instance_valid(g):
		_on.erase(g)
		if got and not g.alive():
			took += 1
			g.found = true
		else:
			g.remove_meta("silent")
	_rest = s_("rest")
