shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
// Draft 19: a falling drop of water (D19Wet). It has no colour of its own: it bends the
// picture behind it like a small lens, in the shape of a drop. [d19_wet] drop_warp.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float warp = 0.05;

void vertex() {
	// It turns to the camera but stays upright; the size of the particle is kept.
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 side = normalize(cross(up, INV_VIEW_MATRIX[2].xyz));
	mat4 m = mat4(vec4(side * size, 0.0), vec4(up * size, 0.0), vec4(cross(side, up) * size, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}

void fragment() {
	// Round below, a thin point above.
	float y = UV.y;
	float wide = y > 0.68 ? sqrt(max(1.0 - pow((y - 0.68) / 0.3, 2.0), 0.0)) : pow(clamp((y - 0.04) / 0.64, 0.0, 1.0), 1.5);
	float x = (UV.x - 0.5) * 2.0 / max(wide * 0.9, 0.001);
	float inside = smoothstep(1.0, 0.8, abs(x)) * step(0.05, y) * step(y, 0.98);
	vec2 lens = vec2(x, (y - 0.62) * 2.2);
	vec2 bend = lens * (0.35 + 0.65 * dot(lens, lens));
	vec3 behind = textureLod(screen, clamp(SCREEN_UV - bend * warp * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0), 0.001, 0.999), 0.0).rgb;
	float glint = smoothstep(0.2, 0.0, length(vec2((UV.x - 0.42) * 2.2, (y - 0.6) * 1.6)));
	ALBEDO = behind * 1.05 + vec3(0.8, 0.95, 1.0) * glint * 0.1;
	ALPHA = inside;
}
