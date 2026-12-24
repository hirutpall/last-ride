shader_type spatial;
// Draft 24: the ground of the island: sand, dry grass, and from the picture `plan` (D24Island._ground_picture; r = road,
// g = trodden earth, b = the beach) dirty roads with ruts, holes and puddles. One texture and one noise.
uniform sampler2D plan : filter_linear, repeat_disable;
uniform vec4 area;       // x, z, width, depth of the picture in metres
varying vec3 w;
varying vec3 n0;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = w.xz;
	float a = noise(p * 0.35), b = noise(p * 2.3), g = noise(p * 11.0);
	vec4 m = texture(plan, (p + (vec2(b, a) - 0.5) * 0.9 - area.xy) / area.zw);
	vec3 grass = mix(vec3(0.045, 0.055, 0.02), vec3(0.11, 0.085, 0.045), a) * (0.6 + 0.7 * g);
	vec3 earth = mix(vec3(0.13, 0.08, 0.045), vec3(0.2, 0.13, 0.075), b) * (0.7 + 0.45 * g);
	vec3 sand = vec3(0.3, 0.235, 0.14) * (0.75 + 0.35 * b);
	vec3 road = mix(vec3(0.05, 0.047, 0.043), vec3(0.085, 0.075, 0.062), b) * (0.75 + 0.45 * g);
	float hole = smoothstep(0.62, 0.7, a * 0.55 + b * 0.45);                 // the tar is gone: earth, and in the deepest places water
	road = mix(road, earth * 0.75, hole);
	vec3 c = mix(grass, earth, smoothstep(0.2, 0.7, m.g + (b - 0.5) * 0.5));
	c = mix(c, sand, smoothstep(0.35, 0.65, m.b + (b - 0.5) * 0.3));
	float on = smoothstep(0.4, 0.6, m.r);
	c = mix(c, road, on);
	float puddle = on * smoothstep(0.72, 0.76, a * 0.55 + b * 0.45);
	ALBEDO = mix(c, vec3(0.02, 0.024, 0.03), puddle);
	ROUGHNESS = mix(0.95, 0.12, puddle);
	SPECULAR = mix(0.2, 0.7, puddle);
}
