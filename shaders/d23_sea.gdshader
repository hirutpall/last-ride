shader_type spatial;
render_mode shadows_disabled, specular_disabled;
// Draft 23: the sea round the island at night, seen from far above (D23EscapePlace._city): slow swell, the moon on it,
// white water along the shore (UV.x: 1 at the shore, 0 out at sea). Reads no screen, one noise in two sizes: cheap.
uniform vec4 deep : source_color = vec4(0.012, 0.035, 0.075, 1.0);
uniform vec4 bright : source_color = vec4(0.05, 0.13, 0.2, 1.0);
varying vec2 at;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() { at = VERTEX.xz; }

void fragment() {
	float w = noise(at * vec2(0.10, 0.22) + vec2(TIME * 0.25, TIME * 0.12)) * 0.6 + noise(at * vec2(0.35, 0.7) - vec2(TIME * 0.4, TIME * 0.2)) * 0.4;
	vec3 c = mix(deep.rgb, bright.rgb, w);
	c += vec3(0.5, 0.62, 0.8) * smoothstep(0.66, 0.82, w) * 0.4;
	float surf = smoothstep(0.55, 1.0, UV.x + 0.16 * sin(TIME * 0.9 + at.y * 0.08) + 0.25 * (w - 0.5));
	c = mix(c, vec3(0.42, 0.52, 0.6), surf * (0.35 + 0.65 * w));
	ALBEDO = c * 0.4;
	EMISSION = c * 0.55;
	ROUGHNESS = 0.4;
}
