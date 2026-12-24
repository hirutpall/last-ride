class_name D23PalaceScene
extends "res://scripts/test/d22_walk_test.gd"
## Draft 23: the palace as a part of the game (scenes/palace.tscn): the same as the test scene, without its keys and
## its bar. It begins in the cell (D23Wake); D19Blockade._end leads here after the kidnapping.

var wake: D23Wake


func _ready() -> void:
	plain = true
	D23Wake.hang(get_tree())
	await super()
	if D23Wake.on():
		wake = D23Wake.new()
		wake.name = "Wake"
		add_child(wake)
		wake.finished.connect(func() -> void: _say(D23Wake._s("hint")))
		wake.begin(watch)
	else:
		D23Wake.lift()


## (the curtain of D23Wake hangs already)
func _loading() -> CanvasLayer:
	var c := CanvasLayer.new()
	add_child(c)
	return c


## SKIP AREA in the pause menu.
func skip_area() -> void:
	if wake:
		wake.skip()
