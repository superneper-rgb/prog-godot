// SCHLEEDTECH RANGE 09 phosphor-green CRT console screen: 90s Alien grit with scanlines and subtle flicker.
shader_type spatial;
render_mode unshaded;

uniform sampler2D screen_tex : source_color, filter_linear_mipmap;
uniform float glow = 1.35;

void fragment() {
	vec2 uv = UV;
	float scan = 0.86 + 0.14 * sin(uv.y * 240.0 + TIME * 12.0);
	float roll = 0.96 + 0.04 * sin(uv.y * 6.0 - TIME * 2.2);
	float flick = 0.97 + 0.03 * sin(TIME * 37.0);
	vec3 tex = texture(screen_tex, uv).rgb;
	ALBEDO = tex * scan * roll * flick * glow;
}
