extends SceneTree
## The kit of house pieces: size and triangles of every piece (headless).
func _initialize() -> void:
	var all: MeshLibrary = load("res://assets/models/kit37.res")
	for id in all.get_item_list():
		var m := all.get_item_mesh(id)
		print("TP  %-14s %4d triangles, from %v size %v" % [all.get_item_name(id), m.get_faces().size() / 3, m.get_aabb().position.snapped(Vector3.ONE * 0.01), m.get_aabb().size.snapped(Vector3.ONE * 0.01)])
	quit()
