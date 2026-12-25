class_name D19Door
extends RefCounted
## Designer's wish (with Draft 20): they kick the doors of the wrecks open before they
## crawl out ([d19_crawl] kick, door_*). The doors are cut out of the wreck's own mesh
## (D19Damage level 4), so closed they look exactly as before; behind them is a dark cabin.
##   await D19Door.prepare(car)       # once a design, while the map is built (after D19Damage)
##   D19Door.fit(car)                 # the wreck gets its two loose doors, closed
##   D19Door.kick(car, -1.0, 1)       # -1 = left, 1 = right; blow 1 dents it, blow 2 opens it
##   D19Door.take_off(car)            # RETRY: as before

const HINGE := Vector3(0.9, 0.0, -0.72)
const FROM := -0.72  # the door along the car (z)
const TO := 0.385

static var _meshes := {}  # look -> [body without doors, left door, right door]


static func on() -> bool:
	return D19Crawl.on() and bool(Config.value("d19_crawl", "kick"))


static func prepare(car: D18Supercar) -> void:
	var key := str(car._look)
	if _meshes.has(key):
		return
	var base: ArrayMesh = D18Supercar._built[key][0]
	var wreck: ArrayMesh = D19Damage._meshes[key][3]
	var out: Array[ArrayMesh] = [ArrayMesh.new(), ArrayMesh.new(), ArrayMesh.new()]
	var back := SurfaceTool.new()
	var backs: Array[SurfaceTool] = []
	for i in 2:
		back = SurfaceTool.new()
		back.begin(Mesh.PRIMITIVE_TRIANGLES)
		backs.append(back)
	for i in base.get_surface_count():
		var v: PackedVector3Array = base.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		var a := wreck.surface_get_arrays(i)
		var bent: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var index := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] != null:
			index = a[Mesh.ARRAY_INDEX]
		if index.is_empty():
			index = PackedInt32Array(range(v.size()))
		var glass := _is_glass(base.surface_get_material(i))
		var parts: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
		for t in range(0, index.size(), 3):
			var mid := (v[index[t]] + v[index[t + 1]] + v[index[t + 2]]) / 3.0
			var to := 0
			if _in_door(mid, glass):
				to = 1 if mid.x < 0.0 else 2
				# Its inside: the same, turned over, a little farther in.
				for k: int in [0, 2, 1]:
					var p := bent[index[t + k]]
					backs[to - 1].add_vertex(p - Vector3(signf(p.x) * 0.045, 0, 0))
			for k in 3:
				parts[to].append(index[t + k])
		for k in 3:
			if parts[k].is_empty():
				continue
			a[Mesh.ARRAY_INDEX] = parts[k]
			out[k].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			out[k].surface_set_material(out[k].get_surface_count() - 1, wreck.surface_get_material(i))
		if v.size() > 1500:
			await car.get_tree().process_frame
	var dark := D18Shapes.material(Color(0.03, 0.03, 0.034), 0.9)
	for i in 2:
		backs[i].generate_normals()
		backs[i].commit(out[i + 1])
		out[i + 1].surface_set_material(out[i + 1].get_surface_count() - 1, dark)
	_cabin(out[0], dark)
	_meshes[key] = out


## `p` is a place on the car as it was before the crash.
static func _in_door(p: Vector3, glass: bool) -> bool:
	if p.z < FROM or p.z > TO or p.y < 0.3:
		return false
	var x := absf(p.x)
	if glass:
		return p.z < 0.36 and x > 0.84 * D18Supercar._curve(D18Supercar.CABIN, p.z)
	return x > 0.7


static func _is_glass(m: Material) -> bool:
	if m.resource_name == "cglass":  # (Draft 27)
		return true
	return m is ShaderMaterial and (m.get_shader_parameter("color") as Color).get_luminance() < 0.03 and float(m.get_shader_parameter("flake")) == 0.0


