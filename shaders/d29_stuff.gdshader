shader_type spatial;
render_mode cull_back;
// Draft 29.6: everything built in Gauhati, from photos (scripts/draft29/d29_look.gd town()). COLOR.rgb = its paint, COLOR.a = what it is
// made of: D24Boxes (1 painted, .85 old plaster, .7 tin, .55 wood, .4 brick, .25 concrete, .1 it glows) and D29Look (.98 glass,
// .96 leaves, .22 tar, .28 granite, .31 marble, .19 paving), which the older d27_town takes for painted or concrete.
// One look at `photo` and one at `bend` for each point, whatever it is made of.
uniform sampler2DArray photo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray bend : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 mean[10];         // the middle colour of each photo
uniform float fine = 1.0;      // 0 on LOW: no relief
uniform float local = 0.0;
varying vec3 w;
varying vec3 wn;
varying flat vec3 fn;
varying flat vec4 col;

void vertex() {
	w = mix((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, VERTEX, local);
	wn = normalize(mix(mat3(MODEL_MATRIX) * NORMAL, NORMAL, local));
	fn = wn;
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	c = mix(vec3(dot(c, vec3(0.3, 0.5, 0.2))), c, COLOR.a < 0.145 ? 1.0 : 0.72);      // (the film tone makes paint louder than it is)
	col = vec4(c, COLOR.a);
}

void fragment() {
	vec3 c = col.rgb;
	float kind = col.a;
	bool lies = abs(fn.y) > 0.6;
	vec2 side = lies ? vec2(1.0, 0.0) : normalize(vec2(-fn.z, fn.x) + vec2(1e-5));
	if (!lies && side.x + side.y < 0.0) { side = -side; }
	vec2 p = lies ? w.xz : vec2(dot(w.xz, side), -w.y);
	vec2 dx = dFdx(p), dy = dFdy(p);
	vec4 big = texture(noise, p / 23.0 + 0.31);
	float rough = 0.85, metal = 0.0, shine = 0.35, deep = 0.7;
	vec3 glow = vec3(0.0);
	float layer = 0.0;
	float size = 2.0;
	float keep = 1.0;            // how much of the photo is seen (the rest is plain paint)
	float wave = 0.0;
	bool glass = false;
	if (kind < 0.145) {
		glow = c * 2.2; keep = 0.0; deep = 0.0;
	} else if (kind < 0.205) {
		layer = 8.0; size = 2.4; rough = 0.9;
	} else if (kind < 0.235) {
		layer = 4.0; size = 1.9; rough = 0.9;
	} else if (kind < 0.265) {
		layer = 0.0; size = 3.1; rough = 0.93; deep = 0.5; keep = 0.55;
	} else if (kind < 0.295) {
		layer = 5.0; size = 2.4; rough = 0.55; deep = 0.5;
	} else if (kind < 0.33) {
		layer = 7.0; size = 2.4; rough = 0.22; deep = 0.25; shine = 0.5;
	} else if (kind < 0.48) {
		layer = 1.0; size = 2.0; rough = 0.94; deep = 1.0;
	} else if (kind < 0.63) {
		layer = 3.0; size = 1.3; rough = 0.72; deep = 0.8;
	} else if (kind < 0.78) {
		layer = 2.0; size = 2.6; rough = 0.45;
	} else if (kind < 0.93) {
		layer = 0.0; size = 2.3; rough = 0.95; deep = 0.7; keep = 0.75;
	} else if (kind < 0.97) {
		layer = 6.0; size = 1.1; rough = 0.8; shine = 0.2; deep = 1.0;
	} else if (kind < 0.99) {
		glass = true; keep = 0.0; deep = 0.0;
	} else {
		layer = 0.0; size = 1.7; keep = 0.32; rough = 0.62; deep = 0.25;      // painted: a skin over the wall or the iron
	}
	vec2 uv = p / size;
	if (layer == 3.0 && !lies) { uv = uv.yx; }                                 // (planks lie along the wall)
	vec3 t = vec3(1.0);
	if (keep > 0.0) {
		vec4 q = textureGrad(photo, vec3(uv, layer), (layer == 3.0 && !lies ? dx.yx : dx) / size, (layer == 3.0 && !lies ? dy.yx : dy) / size);
		t = q.rgb / mean[int(layer)];
		t = mix(vec3(dot(t, vec3(0.333))), t, layer == 6.0 || layer == 8.0 || layer == 5.0 ? 0.8 : 0.35);
		c *= mix(vec3(1.0), t, keep);
	}
	float foot = w.y + 0.6 * big.b;
	if (glass) {
		vec2 pane = floor(p / vec2(1.45, 1.6));
		float h = fract(sin(dot(pane, vec2(12.9898, 78.233))) * 43758.5453);
		vec2 f = fract(p / vec2(1.45, 1.6));
		c *= 0.55 + 0.9 * h;
		c = mix(c, vec3(0.32, 0.29, 0.24) * (0.8 + 0.2 * sin(p.x * 60.0) * step(fwidth(p.x), 0.03)), step(0.72, h) * step(f.y, 0.35 + 0.5 * h) * 0.55);      // a curtain
		c *= 0.8 + 0.4 * big.r;
		rough = 0.09 + 0.1 * big.g;
		shine = 0.75;
		metal = 0.25;
	} else if (layer == 2.0) {                                                  // corrugated tin, rust from the seams
		float x = (lies ? dot(w.xz, normalize(vec2(-fn.z, fn.x) + vec2(1e-4, 0.0))) : p.x) * 42.0;
		float far = clamp(1.0 - fwidth(x) * 0.5, 0.0, 1.0);
		wave = cos(x) * far;
		c *= 0.9 + 0.12 * sin(x) * far;
		float rust = smoothstep(0.55, 0.72, big.r * 0.6 + big.a * 0.3 + (1.0 - t.r) * 0.6 + 0.08);
		c = mix(c, vec3(0.16, 0.062, 0.026) * (0.5 + 0.9 * big.g), rust * 0.85);
		rough = mix(0.42, 0.93, rust);
		metal = 0.4 * (1.0 - rust);
	} else if (kind > 0.235 && kind < 0.265 || kind > 0.78 && kind < 0.93) {      // concrete and old plaster: rain runs down, black mould from the top edges
		if (lies) {
			c *= 0.72 + 0.5 * big.g;
			vec2 s = abs(fract(p / 3.0) - 0.5);
			c *= 1.0 - 0.3 * smoothstep(0.492, 0.496, max(s.x, s.y)) * (1.0 - smoothstep(0.02, 0.1, fwidth(p.x)));
		} else {
			vec4 run = texture(noise, vec2(p.x / 2.6, p.y / 31.0));
			c *= 1.0 - 0.3 * smoothstep(0.5, 0.9, run.r * 0.7 + big.a * 0.35);
			c *= 0.84 + 0.3 * big.g;
			c = mix(c, c * vec3(0.62, 0.6, 0.5), smoothstep(1.1, 0.0, foot) * 0.75);
		}
	} else if (layer == 1.0) {
		float mortar = smoothstep(0.75, 0.35, t.r);
		c = mix(c, vec3(dot(c, vec3(0.4))) * vec3(1.1, 1.0, 0.88), mortar * 0.7) * (0.78 + 0.42 * big.g);
		c *= mix(0.62, 1.0, smoothstep(0.0, 1.0, foot));
	} else if (layer == 4.0) {
		c *= 0.82 + 0.4 * big.b;
		vec4 mid = texture(noise, p / 6.1);
		float dust = smoothstep(0.52, 0.8, mid.a * 0.6 + big.g * 0.4);
		c = mix(c, vec3(0.2, 0.15, 0.1), dust * 0.35);
		c *= 1.0 - 0.3 * smoothstep(0.62, 0.66, big.r);
	} else if (layer == 6.0) {
		c *= 0.65 + 0.7 * big.g;
	} else if (glow == vec3(0.0)) {
		c *= 0.86 + 0.26 * big.g;
		if (!lies && kind > 0.99) { c *= mix(1.0, mix(0.68, 1.0, smoothstep(0.0, 0.9, foot)), 1.0 - local); }
		rough = mix(rough, 0.9, smoothstep(0.4, 0.8, big.r) * 0.5);
	}
	if (fine > 0.5 && (deep > 0.0 && keep > 0.0 || wave != 0.0)) {
		vec2 b = vec2(0.0);
		if (keep > 0.0) {
			b = (textureGrad(bend, vec3(uv, layer), (layer == 3.0 && !lies ? dx.yx : dx) / size, (layer == 3.0 && !lies ? dy.yx : dy) / size).rg * 2.0 - 1.0) * deep;
			if (layer == 3.0 && !lies) { b = -b.yx; }
		}
		if (layer == 2.0) { b = b * 0.5 + vec2(wave * 0.45, 0.0); }
		vec3 u = lies ? vec3(1.0, 0.0, 0.0) : vec3(side.x, 0.0, side.y);
		vec3 v = lies ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
		vec3 n = u * b.x + v * b.y;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(mix(n, mat3(MODEL_MATRIX) * n, local), 0.0)).xyz);
	}
	ALBEDO = min(c, vec3(0.92));
	EMISSION = glow;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = shine;
}
