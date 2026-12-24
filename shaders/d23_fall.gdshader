shader_type spatial;
render_mode cull_disabled, shadows_disabled, blend_mix;
// Draft 23: falling water (D23Place): white strands that rush down. It reads no screen, so it is cheap.
uniform float speed = 7.0;
uniform float glow = 0.2;
uniform float foot = 1.0;    // UV.y at its lower end
uniform float amount = 1.0;  // 0 = none, 1 = the whole pool
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = vec2(UV.x * 14.0, UV.y * 3.0 - TIME * speed);
	float a = noise(p) * 0.55 + noise(p * vec2(2.7, 1.7) + 9.0) * 0.45;
	vec3 c = mix(vec3(0.03, 0.07, 0.09), vec3(0.5, 0.6, 0.66), smoothstep(0.35, 0.75, a));
	ALBEDO = c * 0.5;
	EMISSION = c * glow;
	ALPHA = clamp(smoothstep(0.75 - amount * 0.7, 1.0 - amount * 0.5, a) * 0.9, 0.0, 0.95);
	ALPHA *= (1.0 - smoothstep(foot * 0.86, foot, UV.y));  // no hard rim where it goes into the water
	ROUGHNESS = 0.2;
}
