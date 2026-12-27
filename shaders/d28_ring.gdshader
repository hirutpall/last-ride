shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, blend_mix;
// Draft 28: the thin ring in the world on what he can use now (scripts/draft28/d28_ring.gd).
uniform vec4 tint : source_color = vec4(1.0);
uniform float shown = 0.0;
uniform float flat_on = 0.0;     // 1 = lies on the ground, 0 = faces the camera

void vertex() {
	if (flat_on < 0.5) {
		float s = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	}
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float line = smoothstep(0.80, 0.84, d) * (1.0 - smoothstep(0.90, 0.94, d));
	float glow = smoothstep(0.55, 0.85, d) * (1.0 - smoothstep(0.86, 1.0, d)) * 0.35;
	float dot_ = 1.0 - smoothstep(0.10, 0.14, d);
	ALBEDO = tint.rgb;
	ALPHA = (line + glow + dot_ * 0.8) * shown * tint.a;
}
