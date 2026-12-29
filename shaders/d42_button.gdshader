shader_type canvas_item;
// Draft 42: a round button of thick, polished glass after the designer's pictures (touch_button.gd, D42Glass): a fine bright line, a narrow clear band and a
// second fine line at the edge, a reflection above on the left, light that gathers below, a hint of rainbow, a soft shadow with coloured light in it; the picture behind blurred.
// At rest nothing moves. pulse: 1 when it is pressed or becomes ready: the glass bends the picture and a wave runs out.
// The square is bigger than the button by `pad`.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float px = 150.0;     // diameter
uniform float pad = 0.3;      // room round it (part of the diameter)
uniform float thick = 0.065;  // width of the clear edge between its two fine lines (part of the diameter)
uniform float colour = 0.0;   // inside: 0 = clear glass, 1 = with its colour
uniform float glow = 1.0;     // the thin line of its colour round it, with a soft light on both sides
uniform float glow_wide = 6.0;      // pixels the light reaches
uniform float fill = 0.4;     // how much of its colour is inside
uniform float rim = 0.8;      // how bright edge and reflections are
uniform float shadow = 0.3;
uniform float rainbow = 0.5;  // the light that breaks into colours at the lower right
uniform float pulse = 0.0;
uniform float blur = 2.2;     // 0 = clear
uniform float warp = 14.0;    // pixels: how far the picture bends
uniform float press_warp = 2.5;

// The light on a slab of glass with a round edge. d: pixels inside, way: from the middle, p: place (-1 to 1).
void glass(float d, vec2 way, vec2 p, vec3 paint, out float body, out float gloss, out vec3 broken) {
	float band = thick * px;
	float t = clamp(d / band, 0.0, 1.0);
	float slope = sqrt(1.0 - t * t);              // 1 at the very edge, 0 on the flat top: a quarter of a circle
	vec3 n = normalize(vec3(way * slope, t + 0.12));
	float key = pow(max(dot(n, normalize(vec3(-0.45, -0.75, 0.5))), 0.0), 9.0);      // the lamp, above on the left
	float back = pow(max(dot(n, normalize(vec3(0.5, 0.78, 0.42))), 0.0), 7.0);       // its light leaves below on the right
	float outer = exp(-pow((d - 1.6) / 0.9, 2.0));
	float inner = exp(-pow((d - band) / 0.8, 2.0));
	float side = 0.35 + 0.65 * abs(way.y);
	// The soft window above: a crescent on the top.
	float dome = 1.0 - smoothstep(0.80, 0.85, length(p));
	float bow = smoothstep(1.02, 1.12, length(p - vec2(0.06, 0.42)));
	float window = dome * bow * smoothstep(0.15, -0.6, p.y);
	gloss = (key * 0.95 + back * 0.55 + outer * 0.75 * side + inner * (0.28 + 0.4 * abs(way.x + way.y) * 0.7) + window * 0.42) * rim;
	body = (0.6 + 0.65 * smoothstep(-0.4, 0.9, p.y)) * mix(0.45, 1.0, smoothstep(band - 1.0, band + 1.0, d));      // (the edge itself is clear glass)
	float a = atan(way.y, way.x);
	float at = exp(-pow((a - 0.85) / 0.5, 2.0)) * smoothstep(0.0, 0.4, t) * (1.0 - smoothstep(band, band * 3.0, d));
	broken = (0.5 + 0.5 * cos(6.283 * (t * 1.1 + a * 0.35 + vec3(0.0, 0.33, 0.67)))) * at * rainbow;
}

void fragment() {
	vec3 paint = mix(vec3(0.92, 0.95, 1.0), tint.rgb, colour);
	vec2 q = (UV - 0.5) * px * (1.0 + 2.0 * pad);
	float size = 1.0 - 0.05 * pulse;      // pressed: it goes in
	float r = length(q);
	vec2 way = q / max(r, 0.01);
	float a = atan(q.y, q.x);
	float wave = (sin(a * 5.0 + TIME * 2.2) + 0.6 * sin(a * 9.0 - TIME * 3.1)) * pulse * 2.7;
	float d = px * 0.5 * size - 2.0 - r + wave;      // pixels inside
	float disc = clamp(d + 0.5, 0.0, 1.0);
	float body;
	float gloss;
	vec3 broken;
	glass(d, way, q / (px * 0.5), paint, body, gloss, broken);
	float run = (1.0 - pulse) * (0.5 + pad) * px;
	float ring = pulse > 0.001 ? exp(-pow((r - run) / 7.0, 2.0)) * pulse : 0.0;
	// The shadow, with the light in it that has gone through the glass.
	vec2 s = q - vec2(0.03, 0.10) * px;
	float dark = (1.0 - smoothstep(0.36 * px, 0.62 * px, length(s))) * shadow;
	vec2 l = (q - vec2(0.17, 0.47) * px) / (vec2(0.24, 0.12) * px);
	float light = exp(-dot(l, l));
	vec3 fall = mix(vec3(0.0), mix(paint, vec3(1.0, 0.86, 0.6), 0.35), light);
	dark = max(dark, light * 0.55 * colour);
	fall = mix(vec3(0.0), fall, colour);
	float edge = d - 1.5;
	float haze = exp(-abs(edge) / glow_wide) * 0.5 * glow * (1.0 + 0.8 * pulse);
	float hair = exp(-pow(edge / 1.1, 2.0)) * glow;
	vec3 lamp = mix(tint.rgb, vec3(1.0), 0.12);
	float hard = pulse * press_warp;
	float near = exp(-max(d, 0.0) / 11.0) * disc * pulse;
	vec2 off = -way * (near * warp * (1.0 + hard) + ring * warp * (1.6 + hard));
	off += vec2(sin(q.y * 0.09 + TIME * 18.0), cos(q.x * 0.08 + TIME * 15.0)) * warp * 0.45 * hard * disc;
	float t = clamp(d / (thick * px), 0.0, 1.0);
	off -= way * (1.0 - t) * (1.0 - t) * thick * px * 2.6 * disc;      // the round edge shows what lies further in, as thick glass does
	vec3 behind = textureLod(screen, SCREEN_UV + off * SCREEN_PIXEL_SIZE, blur * disc * (0.45 + 0.55 * t)).rgb;
	vec3 c = mix(behind, paint, clamp(fill * body + 0.3 * pulse * pulse, 0.0, 1.0) * disc);
	c *= 1.0 - 0.3 * exp(-pow(d / 0.8, 2.0)) * disc;      // a hair of dark outside the bright line
	c += broken * 0.55 * disc;
	c = mix(c, mix(paint, vec3(1.0), 0.86), clamp(gloss, 0.0, 1.0) * disc);
	c = mix(c, vec3(1.0), ring * 0.4);
	c = mix(c, lamp, clamp(haze * 0.8 + hair, 0.0, 1.0) * disc);
	float solid = max(disc, min(ring * 1.5, 1.0) * step(r, px * (0.5 + pad)));
	float all = solid + dark * (1.0 - solid);
	float out_there = clamp(haze + hair, 0.0, 1.0) * (1.0 - solid);
	COLOR = vec4(mix(mix(fall, c, solid / max(all, 0.001)), lamp, out_there / max(out_there + all, 0.001)), max(all, out_there + all * (1.0 - out_there)));
}
