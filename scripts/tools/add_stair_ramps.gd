@tool
extends EditorScript
## Draft 28: smooth ramps over the stairs of the scene that is open in the editor (rules: scripts/draft28/d28_stairs.gd).
## Open the scene, open this file in the script editor, then File > Run (Ctrl+Shift+X). The list is in the Output panel.
## A mesh is a staircase when its name has "stair" or "step" in it. You see the same steps as before; the body walks on an
## unseen ramp (layer 1 world), the single steps stay solid only for the feet (layer 2 foot_detail). Save the scene afterwards.
## All scenes of the game at once, with all other colliders: scripts/tools/add_colliders.gd.


func _run() -> void:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		print("Open a scene first.")
		return
	var told := D28Stairs.fill(root, {"owner": root})
	for line: String in told:
		print(line)
	print("%d staircases done in %s" % [told.size(), root.name])
	if not told.is_empty():
		EditorInterface.mark_scene_as_unsaved()
