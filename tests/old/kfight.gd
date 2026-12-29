extends "base.gd"
func _initialize() -> void:
	await boot("res://scenes/island.tscn")
	var s = current_scene; var w = s.walk; var watch = s.watch; var k = watch.katana
	load("res://scripts/draft24/d24_save.gd").put("katana", true); k.look_again()
	print("T28 worn %s takes %s" % [k.equipped, k.takes_over()])
	var g = watch.guards.filter(func(q): return q.alive() and q.has_meta("yard") and int(q.get_meta("yard")) >= 0)[0]
	w.put(g.position + g.ahead() * 6.0, 0.0); await secs(0.3)
	watch.spotted(g)
	for r in 40:
		await secs(0.5)
		if r == 2: await pic("kf_start")
		if watch.shootout == null: print("T28 over at ", r, " down ", watch.sniper._down); break
		watch.sniper._down = watch.sniper._down
		w.health = 1.0
		if r in [4, 12]:
			watch.pistol.aim(true); await secs(0.3); print("T28 aiming %s takes %s worn %s gun %s shoot button %s" % [watch.pistol.aiming, k.takes_over(), k.equipped, watch.pistol._gun.visible, watch.pistol._shoot.visible]); await pic("kf_aim"); watch.pistol.shoot(); await secs(0.4); watch.pistol.aim(false); await secs(0.2)
			print("T28 after aim: takes %s worn %s reload %s" % [k.takes_over(), k.equipped, load("res://scripts/draft22/d22_reload.gd").of(w.rig).on])
		var m = watch.shootout.men.filter(func(q): return is_instance_valid(q.g) and q.g.alive())
		if m.is_empty(): continue
		var t = m[0].g
		if k.target == null:
			for a in 12:
				var p: Vector3 = t.position + Vector3.FORWARD.rotated(Vector3.UP, a * 0.52) * 3.5
				if w._fits(p) and w._floor(p, 0.4, 0.4) > -INF and k._open(p, t.position): w.put(p, 0.0); var d = t.position - p; w.yaw = atan2(-d.x, -d.z); w.facing = d.normalized(); break
			await secs(0.15)
		var was = k.target
		watch.take.press(); await secs(0.15)
		if r in [3, 5]: await pic("kf_cut%d" % r)
		while w.busy and k.on: await process_frame
		print("T28 r%d worn %s takes %s target %s dead %s men %d" % [r, k.equipped, k.takes_over(), was != null, was != null and not was.alive(), watch.shootout.men.size() if watch.shootout else 0])
	quit()
