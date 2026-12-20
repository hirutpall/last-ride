class_name D5Crowd
extends Node3D
## The NPCs and bystanders (GDD "Fight start, NPC arrival and the five
## bystanders"):
##  - each of the five reinforcement autos brings one NPC besides its
##    driver. He gets out next to the driver and walks to a spot near the
##    fight as a bystander (arrive_from_autos, on D4Reinforcements.arrived);
##  - from then on there are always five bystanders. When one leaves them
##    (an NPC joins a side: Milestone 8; for now the arena's 5 key), a
##    replacement bystander walks in from the road or the nearby shops.
##    Replacements never join; only the five NPCs from the autos can;
##  - Draft 6: bystanders wait at fixed spots at the road edge or beside the
##    parked autos (no circling) and play random idles. An NPC who joins
##    leaves his spot and runs into the fight (D5Joins); his spot is free
##    for the replacement.
## Numbers: [d5_crowd].

signal npc_arrived(npc: D5Npc)
signal replacement_called(npc: D5Npc)

var fight: D4Fight
## The road (for the walk-ins): a point on it and its direction.
var road_point := Vector3(0, 0, -12)
var road_direction := Vector3.RIGHT
## Things to keep the spots off (the parked autos).
var obstacles: Array = []
## Everyone, the five from the autos, and the bystanders now.
var everyone: Array = []
var originals: Array = []
var bystanders: Array = []
var replacements := 0
## Draft 14 ([arrivals]): NPCs still on their way (in the cars). The top-up to
## five bystanders leaves room for them.
var expected_later := 0
var _looks := 0
## Draft 6: the waiting spots, and who has each one (spot index -> NPC).
var spots: Array[Vector3] = []
var taken := {}


func begin(f: D4Fight, on_road: Vector3, along: Vector3) -> void:
	fight = f
	road_point = Vector3(on_road.x, 0.0, on_road.z)
	road_direction = Vector3(along.x, 0.0, along.z).normalized()
	fight_centre = Vector3(f.player.global_position.x, 0.0, f.player.global_position.z)  # Draft 7 layout


## The autos have parked: one NPC gets out of each, beside its driver.
func arrive_from_autos(autos: Array) -> void:
	if not originals.is_empty():
		return
	obstacles = autos.duplicate()
	_make_spots()
	for auto: Node3D in autos:
		var to_fight := fight.player.global_position - auto.global_position
		to_fight.y = 0.0
		var side := auto.global_transform.basis.x
		if side.dot(to_fight) < 0.0:
			side = -side
		var along := auto.global_transform.basis.z
		var n := _add(true, auto.global_position + side * 1.3 + along * float(Config.value("d5_crowd", "out_beside_driver")))
		_take_spot(n, auto.global_position + side * float(Config.value("d5_crowd", "beside_auto")))


## DEBUG (no autos): the five NPCs walk in from the road.
func walk_in_five() -> void:
	if not originals.is_empty():
		return
	_make_spots()
	for i in 5:
		var n := _add(true, _walk_in_point())
		_take_spot(n, n.global_position)


func _add(original: bool, at: Vector3) -> D5Npc:
	var n := D5Npc.new()
	n.crowd = self
	n.original = original
	n.setup(_looks)
	_looks += 1
	n.label = ("NPC %d" % (originals.size() + 1)) if original else ("Bystander %d" % (replacements + 1))
	n.name = n.label.replace(" ", "")
	add_child(n)
	n.global_position = Vector3(at.x, 0.0, at.z)
	everyone.append(n)
	bystanders.append(n)
	if original:
		originals.append(n)
		npc_arrived.emit(n)
	return n


## An NPC leaves the bystanders (he joins a side). A replacement walks in.
func take_from_bystanders(n: D5Npc) -> void:
	if not bystanders.has(n) or not n.original:
		return
	bystanders.erase(n)
	_free_spot(n)
	n.join()
	_top_up()


## Keeps five bystanders once the NPCs have arrived.
func _top_up() -> void:
	if originals.is_empty():
		return
	var want := int(Config.value("d5_crowd", "bystanders")) - expected_later
	while bystanders.size() < want:
		replacements += 1
		var r := _add(false, _walk_in_point())
		_take_spot(r, r.global_position)
		replacement_called.emit(r)


## Where a walk-in starts: far along the road (either way) or from the
## shops on the far side of the fight, walk_in_distance metres out.
func _walk_in_point() -> Vector3:
	var p := fight.player.global_position
	var far := float(Config.value("d5_crowd", "walk_in_distance"))
	var away := road_direction.cross(Vector3.UP)
	if away.dot(p - road_point) < 0.0:
		away = -away
	match randi() % 3:
		0:
			var on_road := road_point + road_direction * ((p - road_point).dot(road_direction) + far)
			return on_road
		1:
			var on_road := road_point + road_direction * ((p - road_point).dot(road_direction) - far)
			return on_road
		_:
			return p + away * far + road_direction * randf_range(-far * 0.5, far * 0.5)


## Back to his own waiting spot (after a drag): he keeps it.
func respot(n: D5Npc) -> void:
	if not taken.values().has(n):
		_take_spot(n, n.global_position)


