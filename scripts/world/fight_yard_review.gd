extends Node
## Draft 10 Y1, debug only (desktop debug builds, never on phones): the review
## key ([env_yard] review_key, F3) switches the main road off and the hidden
## fight yard on, and back.
## Going in, it switches to the debug fly camera (the one key C uses) and
## places it in the yard's entrance lane, looking out at the fight strip and
## shops. Fly with W A S D, Q / E down and up, Shift faster, and hold the right
## mouse button to look around. Going back, it returns to whichever camera was
## active before. The game's own cameras, the player and the auto never move.

var _on_yard := false
var _camera_before: Camera3D


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode != OS.find_keycode_from_string(str(Config.value("env_yard", "review_key"))):
		return
	var road := get_parent() as Node3D
	var yard := road.get_parent().get_node_or_null("FightYard") as Node3D
	if yard == null:
		return
	_on_yard = not _on_yard
	road.visible = not _on_yard
	yard.visible = _on_yard
	var fly := road.get_parent().get_node_or_null("DebugFlyCamera") as Camera3D
	if fly != null:
		if _on_yard:
			_camera_before = road.get_viewport().get_camera_3d()
			var e := float(Config.value("env_yard", "entrance_at"))
			fly.global_position = yard.to_global(Track.point(e, 55.0, 2.2))
			fly.look_at(yard.to_global(Track.point(e, 0.0, 1.0)))
			fly.make_current()
		elif _camera_before != null and is_instance_valid(_camera_before):
			_camera_before.make_current()
	get_viewport().set_input_as_handled()
	print("Fight yard review: %s" % ("YARD shown, main road hidden (fly camera)" if _on_yard else "main road shown"))
