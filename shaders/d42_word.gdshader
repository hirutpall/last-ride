shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Draft 42: a word of clear glass that lies on whatever is there (d42_words.gd). It is thrown on the picture through a box, like light: flat on
// the wall or the ground, and where another house stands in front it goes on over that house. No edge, no depth.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D letters : repeat_disable, filter_linear;
uniform mat4 to_word;         // from the world to the word: middle = 0, 100 units = the height of the font, z = away from the surface
uniform vec2 sheet = vec2(300.0, 130.0);      // size of the picture of the letters, in these units
uniform float wide = 300.0;
uniform float front = 80.0;   // so far before the surface it still lands on things
uniform float back = 60.0;
uniform vec3 eye = vec3(0.0, 0.0, 400.0);      // where the camera stood when it came, in the units of the word
uniform float come = 0.0;     // 0 to 1: letter after letter slides in
uniform float gone = 0.0;     // 0 to 1: it fades
uniform float slide = 60.0;
uniform float hot = 0.0;      // 1 when it lands: brighter, bends more
uniform float ring_t = 1.0;   // 0 to 1: the ring that runs outwards
uniform float ring_white = 0.05;
uniform float fill = 0.4;     // how white the glass is
uniform float bend = 0.015;
uniform float blur = 2.5;     // only inside the letters
uniform float clock = 0.0;
uniform bool standing = false;      // upright on the road like a sheet of glass, instead of lying on things
varying vec3 local;

void vertex() {
	local = VERTEX;
}

float ink(vec2 p) {
	vec2 uv = vec2(p.x / sheet.x + 0.5, 0.5 - p.y / sheet.y);
	return any(greaterThan(abs(uv - 0.5), vec2(0.5))) ? 0.0 : textureLod(letters, uv, 0.0).a;
}

void fragment() {
	float d = textureLod(depths, SCREEN_UV, 0.0).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	vec3 p = (to_word * INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	if (standing) {
		p = vec3(local.xy, 0.0);
		if (d > FRAGCOORD.z) {      // somebody stands in front of it
			discard;
		}
	} else if (d <= 0.0 || p.z > front || p.z < -back) {
		discard;
	}
	if (!standing) {      // thrown from the eye: over a house in front the word goes on without a gap
		p.xy = eye.xy + (p.xy - eye.xy) * eye.z / max(eye.z - p.z, 0.05 * eye.z);
	}
	float x = p.x;
	float k = clamp(come * 1.7 - clamp(x / wide + 0.5, 0.0, 1.0) * 0.7, 0.0, 1.0);
	vec2 q = vec2(x + (1.0 - k) * (1.0 - k) * slide, p.y);
	float seen = k * (1.0 - gone);
	float word = ink(q) * seen;
	float r = length(p.xy / vec2(sheet.x * 0.62, sheet.y * 1.1));
	float a = atan(p.y, p.x);      // the ring: ripples that wobble, nearly clear, they mostly bend the picture
	float run = r - (1.0 - pow(1.0 - ring_t, 3.0)) * 0.9 + 0.045 * sin(a * 7.0 + clock * 9.0) + 0.03 * sin(a * 12.0 - clock * 13.0);
	float ring = exp(-pow(run * 7.0, 2.0)) * (0.55 + 0.45 * cos(run * 42.0)) * (1.0 - ring_t) * (1.0 - smoothstep(0.8, 1.0, r));
	vec2 w = vec2(sin(q.y * 0.11 + clock * 5.0) + 0.5 * sin(q.x * 0.07 - clock * 3.0), cos(q.x * 0.09 + clock * 4.0));
	vec2 off = w * bend * (1.0 + 3.0 * hot) * word + normalize(p.xy + 0.001) * ring * bend * 3.0;
	vec3 behind = textureLod(screen, SCREEN_UV + off, blur * smoothstep(0.3, 1.0, word)).rgb;
	float shine = smoothstep(0.82, 1.0, sin(q.x * 0.02 + q.y * 0.035 - clock * 2.6));      // a light that runs over the glass
	vec3 c = mix(behind, vec3(1.0), clamp((fill + 0.18 * shine + 0.35 * hot) * word + ring_white * ring, 0.0, 1.0));
	ALBEDO = c;
	ALPHA = clamp(word * 4.0 + ring * 3.0, 0.0, 1.0);
}
