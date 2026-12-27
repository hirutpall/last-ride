shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Draft 28: hanging cloth (curtains, banners, flags): folds, and it sways more the lower it is. Hangs from y = 0 to y = -1.
uniform float sway = 0.09;
uniform float speed = 1.2;
uniform float folds = 0.02;
uniform float clear = 1.0;    // < 1: sheer
uniform float marks = 0.0;    // 1: a gold border and a ring (banner)
varying vec2 at;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float ph = o.x * 0.7 + o.z * 1.1;
	float down = -VERTEX.y;
	at = vec2(VERTEX.x + 0.5, down);
	float gust = 0.6 + 0.4 * sin(TIME * 0.37 + ph * 0.3);
	float wave = sin(TIME * speed + ph - down * 2.6) + 0.4 * sin(TIME * speed * 2.3 + ph * 2.0 + VERTEX.x * 4.0);
	float a = VERTEX.x * 31.4;
	VERTEX.z += (wave * 0.5 + 0.5) * sway * gust * pow(down, 1.4) + sin(a) * folds * (0.4 + 0.6 * down);
	NORMAL = normalize(vec3(-cos(a) * folds * 16.0, 0.12 * wave * down, 1.0));
}
void fragment() {
	vec3 c = COLOR.rgb;
	if (marks > 0.5) {
		vec2 b = min(at, 1.0 - at);
		float gold = step(b.x, 0.07) + step(b.y, 0.025);
		float r = length((at - vec2(0.5, 0.4)) * vec2(1.0, 3.0));
		gold = max(gold, smoothstep(0.03, 0.0, abs(r - 0.27) - 0.03));
		c = mix(c, vec3(0.42, 0.28, 0.07), clamp(gold, 0.0, 1.0));
	}
	ALBEDO = c;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = c * 0.35;
	ALPHA = clear;
}
