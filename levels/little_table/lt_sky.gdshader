// THE LITTLE TABLE — THE VIOLET SHALLOWS twilight archipelago sky dome:
// deep indigo zenith -> orchid lavender mid-sky -> glowing apricot horizon,
// drifting painterly cloud ribbons, glowing crescent moon, and soft stars.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_front, fog_disabled;

uniform vec3 sun_dir = vec3(0.42, 0.34, -0.84);

void fragment() {
	vec3 dir = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	float h = dir.y;
	vec3 zenith = vec3(0.08, 0.07, 0.22);
	vec3 mid_sky = vec3(0.32, 0.24, 0.48);
	vec3 horizon = vec3(0.92, 0.56, 0.46);
	vec3 sea_haze = vec3(0.18, 0.14, 0.28);

	vec3 col;
	if (h >= 0.0) {
		float t0 = smoothstep(0.0, 0.26, h);
		float t1 = smoothstep(0.20, 0.78, h);
		col = mix(horizon, mid_sky, t0);
		col = mix(col, zenith, t1);
	} else {
		col = mix(horizon * 0.65, sea_haze, smoothstep(0.0, -0.22, h));
	}

	// Low twilight sun glow & soft disc
	vec3 sd = normalize(sun_dir);
	float sdot = max(dot(dir, sd), 0.0);
	col += vec3(0.98, 0.54, 0.32) * pow(sdot, 5.0) * 0.36;
	col += vec3(1.0, 0.80, 0.56) * pow(sdot, 72.0) * 0.75;
	col += vec3(1.0, 0.94, 0.82) * smoothstep(0.9990, 0.9996, sdot) * 1.1;

	// Painterly drifting cloud bands near the horizon
	if (h > 0.01 && h < 0.42) {
		float az = atan(dir.x, dir.z);
		float wave = sin(az * 4.0 + TIME * 0.025) * 0.03 + sin(az * 9.0 - TIME * 0.015) * 0.015;
		float band = smoothstep(0.02, 0.10, h + wave) * (1.0 - smoothstep(0.14, 0.32, h + wave));
		float tuft = smoothstep(0.2, 0.85, 0.5 + 0.5 * sin(az * 13.0 + sin(h * 22.0) * 2.0 + TIME * 0.04));
		vec3 cloud_col = mix(vec3(0.76, 0.42, 0.54), vec3(1.0, 0.72, 0.54), pow(sdot, 2.5));
		col = mix(col, cloud_col, band * tuft * 0.38);
	}

	// Giant pale crescent moon in the northern twilight sky
	vec3 moon_dir = normalize(vec3(-0.34, 0.46, 0.82));
	float mdot = dot(dir, moon_dir);
	if (mdot > 0.992) {
		vec3 rt = normalize(cross(vec3(0.0, 1.0, 0.0), moon_dir));
		vec3 up = cross(moon_dir, rt);
		vec2 p = vec2(dot(dir - moon_dir, rt), dot(dir - moon_dir, up));
		float d_main = 1.0 - smoothstep(0.046, 0.049, length(p));
		float d_cut = 1.0 - smoothstep(0.041, 0.045, length(p - vec2(0.018, 0.014)));
		float cres = clamp(d_main - d_cut, 0.0, 1.0);
		col = mix(col, vec3(0.98, 0.92, 0.82), cres * 0.88);
	}

	// Soft stars high overhead
	if (h > 0.16) {
		vec2 suv = floor(vec2(atan(dir.x, dir.z) * 42.0, asin(clamp(h, 0.0, 1.0)) * 42.0));
		float n = fract(sin(dot(suv, vec2(127.1, 311.7))) * 43758.5453);
		if (n > 0.986) {
			float tw = 0.55 + 0.45 * sin(TIME * 2.2 + n * 60.0);
			col += vec3(0.92, 0.86, 1.0) * tw * smoothstep(0.16, 0.45, h) * 0.75;
		}
	}

	ALBEDO = col;
}
