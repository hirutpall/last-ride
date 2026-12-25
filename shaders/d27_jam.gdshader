shader_type spatial;
render_mode shadows_disabled, cull_back;
// Draft 27, step 7: the realistic vehicles of the traffic jam (TrafficJam), 30 m away behind the
// wall: the same movement as the shader in traffic_jam.gd, with the picture of the vehicle.
// kind 0: a vehicle (picture as in d27_vehicle). 1: the picture as it is (motorbike).
// 2: its rider (picture and marks as in d27_person; his shirt takes the colour of the palette).
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform int kind = 0;
uniform float wet = 0.0;
uniform float lamps = 0.0;
uniform vec3 light = vec3(1.0);
uniform vec3 trousers : source_color = vec3(0.2);
uniform float cloth = 1.75;

uniform float wave = 0.6;
uniform float wave_k = 0.03;
uniform float d_min = -60.0;
uniform vec4 palette[8];

varying flat vec3 col;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	// INSTANCE_CUSTOM: x = where it starts (m along the road), y = palette
	// index, z = average speed (m/s, signed: + = the same way as the ride),
	// w = the lane's loop length (m).
	float base = INSTANCE_CUSTOM.x;
	float v = INSTANCE_CUSTOM.z;
	float sp = abs(v);
	float ph = wave_k * base;
	float off = sign(v) * (sp * TIME - (sp / wave) * (sin(wave * TIME + ph) - sin(ph)));
	float d = d_min + mod(base + off - d_min, INSTANCE_CUSTOM.w);
	if (v < 0.0) {
		VERTEX.xz = -VERTEX.xz;  // facing back down the road
	}
	VERTEX.z -= d - base;  // further along the road = further towards -z
	int idx = clamp(int(INSTANCE_CUSTOM.y + 0.5), 0, 7);
	col = to_linear(palette[idx].rgb);
}

void fragment() {
	vec4 p = texture(picture, UV);
	vec3 c = p.rgb;
	if (kind == 0) {
		c = mix(p.rgb + col * p.a, vec3(0.45, 0.42, 0.34), step(0.5, COLOR.a));
		EMISSION = (vec3(1.0, 0.85, 0.6) * COLOR.r * 2.0 + vec3(0.8, 0.03, 0.02) * COLOR.g) * lamps;
	} else if (kind == 2) {
		float dyed = clamp(COLOR.r + COLOR.g + COLOR.b, 0.0, 1.0);
		c *= mix(vec3(0.82), (col * COLOR.r + trousers * COLOR.g + vec3(0.02) * COLOR.b) * cloth, dyed);
	}
	ALBEDO = c * light * mix(1.0, 0.8, wet);
	ROUGHNESS = mix(kind == 2 ? 0.9 : 0.5, 0.35, wet);
}
