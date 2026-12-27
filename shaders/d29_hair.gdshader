shader_type spatial;
render_mode cull_disabled;
// Draft 29.6: Player 1's hair with finer strands (assets/textures/real/hero_strands). Moves as shaders/d28_hair.gdshader; new is the
// light: hair shines in bands across the strands, one pale and one in its own colour, broken up from strand to strand.
// [d27_real] hero_strands = false: the old picture and the old shader.
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float hole = 0.43;
uniform float rough = 0.6;
uniform float shine = 0.3;
uniform float rim = 0.2;
uniform float skull = 0.095;
uniform float loose = 0.07;
uniform vec3 middle = vec3(0.0, 1.65, 0.0);
uniform vec3 behind = vec3(0.0);
uniform float fast = 0.0;
uniform float band = 0.22;       // how strong the bands are
varying float inside;            // 0 at the skull .. 1 outside: hair lies in its own shade

void vertex() {
	vec3 from = VERTEX - middle;
	float far = length(from);
	float w = smoothstep(skull, skull + loose, far);
	float a = sin(TIME * 7.3 + VERTEX.x * 60.0 + VERTEX.y * 38.0) + 0.5 * sin(TIME * 13.1 + VERTEX.z * 71.0);
	vec3 to = from + (behind + from / max(far, 0.001) * a * (0.0006 + 0.0035 * fast)) * w;
	VERTEX = middle + to * max(1.0, mix(far, far * 0.97, w) / max(length(to), 0.001));
	inside = smoothstep(skull - 0.012, skull + 0.02, far);
	COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
}

void fragment() {
	vec4 c = texture(picture, UV);
	float light = clamp(dot(c.rgb, vec3(0.333)) * 72.0, 0.0, 1.6);      // how light this strand is among the others
	ALBEDO = c.rgb * COLOR.rgb * tint * mix(0.6, 0.9, inside);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = hole;
	NORMAL = normalize(NORMAL + TANGENT * (light - 0.75) * 0.35);
	ROUGHNESS = rough;
	SPECULAR = shine;
	RIM = rim;
	RIM_TINT = 1.0;
	// The bands, from above and a little from the front as the sky and the sun give them (no light() needed: cheap on a phone).
	vec3 along = normalize(BINORMAL + NORMAL * (light - 0.75) * 0.22);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.15, 1.0, 0.1, 0.0)).xyz + VIEW * 0.35);
	vec3 half_ = normalize(up + VIEW);
	float s = sqrt(max(0.0, 1.0 - pow(dot(along, half_), 2.0)));
	float face = clamp(dot(NORMAL, up) * 0.6 + 0.4, 0.0, 1.0);
	ALBEDO += (vec3(0.030) * pow(s, 90.0) + c.rgb * 2.2 * pow(s, 18.0)) * band * light * face * inside;
}
