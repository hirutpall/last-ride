class_name D26Stall
extends Node3D
## Draft 26: what the Blender stalls of the first map share (stop 2 and later ones): their
## meshes, light pictures and materials. A stall sets `tag` (the files' name, for example
## "mallige") and `section` (its section in data/draft4.cfg, with baked, own_light, glow,
## corners). The files: scripts/tools/make_map1_meshes.gd.

const PARTS := "res://assets/models/map1/"
const PICS := "res://assets/textures/map1/"

var tag := ""
var section := ""


func v(key: String) -> Variant:
	return Config.value(section, key)


## One piece as a MeshInstance3D under `to`, drawn up to `far` metres (0 = always).
func piece(part: String, to: Node3D, far: float) -> MeshInstance3D:
	var mi := make(tag, section, part)
	mi.visibility_range_end = far
	if part != "outside":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(mi)
	return mi


static func make(files: String, sec: String, part: String) -> MeshInstance3D:
	var name_ := files + ("_low" if D19Detail.low() else "")
	var mesh: ArrayMesh = load(PARTS + name_ + "_" + part + ".res")
	var mi := MeshInstance3D.new()
	mi.name = part.to_pascal_case()
	mi.mesh = mesh
	for i in mesh.get_surface_count():
		mi.set_surface_override_material(i, look(name_, sec, part, mesh.surface_get_name(i)))
	return mi


static func look(files: String, sec: String, part: String, kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d26_baked.gdshader")
	if part in ["inside", "outside"]:
		m.set_shader_parameter("light_map", load(PICS + files + "_" + part + ".res"))
	var room := part == "inside"
	m.set_shader_parameter("baked", float(Config.value(sec, "baked")) if room and kind != "glow" else 0.0)
	m.set_shader_parameter("shade", float(Config.value(sec, "corners")) if part == "outside" else 0.0)
	m.set_shader_parameter("own", float(Config.value(sec, "own_light")) if room else 1.0)
	m.set_shader_parameter("glow", float(Config.value(sec, "glow")) if kind == "glow" else 0.0)
	m.set_shader_parameter("rough", {"gold": 0.35, "shine": 0.3}.get(kind, 0.8))
	m.set_shader_parameter("metal", 0.35 if kind == "gold" else 0.0)
	return m


func solid(size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	body.position = at
	body.add_child(c)
	add_child(body)
