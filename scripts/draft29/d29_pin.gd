class_name D29Pin
extends Node3D
## Draft 30: the mark he sets on the big map stands in the world too ([d29_pin] in data/draft4.cfg): a pillar of golden light with
## a ring on the ground and a turning diamond. Houses hide it; the small diamond with the metres on the screen (`draw`) shows
## through them. Further away than the camera sees it is drawn nearer and smaller, which looks the same.
## Used by D29Map (Gauhati) and D24Map (island).

const GOLD := Color(1.0, 0.8, 0.25)

var _beam: MeshInstance3D
var _ring: MeshInstance3D
var _gem: MeshInstance3D
var _t := 0.0


static func allowed() -> bool:
	return Config.has_value("d29_pin", "enabled") and bool(Config.value("d29_pin", "enabled"))


static func _f(key: String) -> float:
	return float(Config.value("d29_pin", key))


func _ready() -> void:
	visible = false
	top_level = true
	var pillar := CylinderMesh.new()
	pillar.top_radius = 1.0
	pillar.bottom_radius = 1.0
	pillar.height = 1.0
	pillar.radial_segments = 16
	pillar.rings = 0
	pillar.cap_top = false
	pillar.cap_bottom = false
	_beam = _part(pillar, 0.0)
	var round_ := TorusMesh.new()
	round_.inner_radius = 0.82
	round_.outer_radius = 1.0
	round_.rings = 24
	round_.ring_segments = 4
	_ring = _part(round_, 1.0)
	var gem := SphereMesh.new()      # (four sides, two halves: a diamond)
	gem.radial_segments = 4
	gem.rings = 1
	gem.radius = 0.5
	gem.height = 1.5
	_gem = _part(gem, 1.0)


func _part(m: Mesh, solid: float) -> MeshInstance3D:
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/d30_pin.gdshader")
	s.set_shader_parameter("color", GOLD)
	s.set_shader_parameter("solid", solid)
	s.set_shader_parameter("alpha", _f("alpha") if solid < 0.5 else 0.95)
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = s
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(i)
	return i


## Every frame: where it stands (Vector3.INF: nowhere).
func show_at(p: Vector3, delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	visible = p != Vector3.INF and cam != null and allowed()
	if not visible:
		return
	_t += delta
	var eye := cam.global_position
	var far := Vector2(p.x - eye.x, p.z - eye.z).length()
	var k := minf(1.0, cam.far * 0.8 / maxf(far, 0.1))
	var wide := maxf(_f("wide"), far * _f("wide_far"))      # (never thinner than a few dots of the screen)
	var high := _f("high")
	global_transform = Transform3D(Basis.from_scale(Vector3.ONE * k), eye + (p - eye) * k)
	_beam.transform = Transform3D(Basis.from_scale(Vector3(wide, high, wide)), Vector3.UP * high / 2)
	_ring.transform = Transform3D(Basis.from_scale(Vector3.ONE * _f("ring") * (1.0 + 0.08 * sin(_t * 3.0))), Vector3.UP * 0.12)
	var size_ := maxf(1.0, far * 0.012)
	_gem.transform = Transform3D(Basis(Vector3.UP, _t * 1.6).scaled(Vector3.ONE * size_), Vector3.UP * (_f("gem") + size_ + sin(_t * 2.0) * 0.15))


## The metres to it, on the screen. `keep_off`: not over the round map.
static func draw(on: Control, font: Font, p: Vector3, from: Vector3, keep_off: Rect2) -> void:
	var cam := on.get_viewport().get_camera_3d()
	var q := p + Vector3.UP * (_f("gem") + 1.5)
	if cam == null or not allowed() or cam.is_position_behind(q):
		return
	var s := cam.unproject_position(q)
	if not Rect2(Vector2.ZERO, on.size).grow(-40).has_point(s) or keep_off.has_point(s):
		return
	var r := 11.0
	for e: Array in [[r + 3, Color.BLACK], [r, GOLD]]:
		var a: float = e[0]
		on.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -a), s + Vector2(a, 0), s + Vector2(0, a), s + Vector2(-a, 0)]), e[1])
	var m := from.distance_to(p)
	var word := "%d m" % roundi(m) if m < 1000.0 else "%.1f km" % (m / 1000.0)
	on.draw_string_outline(font, s + Vector2(20, 9), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, 8, Color.BLACK)
	on.draw_string(font, s + Vector2(20, 9), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color.WHITE)
