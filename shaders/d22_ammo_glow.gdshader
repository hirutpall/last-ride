shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Draft 22: the light over ammunition a guard has dropped: a soft pool and a low column, breathing.
uniform vec4 colour : source_color = vec4(1.0, 0.72, 0.2, 1.0);
uniform float strength = 0.8;
void vertex() {  // turned to the eye, upright
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 to = CAMERA_POSITION_WORLD - at;
	vec3 side = normalize(vec3(to.z, 0.0, -to.x) + vec3(0.0001, 0.0, 0.0));
	vec3 p = at + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float y = 1.0 - UV.y;
	float breath = 0.78 + 0.22 * sin(TIME * 4.0);
	float beam = exp(-x * x * 26.0) * pow(1.0 - y, 1.6);
	float pool = exp(-(x * x * 5.0 + (y - 0.1) * (y - 0.1) * 26.0));
	ALBEDO = colour.rgb * (beam * 0.75 + pool) * strength * breath * smoothstep(1.0, 0.8, abs(x)) * smoothstep(0.0, 0.03, y);
}
