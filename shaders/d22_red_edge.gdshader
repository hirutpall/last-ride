shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, shadows_disabled, cull_disabled;
stencil_mode read, compare_not_equal, 77;
// Draft 22, Survival Instinct: the red line round a guard: his body a little fatter, only where it is not himself.
uniform vec3 color : source_color = vec3(1.0, 0.1, 0.06);
uniform float thick = 2.6;   // in thousandths of the picture's height
void vertex() {
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 d = n.xy / max(length(n.xy), 0.001);
	d.y *= VIEWPORT_SIZE.x / VIEWPORT_SIZE.y * sign(PROJECTION_MATRIX[1][1]);
	POSITION.xy += vec2(d.x, d.y) * thick * 0.001 * POSITION.w * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, VIEWPORT_SIZE.y / VIEWPORT_SIZE.x) * 2.0;
}
void fragment() {
	ALBEDO = color * 1.6;
	ALPHA = 0.95;
}
