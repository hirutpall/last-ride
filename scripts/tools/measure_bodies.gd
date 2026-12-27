extends SceneTree
## Draft 28: measures how thick every model of a person is and prints the line for [d28_bodies] bodies in data/draft4.cfg.
## Again after a model was changed:   godot --headless --path . --script res://scripts/tools/measure_bodies.gd

func _initialize() -> void:
	await process_frame
	var shapes: Variant = load("res://scripts/draft28/d28_shapes.gd")
	var out := {}
	var todo := []
	for i in 22:
		todo.append(["person", i])
	for i in 4:
		todo.append(["friend", i])
	for s: String in (root.get_node("Config").value("d27_cast", "suits") as Dictionary):
		todo.append(["cast", s])
	todo.append(["hero", "suit"])
	todo.append(["hero", "casual"])
	for e: Array in todo:
		var r: Variant = load("res://scripts/draft4/d4_rig.gd").new()
		r.setup(0 if e[0] != "person" else 1, Color.WHITE)
		root.add_child(r)
		match e[0]:
			"person":
				load("res://scripts/draft27/d27_cast.gd").person(r, [e[1], Color.WHITE, Color.WHITE, Color.WHITE, Color.BLACK, Color.WHITE, 1.0])
			"friend":
				load("res://scripts/draft27/d27_friend.gd").dress(r, e[1])
			"cast":
				load("res://scripts/draft27/d27_cast.gd").suit_up(r, e[1])
			"hero":
				load("res://scripts/draft25/d25_hero.gd").put(r, e[1])
		var named: String = shapes.name_of(r)
		if not out.has(named):
			out[named] = shapes.measure(r)
			print("  ", named, " ", out[named])
		r.free()
	print("bodies = ", JSON.stringify(out))
	quit()
