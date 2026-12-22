shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Draft 19 M7: stars, the moon and the city's glow, behind everything.
uniform float night = 0.0;
uniform float stars = 0.8;
uniform vec4 city_glow : source_color = vec4(0.2, 0.12, 0.07, 1.0);
varying vec3 way;

void vertex() {
	way = VERTEX;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = 0.00001 * POSITION.w;  // as far away as can be
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 r = normalize(way);
	float up = r.y;
	vec3 c = city_glow.rgb * exp(-max(up, 0.0) * 7.0) * step(-0.05, up);
	vec2 g = vec2(atan(r.x, r.z) * 38.0, asin(clamp(up, -1.0, 1.0)) * 38.0);
	vec2 cell = floor(g);
	float h = hash(cell);
	vec2 at = vec2(hash(cell + 3.1), hash(cell + 7.7)) * 0.7 + 0.15;
	float d = length(fract(g) - at);
	float star = step(0.8, h) * smoothstep(0.075, 0.0, d) * (0.35 + 0.65 * hash(cell + 1.3));
	star *= 0.75 + 0.25 * sin(TIME * 2.0 + h * 90.0);
	c += vec3(0.8, 0.87, 1.0) * star * stars * smoothstep(0.08, 0.4, up);
	vec3 moon = normalize(vec3(0.45, 0.5, -0.75));
	float m = dot(r, moon);
	c += vec3(0.85, 0.88, 0.95) * smoothstep(0.99955, 0.9997, m) * 0.9 + vec3(0.2, 0.25, 0.36) * pow(max(m, 0.0), 260.0) * 0.5;
	ALBEDO = c * night;
}
