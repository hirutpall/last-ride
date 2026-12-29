extends SceneTree
## Draft 36, M1: the beginning of the finale on the island. Words: low, off (switch off), look (with -w: pictures)
var words: PackedStringArray
var bad := 0


func _initialize() -> void:
	if not "/.godot/quick_test/" in OS.get_user_data_dir().replace("\\", "/"):
		quit(3)
		return
	words = OS.get_cmdline_user_args()
	await process_frame
	load("res://scripts/draft18/d18_age.gd")._known = "adult"
	load("res://scripts/draft27/d27_graphics.gd").preset("LOW" if "low" in words else "HIGH")
	load("res://scripts/draft18/d18_street_lights.gd").set_level("low" if "low" in words else "high")
	var save: Script = load("res://scripts/draft24/d24_save.gd")
	var point: Script = load("res://scripts/draft28/d28_checkpoint.gd")
	save.file = "user://p_finale_%s.cfg" % "_".join(words)
	point.file = "user://p_finale_point_%s.cfg" % "_".join(words)
	for f: String in [save.file, point.file]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	save.put("story", true)
	save.put("rebels", ["Basava", "Manja", "Deva"])
	if "off" in words:
		root.get_node("Config").override("d36_finale", "enabled", false)
	var s: Node = await island()
	if "off" in words:
		say("switched off: no finale", s.finale == null)
		say("driver has no name", s.story._name("d") == "Auto driver")
		quit(bad)
		return
	var f: Node = s.finale
	s.walk.keyboard = false
	s.walk.put(f.at, 0.0)
	await secs(2.0)
	say("three rebels: closed", not f.open and s.walk._find_action().get("text", "") != "FINALE" and not f._ring.visible)
	say("map without star", s.map._icons().all(func(e: Array) -> bool: return e[1] != "finale"))
	s.walk.put(f.at + Vector3(-1.4, 0, 0.4), 0.0)
	await secs(0.3)
	var cheats: Node = load("res://scripts/draft27/d27_cheats.gd").new()
	root.add_child(cheats)
	say("code: " + cheats.type("allfour"), save.value("rebels", []).size() == 4 and s.walk.at.distance_to(f.at) < 0.3)
	await secs(1.5)
	say("four rebels: open, ring, star", f.open and f._ring.visible and s.map._icons().any(func(e: Array) -> bool: return e[1] == "finale"))
	await secs(6.0)
	say("told: " + s.map._word.text, "gold star" in s.map._word.text)
	await shot("f_roof")
	if "look" in words:
		s.map.open(true)
		await secs(0.3, true)
		await shot("f_map")
		s.map.open(false)
	say("button FINALE", s.walk._find_action().get("text", "") == "FINALE")
	await talk(s, f, "f_a")
	say("he is Ramanna now", s.story._name("d") == "Ramanna" and save.value("ramanna", false))
	await shot("f_card")
	f.card.find_child("No", true, false).pressed.emit()
	await secs(1.0)
	say("NOT YET: he walks again", not s.walk.busy and s.walk.ui.visible and not f.asking and s.walk.cam.current and not s.watch.blind and not save.value("finale", false))
	var was: Vector3 = s.walk.at
	s.walk.put(f.at + Vector3(-0.6, 0, 0.2), 0.0)
	await secs(0.5)
	say("moved %.1f m, friends seen %s" % [was.distance_to(s.walk.at), s.crew.mates[0].rig.visible], s.crew.mates[0].rig.visible)
	await talk(s, f, "f_b")
	f.card.find_child("Yes", true, false).pressed.emit()
	await secs(1.3)
	say("the cloth is off", s.story._hands.all(func(h: Node3D) -> bool: return not h.visible))
	await shot("f_nagu")
	var t := Time.get_ticks_msec()
	var pic := false
	while not (current_scene and current_scene.scene_file_path.ends_with("port.tscn") and current_scene.get("ready_")):
		if not pic and current_scene and current_scene.scene_file_path.ends_with("port.tscn") and current_scene.get_child_count() > 0:
			pic = true
			await shot("f_loading")
		await process_frame
		if Time.get_ticks_msec() - t > 60000:
			break
	await secs(1.0)
	say("in the port", current_scene.scene_file_path.ends_with("port.tscn") and current_scene.ready_)
	say("saved: finale, place, CONTINUE: " + point.title(point.last().get("id", "")), save.value("finale", false) and not (save.value("auto", {}) as Dictionary).is_empty() and point.last().get("id", "") == "port")
	point.resume(self)
	await secs(3.0)
	while not current_scene.get("ready_"):
		await process_frame
	say("CONTINUE leads to the port", current_scene.scene_file_path.ends_with("port.tscn"))
	s = await island()
	await secs(1.5)
	say("back on the island: open, healed, named", s.finale.open and s.story._hands.all(func(h: Node3D) -> bool: return not h.visible) and s.story._name("d") == "Ramanna")
	print("TF ", "ALL RIGHT" if bad == 0 else "%d WRONG" % bad)
	quit(bad)


## Up to the question, with a tap for every line.
func talk(s: Node, f: Node, pic: String) -> void:
	s.walk.act()
	var n := 0
	while f.card == null and n < 40:
		await secs(0.9)
		var boxes: Array = f.get_children().filter(func(c: Node) -> bool: return c.has_method("next"))
		if not boxes.is_empty() and boxes[0].speaking:
			print("TF    %s: %s" % [boxes[0]._who.text, boxes[0]._line.text])
			await shot("%s%d" % [pic, n])
			boxes[0].next()
		n += 1
	await secs(0.3)


func island() -> Node:
	change_scene_to_file("res://scenes/island.tscn")
	await process_frame
	await process_frame
	while not (current_scene and current_scene.get("ready_") and current_scene.auto):
		await process_frame
	return current_scene


func say(what: String, good: bool) -> void:
	print("TF %s  %s" % ["ok   " if good else "WRONG", what])
	if not good:
		bad += 1


func secs(t: float, always := false) -> void:
	await create_timer(t, always).timeout


func shot(n: String) -> void:
	if not "look" in words:
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/quick_test/pictures/%s.png" % n)
