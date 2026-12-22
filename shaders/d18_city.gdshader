shader_type spatial;
// Draft 18 M8: the buildings along the driving map: rows of windows worked
// out from the box itself, so 100 buildings are one mesh and no texture.
// Draft 19 M7 (look = 1, D19Look.city): plaster with bumps and rain stains,
// window frames, sills and curtains, ledges, and shops at street level. An
// instance colour with alpha 0 has no shops (its box starts higher up).
uniform float floor_h = 3.2;
uniform float window_w = 2.6;
uniform float look = 0.0;
uniform float bumps = 0.0;
uniform float styles = 0.0; // 1: some houses have ribbon windows, some wide ones (D19Shops)
uniform sampler2D plaster_a : repeat_enable, filter_linear_mipmap;
uniform sampler2D plaster_n : repeat_enable, filter_linear_mipmap;
varying vec3 at;
varying vec3 nrm;
varying flat vec4 tint;
varying vec3 along_v;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	at = (VERTEX + 0.5) * size;
	nrm = NORMAL;
	tint = COLOR;
	along_v = normalize((MODELVIEW_MATRIX * vec4(abs(NORMAL.x) > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0), 0.0)).xyz);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9, 78.2)) + tint.r * 91.0) * 4375.5);
}

void fragment() {
	float along = abs(nrm.x) > 0.5 ? at.z : at.x;
	float own = styles > 0.5 ? fract(tint.r * 37.0 + tint.g * 91.0) : 0.0;
	float wide = own > 0.72 ? 1.3 : (own > 0.45 ? 4.4 : window_w);
	vec2 cell = vec2(along / wide, at.y / floor_h);
	vec2 f = fract(cell);
	float side = step(abs(nrm.y), 0.5);
	float inside = step(own > 0.72 ? 0.05 : 0.22, f.x) * step(f.x, own > 0.72 ? 0.95 : 0.78) * step(0.3, f.y) * step(f.y, 0.78) * side;
	float lit = step(0.72, hash(floor(cell))) * inside;
	vec3 wall = tint.rgb * (0.86 + 0.14 * step(0.06, f.y));
	vec3 glass = vec3(0.09, 0.11, 0.14);
	vec3 shine = vec3(1.0, 0.75, 0.4) * 0.55;
	float rough = 0.9;
	if (look > 0.5) {
		float near = 1.0 - smoothstep(45.0, 110.0, -VERTEX.z);
		float id = hash(floor(cell) + 5.0);
		vec2 uv = vec2(along, at.y) / 4.0;
		if (bumps > 0.5) {
			wall *= mix(1.0, texture(plaster_a, uv).r * 1.06, 1.0);
			if (near > 0.0 && side > 0.5) {
				vec2 b = (texture(plaster_n, uv).rg * 2.0 - 1.0) * (1.0 - inside) * near;
				vec3 up_v = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
				NORMAL = normalize(NORMAL + along_v * b.x * 0.7 + up_v * b.y * 0.7);
			}
		}
		// Darker towards the street, and stains running down from the sills.
		wall *= mix(0.78, 1.0, smoothstep(0.0, 9.0, at.y));
		float drip = step(own, 0.72) * smoothstep(0.3, 0.0, f.y) * step(0.24, f.x) * step(f.x, 0.76) * step(0.55, id);
		wall *= 1.0 - 0.16 * drip * near;
		// A pale frame, a sill under it with its shadow, a dark reveal on top.
		vec2 o = abs(f - vec2(0.5, 0.54)) - vec2(0.28, 0.24);
		float frame = step(own, 0.72) * step(max(o.x, o.y), 0.022) * (1.0 - inside) * side;
		wall = mix(wall, min(tint.rgb * 1.35 + 0.05, vec3(0.9)), frame * near);
		float sill = step(0.255, f.y) * step(f.y, 0.285) * step(0.17, f.x) * step(f.x, 0.83) * side;
		wall = mix(wall, vec3(0.62, 0.6, 0.56), sill * near);
		wall *= 1.0 - 0.4 * step(0.225, f.y) * step(f.y, 0.255) * step(0.17, f.x) * step(f.x, 0.83) * near;
		float bar = step(abs(f.x - 0.5), 0.012) + step(abs(f.y - 0.62), 0.012);
		float reveal = smoothstep(0.78, 0.7, f.y);
		glass = mix(glass, glass * 0.45, 1.0 - reveal);
		glass = mix(glass, vec3(0.3, 0.29, 0.27), clamp(bar, 0.0, 1.0) * near);
		// Curtains at both sides, warm or cool lamps, a brighter top.
		float curtain = smoothstep(0.1, 0.16, abs(f.x - 0.5) * (0.55 + 0.5 * hash(floor(cell) + 9.0)));
		shine = mix(vec3(1.0, 0.72, 0.36), vec3(0.75, 0.88, 1.0), step(0.8, id)) * (0.36 + 0.34 * f.y);
		shine *= mix(1.0, 0.55, curtain) * mix(1.0, 0.25, clamp(bar, 0.0, 1.0) * near) * (0.6 + 0.6 * id);
		// Street level: shutters and small lit shops under their signs.
		if (at.y < floor_h && tint.a > 0.5 && side > 0.5) {
			float s = along / 4.6;
			float n = hash(vec2(floor(s), 77.0));
			vec2 q = vec2(fract(s), at.y / floor_h);
			float open = step(0.07, q.x) * step(q.x, 0.93) * step(0.04, q.y) * step(q.y, 0.7);
			float sign_ = step(0.04, q.x) * step(q.x, 0.96) * step(0.74, q.y) * step(q.y, 0.95);
			vec3 hue = 0.5 + 0.45 * cos(6.283 * (hash(vec2(floor(s), 31.0)) + vec3(0.0, 0.33, 0.67)));
			float slat = 0.75 + 0.25 * step(0.3, fract(at.y * 9.0));
			vec3 shut = mix(vec3(0.3, 0.32, 0.34), hue * 0.4, 0.45) * slat;
			float trade = step(0.68, n);
			vec2 item = floor(vec2(q.x * 16.0, q.y * 9.0));
			float shelf2 = step(0.2, fract(q.y * 9.0)) * step(0.16, fract(q.x * 16.0)) * step(0.22, hash(item + n));
			vec3 goods = mix(vec3(0.2, 0.13, 0.07), vec3(0.34, 0.25, 0.17) + 0.1 * cos(6.283 * (hash(item + n * 3.0) + vec3(0.0, 0.33, 0.67))), shelf2);
			wall = mix(wall, mix(shut, goods * 0.5, trade), open);
			wall = mix(wall, hue * 0.4, sign_);
			float letters = step(0.42, hash(floor(vec2(along * 5.0, 3.0)))) * step(0.79, q.y) * step(q.y, 0.9) * step(0.14, q.x) * step(q.x, 0.86);
			wall = mix(wall, vec3(0.9, 0.88, 0.8), letters * sign_ * near);
			inside = 0.0;
			lit = 0.0;
			EMISSION = goods * vec3(1.0, 0.8, 0.5) * open * trade * (0.14 + 0.42 * q.y * q.y) + (hue * 0.16 + letters * 0.35) * sign_ * step(0.45, n);
		}
		rough = 0.88;
	}
	ALBEDO = mix(wall, glass, inside);
	EMISSION += shine * lit;
	ROUGHNESS = mix(rough, 0.2, inside);
}
