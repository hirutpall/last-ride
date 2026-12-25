shader_type spatial;
#define LIGHT
// Draft 27, step 4: asphalt with worn paint, cracks, repairs and a broken edge that ends in the dirt.
// UV = metres (left of the road's middle, along it). One surface instead of eleven layers.
#include "d27_street.gdshaderinc"
uniform sampler2D tar_color : source_color, TILE;
uniform sampler2D tar_normal : TILE;
uniform sampler2D damage : TILE;  // R cracks, G newer tar, B its seams, A stains; 8 x 40 m
uniform vec3 tar_tint = vec3(1.0);
uniform vec3 paint_color = vec3(0.7);
uniform float half_width = 4.0;
uniform float outer = 8.0;        // the kerb on the left
uniform float ragged = 0.35;      // how far the broken edge wanders (m)
uniform float both = 0.0;         // 1: the right edge is broken too (lanes)
uniform float paint = 1.0;
uniform vec4 dash = vec4(8.0, 3.0, 0.15, 0.0);   // every, length, width
uniform vec4 edge = vec4(0.25, 0.12, 0.0, 0.0);  // inset, width
uniform float worn = 0.5;

float hash(float p) {
	return fract(sin(p * 12.9898) * 43758.5453);
}

float stripe(float d, float width, float soft) {
	return 1.0 - smoothstep(width * 0.5 - soft, width * 0.5 + soft, abs(d));
}

void fragment() {
	vec2 p = UV;
	vec2 w = at.xz;
	vec4 big = texture(noise, w / 43.0);
	vec4 mid = texture(noise, w / 6.1);
	vec4 tar = texture(tar_color, w / 1.9);
	float dh;
	vec3 dirt = dirt_at(w, big, dh);

	// pieces of 40 m, each turned another way, so nothing comes back regularly
	float piece = floor(p.y / 40.0);
	float h = hash(piece + 3.0);
	vec2 q = vec2(p.x, p.y) / vec2(8.0, 40.0) + vec2(0.5, 0.0);
	vec2 dx = dFdx(q);
	vec2 dy = dFdy(q);
	if (h > 0.5) { q.x = 1.0 - q.x; }
	if (fract(h * 7.0) > 0.5) { q.y = 1.0 - q.y; }
	vec4 hurt = textureGrad(damage, q, dx, dy) * step(abs(p.x), 4.0);

	float grey = 0.80 + 0.42 * (big.b - 0.5) + 0.22 * (mid.r - 0.5);
	vec3 c = tar.rgb * tar_tint * (grey + 0.12);
	float side = half_width * 0.5;
	float track = exp(-pow((abs(abs(p.x) - side) - 0.78) / 0.30, 2.0)) * (0.35 + 0.8 * big.g) * step(0.5, half_width - 2.0);
	c *= 1.0 - 0.17 * track;
	c *= 1.0 - 0.16 * stripe(abs(p.x) - side, 0.5, 0.25) * mid.g * step(0.5, half_width - 2.0);  // oil
	vec3 fresh = tar.rgb * tar_tint * 0.60 * (0.9 + 0.2 * mid.r);
	c = mix(c, fresh, hurt.g * 0.85);
	c *= 1.0 - 0.45 * hurt.a * (1.0 - hurt.g);
	c *= 1.0 - 0.58 * max(hurt.r * (0.35 + big.b), hurt.b * 0.8);

	// paint: gone where the stones stand out and where wheels cross it
	float soft = max(fwidth(p.x) * 0.7, 0.006);
	float along = max(fwidth(p.y) * 0.7, 0.02);
	float da = mod(p.y, dash.x);
	float mark = stripe(p.x, dash.z, soft) * smoothstep(-along, along, da) * (1.0 - smoothstep(dash.y - along, dash.y + along, da));
	mark = max(mark, stripe(abs(p.x) - (half_width - edge.x), edge.y, soft));
	float left_ = smoothstep(worn - 0.22, worn + 0.10, mid.b * 0.62 + (1.0 - tar.a) * 0.18 + big.g * 0.30 + 0.06);
	mark *= paint * mix(0.14, 0.95, left_) * (1.0 - hurt.g * 0.9) * (1.0 - 0.8 * hurt.r);
	c = mix(c, paint_color * (0.72 + 0.45 * tar.g) * mix(1.0, 0.78, mid.g), mark);

	// the edge: tar breaks off, dirt lies on it
	float wander = ((mid.r - 0.5) * 0.9 + (big.g - 0.5) * 1.3) * ragged + (tar.a - 0.5) * 0.05;
	float reach = half_width + 0.05 + wander - p.x;                       // > 0: tar
	reach = mix(reach, min(reach, half_width + 0.05 + wander + p.x), both);
	float bare = 1.0 - smoothstep(-0.02, 0.02 + soft, reach);
	float inner = p.x + half_width;                                       // metres from the right kerb
	float dust = max(smoothstep(1.5, 0.0, reach), smoothstep(0.9, 0.0, inner) * (1.0 - both)) * (0.25 + 0.95 * mid.a) + 0.10 * big.r;
	dust = clamp(dust * 0.8 - tar.a * 0.18, 0.0, 0.85);
	c = mix(c, dirt * 0.95, dust);
	c *= 1.0 - 0.5 * smoothstep(0.10, 0.0, abs(reach - 0.01)) * smoothstep(0.08, 0.02, fwidth(p.x));  // the little step
	c = mix(c, dirt, bare);
	float ruts = exp(-pow((abs(p.x - half_width - 1.9 + (big.g - 0.5) * 0.9) - 0.62) / 0.24, 2.0)) * bare * (1.0 - both) * smoothstep(0.35, 0.6, big.b + mid.r * 0.3);
	c *= 1.0 - 0.24 * ruts;                                               // where autos pull over
	c *= 1.0 - 0.34 * smoothstep(0.55, 0.0, outer - p.x) * (0.6 + 0.6 * mid.r) - 0.28 * smoothstep(0.35, 0.0, inner) * (1.0 - both);  // silt by the kerb

	float rough = mix(0.90 - 0.12 * track + 0.05 * tar.a - 0.14 * hurt.g, 0.97, max(bare, dust));
	vec2 n = vec2(0.0);
#ifndef LIGHT
	n = mix(bump(tar_normal, w / 1.9) * (0.75 - 0.35 * mark), bump(dirt_normal, w / 2.3) * 0.9, max(bare, dust * 0.7));
#endif
	soak(big, mix(tar.a, dh, bare), 0.05 * track + 0.10 * bare - 0.08 * mark, c, rough, n);
	NORMAL = normalize((VIEW_MATRIX * vec4(n.x, 1.0, n.y, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
