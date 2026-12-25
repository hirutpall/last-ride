shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Draft 27, step 6: d27_person.gdshader for the LOW setting: no relief, no shine.
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform sampler2D orm : filter_linear_mipmap;
uniform vec3 one : source_color = vec3(0.8);
uniform vec3 two : source_color = vec3(0.3);
uniform vec3 edge : source_color = vec3(0.6, 0.45, 0.15);
uniform vec3 hair : source_color = vec3(0.03);
uniform vec3 skin = vec3(1.0);
uniform float cloth = 1.75;
uniform float corners = 0.7;
uniform float wet = 0.0;
uniform float blood = 0.0;     // D27Cast.bleed
#include "res://shaders/d27_blood.gdshaderinc"

void fragment() {
	vec3 c = texture(picture, UV).rgb;
	vec3 o = texture(orm, UV).rgb;
	o.r = max(o.r, 0.3);  // (never black inside a collar)
	vec3 m = clamp(COLOR.rgb, vec3(0.0), vec3(1.0));
	float is_cloth = clamp(m.r + m.g, 0.0, 1.0);
	vec3 dye = mix(one * m.r + two * m.g + hair * m.b, edge, o.b * step(0.5, is_cloth));
	float dyed = clamp(is_cloth + m.b, 0.0, 1.0);
	ALBEDO = c * mix(skin, dye * cloth, dyed) * mix(1.0, o.r, corners) * mix(1.0, 0.66, wet * dyed);
	if (blood > 0.0) {
		ALBEDO = mix(ALBEDO, vec3(0.16, 0.006, 0.006), 0.9 * d27_blood(UV, blood));
	}
	ROUGHNESS = 0.9;
}
