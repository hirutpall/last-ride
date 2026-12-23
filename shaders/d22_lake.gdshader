shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled;
// Draft 22: the lake in the palace at night (D22Lake). As shaders/d19_pool.gdshader (rings and foam
// where somebody fell in; reads no screen, so it is cheap), but dark water: small waves, the night
// sky in it when seen flat, and glitter of the moon instead of the pool's net of light.
uniform vec4 deep : source_color = vec4(0.0, 0.03, 0.06, 1.0);
uniform vec4 bright : source_color = vec4(0.02, 0.2, 0.26, 1.0);
uniform float glow = 0.5;
uniform vec4 rings[6];  // x, z from the middle, seconds since, size 0..1.4
varying vec2 at;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() { at = VERTEX.xz; }

void fragment() {
	vec2 p = at;
	float rise = 0.0;
	float foam = 0.0;
	for (int i = 0; i < 6; i++) {
		if (rings[i].w > 0.0 && rings[i].z < 4.5) {
			vec2 to = p - rings[i].xy;
			float far = length(to);
			float front = rings[i].z * 4.2;
			float fade = rings[i].w * exp(-rings[i].z * 0.9);
			float wave = sin((far - front) * 5.0) * exp(-abs(far - front) * 0.7) * fade;
			rise += wave;
			p += to / max(far, 0.1) * wave * 0.35;
			foam += fade * smoothstep(1.7, 0.0, abs(far - front * 0.45)) * (0.5 + 0.5 * noise(to * 6.0 + TIME));
		}
	}
	float waves = noise(p * vec2(2.0, 3.6) + vec2(TIME * 0.35, TIME * 0.2)) * 0.6 + noise(p * vec2(4.6, 8.0) - vec2(TIME * 0.5, TIME * 0.3)) * 0.4;
	float look = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	vec3 c = mix(bright.rgb, deep.rgb, clamp(0.75 - waves * 0.8 + 0.2 * look - rise * 0.5, 0.0, 1.0));
	c += vec3(0.10, 0.15, 0.24) * look * (0.4 + 0.9 * waves);                          // the sky
	c += vec3(0.75, 0.85, 1.0) * smoothstep(0.69, 0.78, waves + rise * 0.25) * (0.10 + 0.35 * look);  // the moon on the crests
	c = mix(c, vec3(0.75, 0.88, 0.95), clamp(foam, 0.0, 0.85));
	ALBEDO = c * 0.35;
	EMISSION = c * glow;
	ALPHA = clamp(mix(0.72, 0.95, look) + foam, 0.0, 0.97);
	ROUGHNESS = 0.2;
}
