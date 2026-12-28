shader_type spatial;
// Draft 29.6: the ground of Gauhati from photos, as the street of Bengaluru (d27_road): asphalt with cracks, mended places and worn
// lines, broken edge with silt, pavers, red earth, lawn. `plan` as in d29_ground. Pictures: scripts/draft29/d29_look.gd ground().
uniform sampler2D plan : filter_linear, repeat_disable;
uniform vec4 area;
uniform sampler2DArray tops : source_color, repeat_enable, filter_linear_mipmap_anisotropic;   // asphalt, pavers, earth (a = height)
uniform sampler2DArray bends : repeat_enable, filter_linear_mipmap_anisotropic;                // their relief
uniform sampler2D lawn : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D lawn_n : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D damage : repeat_enable, filter_linear_mipmap;
uniform vec3 tar_tint = vec3(0.8);
uniform vec3 paver_tint = vec3(0.9);
uniform vec3 earth_tint = vec3(0.8);
uniform vec3 lawn_tint = vec3(1.0);
uniform vec3 paint = vec3(0.6);
uniform float dust = 0.0;      // Draft 30: the pale tan dust of the roads there
uniform float rain_wet = 0.0;      // Draft 33 (D33Rain): 0 dry .. 1 after a while of rain
uniform float fine = 1.0;      // 0 on LOW: no relief
varying vec3 w;
varying vec3 up;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = mat3(MODEL_MATRIX) * NORMAL;
}

vec2 slope(vec4 t) { vec2 n = t.rg * 2.0 - 1.0; return vec2(n.x, -n.y); }

