shader_type spatial;
render_mode cull_disabled;
// Draft 27, step 6: loose hair, brows and moustaches of the people of the street: only the holes
// come from Player 1's strand picture, the colour is their own (black, brown or grey).
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform vec3 hair : source_color = vec3(0.03);
uniform float light = 1.0;

void fragment() {
	vec4 c = texture(picture, UV);
	ALBEDO = hair * light * (0.6 + 1.2 * sqrt(clamp(dot(c.rgb, vec3(0.333)) * 4.0, 0.0, 1.0)));
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.65;
	SPECULAR = 0.2;
}
