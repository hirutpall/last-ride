class_name D19Damage
extends RefCounted
## Draft 19 M1: visible damage on a supercar. The car's own mesh is bent
## (dents, a pushed-in nose, a loose wing, a dead tail light), so damage costs
## no extra triangles. The bent meshes are made once, while the map is built.
##   await D19Damage.prepare(car)          # levels 1..3 (4 = wreck), a frame each
##   D19Damage.show(car, 2)                # 0 = as new


static var _meshes := {}  # look -> [level 1, level 2, level 3]


static func prepare(car: D18Supercar, most := 3) -> void:
	var key := str(car._look)
	var list: Array = _meshes.get_or_add(key, [])
	var base: ArrayMesh = D18Supercar._built[key][0]
	for level in range(list.size() + 1, most + 1):
		var out := ArrayMesh.new()
		for i in base.get_surface_count():
			var a := base.surface_get_arrays(i)
			_bend(a, level, base.surface_get_material(i))
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			out.surface_set_material(i, base.surface_get_material(i) if level < 4 else _dead(base.surface_get_material(i)))
			if (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() > 1500:
				await car.get_tree().process_frame
		list.append(out)
		await car.get_tree().process_frame


static func show(car: D18Supercar, level: int) -> void:
	var key := str(car._look)
	var body := car._body.get_child(0) as MeshInstance3D
	body.mesh = D18Supercar._built[key][0] if level <= 0 or not _meshes.has(key) else _meshes[key][mini(level, _meshes[key].size()) - 1]


## Level 4, the wreck at the blockade: scraped dull paint, burst glass, dead lamps.
static func _dead(m: Material) -> Material:
	var d := m.duplicate() as Material
	if d is ShaderMaterial:
		var c: Color = d.get_shader_parameter("color")
		var glass := c.get_luminance() < 0.03 and float(d.get_shader_parameter("flake")) == 0.0
		d.set_shader_parameter("color", Color(0.3, 0.34, 0.36) if glass else c.darkened(0.45))
		d.set_shader_parameter("rough", 0.75)
		d.set_shader_parameter("gloss", 0.15)
		d.set_shader_parameter("night", 1.0)
	elif d.resource_name == "paint":  # (Draft 27: the cars made in Blender)
		d.albedo_color = Color(0.5, 0.5, 0.5)
		d.roughness = 0.75
		d.clearcoat_enabled = false
	elif d.resource_name == "cglass":
		d.vertex_color_use_as_albedo = false
		d.albedo_color = Color(0.3, 0.34, 0.36)
		d.roughness = 0.7
	elif d.resource_name == "glow":
		d.albedo_color = Color(0.12, 0.12, 0.12)
	elif d is StandardMaterial3D and d.emission_enabled:
		d.emission_enabled = false
		d.albedo_color = (d.albedo_color as Color).darkened(0.7)
	return d


## Where a point of the body goes. It depends only on the point, so parts that
## touch stay together.
static func _bend(a: Array, level: int, mat: Material) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var amount: float = [0.0, 0.55, 1.0, 1.7, 2.7][level]
	var tail := mat is StandardMaterial3D and ((mat as StandardMaterial3D).emission_enabled or mat.resource_name == "glow")
	for i in v.size():
		var p := v[i]
		var q := p
		# Creases: folds running across the body.
		var fold := absf(sin(p.x * 5.1 + p.z * 3.7 + p.y * 2.0)) + 0.6 * absf(sin(p.z * 8.3 - p.x * 6.1))
		# Hurt most: the left front, the left tail, the right door at level 2+.
		var hurt := 0.2 + 1.0 * smoothstep(-0.9, -2.1, p.z) + 0.95 * smoothstep(0.9, 2.1, p.z) * smoothstep(0.5, -0.6, p.x)
		if level >= 2:
			hurt += 0.8 * smoothstep(0.9, 2.1, p.z) * smoothstep(-0.2, 0.7, p.x)
		var dent := amount * hurt * fold
		q.x -= signf(p.x) * minf(absf(p.x), 1.0) * dent * 0.085
		q.y -= dent * 0.05 * smoothstep(0.35, 0.8, p.y)
		# The nose is pushed in and up, the left side more.
		var nose := smoothstep(-1.75, -2.25, p.z)
		q.z += nose * amount * (0.24 - 0.09 * p.x)
		q.y += smoothstep(-1.0, -1.5, p.z) * smoothstep(-2.2, -1.5, p.z) * smoothstep(0.55, 0.7, p.y) * amount * 0.09
		# The tail's left corner is pushed in.
		q.z -= smoothstep(1.75, 2.2, p.z) * smoothstep(0.4, -0.8, p.x) * amount * 0.16
		if p.z > 1.9 and p.y > 0.885:  # the wing: loose at one end
			q.y += (0.8 - p.x) * 0.1 * amount
			q.z += (0.8 - p.x) * 0.07 * amount
		if level >= 3:  # the roof comes down
			q.y -= smoothstep(0.85, 1.15, p.y) * (0.07 + 0.05 * fold) * smoothstep(1.7, 1.0, p.z)
		# Half of the tail lamps is dead.
		if tail and p.z > 1.5 and (p.x < -0.02 or level >= 3):
			q = Vector3(0, 0.5, 1.6)
		v[i] = q
		if n.size() > i:
			var k := minf(hurt * amount * 0.4, 0.75)
			n[i] = (n[i] + Vector3(sin(p.z * 13.0 + p.y * 9.0), sin(p.x * 11.0 + p.z * 7.0), sin(p.x * 9.0 - p.y * 12.0)) * k).normalized()
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TANGENT] = null


