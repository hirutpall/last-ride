shader_type canvas_item;
// Draft 42: the small combo number beside the fist (d42_combo.gd, place "hit"): glass that bends the picture behind it.
// number = true: on the letters; false: on the square round them, hot air with a breath of coloured fire.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform bool number = false;
uniform float bend = 0.02;     // how far the picture is moved (part of the screen's height)
uniform float puff = 0.0;      // 1 at a hit, falls to 0
uniform float clock = 0.0;
uniform float tint = 0.3;      // how much of the colour
uniform float flame = 1.0;     // 0: no fire yet
uniform float rim_white = 0.55; // the white edge of the flame
uniform float rim_wide = 0.45;
uniform float fade = 1.0;      // the same as the number: the flame never shows without it
uniform float flash = 0.0;     // the light in the colour of the step as the number appears
uniform vec4 flash_colour : source_color = vec4(1.0);
uniform vec4 body : source_color = vec4(1.0);

float dice(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.0);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0);
	if (number) {
		// The inside of the letters is clear and bends the picture (their edge: D42Combo._draw_edge).
		float a = texture(TEXTURE, UV).a;
		vec2 w = vec2(sin(SCREEN_UV.y * 190.0 + clock * 7.0), cos(SCREEN_UV.x * 230.0 + clock * 6.0) - 1.5);
		vec3 behind = textureLod(screen, SCREEN_UV + w * bend * aspect, 0.0).rgb;
		COLOR = vec4(mix(behind * 1.12 + 0.03, COLOR.rgb, 0.12), a * COLOR.a);
	} else {
		vec2 q = UV * 2.0 - 1.0;
		float r = length(q);
		float n = noise(vec2(q.x * 4.5, q.y * 2.6 + clock * 3.0)) * 0.6 + noise(vec2(q.x * 10.0, q.y * 5.0 + clock * 5.0)) * 0.4;
		float up = 0.5 - q.y * 0.5;
		float ring = exp(-pow((r - (1.0 - puff) * 0.9) * 6.0, 2.0)) * puff;      // the blow runs outwards through the air
		vec2 way = q / max(r, 0.01);
		vec2 w = vec2(n - 0.5, noise(q * 3.0 + clock * 2.0) - 0.5) * bend + way * ring * bend * 2.2;
		float soft = 1.0 - smoothstep(0.55, 1.0, r);
		vec3 behind = textureLod(screen, SCREEN_UV - w * aspect * soft, 0.0).rgb;
		// The flame: a shape with a rim, clear inside; it licks upwards and is round below.
		float v = (n - 0.5) * (0.35 + 1.1 * up) + 1.08 - abs(q.x) * (0.75 + 1.0 * up) - max(up - 0.45, 0.0) * 1.25 - max(q.y - 0.2, 0.0) * 1.5 + 0.1 * puff;
		float w1 = max(fwidth(v), 0.001) * rim_wide;
		float inside = smoothstep(0.5 - w1, 0.5 + w1, v) * flame;
		float rim = (1.0 - smoothstep(0.0, w1 * 1.6, abs(v - 0.5))) * flame;
		vec3 c = behind + body.rgb * (inside * (0.12 + 0.3 * smoothstep(0.5, 1.0, v)) + ring * 0.3) * tint;
		c = mix(c, vec3(1.0), rim * rim_white * 0.6);
		c += flash_colour.rgb * flash * puff * (exp(-r * r * 7.0) + 0.7 * ring);
		COLOR = vec4(c, soft * fade);
	}
}
