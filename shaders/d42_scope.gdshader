shader_type canvas_item;
// Draft 42: a scope (kind 0) or binoculars (kind 1) before the picture (D42Scope): inside the glass the zoomed picture `lens`, round it the
// normal picture, blurred. Lengths are shares of the height of the screen.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D lens : repeat_disable, filter_linear;
uniform float kind = 0.0;
uniform float wide = 1.0;      // width of `lens` / its height
uniform float open = 1.0;
uniform float hot = 0.0;
uniform float blur = 0.012;
uniform float dim = 0.72;
uniform float taps = 10.0;
uniform float big = 0.6;       // radius of the glass
uniform float apart = 0.33;    // binoculars: each glass so far from the middle

float bar(float v, float w) { return 1.0 - smoothstep(w, w + 0.0011, abs(v)); }

// How far outside the glass (minus: inside).
float glass(vec2 q) {
	return kind < 0.5 ? length(q) - big : min(length(q - vec2(apart, 0.0)), length(q + vec2(apart, 0.0))) - big;
}

float box(vec2 q, vec2 at, vec2 half_) {
	vec2 d = abs(q - at) - half_;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 q = p / mix(0.7, 1.0, open);
	float d = glass(q);
	// Round it: the normal picture, soft.
	vec3 c = vec3(0.0);
	for (float i = 0.0; i < taps; i += 1.0) {
		float a = i * 2.39996;
		vec2 o = vec2(cos(a), sin(a)) * sqrt((i + 0.5) / taps) * blur * open;
		c += textureLod(screen, SCREEN_UV + o * vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0), 2.2 * open).rgb;
	}
	c *= mix(1.0, dim, open) / taps;
	c *= 1.0 - 0.55 * exp(-max(d - 0.035, 0.0) * 22.0) * open;      // (the shadow of the tube)
	// The knobs of the sight, then the tube.
	float tube = kind < 0.5 ? 0.034 : 0.03;
	float knob = kind < 0.5 ? min(box(q, vec2(0.0, -big - 0.06), vec2(0.06, 0.035)), box(q, vec2(big + 0.07, 0.0), vec2(0.035, 0.06))) : box(q, vec2(0.0, -sqrt(max(big * big - apart * apart, 0.0)) - 0.03), vec2(0.05, 0.05));
	vec2 along = kind < 0.5 ? q / max(length(q), 0.001) : normalize(q - vec2(sign(q.x) * apart, 0.0));
	float light = 0.5 + 0.5 * dot(along, normalize(vec2(-0.5, -0.85)));
	float edge = fwidth(d) + 0.0006;
	vec3 metal = vec3(0.05, 0.053, 0.06) + 0.05 * light;
	vec2 rib = abs(q.x) > 0.4 ? q.yy : q.xx;
	c = mix(c, metal * (0.75 + 0.35 * step(0.5, fract(rib.x * 90.0))), (1.0 - smoothstep(0.0, edge, knob)) * step(0.0, d));
	float round_ = clamp(d / tube, 0.0, 1.0);
	vec3 ring = metal * (0.55 + 1.3 * pow(sin(round_ * 3.14159), 2.0)) + vec3(0.30, 0.32, 0.36) * pow(light, 5.0) * (1.0 - smoothstep(0.0, 0.16, abs(round_ - 0.55)));
	ring += vec3(0.16, 0.17, 0.2) * (1.0 - smoothstep(0.0, 0.05, abs(round_ - 0.06))) * (0.3 + light);
	c = mix(c, ring, 1.0 - smoothstep(tube - edge, tube, d));
	// In the glass: the zoomed picture, a bit bent and with a coloured seam at its rim.
	if (d < 0.004) {
		float rim = smoothstep(-0.09, 0.0, d);
		vec2 bend = p * (1.0 + 0.03 * rim * rim);
		vec2 uv = vec2(bend.x / wide, bend.y) + 0.5;
		vec2 seam = along * 0.0022 * rim / vec2(wide, 1.0);
		vec3 l = vec3(texture(lens, uv + seam).r, texture(lens, uv).g, texture(lens, uv - seam).b);
		l *= vec3(0.98, 1.0, 1.01) * (1.0 - 0.88 * pow(smoothstep(-0.1, 0.004, d), 1.6));
		l += vec3(0.25, 0.33, 0.5) * 0.10 * pow(light, 6.0) * smoothstep(-0.12, -0.03, d) * (1.0 - smoothstep(-0.03, -0.01, d));      // a gleam on it
		vec3 ink = mix(vec3(0.015), vec3(1.0, 0.1, 0.05), hot);
		vec3 glow = mix(vec3(1.0, 0.22, 0.1), vec3(1.0, 0.08, 0.04), hot);
		float r = length(p);
		if (kind < 0.5) {
			float fine = max(bar(p.x, 0.0005) * step(0.014, abs(p.y)), bar(p.y, 0.0005) * step(0.014, abs(p.x)));
			float thick = max(bar(p.y, 0.0036) * step(0.19, abs(p.x)), bar(p.x, 0.0036) * step(0.19, p.y));
			for (float i = 1.0; i < 5.0; i += 1.0) {
				float k = i * 0.035;
				float w = mod(i, 2.0) < 0.5 ? 0.011 : 0.006;
				fine = max(fine, bar(abs(p.y) - k, 0.0005) * step(abs(p.x), w));
				fine = max(fine, bar(abs(p.x) - k, 0.0005) * step(abs(p.y), w));
				// Below the middle a tree of dots, for far shots.
				vec2 t = vec2(abs(p.x), p.y - k);
				for (float j = 1.0; j <= i; j += 1.0) {
					fine = max(fine, 1.0 - smoothstep(0.0011, 0.0022, length(t - vec2(j * 0.0175, 0.0))));
				}
			}
			l = mix(l, ink, max(fine * 0.9, thick));
			float lit = max(1.0 - smoothstep(0.0022, 0.0036, r), max(bar(p.x, 0.0007) * step(abs(p.y), 0.012), bar(p.y, 0.0007) * step(abs(p.x), 0.012)) * step(0.006, r));
			l = mix(l, glow, lit);
		} else {
			float m = 0.0;
			vec2 s = abs(p) - vec2(0.1, 0.075);      // four corners round the middle, a scale below
			m = max(bar(s.x, 0.0008) * step(-0.025, s.y) * step(s.y, 0.0), bar(s.y, 0.0008) * step(-0.025, s.x) * step(s.x, 0.0));
			m = max(m, max(bar(p.x, 0.0006) * step(abs(p.y), 0.012), bar(p.y, 0.0006) * step(abs(p.x), 0.012)) * step(0.004, r));
			float n = p.x / 0.02;
			m = max(m, step(abs(p.x), 0.161) * bar((fract(n + 0.5) - 0.5) * 0.02, 0.0004) * step(0.2, p.y) * step(p.y, mod(floor(n + 0.5), 4.0) < 0.5 ? 0.216 : 0.208));
			l = mix(l, vec3(0.75, 1.0, 0.8), m * 0.7);
		}
		c = mix(c, l, 1.0 - smoothstep(-edge, 0.0, d));
	}
	COLOR = vec4(c, 1.0);
}
