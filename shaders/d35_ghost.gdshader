shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix, fog_disabled;
// Draft 35 (d35_flash.gd): a blue afterimage of him, brighter at its rim, gone after a moment.
uniform float power = 1.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.6);
	ALBEDO = mix(vec3(0.02, 0.14, 0.75), vec3(0.35, 0.7, 1.0), rim);
	ALPHA = clamp(power * (0.12 + 0.75 * rim), 0.0, 1.0) * smoothstep(2.0, 4.0, -VERTEX.z);      // (none before the eye)
}
