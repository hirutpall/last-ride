class_name D5Joins
extends Node
## NPCs joining the fight (GDD "How NPCs join against Player 1", "How NPCs
## join Player 1's side"). Only the five NPCs from the autos can join; each
## one who joins is replaced by a walk-in bystander (D5Crowd).
##  - Hit by mistake: Player 1 hits an NPC who is pulling a driver away
##    (D5Pulling) -> he joins against Player 1.
##  - Random join: once at least random_join_after_finishers drivers have
##    faced finishers, every random_join_every seconds a standing NPC joins
##    against Player 1 with random_join_chance.
##  - Allies: the first time two or more NPCs fight against Player 1, with
##    ally_first_chance one NPC joins his side, and then with
##    ally_second_chance one more.
## A hostile NPC becomes a D5Enemy in the fight (shares the slots); an ally
## a D5Ally (blue glow). Numbers: [d5_npc].
## Milestone 9, the backup call: the first NPC to join against Player 1
## stands still and calls for [d5_backup] call_time seconds (warning ring
## over his head). Hit him in time: the call fails and he fights on. Not
## hit: another NPC joins against Player 1 at once. Only once a fight.

signal npc_joined(fighter: Node3D, side: String)
## The first NPC to join against Player 1 (Milestone 9: the backup call).
signal first_hostile(enemy: Node3D)
## Milestone 9: the backup call (for the audio: npc_call, npc_call_fail,
## npc_call_success).
signal backup_call_started(enemy: Node3D)
signal backup_call_ended(enemy: Node3D, success: bool)

var fight: D4Fight
var crowd: D5Crowd
var glow: D5Glow
var hostiles: Array = []
var allies: Array = []
var finishers := 0
## For tests.
var ally_rolled := false
var random_rolls := 0
## Milestone 9: "" (no call yet), "calling", "failed" or "success".
var backup_result := ""
## Draft 6: stand everyone down when the last driver is out.
var stand_down_on_last_driver := false
var stood_down := false

var _random_left := 0.0
var _count := 0
## Draft 7: seconds every enemy has been down (D5Joins._check_all_down); for
## tests, how many joined that way.
var _all_down := 0.0
var all_down_joins := 0


func watch(f: D4Fight, c: D5Crowd, pulling: D5Pulling, g: D5Glow) -> void:
	fight = f
	crowd = c
	glow = g
	pulling.npc_hit_by_mistake.connect(func(n: Node3D) -> void:
		if n.original:
			join_hostile(n))
	f.finisher_landed.connect(func(_d: Node3D) -> void: finishers += 1)
	# Draft 6: the last driver's finisher ends the fight: hostile NPCs and
	# allies stand down at once (the police are on their way).
	f.driver_out.connect(func(_d: Node3D) -> void:
		if f.drivers_left() == 0 and stand_down_on_last_driver:
			stand_down())
	_random_left = _f("random_join_every")
	if f.brain is D5Brain:
		(f.brain as D5Brain).allies = allies


func _f(key: String) -> float:
	return float(Config.value("d5_npc", key))


## Hostile NPCs still fighting.
func hostiles_fighting() -> Array:
	return hostiles.filter(func(e) -> bool: return is_instance_valid(e) and not e.out)


func allies_fighting() -> Array:
	return allies.filter(func(a) -> bool: return is_instance_valid(a) and not a.out)


## A bystander NPC who could join now (an original, standing or walking;
## with `busy`, one dragging a body too).
func candidates(busy := false) -> Array:
	return crowd.bystanders.filter(func(n: D5Npc) -> bool:
		return n.original and (n.mind == D5Npc.Mind.STANDING or n.mind == D5Npc.Mind.WALKING \
				or (busy and n.mind == D5Npc.Mind.PULLING)))


func _physics_process(delta: float) -> void:
	if stood_down:
		return
	if fight == null or fight.over:
		return
	_check_all_down(delta)  # Draft 7
	if finishers >= int(_f("random_join_after_finishers")):
		_random_left -= delta
		if _random_left <= 0.0:
			_random_left = _f("random_join_every")
			random_rolls += 1
			var pool := candidates()
			if not pool.is_empty() and randf() < _f("random_join_chance"):
				join_hostile(pool.pick_random())


## `n` joins against Player 1: he becomes a hostile fighter where he stands.
func join_hostile(n: D5Npc) -> D5Enemy:
	if not _take(n):
		return null
	_count += 1
	var e := D5Enemy.new()
	e.setup_npc("N%d" % _count, n.look)
	e.position = n.global_position
	e.rotation.y = n.rotation.y
	n.queue_free()
	fight.add_driver(e)
	hostiles.append(e)
	npc_joined.emit(e, "hostile")
	if hostiles.size() == 1:
		first_hostile.emit(e)
		start_backup_call(e)
	_roll_allies()
	return e


