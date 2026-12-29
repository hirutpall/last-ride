extends "base.gd"
## Draft 36: a rebel is hit on the island: down on his knee, HELP, Player 1 lifts him up. Word: off = without D36Runner
func _initialize() -> void:
	await boot("res://scenes/island.tscn")
	if "off" in OS.get_cmdline_user_args(): C.override("d36_runners", "enabled", false)
	var s = current_scene; var w = s.walk
	s.watch.blind = true
	w.put(Vector3(-46, 0, -6), 0.0); await secs(0.4)
	for i in 2: s.crew.join(s.quests.rebels[i])
	await secs(4.0)
	var d = s.crew.get_node("Downed"); var m = s.crew.mates[0]
	for k in 40:
		if not m._copying: break
		await secs(0.1)
	d.down(m)
	for k in 4:
		await secs(0.25)
		print("TD %s who %s scripted %s clip %s at %s" % [k, d.who, m.scripted, m.rig.current(), m.position])
	w.put(m.position + Vector3(1.3, 0, 0), PI / 2); await secs(0.5)
	print("TD near %s offer %s" % [d.near(), w._find_action().get("text", "")])
	if d.near(): await d.revive()
	await secs(3.0)
	print("TD after: who %s scripted %s, busy %s, from him %.1f" % [d.who, m.scripted, w.busy, m.position.distance_to(w.at)])
	quit()
