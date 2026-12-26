@tool
extends EditorScenePostImport
## Draft 28: for a .glb / .fbx of a place or a thing: select the file, Import dock > Import Script > Path = this file >
## Reimport. Every mesh gets its collider at each import (rules and names: scripts/draft28/d28_colliders.gd).
## Not for figures: those get a capsule in the game (D28Solid.person).


func _post_import(scene: Node) -> Object:
	for line: String in D28Colliders.fill(scene, {"owner": scene}):
		print("[collider_import] ", line)
	return scene
