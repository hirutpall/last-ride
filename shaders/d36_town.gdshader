shader_type spatial;
render_mode cull_back;
// Draft 36: the port (D36Look; [d36_look] enabled = false: d27_town.gdshader as before). COLOR.a = what it is made of, as there (D24Boxes), and
// .96 poured concrete, 1 painted steel, .02 a window, .045 a steel door (D36Walls.pane: r, g = where on it, b = which one). The ground (a flat roof at height 0): slabs with joints, oil, painted lines, puddles. In what is
// wet the lamps nearest to the camera (lamp: place, w = how much) and the lit decks of the ship are mirrored; walls come from the probes.
#include "res://shaders/d27_place.gdshaderinc"
uniform float local = 0.0;
uniform int lamps = 0;
uniform vec4 lamp[10];
uniform vec4 lamp_color[10];
uniform float wetness = 1.0;
uniform float mirror = 1.0;
uniform float quay = -84.0;
varying vec3 w;
varying vec3 wn;
varying flat vec4 col;
varying vec3 on_it;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }

// (Smooth: the edges of puddles would show the blocks of a packed picture.)
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Dark seams of a grid of `size`, never thinner than a point of the picture.
float seams(vec2 p, vec2 size, float wide) {
	vec2 g = p / size;
	vec2 f = (0.5 - abs(fract(g) - 0.5)) * size;
	vec2 aa = max(fwidth(p) * 0.75, vec2(0.002));
	vec2 s = 1.0 - smoothstep(vec2(wide), vec2(wide) + aa, f);
	return max(s.x, s.y) * clamp(wide * 3.0 / max(aa.x, aa.y), 0.0, 1.0);
}

float line(float d, float half_) { float aa = max(fwidth(d), 0.004); return 1.0 - smoothstep(half_, half_ + aa, abs(d)); }

