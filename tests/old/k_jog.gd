extends "base.gd"
# clip names: a sheet of side / front / behind at four moments, and how fast the foot on the ground goes back (= the true pace)
func _initialize(): go()
func go():
	await process_frame; await process_frame
	C = root.get_node("Config"); DirAccess.make_dir_recursive_absolute(out)
	var a := OS.get_cmdline_user_args(); var w := Node3D.new(); root.add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-45, 30, 0); w.add_child(l)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(.7, .72, .75); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = .7; w.add_child(e)
	var R = load("res://scripts/draft4/d4_rig.gd"); var H = load("res://scripts/characters/humanoid_rig.gd")
	var rig = R.new(); rig.setup(H.Look.PLAYER, C.value("humanoid", "player_shirt_color"), false, C.value("humanoid", "player_trouser_color")); w.add_child(rig); load("res://scripts/draft18/d18_suit.gd").wear(rig)
	load("res://scripts/draft21/d21_moves.gd").give(rig); await load("res://scripts/draft19/d19_moves.gd").prepare(rig, self); load("res://scripts/draft19/d19_moves.gd").give(rig); load("res://scripts/draft35/d35_moves.gd").give(rig)
	for i in 10: await process_frame
	var sk = rig.skeleton; var B := "mixamorig_"
	var cam := Camera3D.new(); cam.fov = 26; w.add_child(cam); cam.make_current()
	for c in a:
		rig.anim.play(c, 0.0); rig.anim.pause(); var long: float = rig.anim.current_animation_length; await real(3)
		var was := [Vector3.ZERO, Vector3.ZERO]; var got := []; var hip := []; var n := 48; var low := INF; var rows := []
		for i in n + 1:
			rig.anim.seek(long * i / n, true); await process_frame
			var row := []
			for s in 2: row.append(sk.get_bone_global_pose(sk.find_bone(B + ["LeftToeBase", "RightToeBase"][s])).origin * sk.scale)
			hip.append(sk.get_bone_global_pose(sk.find_bone(B + "Hips")).origin.y); rows.append(row)
			for s in 2: low = minf(low, row[s].y)
		var tot := 0.0; var k := 0
		for i in n:
			for s in 2:
				if rows[i][s].y < low + .03 and rows[i + 1][s].y < low + .03: tot += (rows[i][s].z - rows[i + 1][s].z) / (long / n); k += 1
		var el := []
		rig.anim.seek(0, true); await process_frame
		for s in ["Left", "Right"]:
			var p = [0, 0, 0]; var j := 0
			for b in ["Arm", "ForeArm", "Hand"]: p[j] = sk.get_bone_global_pose(sk.find_bone(B + s + b)).origin; j += 1
			el.append(roundi(180 - rad_to_deg((p[1] - p[0]).angle_to(p[2] - p[1]))))
		print("T28 ", c, " long ", long, " pace %.2f" % (tot / maxi(k, 1)), " ground part %.2f" % (float(k) / n / 2), " hips %.3f..%.3f" % [hip.min(), hip.max()], " elbows ", el)
		var sheet := Image.create(4 * 320, 3 * 400, false, Image.FORMAT_RGB8)
		for v in 3:
			for i in 4:
				rig.anim.seek(long * i / 8.0, true); cam.position = [Vector3(4.6, 1.0, 0), Vector3(0, 1.0, 4.6), Vector3(0, 1.3, -4.6)][v]; cam.look_at(Vector3(0, .95, 0)); await process_frame; await process_frame; await RenderingServer.frame_post_draw
				if DisplayServer.get_name() == "headless": continue
				var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var hh := im.get_height(); var ww := int(hh * .8); im = im.get_region(Rect2i((im.get_width() - ww) / 2, 0, ww, hh)); im.resize(320, 400); sheet.blit_rect(im, Rect2i(0, 0, 320, 400), Vector2i(i * 320, v * 400))
		sheet.save_jpg(out + "/jog_" + c.replace("/", "_") + ".jpg", .85)
	quit()
