shader_type canvas_item;
// Draft 28: a faint edge round the picture (scripts/draft28/d28_senses.gd). The colours split a little: red outside to the left,
// blue to the right. It does not read the screen, so it costs a phone next to nothing.
uniform vec4 tint : source_color = vec4(0.6, 0.02, 0.02, 1.0);
uniform float power = 0.0;
uniform float split = 0.0;

float edge(vec2 p) {
	p *= vec2(0.94, 1.0);
	return smoothstep(0.62, 1.32, length(p));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = edge(p - vec2(split, 0.0));
	float g = edge(p);
	float b = edge(p + vec2(split, 0.0));
	float most = max(r, max(g, b));
	vec3 fringe = vec3(r, g, b) / max(most, 0.001);
	COLOR = vec4(tint.rgb * fringe + (fringe - vec3(g / max(most, 0.001))) * 0.5, most * power * tint.a);
}
