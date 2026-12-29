shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Draft 42: the blow under a word on a wall (d42_words.gd): a ring and streaks run over the surface, white only.
uniform float t = 0.0;        // 0 to 1
uniform float strong = 0.8;

float dice(float x) {
	return fract(sin(x * 91.7) * 4375.5);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float out_ = 1.0 - pow(1.0 - t, 3.0);
	float ring = exp(-pow((r - out_ * 0.92) * mix(9.0, 26.0, t), 2.0));
	float way = atan(q.y, q.x) / 6.2832 + 0.5;
	float cell = floor(way * 46.0);
	float d = dice(cell);
	float in_cell = abs(fract(way * 46.0) - 0.5);
	float head = out_ * (0.55 + 0.45 * d);
	float streak = step(0.45, d) * smoothstep(0.34, 0.1, in_cell) * smoothstep(head - 0.28, head, r) * step(r, head);
	float light = (1.0 - smoothstep(0.0, 0.9, r)) * pow(1.0 - t, 4.0) * 0.5;
	ALBEDO = vec3(1.0);
	ALPHA = clamp((ring * 0.6 + streak * 0.8) * (1.0 - t) + light, 0.0, 1.0) * strong * (1.0 - smoothstep(0.9, 1.0, r));
}
