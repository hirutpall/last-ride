class_name D37Near
extends Node3D
## The buildings upgrade on the whole island: the pieces of D37Kit cost little memory and few drawings. Every block is cut in parts ("chunks").
## Round the camera ([d37_kit] mid) a chunk is shown with all its pieces, further off (to `far`) as ONE plain mesh. There is only one MultiMesh
## for each kind of piece on the whole island; it is filled again when another chunk comes near (_fill). The same for letters: `words` of them.

var isle: D24Island
var chunks: Array = []       # {mid, plain: MeshInstance3D, sets: {piece: PackedFloat32Array}, near}
var letters: Array = []      # {at, out, text, size, color}
var slow := 0.0              # the longest filling (ms), for tests
var _kinds := {}             # piece -> MultiMeshInstance3D
var _labels: Array[Label3D] = []
var _was := Vector3.INF
var _arrays := {}            # piece -> the arrays of its plain mesh
var _todo: Array = []        # for each chunk [piece, place, paint] (only the other threads read it)
var _task := -1
var _taken := 0
var _ready_ones: Array = []
var _lock := Mutex.new()


static func of(island: D24Island) -> D37Near:
	var n: D37Near = island.get_node_or_null("D37Near")
	if n == null:
		n = D37Near.new()
		n.name = "D37Near"
		n.isle = island
		island.add_child(n)
	return n


## One part of a block: {piece: [[Transform3D, Color]]}. Its plain mesh is worked out by another thread (_work) and comes a moment later.
func add(pieces: Dictionary, named: String) -> void:
	var box := AABB()
	var any := false
	var sets := {}
	var todo: Array = []
	for name_: String in pieces:
		var a := PackedFloat32Array()
		var i := 0
		for e: Array in pieces[name_]:
			var t: Transform3D = e[0]
			var c: Color = e[1]
			box = box.expand(t.origin) if any else AABB(t.origin, Vector3.ZERO)
			any = true
			a.append_array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z, c.r, c.g, c.b, fmod(i * 0.37, 1.0)])
			i += 1
			if name_ in D37Kit.BIG:
				todo.append([name_, t, c])
				if not _arrays.has(name_):
					_arrays[name_] = D37Kit.piece(name_ + "_far").surface_get_arrays(0)
		sets[name_] = a
	chunks.append({"mid": box.get_center(), "plain": null, "sets": sets, "near": false, "name": named})
	_todo.append(todo)


## All of them have been told: begin.
func begin() -> void:
	_task = WorkerThreadPool.add_group_task(_work, chunks.size(), 2, false, "D37Near")


