extends "../checks/check.gd"
## Draft 42: pairs in take downs and finishers beside a wall: how deep a trunk is in it, before and after; running at a car, a low box, a pole
## (island). Words: none. Run with -w for pictures k42_solid_*.
var bad := 0
var walk: Node

func _go() -> void:
	skip_the_start()
	change_scene_to_file("res://scenes/island.tscn")
	await until(func() -> bool: return current_scene and current_scene.get("walk") and current_scene.walk.ui and current_scene.get("ready_") != false, 60.0)
	await secs(1.0)
	walk = current_scene.walk
	walk.keyboard = false
	var gar: Node = current_scene.find_child("Garage", true, false)
	if gar == null:
		gar = walk.get_parent().find_child("*Garage*", true, false)
	var spot := Vector3(0, 60, 0)      # (a floor of its own high over the island)
	box(spot - Vector3.UP, Vector3(80, 1, 80))
	await secs(0.2)
	print("TK  place ", spot)
	await pairs(spot)
	await runs(spot, "low box", Vector3(3.0, 0.9, 0.6))
	await runs(spot, "pole", Vector3(0.5, 4.0, 0.5))
	await runs(spot, "high crate", Vector3(1.5, 3.0, 1.5))
	await runs(spot, "wide wall", Vector3(14.0, 5.0, 0.6))
	var car: Node3D
	for c: Node in walk.get_parent().find_children("*", "CharacterBody3D", true, false):
		if c.get_script() and "_car.gd" in c.get_script().resource_path and c.get("kind") in ["car", null] and c.collision_layer != 0:
			car = c
			break
	if car:
		print("TK  a vehicle: ", car.get("kind"), " ", car.name)
		car.set_physics_process(false)
		await runs(spot, "car from the side", Vector3.ZERO, car)
	print("TK  wrong ", bad)
	quit(bad)


func box(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1 << 19
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	b.add_child(c)
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.mesh.size = size
	b.add_child(m)
	walk.get_parent().add_child(b)
	b.position = at + Vector3.UP * size.y / 2
	return b


func pairs(spot: Vector3) -> void:
	walk.put(spot + Vector3(0, 0, 3), 0.0)
	var R: GDScript = load("res://scripts/draft4/d4_rig.gd")
	var one: Node3D = walk.rig
	var two: Node3D = R.new()
	two.setup(R.Look.DRIVER, Color(0.3, 0.3, 0.5))
	walk.get_parent().add_child(two)
	for r: Node3D in [one, two]:
		load("res://scripts/draft21/d21_moves.gd").give(r)
		load("res://scripts/draft23/d23_poses.gd").give(r)
	await secs(0.3)
	var wall := box(spot + Vector3(0, 0, -0.5), Vector3(6, 3, 0.4))      # its face: z = spot.z - 0.3
	print("TK  wall there")
	walk.filmed = true
	walk.set_physics_process(false)
	for on: bool in [false, true]:
		config.override("d42_solid", "bodies", on)
		for q: Array in [["hg/choke", "hg/choked"], ["jl/grip", "jl/choked"], ["jl/leaptackle", "jl/speared"], ["hg/use", "hg/used"], ["hg/choke", "jl/speared"]]:
			if one.length_of(q[0]) <= 0.0 or two.length_of(q[1]) <= 0.0:
				print("TK  no clip ", q)
				continue
			one.position = spot + Vector3(0, 0, 0.75)
			one.rotation.y = 0.0
			two.position = spot
			two.rotation.y = PI
			one.play(q[0])
			two.play(q[1])
			var most := 0.0
			var i := 0
			var t := 0.0
			var t0 := Time.get_ticks_msec()
			while t < 1.8:
				await process_frame
				t = (Time.get_ticks_msec() - t0) / 1000.0
				i += 1
				for m: Object in load("res://scripts/draft28/d28_apart.gd").all:
					if m.rig in [one, two] and t > 0.25 and m.fin_a.size() > 4:
						for k in 5:
							var p: Vector3 = (m.fin_a[k] + m.fin_b[k]) / 2.0
							most = maxf(most, spot.z - 0.3 + m.rad[k] - p.z)
			print("TK  %s > %s, solid %s: deepest %.2f m in the wall" % [q[0], q[1], on, most])
			if on and most > 0.08:
				bad += 1
				print("TK WRONG")
	wall.queue_free()
	two.queue_free()
	walk.filmed = false
	walk.set_physics_process(true)


func runs(spot: Vector3, what: String, size: Vector3, b: Node3D = null) -> void:
	if b == null:
		b = box(spot, size)
	else:
		b.global_position = spot + Vector3.UP * 0.02
		b.rotation = Vector3(0, PI / 2, 0)
	for on: bool in [false, true]:
		config.override("d42_solid", "enabled", on)
		walk.put(spot + Vector3(0.05, 0.05, 6.5), 0.0)
		await secs(0.2)
		walk.sprint = true
		if on:
			print("TK    paused %s ui %s at %s stick %s super %s | busy %s filmed %s fighting %s tame %s aiming %s cover %s physics %s" % [paused, walk.ui.visible, walk.at - spot, walk.stick, walk.super_ != null, walk.busy, walk.filmed, walk.fighting, walk.tame, walk.gun.aiming if walk.gun else "-", walk.cover.on, walk.is_physics_processing()])
		walk.stick = Vector2(0, -1)
		var t := 0.0
		var stood := 0.0
		var high := 0.0
		var wide := 0.0
		while t < 3.5 and walk.at.z > spot.z - 4.0:
			await physics_frame
			t += 1.0 / 60.0
			high = maxf(high, walk.at.y - spot.y)
			wide = maxf(wide, absf(walk.at.x - spot.x))
			stood += 1.0 / 60.0 if absf(walk.body.get_real_velocity().z) < 0.6 and not walk.busy else 0.0
		walk.sprint = false
		walk.stick = Vector2.ZERO
		await until(func() -> bool: return not walk.busy, 4.0)
		print("TK  running at a %s, solid %s: past it %s in %.1f s, stood still %.1f s, %.1f m up, %.1f m aside" % [what, on, walk.at.z < spot.z - 1.0, t, stood, high, wide])
		if on and what != "wide wall" and walk.at.z > spot.z - 1.0:
			bad += 1
			print("TK WRONG")
	if b is StaticBody3D:
		b.queue_free()
	await secs(0.2)
