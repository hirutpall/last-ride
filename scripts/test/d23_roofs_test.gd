extends "res://scripts/test/d22_walk_test.gd"
## Draft 23, event 2, second part alone: open scenes/test/rooftops.tscn, press F6. The palace with all five on the
## first roof (D23Roofs). Keys as in d22_walk_test.gd; T puts them at the foot of the tower, again T on its roof.


func _ready() -> void:
	super()
	while not ready_:
		await get_tree().process_frame
	story.free_all()
	story.roofs = D23Roofs.new()
	add_child(story.roofs)
	story.roofs.begin(story)


## (free_all has been done; the friends come along by themselves)
func _to_tower() -> void:
	if walk.busy or watch.arena or not story.roofs.running:
		return
	if _by_tower():
		walk.put(D22Tower.spot(D22Tower.ROOF_SIDE, D22Tower.PIPE, D22Tower.OUT - 1.0, D22Tower.top()), -PI / 2)
	else:
		walk.put(D22Climb.start(0) - Vector3(1.6, 0, 0), -PI / 2)
