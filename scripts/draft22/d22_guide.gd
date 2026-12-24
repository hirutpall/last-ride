class_name D22Guide
extends Node3D
## Draft 22: what Player 1 looks for (D22Plan.GOALS) and the way to the nearest of it, worked out
## beside the game a few times a second (WorkerThreadPool), so it never makes the picture stop.
## `line` = [[level, place], ...] for the mini map (D22Map); `metres` = how far. [d22_map]

signal reached(goal: int)

var walk: D22Walk
var done := {}      # goal number -> true
var moved := {}     # goal number -> its real place (D22Story: a friend on his chair)
var goal := -1
var line: Array = []
var metres := 0.0

var _marks: Array[Node3D] = []
var _task := -1
var _wait := 0.0
var _found: Array = []  # written by the task: [goal, way, metres], ...
var _turn := 0.0


func begin(w: D22Walk) -> void:
	walk = w
	if D22Pistol.allowed() and not D22Pistol.in_library():  # (the first take down gives it to him)
		done[0] = true
	for i in D22Plan.GOALS.size():
		var g: Array = D22Plan.GOALS[i]
		var n := Node3D.new()
		n.position = place(i)
		var color: Color = {"pistol": Color(0.75, 0.85, 1.0), "key": Color(1.0, 0.78, 0.2), "friend": Color(0.3, 1.0, 0.5), "tower": Color(1.0, 0.78, 0.2), "sniper": Color(1.0, 0.3, 0.2), "door": Color(0.3, 1.0, 0.5)}[g[3]]
		var s := D18Shapes.new()  # a plain mark until step 6 brings the real things
		s.box("m", Vector3.ONE * 0.34, Vector3(0, 1.1, 0), Basis(Vector3(1, 0, 1).normalized(), 0.95))
		var m := MeshInstance3D.new()
		m.mesh = s.mesh({"m": D18Shapes.material(color, 0.4, 0.0, 1.6)})
		n.add_child(m)
		add_child(n)
		m.visible = g[3] == "key" or g[3] == "pistol" and not D22Pistol.allowed()  # (else the real one is there)
		_marks.append(n)
	_show()


static func place(i: int) -> Vector3:
	var g: Array = D22Plan.GOALS[i]
	return g[1] + Vector3.UP * int(g[2]) * D22Plan.STORY


## The next one of the list. The keys only with [d22_story] keys = true.
func open() -> Array[int]:
	for i in D22Plan.GOALS.size():
		if not done.has(i) and (D22Plan.GOALS[i][3] != "key" or D22Story.allowed() and bool(Config.value("d22_story", "keys"))):
			return [i]
	return []


## Where a goal really is.
func where(i: int) -> Vector3:
	return moved.get(i, place(i))


## Done (D22Story says so for the friends, the sniper and the door).
func reach(i: int) -> void:
	if done.has(i):
		return
	done[i] = true
	AudioCues.play(str(Config.value("d22_map", "cue")), 1.0)
	reached.emit(i)
	_show()
	goal = -1
	line = []


func _show() -> void:
	var now := open()
	for i in _marks.size():
		_marks[i].visible = i in now


func _process(delta: float) -> void:
	if walk == null or walk.ui == null:
		return
	_turn += delta
	var now := open()
	for i in now:
		_marks[i].rotation.y = _turn * 1.5
		var kind := str(D22Plan.GOALS[i][3])
		if walk.at.distance_to(_marks[i].position) < {"pistol": 1.3, "key": 1.3, "tower": 3.5}.get(kind, 0.0):
			reach(i)
			return
		if int(D22Plan.GOALS[i][2]) > 2 or walk.at.y > 14.0:  # no way on foot: straight there
			goal = i
			line = []
			metres = walk.at.distance_to(where(i))
			return
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_take(now)
	_wait -= delta
	if _wait <= 0.0 and not now.is_empty() and not walk.busy:
		_wait = float(Config.value("d22_map", "again"))
		var from := walk.at
		var l := walk.level()
		var r := walk.palace.routes.twin()  # (its own grids: the guards look for ways in the others at the same time)
		var there := now.map(func(i: int) -> Vector3: return where(i))
		_task = WorkerThreadPool.add_task(func() -> void:
			var all: Array = []
			for k in now.size():
				var i := now[k]
				var w := r.way(l, from, int(D22Plan.GOALS[i][2]), there[k])
				all.append([i, w, D22Routes.length(w) if not w.is_empty() else INF])
			_found = all)


## The nearest one; it changes only when another is clearly nearer.
func _take(now: Array[int]) -> void:
	var best: Array = []
	var mine: Array = []
	for f: Array in _found:
		if f[0] not in now or f[2] == INF:
			continue
		if best.is_empty() or f[2] < best[2]:
			best = f
		if f[0] == goal:
			mine = f
	if best.is_empty():  # no way on foot from here: at least where it is
		line = []
		if not now.is_empty():
			goal = now[0]
			metres = walk.at.distance_to(where(goal))
		return
	if not mine.is_empty() and mine[2] < best[2] + float(Config.value("d22_map", "stay")):
		best = mine
	goal = best[0]
	line = best[1]
	metres = best[2]


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
