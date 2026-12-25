shader_type spatial;
#define LIGHT
// Draft 27, step 4: flat ground beside the road: pavers, grass or tar (`top`) with dirt coming through.
#include "d27_street.gdshaderinc"
uniform sampler2D top_color : source_color, TILE;
uniform sampler2D top_normal : TILE;
uniform float top_size = 2.4;    // metres of one picture
uniform vec3 top_tint = vec3(1.0);
uniform float dirty = 0.3;       // 0 none .. 1 only dirt
uniform float seam = 0.5;        // how much the dirt stays in the low places
uniform float bumps = 1.0;

void fragment() {
	vec2 w = at.xz;
	vec4 big = texture(noise, w / 43.0);
	vec4 mid = texture(noise, w / 6.1);
	vec4 t = texture(top_color, w / top_size);
	float dh;
	vec3 dirt = dirt_at(w, big, dh);
	vec3 c = t.rgb * top_tint * (0.78 + 0.26 * big.b + 0.20 * mid.r);
	float k = smoothstep(0.0, 0.28, mid.a * 0.45 + big.g * 0.55 - (1.0 - dirty) - (t.a - 0.5) * seam);
	c = mix(c, dirt, k);
	float rough = mix(0.88, 0.97, k);
	vec2 n = vec2(0.0);
#ifndef LIGHT
	n = mix(bump(top_normal, w / top_size), bump(dirt_normal, w / 2.3) * 0.9, k) * bumps;
#endif
	soak(big, mix(t.a, dh, k), -0.03, c, rough, n);
	NORMAL = normalize((VIEW_MATRIX * vec4(n.x, 1.0, n.y, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
