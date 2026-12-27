shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Draft 28: scraps of paper that the wind rolls round in small circles, in gusts. All of it happens here; the CPU does nothing.
uniform float wide = 0.9;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float ph = fract(sin(o.x * 12.9 + o.z * 78.2) * 437.5) * 6.28;
	float t = TIME * 0.35 + ph + 1.1 * sin(TIME * 0.23 + ph);
	float gust = smoothstep(0.1, 0.9, sin(TIME * 0.31 + ph * 0.5) * 0.5 + 0.5);
	float roll = t * 4.0;
	float up = gust * (0.12 + 0.14 * abs(sin(t * 3.0)));
	vec3 p = VERTEX;
	p.y += 0.02 * sin(p.x * 25.0);
	float a = roll * step(0.02, gust);
	float lift = smoothstep(0.0, 0.3, gust);
	p = mix(p, vec3(p.x, p.y * cos(a) - p.z * sin(a), p.y * sin(a) + p.z * cos(a)), lift);
	p = vec3(p.x * cos(t) + p.z * sin(t), p.y, -p.x * sin(t) + p.z * cos(t));
	VERTEX = p + vec3(cos(t) * wide, 0.03 + up, sin(t * 1.3) * wide * 0.7);
	NORMAL = normalize(vec3(sin(a) * lift * 0.6, 1.0, 0.0));
}
void fragment() {
	ALBEDO = COLOR.rgb * (0.75 + 0.25 * step(0.35, fract(UV.y * 7.0)) );
	ROUGHNESS = 0.95;
}
