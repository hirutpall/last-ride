class_name D22Flash
extends MeshInstance3D
## Draft 22: the small flash at the end of a barrel: a short flame (two crossed quads), a star seen from ahead
## and, if [d22_flash] light is not 0, a breath of light round it (one lamp for all guns).
## Called by D22Pistol.trace for every shot, whoever shoots. Shader: shaders/d22_flash.gdshader.

static var _shape: Mesh

var _mat := ShaderMaterial.new()
var _left := 0.0


static func _f(key: String) -> float:
	return float(Config.value("d22_flash", key))


static func allowed() -> bool:
	return Config.has_value("d22_flash", "enabled") and bool(Config.value("d22_flash", "enabled"))


func _init() -> void:
	if _shape == null:
		_shape = _build()
	mesh = _shape
	_mat.shader = load("res://shaders/d22_flash.gdshader")
	_mat.set_shader_parameter("colour", Config.value("d22_flash", "colour"))
	_mat.set_shader_parameter("shine", _f("shine"))
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## One metre long along -z, scaled in `flare`.
static func _build() -> Mesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: Vector3 in [Vector3.RIGHT, Vector3.UP]:
		_quad(s, Color.BLACK, -side * 0.3, side * 0.3, Vector3.FORWARD)
	_quad(s, Color.WHITE, Vector3(-0.36, -0.36, -0.06), Vector3(-0.36, 0.36, -0.06), Vector3.RIGHT * 0.72)
	return s.commit()


static func _quad(s: SurfaceTool, c: Color, a: Vector3, b: Vector3, along: Vector3) -> void:
	for e: Array in [[a, 0, 0], [b, 0, 1], [b + along, 1, 1], [a, 0, 0], [b + along, 1, 1], [a + along, 1, 0]]:
		s.set_color(c)
		s.set_uv(Vector2(e[1], e[2]))
		s.add_vertex(e[0])


## From `p` in the direction `way`; `big`: 1 = a gun without silencer.
func flare(p: Vector3, way: Vector3, big: float, lamp: OmniLight3D) -> void:
	var size := _f("size") * lerpf(_f("silenced"), 1.0, clampf(big, 0.0, 1.0)) * randf_range(0.85, 1.15)
	position = p - way * 0.03
	basis = Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.BACK, randf() * TAU) * Basis.from_scale(Vector3.ONE * size)
	_mat.set_shader_parameter("roll", randf() * TAU)
	_mat.set_shader_parameter("k", 1.0)
	_left = 1.0
	visible = true
	if lamp:
		lamp.position = p + way * 0.15
		lamp.light_energy = _f("light") * lerpf(_f("silenced"), 1.0, clampf(big, 0.0, 1.0))
		lamp.visible = true


func _process(delta: float) -> void:
	if not visible:
		return
	if _left <= 0.0:
		visible = false
		return
	_mat.set_shader_parameter("k", _left)
	_left -= delta / maxf(_f("seconds"), 0.01)
