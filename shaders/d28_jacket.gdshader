shader_type spatial;
render_mode cull_disabled;
// Draft 28: the wool and the satin of the suits (scripts/draft28/d28_jacket.gd sew). Folds and threads together, ripples on
// the open front and in the tails, wrinkles that come where the jacket pulls tight, a lining inside.
// COLOR (blender_real/outfit_make.py): red = the open front (lapels, buttons, lower chest), green = the tails,
// blue = where it pulls tight (chest, armpits, shoulder blades), alpha = 1 on his left side, 0 on his right.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D folds_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D tight_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform vec3 lining : source_color = vec3(0.2, 0.02, 0.04);
uniform float lined = 1.0;       // 0: the inside is the same cloth (collar and lapels)
uniform float folds = 1.0;
uniform float threads = 0.5;
uniform float tight = 1.0;       // how deep the wrinkles get
uniform float tiles = 40.0;
uniform float rough = 1.0;
uniform float shine = 0.25;
uniform float rim = 0.2;
uniform float grow = 0.0;
uniform float ripple = 0.003;    // metres
uniform float tail_ripple = 0.012;
uniform float wet = 0.0;
instance uniform vec4 flex = vec4(0.0);  // x, y: how tight on his right / left side, z: unrest of the front, w: wind in the tails
instance uniform float brace_intensity = 0.0;  // both hands on a wall: the chest is pushed together

varying vec3 mask;

void vertex() {
	mask = vec3(COLOR.r, COLOR.g, COLOR.b * (mix(flex.x, flex.y, COLOR.a) + 0.6 * brace_intensity));
	float a = sin(TIME * 9.0 + VERTEX.y * 34.0 + VERTEX.x * 21.0) + 0.5 * sin(TIME * 15.7 - VERTEX.y * 52.0 + VERTEX.x * 13.0);
	float b = sin(TIME * 11.0 + VERTEX.y * 17.0 + VERTEX.x * 14.0) + 0.4 * sin(TIME * 19.0 + VERTEX.x * 31.0);
	VERTEX += NORMAL * (grow + 0.003 * brace_intensity * COLOR.b * (0.5 + 0.5 * sin(VERTEX.y * 95.0)) + COLOR.r * (1.0 - COLOR.g) * flex.z * ripple * (0.6 + a) + COLOR.g * flex.w * tail_ripple * b);
}

void fragment() {
	vec3 c = texture(picture, UV).rgb * tint * mix(vec3(1.0), texture(grain, UV2 * tiles).rgb, 0.4);   // (0.4: as light as the approved suit)
	vec2 n = (texture(folds_map, UV).xy * 2.0 - 1.0) * folds;
	n += (texture(tight_map, UV).xy * 2.0 - 1.0) * tight * mask.b;
	n += (texture(grain_map, UV2 * tiles).xy * 2.0 - 1.0) * threads;
	if (!FRONT_FACING) {
		c = mix(c, lining * (0.6 + 0.4 * texture(rough_map, UV).g), lined);
	}
	ALBEDO = c * mix(1.0, 0.62, wet);
	NORMAL_MAP = vec3(clamp(n * 0.5 + 0.5, 0.0, 1.0), 1.0);
	ROUGHNESS = mix(texture(rough_map, UV).g * rough, 0.32, wet);
	SPECULAR = mix(shine, 0.5, wet);
	RIM = rim * (1.0 - wet);
	RIM_TINT = 0.5;
}
