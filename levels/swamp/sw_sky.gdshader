// The swamp's night sky (levels/swamp/swamp_level.gd): a dome that follows the camera. Deep navy overhead to a violet haze at the horizon, a field of stars, two long bands of thin
// cloud lit from below by the moon, and the moon itself: big, pale and low over the north, where the wrecked ship lies. `moon_dir` points from the eye to the moon.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 moon_dir = vec3(0.25, 0.38, 0.89);
uniform vec3 zenith : source_color = vec3(0.012, 0.016, 0.045);
uniform vec3 horizon : source_color = vec3(0.12, 0.1, 0.22);
uniform vec3 haze : source_color = vec3(0.16, 0.15, 0.28);
uniform vec3 moon_col : source_color = vec3(0.86, 0.9, 1.0);
uniform float moon_size = 0.06;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 dir;

void vertex() {
	dir = normalize(VERTEX);
	// centred on the eye, pushed to the far plane
	POSITION = PROJECTION_MATRIX * vec4((VIEW_MATRIX * vec4(VERTEX + CAMERA_POSITION_WORLD, 1.0)).xyz, 1.0);
	POSITION.z = POSITION.w * 0.00001;
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void fragment() {
	vec3 d = normalize(dir);
	float up = clamp(d.y, -0.2, 1.0);
	vec3 col = mix(horizon, zenith, smoothstep(0.0, 0.55, up));
	col = mix(haze, col, smoothstep(-0.05, 0.12, up));
	vec3 md = normalize(moon_dir);
	float mc = dot(d, md);
	// the glow round the moon
	col += moon_col * 0.18 * pow(max(mc, 0.0), 24.0) + vec3(0.25, 0.24, 0.4) * 0.12 * pow(max(mc, 0.0), 4.0);
	// stars: hashed cells, thinning into the haze
	vec3 sp = d * 220.0;
	vec3 cell = floor(sp);
	float h = hash(cell);
	vec3 f = fract(sp) - 0.5;
	float star = step(0.985, h) * smoothstep(0.32, 0.0, length(f)) * smoothstep(0.05, 0.35, up);
	star *= 0.6 + 0.4 * sin(TIME * (1.0 + h * 3.0) + h * 40.0);
	col += vec3(0.75, 0.8, 1.0) * star * (1.0 - smoothstep(0.996, 0.9995, mc));
	// thin cloud bands, lit from under by the moon
	vec2 cuv = d.xz / max(d.y + 0.25, 0.1);
	float c = texture(noise_tex, cuv * 0.09 + vec2(TIME * 0.002, 0.0)).r;
	float band = smoothstep(0.55, 0.78, c) * smoothstep(0.02, 0.18, up) * (1.0 - smoothstep(0.45, 0.8, up));
	col = mix(col, vec3(0.2, 0.2, 0.34) + moon_col * 0.25 * pow(max(mc, 0.0), 6.0), band * 0.55);
	// the moon: a disc with soft grey seas on it
	float disc = smoothstep(1.0 - moon_size * moon_size * 0.5, 1.0 - moon_size * moon_size * 0.44, mc);
	vec3 side = normalize(cross(md, vec3(0.0, 1.0, 0.0)));
	vec3 upv = cross(side, md);
	vec2 mp = vec2(dot(d, side), dot(d, upv)) / moon_size;
	float seas = texture(noise_tex, mp * 0.6 + 0.2).r;
	vec3 moon = moon_col * (0.85 + 0.25 * smoothstep(0.35, 0.7, seas)) * (1.0 - 0.18 * smoothstep(0.55, 0.3, seas));
	col = mix(col, moon * 1.6, disc);
	ALBEDO = col;
}
