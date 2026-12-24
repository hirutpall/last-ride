shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled;
// Draft 23: the flood in the last room (D23Place.water). The mesh lies on the floor; every point is raised by the
// depth of the water there: it runs out from under the hole (front) and gets thin at the window, where it falls
// over the edge. So its rim always lies on the floor. Reads no screen.
uniform float level = 0.0;       // metres in the middle of the room
uniform float front = 99.0;      // how far it has run from under the hole
uniform float boil = 0.0;        // how hard the water comes down
uniform vec2 hole = vec2(0.0);   // x, z of the hole
uniform float brink = -7.0;      // z of the window's edge
uniform float glow = 0.3;
varying vec2 at;
varying float deep;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	at = VERTEX.xz;
	float r = length(at - hole);
	deep = level * smoothstep(front, front - 2.2, r) * mix(0.1, 1.0, smoothstep(brink, brink + 2.6, at.y));
	deep += deep * 0.35 * smoothstep(1.6, 0.0, abs(front - 1.4 - r));             // the wave that runs ahead
	deep *= 1.0 + 0.16 * sin(at.y * 1.9 + TIME * 5.0) + 0.12 * sin(at.x * 2.7 - TIME * 4.0);
	deep += boil * level * 0.5 * smoothstep(2.6, 1.2, r) * noise(at * 3.0 + TIME * 6.0);
	VERTEX.y += deep;
}
void fragment() {
	vec2 run = vec2(0.0, TIME * 1.6);   // towards the window
	float waves = noise(at * vec2(2.2, 1.5) + run) * 0.55 + noise(at * vec2(5.5, 3.5) + run * 2.1) * 0.45;
	float look = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	float r = length(at - hole);
	vec3 c = mix(vec3(0.012, 0.035, 0.045), vec3(0.06, 0.11, 0.13), waves);
	c += vec3(0.10, 0.14, 0.19) * look * (0.3 + waves);
	float foam = smoothstep(0.62, 0.8, waves + 0.12 * look) * 0.35;
	foam = max(foam, boil * smoothstep(3.4, 1.5, r + waves * 1.3));                 // white where it comes down
	foam = max(foam, smoothstep(0.0, 1.0, 1.0 - abs(front - 0.9 - r)) * waves);      // and at its front
	foam = max(foam, 0.7 * smoothstep(brink + 1.1, brink + 0.1, at.y) * smoothstep(0.35, 0.75, waves));
	c = mix(c, vec3(0.4, 0.47, 0.5), clamp(foam, 0.0, 0.8));
	ALBEDO = c * 0.42;
	EMISSION = c * glow;
	ALPHA = smoothstep(0.002, 0.05, deep) * mix(0.62, 0.97, smoothstep(0.03, 0.2, deep));
	ROUGHNESS = 0.15;
}
