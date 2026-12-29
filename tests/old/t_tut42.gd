extends "../checks/check.gd"
## Draft 42: in the tutorial a long combo gives no power moves.
func _go() -> void:
	skip_the_start()
	config.override("tutorial", "enabled", true)
	change_scene_to_file("res://scenes/main.tscn")
	await secs(4.0)
	var m := current_scene
	if m.get("tutorial") == null and m.has_method("start_tutorial"):
		m.start_tutorial()
	if not await until(func() -> bool: return root.find_child("PowerL2", true, false) != null, 25.0):
		print("TK  the tutorial did not start")
		quit()
		return
	var l2 := root.find_child("PowerL2", true, false)
	await secs(0.5)
	l2.fight.player.combo = 15
	await secs(0.4)
	print("TK  tutorial: by_combo %s, earned %s" % [l2.by_combo, l2.combo_due])
	quit()
