class_name D22Swap
extends RefCounted
## Restart and change of scene without a crash. SceneTree.reload_current_scene() takes the old scene out of
## the tree but lets its code run on until the end of the frame: whatever was waiting for the next frame
## (the human shield, a take down, the loading of the palace) then asks for a tree that is gone. Started from
## the editor, Godot halts the game at such an error, and the editor stands still with it.
## Here the old scene is freed at once, between two frames; what waits in it is dropped.
##   D22Swap.again(get_tree())      D22Swap.to(get_tree(), "res://scenes/main.tscn")

static var _going := false


static func again(tree: SceneTree) -> void:
	if tree and tree.current_scene:
		to(tree, tree.current_scene.scene_file_path)


static func to(tree: SceneTree, path: String) -> void:
	if tree == null or _going or path == "":
		return
	_going = true
	_go.call_deferred(tree, path)


static func _go(tree: SceneTree, path: String) -> void:
	_going = false
	print("[D22Swap] %s (d22_swap.gd)" % path)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tree.unload_current_scene()
	tree.change_scene_to_file(path)
