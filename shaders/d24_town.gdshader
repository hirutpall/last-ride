shader_type spatial;
render_mode cull_back;
// Draft 24: everything built on the island. COLOR.rgb = its paint, COLOR.a = what it is made of (D24Boxes): 1 plain,
// .85 plaster, .7 tin, .55 wood, .4 brick, .25 a flat roof, .1 it glows. Dirt, stains and bricks from the place in the world.
uniform float local = 0.0;   // 1 = a vehicle: the stains go along with it (D24Models)
varying vec3 w;
varying vec3 wn;
varying flat vec4 col;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	w = mix((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, VERTEX, local);
	wn = normalize(mix(mat3(MODEL_MATRIX) * NORMAL, NORMAL, local));
	col = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
}

void fragment() {
	vec3 c = col.rgb;
	float kind = col.a;
	float rough = 0.85;
	float metal = 0.0;
	vec3 glow = vec3(0.0);
	bool flat_ = abs(wn.y) > 0.6;
	float u = abs(wn.x) > abs(wn.z) ? w.z : w.x;
	vec2 p = flat_ ? w.xz : vec2(u, w.y);
	if (kind < 0.18) {
		glow = c * 2.2;
	} else if (kind < 0.33) {                              // a flat roof: patches, dark seams of rain
		float n = noise(p * 0.6) * 0.6 + noise(p * 3.1) * 0.4;
		c *= 0.55 + 0.75 * n;
		vec2 s = abs(fract(p * 0.4) - 0.5);
		c *= 1.0 - 0.35 * step(0.485, max(s.x, s.y));
		rough = mix(0.45, 0.95, smoothstep(0.3, 0.6, n));
	} else if (kind < 0.48) {                              // bricks
		vec2 q = vec2(p.x * 4.0 + 0.5 * floor(mod(p.y * 12.0, 2.0)), p.y * 12.0);
		c *= 0.6 + 0.6 * hash(floor(q));
		vec2 f = abs(fract(q) - 0.5);
		c = mix(c, vec3(0.16, 0.14, 0.12), step(0.44, f.x) * 0.6 + step(0.38, f.y) * 0.6);
	} else if (kind < 0.63) {                              // wood
		float g = noise(vec2(p.x * 9.0, p.y * 1.1)) * 0.6 + noise(p * 6.0) * 0.4;
		c *= 0.55 + 0.75 * g;
	} else if (kind < 0.78) {                              // corrugated tin, rust from below
		float wave = sin((flat_ ? w.x + w.z * 0.02 : u) * 42.0);
		c *= 0.8 + 0.25 * wave;
		float rust = smoothstep(0.45, 0.8, noise(p * 1.3) * 0.7 + noise(p * 6.0) * 0.3);
		c = mix(c, vec3(0.16, 0.055, 0.02) * (0.6 + 0.8 * noise(p * 9.0)), rust * 0.85);
		rough = mix(0.42, 0.9, rust);
		metal = 0.35 * (1.0 - rust);
	} else if (kind < 0.93) {                              // painted plaster: stains run down, bricks where it has fallen off
		float old = noise(p * 0.8) * 0.55 + noise(p * 3.6) * 0.45;
		c *= 0.55 + 0.7 * old;
		float run = noise(vec2(p.x * 2.6, p.y * 0.25 + 3.0));
		c *= 1.0 - 0.45 * smoothstep(0.55, 0.8, run);
		float gone = smoothstep(0.7, 0.74, noise(p * 0.7 + 9.0) * 0.75 + noise(p * 4.3) * 0.25);
		vec2 q = vec2(p.x * 4.0 + 0.5 * floor(mod(p.y * 12.0, 2.0)), p.y * 12.0);
		vec3 brick = vec3(0.17, 0.055, 0.03) * (0.6 + 0.6 * hash(floor(q)));
		c = mix(c, brick, gone);
		c *= mix(0.45, 1.0, smoothstep(0.0, 1.1, w.y + 0.35 * old));   // splashed with mud
	} else {
		c *= 0.8 + 0.35 * noise(p * 3.0);
		rough = mix(0.85, 0.32, local);
		c *= mix(1.0, mix(0.4, 1.0, smoothstep(0.2, 0.8, w.y + 0.3 * noise(p * 4.0))), local);
	}
	ALBEDO = c;
	EMISSION = glow;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.3;
}
