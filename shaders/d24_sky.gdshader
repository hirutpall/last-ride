shader_type sky;
// Draft 24: the night over the island: dark blue, stars, a big moon with a halo, the faint light of the city far away.
uniform vec3 moon = vec3(-0.62, 0.52, -0.42);
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(vec3(0.020, 0.030, 0.058), vec3(0.004, 0.007, 0.018), pow(up, 0.45));
	c += vec3(0.05, 0.028, 0.012) * smoothstep(0.12, 0.0, abs(d.y)) * smoothstep(0.55, 1.0, dot(normalize(d.xz + vec2(0.0001)), normalize(vec2(0.5, 0.85))));
	if (d.y > 0.02) {
		vec2 q = d.xz / (d.y + 0.35) * 90.0;
		float h = hash(floor(q));
		float star = step(0.985, h) * smoothstep(0.35, 0.0, length(fract(q) - 0.5)) * (0.4 + 0.6 * fract(h * 97.0));
		c += vec3(0.6, 0.7, 0.9) * star * smoothstep(0.02, 0.25, d.y);
	}
	float m = dot(d, normalize(moon));
	c += vec3(0.75, 0.8, 0.88) * smoothstep(0.99930, 0.99950, m) * (0.75 + 0.3 * hash(floor(d.xy * 260.0)));
	c += vec3(0.07, 0.09, 0.13) * pow(max(m, 0.0), 60.0);
	COLOR = c;
}
