shader_type canvas_item;
// Draft 36: looking through binoculars: black round two glasses, a thin circle in the middle.
void fragment() {
	vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float d = min(length(p - vec2(0.33, 0.0)), length(p + vec2(0.33, 0.0)));
	float dark = smoothstep(0.462, 0.475, d);
	float shade = smoothstep(0.32, 0.47, d) * 0.5;
	float r = length(p);
	float ring = (1.0 - smoothstep(0.0, 0.0015, abs(r - 0.09))) * 0.35;
	COLOR = vec4(vec3(ring * (1.0 - dark)), max(max(dark, shade), ring));
}
