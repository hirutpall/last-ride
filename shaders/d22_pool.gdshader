shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
// Draft 22: a painted pool of light under a lamp that is too far away to be a real light.
uniform float strength = 0.34;
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float k = 1.0 - smoothstep(0.93, 1.0, r);
	ALBEDO = COLOR.rgb * strength * k * mix(1.0, 0.7, r) * COLOR.a;
}
