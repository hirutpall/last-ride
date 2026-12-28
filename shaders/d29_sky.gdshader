shader_type sky;
render_mode use_quarter_res_pass;
// Draft 29: an April noon over Gauhati: hazy blue, soft clouds that stand still, green hills round the town (high in the south
// and east, low and far over the river in the north).
uniform vec3 top : source_color = vec3(0.3, 0.48, 0.7);
uniform vec3 haze : source_color = vec3(0.78, 0.82, 0.83);
uniform vec3 hill : source_color = vec3(0.27, 0.36, 0.28);
uniform float glow = 1.0;
uniform float cloud = 1.0;      // Draft 33 (D33Rain): darker clouds

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float ridge(vec2 d, float k, float s) { return noise(d * k + s) * 0.6 + noise(d * k * 2.7 + s) * 0.28 + noise(d * k * 8.0 + s) * 0.12; }

void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	vec3 c = mix(haze, top, pow(clamp(y * 1.35, 0.0, 1.0), 0.6));
	if (!AT_CUBEMAP_PASS) {
		vec2 u = d.xz / (y + 0.16);
		float n = noise(u * 1.1 + 3.0) * 0.55 + noise(u * 2.6) * 0.28 + noise(u * 6.1) * 0.17;
		c = mix(c, vec3(0.95, 0.95, 0.94) * cloud, smoothstep(0.5, 0.78, n) * smoothstep(0.02, 0.2, y) * 0.75);
	}
	float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
	c += cloud * cloud * vec3(1.0, 0.93, 0.8) * (pow(s, 900.0) * 3.0 + pow(s, 12.0) * 0.12) * step(0.5, float(LIGHT0_ENABLED));
	vec2 h = normalize(d.xz + 1e-5);
	float south = smoothstep(-0.45, 0.6, h.y + h.x * 0.45);
	float far = ridge(h, 3.0, 7.0) * mix(0.045, 0.13, south);
	float near_ = ridge(h, 4.6, 21.0) * mix(0.0, 0.1, south);
	float e = 0.002;
	c = mix(c, mix(haze, hill, 0.42), smoothstep(-e, e, far - d.y));
	c = mix(c, mix(haze, hill, 0.72) * (0.85 + 0.3 * noise(vec2(atan(h.y, h.x) * 90.0, d.y * 220.0))), smoothstep(-e, e, near_ - d.y));
	c = mix(c, haze * 0.8, smoothstep(0.0, -0.03, d.y));
	COLOR = c * glow;
}
