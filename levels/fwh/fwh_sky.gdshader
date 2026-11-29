// FOINT WAREHOUSE (slice): the night over FOINT CITY, on a big dome: near-black violet overhead, the city's haze along the horizon, low cloud lit from underneath drifting across.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled, shadows_disabled;

uniform vec3 zenith : source_color = vec3(0.045, 0.04, 0.09);
uniform vec3 horizon : source_color = vec3(0.17, 0.11, 0.25);
uniform vec3 low : source_color = vec3(0.15, 0.10, 0.21);
uniform vec3 cloud_lit : source_color = vec3(0.24, 0.16, 0.32);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 v_d;

void vertex() {
	v_d = VERTEX;
}

void fragment() {
	vec3 d = normalize(v_d);
	float h = d.y;
	vec3 c = mix(horizon, zenith, smoothstep(-0.02, 0.5, h));
	c = mix(low, c, smoothstep(-0.2, 0.02, h));
	vec2 uv = d.xz / (max(h, 0.0) + 0.22) * 0.22;
	float n = texture(noise_tex, uv + vec2(TIME * 0.0022, TIME * 0.0011)).r * 0.65 + texture(noise_tex, uv * 2.7 - vec2(TIME * 0.003, 0.0)).r * 0.35;
	float k = smoothstep(0.42, 0.78, n) * smoothstep(0.0, 0.14, h);
	c = mix(c, cloud_lit * (0.55 + 0.6 * (1.0 - smoothstep(0.0, 0.6, h))), k * 0.75);
	ALBEDO = c;
}