void vertex() {
	w = mix((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, VERTEX, local);
	wn = normalize(mix(mat3(MODEL_MATRIX) * NORMAL, NORMAL, local));
	on_it = COLOR.rgb;
	col = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
}

void fragment() {
	vec3 c = col.rgb;
	float kind = col.a;
	float rough = 0.88;
	float metal = 0.0;
	float spec = 0.3;
	vec3 glow = vec3(0.0);
	float h = 0.5;
	float deep = 0.0;
	bool flat_ = abs(wn.y) > 0.6;
	float u = abs(wn.x) > abs(wn.z) ? w.z : w.x;
	vec2 p = flat_ ? w.xz : vec2(u, -w.y);
	vec4 a = texture(pa, p * 0.5);
	float big = cloud(p * 0.071 + 0.31);
	if (kind < 0.03) {                                     // a window: frame, dirty glass, a room behind it (no walls: worked out from the view)
		vec2 q = on_it.rg * vec2(1.3, 1.9);
		float id = floor(on_it.b * 255.0 + 0.5);
		bool lit = on_it.b < 0.5;
		float r1 = hash(vec2(id, 3.0)), r2 = hash(vec2(id, 11.0)), r3 = hash(vec2(id, 23.0));
		vec2 aa = max(fwidth(q), vec2(0.002));
		vec2 cell = vec2(1.3 / 2.0, 1.9 / 3.0);
		vec2 g = (0.5 - abs(fract(q / cell) - 0.5)) * cell;
		vec2 b_ = min(q, vec2(1.3, 1.9) - q);
		vec2 bar2 = max(1.0 - smoothstep(vec2(0.018), vec2(0.018) + aa, g), 1.0 - smoothstep(vec2(0.055), vec2(0.055) + aa, b_));
		float bar = max(bar2.x, bar2.y);
		vec3 paint_ = mix(mix(vec3(0.22, 0.21, 0.18), vec3(0.05, 0.10, 0.085), step(0.45, r1)), vec3(0.14, 0.05, 0.03), step(0.8, r1)) * (0.6 + 0.8 * a.a);
		vec3 d = normalize(w - CAMERA_POSITION_WORLD);
		vec3 t_ = cross(wn, vec3(0.0, 1.0, 0.0));
		vec3 v = vec3(dot(d, t_), d.y, max(-dot(d, wn), 0.02));
		vec3 lo = vec3(-1.0, -1.0, 0.0), hi = vec3(2.2, 2.2, 3.0);
		vec3 far3 = (mix(lo, hi, step(vec3(0.0), v)) - vec3(q, 0.0)) / (v + vec3(1e-4) * (step(vec3(0.0), v) * 2.0 - 1.0));
		float hit = min(far3.x, min(far3.y, far3.z));
		vec3 at = vec3(q, 0.0) + v * hit;
		vec3 wall = mix(vec3(0.62, 0.5, 0.34), vec3(0.34, 0.46, 0.44), step(0.6, r2));
		vec3 room = wall;
		if (hit == far3.y) room = v.y > 0.0 ? vec3(0.7) : vec3(0.2, 0.13, 0.08);
		if (hit == far3.z) {                                 // on the back wall: a cupboard, a picture
			float s1 = step(abs(at.x - mix(-0.4, 1.6, r3)), 0.45) * step(at.y, 0.95);
			float s2 = step(abs(at.x - mix(1.5, 0.0, r3)), 0.3) * step(abs(at.y - 1.05), 0.24);
			room = mix(mix(room, vec3(0.12, 0.07, 0.04), s1), vec3(0.16, 0.2, 0.26), s2);
		}
		float near_ = length(at - vec3(0.65, 2.0, 1.6));
		vec3 light = lit ? mix(vec3(1.0, 0.72, 0.38), vec3(0.62, 0.85, 1.0), step(0.86, r2)) * mix(0.55, 1.25, r1) : vec3(0.010, 0.013, 0.02);
		room *= light * 2.4 / (1.0 + near_ * near_ * 0.55);
		float fold = 0.8 + 0.2 * sin(q.x * 70.0 + sin(q.y * 3.0));
		vec3 cloth = light * mix(vec3(0.75, 0.55, 0.36), vec3(0.55, 0.2, 0.13), step(0.5, r3)) * fold * 0.62;
		float hang = r2 < 0.55 ? max(step(q.x, 0.2 + 0.22 * r3), step(1.3 - 0.2 - 0.16 * r1, q.x)) : step(1.9 * mix(0.25, 0.85, r3), q.y) * step(r2, 0.85);
		room = mix(room, cloth, hang);
		float dirt = clamp(0.25 + 0.75 * smoothstep(0.3, 0.75, cloud(w.xy * 0.4 + w.zz * 0.37 + r1)) * 0.6 + 0.4 * (1.0 - smoothstep(0.0, 0.16, min(g.x, g.y))), 0.0, 1.0);
		float hole = step(0.93, hash(floor(q / cell) + id * 1.7)) * (lit ? 0.0 : 1.0);
		c = mix(vec3(0.03, 0.035, 0.04) + dirt * 0.03, paint_, bar);
		c = mix(c, vec3(0.004), hole * (1.0 - bar));
		glow = room * (1.0 - bar) * (1.0 - 0.45 * dirt) + (lit ? paint_ * light * 0.25 * bar : vec3(0.0));
		rough = mix(mix(0.07, 0.3, dirt), 0.75, max(bar, hole));
		spec = mix(0.7, 0.1, max(bar, hole));
		h = bar;
		deep = 0.02;
	} else if (kind < 0.07) {                              // a steel door of two wings with small panes
		vec2 q = on_it.rg * vec2(1.5, 2.3);
		float r1 = hash(vec2(floor(on_it.b * 255.0 + 0.5), 5.0));
		vec2 aa = max(fwidth(q), vec2(0.002));
		float x = abs(q.x - 0.75);
		vec4 b = texture(pb, p * 0.4);
		c = mix(mix(vec3(0.05, 0.13, 0.11), vec3(0.19, 0.045, 0.03), step(0.4, r1)), vec3(0.07, 0.1, 0.17), step(0.75, r1)) * (0.65 + 0.7 * b.r);
		float rust = smoothstep(0.55, 0.8, b.g * 0.5 + big * 0.5 + 0.25 * (1.0 - smoothstep(0.0, 0.5, q.y)));
		c = mix(c, vec3(0.16, 0.06, 0.025) * (0.4 + b.g), rust * 0.8);
		float edge = max(1.0 - smoothstep(0.012, 0.012 + aa.x, x), 1.0 - smoothstep(0.03, 0.03 + aa.y, min(q.y, 2.3 - q.y)));
		vec2 f = vec2(abs(x - 0.375), abs(q.y - 0.62));
		edge = max(edge, (1.0 - smoothstep(0.012, 0.012 + aa.x, abs(max(f.x - 0.24, f.y - 0.42)))) * 0.7);
		vec2 g = vec2(abs(x - 0.375), abs(q.y - 1.72));
		float hole = 1.0 - smoothstep(0.0, aa.x, max(g.x - 0.2, g.y - 0.26));
		float bars = max(1.0 - smoothstep(0.012, 0.012 + aa.x, g.x), 1.0 - smoothstep(0.012, 0.012 + aa.y, g.y));
		c *= 1.0 - 0.75 * edge;
		glow = vec3(1.0, 0.68, 0.32) * hole * (1.0 - bars) * (0.55 + 0.5 * a.r);
		float grip = step(abs(x - 0.1), 0.02) * step(abs(q.y - 1.08), 0.14);
		c = mix(mix(c, vec3(0.02), hole), vec3(0.4), grip);
		rough = mix(0.45, 0.85, rust);
		h = 0.5 - edge * 0.5 - hole * 0.4 + grip * 0.5;
		deep = 0.02;
	} else if (kind < 0.18) {
		glow = c * 2.2;
		if (!flat_) {                                       // panes: bars, some darker rooms, brighter below their lamp
			vec2 pane = vec2(u, w.y) / vec2(1.1, 0.75);
			float near_ = 1.0 - smoothstep(0.15, 0.6, max(fwidth(pane.x), fwidth(pane.y)));
			float bars = max(seams(vec2(u, w.y), vec2(1.1, 0.75), 0.03), 0.0);
			glow *= mix(0.85, (0.55 + 0.6 * hash(floor(vec2(u / 2.2, w.y / 3.0)))) * (0.75 + 0.5 * a.r) * (1.0 - 0.9 * bars), near_);
			rough = 0.25;
		}
	} else if (kind < 0.33 && flat_ && w.y < 0.06) {                 // the ground
		bool road = w.z > 118.0;
		vec4 b = texture(pb, p * 0.41);
		float wide_ = texture(pa, p * 0.13 + 0.4).b;
		float grain = road ? b.b : a.b;
		c *= 0.95 + (grain - 0.5) * 1.7 + (wide_ - 0.5) * 1.1 + (big - 0.5) * 0.7;
		float gap = 0.0;
		if (!road) {
			vec2 slab = floor(p / 5.0);
			c *= 0.82 + 0.36 * hash(slab);
			gap = seams(p, vec2(5.0), 0.022);
		}
		float oil = smoothstep(0.66, 0.8, cloud(p * 0.12 + 0.63) * 0.8 + wide_ * 0.25);
		c *= 1.0 - 0.6 * oil;
		// Worn paint: the lane between the houses, the edge of the quay, the middle of the street.
		float worn = smoothstep(0.34, 0.6, a.b * 0.6 + wide_ * 0.45);
		float yellow = 0.0;
		if (w.z < 58.0 && w.z > 10.0) yellow = line(abs(w.x) - 11.6, 0.07);
		if (w.z < quay + 2.6 && w.z > quay + 1.9) yellow = step(0.5, fract((w.x + w.z) * 0.8));
		float white = road ? line(w.z - 126.0, 0.08) * step(0.4, fract(w.x / 6.0)) : 0.0;
		c = mix(c, vec3(0.5, 0.33, 0.045), yellow * worn * 0.85);
		c = mix(c, vec3(0.45), white * worn * 0.85);
		c = mix(c, c * 0.22, gap);
		float level = noise(p * 0.17 + 3.7) * 0.6 + noise(p * 0.47) * 0.33 + noise(p * 1.9) * 0.05 + gap * 0.04;
		float wet = smoothstep(0.42, 0.58, level) * wetness;
		float pool = smoothstep(0.585, 0.625, level) * wetness;
		c *= mix(1.0, 0.55, wet);
		c = mix(c, c * 0.5, pool);
		rough = mix(mix(0.86, 0.42, max(wet, oil * 0.7)), 0.05, pool);
		spec = mix(0.3, 0.5, wet);
		h = grain - gap * 0.8;
		deep = 0.018 * (1.0 - pool);
		if (wet > 0.02) {
			vec3 to = normalize(w - CAMERA_POSITION_WORLD);
			vec2 wave = vec2(noise(p * 2.3 + TIME * 0.12) - 0.5, noise(p * 2.3 + 9.0 - TIME * 0.1) - 0.5) * 0.012 + (vec2(a.r, a.b) - 0.5) * 0.045 * (1.0 - pool);
			vec3 r = reflect(to, normalize(vec3(wave.x, 1.0, wave.y)));
			vec2 rh = normalize(r.xz);
			float tall = mix(0.13, 0.035, pool);
			float thin = mix(0.0045, 0.0012, pool);
			float power = mix(0.10, 0.9, pool) * wet * mirror * (0.25 + 0.75 * pow(1.0 - clamp(-to.y, 0.0, 1.0), 3.0));
			for (int i = 0; i < lamps; i++) {
				vec3 d = lamp[i].xyz - w;
				float far = length(d);
				vec3 l = d / far;
				float side = 2.0 * (1.0 - dot(normalize(l.xz), rh));
				float up = l.y - r.y;
				glow += lamp_color[i].rgb * lamp[i].w * power * 1.6 * exp(-side / (thin + 0.03 / (far * far)) - up * up / (tall * tall));
			}
			if (r.z < -0.05 && w.z < 20.0) {                                 // the decks of the ship
				r = reflect(to, normalize(vec3(wave.x * 0.3, 1.0, wave.y * 0.3)));   // (far away: hardly a ripple)
				float t = (quay - 7.8 - w.z) / r.z;
				vec3 q = w + r * t;
				float deck = q.y > 13.0 ? q.y - 14.4 : (q.y - 5.9) * 1.15;
				float soft = 0.15 + t * mix(0.03, 0.006, pool);
				float band = 1.0 - smoothstep(0.35, 0.4 + soft, abs(fract(deck / 3.0 + 0.5) - 0.5) * 3.0);
				band *= smoothstep(4.5, 5.6, q.y) * (1.0 - smoothstep(28.0, 31.0, q.y)) * (1.0 - smoothstep(88.0, 104.0, abs(q.x)));
				band *= 0.35 + 0.9 * noise(vec2(q.x * 0.45, floor(deck / 3.0 + 0.5) * 5.0));   // (rooms, darker ones between)
				glow += vec3(1.0, 0.72, 0.36) * band * power * 0.15 * (0.25 + 0.75 * pool) * (1.0 - smoothstep(0.0, 20.0, w.z));
			}
		}
	} else if (kind < 0.33) {                              // a flat roof
		float s_ = texture(pa, p * 0.19 + 0.4).b;
		c *= 0.9 + (a.b - 0.5) * 1.5 + (s_ - 0.5) * 1.0 + (big - 0.5) * 0.5;
		c *= 1.0 - 0.5 * seams(p, vec2(2.5), 0.015);
		float wet = smoothstep(0.56, 0.7, big);
		c *= 1.0 - 0.35 * wet;
		rough = mix(0.95, 0.4, wet);
		h = a.b;
		deep = 0.02;
	} else if (kind < 0.48) {                              // bricks
		c *= 0.92 + (a.g - 0.5) * 1.9;
		c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.05, 1.0, 0.9), smoothstep(0.36, 0.24, a.g) * 0.7);
		c *= 0.7 + 0.6 * big;
		float salt = smoothstep(0.6, 0.85, cloud(vec2(p.x * 0.23, p.y * 0.06 + 0.7)));
		c = mix(c, vec3(0.24, 0.23, 0.21) * (0.6 + 0.8 * a.g), salt * 0.28);
		c *= mix(0.45, 1.0, smoothstep(0.0, 1.3, w.y + 0.6 * big));
		h = a.g;
		deep = 0.034;
	} else if (kind < 0.63) {                              // planks
		c *= 0.92 + (a.a - 0.5) * 1.9 + (big - 0.5) * 0.4;
		h = a.a;
		deep = 0.02;
	} else if (kind < 0.78) {                              // corrugated steel: rust runs down from the edges and the bolts
		float x = (flat_ ? w.x + w.z * 0.02 : u) * 24.0;
		float far = clamp(1.0 - fwidth(x) * 0.5, 0.0, 1.0);
		float wave = clamp(sin(x) * 1.7, -1.0, 1.0) * far;             // (flat on top, as containers are)
		vec4 b = texture(pb, p * 0.36);
		c *= 0.9 + 0.2 * wave + (b.r - 0.5) * 0.8 + (big - 0.5) * 0.4;
		float run = cloud(vec2(p.x * 0.42, p.y * 0.035 + 0.2));
		float rust = smoothstep(0.62, 0.8, run * 0.6 + b.g * 0.3 + (b.r - 0.5) * 0.3 + (big - 0.5) * 0.45);
		c = mix(c, vec3(0.16, 0.058, 0.022) * (0.4 + 1.3 * b.g), rust * 0.85);
		c *= mix(0.5, 1.0, smoothstep(0.0, 0.6, fract(w.y / 2.5) * 2.5 + big * 0.3));
		rough = mix(0.36, 0.92, rust);
		metal = 0.4 * (1.0 - rust);
		spec = 0.45;
		h = wave * 0.5;
		deep = 0.03 * (flat_ ? 0.6 : 1.0);
	} else if (kind < 0.93) {                              // painted plaster, stained, bricks where it has fallen off
		float s_ = texture(pa, p * 0.23 + 0.17).r;
		c *= 0.9 + (a.r - 0.5) * 1.5 + (s_ - 0.5) * 1.4;
		float run = cloud(vec2(p.x * 0.31, p.y * 0.03 + 0.4));
		c *= 1.0 - 0.32 * smoothstep(0.45, 0.95, run);
		float edge = big * 0.75 + s_ * 0.35 + (a.r - 0.5) * 0.25;
		float gone = smoothstep(0.74, 0.755, edge);
		vec3 brick = vec3(0.19, 0.065, 0.038) * (0.92 + (a.g - 0.5) * 1.9);
		c = mix(c * (1.0 - 0.35 * smoothstep(0.70, 0.74, edge) * (1.0 - gone)), brick, gone);
		c *= mix(0.45, 1.0, smoothstep(0.0, 1.1, w.y + 0.45 * s_));
		h = mix(a.r + 0.35, a.g * 0.8, gone);
		deep = 0.024;
	} else if (kind < 0.98) {                              // poured concrete: the boards of its forms, holes, water that ran down
		vec2 size = vec2(2.4, 1.2);
		vec2 cell = floor(p / size);
		float s_ = texture(pa, p * 0.21 + 0.6).b;
		c *= (0.86 + 0.24 * hash(cell)) * (0.95 + (a.b - 0.5) * 1.5 + (s_ - 0.5) * 1.1);
		float gap = seams(p, size, 0.012);
		vec2 q = (fract(p / size) - 0.5) * size;
		vec2 hole = vec2(abs(abs(q.x) - 0.75), abs(q.y));
		float dot_ = (1.0 - smoothstep(0.022, 0.034, length(hole))) * step(length(fwidth(p)), 0.03);
		float run = cloud(vec2(p.x * 0.37, p.y * 0.028 + 0.1));
		c *= 1.0 - 0.38 * smoothstep(0.45, 0.95, run) * (flat_ ? 0.3 : 1.0);
		c *= 1.0 - 0.5 * gap - 0.6 * dot_;
		c = mix(c, vec3(0.13, 0.065, 0.03), 0.4 * smoothstep(0.72, 0.9, run * 0.7 + big * 0.35));
		c *= flat_ ? 1.0 : mix(0.42, 1.0, smoothstep(0.0, 1.2, w.y + 0.5 * s_));
		rough = 0.9 - 0.25 * smoothstep(0.55, 0.8, run);
		h = a.b - gap * 0.7 - dot_;
		deep = 0.02;
	} else {                                               // painted steel: plates, rust under the seams
		vec2 size = vec2(6.0, 2.4);
		float gap = seams(p + vec2(floor(p.y / size.y) * 2.3, 0.0), size, 0.014);
		vec4 b = texture(pb, p * 0.3);
		c *= 0.94 + (big - 0.5) * 0.35 + (b.r - 0.5) * 0.45;
		float run = cloud(vec2(p.x * 0.55, p.y * 0.03 + 0.6));
		float rust = smoothstep(0.66, 0.86, run * 0.75 + b.g * 0.25) * smoothstep(0.0, 1.0, fract(p.y / size.y));
		c = mix(c, vec3(0.17, 0.068, 0.028), rust * 0.55);
		c *= 1.0 - 0.45 * gap;
		rough = mix(0.34, 0.8, rust);
		spec = 0.5;
		h = 0.5 - gap;
		deep = 0.012;
	}
	if (bumps > 0.5) {        // (not only where deep > 0: at such an edge the slopes would be wrong)
		NORMAL = relief(VERTEX, NORMAL, h, deep);
	}
	ALBEDO = c;
	EMISSION = glow;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
}
