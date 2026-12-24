shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Draft 24: one flame of the jetpacks (D24Fire): an open cone, UV.y 0 at the nozzle .. 1 at the tip. White-hot core, then
// yellow, orange, ragged and quick towards the tip. `power` 0 .. 1.5 makes it longer and brighter.
uniform float power = 0.0;
uniform float seed = 0.0;
uniform vec3 core : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 fire : source_color = vec3(1.0, 0.42, 0.08);

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	float t = TIME * 31.0 + seed * 7.0;
	VERTEX.xz *= 1.0 + 0.12 * sin(t + UV.y * 9.0) * UV.y;
	VERTEX.x += 0.05 * sin(t * 0.7) * UV.y * UV.y;
}

void fragment() {
	float v = UV.y;
	float n = noise(vec2(UV.x * 9.0 + seed, v * 3.5 - TIME * 17.0)) * 0.65 + noise(vec2(UV.x * 21.0, v * 9.0 - TIME * 29.0)) * 0.35;
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.15);
	float reach = 1.0 - smoothstep(0.1, 0.95, v + (n - 0.45) * 0.75 * v);
	vec3 c = mix(core * 1.9, fire * 1.25, smoothstep(0.02, 0.42, v + (1.0 - edge) * 0.25));
	ALBEDO = c * edge * reach * clamp(power, 0.0, 1.6);
}
