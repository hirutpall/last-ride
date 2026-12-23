shader_type canvas_item;
// Draft 22: the round mini map: one piece of the plan's picture, turned with the camera.
uniform sampler2D plan : filter_linear, repeat_disable;
uniform vec2 at;        // his place in the picture, 0..1
uniform vec2 span;      // half of what the map shows, 0..1
uniform float yaw;
uniform float alpha = 0.85;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float c = cos(-yaw), s = sin(-yaw);
	vec2 q = vec2(p.x * c - p.y * s, p.x * s + p.y * c);
	vec2 t = at + q * span;
	vec4 m = texture(plan, t);
	if (t.x < 0.0 || t.y < 0.0 || t.x > 1.0 || t.y > 1.0) { m = vec4(0.02, 0.06, 0.09, 1.0); }
	float f = fwidth(r);
	vec3 col = mix(m.rgb, vec3(0.75, 0.66, 0.42), smoothstep(0.955 - f, 0.955, r));
	COLOR = vec4(col, (r > 0.955 ? 1.0 : alpha) * (1.0 - smoothstep(1.0 - f, 1.0, r)));
}
