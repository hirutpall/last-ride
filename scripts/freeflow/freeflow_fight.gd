class_name FreeflowFight
extends Node
## Runs one Draft 3 freeflow fight: Player 1 against the drivers.
##
## Keeps the list of drivers and answers Player 1's questions:
##   pick_target()        which driver the stick points at (or the nearest)
##   counterable_driver() which driver's warning icon is showing
##   nearest_driver()     for the dodge roll
## It also passes every fight event on through its own signals, so the HUD,
## camera and (Milestone 8) audio listen in one place.
## Attack slots (GDD "Two attackers at a time"): at most 2 standing drivers
## may attack; the rest circle. When an attacker goes down, is put out (or
## makes his call), a circling driver takes his place 1 s later.

signal warning_started(driver: FreeflowDriver)
signal warning_ended(driver: FreeflowDriver)
signal strike_landed(driver: FreeflowDriver, heavy: bool)
signal strike_missed
signal counter_succeeded(driver: FreeflowDriver)
signal player_hit(driver: FreeflowDriver)
signal player_dodged
signal driver_knocked_down(driver: FreeflowDriver, number: int)
signal driver_got_up(driver: FreeflowDriver)
signal driver_wobbling(driver: FreeflowDriver)
signal driver_finisher_ready(driver: FreeflowDriver)
## Player 1 starts the finisher on `driver`; `stunned` = the others stunned.
signal finisher_started(driver: FreeflowDriver, stunned: Array)
## The finisher is over: `driver` is out for good, the others resume.
signal driver_out(driver: FreeflowDriver)
## Player 1 regains health for putting a driver out.
signal health_regained(amount: float)
signal player_health_changed(health: float, max_health: float)
## Player 1's health ran out: the drivers stand down (the police follow).
signal player_defeated
signal driver_added(driver: FreeflowDriver)
## "Drivers left" changed (drivers not yet out for good, plus any on the way).
signal drivers_left_changed(count: int)

var player: FreeflowPlayer
var drivers: Array[FreeflowDriver] = []

## Running totals, for the debug readout and tests.
var stats := {"strikes": 0, "misses": 0, "counters": 0, "hits_taken": 0, "dodges": 0, "attacks_dodged": 0,
	"finishers": 0, "drivers_out": 0, "health_regained": 0.0}
## Drivers put out for good by a finisher (no longer in `drivers`).
var out_drivers: Array[FreeflowDriver] = []
## Drivers holding an attack slot.
var attackers: Array[FreeflowDriver] = []
## Drivers called in but not yet in the fight (set by the reinforcements).
var incoming := 0
## True once the police have arrived (or are coming): nobody fights any more.
var over := false

var _max_attackers := 2
var _replacement_delay := 1.0
## One entry per vacated slot: seconds until it can be filled again.
var _slot_cooldowns: Array[float] = []

var _lunge_range: float
var _cone: float
var _finisher_length: float
var _heal: float
var _first_attack: float


func _init() -> void:
	name = "FreeflowFight"


func _ready() -> void:
	_lunge_range = Config.value("freeflow", "lunge_range")
	_cone = deg_to_rad(Config.value("freeflow", "target_cone"))
	_finisher_length = Config.value("finisher", "length")
	_heal = Config.value("finisher", "heal_per_driver_out")
	_first_attack = Config.value("player_health", "first_attack_delay")
	_max_attackers = Config.value("attackers", "max_attackers")
	_replacement_delay = Config.value("attackers", "replacement_delay")


func set_player(p: FreeflowPlayer) -> void:
	player = p
	p.fight = self
	p.strike_landed.connect(func(d: Node3D, heavy: bool) -> void:
		stats.strikes += 1
		strike_landed.emit(d, heavy))
	p.strike_missed.connect(func() -> void:
		stats.misses += 1
		strike_missed.emit())
	p.counter_succeeded.connect(func(d: Node3D) -> void:
		stats.counters += 1
		counter_succeeded.emit(d))
	p.dodged.connect(func() -> void:
		stats.dodges += 1
		player_dodged.emit())
	p.hit_taken.connect(func(d: Node3D) -> void:
		stats.hits_taken += 1
		player_hit.emit(d))
	p.finisher_started.connect(_on_finisher_started)
	p.health_changed.connect(func(h: float, m: float) -> void: player_health_changed.emit(h, m))
	p.defeated.connect(_on_player_defeated)


## The police end the fight: the drivers stand down, Player 1 stops.
func end_fight() -> void:
	over = true
	for d in drivers:
		d.stand_down()
	player.end_fight()


func _on_player_defeated() -> void:
	for d in drivers:
		d.stand_down()
	player_defeated.emit()


## The finisher starts: every other driver is stunned for its 2 s.
func _on_finisher_started(d: Node3D) -> void:
	stats.finishers += 1
	var stunned: Array = []
	for other in drivers:
		if other != d and not other.is_down():
			other.stun(_finisher_length)
			stunned.append(other)
	finisher_started.emit(d, stunned)


