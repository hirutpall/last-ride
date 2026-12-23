shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
// Draft 22: he throws himself into cover: a ripple runs out from that place and bends the picture.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float t = 0.0;      // 0 .. 1
uniform float bend = 0.05;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float at = sqrt(t) * 0.85;
	float ring = exp(-pow((r - at) / 0.13, 2.0));
	float inner = exp(-pow((r - at * 0.55) / 0.1, 2.0)) * 0.5;
	float fade = (1.0 - t) * (1.0 - smoothstep(0.85, 1.0, r));
	vec2 out_ = r > 0.001 ? p / r : vec2(0.0);
	vec2 uv = SCREEN_UV - out_ * (ring - inner) * bend * fade;
	ALBEDO = textureLod(screen, uv, 0.0).rgb * (1.0 + 0.12 * ring * fade);
	ALPHA = clamp((ring + inner) * 4.0, 0.0, 1.0) * smoothstep(0.0, 0.08, fade);
}
