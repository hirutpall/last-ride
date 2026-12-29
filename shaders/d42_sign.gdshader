shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// Draft 42: the hollow counter signs (d42_sign.gd). COLOR.r: 1 = the coloured edge, 0 = the dark line under it; UV.x: 1 = the ring, 0 = the sign.
uniform vec3 edge : source_color = vec3(1.0, 0.85, 0.15);
uniform float ring = 1.0;     // size of the ring
uniform float show = 1.0;
uniform float hot = 0.0;      // 1 as it appears or turns green

void vertex() {
	VERTEX.xy *= mix(1.0, ring, UV.x);
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	ALBEDO = mix(vec3(0.02), edge * (1.0 + 0.7 * hot), COLOR.r);
	ALPHA = COLOR.a * show;
}
