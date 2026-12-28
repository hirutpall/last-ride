shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Draft 33: a great Assamese gamosa on the mast of Sarania Hill (scripts/draft29/d29_views.gd _mast): white cotton, red borders along both long
// sides, woven red bands with diamonds at both ends, single flowers further in, a fringe. Our own pattern. UV.x 0 at the mast, UV.y 0 above.
uniform vec2 size = vec2(42.0, 21.0);
uniform vec3 white : source_color = vec3(0.84, 0.82, 0.77);
uniform vec3 red : source_color = vec3(0.56, 0.012, 0.03);
varying float fold;

float wave(vec2 u, float t) {
	return (sin(u.x * 9.0 - t * 1.7 + u.y * 1.6) * 0.62 + sin(u.x * 17.0 - t * 2.6 - u.y * 3.1) * 0.24) * smoothstep(0.0, 0.35, u.x);
}

void vertex() {
	float a = wave(UV, TIME);
	float b = wave(UV + vec2(0.01, 0.0), TIME);
	VERTEX.z += a * size.y * 0.085;
	VERTEX.y -= UV.x * UV.x * size.y * 0.07;
	fold = (b - a) * 100.0 * 0.0052;
	NORMAL = normalize(vec3(-fold * 6.0, 0.0, 1.0));
}

// 1 between a and b, soft over one pixel
float band(float x, float a, float b, float s) {
	return smoothstep(a - s, a + s, x) * (1.0 - smoothstep(b - s, b + s, x));
}

// woven diamonds, one in every square of q; steps like threads
float diamonds(vec2 q) {
	vec2 c = (floor(fract(q) * 22.0) + 0.5) / 22.0 * 2.0 - 1.0;
	float d = abs(c.x) + abs(c.y);
	float on = step(d, 0.95) - step(0.5, d) * step(d, 0.7) + step(1.32, d);
	on -= step(d, 0.2);
	return clamp(on, 0.0, 1.0);
}

// a woven flower of eight petals
float flower(vec2 c) {
	c = (floor(c * 11.0) + 0.5) / 11.0;
	vec2 a = abs(c);
	float d = a.x + a.y;
	float on = step(d, 0.95) * step(min(a.x, a.y), 0.2);
	on = max(on, step(abs(a.x - a.y), 0.12) * step(d, 1.2) * step(0.35, d));
	return on * step(0.14, d);
}

void fragment() {
	vec2 p = vec2(UV.x * size.x / size.y, UV.y);
	float long = size.x / size.y;
	float s = max(fwidth(p.y), fwidth(p.x)) * 0.6 + 0.0004;
	float e = min(p.x, long - p.x);      // from the nearer end
	float y = min(p.y, 1.0 - p.y);       // from the nearer long side
	float far = smoothstep(0.012, 0.05, s);      // small things melt together far off
	float on = band(y, 0.025, 0.075, s) + band(y, 0.09, 0.1, s);
	float in_ = smoothstep(0.1 - s, 0.1 + s, y);
	on += (band(e, 0.05, 0.085, s) + band(e, 0.1, 0.11, s) + band(e, 0.485, 0.495, s) + band(e, 0.51, 0.545, s)) * in_;
	vec2 q = vec2((e - 0.13) / 0.17, (p.y - 0.12) / 0.76 * 5.0);
	on += band(e, 0.13, 0.47, s) * step(0.12, y) * mix(diamonds(q), 0.5, far);
	vec2 f = vec2((e - 0.66) / 0.075, (fract((p.y - 0.12) / 0.76 * 4.0) - 0.5) * 0.19 / 0.075);
	on += step(abs(f.x), 1.0) * step(abs(f.y), 1.0) * step(0.12, y) * mix(flower(f), 0.4, far);
	vec3 c = mix(white, red, clamp(on, 0.0, 1.0));
	c *= 1.0 - 0.05 * (1.0 - far) * step(0.5, fract(p.x * 120.0));      // threads
	float left = long - p.x;
	if (left < 0.03 && fract(p.y * 70.0) > 0.55) {      // the fringe
		discard;
	}
	ALBEDO = c * (0.86 + 0.5 * clamp(fold, -0.5, 0.5));
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	BACKLIGHT = c * 0.1;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
