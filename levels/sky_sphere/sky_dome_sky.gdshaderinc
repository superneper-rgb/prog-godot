// The SkySphere's night, shared by the dome (sky_shell.gdshader) and by everything that carries it in a reflection (sky_tower.gdshader):
// the Neo-Gotham sky of the Batman Beyond frames (F:/prog-godot-cache/neo_gotham_references.zip): pink-lavender at the horizon, magenta-violet
// above it, deep violet overhead, thin cloud bands across it and a big pale moon in its own haze.
// Every colour here is a DISPLAY colour (what the frame shows, as picked off the references; levels/sky_sphere/sky_look.gd holds them), and
// the shaders that include this paint in display colours too, like a background painter: they mix, light and haze what is on screen, then
// hand the frame its radiance with to_frame(). Mixing radiance instead, a thin lit window or a far dark tower against the bright horizon
// comes out far brighter than its share of the pixel (the tone map lifts small values most).
#include "res://levels/shaders/common.gdshaderinc"

uniform vec3 sky_zen = vec3(0.06, 0.02, 0.16);
uniform vec3 sky_mid = vec3(0.25, 0.07, 0.37);
uniform vec3 sky_hor = vec3(0.64, 0.28, 0.7);
uniform vec3 sky_low = vec3(0.2, 0.08, 0.3);         // under the horizon: the megacity far below, in its own haze
uniform vec3 moon_col = vec3(0.93, 0.9, 1.0);
uniform vec3 moon_halo = vec3(0.34, 0.22, 0.42);
uniform vec3 moon_dir = vec3(-0.78, 0.37, 0.5);
uniform float moon_cos = 0.9952;                     // cosine of its radius in the sky (5.6 degrees: as big as the references paint it)
uniform vec3 haze_col = vec3(0.17, 0.115, 0.33);       // the level's fog, as three.js would mix it: by distance, on the display value
uniform float haze_near = 60.0;
uniform float haze_far = 2400.0;

// The display colour as the radiance this level's tone map shows as it.
vec3 to_frame(vec3 display) {
	return display_to_radiance(display);
}

// How much of the level's haze lies over something `dist` away.
float haze(float dist) {
	return clamp((dist - haze_near) / (haze_far - haze_near), 0.0, 1.0);
}

float sk_hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float sk_hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float sk_hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

float sk_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(sk_hash12(i), sk_hash12(i + vec2(1.0, 0.0)), u.x), mix(sk_hash12(i + vec2(0.0, 1.0)), sk_hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

float sk_noise1(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(sk_hash11(i), sk_hash11(i + 1.0), f * f * (3.0 - 2.0 * f));
}

// The sky's own gradient in direction d, with the moon's haze but nothing sharp: what a wet wall or a pane of glass carries.
vec3 dome_sky_soft(vec3 d) {
	float y = d.y;
	vec3 c = mix(sky_hor, sky_mid, smoothstep(0.0, 0.24, y));
	c = mix(c, sky_zen, smoothstep(0.16, 0.8, y));
	c = mix(c, sky_low, smoothstep(0.02, -0.22, y));
	float m = max(dot(d, moon_dir), 0.0);
	c += moon_halo * (0.5 * pow(m, 24.0) + 0.8 * pow(m, 180.0));
	return c;
}

// The whole sky, as the dome shows it: the gradient, the cloud bands, the moon.
vec3 dome_sky(vec3 d) {
	float y = d.y;
	float az = atan(d.x, d.z);
	vec3 c = mix(sky_hor, sky_mid, smoothstep(0.0, 0.24, y));
	c = mix(c, sky_zen, smoothstep(0.16, 0.8, y));
	// cloud bands: long thin streaks lying level, dark ones low in the sky and pale ones catching the light above them
	float m = max(dot(d, moon_dir), 0.0);
	float band = 0.0;
	if (y > -0.02 && y < 0.75) {
		float lay = sk_noise(vec2(az * 1.7 + 3.0, y * 30.0)) * 0.6 + sk_noise(vec2(az * 4.3 - 1.0, y * 64.0 + 5.0)) * 0.4;
		float lay2 = sk_noise(vec2(az * 1.3 - 7.0, y * 22.0 + 9.0));
		float span = smoothstep(-0.02, 0.08, y) * (1.0 - smoothstep(0.4, 0.75, y));
		band = smoothstep(0.5, 0.74, lay) * span;
		float pale = smoothstep(0.58, 0.8, lay2) * span;
		c *= 1.0 - 0.4 * band;
		c += sky_hor * 0.16 * pale * (1.0 - band);
		c += moon_halo * band * 0.5 * pow(m, 6.0);
	}
	// the moon: a pale disc, its seas faint, a tight halo and a wide one
	c += moon_halo * (0.5 * pow(m, 24.0) + 1.0 * pow(m, 220.0));
	if (m > moon_cos - 0.001) {
		float edge = smoothstep(moon_cos - 0.00035, moon_cos + 0.00025, m);
		vec3 mx = normalize(cross(moon_dir, vec3(0.0, 1.0, 0.0)));
		vec3 my = cross(mx, moon_dir);
		vec2 mp = vec2(dot(d, mx), dot(d, my)) / sqrt(1.0 - moon_cos * moon_cos);
		float seas = sk_noise(mp * 2.3 + 7.0) * 0.6 + sk_noise(mp * 5.1 + 2.0) * 0.4;
		vec3 disc = moon_col * (0.86 + 0.14 * sqrt(max(1.0 - dot(mp, mp), 0.0))) * (1.0 - 0.17 * smoothstep(0.45, 0.7, seas));
		c = mix(c, disc, edge * (1.0 - 0.6 * band));
	}
	c = mix(c, sky_low, smoothstep(0.02, -0.22, y));
	return c;
}
