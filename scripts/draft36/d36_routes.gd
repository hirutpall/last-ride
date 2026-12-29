class_name D36Routes
extends D24Routes
## Draft 36: the ways of the port (D24Routes over D36Plan.AREA).


func _init() -> void:
	var a := D36Plan.AREA
	ORIGIN = Vector2i((a.position / CELL).floor())
	SIZE = Vector2i((a.size / CELL).ceil()) + Vector2i.ONE
