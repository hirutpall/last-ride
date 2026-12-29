shader_type spatial;
// Draft 42: balconies, ledges, piers, rooms and tanks of the houses round the rooftops (D42Roofs): unit boxes in one mesh, each with its
// own colour. Alpha 0: it glows (red lamps on masts). `street`: height of the street in the frame of the world, its light on the walls.
uniform sampler2D plaster_a : repeat_enable, filter_linear_mipmap;
uniform float street = 0.0;
uniform float glow = 0.0;
varying vec3 at;
varying vec3 nrm;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = abs(nrm.y) > 0.5 ? at.xz : vec2(at.x + at.z, at.y);
	vec3 c = COLOR.rgb * texture(plaster_a, uv / 4.0).r * 1.06;
	c *= nrm.y < -0.5 ? 0.55 : 1.0;
	ALBEDO = c;
	ROUGHNESS = 0.88;
	float lamp = step(0.4, COLOR.a) * (1.0 - COLOR.a) * 2.0;      // (alpha 0.5 .. 1: a lamp on that balcony, under that roof)
	EMISSION = c * vec3(1.0, 0.66, 0.34) * (glow * exp(-max(at.y - street, 0.0) / 9.0) + lamp) + COLOR.rgb * (1.0 - step(0.4, COLOR.a)) * 2.5;
}
