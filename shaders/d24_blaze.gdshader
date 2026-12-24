shader_type spatial;
render_mode cull_disabled;
// Draft 24: the clothes of the rebels (D24Blaze): black leather, and flames that lick up from every hem. UV2.y = metres from
// the hem (or the cuff), UV2.x = metres round the body. `high`: how far up the flames reach, `hot`: how much they glow.
uniform vec3 leather : source_color = vec3(0.012, 0.011, 0.013);
uniform vec3 low : source_color = vec3(1.0, 0.42, 0.05);
uniform vec3 mid : source_color = vec3(0.85, 0.035, 0.01);
uniform float high = 0.34;
uniform float hot = 1.5;
uniform float seed = 0.0;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float h = UV2.y / high;
	// Tongues: they sway, are wide below and end in points.
	float sway = (noise(vec2(UV2.x * 7.0 + seed, UV2.y * 5.0 - TIME * 1.3)) - 0.5) * 0.09 * h;
	float x = UV2.x + sway;
	float a = abs(fract(x * 11.0 + seed) - 0.5) * 2.0;           // 0 at the middle of a tongue
	float b = abs(fract(x * 6.3 + 0.37 + seed) - 0.5) * 2.0;
	float n = noise(vec2(floor(x * 11.0 + seed) * 3.1, TIME * 0.9));
	float m = noise(vec2(floor(x * 6.3 + 0.37 + seed) * 5.7, TIME * 0.7));
	float top = max((1.0 - pow(a, 0.8)) * (0.45 + 0.4 * n), (1.0 - pow(b, 0.7)) * (0.65 + 0.5 * m)) + 0.1;
	float in_ = top - h;                                          // > 0: in the flame
	float on = smoothstep(0.0, 0.03, in_);
	vec3 fire = mix(mid, low, smoothstep(0.12, 0.6, in_ + 0.15 * (noise(vec2(x * 30.0, UV2.y * 22.0 - TIME * 3.5)) - 0.5)));
	float rim = smoothstep(0.075, 0.03, abs(in_ + 0.035));        // a dark red line round the tongues
	float fresh = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float worn = 0.8 + 0.5 * noise(UV2 * 60.0);
	ALBEDO = mix(leather * worn, fire * 0.5, on);
	EMISSION = fire * on * hot * (0.8 + 0.25 * noise(vec2(TIME * 5.0, seed))) + mid * rim * (1.0 - on) * 0.25 + mid * fresh * 0.16;
	ROUGHNESS = mix(0.36, 0.8, on);
	SPECULAR = 0.55;
}
