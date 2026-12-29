extends "base.gd"
func _initialize() -> void:
	await process_frame; await process_frame
	for q in [["28/d28_checkpoint", "checkpoint"], ["29/d29_save", "gauhati"]]: load("res://scripts/draft%s.gd" % q[0]).file = "user://%s_test_f%d.cfg" % [q[1], OS.get_process_id()]
	await boot("res://scenes/school.tscn")
	var P = root.get_node("Personality"); P.toggle_pause(); await real(10); await pic("cred_pause")
	var b = P.find_children("*", "Button", true, false).filter(func(x): return x.text == "CREDITS"); print("T28 credits buttons ", b.size(), " inside the screen ", root.get_visible_rect().encloses(b[0].get_global_rect()))
	b[0].pressed.emit(); await real(10); await pic("cred_page"); print("T28 lines ", P._credits.find_children("*", "Label", true, false).map(func(l): return l.text))
	P.toggle_pause(); await real(3); print("T28 Esc closes it: ", not is_instance_valid(P._credits), " still paused ", paused, " pause page ", P._pause_panel.visible)
	for q in ["checkpoint", "gauhati", "finishers", "tokens", "techniques", "island"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s_test_f%d.cfg" % [q, OS.get_process_id()]))
	quit()