void fragment() {
	vec2 p = w.xz + vec2(0.35, 0.8) * w.y;      // (so that nothing is drawn long on a slope)
	vec2 dx = dFdx(p), dy = dFdy(p);
	vec4 m = texture(plan, (w.xz - area.xy) / area.zw);
	vec4 big = texture(noise, p / 43.0);
	vec4 mid = texture(noise, p / 6.1);
	float far = length(dx) + length(dy);
	float soft = clamp(far, 0.015, 0.6);
	float in_ = (m.r - 0.5) * 12.0;                                        // metres inside the road
	float pave = (m.g - 0.5) * 12.0;                                       // ... inside road and footpath
	float reach = in_ + ((mid.r - 0.5) * 0.35 + (big.g - 0.5) * 0.3) * step(pave - in_, 1.0);      // a ragged rim where there is no kerb
	float on = smoothstep(-soft, soft, reach);
	float walk = smoothstep(-soft, soft, pave);
	float near_ = 1.0 - smoothstep(0.03, 0.22, far);

	// earth, everywhere below
	vec4 e = textureGrad(tops, vec3(p / 2.3, 2.0), dx / 2.3, dy / 2.3);
	vec3 earth = e.rgb * earth_tint * (0.66 + 0.6 * big.r) * mix(1.0, 0.68, smoothstep(0.5, 0.75, big.a));
	earth = mix(vec3(dot(earth, vec3(0.33))) * vec3(1.06, 1.0, 0.92), earth, 0.4 + 0.5 * big.b);
	vec3 c = earth;
	float rough = 0.97;
	vec2 n = vec2(0.0);
	bool fine_ = fine > 0.5 && near_ > 0.0;
	if (fine_) { n = slope(textureGrad(bends, vec3(p / 2.3, 2.0), dx / 2.3, dy / 2.3)) * 0.9; }

	float covered = max(on, walk);
	if (covered < 0.99) {                                                  // grass that leaves bare places
		vec4 g = textureGrad(lawn, p / 2.2, dx / 2.2, dy / 2.2);
		vec3 g2 = textureGrad(lawn, p.yx / 7.7 + 0.3, dx.yx / 7.7, dy.yx / 7.7).rgb;
		vec3 grass = mix(g.rgb, g2, 0.35) * lawn_tint * (0.62 + 0.75 * big.b) * (0.8 + 0.4 * mid.g);
		grass = mix(grass, vec3(dot(grass, vec3(0.4))) * vec3(1.15, 1.02, 0.55), smoothstep(0.5, 0.8, big.g) * 0.55);      // dry here and there
		float k = smoothstep(0.42, 0.56, big.g * 0.55 + mid.a * 0.45 + m.b * 0.55 + (g.g - 0.12) * 0.9 - (e.a - 0.5) * 0.25 + 0.04);
		c = mix(c, grass, k);
		if (fine_) { n = mix(n, slope(textureGrad(lawn_n, p / 2.2, dx / 2.2, dy / 2.2)) * 0.8, k); }
	}
	if (walk > 0.0 && on < 1.0) {                                          // footpath
		vec4 s = textureGrad(tops, vec3(p / 2.4, 1.0), dx / 2.4, dy / 2.4);
		vec3 slab = s.rgb * paver_tint * (0.75 + 0.3 * big.b + 0.2 * mid.r);
		float dirt = smoothstep(0.0, 0.3, mid.a * 0.45 + big.g * 0.55 - 0.54 - (s.a - 0.5) * 0.6);
		dirt = max(dirt, smoothstep(0.7, 0.0, pave) * 0.7);
		slab = mix(slab, earth, dirt * 0.8);
		c = mix(c, slab, walk);
		rough = mix(rough, 0.9, walk);
		if (fine_) { n = mix(n, slope(textureGrad(bends, vec3(p / 2.4, 1.0), dx / 2.4, dy / 2.4)) * (1.0 - 0.6 * dirt), walk); }
	}
	if (on > 0.0) {
		vec4 t = textureGrad(tops, vec3(p / 1.9, 0.0), dx / 1.9, dy / 1.9);
		vec4 hurt = textureGrad(damage, p / vec2(11.0, 40.0) + 0.1, dx / vec2(11.0, 40.0), dy / vec2(11.0, 40.0));
		vec3 road = t.rgb * tar_tint * (0.92 + 0.42 * (big.b - 0.5) + 0.22 * (mid.r - 0.5));
		road *= 1.0 - 0.18 * smoothstep(0.45, 0.8, big.a);                  // oil and wear
		float fresh = max(smoothstep(0.66, 0.69, big.r), hurt.g * 0.6);
		road = mix(road, t.rgb * tar_tint * 0.62 * (0.9 + 0.2 * mid.r), fresh * 0.8);
		road *= 1.0 - 0.55 * max(hurt.r * (0.4 + big.b), hurt.b * 0.6);
		// the line at the rim: gone where stones stand out and wheels cross
		float line = smoothstep(0.30 - soft, 0.32, in_) * (1.0 - smoothstep(0.42, 0.44 + soft, in_)) * step(0.0, pave - in_ - 1.8);
		float left_ = smoothstep(0.42, 0.72, mid.b * 0.62 + (1.0 - t.a) * 0.18 + big.g * 0.3 + 0.06);
		road = mix(road, paint * (0.72 + 0.45 * t.g), line * mix(0.12, 0.92, left_));
		float silt = smoothstep(1.1, 0.0, in_) * (0.25 + 0.95 * mid.a) + 0.08 * big.r;
		silt = clamp(silt * 0.8 - t.a * 0.18, 0.0, 0.8);
		road = mix(road, earth * 0.95, silt);
		float dusty = dust * clamp(0.22 + 0.55 * big.g * mid.r + 0.9 * smoothstep(3.2, 0.3, in_) * (0.35 + 0.65 * mid.a) - 0.12 * t.a, 0.0, 0.85);
		road = mix(road, vec3(0.262, 0.226, 0.178) * (0.8 + 0.4 * t.g), dusty);
		c = mix(c, road, on);
		rough = mix(rough, 0.88 + 0.08 * silt - 0.12 * fresh, on);
		if (fine_) { n = mix(n, slope(textureGrad(bends, vec3(p / 1.9, 0.0), dx / 1.9, dy / 1.9)) * 0.75, on); }
	}
	float pool = rain_wet * covered * smoothstep(0.45, 0.72, big.g * 0.6 + mid.b * 0.4);      // water in the hollows
	c *= 1.0 - rain_wet * mix(0.22, 0.4, covered) - 0.12 * pool;
	rough = mix(rough, mix(0.75, 0.42, covered), rain_wet);
	rough = mix(rough, 0.09, pool);
	n *= 1.0 - 0.85 * pool;
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.35 + 0.25 * rain_wet;
	if (fine_) {
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(n.x, 0.0, n.y, 0.0)).xyz * near_);
	}
}
