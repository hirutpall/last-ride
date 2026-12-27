shader_type spatial;
render_mode cull_disabled;
// Draft 28: Player 1's hair (scripts/draft28/d28_flow.gd). The strands move here, in the vertex shader: the further a strand
// is from the skull, the more it is behind his head; it never goes into the skull.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float relief_deep = 0.0;
uniform vec3 tint = vec3(1.0);
uniform float hole = 0.43;
uniform float rough = 0.6;
uniform float shine = 0.3;
uniform float rim = 0.2;
uniform float rim_tint = 1.0;
uniform float skull = 0.095;     // metres: here the hair is fast
uniform float loose = 0.07;      // metres further out: quite loose
uniform vec3 middle = vec3(0.0, 1.65, 0.0);
uniform vec3 behind = vec3(0.0);
uniform float fast = 0.0;

void vertex() {
	vec3 from = VERTEX - middle;
	float far = length(from);
	float w = smoothstep(skull, skull + loose, far);
	float a = sin(TIME * 7.3 + VERTEX.x * 60.0 + VERTEX.y * 38.0) + 0.5 * sin(TIME * 13.1 + VERTEX.z * 71.0);
	vec3 to = from + (behind + from / max(far, 0.001) * a * (0.0006 + 0.0035 * fast)) * w;
	VERTEX = middle + to * max(1.0, mix(far, far * 0.97, w) / max(length(to), 0.001));
	COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
}

void fragment() {
	vec4 c = texture(picture, UV) * vec4(COLOR.rgb, 1.0);
	ALBEDO = c.rgb * tint;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = hole;
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = relief_deep;
	ROUGHNESS = rough;
	SPECULAR = shine;
	RIM = rim;
	RIM_TINT = rim_tint;
}
