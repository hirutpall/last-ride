shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Draft 28: a city on the far shore, painted on a ring that goes along with the eye: dark houses, a few lit windows, and a road by
// the water on which lights run. UV.x once round, UV.y 0 .. 1 up.
uniform vec3 dark : source_color = vec3(0.05, 0.065, 0.11);
uniform vec3 warm : source_color = vec3(1.0, 0.72, 0.4);
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void fragment() {
	float x = UV.x;
	float y = UV.y;
	float crowd = 0.35 + 0.65 * smoothstep(-0.2, 0.7, sin(x * 12.566 + 0.8) * 0.6 + sin(x * 31.4) * 0.4);
	float a = floor(x * 190.0);
	float b = floor(x * 83.0 + 0.37);
	float near_top = (0.12 + 0.34 * hash(vec2(a, 3.0))) * crowd;
	float far_top = (0.2 + 0.75 * pow(hash(vec2(b, 9.0)), 2.0)) * crowd;
	float top = max(near_top, far_top);
	if (y > top) { discard; }
	bool front = y < near_top;
	vec2 cell = front ? vec2(x * 1900.0, y * 70.0) : vec2(x * 1245.0, y * 90.0);
	float lit = step(0.86, hash(floor(cell) + (front ? 7.0 : 31.0))) * step(0.25, fract(cell.x)) * step(0.35, fract(cell.y));
	vec3 c = dark * (front ? 0.55 : 1.0) * (1.0 - 0.35 * y);
	c += mix(warm, vec3(0.6, 0.8, 1.0), step(0.7, hash(floor(cell) + 53.0))) * lit * (front ? 0.5 : 0.28);
	float blink = step(top - 0.012, y) * step(0.8, hash(vec2(b, 5.0))) * step(0.5, fract(TIME * 0.6 + hash(vec2(b, 1.0)))) * (front ? 0.0 : 1.0);
	c = mix(c, vec3(1.0, 0.12, 0.08), blink);
	if (y < 0.045) {
		float way = y < 0.022 ? 1.0 : -1.0;
		float q = x * 420.0 + way * TIME * 0.55;
		float car = smoothstep(0.2, 0.02, abs(fract(q) - 0.5)) * step(0.45, hash(vec2(floor(q), way)));
		c = mix(c * 0.6, way > 0.0 ? vec3(1.0, 0.9, 0.7) : vec3(1.0, 0.15, 0.08), car * 0.8);
	}
	ALBEDO = c;
}