## The waiting spots (Draft 6), made once:
##  - beside each parked auto, beside_auto metres out on the fight's side;
##  - along the road edge on the fight's side, road_edge_side metres from
##    the road's centre line, every road_edge_spacing metres within
##    road_edge_range of the fight, kept auto_clearance from the autos.
## Spots within keep_clear of Player 1 are skipped when one is handed out.
func _make_spots() -> void:
	spots.clear()
	taken.clear()
	if bool(Config.value("d7_layout", "enabled")):
		_d7_make_spots()
		return
	var p := fight.player.global_position
	var away := road_direction.cross(Vector3.UP)
	if away.dot(p - road_point) < 0.0:
		away = -away
	for auto: Node3D in obstacles:
		if is_instance_valid(auto):
			var at := auto.global_position + away * float(Config.value("d5_crowd", "beside_auto"))
			spots.append(Vector3(at.x, 0.0, at.z))
	var side := float(Config.value("d5_crowd", "road_edge_side"))
	var step := float(Config.value("d5_crowd", "road_edge_spacing"))
	var reach := float(Config.value("d5_crowd", "road_edge_range"))
	var clear := float(Config.value("d5_crowd", "auto_clearance"))
	var level := (p - road_point).dot(road_direction)
	var k := -reach
	while k <= reach + 0.001:
		var at := road_point + road_direction * (level + k) + away * side
		at.y = 0.0
		var ok := true
		for s: Vector3 in spots:
			if Vector2(s.x - at.x, s.z - at.z).length() < float(Config.value("d5_crowd", "spot_gap")):
				ok = false
		for auto: Node3D in obstacles:
			if is_instance_valid(auto) and Vector2(auto.global_position.x - at.x, auto.global_position.z - at.z).length() < clear:
				ok = false
		if ok:
			spots.append(at)
		k += step


## Gives `n` the free spot nearest `near` (not too close to Player 1).
func _take_spot(n: D5Npc, near: Vector3) -> void:
	if spots.is_empty():
		_make_spots()
	_free_spot(n)
	var p := fight.player.global_position
	var keep := float(Config.value("d5_crowd", "keep_clear"))
	var best := -1
	for pass_ in 2:
		for i in spots.size():
			if taken.has(i):
				continue
			if pass_ == 0 and Vector2(spots[i].x - p.x, spots[i].z - p.z).length() < keep:
				continue
			if best < 0 or spots[i].distance_to(near) < spots[best].distance_to(near):
				best = i
		if best >= 0:
			break
	if best < 0:
		n.home = Vector3(near.x, 0.0, near.z)  # no spot left: where he is
		return
	taken[best] = n
	n.home = spots[best]


func _free_spot(n: D5Npc) -> void:
	for i in taken.keys():
		if taken[i] == n:
			taken.erase(i)


## Draft 7 designer change ([d7_layout]): where the fight began (the centre
## of the bystander and body rings).
var fight_centre := Vector3.ZERO


## Draft 7 designer change ([d7_layout]): auto_spots spots beside the autos
## nearest the fight (on their far side, away from it), then a ring of spots
## crowd_radius metres round the fight's centre, crowd_spacing metres apart,
## none nearer the road's centre line than road_clear, none at an auto.
func _d7_make_spots() -> void:
	var lay := func(k: String) -> float: return float(Config.value("d7_layout", k))
	var away := road_direction.cross(Vector3.UP)
	if away.dot(fight_centre - road_point) < 0.0:
		away = -away
	var near_autos: Array = obstacles.filter(func(a: Node3D) -> bool: return is_instance_valid(a))
	near_autos.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(fight_centre) < b.global_position.distance_to(fight_centre))
	for i in mini(int(lay.call("auto_spots")), near_autos.size()):
		var at: Vector3 = (near_autos[i] as Node3D).global_position - away * float(Config.value("d5_crowd", "beside_auto"))
		spots.append(Vector3(at.x, 0.0, at.z))
	var radius: float = lay.call("crowd_radius")
	var step := 2.0 * asin(clampf(lay.call("crowd_spacing") / (2.0 * radius), 0.0, 1.0))
	var clear := float(Config.value("d5_crowd", "auto_clearance"))
	var a := 0.0
	while a < TAU - step * 0.5:
		var at := fight_centre + Vector3(cos(a), 0.0, sin(a)) * radius
		a += step
		if (at - road_point).dot(away) < lay.call("road_clear"):
			continue
		if obstacles.any(func(o: Node3D) -> bool: return is_instance_valid(o) and Vector2(o.global_position.x - at.x, o.global_position.z - at.z).length() < clear):
			continue
		spots.append(at)
	print("[D5Crowd] layout: %d spots (%d by the autos, ring %.0f m, %.1f m apart) (d5_crowd.gd _d7_make_spots; [d7_layout])" % [spots.size(), mini(int(lay.call("auto_spots")), near_autos.size()), radius, lay.call("crowd_spacing")])


## Draft 14 ([arrivals]): one more of the original NPCs gets out of `vehicle`
## (a car that came later) and walks to a bystander spot, like the ones
## from the autos.
func arrive_one_from(vehicle: Node3D) -> void:
	expected_later = maxi(expected_later - 1, 0)
	if spots.is_empty():
		_make_spots()
	var to_fight := fight.player.global_position - vehicle.global_position
	to_fight.y = 0.0
	var side := vehicle.global_transform.basis.x
	if side.dot(to_fight) < 0.0:
		side = -side
	var n := _add(true, vehicle.global_position + side * 1.4)
	_take_spot(n, fight_centre)
	_top_up()
