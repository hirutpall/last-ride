shader_type canvas_item;
// Draft 22: the mark over the next cover: a clear glass shield. It bends the picture behind it,
// its rim glows a soft white-grey.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float seen = 1.0;
uniform float glow = 0.5;    // the rim
uniform float warp = 0.012;  // how far the picture bends
uniform float clear = 0.08;  // how milky the inside is
// < 0 inside a shield in -1..1
float shield(vec2 p) {
	p.y += 0.1;
	float wide = p.y < 0.05 ? 0.62 : 0.62 * sqrt(max(1.0 - pow((p.y - 0.05) / 0.82, 1.7), 0.0));
	float top = -0.62 - 0.1 * (1.0 - abs(p.x) / 0.62);
	return max(max(abs(p.x) - wide, top - p.y), p.y - 0.87);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = shield(p / (0.85 + 0.15 * seen));
	float in_ = 1.0 - smoothstep(-0.02, 0.02, d);
	float wave = sin(length(p) * 13.0 - TIME * 4.0) * 0.5 + sin(p.y * 9.0 + TIME * 2.3) * 0.5;
	vec2 bend = (-p * 1.3 + vec2(wave * 0.45)) * warp * in_ * seen;
	vec3 back = textureLod(screen, SCREEN_UV + bend, 0.0).rgb;
	float rim = exp(-abs(d) * 24.0) + exp(-abs(d) * 7.0) * 0.3;
	float sheen = in_ * smoothstep(0.16, 0.0, abs(fract((p.x + p.y) * 0.35 - TIME * 0.22) - 0.5)) * 0.1;
	float breath = 0.85 + 0.15 * sin(TIME * 2.6);
	vec3 light = vec3(0.86, 0.89, 0.93) * (rim * glow * breath + in_ * clear + sheen) * seen;
	float a = clamp(in_ * seen + rim * glow * 0.9 * seen, 0.0, 1.0) * smoothstep(1.0, 0.9, max(abs(p.x), abs(p.y)));
	COLOR = vec4(back + light, a);
}
