shader_type spatial;
// Draft 29: the Brahmaputra (brown-grey, it moves) and the tank Dighalipukhuri (green, still).
uniform vec3 depth_col : source_color = vec3(0.2, 0.19, 0.15);
uniform vec3 sky : source_color = vec3(0.66, 0.72, 0.76);
uniform vec2 flow = vec2(-0.05, 0.02);
uniform float rough = 1.0;
uniform float evening = 0.0;      // Draft 42 (D42Sunset): the sun low over it
uniform vec3 sun_at = vec3(-0.8, 0.1, -0.55);
uniform vec3 fire : source_color = vec3(1.0, 0.5, 0.2);
varying vec3 w;
#include "res://shaders/d27_place.gdshaderinc"

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = w.xz;
	vec2 f = flow * TIME;
	float a = texture(pb, p * 0.021 + f * 0.6).a, b = texture(pb, p * 0.093 - f.yx).a;
	float a2 = texture(pb, p * 0.021 + f * 0.6 + vec2(0.008, 0.0)).a, b2 = texture(pb, p * 0.093 - f.yx + vec2(0.0, 0.02)).a;
	float calm = rough * 0.55 / (1.0 + 4.0 * (fwidth(p.x) + fwidth(p.y)));      // (far away the waves melt together)
	vec3 n = normalize(vec3((a - a2) * 3.0 + (b - b2) * 1.4, 1.0, (b2 - b) * 1.4 + (a - a2) * 1.5) * vec3(calm, 1.0, calm));
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
	ALBEDO = depth_col * (0.75 + 0.5 * a);
	EMISSION = sky * (0.05 + 0.5 * fr) * (0.85 + 0.3 * b);
	if (evening > 0.0) {
		vec3 r = reflect(-v, normalize(vec3(n.x * 1.6, 1.0, n.z * 1.6)));
		r.y = abs(r.y);
		float s = max(dot(normalize(r), sun_at), 0.0);
		EMISSION += evening * fire * (pow(s, 14.0) * 0.18 + pow(s, 160.0) * 0.7) * (0.6 + 0.8 * b);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.24;
	SPECULAR = 0.5;
}
