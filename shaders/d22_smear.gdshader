shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, blend_mix;
// Draft 22: Player 1 gets out of the way of a bullet (d22_dodge.gd): he, and only he (by the depth), is smeared along the
// way he moves. A square before the camera round him; `way` = that way on the screen, `far` = metres from the camera to him.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec2 way = vec2(0.03, 0.0);
uniform float far = 3.0;
uniform float near_him = 0.55;
uniform float strength = 1.0;
void fragment() {
	vec4 sum = vec4(0.0);
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;  // (no steps)
	for (int i = -6; i <= 6; i++) {
		float x = (float(i) + grain) / 6.0;
		vec2 uv = SCREEN_UV + way * x;
		vec4 p = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, texture(depth, uv).r, 1.0);
		float him = 1.0 - smoothstep(near_him, near_him + 0.15, abs(-p.z / p.w - far));
		float w = max(1.15 - abs(x), 0.02);
		sum += vec4(texture(screen, uv).rgb * him, him) * w;
	}
	float all = 13.0 * 1.15 - 42.0 / 6.0;
	vec2 e = abs(UV * 2.0 - 1.0);
	float edge = (1.0 - smoothstep(0.75, 1.0, e.x)) * (1.0 - smoothstep(0.65, 1.0, e.y));
	ALBEDO = sum.rgb / max(sum.a, 0.001);
	ALPHA = clamp(sum.a / all * 1.25, 0.0, 1.0) * edge * strength;
}
