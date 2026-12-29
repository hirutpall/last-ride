extends "res://tests/old/base.gd"
## Draft 41: attacks on somebody on another roof: two slabs high over the island, a gap of 3.4 m between them. Every attack must bring
## Player 1 over and leave him standing; with a gap of 12 m or a wall there must be no button.
var bad := 0
var s; var w; var watch; var made: Array = []


func _initialize() -> void:
	if not "/.godot/quick_test/" in OS.get_user_data_dir().replace("\\", "/"):
		quit(3)
		return
	load("res://scripts/draft28/d28_checkpoint.gd").file = "user://t_gap_%d.cfg" % OS.get_process_id()
	await boot("res://scenes/island.tscn")
	s = current_scene; w = s.walk; watch = s.watch
	w.keyboard = false
	var gap = load("res://scripts/draft41/d41_gap.gd")
	for what: String in ["disarm", "katana", "pair", "power", "too far", "wall"]:
		var near: bool = what == "disarm"
		slabs(12.0 if what == "too far" else 1.7 if near else 3.4, what == "wall")
		var g = watch.guards.filter(func(x): return x.alive() and not x.held and x.level == 0 and not x.lying())[0]
		g.make() if g.rig == null else null
		watch.blind = true
		watch.pistol.has = what == "power"
		watch.katana._has = what in ["katana", "too far", "wall"]
		watch.katana.wear(watch.katana._has)
		w.put(Vector3(0, 40, 0.35 if near else 1.5), 0.0)
		g._way.clear()
		g._at = 0
		g.position = Vector3(0.3, 40, -3.0 if near else -4.6 if what != "too far" else -11.6)
		g.level = 2
		g.rotation.y = 0.0
		g.held = false
		g._round = [[g.position, 99.0, Vector3.FORWARD, "stand"]]
		g.show_him(true)
		await secs(0.5)
		g.mode = 0
		g._way.clear()
		g.position = Vector3(0.3, 40, g.position.z)
		var n: int = gap.leaps
		if what in ["too far", "wall"]:
			watch.pistol.has = false
			say("%s: no target (katana %s, take the gun %s)" % [what, watch.katana.find(), watch.pistol.disarm.target()], watch.katana.find() == null and watch.pistol.disarm.target() == null)
			g.put_down()
			continue
		match what:
			"disarm":
				var t = watch.pistol.disarm.target()
				say("disarm: target %s" % t, t == g)
				if t: await watch.pistol.disarm.go(t)
			"katana":
				var t = watch.katana.find()
				say("katana: target %s" % t, t == g)
				await watch.katana.slash()
			"pair":
				g.held = true
				print("TG  way ", watch.way(w.level(), w.at, g.level, g.position))
				await watch.take._run_up(g)
				watch.pistol.rush.dashing = false
				w._after()
			"power":
				watch.pistol._first_gun()
				say("gun take down: a way %s" % [watch.pistol.rush._path(g).size()], not watch.pistol.rush._path(g).is_empty())
				await watch.pistol.rush.dash(g)
				print("TG  after the dash at ", w.at)
				w._after()
		await secs(1.2)
		say("%s: stands at %s, busy %s, leapt %d, %.1f m from him, alive %s" % [what, w.at.snapped(Vector3.ONE * 0.1), w.busy, gap.leaps - n, w.at.distance_to(g.position), g.alive()], w.at.y > 39.8 and w.at.z < -1.6 and not w.busy)
		g.put_down()
		watch.pistol.has = false
	quit(bad)


func slabs(gap: float, wall: bool) -> void:
	for b in made: b.queue_free()
	made.clear()
	for e in [[Vector3(0, 39.75, 3.0 + 0.0), Vector3(8, 0.5, 6)], [Vector3(0, 39.75, -gap - 4.0), Vector3(8, 0.5, 8)]] + ([[Vector3(0, 41, -1.5), Vector3(8, 6, 0.3)]] if wall else []):
		var b := StaticBody3D.new()
		b.collision_layer = load("res://scripts/draft22/d22_palace.gd").LAYER
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		c.shape.size = e[1]
		b.add_child(c)
		watch.add_child(b)
		b.position = e[0]
		made.append(b)


func say(what: String, good: bool) -> void:
	print("TG %s  %s" % ["ok   " if good else "WRONG", what])
	bad += int(not good)
