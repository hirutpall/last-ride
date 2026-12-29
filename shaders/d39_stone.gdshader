shader_type spatial;
// The buildings upgrade, step 5 ([d39_palace]): carved stone, old wood and concrete of the palace, with the photo grain of the other places.
uniform vec3 tint : source_color = vec3(0.5, 0.42, 0.3);
uniform vec4 grain = vec4(1.0, 0.0, 0.0, 0.0);   // r plaster, g bricks, b concrete, a planks
varying vec3 w;
varying vec3 wn;
#include "res://shaders/d27_place.gdshaderinc"

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }

void fragment() {
	vec2 p = abs(wn.y) > 0.6 ? w.xz : vec2(abs(wn.x) > abs(wn.z) ? w.z : w.x, -w.y);
	float g = dot(texture(pa, p * 0.5), grain);
	float g2 = dot(texture(pa, p * 0.17 + 0.4), grain);
	float big = cloud(p * 0.11 + 0.17);
	float old = clamp(0.5 + (g - 0.5) * 1.5 + (g2 - 0.5) * 0.9, 0.0, 1.0);
	vec3 c = tint * (0.58 + 0.72 * old);
	float rain = texture(pa, vec2(p.x * 0.9, p.y * 0.05)).r;
	c *= 1.0 - 0.35 * smoothstep(0.5, 0.75, rain) * step(abs(wn.y), 0.6) * (1.0 - grain.a);
	c = mix(c, c * vec3(0.5, 0.55, 0.5), smoothstep(0.55, 0.8, big) * 0.6 * (1.0 - grain.a));   // black mould
	if (wn.y < -0.5) { c *= 0.6; }
	if (bumps > 0.5) { NORMAL = relief(VERTEX, NORMAL, g, 0.012); }
	ALBEDO = c; ROUGHNESS = mix(0.9, 0.6, grain.a); SPECULAR = 0.3;
}
