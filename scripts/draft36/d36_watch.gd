class_name D36Watch
extends D24Watch
## Draft 36: the guards of the port who walk about on the ground (D22Sentry, as in the palace): their rounds are in [d36_sneak] guards.
## `asleep`: they are not there yet (scouting, the rooftops). Whoever is sure of Player 1 calls `on_seen`: then this part begins again.

var asleep := true
var on_seen := Callable()
var sneak: D36Sneak
var pool: Array[D22Sentry] = []      # Draft 41: they wait in the closed houses of the yard (newcomer)
var _near := {}                      # M5: only these are drawn (D41Spread)
var _near_t := 0.0
var fights := false          # M5: seen = a fight (D22Shootout), not from anew


func begin(w: D22Walk) -> void:
	await super(w)
	blind = true


func _new_sniper() -> D22Sniper:
	return D29Watch.D29Nurse.new()


func _plan_rounds() -> void:
	var list: Array = Config.value("d36_sneak", "guards")
	for i in list.size():      # one guard: [[place, seconds, looks to (degrees), what he does], ...]
		var round_: Array = (list[i] as Array).map(func(e: Array) -> Array: return [e[0], e[1], Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(e[2])), e[3]])
		var g := D22Sentry.new()
		add_child(g)
		g.setup(self, i, -1, 0, round_)
		g.visible = false
		guards.append(g)
		walk.enemies.append(g)      # (near one of them he goes bent low)


func wake(yes: bool) -> void:
	asleep = not yes
	blind = not yes
	if yes and not fights and pool.is_empty() and D41Alarm.on():
		_fill()
	for g in guards:
		g.visible = yes and not g.gone


## Other guards from now on (M5: the hundred).
func use(men: Array[D22Sentry]) -> void:
	for g in guards:
		g.show_him(false)
		g.visible = false
		walk.enemies.erase(g)
	guards = men
	for g in guards:
		if not g in walk.enemies:
			walk.enemies.append(g)


func all_back() -> void:
	for g in guards:
		g.reset()
	for g in pool:
		put_away(g)
	if alarm:
		alarm.stop()


func _process(delta: float) -> void:
	if not asleep:
		_near_t -= delta
		if fights and D41Spread.on() and _near_t <= 0.0:
			_near_t = 0.4
			_near.clear()
			for g in nearest(walk.at, 95.0).slice(0, int(D41Spread.p_("drawn_low" if D19Detail.low() else "drawn"))):
				_near[g] = true
		super(delta)


func _worth(g: D22Sentry) -> bool:
	return (not fights or not D41Spread.on() or not g.alive() or g.held or _near.has(g)) and super(g)


# --- Draft 41: out of the closed houses -------------------------------------------------------------------------------------------------------

static func yard_doors() -> Array:
	return Config.value("d41_alarm", "doors") if D41Alarm.on() else []


func _fill() -> void:
	for k in int(D41Alarm.a_("pool")):
		var g := D22Sentry.new()
		add_child(g)
		g.setup(self, 60 + k, -1, 0, [[Vector3(0, -30, 0), 5.0, Vector3.FORWARD, "stand"]])
		put_away(g)
		pool.append(g)
		guards.append(g)
		walk.enemies.append(g)


## He is behind a door until he comes out.
static func put_away(g: D22Sentry) -> void:
	g.reset()
	g.mode = D22Sentry.Mode.DOWN
	g.show_him(false)
	g.gone = true
	g.shown = false
	g.visible = false
	g.position = Vector3(0, -30, 0)


func in_picture(p: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	for y: float in [0.3, 1.6]:
		if cam.is_position_in_frustum(p + Vector3.UP * y) and ray(cam.global_position, p + Vector3.UP * y).is_empty():
			return true
	return false


func newcomer(to: Vector3) -> D22Sentry:
	if asleep:
		return null
	if fights:
		return sneak.mission.hundred.newcomer(to)
	var g: D22Sentry = null
	for o in pool:
		if o.gone or not o.alive() and not o.shown and o.position.distance_to(walk.at) > 30.0:
			g = o
	if g == null:
		return null
	var round_: Array = []
	if to == Vector3.INF:      # (he goes where one is missing, if Player 1 has left that place)
		for o in guards:
			if not o in pool and not o.alive() and not o.held and o._round[0][0].distance_to(walk.at) > D41Alarm.a_("door_far") and not pool.any(func(q: D22Sentry) -> bool: return q.alive() and q._round == o._round):
				round_ = o._round
		if round_.is_empty():
			return null
	else:
		round_ = [[to, 6.0, Vector3.FORWARD, "stand"]]
	var best: Array = []
	var least := INF
	for e: Array in yard_doors():
		var p: Vector3 = e[0] + (e[1] as Vector3) * 0.7
		var d := p.distance_to(round_[0][0])
		if d < least and p.distance_to(walk.at) > D41Alarm.a_("door_far") and not in_picture(p):
			least = d
			best = e
	if best.is_empty():
		return null
	come_out(g, best, round_)
	return g


## Out of this door [place, way out] on to his round.
func come_out(g: D22Sentry, door: Array, round_: Array) -> void:
	put_away(g)
	g._round = round_
	g.reset()
	g.visible = true
	g.position = door[0] + (door[1] as Vector3) * 0.7
	g.rotation.y = atan2(-(door[1] as Vector3).x, -(door[1] as Vector3).z)
	g._go_to(0, round_[0][0])
	print("[D36Watch] %s comes out of a house at %s (d36_watch.gd come_out; [d41_alarm] every, doors)" % [g.name, g.position.snapped(Vector3.ONE * 0.1)])


func can_be_seen() -> bool:
	return not asleep and super()


## In M5 he wakes up at the checkpoint, not at the last quiet place.
func _remember(delta: float) -> void:
	if not fights:
		super(delta)


## No tokens here: who begins again would get them twice.
func _bounty() -> void:
	pass


func spotted(g: D22Sentry) -> void:
	if fights:
		super(g)
		return
	if blind or first and first.spoils(g):
		return
	AudioCues.play("heavy_warning", 0.9)
	caught.emit(g)
	print("[D36Watch] seen by %s at %s (d36_watch.gd spotted; [d36_sneak] guards)" % [g.name, walk.at.snapped(Vector3.ONE * 0.1)])
	if on_seen.is_valid():
		on_seen.call()
