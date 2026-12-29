extends "../checks/check.gd"
## Draft 42 ([d42_bodies]): capsules of all figures: scale, bottom, margin, layers, masks; and how deep two overlap in the yard fight.
func _go() -> void:
	skip_the_start()
	print("TK  slop ", ProjectSettings.get_setting("physics/jolt_physics_3d/simulation/penetration_slop"), " speculative ", ProjectSettings.get_setting("physics/jolt_physics_3d/simulation/speculative_contact_distance"))
	var scene := "res://scenes/test/%s.tscn" % ("roof_arena" if "roof" in OS.get_cmdline_user_args() else "d5_arena")
	if not ResourceLoader.exists(scene):
		print("TK  no ", scene, " ", DirAccess.get_files_at("res://scenes/test"))
		quit(1)
		return
	for on: bool in [false, true]:
		config.override("d42_bodies", "enabled", on)
		change_scene_to_file(scene)
		await secs(3.0)
		var seen := {}
		var deep := 0.0
		var sum := 0.0
		var n := 0
		var from := {}
		for i in 900:
			await physics_frame
			var all := root.find_children("*", "CharacterBody3D", true, false).filter(func(c: Node) -> bool: return c.collision_layer != 0 and c.is_visible_in_tree() and not (c.has_method("is_down") and c.is_down()))
			for a: CharacterBody3D in all:
				if not a in from:
					from[a] = a.global_position
				for c: Node in a.get_children():
					if c is CollisionShape3D and c.shape is CapsuleShape3D and not seen.has(a.get_script().resource_path if a.get_script() else a.name):
						seen[a.get_script().resource_path if a.get_script() else a.name] = "scale %s bottom %.3f margin %.3f layer %d mask %d slide %.0f" % [a.global_basis.get_scale().snappedf(0.001), c.position.y - c.shape.height / 2, a.safe_margin, a.collision_layer, a.collision_mask, rad_to_deg(a.wall_min_slide_angle)]
			for k in all.size():
				for m in range(k + 1, all.size()):
					var d := Vector2(all[k].global_position.x - all[m].global_position.x, all[k].global_position.z - all[m].global_position.z).length()
					if absf(all[k].global_position.y - all[m].global_position.y) < 1.0 and d < 0.5:
						n += 1
						sum += 0.5 - d
						deep = maxf(deep, 0.5 - d)
		var went := 0.0
		for a: Variant in from:
			if is_instance_valid(a):
				went = maxf(went, a.global_position.distance_to(from[a]))
		print("TK  %s: pairs nearer than 0.5 m: %d frames, deepest %.2f m, sum %.1f; figures %d, farthest from the start %.1f m" % ["new" if on else "old", n, deep, sum, from.size(), went])
		for k: String in seen:
			print("TK    ", k.get_file(), ": ", seen[k])
	quit()
