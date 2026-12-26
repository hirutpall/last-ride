shader_type spatial;
// Draft 28: the detection meter over a guard's head (scripts/draft28/d28_meter.gd): a dark disc with a ring that fills up.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, blend_mix;

uniform float fill = 0.0;
uniform float shown = 1.0;
uniform float pulse = 0.0;
uniform vec4 low : source_color = vec4(1.0, 0.88, 0.35, 1.0);
uniform vec4 high : source_color = vec4(1.0, 0.1, 0.05, 1.0);

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p);
	float soft = fwidth(r) * 1.2;
	float disc = 1.0 - smoothstep(0.96 - soft, 0.96, r);
	float ring = smoothstep(0.7 - soft, 0.7, r) * (1.0 - smoothstep(0.92 - soft, 0.92, r));
	float a = atan(-p.x, -p.y) / 6.2831853 + 0.5;    // from the top round to the right
	float on = 1.0 - smoothstep(fill - 0.004, fill + 0.004, a);
	vec3 hot = mix(low.rgb, high.rgb, smoothstep(0.25, 0.95, fill)) * (1.0 + pulse * 0.6);
	ALBEDO = mix(vec3(0.02), mix(vec3(0.24), hot, on), ring);
	ALPHA = max(disc * 0.5, ring * mix(0.5, 1.0, on)) * shown;
}
