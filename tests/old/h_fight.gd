extends "base.gd"
func _initialize(): go()
func go():
	await process_frame; await process_frame
	var me := OS.get_process_id(); var A = root.get_node("AudioCues")
	for q in [["28/d28_checkpoint", "checkpoint"], ["29/d29_save", "gauhati"], ["17/d17_finisher_bag", "finishers"], ["22/d22_tokens", "tokens"], ["22/d22_first", "techniques"], ["24/d24_save", "island"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], me]
	load("res://scripts/draft18/d18_age.gd")._known = "adult"
	change_scene_to_file("res://scenes/test/%s.tscn" % OS.get_cmdline_user_args()[0])
	for i in 400:
		await process_frame
		var r0 = current_scene.get("roof") if current_scene else null
		if r0 and r0.session and r0.session.fight.drivers.size() > 0 and i > 200: break
	var S = current_scene; var f = S.get("fight") if S.get("fight") else S.roof.session.fight; var W = S.get("weapon") if S.get("weapon") else S.roof.session.weapon
	var G = root.find_children("Groans", "Node", true, false); print("T28 groan nodes ", G.size(), " drivers ", f.drivers.size()); G = G[0]
	f.player.max_health = 1e6; f.player.set_health(1e6)
	for i in 60 * 12:
		if not f.player.locked and f.player.state == 0: break
		await physics_frame
	await secs(1.0); print("T28 player state ", f.player.state, " locked ", f.player.locked, " finisher ", f.finisher_running, " in his hands ", W.kind if W else "")
	# 1. knock three down, long enough
	var men = f.drivers.filter(func(d): return not d.out).slice(0, 3); var t := 0.0; var log_ := []; var was := 0
	for d in men: d.knock_down(9.0, 1.0)
	var n0: int = G.played
	while t < 13.0:
		await physics_frame; t += 1.0 / 60; f.player.set_health(1e6)
		if G.played != was: was = G.played; log_.append(snappedf(t, .1))
		for i in G._voices.size():
			if G._voices[i].playing and not (is_instance_valid(G._whose[i]) and G._whose[i].state == 4 or G.lies(G._whose[i])): await process_frame; if G._voices[i].playing and not G.lies(G._whose[i]): print("T28 GROANS THOUGH NOT DOWN")
	print("T28 groans at s ", log_, "  most at once ", G.most_at_once, "  still sounding after they got up ", G._voices.filter(func(v): return v.playing).size(), " lying ", men.map(func(d): return G.lies(d)))
	# 2. dies: silence at once
	men = f.drivers.filter(func(d): return is_instance_valid(d) and not d.out and d.state != 4).slice(0, 1)
	if men.size():
		var d = men[0]; d.knock_down(20.0, 1.0); t = 0
		while not G._whose.has(d) and t < 8: await physics_frame; t += 1.0 / 60
		print("T28 one groans again ", G._whose.has(d)); d.put_out(); await process_frame; await process_frame
		print("T28 after his death groaning ", G._whose.has(d))
	# 3. finisher: hush
	f.finisher_started.emit(f.drivers[0]); print("T28 sounding at a finisher ", G._voices.filter(func(v): return v.playing).size())
	# 4. the machete
	if W == null: print("T28 no weapon")
	else:
		if W.has_method("take_blade"): W.take_blade()
		await secs(2.0); var th = root.find_children("*", "Node3D", true, false).filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("d20_throw.gd"))
		if th.is_empty(): print("T28 no throw here")
		else:
			th = th[0]; var k := 0
			while not th.ready_now() and k < 600: k += 1; f.player.set_health(1e6); await physics_frame
			A.heard.erase("blade_throw"); A.heard.erase("blade_catch"); var done: bool = th.throw(); var last := ""; t = 0
			while t < 8.0:
				await physics_frame; t += 1.0 / 60; f.player.set_health(1e6)
				var now := "%s spin %s" % [th._phase, A.is_playing("blade_spin")]
				if now != last: print("T28   %.2f s: %s" % [t, now]); last = now
				if th._phase == "" and t > 1.0: break
			print("T28 thrown ", done, " kind ", W.kind, " wait ", th.wait, " locked ", f.player.locked, " state ", f.player.state, " ", th.counts, " throw sound ", A.heard.get("blade_throw", 0), " catch sound ", A.heard.get("blade_catch", 0))
	print("T28 steps in the fight ", load("res://scripts/draft34/d34_steps.gd").played)
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, me]))
	quit()
