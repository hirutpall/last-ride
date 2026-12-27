shader_type spatial;
// Draft 28: Player 1's skin (scripts/draft28/d28_joints.gd). Pores over the baked relief, two kinds of shine (a dry one everywhere,
// an oily one on forehead, nose and chin) and the tendons of the neck, which come out when he fights, holds somebody or sprints.
// CUSTOM0.xyz: where this place is on the resting figure (metres).
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D pores : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform vec3 through = vec3(0.0);
uniform float relief_deep = 0.7;
uniform float pore_deep = 0.35;
uniform float pore_tiles = 8.0;
uniform float dry = 0.95;       // times the roughness picture: cheeks about 0.55
uniform float oily = 0.38;
uniform float oil = 0.45;
uniform float shine = 0.42;
uniform float rim = 0.2;
uniform float wet = 0.0;
instance uniform float strain = 0.0;
varying vec3 rest;
void vertex() {
	rest = CUSTOM0.xyz;
	COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
}
float ridge(vec3 p, vec3 a, vec3 b, float wide) {
	vec3 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	float d = length(p - a - ab * t) / wide;
	return exp(-d * d) * smoothstep(0.0, 0.18, t) * smoothstep(1.0, 0.8, t);
}
void fragment() {
	vec3 c = texture(picture, UV).rgb * COLOR.rgb * tint;
	vec2 n = (texture(relief, UV).xy * 2.0 - 1.0) * relief_deep;
	n += (texture(pores, UV * pore_tiles).xy * 2.0 - 1.0) * pore_deep;
	NORMAL_MAP = vec3(clamp(n * 0.5 + 0.5, 0.0, 1.0), 1.0);
	float x = abs(rest.x);
	float front = smoothstep(0.045, 0.075, rest.z);
	float zone = smoothstep(1.652, 1.672, rest.y) * smoothstep(0.052, 0.028, x);
	zone = max(zone, smoothstep(0.017, 0.008, x) * smoothstep(1.578, 1.59, rest.y));
	zone = max(zone, 0.5 * smoothstep(0.02, 0.008, x) * smoothstep(1.555, 1.545, rest.y) * smoothstep(1.52, 1.53, rest.y));
	zone *= front;
	if (strain > 0.02 && rest.y > 1.44 && rest.y < 1.625 && x < 0.085) {
		vec3 p = vec3(x, rest.y, rest.z);
		float h = ridge(p, vec3(0.056, 1.585, -0.012), vec3(0.014, 1.478, 0.045), 0.0075) * 0.0034;
		h += ridge(p, vec3(0.012, 1.535, 0.05), vec3(0.018, 1.485, 0.05), 0.0045) * 0.0018;
		float wave = 0.0035 * sin(rest.y * 95.0);
		h += ridge(p + vec3(wave, 0.0, 0.0), vec3(0.047, 1.55, 0.018), vec3(0.04, 1.49, 0.03), 0.0026) * 0.0013;
		h *= strain;
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL);
		vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
		NORMAL = normalize(abs(det) * NORMAL - g);
		c = mix(c, c * vec3(1.0, 0.86, 0.84), clamp(h * 160.0, 0.0, 0.5));
	}
	ALBEDO = c * mix(1.0, 0.92, wet);
	ROUGHNESS = mix(mix(texture(rough_map, UV).g * dry, oily, zone * oil), 0.3, wet);
	SPECULAR = shine;
	CLEARCOAT = mix(0.2 * oil * zone, 0.8, wet);
	CLEARCOAT_ROUGHNESS = mix(0.6, 0.12, wet);
	RIM = rim * (1.0 - wet);
	RIM_TINT = 0.6;
	BACKLIGHT = through;
}