## The cabin seen through the door: a dark box that shows only its far walls, two seats.
static func _cabin(to: ArrayMesh, dark: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lo := Vector3(-0.7, 0.2, -0.86)
	var hi := Vector3(0.7, 0.93, 0.62)
	for axis: int in [1, 2]:
		for far: bool in [false, true]:
			var o := lo
			o[axis] = hi[axis] if far else lo[axis]
			var u := Vector3(hi.x - lo.x, 0, 0)
			var w := Vector3.ZERO
			w[3 - axis] = hi[3 - axis] - lo[3 - axis]
			for q: Vector3 in [o, o + u, o + u + w, o, o + u + w, o + w]:
				st.add_vertex(q)
	st.generate_normals()
	st.commit(to)
	var m := dark.duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	to.surface_set_material(to.get_surface_count() - 1, m)


# --- on the car ----------------------------------------------------------------------------

static func fit(car: D18Supercar) -> void:
	var key := str(car._look)
	if not on() or not _meshes.has(key) or car.has_meta("doors"):
		return
	(car._body.get_child(0) as MeshInstance3D).mesh = _meshes[key][0]
	var doors := {}
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var hinge := Node3D.new()
		hinge.position = HINGE * Vector3(side, 1, 1)
		car._body.add_child(hinge)
		var mi := MeshInstance3D.new()
		mi.mesh = _meshes[key][i + 1]
		mi.position = -hinge.position
		hinge.add_child(mi)
		doors[side] = {"hinge": hinge, "open": false}
	car.set_meta("doors", doors)


static func take_off(car: D18Supercar) -> void:
	if not car.has_meta("doors"):
		return
	for d: Dictionary in (car.get_meta("doors") as Dictionary).values():
		if d.has("tween"):
			(d.tween as Tween).kill()
		(d.hinge as Node3D).queue_free()
	car.remove_meta("doors")


static func is_open(car: D18Supercar, side: float) -> bool:
	return not car.has_meta("doors") or bool(car.get_meta("doors")[side].open)


static func kick(car: D18Supercar, side: float, blow: int) -> void:
	if is_open(car, side):
		return
	var d: Dictionary = car.get_meta("doors")[side]
	var hinge: Node3D = d.hinge
	if d.has("tween"):
		(d.tween as Tween).kill()
	var t := hinge.create_tween()
	d.tween = t
	var wide := deg_to_rad(float(Config.value("d19_crawl", "door_angle"))) * side
	if blow < 2:  # it gives, but still hangs in the lock
		t.tween_property(hinge, "rotation:y", 0.2 * side, 0.05)
		t.tween_property(hinge, "rotation:y", 0.08 * side, 0.16).set_trans(Tween.TRANS_BACK)
		AudioCues.play("heavy_hit", 0.7)
		AudioCues.play("door_slam", 1.15)
		_shards(car, side, 5)
		return
	d.open = true
	# It flies open, hits its stop, comes back a little and hangs crooked.
	t.tween_property(hinge, "rotation:y", wide * 1.12, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(hinge, "rotation:y", wide * 0.82, 0.22).set_trans(Tween.TRANS_SINE)
	t.tween_property(hinge, "rotation:y", wide, 0.3).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(hinge, "rotation:z", -0.07 * side, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	AudioCues.play("car_crash_2", 1.35)
	AudioCues.play("door_slam", 0.7)
	AudioCues.play("glass_break", 1.1)
	_shards(car, side, 22)


static func _shards(car: D18Supercar, side: float, many: int) -> void:
	var p := CPUParticles3D.new()
	p.amount = many
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.9
	p.local_coords = false
	p.direction = Vector3(side, 0.35, 0)
	p.spread = 40.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 5.0
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.012, 0.035)
	var mat := D18Shapes.material(Color(0.62, 0.7, 0.73), 0.2)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box.material = mat
	p.mesh = box
	p.position = Vector3(side * 0.95, 0.6, -0.1)
	p.emitting = false
	car.add_child(p)
	p.restart()
	car.get_tree().create_timer(2.0).timeout.connect(p.queue_free)
