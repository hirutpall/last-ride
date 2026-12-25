shader_type spatial;
render_mode cull_disabled;
// Draft 27: a rebel of the island (D27Cast, as D24Blaze before): d27_person.gdshader, black leather with
// flames that lick up from every hem (UV2.y = metres from the hem, UV2.x = metres round the body), eyes
// that glow. The rest: one person of the street (D27People): cloth and hair are neutral grey in the
// picture and get their colours here. COLOR: red = first cloth, green = second cloth, blue = hair;
// orm: red = shade in the corners, green = roughness, blue = border, stripes, checks.
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform sampler2D orm : filter_linear_mipmap;
uniform vec3 one : source_color = vec3(0.8);
uniform vec3 two : source_color = vec3(0.3);
uniform vec3 edge : source_color = vec3(0.6, 0.45, 0.15);
uniform vec3 hair : source_color = vec3(0.03);
uniform vec3 skin = vec3(1.0);
uniform float cloth = 1.75;   // the grey of the picture is 0.6: this brings it to about 1
uniform float corners = 0.55;
uniform float wet = 0.0;
uniform float blood = 0.0;     // D27Cast.bleed
#include "res://shaders/d27_blood.gdshaderinc"

uniform vec3 low : source_color = vec3(1.0, 0.42, 0.05);
uniform vec3 mid : source_color = vec3(0.85, 0.035, 0.01);
uniform vec2 high = vec2(0.3, 0.4);   // jacket, trousers
uniform float hot = 1.5;
uniform float eyes = 3.0;
uniform float seed = 0.0;

void fragment() {
	vec3 c = texture(picture, UV).rgb;
	vec3 o = texture(orm, UV).rgb;
	o.r = max(o.r, 0.3);  // (never black inside a collar)
	vec3 m = clamp(COLOR.rgb, vec3(0.0), vec3(1.0));
	float is_cloth = clamp(m.r + m.g, 0.0, 1.0);
	vec3 dye = one * m.r + two * m.g + hair * m.b;
	dye = mix(dye, edge, o.b * step(0.5, is_cloth));
	float dyed = clamp(is_cloth + m.b, 0.0, 1.0);
	ALBEDO = c * mix(skin, dye * cloth, dyed) * mix(1.0, o.r, corners) * mix(1.0, 0.66, wet * dyed);
	if (blood > 0.0) {
		ALBEDO = mix(ALBEDO, vec3(0.16, 0.006, 0.006), 0.9 * d27_blood(UV, blood));
	}
	float ember = step(0.9, min(COLOR.r, min(COLOR.g, COLOR.b)));
	float leather = is_cloth * (1.0 - ember);
	float h = UV2.y / (m.g > 0.5 ? high.y : high.x);
	vec3 fire = vec3(0.0);
	if (leather > 0.5 && h < 1.3) {
		float sway = (d27_noise(vec2(UV2.x * 7.0 + seed, UV2.y * 5.0 - TIME * 1.3)) - 0.5) * 0.09 * h;
		float x = UV2.x + sway;
		float a = abs(fract(x * 11.0 + seed) - 0.5) * 2.0;
		float b = abs(fract(x * 6.3 + 0.37 + seed) - 0.5) * 2.0;
		float n = d27_noise(vec2(floor(x * 11.0 + seed) * 3.1, TIME * 0.9));
		float q = d27_noise(vec2(floor(x * 6.3 + 0.37 + seed) * 5.7, TIME * 0.7));
		float in_ = max((1.0 - pow(a, 0.8)) * (0.45 + 0.4 * n), (1.0 - pow(b, 0.7)) * (0.65 + 0.5 * q)) + 0.1 - h;
		float on = smoothstep(0.0, 0.03, in_);
		fire = mix(mid, low, smoothstep(0.12, 0.6, in_ + 0.15 * (d27_noise(vec2(x * 30.0, UV2.y * 22.0 - TIME * 3.5)) - 0.5)));
		float rim = smoothstep(0.075, 0.03, abs(in_ + 0.035));
		ALBEDO = mix(ALBEDO, fire * 0.5, on);
		fire = fire * on * hot * (0.8 + 0.25 * d27_noise(vec2(TIME * 5.0, seed))) + mid * rim * (1.0 - on) * 0.25;
	}
	float edge_ = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = fire + mid * edge_ * 0.16 * leather + low * ember * eyes * smoothstep(0.1, 0.5, c.r) * 0.5;
	ALBEDO = mix(ALBEDO, mid, ember);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 1.3;
	ROUGHNESS = mix(o.g, o.g * 0.55, wet);
	ROUGHNESS = mix(ROUGHNESS, 0.38, leather);
	SPECULAR = mix(0.3, 0.55, leather);
	AO = o.r;
	AO_LIGHT_AFFECT = 0.25;
}
