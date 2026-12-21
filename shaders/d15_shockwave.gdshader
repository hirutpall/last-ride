// Draft 15: the Level 2 shockwave ring (d15_power_l2.gd _ring). The ring
// shows the scene behind it BLURRED (a blurrier mip of the screen) and bent
// outward a little, with a faint tint; `fade` goes 1 -> 0 as it grows.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float fade = 1.0;
uniform float blur = 3.0;
uniform float bend = 0.03;
uniform vec4 tint : source_color = vec4(1.0, 0.95, 0.85, 0.15);

void fragment() {
	// Thickest (most blur, most bend) in the middle of the ring's tube.
	float edge = abs(dot(NORMAL, VIEW));
	vec2 uv = SCREEN_UV + NORMAL.xy * bend * fade;
	vec3 col = textureLod(screen_tex, uv, blur * fade).rgb;
	ALBEDO = mix(col, tint.rgb, tint.a * fade);
	ALPHA = fade * smoothstep(0.0, 0.5, edge);
}
