shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Draft 36: a standing sheet of mist over the quay (D36Look): thick at the ground, drifting, gone near the camera and at its ends.
uniform sampler2D pb : filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.5, 0.6, 0.85);
uniform float strength = 0.1;
varying vec3 at;
varying float near_;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	near_ = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	float a = texture(pb, vec2(at.x * 0.013 + at.z * 0.1 + TIME * 0.005, at.y * 0.045)).a;
	float b = texture(pb, vec2(at.x * 0.034 - TIME * 0.008, at.y * 0.09 + 0.3)).a;
	float thick = smoothstep(0.36, 0.75, a * 0.65 + b * 0.35 + 0.16 * (1.0 - UV.y * 2.0) * -1.0);
	float up = smoothstep(0.0, 0.75, UV.y) * (1.0 - smoothstep(0.93, 1.0, UV.y));
	float ends = smoothstep(0.0, 0.1, UV.x) * smoothstep(1.0, 0.9, UV.x);
	ALBEDO = color * strength * thick * up * ends * smoothstep(6.0, 22.0, near_);
}
