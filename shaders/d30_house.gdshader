shader_type spatial;
// Draft 30: the walls of the houses of Gauhati, near and far, after pictures of the real streets: old plaster from a photo, black
// streaks of rain below every floor, green-black damp at the foot, bleached patches, a darker band above the footpath on some; and by
// COLOR.a what the wall is made of: 1 painted plaster, .8 bare grey cement, .6 bricks nobody plastered, .4 tiles. Doors, windows and
// shutters (lower part of the picture `color_`) stay as they are. `photo`, `bend`: the arrays of shaders/d29_stuff (0 plaster, 1 brick).
// Pictures and numbers: scripts/draft29/d29_look.gd ([d29_look] walls_photo, rain, damp, patches, clean).
uniform sampler2D color_ : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_ : hint_normal, filter_linear_mipmap;
uniform sampler2D orm : filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2DArray photo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray bend : repeat_enable, filter_linear_mipmap;
uniform float corners = 0.35;
uniform float fine = 1.0;
uniform float patches = 1.0;
uniform float clean = 0.0;
uniform float shade = 1.0;
uniform float rain = 1.0;
uniform float damp = 1.0;
uniform float ground_floor = 4.0;
uniform float floor_ = 3.0;
varying vec3 w;
varying vec3 wn;
varying vec4 paint;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	paint = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
}

void fragment() {
	vec3 t = texture(color_, UV).rgb;
	vec3 o = texture(orm, UV).rgb;
	vec3 c = t * paint.rgb;
	float rough = o.g;
	bool wall = UV.y < 0.352 && abs(wn.y) < 0.5;
	if (wall) {
		vec2 side = normalize(vec2(-wn.z, wn.x) + vec2(1e-5));
		if (side.x + side.y < 0.0) { side = -side; }
		vec2 p = vec2(dot(w.xz, side), -w.y);
		vec4 big = texture(noise, p / vec2(23.0, 31.0) + w.xz * 0.0007);
		vec4 mid = texture(noise, p / vec2(4.7, 6.3) + 0.37);
		float drip = texture(noise, vec2(p.x / 2.9, p.y / 60.0)).g * 0.62 + texture(noise, vec2(p.x / 0.83, p.y / 23.0)).b * 0.38;      // thin, upright
		float up = w.y < ground_floor ? w.y / ground_floor : fract((w.y - ground_floor) / floor_);      // 0 the foot of a storey, 1 below the next
		float even = max(max(t.r, t.g), t.b);
		vec3 base = paint.rgb;
		float kind = paint.a;
		float age = 0.22 + 0.78 * fract(dot(floor(paint.rgb * 211.0), vec3(0.137, 0.419, 0.731)));      // each house has been painted at another time
		if (kind < 0.9) { age = max(age, 0.6); }
		float photo_ = texture(photo, vec3(p / 2.6, 0.0)).g / 0.713;
		float plaster = mix(1.0, photo_, 0.25 + 0.5 * age) * mix(1.0, texture(photo, vec3(p.yx / 9.1 + 0.2, 0.0)).g / 0.713, 0.15 + 0.35 * age);
		float wet = 1.0;
		if (kind > 0.9) {
			c = base * plaster * mix(even * 1.12, 1.0, clean);
			c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.07, 1.0, 0.9), smoothstep(0.38, 0.8, big.r) * 0.55 * age * patches);      // bleached by the sun
			float gone = smoothstep(0.70, 0.735, mid.g * 0.6 + big.a * 0.4) * step(0.45, patches);                           // paint that came off
			c = mix(c, vec3(0.36, 0.345, 0.32) * plaster, gone * 0.75 * step(0.55, age));
			float band = step(fract(dot(floor(paint.rgb * 61.0), vec3(0.37, 0.71, 0.13))), 0.4) * step(w.y, 1.05);
			c = mix(c, base * vec3(0.5, 0.36, 0.3) * plaster, band * 0.85);
		} else if (kind > 0.7) {
			c = mix(vec3(0.36, 0.35, 0.33), base, 0.18) * plaster * (0.82 + 0.36 * big.g);
			float seam = 1.0 - smoothstep(0.0, 0.022, abs(up - 0.985));      // where the frame of concrete was cast
			c *= 1.0 - 0.3 * seam;
		} else if (kind > 0.5) {
			float b = texture(photo, vec3(p / 2.0, 1.0)).g / 0.522;
			float beam = step(0.88, up);                                      // beams of concrete between the bricks
			c = mix(vec3(0.33, 0.135, 0.08) * mix(1.0, b, 0.9) * (0.8 + 0.4 * mid.r), vec3(0.34, 0.33, 0.31) * plaster, beam);
		} else {
			vec2 q = p / vec2(0.62, 0.31);
			q.x += 0.5 * mod(floor(q.y), 2.0);
			vec2 e = abs(fract(q) - 0.5);
			float far = fwidth(p.x) + fwidth(p.y);
			float joint = smoothstep(0.462, 0.485, max(e.x, e.y - 0.0 + 0.0)) * (1.0 - smoothstep(0.03, 0.12, far));
			float one = fract(sin(dot(floor(q), vec2(12.99, 78.2))) * 4375.5);
			c = base * (0.86 + 0.2 * one) * mix(1.0, plaster, 0.25) * (1.0 - 0.45 * joint);
			rough = 0.34;
			wet = 0.45;
		}
		float black = smoothstep(0.52, 0.76, drip * 0.8 + big.b * 0.3) * smoothstep(0.1, 1.0, up) * rain * wet * age;
		c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.26, 0.265, 0.25), black * 0.72);
		float foot = smoothstep(1.5, 0.0, w.y + mid.a * 1.3 - 0.4) * damp * wet * (0.4 + 0.6 * age);
		c = mix(c, c * vec3(0.42, 0.44, 0.35), foot * 0.75);
		c *= 1.0 - 0.13 * smoothstep(0.93, 1.0, up) * wet;                   // the shadow below a floor slab
		c *= mix(1.0, 0.88 + 0.26 * big.g, patches);
		if (fine > 0.5) {
			NORMAL_MAP = texture(bend, vec3(kind < 0.7 && kind > 0.5 ? p / 2.0 : p / 2.6, kind < 0.7 && kind > 0.5 ? 1.0 : 0.0)).rgb;
			NORMAL_MAP_DEPTH = kind < 0.5 ? 0.2 : 0.9;
		}
	} else if (fine > 0.5) {
		NORMAL_MAP = texture(normal_, UV).rgb;
	}
	ALBEDO = c * shade;
	AO = o.r;
	AO_LIGHT_AFFECT = corners;
	ROUGHNESS = rough;
	METALLIC = wall ? 0.0 : o.b;
}
