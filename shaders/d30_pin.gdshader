shader_type spatial;
// Draft 30: the mark of the map in the world (scripts/draft29/d29_pin.gd). solid 0: the pillar of light, fading upwards; 1: ring, diamond.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
uniform vec4 color : source_color = vec4(1.0, 0.8, 0.25, 1.0);
uniform float alpha = 0.5;
uniform float solid = 0.0;
varying float up;
void vertex() { up = VERTEX.y + 0.5; }
void fragment() {
	float side = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = mix(color.rgb, color.rgb * (0.7 + 0.5 * side), solid);
	ALPHA = mix(alpha * pow(1.0 - clamp(up, 0.0, 1.0), 0.7) * (0.35 + 0.65 * side), alpha, solid);
}
