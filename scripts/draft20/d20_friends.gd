class_name D20Friends
extends Node
## Draft 20 step 3: the four friends of one rooftop fight. Every `look_every` seconds it
## gives each friend an enemy of his own, up to `busy` (4) at once, always leaving Player 1
## at least `for_player` standing enemies. A pair stays together until the enemy is ready
## for the finisher (Player 1 has it) or out. Made by D20RoofSession.start_roof.

var roof: D20Roof
var fight: D4Fight
var feel: D20Feel
var list: Array[D20Friend] = []
## For tests: most pairs at once.
var most := 0
var _left := 0.0
## Step 6: the duel; they stand back and look on.
var watching := false


static func on() -> bool:
	return Config.has_value("d20_friends", "enabled") and bool(Config.value("d20_friends", "enabled"))


func begin(r: D20Roof, s: D20RoofSession) -> void:
	name = "Friends"
	roof = r
	fight = s.fight
	feel = s.feel
	for i in roof.friends.size():
		var f := D20Friend.new()
		f.enter(self, roof, fight, roof.friends[i], i)
		list.append(f)
		s.joins.allies.append(f)  # (the finisher's shock, flying bodies: they count as people)
	if fight.brain is D5Brain:
		(fight.brain as D5Brain).allies = []  # Player 1's attackers stay with him


func sticks() -> int:
	return list.filter(func(f: D20Friend) -> bool: return f.armed()).size()


## Enemies who fight a friend now.
func pairs() -> int:
	return list.filter(func(f: D20Friend) -> bool: return f.foe != null).size()


func _physics_process(delta: float) -> void:
	for f in list:
		if f.foe and (not is_instance_valid(f.foe) or f.foe.out or f.foe.needs_finisher() or fight.over):
			_part(f)
	_left -= delta
	if watching or _left > 0.0 or fight.over or fight.finisher_running or not fight.brain.enabled:
		return
	_left = float(Config.value("d20_friends", "look_every"))
	var standing := fight.drivers.filter(func(d: Node3D) -> bool: return d is D20Enemy and not d.out)
	var may := mini(int(Config.value("d20_friends", "busy")), standing.size() - int(Config.value("d20_friends", "for_player")))
	var now := pairs()
	if now > maxi(may, 0):
		for f in list:
			if f.foe and not f.foe.is_down() and f.act != D20Friend.Act.HOLD:
				_part(f)
				break
		return
	for f in list:
		if now >= may:
			break
		if f.foe or f.on_knee():
			continue
		var e := _nearest_for(f, standing)
		if e == null:
			break
		f.foe = e
		e.set_foe(f)
		now += 1
	most = maxi(most, now)


func _part(f: D20Friend) -> void:
	if is_instance_valid(f.foe):
		f.foe.set_foe(null)
	f.foe = null


## The nearest one who is free: rather not somebody who is after Player 1 just now.
func _nearest_for(f: D20Friend, standing: Array) -> D20Enemy:
	var best: D20Enemy = null
	var least := INF
	for e: D20Enemy in standing:
		if e.foe or e.needs_finisher() or e.is_down() or e.is_attacking() or e.is_helping() or fight.player.target == e or fight.player.is_queued(e):
			continue
		var d := D4Player.flat_distance(e.global_position, f.global_position) + (6.0 if e.has_slot else 0.0)
		if d < least:
			least = d
			best = e
	return best


# --- what one sees of their blows (less than of Player 1's) -----------------------------------------------

func show_blow(e: D20Enemy, clip: String, with_stick: bool, met: bool) -> void:
	if feel == null or not is_instance_valid(feel):
		return
	if not met:
		feel._flash(e)
	if with_stick and bool(Config.value("d20_clash", "enabled")) and clip != "stick/kick":
		feel.clash(feel._where(e, clip, true), 0.5)


func show_block(f: D20Friend) -> void:
	if feel and is_instance_valid(feel) and bool(Config.value("d20_clash", "enabled")):
		feel.clash(f.stick.place().origin - f.global_basis.z * 0.12, 0.7)


## RETRY: their bodies back, without the blood.
func leave(blood: D6Blood) -> void:
	for f in list:
		if blood:
			for s: Variant in blood._stains.get(f, []):
				if is_instance_valid(s):
					s.queue_free()
		f.leave()
	list.clear()
	set_physics_process(false)
