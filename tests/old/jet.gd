extends "base.gd"
func _initialize() -> void:
	await boot("res://scenes/island.tscn")
	C.override("d28_jet", "trial_seconds", 7.0)
	var s = current_scene; var w = s.walk; var watch = s.watch; var j = s.jet
	watch.blind = true
	w.put(Vector3(132, 0, -7), PI / 2); await secs(0.4)
	for i in 2: s.crew.join(s.quests.rebels[i])
	print("T28 try pack %s, kind %s, trial %s" % [s.robotics.try_it("pack"), j.kind, j.trial])
	await secs(0.6); await pic("jet_foot")
	print("T28 can start %s; button at %s" % [j.can_start(), j._jet_b.position])
	j.press(); j.hold_up = true
	for i in 4: await secs(0.6); await pic("jet_up%d" % i)
	j.hold_up = false; j.stick = Vector2(0, -1)
	await secs(1.5); await pic("jet_fly")
	print("T28 flying state %s height %.1f left %.1f mates %s" % [j.state, w.at.y, j.trial_left, s.crew.mates.map(func(m): return snappedf(m.position.distance_to(w.at), 0.1))])
	j.hold_boost = true; await secs(2.0); await pic("jet_boost")
	print("T28 boost mates %s" % [s.crew.mates.map(func(m): return snappedf(m.position.distance_to(w.at), 0.1))])
	j.hold_boost = false; j.stick = Vector2.ZERO
	for i in 40:
		await secs(0.5)
		if j.kind == "" and j.state == 0: print("T28 trial over after about %.1f s more" % (i * 0.5)); break
	await secs(1.0); await pic("jet_over")
	print("T28 at the end kind '%s' state %s busy %s height %.2f mates %s, tried %s, again %s" % [j.kind, j.state, w.busy, w.at.y, s.crew.mates.map(func(m): return [snappedf(m.position.distance_to(w.at), 0.1), snappedf(m.position.y, 0.1)]), j.tried("pack"), s.robotics.try_it("pack")])
	await secs(4.0)      # (Draft 36: they come down on roofs)
	# a friend goes down on the island
	var d = s.crew.get_node("Downed"); d.down(s.crew.mates[0]); await secs(0.5)
	w.put(s.crew.mates[0].position + Vector3(1.3, 0, 0), PI / 2); await secs(0.5)
	print("T28 island downed %s near %s offer %s" % [d.who, d.near(), w._find_action().get("text", "")])
	quit()
