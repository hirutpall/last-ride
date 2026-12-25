// Draft 27: blood on a real body (D27Cast.bleed): splashes in the picture's own places, more of them
// the higher `blood` (0..1).
float d27_hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float d27_noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(d27_hash(i), d27_hash(i + vec2(1.0, 0.0)), f.x), mix(d27_hash(i + vec2(0.0, 1.0)), d27_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float d27_blood(vec2 uv, float amount) {
	float n = d27_noise(uv * 13.0) * 0.62 + d27_noise(uv * 41.0) * 0.28 + d27_noise(uv * 120.0) * 0.1;
	return smoothstep(0.0, 0.05, n - mix(0.78, 0.56, amount));
}
