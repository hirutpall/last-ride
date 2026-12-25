shader_type spatial;
#define LIGHT
// Draft 27, step 4: kerb stones, painted black and white by turns, chipped, dirty at the foot.
// UV = metres (round the stone, along the road), UV2.x = height, UV2.y = 1: painted.
#include "d27_street.gdshaderinc"
uniform sampler2D stone : source_color, TILE;  // alpha: where the paint is off
uniform float block = 1.0;
uniform vec3 black = vec3(0.03);
uniform vec3 white = vec3(0.6);

void fragment() {
	vec2 w = vec2(UV.x, UV.y);
	vec4 mid = texture(noise, vec2(UV.x * 0.5, UV.y / 6.1) + 0.2);
	vec4 big = texture(noise, vec2(0.3, UV.y / 43.0));
	vec4 s = texture(stone, w / 1.3);
	float dh;
	vec3 dirt = dirt_at(at.xz + at.y, big, dh);
	float n = floor(UV.y / block);
	float end = abs(fract(UV.y / block + 0.5) - 0.5) * block;
	float shade = 0.86 + 0.28 * fract(sin(n * 78.233) * 43758.5);
	vec3 coat = mix(white, black, mod(n, 2.0)) * (0.8 + 0.4 * mid.r);
	float off = clamp(s.a + smoothstep(0.55, 0.9, mid.g) * 0.7 + smoothstep(0.03, 0.0, end) * 0.6, 0.0, 1.0);
	vec3 c = mix(coat * (0.55 + 0.75 * s.g), s.rgb * 0.80, off * UV2.y + (1.0 - UV2.y)) * shade;
	c *= 1.0 - 0.75 * smoothstep(0.014, 0.004, end) * smoothstep(0.03, 0.006, fwidth(UV.y));  // the joint
	c = mix(c, dirt * 0.8, clamp(smoothstep(0.075, 0.0, UV2.x - 0.05 * mid.b) * 0.85 + 0.16 * mid.a, 0.0, 0.9));
	float rough = 0.85;
	c *= mix(1.0, 0.62, wet);
	rough = mix(rough, 0.35, wet);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
