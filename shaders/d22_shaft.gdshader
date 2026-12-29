shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Draft 22: the haze in a beam of light. UV2.y: 0 at the lamp, 1 at the end. Fades near the camera.
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.5);
uniform float strength = 0.1;
uniform float soft = 1.6;
uniform float thin = 0.0;     // 1 = gone before it comes to the ground
uniform float tinted = 0.0;   // 1 = the colour comes with every beam (many lamps)
varying float near_;
void vertex() { near_ = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; }
void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), soft);
	ALBEDO = mix(color, COLOR.rgb, tinted) * strength * edge * mix(COLOR.a, COLOR.a * smoothstep(0.1, 0.75, COLOR.a), thin) * smoothstep(0.4, 3.0, near_);
}
