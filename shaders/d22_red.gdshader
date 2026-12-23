shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, shadows_disabled, cull_back;
stencil_mode write, compare_always, 77;
// Draft 22, Survival Instinct: a guard's body, faintly red through walls; marks where he is for d22_red_edge.
uniform vec3 color : source_color = vec3(1.0, 0.1, 0.06);
uniform float fill = 0.12;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = color;
	ALPHA = fill * (0.6 + 1.6 * rim);
}
