shader_type spatial;
// Draft 26: the Blender shops of the first map. The lamp light (inside) or the soft
// shade in the corners (outside) is baked into light_map; colours are in the points.
render_mode cull_disabled;

uniform sampler2D light_map : source_color, hint_default_white, filter_linear_mipmap;
uniform float baked = 0.0;    // how strong the baked lamp light is (0 = outside)
uniform float shade = 0.0;    // how dark the corners get outside (0..1)
uniform float own = 1.0;      // how much of the game's own light it takes
uniform float rough = 0.75;
uniform float metal = 0.0;
uniform float glow = 0.0;     // > 0: a lamp; the point's alpha says how bright

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	vec3 l = texture(light_map, UV).rgb;
	ALBEDO = c * own * mix(1.0, l.r, shade);
	EMISSION = c * (l * baked + glow * COLOR.a);
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.4;
}
