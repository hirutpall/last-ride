extends "res://tests/old/base.gd"
## Draft 41: dead men who lie across each other must lie still. Prints how far a joint still moves from frame to frame (mm).
## Words: asleep, choked, v_die, v_drop (the clips; start them side by side), old (without the fix), trace


func _initialize() -> void:
	if not "/.godot/quick_test/" in OS.get_user_data_dir().replace("\\", "/"):
		quit(3)
		return
	await process_frame
	C = root.get_node("Config")
	if "old" in OS.get_cmdline_user_args():
		C.override("d41_still", "enabled", false)
	var guard = load("res://scripts/draft22/d22_guard.gd")
	var stage := Node3D.new()
	root.add_child(stage)
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.position = Vector3(0, 3, 5)
	cam.look_at(Vector3.ZERO)
	cam.make_current()
	var worst := 0.0
	var n := 0
	var trace := "trace" in OS.get_cmdline_user_args()
	for clip: String in ["hg/asleep", "hg/choked", "rush/v_die", "rush/v_drop"]:
		if not clip.get_file() in OS.get_cmdline_user_args():
			continue
		for turn: float in [0.0, 0.7, 1.6, 2.6, 3.1]:
			for off: Vector3 in [Vector3(0.1, 0, 0.1), Vector3(0.35, 0, 0.6), Vector3(-0.3, 0, -0.5)]:
				var rigs: Array = []
				for i in 3:
					var r = guard._man(i + 3)
					stage.add_child(r)
					load("res://scripts/draft21/d21_moves.gd").give(r)
					load("res://scripts/draft22/d22_rush.gd").give(r)
					r.position = off * i
					r.rotation.y = turn * i
					rigs.append(r)
					r.play(clip)
				await secs(3.4)
				var most := 0.0
				var was: Array = [[], [], []]
				for f in 60:
					await process_frame
					for i in 3:
						var sk = rigs[i].skeleton
						if f == 0:
							sk.skeleton_updated.connect(func() -> void: rigs[i].set_meta("now", range(sk.get_bone_count()).map(func(b: int) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(b).origin)))
						var now: Array = rigs[i].get_meta("now", [])
						if not was[i].is_empty():
							for k in now.size():
								most = maxf(most, (now[k] as Vector3).distance_to(was[i][k]))
						was[i] = now
					if trace and f in range(20, 26) and most > 0.003:
						for i in 3:
							var a = rigs[i].skeleton.get_node("Apart")
							var g = rigs[i].skeleton.get_node_or_null("HandGrip")
							print("TR %d.%d stands %s quiet %.2f heap %s shift %s near %d grip %s raw %s" % [f, i, a._stands(a.raw_a, a.raw_b), a._quiet, a._heap.values(), a.shift.snapped(Vector3.ONE * 0.001), a.near.size(), g != null and g.active, a.raw_a[0].snapped(Vector3.ONE * 0.001)])
				if trace and most > 0.003:
					quit(1)
					return
				worst = maxf(worst, most)
				n += int(most > 0.003)
				if most > 0.003:
					print("TB  %s turn %.1f off %s: %.1f mm a frame" % [clip, turn, off, most * 1000.0])
				for r in rigs:
					r.queue_free()
				await process_frame
	print("TB %s  %d of 15 heaps shake, worst %.1f mm a frame" % ["ok   " if worst < 0.003 else "WRONG", n, worst * 1000.0])
	quit(0 if worst < 0.003 else 1)
