shader_type spatial;
// Draft 28: Player 1's eyes, teeth and small metal in one go (scripts/draft28/d28_joints.gd). CUSTOM0: x (outwards), y from the middle
// of the eye in metres, z: what it is (0 eye, 1 painted, 2 metal). The iris lies behind a clear cornea (it shifts when one looks from
// the side), the lamp's reflection stays where the light is and does not turn with the eye, and a film of tears stands on the lower lid.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 look = vec2(0.0);           // D28Gaze
uniform vec3 lid = vec3(-0.0065, 0.0, 0.0);      // height of the lower lid on the eye: a + b x + c x x
uniform float deep = 0.05;
uniform float spark = 0.5;
uniform float tears = 0.0014;            // metres
varying vec3 at;
void vertex() {
	at = CUSTOM0.xyz;
	COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
}
void fragment() {
	if (at.z > 0.5) {
		ALBEDO = COLOR.rgb;
		METALLIC = at.z > 1.5 ? 0.85 : 0.0;
		ROUGHNESS = at.z > 1.5 ? 0.35 : 0.5;
	} else {
		vec2 u = UV + look;
		vec2 p = u - 0.5;
		float r = length(p) / 0.235;
		float inside = clamp(1.0 - r * r, 0.0, 1.0);
		vec3 v = vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), dot(VIEW, NORMAL));
		p -= vec2(v.x, -v.y) / max(v.z, 0.35) * deep * inside;      // behind the cornea
		vec3 c = texture(picture, p + 0.5).rgb;
		vec3 other = texture(picture, vec2(-p.x, p.y) + 0.5).rgb;    // (the light painted into the picture is left out)
		c = r < 1.0 ? min(c, other) : c;
		c *= mix(1.0, 0.72, smoothstep(-0.0035, 0.002, at.y));          // shadow of the upper lid
		c = mix(c, c * vec3(1.0, 0.8, 0.77), smoothstep(0.006, 0.0125, abs(at.x)) * 0.7);
		float up = at.y - (lid.x + lid.y * at.x + lid.z * at.x * at.x);
		float film = smoothstep(tears, tears * 0.35, up);
		c = mix(c, c * 0.72 + vec3(0.13, 0.05, 0.045), film * 0.55);
		ALBEDO = c;
		vec3 n = NORMAL;
		n = normalize(n + (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz * film * 0.9);
		NORMAL = n;
		ROUGHNESS = 0.22;
		SPECULAR = 0.5;
		CLEARCOAT = 1.0;
		CLEARCOAT_ROUGHNESS = 0.02;
		// Always a small light somewhere: above and beside whoever looks.
		vec3 h = normalize(VIEW + normalize(vec3(-0.4, 0.22, 0.88)));
		float a = smoothstep(0.99, 0.997, dot(n, h));
		vec3 h2 = normalize(VIEW + normalize(vec3(0.55, -0.1, 0.8)));
		float b = smoothstep(0.985, 1.0, dot(n, h2)) * 0.02;
		float line = film * smoothstep(0.55, 0.95, dot(n, h)) * 0.25;
		EMISSION = vec3(0.9, 0.95, 1.0) * (a + b + line) * spark;
	}
}
