shader_type spatial;
render_mode cull_disabled;
// Draft 19: the rail beside the driving road (D18Drive.rail). It is open where
// `gap` is (world x, z, radius): before the high-rise's door (D19Highrise.place).
uniform vec4 color : source_color = vec4(0.55, 0.57, 0.6, 1.0);
uniform vec3 gap = vec3(0.0, 0.0, 0.0);
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	if (distance(at, gap.xy) < gap.z) {
		discard;
	}
	ALBEDO = color.rgb;
	ROUGHNESS = 0.8;
}
