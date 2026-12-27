shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Draft 28: lights of aircraft and drones far up in the sky. COLOR.r where on the circle it is, .g how high, .b how fast.
uniform float far = 240.0;
varying float ph;
varying float kind;
void vertex() {
	float a = COLOR.r * 6.283 + TIME * mix(0.006, 0.03, COLOR.b) * (COLOR.g > 0.5 ? 1.0 : -1.0);
	vec3 p = vec3(cos(a), 0.0, sin(a)) * far + vec3(0.0, mix(35.0, 130.0, COLOR.g), 0.0);
	ph = COLOR.r * 7.0;
	kind = COLOR.b;
	vec4 v = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + p, 1.0);
	v.xy += VERTEX.xy * far * 0.012;
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	vec2 p = UV - 0.5;
	float t = fract(TIME * 0.8 + ph);
	float a = smoothstep(0.1, 0.0, length(p - vec2(0.18, 0.0)));
	float b = smoothstep(0.1, 0.0, length(p + vec2(0.18, 0.0)));
	float w = smoothstep(0.2, 0.0, length(p)) * (step(t, 0.07) + step(abs(t - 0.2), 0.035));
	ALBEDO = vec3(1.0, 0.1, 0.06) * a * 0.8 + vec3(0.1, 0.9, 0.3) * b * 0.6 + vec3(1.0) * w;
}
