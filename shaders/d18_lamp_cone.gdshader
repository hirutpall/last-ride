shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Draft 18: the beam under a street light: strongest at the lamp, soft edges.
uniform vec4 color : source_color = vec4(1.0, 0.8, 0.5, 1.0);
uniform float strength = 0.1;
varying float up;

void vertex() {
	up = VERTEX.y + 0.5;
}

void fragment() {
	float edge = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = color.rgb;
	ALPHA = strength * up * up * edge * edge * smoothstep(9.0, 24.0, -VERTEX.z);  // (gone close by)
}
