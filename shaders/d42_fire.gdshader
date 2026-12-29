shader_type canvas_item;
// Draft 42: the fire behind the combo meter (d42_combo.gd). heat: how high it burns; puff: 1 at a hit, falls to 0.
uniform float heat = 0.0;
uniform float puff = 0.0;
uniform float clock = 0.0;
uniform float fade = 1.0;
uniform float fine = 1.0;      // 0 on LOW: one layer of noise less
uniform float rim = 0.55;      // a thin white edge
uniform float clear = 0.45;    // how solid the fire is (1 = as thick as paint)
uniform vec4 core : source_color = vec4(1.0, 0.95, 0.6, 1.0);
uniform vec4 body : source_color = vec4(1.0, 0.5, 0.1, 1.0);
uniform vec4 edge : source_color = vec4(0.8, 0.1, 0.02, 1.0);

float dice(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.0);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float up = 1.0 - UV.y;
	float side = abs(UV.x * 2.0 - 1.0);
	vec2 p = vec2(UV.x * 15.0, up * 3.2 - clock * 2.6);
	p.x += (noise(vec2(UV.x * 6.0, up * 2.0 - clock * 1.7)) - 0.5) * 1.6 * up;
	float n = noise(p) * 0.6 + noise(p * 2.1 + 7.0) * 0.4;
	if (fine > 0.5) {
		n += (noise(p * 4.3 + 19.0) - 0.5) * 0.28;
	}
	float high = (0.22 + 0.62 * heat + 0.35 * puff) * (1.0 - side * side);
	float f = smoothstep(0.0, 0.5, n + 0.18 - up / max(high, 0.02) * 0.75) * (1.0 - smoothstep(0.82, 1.0, side));
	f *= smoothstep(0.02 + 0.2 * side * side, 0.14 + 0.3 * side * side, up + (n - 0.5) * 0.12);
	vec3 c = mix(edge.rgb, body.rgb, smoothstep(0.12, 0.55, f));
	c = mix(c, core.rgb, smoothstep(0.62, 1.15, f * (0.55 + 0.6 * n) * (1.0 - up * 0.5) + 0.2 * puff) * 0.8);
	float w1 = max(fwidth(f), 0.001) * 1.5;
	float line = (1.0 - smoothstep(0.0, w1, abs(f - 0.4))) * rim;
	COLOR = vec4(mix(c, vec3(1.0), line), max(f * clear * (0.8 + 0.2 * puff), line) * fade);
}
