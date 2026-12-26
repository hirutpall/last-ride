@tool
extends EditorScript
## Draft 28: colliders for every mesh in the game's scenes that has none (rules: scripts/draft28/d28_colliders.gd).
## Open this file in the script editor, then File > Run (Ctrl+Shift+X). The list is in the Output panel.
## Only scenes that need something are saved (undo: git). WRITE = false only tells what it would do.
## The streets, the palace, the island, the roofs are built by code while the game runs: they are not in scene files.
## Their bodies: road_builder.gd, d22_palace.gd, d24_island.gd, D28Props, D28People.

const WRITE := true
const FOLDER := "res://scenes"


func _run() -> void:
	for line: String in work(FOLDER, WRITE):
		print(line)


static func work(folder: String, write: bool) -> PackedStringArray:
	var out := PackedStringArray()
	for file: String in _scenes(folder):
		var root := (load(file) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
		var told := D28Colliders.fill(root, {"owner": root, "dry": not write})
		var need := Array(told).filter(func(l: String) -> bool: return not l.begins_with("left out"))
		out.append("%s: %d need a collider" % [file, need.size()])
		for l: String in told:
			out.append("    " + l)
		if write and not need.is_empty():
			var p := PackedScene.new()
			if p.pack(root) == OK and ResourceSaver.save(p, file) == OK:
				out.append("    saved")
			else:
				out.append("    NOT SAVED")
		root.free()
	return out


static func _scenes(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f: String in DirAccess.get_files_at(folder):
		if f.get_extension() in ["tscn", "scn"]:
			out.append(folder.path_join(f))
	for d: String in DirAccess.get_directories_at(folder):
		out.append_array(_scenes(folder.path_join(d)))
	return out
