// GOINT CITY's shared sky and reflection (levels/goint_city/goint_look.gd gives every GOINT material the same values): one analytic sky, drawn by the dome and reflected by every
// surface, so a window or a polished stone shows the sky that is really above it. Colours are radiance (linear, before post_fx.gd's tone map), worked out from display colours on the CPU.

uniform vec3 g_sun_dir = vec3(0.49, 0.79, -0.37);   // toward the sun (world, unit). It never moves: GOINT is the day side of a tidally locked world.
uniform vec3 g_dusk_dir = vec3(0.0, 0.0, 1.0);      // level, toward FOINT: the night side, a violet band low on that horizon
uniform vec3 g_zenith = vec3(0.04, 0.12, 0.42);
uniform vec3 g_horizon = vec3(0.42, 0.6, 0.86);
uniform vec3 g_dusk = vec3(0.3, 0.2, 0.42);
uniform vec3 g_glow = vec3(1.0, 0.9, 0.72);
uniform vec3 g_ground = vec3(0.48, 0.44, 0.38);     // what a surface sees below the horizon: the city's pale paving in the sun

// The sky in direction d. sun: the sun's own glow (the dome); reflections leave it to Godot's specular, which the shadows can reach.
vec3 goint_sky(vec3 d, bool sun) {
	float up = max(d.y, 0.0);
	vec3 c = mix(g_horizon, g_zenith, pow(up, 0.55));
	vec2 h = normalize(d.xz + vec2(0.00001, 0.0));
	float toward = dot(h, g_dusk_dir.xz) * 0.5 + 0.5;
	float band = exp(-up * 6.0) * toward * toward * toward * toward;
	c = mix(c, g_dusk, band * 0.85);
	float s = max(dot(d, g_sun_dir), 0.0);
	float s2 = s * s;
	c += g_glow * (s2 * s2 * 0.06 + pow(s, 24.0) * (sun ? 0.3 : 0.12));
	return mix(c, g_ground, smoothstep(0.0, -0.1, d.y));
}

// The sky as a rough surface sees it: sharp at 0, a soft sky-over-ground average at 1
vec3 goint_sky_rough(vec3 d, float rough) {
	vec3 sharp = goint_sky(d, false);
	vec3 soft = mix(g_ground, mix(g_horizon, g_zenith, 0.35), smoothstep(-0.35, 0.45, d.y));
	return mix(sharp, soft, clamp(rough * 1.3, 0.0, 1.0));
}

float goint_fresnel(float f0, float ndv) {
	float m = 1.0 - clamp(ndv, 0.0, 1.0);
	float m2 = m * m;
	return f0 + (1.0 - f0) * m2 * m2 * m;
}

float goint_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// world-space reflection vector from Godot's view-space VIEW / NORMAL
vec3 goint_reflect_world(vec3 view, vec3 normal, mat4 inv_view) {
	return normalize((inv_view * vec4(reflect(-view, normal), 0.0)).xyz);
}

// A joint line across a coordinate (one every `step` units, `w` wide), antialiased: 1 on the line
float goint_joint(float x, float step, float w) {
	float f = abs(fract(x / step + 0.5) - 0.5) * step;
	float aa = fwidth(x) * 0.75 + 0.0001;
	return 1.0 - smoothstep(w * 0.5, w * 0.5 + aa, f);
}
