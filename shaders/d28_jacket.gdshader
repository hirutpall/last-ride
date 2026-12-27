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

// Player 1 (scripts/draft28/d28_flow.gd): everything that swings is moved here, no bones.
uniform float flow = 0.0;
uniform vec3 behind = vec3(0.0);     // metres the tails are behind
uniform vec3 ahead = vec3(0.0, 0.0, 1.0);
uniform vec3 aside = vec3(1.0, 0.0, 0.0);
uniform float breath = 0.0;
uniform float fast = 0.0;            // 0 .. 1
uniform float thigh = 0.1;
uniform vec3 leg_a[2];
uniform vec3 leg_b[2];

// All cloth in one surface (scripts/draft28/d28_joints.gd): CUSTOM0.x = which cloth.
uniform float layered = 0.0;
uniform float masked = 1.0;          // 0: the corners' colours are no masks (casual clothes)
uniform sampler2DArray grains : filter_linear_mipmap, repeat_enable;     // red, green = relief, blue = light and dark
uniform vec4 cloth_a[9];             // layer in grains (-1 none), tiles, shine, rim
uniform vec4 cloth_b[9];             // roughness, metal, light through it, 1 = wool or satin
varying flat int what;

varying vec3 mask;

void vertex() {
	what = int(CUSTOM0.x + 0.5);
	if (layered > 0.5) { COLOR *= vec4(vec3(cloth_b[what].w * masked), 1.0); }
	mask = vec3(COLOR.r, COLOR.g, COLOR.b * (mix(flex.x, flex.y, COLOR.a) + 0.6 * brace_intensity));
	float a = sin(TIME * 9.0 + VERTEX.y * 34.0 + VERTEX.x * 21.0) + 0.5 * sin(TIME * 15.7 - VERTEX.y * 52.0 + VERTEX.x * 13.0);
	float b = sin(TIME * 11.0 + VERTEX.y * 17.0 + VERTEX.x * 14.0) + 0.4 * sin(TIME * 19.0 + VERTEX.x * 31.0);
	VERTEX += NORMAL * (grow + 0.003 * brace_intensity * COLOR.b * (0.5 + 0.5 * sin(VERTEX.y * 95.0)) + COLOR.r * (1.0 - COLOR.g) * flex.z * ripple * (0.6 + a) + COLOR.g * flex.w * tail_ripple * b);
	if (flow > 0.5) {
		float tail = COLOR.g * COLOR.g;
		float front = COLOR.r * (1.0 - COLOR.g);
		float left = COLOR.a * 2.0 - 1.0;
		// The tails: behind him, the lower the more; a wave runs down them when he is fast.
		VERTEX += behind * tail * (1.0 + 0.18 * fast * sin(TIME * 13.0 + VERTEX.y * 11.0 + left * 1.3));
		// The open front: off the shirt when he stops or turns, never into it; the chest breathes.
		VERTEX += ahead * front * max(dot(behind, ahead), 0.0) * 0.28 + aside * left * front * abs(dot(behind, aside)) * 0.1;
		VERTEX += ahead * COLOR.b * breath;
		// Never through a thigh.
		for (int i = 0; i < 2; i++) {
			vec3 ab = leg_b[i] - leg_a[i];
			vec3 c = leg_a[i] + ab * clamp(dot(VERTEX - leg_a[i], ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
			vec3 d = VERTEX - c;
			float far = length(d);
			VERTEX += d / max(far, 0.001) * max(thigh - far, 0.0) * smoothstep(0.02, 0.35, COLOR.g);
		}
	}
}

void fragment() {
	if (layered > 0.5) {
		vec4 ca = cloth_a[what];
		vec4 cb = cloth_b[what];
		vec3 g = ca.x < 0.0 ? vec3(0.5, 0.5, 1.0) : texture(grains, vec3(UV2 * ca.y, ca.x)).rgb;
		vec3 c = texture(picture, UV).rgb * mix(vec3(1.0), tint, cb.w * masked) * mix(1.0, g.b * g.b, 0.4);
		vec2 n = (texture(folds_map, UV).xy * 2.0 - 1.0) * folds + (g.xy * 2.0 - 1.0) * threads;
		if (mask.b > 0.01) { n += (texture(tight_map, UV).xy * 2.0 - 1.0) * tight * mask.b; }
		float r = texture(rough_map, UV).g;
		if (!FRONT_FACING && what == 0 && masked > 0.5) { c = lining * (0.6 + 0.4 * r); }
		ALBEDO = c * mix(1.0, 0.62, wet);
		NORMAL_MAP = vec3(clamp(n * 0.5 + 0.5, 0.0, 1.0), 1.0);
		ROUGHNESS = mix(r * cb.x, 0.32, wet);
		SPECULAR = mix(ca.z, 0.5, wet);
		METALLIC = cb.y;
		RIM = ca.w * (1.0 - wet);
		RIM_TINT = 0.5;
	} else {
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
}
