class_name D22Nav
extends D4Navigation
## Draft 22: the way of the guards in a fight in the palace: over D22Routes instead of a baked mesh,
## so they come round walls, columns and through doors (D4Driver._navigate asks).

var watch: D22Watch
var level := 0


func _ready() -> void:
	super()
	ready_to_use = true


func steer(from: Vector3, goal: Vector3) -> Vector3:
	var to := goal - from
	to.y = 0.0
	if to.length() < 0.2:
		return Vector3.ZERO
	if watch.clear_line(level, from, goal):
		return to.normalized()
	var w := _ids(from, goal)
	var best := Vector3.ZERO
	for i in range(1, mini(w.size(), 14)):
		var p := watch.palace.routes.place(level, w[i])
		if i > 2 and not watch.clear_line(level, from, p):
			break
		best = p
	best = best - from if best != Vector3.ZERO else to
	best.y = 0.0
	return best.normalized()


func _ids(a: Vector3, b: Vector3) -> Array[Vector2i]:
	var r := watch.palace.routes
	var ca := r.cell(level, a, 4)
	var cb := r.cell(level, b, 4)
	if ca.x == 9999 or cb.x == 9999:
		return []
	return r.grids[level].get_id_path(ca, cb)


func clear_spot(from: Vector3, goal: Vector3, step: float) -> Vector3:
	var w := _ids(from, goal)
	var p := from if w.is_empty() else watch.palace.routes.place(level, w[mini(int(step / D22Routes.CELL) + 1, w.size() - 1)])
	return Vector3(p.x, 0, p.z)
