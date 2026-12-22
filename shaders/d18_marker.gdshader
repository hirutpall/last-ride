shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;
// Draft 18: the circle over a driver's head (DriverMarkers, [d18_marker]):
// soft edges and a glow round it, always facing the camera. One flat square.
uniform vec4 color : source_color = vec4(1.0);
uniform float size = 3.4;   // the square, in circle sizes
uniform float blur = 0.35;
uniform float glow = 0.55;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float c = 1.0 / size;
	float dot_ = 1.0 - smoothstep(c * (1.0 - blur), c * (1.0 + blur), r);
	float halo = pow(max(1.0 - r, 0.0), 2.0) * glow;
	ALBEDO = mix(color.rgb, vec3(1.0), 0.45 * (1.0 - smoothstep(0.0, c * 0.8, r)));
	ALPHA = clamp(dot_ + halo * (1.0 - dot_), 0.0, 1.0);
}
