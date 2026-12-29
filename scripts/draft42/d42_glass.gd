class_name D42Glass
extends ColorRect
## Draft 42 ([d42_buttons]): a round disc of clear glass behind a sign that a fight button draws by itself (EXECUTE, the quick time event,
## TAKE HIM, the three round buttons of the city). The same glass as TouchButton. The owner calls put() while it draws.


static func behind(owner_: Control) -> D42Glass:
	if not TouchButton.glass_on():
		return null
	var g := D42Glass.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.show_behind_parent = true
	g.material = TouchButton.glass(100.0)
	owner_.add_child(g)
	return g


## pulse 0 to 1: how strongly it bends and shines just now.
func put(mid: Vector2, diameter: float, tint: Color, pulse := 0.0, fill := -1.0) -> void:
	var half := diameter * (0.5 + TouchButton.PAD)
	position = mid - Vector2.ONE * half
	size = Vector2.ONE * half * 2.0
	var m := material as ShaderMaterial
	m.set_shader_parameter("px", diameter)
	m.set_shader_parameter("tint", Color(tint.lightened(0.2), 1.0))
	m.set_shader_parameter("fill", fill * (0.4 + 0.6 * float(Config.value("d42_buttons", "colour"))) if fill >= 0.0 else float(Config.value("d42_buttons", "fill")))
	m.set_shader_parameter("pulse", pulse)
	visible = true
