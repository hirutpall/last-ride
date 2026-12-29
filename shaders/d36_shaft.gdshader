shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Draft 36: the haze in a beam of light: as d22_shaft.gdshader, but mist drifts through it (D36Look). The colour comes with every beam.
uniform sampler2D pb : filter_linear_mipmap;
uniform float strength = 0.1;
uniform float soft = 1.6;
uniform float thin = 0.0;     // 1 = gone before it comes to the ground
uniform float mist = 0.8;
varying float near_;
varying vec3 at;
void vertex() {
	near_ = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), soft);
	float a = texture(pb, vec2(at.x + at.z * 0.6, at.y) * 0.055 + vec2(TIME * 0.011, TIME * 0.004)).a;
	float b = texture(pb, vec2(at.z - at.x * 0.5, at.y * 1.3) * 0.13 - vec2(TIME * 0.016, 0.0)).a;
	float drift = max(1.0 + mist * ((a - 0.5) * 3.2 + (b - 0.5) * 1.8), 0.1);
	ALBEDO = COLOR.rgb * strength * edge * mix(COLOR.a, COLOR.a * smoothstep(0.1, 0.75, COLOR.a), thin) * drift * smoothstep(2.0, 10.0, near_);
}
