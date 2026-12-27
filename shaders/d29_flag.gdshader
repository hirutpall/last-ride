shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Draft 29.4: the great flag on Sarania Hill (scripts/draft29/d29_views.gd): 3 : 2, three equal bands, saffron above, the navy wheel of 24 spokes
// in the middle of the white one (three quarters of its height). UV.x 0 at the mast, UV.y 0 above. It moves slowly: 36 m of cloth.
uniform vec2 size = vec2(36.6, 24.4);
varying float fold;

float wave(vec2 u, float t) {
	return (sin(u.x * 9.0 - t * 1.7 + u.y * 1.6) * 0.62 + sin(u.x * 17.0 - t * 2.6 - u.y * 3.1) * 0.24) * smoothstep(0.0, 0.35, u.x);
}

void vertex() {
	float a = wave(UV, TIME);
	float b = wave(UV + vec2(0.01, 0.0), TIME);
	VERTEX.z += a * size.y * 0.085;
	VERTEX.y -= UV.x * UV.x * size.y * 0.07;
	fold = (b - a) * 100.0 * 0.0052;
	NORMAL = normalize(vec3(-fold * 6.0, 0.0, 1.0));
}

void fragment() {
	vec3 c = UV.y < 1.0 / 3.0 ? vec3(1.0, 0.31, 0.035) : UV.y < 2.0 / 3.0 ? vec3(0.9, 0.9, 0.88) : vec3(0.012, 0.24, 0.035);
	vec2 p = (UV - 0.5) * size / (size.y / 3.0 * 0.375);      // 1 = the rim of the wheel
	float r = length(p);
	if (r < 1.02) {
		float s = fwidth(r) + 0.01;
		float on = smoothstep(0.88 - s, 0.88, r) * (1.0 - smoothstep(1.0 - s, 1.0, r));
		on = max(on, 1.0 - smoothstep(0.17, 0.17 + s, r));
		float a = atan(p.y, p.x) * 24.0 / 6.2831853;
		float off = abs(fract(a + 0.5) - 0.5) * 6.2831853 / 24.0 * r;
		on = max(on, (1.0 - smoothstep(0.022, 0.022 + s, off)) * step(r, 0.9));
		c = mix(c, vec3(0.0, 0.0, 0.22), on);
	}
	ALBEDO = c * (0.86 + 0.5 * clamp(fold, -0.5, 0.5));
	ROUGHNESS = 0.85;
	BACKLIGHT = c * 0.35;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
