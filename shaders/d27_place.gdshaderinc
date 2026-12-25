// Draft 27: grey photo grain for all places (blender_real/place_tiles.py; D27Place sets the pictures). Middle = 0.5.
// pa: r plaster, g bricks (8 x 16), b concrete, a planks; pb: r stained iron, g earth, b tar, a clouds. One picture = 2 m.
uniform sampler2D pa : filter_linear_mipmap;
uniform sampler2D pb : filter_linear_mipmap;
uniform float bumps = 1.0;   // 0 on LOW

float cloud(vec2 p) { return clamp((texture(pb, p).a - 0.5) * 1.5 + 0.5, 0.0, 1.0); }

// The relief of `h` (grey) without a second picture.
vec3 relief(vec3 v, vec3 n, float h, float deep) {
	vec3 dx = dFdx(v), dy = dFdy(v);
	vec3 r1 = cross(dy, n), r2 = cross(n, dx);
	float d = dot(dx, r1);
	vec3 g = sign(d) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(d) * n - deep * g);
}
