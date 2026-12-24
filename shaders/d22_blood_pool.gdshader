shader_type spatial;
// Draft 22: blood spreading on the floor (scripts/draft22/d22_wounds.gd).
render_mode blend_mix, depth_draw_never, shadows_disabled;
uniform vec4 blood : source_color = vec4(0.25, 0.006, 0.006, 1.0);
uniform float grown = 0.0;
uniform float seed = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float w = atan(p.y, p.x);
	float edge = (0.72 + 0.12 * sin(w * 2.0 + seed) + 0.09 * sin(w * 5.0 - seed * 1.7) + 0.05 * sin(w * 9.0 + seed * 2.3)) * grown;
	float a = 1.0 - smoothstep(edge * 0.93, max(edge, 0.001), length(p));
	if (a < 0.02) { discard; }
	ALBEDO = blood.rgb;
	ROUGHNESS = 0.14;
	ALPHA = a * blood.a;
}
