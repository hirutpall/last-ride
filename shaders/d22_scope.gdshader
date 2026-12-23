shader_type canvas_item;
// Draft 22: looking through the sniper's rifle: black round a glass, a fine cross with marks; red on a guard.
uniform float hot = 0.0;
float bar(float v, float w) { return 1.0 - smoothstep(w, w + 0.0012, abs(v)); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float r = length(p);
	float out_ = smoothstep(0.455, 0.462, r);
	float shade = smoothstep(0.30, 0.46, r) * 0.65;
	float cross = max(bar(p.x, 0.0006) * step(0.012, abs(p.y)), bar(p.y, 0.0006) * step(0.012, abs(p.x)));
	cross = max(cross, max(bar(p.x, 0.003) * step(0.2, abs(p.y)), bar(p.y, 0.003) * step(0.2, abs(p.x))));
	for (int i = 1; i < 5; i++) {
		float k = float(i) * 0.04;
		cross = max(cross, bar(abs(p.y) - k, 0.0005) * step(abs(p.x), 0.008));
		cross = max(cross, bar(abs(p.x) - k, 0.0005) * step(abs(p.y), 0.008));
	}
	float dot_ = 1.0 - smoothstep(0.0028, 0.004, r);
	vec3 ink = mix(vec3(0.0), vec3(1.0, 0.12, 0.06), hot);
	vec4 c = vec4(vec3(0.0), shade);
	c = mix(c, vec4(ink, 0.95), cross * (1.0 - out_));
	c = mix(c, vec4(1.0, 0.15, 0.08, 1.0), dot_);
	COLOR = mix(c, vec4(0.0, 0.0, 0.0, 1.0), out_);
}
