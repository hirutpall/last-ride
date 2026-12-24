shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
// Draft 23: soft light on the ground under a small lamp of the town, painted (D23EscapePlace._city).
void fragment() {
	float k = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = COLOR.rgb * 0.6 * k * k * COLOR.a;
}