## `n` joins Player 1's side: an ally with a blue glow.
func join_ally(n: D5Npc) -> D5Ally:
	if not _take(n):
		return null
	_count += 1
	var a := D5Ally.new()
	a.setup(fight, "N%d" % _count, n.look)
	a.name = "Ally%d" % _count
	fight.add_child(a)
	a.global_position = n.global_position
	a.rotation.y = n.rotation.y
	n.queue_free()
	allies.append(a)
	if glow:
		glow.set_glow(a, "blue")
		a.knocked_out.connect(func(x: D5Ally) -> void: glow.set_glow(x, ""))
	npc_joined.emit(a, "ally")
	return a


## Takes `n` out of the crowd (a replacement walks in). Only originals.
func _take(n: D5Npc) -> bool:
	if n == null or not is_instance_valid(n) or not n.original or not crowd.bystanders.has(n):
		return false
	crowd.take_from_bystanders(n)
	crowd.everyone.erase(n)
	return true


## The first time two or more fight against Player 1: 80% that one NPC
## joins his side, then 40% that another does.
func _roll_allies() -> void:
	if ally_rolled or hostiles_fighting().size() < 2:
		return
	ally_rolled = true
	if randf() >= _f("ally_first_chance"):
		return
	var pool := candidates()
	if pool.is_empty():
		return
	join_ally(pool.pick_random())
	if randf() >= _f("ally_second_chance"):
		return
	pool = candidates()
	if not pool.is_empty():
		join_ally(pool.pick_random())


## Milestone 9: `e` makes the backup call (the first hostile NPC; the
## arena's debug key can force one too).
func start_backup_call(e: D5Enemy) -> void:
	if e == null or not is_instance_valid(e) or e.out or e.calling_backup:
		return
	backup_result = "calling"
	if not e.backup_call_ended.is_connected(_on_backup_ended):
		e.backup_call_ended.connect(_on_backup_ended)
	e.start_backup_call(float(Config.value("d5_backup", "call_time")))
	backup_call_started.emit(e)


func _on_backup_ended(e: Node3D, success: bool) -> void:
	backup_result = "success" if success else "failed"
	backup_call_ended.emit(e, success)
	if success and not fight.over:
		# Another NPC joins at once (one busy dragging a body drops it).
		var pool := candidates()
		if pool.is_empty():
			pool = candidates(true)
		if not pool.is_empty():
			join_hostile(pool.pick_random())


## Draft 6: the fight is ending: no more waves, no joins, and (designer
## change) every active NPC still standing, hostile or ally, flees: runs
## away from Player 1 and is gone once he is [d5_npc] flee_distance out.

func stand_down() -> void:
	stood_down = true
	if fight.brain is D5Brain:
		(fight.brain as D5Brain).held = true
	for e in hostiles_fighting():
		if e.calling_backup:
			e._end_backup_call(false)
		e.flee()
	for a in allies_fighting():
		a.flee()


## Draft 7 designer change: every enemy is down (knocked down, being dragged)
## while the fight goes on (a driver not yet out) and no finisher plays:
## Player 1 would have nothing to do, so after [d7_joins] all_down_wait
## seconds a bystander NPC joins against him at once (a standing one first,
## else one dragging a body), whatever the finisher count.
func _check_all_down(delta: float) -> void:
	if not bool(Config.value("d7_joins", "enabled")) or fight.finisher_running or fight.drivers_left() == 0:
		_all_down = 0.0
		return
	var present := fight.drivers.filter(func(d: Node3D) -> bool:
		return is_instance_valid(d) and not d.out and not d.get("fleeing"))
	if present.is_empty() or not present.all(func(d: Node3D) -> bool: return d.is_down()):
		_all_down = 0.0
		return
	_all_down += delta
	if _all_down < float(Config.value("d7_joins", "all_down_wait")):
		return
	var pool := candidates()
	if pool.is_empty():
		pool = candidates(true)
	if pool.is_empty():
		return  # nobody left to join
	_all_down = 0.0
	var n: D5Npc = pool[0]
	var best := INF
	for c: D5Npc in pool:
		var dist := D4Player.flat_distance(c.global_position, fight.player.global_position)
		if dist < best:
			best = dist
			n = c
	var who := String(n.name)
	if join_hostile(n):
		all_down_joins += 1
		print("[D5Joins] every enemy down: %s joins against Player 1 (d5_joins.gd _check_all_down; [d7_joins])" % who)
