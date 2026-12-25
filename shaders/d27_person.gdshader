shader_type spatial;
render_mode cull_disabled;
// Draft 27, step 6: one person of the street (D27People): cloth and hair are neutral grey in the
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
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 1.3;
	ROUGHNESS = mix(o.g, o.g * 0.55, wet);
	SPECULAR = 0.3;
	AO = o.r;
	AO_LIGHT_AFFECT = 0.25;
}
