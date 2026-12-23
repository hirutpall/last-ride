shader_type canvas_item;
// Draft 22, Survival Instinct: a cold blue tone, darker at the rim, and the wave when it goes on.
uniform float k = 0.0;
uniform float wave = 9.0;   // 0 .. 1 while it runs out
void fragment() {
	vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float r = length(p);
	float a = k * (0.16 + 0.42 * smoothstep(0.35, 1.05, r));
	vec3 c = vec3(0.03, 0.12, 0.3);
	float ring = exp(-pow((r - wave * 1.15) / 0.05, 2.0)) * (1.0 - clamp(wave, 0.0, 1.0));
	COLOR = vec4(mix(c, vec3(0.55, 0.8, 1.0), ring), clamp(a + ring * 0.55, 0.0, 1.0));
}
