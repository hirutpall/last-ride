shader_type spatial;
// Draft 29: the ground of Gauhati, flat. `plan` (data/gauhati/gauhati_ground.png, 2 m a point): r = metres inside the road
// ((r - 0.5) * 12), g = the same for the road with its footpath, b = grass. Tar, white lines at the rims, a kerb of stone,
// slabs, trodden red earth, April grass. Grain: shaders/d27_place.gdshaderinc.
uniform sampler2D plan : filter_linear, repeat_disable;
uniform vec4 area;
varying vec3 w;
#include "res://shaders/d27_place.gdshaderinc"

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = w.xz;
	vec4 m = texture(plan, (p - area.xy) / area.zw);
	float in_ = (m.r - 0.5) * 12.0;
	float pave = (m.g - 0.5) * 12.0;
	float soft = clamp(fwidth(p.x) + fwidth(p.y), 0.02, 0.6);
	vec4 t = texture(pb, p * 0.42);
	vec4 s = texture(pa, p * 0.5);
	float a = cloud(p * 0.043), b = cloud(p * 0.12 + 0.4);
	float g = clamp(0.5 + (t.g - 0.5) * 2.2, 0.0, 1.2);
	vec3 grass = mix(vec3(0.07, 0.11, 0.03), vec3(0.15, 0.17, 0.055), a) * (0.55 + 0.8 * g);
	vec3 earth = mix(vec3(0.19, 0.115, 0.065), vec3(0.27, 0.18, 0.11), b) * (0.7 + 0.5 * g);
	vec3 c = mix(earth, grass, smoothstep(0.42, 0.62, a * 0.6 + b * 0.4));
	c = mix(c, grass, smoothstep(0.3, 0.7, m.b + (b - 0.5) * 0.3));
	vec2 q = abs(fract(p * 1.6) - 0.5);
	float gap = smoothstep(0.47, 0.49, max(q.x, q.y)) * (1.0 - smoothstep(0.05, 0.3, soft));
	vec3 slab = vec3(0.27, 0.255, 0.235) * (0.75 + 0.5 * s.b) * (0.8 + 0.4 * b) * (1.0 - 0.45 * gap);
	c = mix(c, slab, smoothstep(-soft, soft, pave));
	float tar = clamp(0.5 + (t.b - 0.5) * 2.0, 0.0, 1.2);
	vec3 road = mix(vec3(0.07, 0.069, 0.068), vec3(0.12, 0.115, 0.108), b) * (0.62 + 0.75 * tar);
	road = mix(road, road * 0.55, smoothstep(0.62, 0.7, cloud(p * 0.031 + 0.7)));            // mended with new tar
	float dust = smoothstep(0.9, 0.0, in_) * 0.55;
	road = mix(road, earth * 0.8, dust);
	float on = smoothstep(-soft, soft, in_);
	float line = smoothstep(0.32 - soft, 0.34, in_) * (1.0 - smoothstep(0.44, 0.46 + soft, in_)) * smoothstep(0.35, 0.55, t.b + 0.15) * step(0.0, pave - in_ - 1.8);
	road = mix(road, vec3(0.5, 0.49, 0.45), line * 0.8);
	c = mix(c, road, on);
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.82, on);
	SPECULAR = 0.25;
	if (bumps > 0.5) {
		NORMAL = relief(VERTEX, NORMAL, mix(t.g, t.b, on), 0.028 * (1.0 - smoothstep(0.05, 0.25, soft)));
	}
}
