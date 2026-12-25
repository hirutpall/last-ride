class_name D20Trail
extends RefCounted
## Draft 20 (designer): what the Player leaves behind on a dash is not blue any more but
## clear, like hot air in the shape of his body: it blurs the picture behind it along his
## way and bends it at its edges, with a very light blue. [d20_trail].
##   D20Trail.fade(ghost, way, seconds)   gives every mesh of `ghost` (copy()) that look, and ends it

const CODE := """
shader_type spatial;
render_mode unshaded, depth_draw_always, shadows_disabled, blend_mix;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec3 went = vec3(0.0);
uniform vec4 tint : source_color = vec4(0.62, 0.84, 1.0, 0.1);
uniform float edge = 0.3;
uniform float warp = 0.02;
uniform float blur = 0.05;
uniform float power = 1.0;
uniform int steps = 6;
varying vec2 way;
void vertex() {
	vec4 a = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 b = PROJECTION_MATRIX * (VIEW_MATRIX * (MODEL_MATRIX * vec4(VERTEX, 1.0) + vec4(went, 0.0)));
	way = (b.xy / max(b.w, 0.05) - a.xy / max(a.w, 0.05)) * vec2(0.5, -0.5);
	way *= min(1.0, 1.0 / max(length(way), 0.0001));
}
void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.0);
	vec2 at = SCREEN_UV + (NORMAL.xy * vec2(1.0, -1.0) * (0.4 + rim) + way * 0.8) * warp * power;
	vec3 c = vec3(0.0);
	for (int i = 0; i < steps; i++) {
		c += texture(screen, clamp(at + way * blur * power * (float(i) / float(steps - 1) - 0.5), vec2(0.002), vec2(0.998))).rgb;
	}
	ALBEDO = mix(c / float(steps), tint.rgb, (tint.a + rim * edge * tint.a) * power);
	ALPHA = clamp(power * 2.5, 0.0, 1.0);
}
"""

static var _shader: Shader


static func on() -> bool:
	return Config.has_value("d20_trail", "enabled") and bool(Config.value("d20_trail", "enabled"))


static func _f(key: String) -> float:
	var v: Variant = Config.value("d20_trail", key)
	return float(v[0 if D19Detail.low() else 1]) if v is Array else float(v)


## His body as he is now, standing still: head, hands and feet, and the light clothes in his pose.
static func copy(rig: D4Rig) -> Node3D:
	var ghost := Node3D.new()
	ghost.top_level = true
	for p: MeshInstance3D in rig._pieces:
		if is_instance_valid(p) and p.layers != 0 and p.is_visible_in_tree():
			var c := MeshInstance3D.new()
			c.mesh = p.mesh
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ghost.add_child(c)
			c.set_meta("at", p.global_transform)
	var clothes := D19Clothes.of(rig)
	if clothes and clothes.suit:
		var from := rig.skeleton
		var sk := Skeleton3D.new()
		for i in from.get_bone_count():
			sk.add_bone(from.get_bone_name(i))
		for i in from.get_bone_count():
			sk.set_bone_parent(i, from.get_bone_parent(i))
			sk.set_bone_rest(i, from.get_bone_rest(i))
			sk.set_bone_pose(i, from.get_bone_pose(i))
		sk.motion_scale = from.motion_scale
		ghost.add_child(sk)
		sk.set_meta("at", from.global_transform)
		for part in clothes.skins():
			var c := MeshInstance3D.new()
			c.mesh = (clothes as D25Hero).low_mesh(part) if clothes is D25Hero else load(D19Clothes.DIR + ("towel" if part != clothes.suit else "tucked" if clothes.kind == "suit" else clothes.kind) + "_low.res")
			c.skin = part.skin
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.extra_cull_margin = 0.6
			sk.add_child(c)
			c.skeleton = NodePath("..")
	return ghost


## `ghost` (from copy()) is in the scene.
static func fade(ghost: Node3D, went: Vector3, seconds: float) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("went", went.limit_length(1.0))
	m.set_shader_parameter("tint", Config.value("d20_trail", "tint"))
	for k: String in ["warp", "blur", "edge"]:
		m.set_shader_parameter(k, _f(k))
	m.set_shader_parameter("steps", int(_f("steps")))
	for c: Node3D in ghost.get_children():
		c.global_transform = c.get_meta("at")
	for c: MeshInstance3D in ghost.find_children("*", "MeshInstance3D", true, false):
		c.material_override = m
	var t := ghost.create_tween()
	t.tween_method(func(k: float) -> void: m.set_shader_parameter("power", k), 1.0, 0.0, seconds)
	t.tween_callback(ghost.queue_free)
