extends "res://tests/checks/check.gd"
## Draft 42: no rain in the fight on the roof after the parkour ([d42_rain] dry_rooftop).
func _go() -> void:
	skip_the_start()
	change_scene_to_file("res://scenes/test/roof_arena.tscn")
	if not await until(func() -> bool:
		var r: Variant = current_scene.get("roof") if current_scene else null
		return r and r.session and r.session.fight and r.session.fight.drivers.size() > 0, 60.0):
		done(false, "the fight did not start")
		return
	await secs(4.0)
	done(current_scene.get_node_or_null("FightRain") == null and not root.get_node("AudioCues").is_playing("rain_loop"), "dry on the roof")
