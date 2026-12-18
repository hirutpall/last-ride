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
##  - bystanders stand round the fight, spread out, and play random idles.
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
var _looks := 0


func begin(f: D4Fight, on_road: Vector3, along: Vector3) -> void:
	fight = f
	road_point = Vector3(on_road.x, 0.0, on_road.z)
	road_direction = Vector3(along.x, 0.0, along.z).normalized()


## The autos have parked: one NPC gets out of each, beside its driver.
func arrive_from_autos(autos: Array) -> void:
	if not originals.is_empty():
		return
	obstacles = autos.duplicate()
	for auto: Node3D in autos:
		var to_fight := fight.player.global_position - auto.global_position
		to_fight.y = 0.0
		var side := auto.global_transform.basis.x
		if side.dot(to_fight) < 0.0:
			side = -side
		var along := auto.global_transform.basis.z
		_add(true, auto.global_position + side * 1.3 + along * float(Config.value("d5_crowd", "out_beside_driver")))


## DEBUG (no autos): the five NPCs walk in from the road.
func walk_in_five() -> void:
	if not originals.is_empty():
		return
	for i in 5:
		_add(true, _walk_in_point())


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
	var from_p := at - fight.player.global_position
	n.angle = _free_angle(atan2(from_p.z, from_p.x), n)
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
	n.join()
	var p := fight.player.global_position
	var from_p := n.global_position - p
	n.angle = atan2(from_p.z, from_p.x)
	_top_up()


## Keeps five bystanders once the NPCs have arrived.
func _top_up() -> void:
	if originals.is_empty():
		return
	var want := int(Config.value("d5_crowd", "bystanders"))
	while bystanders.size() < want:
		replacements += 1
		var r := _add(false, _walk_in_point())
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


## A new spot for `n` (Player 1 came too close): the free angle nearest
## to the side away from him.
func respot(n: D5Npc) -> void:
	var from_p := n.global_position - fight.player.global_position
	n.angle = _free_angle(atan2(from_p.z, from_p.x), n)


## The angle nearest `want` that keeps min_gap from the other bystanders'
## spots and keeps the spot clear of the parked autos.
func _free_angle(want: float, n: D5Npc) -> float:
	var gap := float(Config.value("d5_crowd", "min_gap"))
	var r := float(Config.value("d5_crowd", "stand_distance"))
	var clear := float(Config.value("d5_crowd", "auto_clearance"))
	var p := fight.player.global_position
	for step in 24:
		var tries: Array = [want] if step == 0 else [want + step * 0.13, want - step * 0.13]
		for a: float in tries:
			var ok := true
			for o: D5Npc in bystanders:
				if o != n and absf(angle_difference(o.angle, a)) < gap:
					ok = false
			var at := Vector3(p.x + cos(a) * r, 0.0, p.z + sin(a) * r)
			for auto: Node3D in obstacles:
				if is_instance_valid(auto) and Vector2(auto.global_position.x - at.x, auto.global_position.z - at.z).length() < clear:
					ok = false
			if ok:
				return a
	return want
