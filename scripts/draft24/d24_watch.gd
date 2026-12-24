class_name D24Watch
extends D22Watch
## Draft 24: the Mafia on the island: their yards (D24Island.yards, [d24_mafia] yards guards), the port with far too many of
## them, and pairs on the streets. The guards are those of the palace (D22Sentry), a fight is D22Shootout.
## A yard without a living man is cleared for good (`cleared`) and pays tokens; the streets fill up again.

signal yard_cleared(yard: int)

var garage: D24Garage
var jet: D24Jet                # what he flies with (null = the store is off)
var auto: D24Auto              # saves the game by itself
var island: D24Island
var cleared := {}          # number of the yard -> true
var streets: Array[D22Sentry] = []
var _count := 1.0
var _dead := {}            # street man -> seconds
var _loud := 0.0
var _alive := {}           # man -> did he live a moment ago (_bounty)


static func _g(key: String) -> float:
	return float(Config.value("d24_mafia", key))


func begin(w: D22Walk) -> void:
	island = w.palace
	await super(w)
	if pistol:
		pistol.take(false)
		walk.hint.text = ""
	D22Shootout.more = Config.value("d24_mafia", "fight")


func _new_sniper() -> D22Sniper:
	return D24Nurse.new()


func _in_house(_p: Vector3) -> bool:
	return false


func _plan_rounds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2412
	var many: Array = Config.value("d24_mafia", "yards")
	var on_roof := int(_g("on_roof"))
	for i in island.yards.size():
		var y: Dictionary = island.yards[i]
		var r: Rect2 = (y["rect"] as Rect2).grow(-1.2)
		var from := guards.size()
		for k in int(many[i]):
			_add(rng, -1, 0, r, k % 3 == 1)
		if not y["port"]:
			for k in on_roof:
				_add(rng, -1, 1, r, false)
		for g in guards.slice(from):
			g.set_meta("yard", i)
		await get_tree().process_frame
	for e: Array in Config.value("d24_mafia", "streets"):   # [column or -1, row or -1, from, to]: along which road
		var r := Rect2(D24Plan.ROADS_X[e[0]] - 1.6, e[2], 3.2, e[3] - e[2]) if e[1] < 0 else Rect2(e[2], D24Plan.ROADS_Z[e[1]] - 1.6, e[3] - e[2], 3.2)
		var from := guards.size()
		_add(rng, -1, 0, r, false)
		_add(rng, -1, 0, r, true)
		for g in guards.slice(from):
			g.set_meta("yard", -1)
			streets.append(g)
	_places(rng)
	print("[D24Watch] %d mafia men, %d of them on the streets (d24_watch.gd _plan_rounds; [d24_mafia] yards, on_roof, streets)" % [guards.size(), streets.size()])


## In a vehicle nobody knows him.
func can_be_seen() -> bool:
	return not away() and super()


## In a vehicle or in the air.
func away() -> bool:
	return garage != null and garage.driving != null or jet != null and jet.on()


## Always with guns: the fight with the fists needs the palace. (He can still take a gun from somebody.)
func spotted(g: D22Sentry) -> void:
	if blind or shootout or first and first.spoils(g):
		return
	AudioCues.play("heavy_warning", 0.9)
	caught.emit(g)
	if away():
		g.mode = D22Sentry.Mode.ROUND
		return
	shootout = D22Shootout.new()
	add_child(shootout)
	shootout.begin(self, g)


func men_of(yard: int) -> Array[D22Sentry]:
	return guards.filter(func(g: D22Sentry) -> bool: return g.has_meta("yard") and int(g.get_meta("yard")) == yard)


func left_in(yard: int) -> int:
	return men_of(yard).filter(func(g: D22Sentry) -> bool: return g.alive()).size()


## (from the saved game)
func empty(yard: int) -> void:
	cleared[yard] = true
	for g in men_of(yard):
		g.put_down()
		g.vanish()


func _process(delta: float) -> void:
	super(delta)
	if walk == null or walk.ui == null:
		return
	if away() and shootout and shootout.men.all(func(m: D22Shootout.Man) -> bool: return m.g.position.distance_to(walk.at) > _g("shake_off")):
		shootout._end(true)
	_count -= delta
	if _count > 0.0:
		return
	_count = 0.5
	_bounty()
	for i in island.yards.size():
		if cleared.has(i):
			continue
		if island.yards[i]["port"]:
			_hold_the_port(i)
		elif left_in(i) == 0:
			cleared[i] = true
			print("[D24Watch] yard %d is empty (d24_watch.gd; [d24_mafia] pay)" % i)
			yard_cleared.emit(i)
	for g in streets:
		if g.alive():
			_dead.erase(g)
			continue
		_dead[g] = float(_dead.get(g, 0.0)) + 0.5
		if _dead[g] > _g("street_back") and g._round[0][0].distance_to(walk.at) > 60.0:
			g.reset()


## Tokens for every Mafia man who goes down ([d24_robotics] per_man): the port never runs out of them, so whatever is in the
## stores can be earned.
func _bounty() -> void:
	var pay := int(Config.value("d24_robotics", "per_man")) if Config.has_value("d24_robotics", "per_man") else 0
	if pay <= 0:
		return
	var n := 0
	for g in guards:
		var yes := g.alive()
		if _alive.get(g, false) and not yes and not (g.has_meta("yard") and cleared.has(int(g.get_meta("yard"))) and not g.visible):
			n += 1
		_alive[g] = yes
	if n > 0:
		D22Tokens.add(pay * n)
		sniper.say(str(Config.value("d24_robotics", "paid")) % (pay * n))


## One after the other they come back: the port cannot be taken.
func _hold_the_port(i: int) -> void:
	_loud -= 0.5
	if _loud > 0.0:
		return
	_loud = _g("port_back")
	for g in men_of(i):
		if not g.alive() and not g.held and g._round[0][0].distance_to(walk.at) > 14.0 and not g.shown:
			g.reset()
			if (island.yards[i]["rect"] as Rect2).grow(10).has_point(Vector2(walk.at.x, walk.at.z)):
				g.hunt(walk.at, 30.0)
			return
