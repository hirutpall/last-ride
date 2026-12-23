// Draft 21 fixes: the huge warp of the mini boss's shock punch (d20_quake.gd _warp;
// [d20_quake] warp_*). A square that always faces the camera; a wave runs outward in it and
// pushes the picture behind it aside, its colours a little apart. `k` goes 0 -> 1.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float k = 0.0;
uniform float strength = 0.16;
uniform float split = 0.05;

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float at = k * 0.8;
	float wide = 0.1 + 0.14 * k;
	float wave = exp(-pow((d - at) / wide, 2.0));
	float behind = exp(-pow((d - at * 0.62) / (wide * 0.7), 2.0)) * 0.45;  // a second, weaker one
	float inside = (1.0 - smoothstep(0.0, max(at, 0.01), d)) * 0.35 * (1.0 - k);  // the air swells in the middle
	float power = (wave - behind + inside) * (1.0 - k * k * k * k);
	vec2 way = d > 0.001 ? p / d : vec2(0.0);
	way.x *= VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	vec2 push = -way * power * strength;  // (UV y runs down, as the screen's does)
	ALBEDO = vec3(texture(screen_tex, SCREEN_UV + push * (1.0 + split)).r, texture(screen_tex, SCREEN_UV + push).g, texture(screen_tex, SCREEN_UV + push * (1.0 - split)).b) * (1.0 + wave * 0.18 * (1.0 - k));
	ALPHA = clamp(abs(power) * 5.0, 0.0, 1.0) * (1.0 - smoothstep(0.88, 1.0, d));
}
