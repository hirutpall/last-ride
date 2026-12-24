extends "res://scripts/test/d22_walk_test.gd"
## The palace test scene, opened with the showcase of the gun moves (D22Showcase). F6 on scenes/test/gun_arena.tscn.
## BACK leads into the palace itself, M to the showcase again.


func _begin_show() -> void:
	super()
	await get_tree().create_timer(0.5).timeout
	show_.open()