## The hole in the windscreen with cracks round it (in the car's own space).
static func windscreen_hole() -> MeshInstance3D:
	var white := SurfaceTool.new()
	white.begin(Mesh.PRIMITIVE_TRIANGLES)
	var black := SurfaceTool.new()
	black.begin(Mesh.PRIMITIVE_TRIANGLES)
	var on := func(x: float, z: float, lift: float) -> Vector3:
		return Vector3(x, D18Supercar._curve(D18Supercar.ROOF, z) - 0.09 + lift, z)
	var rim := []
	for k in 12:
		var a := TAU * k / 12.0
		var r := 1.0 if k % 2 else 0.72
		rim.append(Vector2(cos(a) * 0.36 * r, -0.62 + sin(a) * 0.2 * r))
	for k in 12:
		var p: Vector2 = rim[k]
		var q: Vector2 = rim[(k + 1) % 12]
		for c: Vector3 in [on.call(0.0, -0.62, 0.1), on.call(p.x, p.y, 0.1), on.call(q.x, q.y, 0.1)]:
			black.set_normal(Vector3.UP)
			black.add_vertex(c)
		var out := p + (p - Vector2(0, -0.62)) * (0.9 if k % 2 else 0.6)
		out.x = clampf(out.x, -0.6, 0.6)
		out.y = clampf(out.y, -0.93, -0.22)
		var wide := (out - p).orthogonal().normalized() * 0.007
		for c: Vector3 in [on.call(p.x - wide.x, p.y - wide.y, 0.115), on.call(p.x + wide.x, p.y + wide.y, 0.115), on.call(out.x, out.y, 0.115),
				on.call(p.x - wide.x, p.y - wide.y, 0.115), on.call(q.x - wide.x, q.y - wide.y, 0.115), on.call(q.x + wide.x, q.y + wide.y + 0.012, 0.115)]:
			white.set_normal(Vector3.UP)
			white.add_vertex(c)
	var mesh := ArrayMesh.new()
	for item: Array in [[black, Color(0.002, 0.002, 0.003)], [white, Color(0.8, 0.86, 0.9)]]:
		(item[0] as SurfaceTool).commit(mesh)
		var m := D18Shapes.material(item[1])
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.surface_set_material(mesh.get_surface_count() - 1, m)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return mi
