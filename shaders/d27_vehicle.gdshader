shader_type spatial;
// Draft 27, step 7: one vehicle of the street (D27Traffic), all of it in one draw.
// picture: rgb = everything but the paint, alpha = how much of the paint's own colour shows (dust,
// scratches and shade are already in it). orm: shade in the corners, roughness, metal.
// COLOR: red headlamp, green rear lamp, blue wheel, alpha printed (UV = place on the sheet of signs).
// UV2: the middle of its wheel (height = radius, z).
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform sampler2D orm : filter_linear_mipmap;
uniform sampler2D signs : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 dye : source_color = vec3(0.8);
uniform vec3 light = vec3(1.0);      // times the whole picture
uniform float corners = 0.6;
uniform float smooth_paint = 1.0;    // times the roughness
uniform float wet = 0.0;
uniform float lamps = 0.0;           // 0 off .. 1 on
uniform vec3 head_color : source_color = vec3(1.0, 0.93, 0.78);
uniform vec3 tail_color : source_color = vec3(0.9, 0.05, 0.03);
uniform float head_power = 3.0;
uniform float tail_power = 1.2;
instance uniform float travel = 0.0; // metres driven: the wheels turn with it

void vertex() {
	if (COLOR.b > 0.5) {
		float a = -travel / max(UV2.x, 0.1);
		mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		VERTEX.yz = turn * (VERTEX.yz - UV2) + UV2;
		NORMAL.yz = turn * NORMAL.yz;
		TANGENT.yz = turn * TANGENT.yz;
	}
}

void fragment() {
	float printed = step(0.5, COLOR.a);
	vec4 p = texture(picture, UV);
	vec3 o = texture(orm, UV).rgb;
	vec3 c = p.rgb + dye * p.a;
	c = mix(c, texture(signs, UV).rgb * 0.8, printed);
	o = mix(o, vec3(1.0, 0.5, 0.0), printed);
	ALBEDO = c * light * mix(1.0, o.r, corners) * mix(1.0, 0.8, wet);
	NORMAL_MAP = mix(texture(relief, UV).rgb, vec3(0.5, 0.5, 1.0), printed);
	ROUGHNESS = clamp(o.g * smooth_paint * mix(1.0, 0.55, wet), 0.05, 1.0);
	METALLIC = o.b;
	AO = o.r;
	AO_LIGHT_AFFECT = 0.3;
	EMISSION = (head_color * COLOR.r * head_power + tail_color * COLOR.g * tail_power) * lamps;
}
