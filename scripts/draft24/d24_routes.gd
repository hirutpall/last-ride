class_name D24Routes
extends D22Routes
## Draft 24: the ways of the island. The same as in the palace on more ground; the three levels are worked out at the
## same time (a thread for each: every level has a grid of its own).


func _init() -> void:
	var a := D24Plan.AREA
	ORIGIN = Vector2i((a.position / CELL).floor())
	SIZE = Vector2i((a.size / CELL).ceil()) + Vector2i.ONE


func finish() -> void:
	grids.resize(3)
	_part.resize(3)
	var parts := [null, null, null]
	var id := WorkerThreadPool.add_group_task(func(l: int) -> void:
		var g := _grid(l)
		grids[l] = g
		parts[l] = _pieces(g), 3)
	while not WorkerThreadPool.is_group_task_completed(id):
		await Engine.get_main_loop().process_frame
	WorkerThreadPool.wait_for_group_task_completion(id)
	_part = parts


## In stretches along x instead of cell by cell: about ten times as quick.
func _pieces(g: AStarGrid2D) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(SIZE.x * SIZE.y)
	out.fill(-1)
	var up: Array[int] = [0]    # which piece a number belongs to
	for y in SIZE.y:
		var row := y * SIZE.x
		var last := -1
		for x in SIZE.x:
			if g.is_point_solid(Vector2i(ORIGIN.x + x, ORIGIN.y + y)):
				last = -1
				continue
			var above := out[row - SIZE.x + x] if y > 0 else -1
			if last < 0:
				if above >= 0:
					last = above
				else:
					last = up.size()
					up.append(last)
			elif above >= 0 and above != last:
				var a := above
				while up[a] != a:
					a = up[a]
				var b := last
				while up[b] != b:
					b = up[b]
				if a != b:
					up[maxi(a, b)] = mini(a, b)
			out[row + x] = last
	for i in range(1, up.size()):
		up[i] = up[up[i]] if up[i] != i else i
	for i in out.size():
		if out[i] >= 0:
			out[i] = up[out[i]]
	return out
