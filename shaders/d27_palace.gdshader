shader_type spatial;
// Draft 27: d22_palace.gdshader with photo grain ([d27_real] places; d27_place.gdshaderinc). Floors and walls of the palace, painted
// from the place in the world.
// floor: square tiles, a border, a star of 16 points at `star_at`; wall: tiled dado, band, old plaster.
uniform vec3 tile_a : source_color = vec3(0.62, 0.55, 0.42);
uniform vec3 tile_b : source_color = vec3(0.30, 0.13, 0.08);
uniform vec3 plaster : source_color = vec3(0.50, 0.44, 0.32);
uniform vec3 band : source_color = vec3(0.09, 0.12, 0.22);
uniform float tile_size = 1.0;
uniform float star = 0.0;      // its radius, 0 = none
uniform vec2 star_at = vec2(0.0);
uniform float papered = 0.85;   // dark red wallpaper up to 3.35 m
uniform float dado = 1.25;     // height of the tiled part of a wall
uniform float story = 4.4;     // floors repeat after this height
uniform float outside = 0.0;   // 1: dressed stone instead of tiles, rain streaks, fewer bare bricks (D39Palace)
// Floors a little polished (D39Shine; 0 = dull): the lamps (place, w = how much) are mirrored softly.
uniform float shine = 0.0;
uniform int lamps = 0;
uniform vec4 lamp[8];
uniform vec4 lamp_color[8];
varying vec3 w;
varying vec3 wn;

#include "res://shaders/d27_place.gdshaderinc"
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float line(float v, float wide) { float f = fwidth(v); return 1.0 - smoothstep(wide, wide + f, abs(v)); }

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }

