shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// Draft 19 M7: a soft dark patch on the ground (D19Blob).
instance uniform float strength = 0.6;

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float d = length(max(p - 0.25, 0.0)) / 0.75;
	float a = 1.0 - smoothstep(0.0, 1.0, d);
	ALBEDO = vec3(0.0);
	ALPHA = a * a * strength;
}
