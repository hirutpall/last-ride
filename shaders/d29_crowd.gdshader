shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Draft 29.1: the people further away in Gauhati (scripts/draft29/d29_crowd.gd): a light figure whose corners walk by the picture
// `moves` (rows: 12 steps, one standing, 12 of a talk). INSTANCE_CUSTOM: x = the moment he set out (seconds), y = metres a second (0 = he
// stands, -1 = he stands and talks), z = where in his step he is, w = how light his clothes are. He goes on by himself along his -z until the script turns
// him at the next corner, so nobody has to be moved every frame.
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform sampler2D orm : filter_linear_mipmap;
uniform sampler2D moves : filter_nearest, repeat_disable;
uniform vec3 one : source_color = vec3(0.8);
uniform vec3 two : source_color = vec3(0.3);
uniform vec3 edge : source_color = vec3(0.6, 0.45, 0.15);
uniform vec3 hair : source_color = vec3(0.03);
uniform vec3 skin = vec3(1.0);
uniform float cloth = 1.75;
uniform float now = 0.0;
uniform float cycle = 1.03;
uniform float words = 0.0;      // seconds of the talk in the rows after the standing one (0 = there are none)
varying float shade;

void vertex() {
	int who = int(UV2.x + 0.5);
	vec4 me = INSTANCE_CUSTOM;
	float gone = max(now - me.x, 0.0) * me.y;
	if (me.y > 0.01) {
		float f = fract(gone / (1.4 * cycle) + me.z) * 12.0;
		int a = int(f) % 12;
		VERTEX = mix(texelFetch(moves, ivec2(who, a), 0).xyz, texelFetch(moves, ivec2(who, (a + 1) % 12), 0).xyz, fract(f));
	} else if (me.y < -0.5 && words > 0.0) {
		gone = 0.0;
		float f = fract(now / words + me.z) * 12.0;
		int a = int(f) % 12;
		VERTEX = mix(texelFetch(moves, ivec2(who, 13 + a), 0).xyz, texelFetch(moves, ivec2(who, 13 + (a + 1) % 12), 0).xyz, smoothstep(0.0, 1.0, fract(f)));
	} else {
		gone = 0.0;
		VERTEX = texelFetch(moves, ivec2(who, 12), 0).xyz;
	}
	VERTEX.z -= gone;
	shade = me.w;
}

void fragment() {
	vec3 c = texture(picture, UV).rgb;
	vec3 o = texture(orm, UV).rgb;
	vec3 m = clamp(COLOR.rgb, vec3(0.0), vec3(1.0));
	float is_cloth = clamp(m.r + m.g, 0.0, 1.0);
	vec3 dye = mix(one * m.r + two * m.g + hair * m.b, edge, o.b * step(0.5, is_cloth));
	float dyed = clamp(is_cloth + m.b, 0.0, 1.0);
	ALBEDO = c * mix(skin, dye * cloth * shade, dyed) * mix(1.0, max(o.r, 0.3), 0.7);
	ROUGHNESS = 0.9;
}
