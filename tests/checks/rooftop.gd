extends "yard.gd"
## The rooftop fight starts and an enemy can be hit (scenes/test/roof_arena.tscn: the real roof without the way there).


func _go() -> void:
	skip_the_start()
	change_scene_to_file("res://scenes/test/roof_arena.tscn")
	if not await until(func() -> bool:
		var r: Variant = current_scene.get("roof") if current_scene else null
		return r and r.session and r.session.fight and r.session.fight.drivers.size() > 0, 60.0):
		done(false, "the fight did not start")
		return
	await secs(2.0)
	fight(current_scene.roof.session.fight, false)
