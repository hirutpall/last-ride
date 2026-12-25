shader_type spatial;
render_mode cull_back;
// Draft 27: d24_town.gdshader with photo grain in place of made noise: everything built on the island ([d27_real] places).
// COLOR.rgb = its paint, COLOR.a = what it is made of (D24Boxes): 1 plain, .85 plaster, .7 tin, .55 wood, .4 brick, .25 a flat
// roof, .1 it glows. Three looks at a picture for most of it: cheaper than before.
#include "res://shaders/d27_place.gdshaderinc"
uniform float local = 0.0;
varying vec3 w;
varying vec3 wn;
varying flat vec4 col;

void vertex() {
	w = mix((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, VERTEX, local);
	wn = normalize(mix(mat3(MODEL_MATRIX) * NORMAL, NORMAL, local));
	col = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
}

void fragment() {
	vec3 c = col.rgb;
	float kind = col.a;
	float rough = 0.88;
	float metal = 0.0;
	vec3 glow = vec3(0.0);
	float h = 0.5;
	float deep = 0.0;
	bool flat_ = abs(wn.y) > 0.6;
	float u = abs(wn.x) > abs(wn.z) ? w.z : w.x;
	vec2 p = flat_ ? w.xz : vec2(u, -w.y);
	vec4 a = texture(pa, p * 0.5);
	float big = cloud(p * 0.071 + 0.31);
	if (kind < 0.18) {
		glow = c * 2.2;
	} else if (kind < 0.33) {                              // a flat roof of concrete: dark where the rain stands
		float s_ = texture(pa, p * 0.19 + 0.4).b;
		c *= 0.9 + (a.b - 0.5) * 1.5 + (s_ - 0.5) * 1.0 + (big - 0.5) * 0.5;
		vec2 s = abs(fract(p * 0.4) - 0.5);
		c *= 1.0 - 0.35 * step(0.488, max(s.x, s.y));
		float wet = smoothstep(0.56, 0.7, big);
		c *= 1.0 - 0.35 * wet;
		rough = mix(0.95, 0.5, wet);
		h = a.b;
		deep = 0.02;
	} else if (kind < 0.48) {                              // bricks
		c *= 0.92 + (a.g - 0.5) * 1.9;
		c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.05, 1.0, 0.9), smoothstep(0.36, 0.24, a.g) * 0.7);   // the mortar is grey
		c *= 0.8 + 0.4 * big;
		c *= mix(0.55, 1.0, smoothstep(0.0, 0.9, w.y + 0.5 * big));
		h = a.g;
		deep = 0.03;
	} else if (kind < 0.63) {                              // planks
		c *= 0.92 + (a.a - 0.5) * 1.9 + (big - 0.5) * 0.4;
		h = a.a;
		deep = 0.02;
	} else if (kind < 0.78) {                              // corrugated tin, rust from below
		float x = (flat_ ? w.x + w.z * 0.02 : u) * 42.0;
		float far = clamp(1.0 - fwidth(x) * 0.5, 0.0, 1.0);
		float wave = sin(x) * far;
		vec4 b = texture(pb, p * 0.36);
		c *= 0.88 + 0.12 * wave + (b.r - 0.5) * 1.0;
		float rust = smoothstep(0.5, 0.66, big * 0.65 + b.g * 0.35 + (b.r - 0.5) * 0.4);
		c = mix(c, vec3(0.17, 0.06, 0.022) * (0.4 + 1.3 * b.g), rust * 0.88);
		rough = mix(0.42, 0.92, rust);
		metal = 0.35 * (1.0 - rust);
		h = wave * 0.5;
		deep = 0.012 * (flat_ ? 0.7 : 1.0);
	} else if (kind < 0.93) {                              // painted plaster: stains run down, bricks where it has fallen off
		float s_ = texture(pa, p * 0.23 + 0.17).r;
		c *= 0.9 + (a.r - 0.5) * 1.5 + (s_ - 0.5) * 1.4;
		float run = cloud(vec2(p.x * 0.31, p.y * 0.03 + 0.4));
		c *= 1.0 - 0.45 * smoothstep(0.52, 0.8, run);
		float edge = big * 0.75 + s_ * 0.35 + (a.r - 0.5) * 0.25;
		float gone = smoothstep(0.74, 0.755, edge);
		vec3 brick = vec3(0.19, 0.065, 0.038) * (0.92 + (a.g - 0.5) * 1.9);
		c = mix(c * (1.0 - 0.35 * smoothstep(0.70, 0.74, edge) * (1.0 - gone)), brick, gone);
		c *= mix(0.45, 1.0, smoothstep(0.0, 1.1, w.y + 0.45 * s_));       // splashed with mud
		h = mix(a.r + 0.35, a.g * 0.8, gone);
		deep = 0.022;
	} else {
		c *= 0.96 + (a.b - 0.5) * 0.7 + (big - 0.5) * 0.25;
		rough = mix(0.85, 0.32, local);
		c *= mix(1.0, mix(0.4, 1.0, smoothstep(0.2, 0.8, w.y + 0.3 * big)), local);
	}
	if (bumps > 0.5 && deep > 0.0) {
		NORMAL = relief(VERTEX, NORMAL, h, deep);
	}
	ALBEDO = c;
	EMISSION = glow;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.3;
}
