shader_type spatial;
render_mode cull_disabled;
// Draft 28: leaves of potted plants and palms: they never stand quite still.
uniform vec3 paint : source_color = vec3(0.05, 0.13, 0.05);
uniform float sway = 0.035;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = clamp((VERTEX.y - 0.9) * 2.0, 0.0, 1.0) * (1.0 + clamp(VERTEX.y * 0.12, 0.0, 1.0));
	VERTEX += vec3(sin(TIME * 1.1 + w.x * 0.8 + w.z), 0.5 * sin(TIME * 1.7 + w.x * 1.9), cos(TIME * 0.9 + w.z * 0.8)) * sway * k;
}
void fragment() { ALBEDO = paint; ROUGHNESS = 0.9; }
