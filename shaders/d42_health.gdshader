shader_type canvas_item;
// Draft 42: a bar as a glass tube (D42Tube): a red liquid in it for the health ([d42_health]), yellow fire for the rage (fire = 1, [d42_rage]).
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec2 px = vec2(426.0, 36.0);
uniform float share = 1.0;      // how full
uniform float slosh = 0.0;      // 1 after a blow or a cure, falls to 0: the liquid swings
uniform float lean = 0.0;       // -1 to 1: the liquid runs to the left (above 0) or right, against the turn of the camera
uniform float roll = 0.0;       // where its waves are
uniform float fire = 0.0;
uniform float low = 0.0;        // 1 = little health: it glows
uniform float clear = 0.0;      // 1 on LOW: the picture is not read
uniform float clock = 0.0;
uniform vec4 liquid : source_color = vec4(0.85, 0.05, 0.06, 1.0);
uniform vec4 flash : source_color = vec4(0.0);

float dice(float x) {
	return fract(sin(x * 91.7) * 4375.5);
}

float dice2(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.0);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice2(i), dice2(i + vec2(1, 0)), f.x), mix(dice2(i + vec2(0, 1)), dice2(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * px;
	float r = px.y * 0.5;
	vec2 c = vec2(clamp(p.x, r, px.x - r), r);
	float d = r - 1.0 - length(p - c);      // pixels inside the glass
	float inside = clamp(d + 0.5, 0.0, 1.0);
	float y = p.y / px.y * 2.0 - 1.0;      // -1 above, 1 below
	// The end of the liquid: it leans and ripples; quiet when nothing happens.
	float end = 4.0 + share * (px.x - 8.0) + y * (2.0 + 7.0 * slosh * sin(clock * 9.0)) + sin(y * 5.0 + clock * 6.0) * (0.8 + 3.0 * slosh);
	end = min(end - lean * 9.0, px.x - 2.0);
	// Its top: never quite still; a wave runs along the tube when the camera turns.
	float high = abs(lean);
	float u = p.x / max(end, 1.0) - 0.5;
	float top = -0.62 + lean * u * 0.75 + (0.05 + 0.3 * high + 0.12 * slosh) * sin(p.x * 0.042 + roll) + (0.03 + 0.1 * high) * sin(p.x * 0.093 + roll * 1.7);
	float wet = clamp(end - p.x + 0.5, 0.0, 1.0) * clamp(d - 3.0, 0.0, 1.0) * step(0.001, share) * clamp((y - top) * px.y * 0.5 + 0.5, 0.0, 1.0);
	float swirl = sin(p.x * 0.045 + roll * 0.8 + sin(y * 2.4 + clock * 0.9) * 1.4) * 0.5 + 0.5;
	vec3 red = liquid.rgb * (0.55 + 0.35 * swirl + 0.3 * (0.5 + 0.5 * y)) * (1.0 + low * (0.35 + 0.35 * sin(clock * 7.0)));
	red += vec3(0.45, 0.14, 0.12) * exp(-max(y - top, 0.0) * px.y * 0.5 / 2.2);      // and along its top
	red += vec3(0.5, 0.12, 0.1) * exp(-abs(end - p.x) / 3.5);      // its bright skin at the end
	for (int i = 0; i < 5; i++) {      // bubbles
		float s = dice(float(i) + 3.0);
		float t = fract(clock * (0.16 + 0.12 * s) + s);
		vec2 b = vec2(fract(s * 7.3) * max(end - 12.0, 1.0) + 6.0 + sin(clock * 2.0 + s * 9.0) * 2.0, mix(px.y - 6.0, 6.0, t));
		red += vec3(0.35, 0.12, 0.1) * smoothstep(1.4, 0.0, abs(length(p - b) - 1.4 - 1.2 * s)) * sin(t * 3.14);
	}
	if (fire > 0.5) {      // flames: they lick upwards, bend with the wave, and their front is ragged
		vec2 q = vec2(p.x * 0.075 + roll * 0.5 + (y - 1.0) * lean * 1.6, y * 1.25 + clock * (2.6 + 1.4 * low));
		float n = noise(q) * 0.62 + noise(q * 2.3 + 5.0) * 0.38;
		float up = 0.5 - y * 0.5;
		float front = clamp((end + (n - 0.5) * 34.0 - p.x) / 14.0, 0.0, 1.0);
		float f = (n * 1.35 + 0.42 - up * (0.75 - 0.25 * high - 0.2 * low)) * front;
		red = mix(liquid.rgb * vec3(0.75, 0.4, 0.2), liquid.rgb, smoothstep(0.25, 0.6, f));
		red = mix(red, vec3(1.0, 0.95, 0.62), smoothstep(0.75, 1.2, f));
		red *= 1.0 + low * (0.15 + 0.2 * sin(clock * 9.0));
		wet = smoothstep(0.18, 0.5, f) * clamp(d - 2.0, 0.0, 1.0) * step(0.001, share);
	}
	red += flash.rgb * flash.a;
	vec2 bend = vec2(0.0, y * abs(y) * 5.0) * SCREEN_PIXEL_SIZE;
	vec3 behind = textureLod(screen, SCREEN_UV + bend * (1.0 - clear), 2.0).rgb;
	vec3 empty = mix(behind * 0.72 + 0.05, vec3(0.12, 0.13, 0.15), clear);
	vec3 col = mix(empty, red, wet * 0.86);
	// The glass: a light on its round back, a thin see-through edge.
	col += vec3(0.5) * exp(-pow((y + 0.52) * 7.0, 2.0)) * smoothstep(2.0, 12.0, d + 4.0);
	col += vec3(0.12) * exp(-pow((y - 0.72) * 8.0, 2.0));
	float edge = 1.0 - smoothstep(0.0, 2.6, d);
	col = mix(col, vec3(0.95, 0.97, 1.0), edge * 0.5);
	COLOR = vec4(col, inside * mix(1.0, max(0.5, wet), clear) * COLOR.a);
}
