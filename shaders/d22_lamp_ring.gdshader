shader_type spatial;
// Draft 22: the very faint red ring round a lamp that can be shot out (D22Lights._make_rings).
// Always turned to the camera; from far away it does not get smaller than a few pixels.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float strength = 0.3;
uniform float far = 38.0;
varying float fade;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	float d = distance(at, CAMERA_POSITION_WORLD);
	size = size < 0.001 ? 0.0 : max(size, d * 0.022);
	fade = 1.0 - smoothstep(far * 0.7, far, d);
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX.xy * size, 0.15, 0.0)).xyz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at + p, 1.0);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float ring = smoothstep(0.78, 0.9, r) * (1.0 - smoothstep(0.91, 1.0, r));
	ALBEDO = vec3(1.0, 0.12, 0.08);
	ALPHA = ring * strength * fade;
}
