class_name D5Spacing
extends Node
## Draft 6 (designer change): attackers spread out round Player 1 instead of
## bunching up. When a group starts attacking, the spots are fixed from the
## way Player 1 faces at that moment: [d6_spacing] spots, in degrees from his
## front (0 in front, then about 75 left and right, then back-left,
## back-right, behind). Each attacker who comes in takes the free spot
## nearest to where he is, keeps it while he attacks (closing in and
## swinging), and gives it back when he stops. With three attackers: one in
## front, one to the left, one to the right. More attackers than spots go
## straight in (Draft 4). Attacks on an ally take no spot.
##
##   var spacing := D5Spacing.new()
##   add_child(spacing)
##   spacing.watch(fight)

var fight: D4Fight
## Who holds which spot: spot index -> driver.
var holders := {}
## The angle (radians, as D4Driver.formation_angle) of spot 0 for this group.
var anchor := 0.0


func watch(f: D4Fight) -> void:
	fight = f


## The angle round Player 1 of spot `i`.
func spot_angle(i: int) -> float:
	var spots: Array = Config.value("d6_spacing", "spots")
	return anchor + deg_to_rad(float(spots[i]))


func _physics_process(_delta: float) -> void:
	if fight == null or fight.over or fight.player == null:
		return
	# give back the spots of those who stopped attacking
	for i in holders.keys():
		var d = holders[i]
		if not _keeps(d):
			if is_instance_valid(d):
				d.attack_angle = NAN
			holders.erase(i)
	var p := fight.player
	for d in fight.drivers:
		if not is_instance_valid(d) or d.out or d.mind != D4Driver.Mind.ATTACKING \
				or d._ally_target_ok() or holders.values().has(d):
			continue
		if holders.is_empty():
			# a new group: spot 0 is straight in front of Player 1
			var front := -p.global_transform.basis.z
			anchor = atan2(front.z, front.x)
		var from_p: Vector3 = d.global_position - p.global_position
		var now := atan2(from_p.z, from_p.x)
		var best := -1
		var spots: Array = Config.value("d6_spacing", "spots")
		for i in spots.size():
			if holders.has(i):
				continue
			if best < 0 or absf(angle_difference(now, spot_angle(i))) \
					< absf(angle_difference(now, spot_angle(best))):
				best = i
		if best >= 0:
			holders[best] = d
			d.attack_angle = spot_angle(best)


## Still attacking Player 1 (closing in or swinging at him).
func _keeps(d) -> bool:
	return is_instance_valid(d) and not d.out and not d._ally_target_ok() \
			and (d.mind == D4Driver.Mind.ATTACKING or d.state == D4Driver.State.SWING)
