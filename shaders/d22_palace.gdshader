shader_type spatial;
// Draft 22: floors and walls of the palace, painted from the place in the world, no picture files.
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
varying vec3 w;
varying vec3 wn;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float line(float v, float wide) { float f = fwidth(v); return 1.0 - smoothstep(wide, wide + f, abs(v)); }

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }

void fragment() {
	vec3 c; float rough = 0.55;
	if (wn.y < -0.6) {                                                        // seen from below: dark beams
		float b = fract(w.x * 1.25);
		c = vec3(0.11, 0.055, 0.03) * (0.7 + 0.5 * noise(w.xz * vec2(9.0, 1.2))) * (step(0.16, b) * 0.55 + 0.45);
	} else if (wn.y > 0.6) {
		vec2 p = w.xz / tile_size;
		vec2 id = floor(p); vec2 f = fract(p) - 0.5;
		float worn = noise(w.xz * 1.7) * 0.6 + noise(w.xz * 7.0) * 0.4;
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
		rough = mix(0.32, 0.7, worn);
	} else {
		float u = abs(wn.x) > abs(wn.z) ? w.z : w.x;
		float h = mod(w.y + 0.02, story);
		vec2 p = vec2(u, h);
		float old = noise(p * 0.9) * 0.55 + noise(p * 3.7) * 0.3 + noise(p * 14.0) * 0.15;
		c = plaster * (0.62 + 0.6 * old);
		float fallen = smoothstep(0.70, 0.73, noise(p * 0.75 + 7.0) * 0.72 + noise(p * 5.0) * 0.28); // plaster gone: bricks
		vec2 b = vec2(u * 4.0 + 0.5 * floor(mod(h * 12.0, 2.0)), h * 12.0);
		vec3 brick = vec3(0.26, 0.11, 0.07) * (0.6 + 0.6 * hash(floor(b)));
		brick *= 1.0 - 0.6 * max(line(0.5 - abs(fract(b.x) - 0.5), 0.05), line(0.5 - abs(fract(b.y) - 0.5), 0.08));
		c = mix(c, brick, fallen);
		c = mix(c, vec3(0.2, 0.05, 0.03) * (0.6 + 0.7 * old) * (0.86 + 0.28 * step(0.5, fract(u * 2.2)) + 0.22 * step(length(vec2(fract(u * 2.2) - 0.25, (fract(h * 2.2 + 0.5 * step(0.5, fract(u * 1.1))) - 0.5) * 0.6)), 0.13)), step(dado, h) * step(h, 3.35) * (1.0 - fallen) * papered);
		c *= 0.65 + 0.35 * smoothstep(0.0, 1.6, story - h);                   // soot under the ceiling
		if (h < dado) {
			vec2 t = vec2(u, h) / 0.28; vec2 f = fract(t) - 0.5; vec2 id = floor(t);
			c = mix(tile_a * 0.8, band * 1.8, step(0.5, hash(id * 0.5 + floor(mod(id.x + id.y, 2.0)) * 9.0)) * 0.35);
			c = mix(c, tile_b, step(abs(f.x) + abs(f.y), 0.2));
			c *= 1.0 - 0.7 * max(line(0.5 - abs(f.x), 0.03), line(0.5 - abs(f.y), 0.03));
			c *= 0.6 + 0.6 * old;
			rough = 0.3;
		}
		float at_band = abs(h - dado - 0.06);
		if (at_band < 0.09) { c = mix(band, tile_a, step(0.5, fract(u * 3.5 + floor(h * 11.0) * 0.5))) * 0.9; rough = 0.3; }
		if (h < 0.16) { c = band * 0.8; }
	}
	ALBEDO = c; ROUGHNESS = rough; SPECULAR = 0.35;
}
