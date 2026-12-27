shader_type spatial;
// Draft 29.6: the painted walls of the house kit in Gauhati: the same pictures as the material "trim_wall" (D27Real.look), and
// large patches of sun, damp and dust that lie on the world, so that the bays of a house are not all the same.
uniform sampler2D color_ : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_ : hint_normal, filter_linear_mipmap;
uniform sampler2D orm : filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float corners = 0.35;
uniform float fine = 1.0;
uniform float patches = 1.0;
uniform float clean = 0.0;     // Draft 29.8: 1 = no streaks of dirt from the photo
uniform float shade = 1.0;     // the plain far houses a little darker
varying vec3 w;
varying vec3 paint;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	paint = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 t = texture(color_, UV).rgb;
	vec3 even = textureLod(color_, UV, 5.0).rgb;
	t = mix(t, vec3(max(even.r, max(even.g, even.b))) * 1.12, clean);
	vec3 o = texture(orm, UV).rgb;
	vec2 p = vec2(w.x + w.z, w.y);
	vec4 big = texture(noise, p / vec2(29.0, 41.0));
	vec4 mid = texture(noise, p / vec2(5.3, 19.0) + 0.4);
	vec3 c = t * paint;
	float grey = dot(c, vec3(0.33));
	c = mix(c, vec3(grey) * vec3(1.05, 1.0, 0.92), smoothstep(0.35, 0.8, big.r) * 0.45 * patches);        // bleached
	c *= mix(1.0, 0.86 + 0.34 * big.g, patches);
	c *= 1.0 - 0.2 * patches * smoothstep(0.55, 0.8, mid.a * 0.6 + big.b * 0.4);                          // damp
	c = mix(c, c * vec3(0.72, 0.66, 0.55), smoothstep(1.3, 0.0, w.y + big.a) * 0.7 * patches);
	ALBEDO = c * shade;
	AO = o.r;
	AO_LIGHT_AFFECT = corners;
	ROUGHNESS = o.g;
	METALLIC = o.b;
	if (fine > 0.5) { NORMAL_MAP = texture(normal_, UV).rgb; }
}
