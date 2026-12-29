shader_type sky;
render_mode use_quarter_res_pass;
// Draft 42: the pink evening over the Brahmaputra ([d42_sunset]): violet blue above, pink, orange low round the sun, long clouds with lit
// bellies, hills as shadows. The names top, haze, hill, glow, cloud are those of d29_sky (D33Rain and D29Look set them).
uniform vec3 top : source_color = vec3(0.3, 0.33, 0.52);
uniform vec3 haze : source_color = vec3(0.98, 0.62, 0.5);
uniform vec3 hill : source_color = vec3(0.27, 0.25, 0.3);
uniform vec3 mid : source_color = vec3(0.66, 0.55, 0.62);
uniform vec3 cool : source_color = vec3(0.7, 0.53, 0.5);
uniform vec3 dark : source_color = vec3(0.42, 0.34, 0.42);
uniform vec3 lit : source_color = vec3(0.88, 0.58, 0.44);
uniform float cover = 0.6;
uniform float disc = 1.0;
uniform vec3 fire : source_color = vec3(1.0, 0.5, 0.2);
uniform vec3 at = vec3(-0.8, 0.1, -0.55);      // where the sun stands
uniform float glow = 1.0;
uniform float cloud = 1.0;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float ridge(vec2 d, float k, float s) { return noise(d * k + s) * 0.6 + noise(d * k * 2.7 + s) * 0.28 + noise(d * k * 8.0 + s) * 0.12; }
float clouds(vec2 u) { return noise(u * vec2(0.7, 1.5) + 3.0) * 0.52 + noise(u * vec2(1.9, 3.6) + 1.7) * 0.28 + noise(u * vec2(4.4, 8.0)) * 0.13 + noise(u * 17.0) * 0.07; }

void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	vec3 sun = normalize(at);
	float to = max(dot(d, sun), 0.0);
	float side = dot(normalize(d.xz + 1e-5), normalize(sun.xz)) * 0.5 + 0.5;      // 1 = towards the sun
	vec3 low = mix(cool, haze, smoothstep(0.35, 1.0, side));
	vec3 c = mix(low, mid, smoothstep(0.03, 0.34, y));
	c = mix(c, top, smoothstep(0.2, 0.85, y + 0.12 * (1.0 - side)));
	c = mix(c, fire, (pow(to, 22.0) * 0.55 + pow(side, 9.0) * 0.3 * (1.0 - smoothstep(0.0, 0.2, y))) * min(cloud, 1.0));
	if (!AT_CUBEMAP_PASS) {
		vec2 u = d.xz / (y + 0.2);
		float n = clouds(u);
		float under = clouds(u + normalize(sun.xz) * 0.16);
		float m = smoothstep(mix(0.68, 0.34, cover), mix(0.86, 0.6, cover), n) * smoothstep(0.015, 0.16, y);
		float shine = clamp(0.35 + (n - under) * 3.2, 0.0, 1.0) * (0.3 + 0.7 * side);
		vec3 warm = mix(lit, fire, pow(to, 7.0) * 0.8);
		c = mix(c, mix(dark, warm, shine) * (0.5 + 0.5 * cloud), m * 0.88);
	}
	float ball = smoothstep(0.99955, 0.9997, dot(d, sun));
	c += cloud * cloud * (vec3(1.0, 0.75, 0.4) * pow(to, 220.0) * 0.4 + vec3(1.0, 0.85, 0.55) * ball * 1.8) * disc;
	vec2 h = normalize(d.xz + 1e-5);
	float south = smoothstep(-0.45, 0.6, h.y + h.x * 0.45);
	float far = ridge(h, 3.0, 7.0) * mix(0.05, 0.13, south);
	float near_ = ridge(h, 4.6, 21.0) * mix(0.0, 0.1, south);
	float e = 0.002;
	c = mix(c, mix(low, hill, 0.5), smoothstep(-e, e, far - d.y));
	c = mix(c, mix(low, hill, 0.78) * (0.9 + 0.2 * noise(vec2(atan(h.y, h.x) * 90.0, d.y * 220.0))), smoothstep(-e, e, near_ - d.y));
	c = mix(c, low * 0.75, smoothstep(0.0, -0.03, d.y));
	COLOR = c * glow;
}
