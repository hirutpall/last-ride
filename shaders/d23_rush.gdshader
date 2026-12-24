shader_type canvas_item;
// Draft 23 (D23Rush): shaders/d19_speed_blur.gdshader with dark edges: the sides rush outwards (strength), the
// whole picture smears the way the camera swings (swing), least where he is; thin
// speed lines at the sides (streaks).
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength = 0.0;
uniform float clear = 0.5;  // how far from the middle it stays sharp
uniform float streaks = 0.0;
uniform vec2 swing = vec2(0.0);
uniform float warp = 0.0;  // the sides stretch outwards like a wide lens, the middle stays
uniform float ripple = 0.0;  // 1..0 after a landing: a ring runs outwards
uniform float ripple_power = 0.0;
uniform float roll = 0.0;  // the picture round him turns clockwise, so far (radians)
uniform vec2 roll_at = vec2(0.5);  // where he is on the screen
uniform float roll_size = 0.3;  // how far it reaches, in screen heights
uniform float edges = 0.0;  // how dark the corners are
uniform vec4 tint : source_color = vec4(0.75, 0.85, 1.0, 1.0);

void fragment() {
	vec2 d = SCREEN_UV - vec2(0.5, 0.52);
	float far = length(d * vec2(2.0, 1.25));
	vec2 from = SCREEN_UV - d * warp * smoothstep(0.25, 1.15, far);
	if (ripple > 0.001) {
		float ring = (far - (1.0 - ripple) * 1.3) / 0.22;
		from -= d / max(far, 0.05) * exp(-ring * ring) * ripple * ripple_power;
	}
	float m = smoothstep(clear, 1.1, far);
	vec2 way = -d * strength * m + swing * mix(0.3, 1.0, smoothstep(0.15, 0.7, far));
	vec2 turn = vec2(0.0);
	if (roll > 0.001) {
		float wide = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
		vec2 r = (SCREEN_UV - roll_at) * vec2(wide, 1.0);
		turn = vec2(-r.y / wide, r.x) * roll * (1.0 - smoothstep(roll_size * 0.7, roll_size * 1.4, length(r)));
	}
	float jitter = fract(52.98 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584))));
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 9; i++) {
		float t = (float(i) + jitter) / 9.0;
		sum += textureLod(screen, from + way * t + turn * (t - 0.5), 0.0).rgb;
	}
	vec3 c = sum / 9.0;
	if (streaks > 0.01) {
		float a = atan(d.y, d.x) * 34.0;
		float r = fract(sin(floor(a) * 91.7) * 4375.5);
		float line = smoothstep(0.5, 0.1, abs(fract(a) - 0.5)) * step(0.66, r);
		float run = fract(r * 7.0 + far * 0.8 - TIME * (3.4 + r * 2.0));
		c += tint.rgb * line * smoothstep(0.7, 1.0, run) * smoothstep(clear * 0.9, 1.2, far) * streaks;
	}
	c *= 1.0 - edges * smoothstep(0.45, 1.45, far);
	COLOR = vec4(c, 1.0);
}
