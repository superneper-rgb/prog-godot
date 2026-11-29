// SCHLEEDTECH RANGE 09 sky dome: golden-hour desert canyon sky. Deep cobalt zenith fading through dusty cyan into an apricot-gold horizon,
// warm terracotta canyon floor below the horizon, a bright low-afternoon sun disc, and a faint ringed Dyo silhouette in the upper sky.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_front, fog_disabled;

uniform vec3 sun_dir = vec3(0.42, 0.48, -0.77);

void fragment() {
	vec3 dir = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	float h = dir.y;
	vec3 zenith = vec3(0.08, 0.16, 0.34);
	vec3 mid_sky = vec3(0.28, 0.48, 0.66);
	vec3 horizon = vec3(0.95, 0.62, 0.34);
	vec3 earth = vec3(0.24, 0.11, 0.08);
	vec3 col;
	if (h >= 0.0) {
		float t0 = smoothstep(0.0, 0.24, h);
		float t1 = smoothstep(0.18, 0.78, h);
		col = mix(horizon, mid_sky, t0);
		col = mix(col, zenith, t1);
	} else {
		col = mix(horizon * 0.72, earth, smoothstep(0.0, -0.25, h));
	}
	vec3 sd = normalize(sun_dir);
	float sdot = max(dot(dir, sd), 0.0);
	col += vec3(1.0, 0.70, 0.36) * pow(sdot, 6.0) * 0.32;
	col += vec3(1.0, 0.88, 0.68) * pow(sdot, 96.0) * 0.85;
	col += vec3(1.0, 0.96, 0.88) * smoothstep(0.9992, 0.9997, sdot) * 1.4;

	// Faint ringed body Dyo high in the northeastern sky so it connects to the same planet as FOINT & GOINT
	vec3 dyo_dir = normalize(vec3(-0.48, 0.56, 0.67));
	float dyo_dot = dot(dir, dyo_dir);
	if (dyo_dot > 0.985) {
		vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), dyo_dir));
		vec3 up = cross(dyo_dir, right);
		vec2 p = vec2(dot(dir - dyo_dir, right), dot(dir - dyo_dir, up));
		float r = length(p);
		float disc = 1.0 - smoothstep(0.042, 0.045, r);
		vec2 rp = vec2(p.x * 0.82 + p.y * 0.57, (p.y * 0.82 - p.x * 0.57) * 3.1);
		float rr = length(rp);
		float ring = smoothstep(0.056, 0.060, rr) * (1.0 - smoothstep(0.082, 0.086, rr));
		vec3 dyo_col = mix(col, vec3(0.54, 0.44, 0.48), disc * 0.42);
		dyo_col = mix(dyo_col, vec3(0.76, 0.64, 0.58), ring * 0.28 * (1.0 - disc * 0.6));
		col = dyo_col;
	}
	ALBEDO = col;
}