## The finisher is over: the driver leaves the fight for good.
func _on_driver_out(d: FreeflowDriver) -> void:
	drivers.erase(d)
	out_drivers.append(d)
	stats.drivers_out += 1
	stats.health_regained += _heal
	player.heal(_heal)
	driver_out.emit(d)
	drivers_left_changed.emit(drivers_left())
	health_regained.emit(_heal)


func add_driver(d: FreeflowDriver) -> void:
	drivers.append(d)
	if drivers.size() == 1:
		# GDD passive case: Driver A attacks after about 3 s without a strike.
		d.attack_in = _first_attack
	d.player = player
	d.fight = self
	d.knocked_down.connect(func(x: FreeflowDriver, n: int) -> void: driver_knocked_down.emit(x, n))
	d.got_up.connect(func(x: FreeflowDriver) -> void: driver_got_up.emit(x))
	d.wobble_started.connect(func(x: FreeflowDriver) -> void: driver_wobbling.emit(x))
	d.finisher_ready.connect(func(x: FreeflowDriver) -> void: driver_finisher_ready.emit(x))
	d.out.connect(_on_driver_out)
	d.may_attack = false  # the slots decide (next physics frame)
	if over or (player and player.is_defeated()):
		d.stand_down()
	driver_added.emit(d)
	drivers_left_changed.emit(drivers_left())
	d.warning_started.connect(func(x: FreeflowDriver) -> void: warning_started.emit(x))
	d.warning_ended.connect(func(x: FreeflowDriver) -> void: warning_ended.emit(x))
	d.attack_missed.connect(func(_x: FreeflowDriver) -> void: stats.attacks_dodged += 1)


## The driver Player 1 attacks: the one closest to the stick direction within
## the target cone and lunge range; with no stick, the current target if still
## in range, else the nearest. Null if nobody is within range.
func pick_target(p: Node3D, stick_dir: Vector3, current: Node3D) -> FreeflowDriver:
	var best: FreeflowDriver = null
	var best_score := INF
	var have_dir := stick_dir.length() > 0.2
	for d in drivers:
		if not d.can_be_targeted():
			continue
		var to := d.global_position - p.global_position
		to.y = 0.0
		var dist := to.length()
		if dist > _lunge_range:
			continue
		var score := dist
		if have_dir:
			var angle := absf(stick_dir.normalized().signed_angle_to(to.normalized(), Vector3.UP)) if dist > 0.01 else 0.0
			if angle > _cone:
				continue
			score = angle * 3.0 + dist * 0.2  # direction matters most
		elif d == current:
			score -= 1.0  # stick with the same driver
		if score < best_score:
			best_score = score
			best = d
	return best


## The driver whose warning icon is showing (nearest if several), or null.
func counterable_driver(p: Node3D) -> FreeflowDriver:
	var best: FreeflowDriver = null
	var best_dist := INF
	for d in drivers:
		if d.is_counterable():
			var dist := d.global_position.distance_to(p.global_position)
			if dist < best_dist:
				best_dist = dist
				best = d
	return best


## Drivers still in the fight (not yet put out by a finisher). One left =
## the "last driver" rule. (The "Drivers left" counter comes in Milestone 6.)
func drivers_left() -> int:
	return drivers.size() + incoming


func _physics_process(delta: float) -> void:
	_update_slots(delta)


## Keeps at most `max_attackers` drivers attacking. A slot left by an attacker
## (down, out, calling) is refilled after the replacement delay, by the
## nearest circling driver who can attack.
func _update_slots(delta: float) -> void:
	for i in range(_slot_cooldowns.size() - 1, -1, -1):
		_slot_cooldowns[i] -= delta
		if _slot_cooldowns[i] <= 0.0:
			_slot_cooldowns.remove_at(i)
	for d in attackers.duplicate():
		if not drivers.has(d) or not d.can_take_slot():
			attackers.erase(d)
			_slot_cooldowns.append(_replacement_delay)
	while attackers.size() + _slot_cooldowns.size() < _max_attackers:
		var best: FreeflowDriver = null
		var best_dist := INF
		for d in drivers:
			if attackers.has(d) or not d.can_take_slot():
				continue
			var dist := d.global_position.distance_to(player.global_position) if player else 0.0
			if dist < best_dist:
				best_dist = dist
				best = d
		if best == null:
			break
		attackers.append(best)
	for d in drivers:
		d.may_attack = attackers.has(d)


## The nearest driver who is on his feet (falls back to anyone if all are down).
func nearest_driver(at: Vector3) -> FreeflowDriver:
	var best: FreeflowDriver = null
	var best_dist := INF
	for d in drivers:
		if d.is_down():
			continue
		var dist := d.global_position.distance_to(at)
		if dist < best_dist:
			best_dist = dist
			best = d
	if best == null and not drivers.is_empty():
		return drivers[0]
	return best


## Drivers within `radius` of Player 1 (the camera pulls back for a crowd).
func drivers_near(radius: float) -> int:
	var n := 0
	for d in drivers:
		if d.global_position.distance_to(player.global_position) <= radius:
			n += 1
	return n
