shader_type spatial;
render_mode shadows_disabled, specular_disabled, cull_disabled;
// Draft 24: the sea round the island as one sees it flying: dark water with a slow swell, the path of the moon on it
// (`moon` as in shaders/d24_sky.gdshader), white water along the beach (UV.x: 1 at the shore, 0 out at sea). From high up
// only the big waves are drawn, or it would flicker.
uniform vec3 moon = vec3(-0.62, 0.52, -0.42);
varying vec2 at;
varying vec3 world;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; at = world.xz; }

void fragment() {
	vec3 to = world - CAMERA_POSITION_WORLD;
	float far = length(to);
	float big = noise(at * vec2(0.055, 0.11) + vec2(TIME * 0.16, TIME * 0.08));
	float mid = noise(at * vec2(0.24, 0.5) - vec2(TIME * 0.35, TIME * 0.2));
	float small = noise(at * vec2(1.1, 2.0) + vec2(TIME * 0.7, -TIME * 0.4));
	float fine = clamp(1.0 - far / 70.0, 0.0, 1.0);
	float w = big * 0.55 + mix(0.5, mid, clamp(1.0 - far / 260.0, 0.15, 1.0)) * 0.33 + mix(0.5, small, fine) * 0.12;
	vec3 c = mix(vec3(0.006, 0.02, 0.042), vec3(0.025, 0.075, 0.115), smoothstep(0.25, 0.75, w));
	// The moon on the water: where the waves throw it back to the eye.
	vec3 n = normalize(vec3((mid - 0.5) * 0.5 + (small - 0.5) * 0.4 * fine, 1.0, (big - 0.5) * 0.4 + (small - 0.5) * 0.3 * fine));
	float g = max(dot(reflect(normalize(to), n), normalize(moon)), 0.0);
	c += vec3(0.55, 0.68, 0.85) * (pow(g, 160.0) * 0.4 + pow(g, 24.0) * 0.03);
	float edge = UV.x + 0.12 * sin(TIME * 0.9 + at.y * 0.08 + at.x * 0.05) + 0.3 * (w - 0.5);
	float surf = smoothstep(0.72, 1.0, edge);
	c = mix(c, vec3(0.4, 0.5, 0.56), surf * (0.25 + 0.75 * smoothstep(0.4, 0.65, mid)));
	ALBEDO = c * 0.25;
	EMISSION = c * 0.75;
	ROUGHNESS = 0.4;
}
