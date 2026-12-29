extends "check.gd"


## The part where he walks about, after the scouting and the rooftops (those: tests/old/p_cover.gd).
func _go() -> void:
	load("res://scripts/draft36/d36_mission.gd").kept = {"step": "done", "roof": 0}
	load("res://scripts/draft36/d36_scene.gd").again = true
	open_area("res://scenes/port.tscn")
