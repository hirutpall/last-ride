extends "../checks/check.gd"
## Draft 42: the longest frames in the seconds after each finisher begins (Level 2 ones by the button). Run with -w, alone.
var long := []

func _go() -> void:
	skip_the_start()
	config.override("d42_smooth", "warm", not "cold" in OS.get_cmdline_user_args())
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 120
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in OS.get_cmdline_user_args() else "HIGH")
	config.override("power_taunt_l2", "force_finisher", "")
	change_scene_to_file("res://scenes/test/finisher_arena.tscn")
	await secs(4.0)
	var s := current_scene
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var base := await watch(1.0)
	print("TK  before: longest ", base)
	if "parts" in OS.get_cmdline_user_args():
		await parts(s)
		quit()
		return
	for i in [3, 3, 0] if "throw" in OS.get_cmdline_user_args() else range(5):
		var n: String = ["power_punch", "spine_remover", "power_punch", "throw", "break_hands"][i]
		config.override("power_taunt_l2", "force_finisher", n)
		if not await until(func() -> bool: return is_instance_valid(s) and s.l2.finisher_ready(), 8.0):
			print("TK  not ready for ", n)
			continue
		var t := Time.get_ticks_usec()
		var ok: bool = s.l2.press_finisher()
		var call_ := (Time.get_ticks_usec() - t) / 1000.0
		print("TK  %s %s: the call %.1f ms; frames (s after it: ms, cpu script) %s" % [n, ok, call_, await watch(6.0)])
		await until(func() -> bool: return not is_instance_valid(s) or s.l2.running == "", 6.0)
	quit()


func watch(sec: float) -> String:
	var t0 := Time.get_ticks_usec()
	var last := t0
	var f0 := Engine.get_physics_frames()
	var was := f0
	var gap := 0
	var worst := 0.0
	var low_ := 9.0
	var since := t0
	var all := []
	while Time.get_ticks_usec() - t0 < sec * 1e6:
		await process_frame
		low_ = minf(low_, Engine.time_scale)
		var now := Time.get_ticks_usec()
		all.append([(now - last) / 1000.0, (now - t0) / 1e6, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()), RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH)])
		last = now
		if Engine.get_physics_frames() != was:
			was = Engine.get_physics_frames()
			worst = maxf(worst, (now - since) / 1000.0)
			since = now
	var mean := 0.0
	for e: Array in all:
		mean += e[0] / all.size()
	print("TK    slowest game speed %.2f" % low_)
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var o := "bodies moved %.0f times a second, longest wait %.0f ms | mean %.1f | " % [(Engine.get_physics_frames() - f0) / sec, worst, mean]
	for e: Array in all.slice(0, 7):
		o += "%.2fs %.0f (scr %.0f phy %.0f gpu %.0f draw %.0f pipes %d)  " % [e[1], e[0], e[2], e[3], e[4], e[5], e[6]]
	return o


func timed(n: String, what: Callable) -> void:
	for k in 2:
		await secs(0.25)
		var t := Time.get_ticks_usec()
		what.call()
		var a := (Time.get_ticks_usec() - t) / 1000.0
		var worst := 0.0
		for i in 3:
			var u := Time.get_ticks_usec()
			await process_frame
			worst = maxf(worst, (Time.get_ticks_usec() - u) / 1000.0)
		print("TK  %s: %.1f ms, longest frame after it %.1f" % [n, a, worst])


func parts(s: Node) -> void:
	var l: Node = s.l2
	var d: Node3D = s.fight.drivers[0]
	var e: Node3D = s.fight.drivers[1]
	var cues: Node = root.get_node("AudioCues")
	await timed("xray", func() -> void: l._xray(d, ["Spine"], 0.1))
	await timed("crack", func() -> void: l._crack(d, "Spine"))
	await timed("ring", func() -> void: l._ring(d.global_position + Vector3.UP, Basis(), 2.0))
	await timed("pulse", func() -> void: l._pulse(d.global_position, 1.0))
	await timed("close-up", func() -> void: l._close(d, Vector3.UP, Vector3.RIGHT, "close_punch"))
	await timed("sound", func() -> void: cues.play("fin_slowmo_in"))
	await timed("sound slow", func() -> void: load("res://scripts/draft17/d17_slow_sound.gd").tune(["fin_slowmo_in"], 0.25))
	await timed("blood", func() -> void: l.execution._blood(d.global_position + Vector3.UP * 1.4, l._f("head_blood_pool"), l._drops("head_blood_drops")))
	var who := [d, e]
	await timed("ragdoll", func() -> void:
		var v: Node3D = who.pop_front()
		load("res://scripts/draft19/d19_ragdoll.gd").fall(v.rig, v, Vector3(3, 3, 0)))
	await timed("driver put out", func() -> void:
		var v: Node3D = s.fight.drivers[2]
		v.take_finisher(s.fight.player) if v.has_method("take_finisher") else null)
