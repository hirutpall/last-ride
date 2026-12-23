shader_type canvas_item;
// Draft 22: he is hit: red from the rim of the picture inwards.
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	COLOR = vec4(0.55, 0.0, 0.0, smoothstep(0.55, 1.35, length(p)) * 0.85 * COLOR.a);
}