void fragment() {
	vec3 glow = vec3(0.0); float spec = 0.35;
	vec3 c; float rough = 0.55; float tall = 0.0; float deep = 0.0;
	if (wn.y < -0.6) {                                                        // seen from below: dark beams
		float b = fract(w.x * 1.25);
		c = vec3(0.11, 0.055, 0.03) * (0.95 + (texture(pa, w.xz * vec2(0.5, 0.5)).a - 0.5) * 1.8) * (step(0.16, b) * 0.55 + 0.45);
	} else if (wn.y > 0.6) {
		vec2 p = w.xz / tile_size;
		vec2 id = floor(p); vec2 f = fract(p) - 0.5;
		vec4 g4 = texture(pa, w.xz * 0.5 + hash(id) * vec2(0.37, 0.61));
		float worn = clamp(0.5 + (g4.b - 0.5) * 1.6 + (cloud(w.xz * 0.09) - 0.5) * 0.7, 0.0, 1.0);
		tall = g4.b * 0.4;
		float near_ = 1.0 - smoothstep(0.012, 0.045, length(fwidth(w.xz)));      // (far away the joints would sparkle)
		deep = 0.012 * near_;
		c = tile_a * (0.78 + 0.22 * hash(id)) * (0.72 + 0.45 * worn);
		float corner = step(0.5 - 0.07, abs(f.x) * 0.5 + abs(f.y) * 0.5);   // small dark stones where four meet
		c = mix(c, tile_b * 0.7, corner);
		float grout = max(line(0.5 - abs(f.x), 0.012), line(0.5 - abs(f.y), 0.012));
		if (star > 0.0) {
			vec2 q = w.xz - star_at; float r = length(q); float a = atan(q.y, q.x);
			float in_disc = step(r, star);
			float k8 = abs(fract(a / 6.2831853 * 8.0) - 0.5) * 2.0;           // 1 at a point of the star
			float big = step(r, star * mix(0.34, 0.86, k8));
			float k8b = abs(fract(a / 6.2831853 * 8.0 + 0.5) - 0.5) * 2.0;
			float small = step(r, star * mix(0.28, 0.6, k8b));
			float half_ = step(0.5, fract(a / 6.2831853 * 8.0));               // each point half light, half dark
			vec3 s = tile_a * 1.05;
			s = mix(s, mix(tile_b, tile_b * 0.55, half_), small);
			s = mix(s, mix(tile_b * 1.25, tile_a * 0.8, half_), big * (1.0 - small));
			float ring = step(star * 0.9, r) * step(r, star * 0.965);
			float block = step(0.5, fract(a / 6.2831853 * 28.0));
			s = mix(s, mix(tile_b, tile_a, block), ring);
			s *= 0.72 + 0.45 * worn;
			c = mix(c, s, in_disc);
			grout *= 1.0 - in_disc;
			grout = max(grout, line(r - star, 0.03));
		}
		c = mix(c, c * 0.25, grout);
		tall -= grout * 0.5;
		rough = mix(0.32, 0.7, worn);
		if (shine > 0.0) {
			rough = mix(rough, mix(0.2, 0.42, worn) + grout * 0.35 * near_, shine);
			spec = mix(0.35, 0.6, shine);
			deep *= 1.0 - 0.6 * shine;
			vec3 to = normalize(w - CAMERA_POSITION_WORLD);
			vec2 tilt = (vec2(hash(id), hash(id + 7.3)) - 0.5) * 0.022 + (vec2(g4.r, g4.b) - 0.5) * 0.03;      // no stone lies quite level
			vec3 r = reflect(to, normalize(vec3(tilt.x, 1.0, tilt.y)));
			vec2 rh = normalize(r.xz + vec2(1e-4));
			float power = shine * (1.0 - 0.45 * worn) * (1.0 - 0.8 * grout * near_) * (0.22 + 0.78 * pow(1.0 - clamp(-to.y, 0.0, 1.0), 3.0));
			for (int i = 0; i < lamps; i++) {
				vec3 d = lamp[i].xyz - w;
				if (d.y < 0.3 || d.y > 4.3) continue;                            // (a lamp of another floor)
				float far = length(d);
				vec3 l = d / far;
				float side = 2.0 * (1.0 - dot(normalize(l.xz + vec2(1e-4)), rh));
				float up = l.y - r.y;
				glow += lamp_color[i].rgb * lamp[i].w * power * 0.5 * exp(-side / (0.0035 + 0.04 / (far * far)) - up * up / 0.014);
			}
		}
	} else {
		float u = abs(wn.x) > abs(wn.z) ? w.z : w.x;
		float h = mod(w.y + 0.02, story);
		vec2 p = vec2(u, h);
		vec4 g1 = texture(pa, vec2(u, -w.y) * 0.5); float s_ = texture(pa, vec2(u, -w.y) * 0.21 + 0.3).r; float big = cloud(p * 0.083 + 0.2);
		float old = clamp(0.5 + (g1.r - 0.5) * 1.6 + (s_ - 0.5) * 1.3 + (big - 0.5) * 0.3, 0.0, 1.0);
		tall = g1.r + 0.3; deep = 0.016;
		c = plaster * (0.62 + 0.6 * old);
		float edge = big * 0.75 + s_ * 0.35 + (g1.r - 0.5) * 0.25;
		edge -= outside * 0.05;
		float fallen = smoothstep(0.79, 0.805, edge); // plaster gone: bricks
		c *= 1.0 - 0.3 * smoothstep(0.75, 0.79, edge);
		vec3 brick = vec3(0.26, 0.11, 0.07) * (0.92 + (g1.g - 0.5) * 1.9);
		tall = mix(tall, g1.g * 0.8, fallen);
		c = mix(c, brick, fallen);
		c = mix(c, vec3(0.2, 0.05, 0.03) * (0.6 + 0.7 * old) * (0.86 + 0.28 * step(0.5, fract(u * 2.2)) + 0.22 * step(length(vec2(fract(u * 2.2) - 0.25, (fract(h * 2.2 + 0.5 * step(0.5, fract(u * 1.1))) - 0.5) * 0.6)), 0.13)), step(dado, h) * step(h, 3.35) * (1.0 - fallen) * papered);
		c *= 0.65 + 0.35 * smoothstep(0.0, 1.6, story - h);                   // soot under the ceiling
		if (outside > 0.5) {
			float rain = texture(pa, vec2(u * 0.7, -w.y * 0.04)).r;
			c *= 1.0 - 0.45 * smoothstep(0.48, 0.75, rain) * smoothstep(0.6, 3.6, h);
			if (w.y < 1.35) {                                                 // a foot of dressed stone
				float row = floor(w.y / 0.45);
				vec2 f = vec2(fract(u / 1.1 + 0.5 * mod(row, 2.0)) - 0.5, fract(w.y / 0.45) - 0.5);
				float id = hash(vec2(floor(u / 1.1 + 0.5 * mod(row, 2.0)), row));
				float gap = max(line((0.5 - abs(f.x)) * 1.1, 0.012), line((0.5 - abs(f.y)) * 0.45, 0.012));
				c = tile_a * (0.55 + 0.25 * id) * (0.6 + 0.8 * texture(pa, vec2(u, -w.y) * 0.5 + id).b) * (1.0 - 0.7 * gap);
				c *= 0.6 + 0.4 * smoothstep(0.0, 0.8, w.y);
				tall = 0.7 - gap * 0.6; deep = 0.016;
			}
		} else if (h < dado) {
			vec2 t = vec2(u, h) / 0.28; vec2 f = fract(t) - 0.5; vec2 id = floor(t);
			c = mix(tile_a * 0.8, band * 1.8, step(0.5, hash(id * 0.5 + floor(mod(id.x + id.y, 2.0)) * 9.0)) * 0.35);
			c = mix(c, tile_b, step(abs(f.x) + abs(f.y), 0.2));
			c *= 1.0 - 0.7 * max(line(0.5 - abs(f.x), 0.03), line(0.5 - abs(f.y), 0.03));
			c *= 0.6 + 0.6 * old;
			tall = 0.6 - 0.5 * max(line(0.5 - abs(f.x), 0.03), line(0.5 - abs(f.y), 0.03));
			rough = 0.3;
		}
		float at_band = abs(h - dado - 0.06);
		if (at_band < 0.09 && outside < 0.5) { c = mix(band, tile_a, step(0.5, fract(u * 3.5 + floor(h * 11.0) * 0.5))) * 0.9; rough = 0.3; }
		if (h < 0.16 && outside < 0.5) { c = band * 0.8; }
	}
	if (bumps > 0.5 && deep > 0.0) { NORMAL = relief(VERTEX, NORMAL, tall, deep); }
	ALBEDO = c; ROUGHNESS = rough; SPECULAR = spec; EMISSION = glow;
}