func _work(k: int) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	var paints := {}
	for e: Array in _todo[k]:
		var a: Array = _arrays[e[0]]
		var t: Transform3D = e[1]
		var c: Color = e[2]
		var key: String = e[0] + c.to_html()
		if not paints.has(key):
			var own: PackedColorArray = a[Mesh.ARRAY_COLOR].duplicate()
			for i in own.size():
				var q := own[i]
				if q.a > 0.3 and q.g < 0.004 and q.r > 0.1 and absf(q.r - q.b) < 0.01:      # (as in shaders/d37_house)
					own[i] = Color(c.r * q.r, c.g * q.r, c.b * q.r, q.a)
			paints[key] = own
		var first := points.size()
		points.append_array(t * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		normals.append_array(Transform3D(t.basis.orthonormalized(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		colors.append_array(paints[key])
		var at := index.size()
		var from: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		index.append_array(from)
		for i in range(at, index.size()):
			index[i] += first
	var out := []
	if not points.is_empty():
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = points
		out[Mesh.ARRAY_NORMAL] = normals
		out[Mesh.ARRAY_COLOR] = colors
		out[Mesh.ARRAY_INDEX] = index
	_lock.lock()
	_ready_ones.append([k, out])
	_lock.unlock()


## One plain mesh a frame.
func _take() -> void:
	_lock.lock()
	var e: Array = _ready_ones.pop_back() if not _ready_ones.is_empty() else []
	_lock.unlock()
	if e.is_empty():
		return
	_taken += 1
	var c: Dictionary = chunks[e[0]]
	if not (e[1] as Array).is_empty():
		var m := MeshInstance3D.new()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, e[1])
		m.mesh = mesh
		m.name = c["name"]
		m.material_override = isle._kit_mat
		m.layers = 1 | 4
		m.visibility_range_end = D37Kit.two("far")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = not c["near"]
		add_child(m)
		c["plain"] = m
	if _taken == chunks.size():
		_end()
		_arrays.clear()
		_todo.clear()
		print("[D37Near] %d plain meshes ready %d ms after the game began (d37_near.gd)" % [_taken, Time.get_ticks_msec()])


func _end() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -1


func _exit_tree() -> void:
	_end()


func _process(_delta: float) -> void:
	if _task >= 0:
		_take()
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(_was) < 2.0:
		return
	_was = cam.global_position
	var far := D37Kit.two("mid")
	var changed := _kinds.is_empty()
	for c: Dictionary in chunks:
		var near: bool = _was.distance_to(c["mid"]) < far + (4.0 if c["near"] else 0.0)
		if near != c["near"]:
			c["near"] = near
			if c["plain"]:
				(c["plain"] as MeshInstance3D).visible = not near
			changed = true
	if changed:
		var t := Time.get_ticks_usec()
		_fill()
		slow = maxf(slow, (Time.get_ticks_usec() - t) / 1000.0)
	_write()


func _fill() -> void:
	var all := {}
	for c: Dictionary in chunks:
		if c["near"]:
			for name_: String in c["sets"]:
				var a: PackedFloat32Array = all.get(name_, PackedFloat32Array())
				a.append_array(c["sets"][name_])
				all[name_] = a      # (a packed array in a dictionary is a copy)
	for name_: String in all:
		if not _kinds.has(name_):
			var n := MultiMeshInstance3D.new()
			n.multimesh = MultiMesh.new()
			n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			n.multimesh.use_custom_data = true
			n.multimesh.mesh = D37Kit.piece(name_)
			n.name = name_
			n.material_override = isle._kit_mat
			n.layers = 1 | 4
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if name_ in D37Kit.SHADOWS else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
			_kinds[name_] = n
	for name_: String in _kinds:
		var n: MultiMeshInstance3D = _kinds[name_]
		n.visible = all.has(name_)
		if n.visible:
			n.multimesh.instance_count = (all[name_] as PackedFloat32Array).size() / 16
			n.multimesh.buffer = all[name_]


## The letters nearest to the camera.
func _write() -> void:
	var far := D37Kit.two("near") + 10.0
	var list := letters.filter(func(e: Dictionary) -> bool: return _was.distance_to(e["at"]) < far * maxf(e["size"], 1.0))
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _was.distance_to(a["at"]) / a["size"] < _was.distance_to(b["at"]) / b["size"])
	var most := int(D37Kit.two("words"))
	while _labels.size() < mini(most, list.size()):
		var l := Label3D.new()
		l.font_size = 64
		l.outline_size = 0
		l.shaded = true
		add_child(l)
		_labels.append(l)
	var free := _labels.duplicate()
	var wanted := list.slice(0, _labels.size())
	for l: Label3D in _labels:      # (who already shows one of them keeps it)
		var e: Dictionary = l.get_meta("e", {})
		if not e.is_empty() and wanted.has(e):
			wanted.erase(e)
			free.erase(l)
	for l: Label3D in free:
		l.visible = not wanted.is_empty()
		var e: Dictionary = wanted.pop_front() if l.visible else {}
		l.set_meta("e", e)
		if l.visible:
			l.text = e["text"]
			l.pixel_size = e["size"] * 0.0048
			l.modulate = e["color"]
			l.position = e["at"]
			l.basis = Basis(Vector3.UP.cross(e["out"]), Vector3.UP, e["out"])
