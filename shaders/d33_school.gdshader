shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Draft 33: the light figures of the school (scripts/draft33/d33_crowd.gd): the corners move by the pictures `moves` and `turns` (rows: see
// scripts/tools/make_school_crowd.gd). INSTANCE_CUSTOM: x = first row, y = how many rows + seconds / 100, z = where in the move he is
// (also how dark his skin is), w = how light his clothes are.
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform sampler2D orm : filter_linear_mipmap;
uniform sampler2D moves : filter_nearest, repeat_disable;
uniform sampler2D turns : filter_nearest, repeat_disable;
uniform vec3 one : source_color = vec3(0.8);
uniform vec3 two : source_color = vec3(0.3);
uniform vec3 edge : source_color = vec3(0.6, 0.45, 0.15);
uniform vec3 hair : source_color = vec3(0.03);
uniform vec3 skin = vec3(1.0);
uniform float cloth = 1.75;
uniform float now = 0.0;
varying flat float shade;
varying flat float tan_;

void vertex() {
	int who = int(UV2.x + 0.5);
	vec4 me = INSTANCE_CUSTOM;
	float n = floor(me.y);
	float f = fract(now / max(fract(me.y) * 100.0, 0.1) + me.z) * n;
	int first = int(me.x + 0.5);
	int a = first + int(f) % int(n);
	int b = first + (int(f) + 1) % int(n);
	VERTEX = mix(texelFetch(moves, ivec2(who, a), 0).xyz, texelFetch(moves, ivec2(who, b), 0).xyz, fract(f));
	NORMAL = normalize(texelFetch(turns, ivec2(who, a), 0).xyz * 2.0 - 1.0);
	shade = me.w;
	tan_ = mix(0.78, 1.08, fract(me.z * 7.3));
}

void fragment() {
	vec3 c = texture(picture, UV).rgb;
	vec3 o = texture(orm, UV).rgb;
	vec3 m = clamp(COLOR.rgb, vec3(0.0), vec3(1.0));
	float is_cloth = clamp(m.r + m.g, 0.0, 1.0);
	vec3 dye = mix(one * m.r + two * m.g + hair * m.b, edge, o.b * step(0.5, is_cloth));
	float dyed = clamp(is_cloth + m.b, 0.0, 1.0);
	ALBEDO = c * mix(skin * tan_, dye * cloth * shade, dyed) * mix(1.0, max(o.r, 0.3), 0.7);
	ROUGHNESS = 0.9;
}
