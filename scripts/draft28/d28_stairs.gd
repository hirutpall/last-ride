@tool
class_name D28Stairs
extends RefCounted
## Draft 28: one smooth ramp over every staircase, so that the capsule glides up and down; the steps themselves stay solid only
## for the feet (layer 2, foot_detail; D28Limbs). Used by D28Colliders.fill (Blender levels: scripts/tools/add_colliders.gd,
## collider_import.gd). The stairs of the palace are built by D22Palace._flight in the same way.
## A staircase = a mesh whose name has "stair" or "step" in it, or one with four and more treads that rise evenly.

const FOOT := 1 << 1


## The treads of `m` in the space of `root`: {way, across, y0, y1, a0, a1, a2, w0, w1, steps}, or {} when it is no staircase.
static func measure(m: MeshInstance3D, root: Node, named := false) -> Dictionary:
	var place := D28Colliders.place(m, root)
	var f := m.mesh.get_faces()
	var treads := {}      # height (cm) -> [area, middle x area, points]
	var y0 := INF
	for i in range(0, f.size(), 3):
		var a := place * f[i]
		var b := place * f[i + 1]
		var c := place * f[i + 2]
		y0 = minf(y0, minf(a.y, minf(b.y, c.y)))
		var n := (c - a).cross(b - a)
		if n.length() < 0.0001 or n.normalized().y < 0.95:
			continue
		var key := roundi((a.y + b.y + c.y) / 3.0 * 50.0)
		var t: Array = treads.get(key, [0.0, Vector3.ZERO, PackedVector3Array()])
		t[0] += n.length()
		t[1] += (a + b + c) / 3.0 * n.length()
		var points: PackedVector3Array = t[2]
		points.append_array([a, b, c])
		t[2] = points
		treads[key] = t
	var keys := treads.keys()
	keys.sort()
	if keys.size() < (2 if named else 4):
		return {}
	var rises := []
	for i in range(1, keys.size()):
		rises.append((keys[i] - keys[i - 1]) / 50.0)
	if rises.max() > 0.45 or rises.min() < 0.06 or not named and rises.max() - rises.min() > 0.06:
		return {}
	var low: Array = treads[keys[0]]
	var high: Array = treads[keys[-1]]
	var way: Vector3 = high[1] / high[0] - low[1] / low[0]
	way.y = 0.0
	if way.length() < 0.2:
		return {}
	way = way.normalized()
	if absf(way.x) > 0.98 or absf(way.z) > 0.98:
		way = Vector3(signf(way.x), 0, 0) if absf(way.x) > 0.98 else Vector3(0, 0, signf(way.z))
	var across := way.cross(Vector3.UP)
	var a0 := INF
	var a1 := INF
	var a2 := -INF
	var w0 := INF
	var w1 := -INF
	for p in (low[2] as PackedVector3Array):
		a0 = minf(a0, p.dot(way))
		w0 = minf(w0, p.dot(across))
		w1 = maxf(w1, p.dot(across))
	for p in (high[2] as PackedVector3Array):
		a1 = minf(a1, p.dot(way))
		a2 = maxf(a2, p.dot(way))
	if a1 <= a0:
		return {}
	return {"way": way, "across": across, "y0": y0, "y1": keys[-1] / 50.0, "a0": a0, "a1": a1, "a2": a2, "w0": w0, "w1": w1, "steps": keys.size()}


## The ramp: from the front edge of the first step (on the floor) to the front edge of the last one, then flat to its end.
static func wedge(s: Dictionary) -> ConvexPolygonShape3D:
	var out := PackedVector3Array()
	for w: float in [s.w0, s.w1]:
		for e: Array in [[s.a0, s.y0], [s.a1, s.y1], [s.a2, s.y1], [s.a2, s.y0]]:
			out.append(s.way * float(e[0]) + s.across * w + Vector3.UP * float(e[1]))
	var c := ConvexPolygonShape3D.new()
	c.points = out
	return c


static func _named(m: Node) -> bool:
	var n := String(m.name).to_lower()
	return "stair" in n or "step" in n


## Ramps for all staircases under `root`. options as in D28Colliders.fill (layer, owner, dry). Returns what it did.
static func fill(root: Node, options := {}) -> PackedStringArray:
	var told := PackedStringArray()
	for n: Node in ([root] if root is MeshInstance3D else []) + root.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh == null or m.skin != null or m.has_node("StairRamp") or options.get("owner") and m.owner != options.owner and m != root:
			continue
		var called := String(m.name).to_lower()
		if not _named(m) and D28Colliders.SKIP.any(func(w: String) -> bool: return w in called):
			continue
		var s := measure(m, root, _named(m))
		if s.is_empty():
			continue
		var slope := rad_to_deg(atan2(s.y1 - s.y0, s.a1 - s.a0))
		told.append("stairs    %s: %d steps, %.0f degrees%s" % [m.name, s.steps, slope, "  TOO STEEP to walk (45)" if slope > 45.0 else ""])
		if options.get("dry", false):
			continue
		var treads := false
		for c: Node in m.find_children("*", "CollisionShape3D", true, false):       # the jagged ones: for the feet only
			var b := c.get_parent() as CollisionObject3D
			if b:
				b.collision_layer = FOOT
				b.collision_mask = 0
				treads = true
		var own: Node = options.get("owner")
		var ramp := StaticBody3D.new()
		ramp.name = "StairRamp"
		ramp.collision_layer = int(options.get("layer", 1))
		ramp.collision_mask = 0
		var shape := CollisionShape3D.new()
		shape.name = "Shape"
		shape.shape = wedge(s)
		ramp.add_child(shape)
		m.add_child(ramp)
		ramp.transform = D28Colliders.place(m, root).affine_inverse()
		if own:
			ramp.owner = own
			shape.owner = own
		if not treads:
			var feet := StaticBody3D.new()
			feet.name = "StairTreads"
			feet.collision_layer = FOOT
			feet.collision_mask = 0
			var t := CollisionShape3D.new()
			t.name = "Shape"
			t.shape = m.mesh.create_trimesh_shape()
			feet.add_child(t)
			m.add_child(feet)
			if own:
				feet.owner = own
				t.owner = own
	return told
