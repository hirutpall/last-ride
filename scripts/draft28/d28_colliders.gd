@tool
class_name D28Colliders
extends RefCounted
## Draft 28: finds meshes without a collider and gives them one. Used by
##   scripts/tools/add_colliders.gd       (editor: File > Run) for the scenes under res://scenes
##   scripts/tools/collider_import.gd     (Import dock > Import Script) for .glb / .fbx files from Blender
##   D28Props                             (the running game) for what the road builder makes
## Walls, floors, houses: the exact mesh (trimesh), static only. Things up to `prop` metres: one convex hull (cheap).
## Left out: SKIP names, see-through things, small clutter, skinned figures, whatever already belongs to a body.
## Collision by name also works, as everywhere in Godot: "-nocol" anywhere in a name leaves it out.

const SKIP := ["leaf", "leaves", "foliage", "grass", "bush", "decal", "particle", "smoke", "fire", "flame", "sky", "cloud", "glow", "halo", "light", "lamp_ring", "shadow",
	"wire", "cable", "rope", "cloth", "flag", "sign", "poster", "text", "label", "marker", "water", "paint", "stain", "blood", "glass_shard", "insulator", "nocol"]
const BUILT := ["wall", "floor", "ground", "road", "house", "building", "roof", "stair", "ramp", "bridge", "arch", "gate", "terrain", "level"]


## Gives `root` its colliders. options: prop (m), least (m: smaller things are clutter), layer, owner (Node, to be saved),
## dry (only tells). Returns one line for every mesh it looked at that has none.
static func fill(root: Node, options := {}) -> PackedStringArray:
	var told := PackedStringArray()
	var made := {}
	for n: Node in ([root] if root is MeshInstance3D else []) + root.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if options.get("owner") and m.owner != options.owner and m != root:
			continue   # (belongs to a scene of its own: done there)
		var why := skip(m, root, float(options.get("least", 0.35)))
		if why == "has":
			continue
		if why != "":
			told.append("left out  %s (%s)" % [root.get_path_to(m) if m != root else m.name, why])
			continue
		var kind := kind_of(m, root, float(options.get("prop", 4.0)))
		told.append("%-8s  %s" % [kind, root.get_path_to(m) if m != root else m.name])
		if options.get("dry", false):
			continue
		var key := [m.mesh, kind]
		if not made.has(key):
			made[key] = m.mesh.create_trimesh_shape() if kind == "trimesh" else m.mesh.create_convex_shape(true, true)
		if made[key] == null:
			told[-1] += "  (no triangles)"
			continue
		var body := StaticBody3D.new()
		body.name = String(m.name) + "_body"
		body.collision_layer = int(options.get("layer", 1 if kind == "trimesh" else 1 << 4))
		body.collision_mask = 0
		var c := CollisionShape3D.new()
		c.name = "Shape"
		c.shape = made[key]
		body.add_child(c)
		m.add_child(body)
		var own: Node = options.get("owner")
		if own:
			body.owner = own
			c.owner = own
	told.append_array(D28Stairs.fill(root, options))      # a smooth ramp over every staircase
	return told


## "" = it needs a collider, "has" = it has one, else why it gets none.
static func skip(m: MeshInstance3D, root: Node, least: float) -> String:
	if m.mesh == null or m.mesh.get_surface_count() == 0:
		return "no mesh"
	if m.skin != null or m.get_parent() is Skeleton3D:
		return "figure: needs a capsule on a CharacterBody3D (D28Solid.person)"
	var up: Node = m
	while up != null:
		if up is CollisionObject3D:
			return "has"
		if up == root:
			break
		up = up.get_parent()
	if m.find_children("*", "CollisionShape3D", true, false).size() > 0:
		return "has"
	var called := String(m.name).to_lower()
	for word: String in SKIP:
		if word in called:
			return "name: " + word
	var size := place(m, root) * m.mesh.get_aabb()
	if maxf(maxf(size.size.x, size.size.y), size.size.z) < least:
		return "small clutter"
	var clear := true
	for s in m.mesh.get_surface_count():
		var mat: Material = m.material_override if m.material_override else m.get_surface_override_material(s) if m.get_surface_override_material(s) else m.mesh.surface_get_material(s)
		clear = clear and mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
	if clear:
		return "see-through"
	for c: Node in root.find_children("*", "CollisionShape3D", true, false):   # most of it lies in a shape made by hand (the auto)
		var shape := (c as CollisionShape3D).shape
		if shape == null or shape is ConcavePolygonShape3D or c.get_parent().get_parent() is MeshInstance3D:
			continue
		var both := (place(c, root) * shape.get_debug_mesh().get_aabb()).grow(0.1).intersection(size.grow(0.02))
		if both.get_volume() > size.grow(0.02).get_volume() * 0.5:
			return "has"
	return ""


## Where `n` stands in `root` (also when the scene is not in the tree, as in the editor script).
static func place(n: Node3D, root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var up: Node = n
	while up is Node3D:
		t = (up as Node3D).transform * t
		if up == root:
			break
		up = up.get_parent()
	return t


static func kind_of(m: MeshInstance3D, root: Node, prop: float) -> String:
	var called := String(m.name).to_lower()
	for word: String in BUILT:
		if word in called:
			return "trimesh"
	var s := place(m, root).basis.get_scale() * m.mesh.get_aabb().size
	return "trimesh" if maxf(maxf(s.x, s.y), s.z) > prop else "convex"
