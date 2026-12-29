extends "../checks/check.gd"
## Draft 42: the hollow counter signs: v42_sign_0 (it appears), 1 (closed), 2 (countered, green). Run with -w.
func _go() -> void:
	skip_the_start()
	change_scene_to_file("res://scenes/test/d5_arena.tscn")
	await secs(3.0)
	var s := current_scene
	var p: Node = s.fight.player
	s.hud.debug_label.visible = false
	p.max_health = 1e6
	p.set_health(1e6)
	var n := 0
	var end := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < end:
		await process_frame
		var foe: Node = null
		for d: Node in s.fight.drivers:
			if d.icon.visible:
				foe = d
		if foe == null:
			continue
		if n == 0:
			await _shot(0)
			await secs(0.2)
			await _shot(1)
			n = 1
			continue
		p.counter()
		var green := false
		for q in 40:
			await process_frame
			if foe.icon.visible and foe.icon.modulate.r < 0.6:
				green = true
				break
		if green:
			await secs(0.12)
			await _shot(2)
			print("TK  green sign after a counter")
			break
	quit()

func _shot(i: int) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://.godot/quick_test/pictures/v42_sign_%d.jpg" % i, 0.9)
	print("TK  picture ", i)
