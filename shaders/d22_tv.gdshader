shader_type spatial;
render_mode unshaded, shadows_disabled;
// Draft 22: what runs on a guard's TV: a green cricket field with small players, cuts, lines, noise.
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void fragment() {
	vec2 p = UV;
	float cut = floor(TIME / 2.7);
	float zoom = 0.5 + 0.8 * hash(vec2(cut, 3.0));
	vec2 q = (p - 0.5) * zoom + vec2(0.5 + 0.12 * sin(TIME * 0.5 + cut), 0.55);
	vec3 c = mix(vec3(0.12, 0.42, 0.14), vec3(0.18, 0.55, 0.18), step(0.5, fract(q.x * 6.0)));
	c = mix(c, vec3(0.65, 0.52, 0.32), step(abs(q.x - 0.5), 0.07) * step(0.3, q.y));
	c = mix(c, vec3(0.3, 0.35, 0.55), step(q.y, 0.24));
	for (int i = 0; i < 5; i++) {
		vec2 a = vec2(0.2 + 0.16 * float(i) + 0.03 * sin(TIME * (1.0 + float(i) * 0.3) + float(i)), 0.42 + 0.3 * hash(vec2(float(i), cut)));
		c = mix(c, vec3(0.95), step(length((q - a) * vec2(1.6, 0.8)), 0.032));
	}
	c *= 0.8 + 0.2 * sin(p.y * 260.0);
	c += (hash(p * 90.0 + TIME) - 0.5) * 0.12;
	c *= 0.85 + 0.15 * step(0.1, fract(TIME / 2.7));
	ALBEDO = c * 1.7;
}
