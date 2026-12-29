extends "base.gd"
func _initialize() -> void:
	await process_frame; await process_frame
	load("res://scripts/draft28/d28_checkpoint.gd").file = "user://checkpoint_test_f%d.cfg" % OS.get_process_id()
	load("res://scripts/draft29/d29_save.gd").file = "user://gauhati_test_f%d.cfg" % OS.get_process_id()
	await boot("res://scenes/island.tscn")
	var s = current_scene; var w = s.walk; var watch = s.watch
	var T = load("res://scripts/draft22/d22_tokens.gd")
	print("T28 boxes %d worth %d red %d, ids %d" % [s.treasure.boxes.size(), s.treasure.total(), s.treasure.boxes.filter(func(b): return b["red"]).size(), load("res://scripts/draft24/d24_treasure.gd").all_ids().size()])
	watch.blind = true
	print("T28 katana before buying: owned %s, poor press %s" % [watch.katana._has, s.robotics.press("katana")])
	T.add(12000)
	await real(3); await pic("store")
	print("T28 bought %s tokens left %d has %s again %s" % [s.robotics.press("katana"), T.total(), watch.katana._has, s.robotics.press("katana")])
	await real(3); await pic("store2"); s.robotics.close()
	var red = s.treasure.boxes.filter(func(b): return b["red"])[0]
	w.put(red["at"] + Vector3(1.2, 0, 0.6), 0.0); await secs(0.5); w.yaw = atan2(1.2, 0.6); await secs(0.6); await pic("redbox")
	var was = T.total(); await s.treasure.open(red); print("T28 red box gave %d" % (T.total() - was))
	watch.take.press(); await secs(0.25); await pic("kat_air"); await secs(1.0); print("T28 air slash busy %s" % w.busy)
	var ey := Camera3D.new(); watch.add_child(ey); ey.fov = 30; var show_ := MeshInstance3D.new(); show_.mesh = load("res://scripts/draft28/d28_katana.gd").mesh(); watch.add_child(show_)
	show_.position = w.at + Vector3(0, 2.6, 0); ey.position = show_.position + Vector3(1.9, 0.25, 0.35); ey.look_at(watch.to_global(show_.position + Vector3(0, 0, 0.33))); ey.make_current(); w.ui.visible = false; await real(3); await pic("katana_close"); ey.position = w.at + Vector3(-2.4, 1.3, 0.6); ey.look_at(watch.to_global(w.at + Vector3.UP)); ey.fov = 50; await real(3); await pic("katana_hip"); w.ui.visible = true; w.cam.make_current(); show_.queue_free()
	watch.katana.change(); await secs(0.3); await pic("kat_off"); print("T28 off: %s, red says %s" % [watch.katana.equipped, watch.take._text.text]); watch.katana.change(); await secs(0.3)
	var hows := ["half", "arms", "legs"]; var n := 0
	for g in watch.guards.duplicate():
		if n >= 3: break
		if not g.alive() or g.held or g.level != 0 or g.position.y > 0.5: continue
		var at := Vector3.INF
		for d in 8:
			var q: Vector3 = g.position + Vector3(0, 0, 4.0).rotated(Vector3.UP, d * TAU / 8)
			if w._fits(q) and w._floor(q, 0.4, 0.4) > -INF and w._ray(q + Vector3.UP * 0.5, g.position + Vector3.UP * 0.5).is_empty(): at = q; break
		if at == Vector3.INF: continue
		var to: Vector3 = g.position - at
		w.put(at, atan2(-to.x, -to.z)); await secs(0.6)
		if n == 0: await pic("kat_button")
		watch.katana.force = hows[n]
		print("T28 slash %s: button %s target %s" % [hows[n], watch.take._text.text, watch.katana.target])
		watch.take.press()
		var eye := Camera3D.new(); watch.add_child(eye); var ax: Vector3 = to.normalized().cross(Vector3.UP); eye.position = g.position + ax * 2.6 + Vector3.UP * 1.5; eye.look_at(watch.to_global(g.position + Vector3.UP * 0.8)); eye.environment = w.cam.environment
		var lamp := OmniLight3D.new(); eye.add_child(lamp); lamp.omni_range = 6.0
		for i in 70:
			await process_frame
			if i in [8, 14, 18, 24, 32, 44, 66]:
				await pic("kat_%s_%02d" % [hows[n], i]); eye.make_current(); await pic("eye_%s_%02d" % [hows[n], i]); w.cam.make_current()
		await secs(1.2); await pic("kat_%s_end" % hows[n])
		print("T28   dead %s busy %s speed %.2f counts %s pistol %s" % [not g.alive(), w.busy, Engine.time_scale, watch.katana.counts, watch.pistol._gun.visible if watch.pistol._gun else "none"])
		if n == 2: g.reset(); await secs(0.3); print("T28   whole again: rig %s alive %s" % [g.rig != null, g.alive()])
		n += 1
	print("T28 gore pops ", root.get_node("AudioCues").popped, " hints ", root.get_node("AudioCues").pinged)
	quit()
