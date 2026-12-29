extends "base.gd"
func _initialize(): go()
func go():
	for i in 5: await process_frame
	var A = root.get_node("AudioCues"); C = root.get_node("Config")
	print("T28 missing files ", A._missing, " cues ", A.CUE_NAMES.size())
	var twice := 0; var used := {}
	for g in A.GROUPS:
		var last := ""; used[g] = {}
		for i in 200:
			var v: String = A._version(g); if v == last: twice += 1
			last = v; used[g][v] = 1
			if not A._players.has(v) or A._players[v].stream == null: print("T28 NO SOUND ", v)
		if used[g].size() != A.GROUPS[g]: print("T28 not all versions of ", g)
	print("T28 same twice in a row: ", twice)
	var bus := AudioServer.get_bus_index("SFX"); A.play("rain_loop"); A.play("snap_scream")
	var t0 := Time.get_ticks_msec(); var low := 0.0
	while A.is_playing("snap_scream"): await process_frame; low = minf(low, AudioServer.get_bus_volume_db(bus)); if Time.get_ticks_msec() - t0 > 6000: break
	print("T28 scream %.1f s, own volume %.1f dB on %s, the rest down to %.1f" % [(Time.get_ticks_msec() - t0) / 1000.0, A._players.snap_scream.volume_db, A._players.snap_scream.bus, low])
	t0 = Time.get_ticks_msec(); while Time.get_ticks_msec() - t0 < 1500: await process_frame
	print("T28 after it: ", AudioServer.get_bus_volume_db(bus))
	for n in ["jet_loop", "blade_spin", "blade_spin_2", "blade_spin_3"]: print("T28 ", n, " loops ", A._players[n].stream.loop_mode, " end ", A._players[n].stream.loop_end, " len ", A._players[n].stream.get_length())
	for i in 5: A.play("blade_spin")
	print("T28 spins at once ", [1, 2, 3].filter(func(i): return A._players["blade_spin" + ("" if i == 1 else "_%d" % i)].playing).size()); A.stop("blade_spin"); print("T28 spin stopped ", not A.is_playing("blade_spin"))
	A.heard.clear(); A.play("footstep", 0.55); C.override("d34_steps", "enabled", false); A.play("footstep", 0.55); print("T28 on: a new step, off: the old one: ", A.heard); quit()
