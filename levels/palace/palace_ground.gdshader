// The Pervert Palace site's ground (levels/palace/palace_site.gd): the lot and the floors' poured slabs, with what a working site does to them. The lot (sand_base 1; user, 2026-11-20:
// "the ground of the site still isn't sand") is the site's sand and dirt over the pier, in two tones, loose and trodden flat, with mud trodden out in blotches and banked against the
// hoarding, the lorries' tyre tracks in from the gate pressed into it, gravel spilt round its pile, damp, water standing in the tracks and the odd low spot. (It was concrete with the
// mud and the sand laid on it in patches, and read as a concrete yard.) On a slab: wet patches, pale cement laitance, the setting-out marks sprayed at the column lines. The water mirrors the night (the level's hemisphere colours and the city's haze
// at the horizon), because the game's reflections are off (core/material_look.gd) and without this a puddle is a black hole in the ground.
// UfBuild writes the UVs (metres) and the painted shade (vertex colour); the stains and masks are laid in world space.
shader_type spatial;

global uniform vec3 prog_hemi_sky;
global uniform vec3 prog_hemi_ground;

uniform sampler2D conc_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D conc_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D conc_rough : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grav_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grav_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tile = 3.0;            // metres one repeat of the concrete covers
uniform float mud = 1.0;             // the lot: mud, tracks and spill (0 on a slab)
uniform float sand_base = 0.0;       // the lot: sand and dirt under it all instead of concrete
uniform float marks = 0.0;           // a slab: laitance and the setting-out marks
uniform float wet = 1.0;
uniform float puddles = 1.0;
uniform vec4 lot = vec4(0.0);        // x0, z0, x1, z1: the hoarding's line, where the mud banks up
uniform vec4 piles[8];               // x, z, radius, kind (0 sand, 1 gravel); radius 0 = none
uniform vec4 ruts[6];                // a pair of tyre tracks along the line from (x, y) to (z, w)
uniform vec4 grid = vec4(148.0, 184.0, 6.0, 6.8);      // the column lines: first x, first z, spacing x, spacing z
uniform vec3 haze : source_color = vec3(0.12, 0.045, 0.12);
uniform float mirror = 1.0;

varying vec3 w_pos;
varying vec3 w_nor;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float seg_d(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
	return length(p - a - ab * t);
}

void fragment() {
	vec2 xz = w_pos.xz;
	vec2 uv = UV / tile;
	float up = smoothstep(0.7, 0.95, w_nor.y);
	float n1 = texture(noise_tex, xz * 0.031 + w_pos.y * 0.043).r;
	vec2 dmx = dFdx(xz / 2.4);      // (the layers' gradients, taken here in uniform control flow)
	vec2 dmy = dFdy(xz / 2.4);
	vec3 a = texture(conc_alb, uv).rgb * tint * COLOR.rgb;
	float rough = texture(conc_rough, uv).r;
	vec3 nm = texture(conc_nor, uv).rgb;
	a *= mix(0.62, 1.12, n1);
	float nb = texture(noise_tex, xz * 0.11 + vec2(0.53, 0.19)).r;
	if (sand_base > 0.0) {      // the lot's sand: loose and pale where nobody walks, trodden flat, darker and browner where they do; its grain at two scales so it never tiles
		vec3 s1 = textureGrad(sand_alb, xz / 1.7, dmx * 1.412, dmy * 1.412).rgb;
		vec3 s2 = textureGrad(sand_alb, xz / 5.3 + vec2(0.37, 0.71), dmx * 0.453, dmy * 0.453).rgb;
		vec3 sg = mix(s1, s2, 0.35);
		float trod = smoothstep(0.42, 0.68, n1 * 0.6 + nb * 0.55);
		vec3 sc = mix(vec3(0.86, 0.71, 0.52), vec3(0.6, 0.49, 0.37), trod) * mix(0.85, 1.1, nb);
		a = mix(a, sg * sc * 1.15 * COLOR.rgb, sand_base);
		nm = mix(nm, textureGrad(sand_nor, xz / 1.7, dmx * 1.412, dmy * 1.412).rgb, sand_base);
		rough = mix(rough, mix(0.95, 0.86, trod), sand_base);
	}
	float m = 0.0;
	float w = 0.0;
	float pd = 0.0;
	float n3 = 0.5;
	// everything else lies on what faces up: a slab's underside or a deck's edge is plain concrete and costs no more (from the quay the slabs' undersides fill the screen)
	if (up > 0.0) {
		float n2 = texture(noise_tex, xz * 0.23 + w_pos.y * 0.11).r;
		n3 = texture(noise_tex, xz * 0.83 + vec2(0.31, 0.77)).r;
		float rut = 0.0;
		float sand = 0.0;
		float grav = 0.0;
		if (mud > 0.0) {
			// the tyre tracks: two ruts 1.7 m apart along each line in from the gate
			for (int i = 0; i < 6; i++) {
				vec4 s = ruts[i];
				if (s.x == 0.0) {
					continue;
				}
				float d = seg_d(xz, s.xy, s.zw);
				rut = max(rut, smoothstep(0.3, 0.1, abs(d - 0.85 + (n2 - 0.5) * 0.14)) * smoothstep(0.25, 0.6, n3 * 0.5 + n1));
			}
			rut *= mud * up;
			// mud: trodden out in blotches, banked against the hoarding, thickest in the tracks
			float edge = 1.0;
			if (lot.z > lot.x) {
				edge = min(min(xz.x - lot.x, lot.z - xz.x), min(xz.y - lot.y, lot.w - xz.y));
			}
			m = smoothstep(0.6, 0.8, n1 * 0.75 + n2 * 0.35 + (1.0 - smoothstep(0.2, 2.8, edge)) * 0.45) * mud * up;
			m = max(m, rut * 0.9);
			// sand and gravel spilt round their piles
			for (int i = 0; i < 8; i++) {
				vec4 p = piles[i];
				if (p.z <= 0.0) {
					continue;
				}
				float d = length(xz - p.xy) + (n2 - 0.5) * p.z * 0.7 + (n3 - 0.5) * 0.3;
				float s = smoothstep(p.z * 1.75, p.z * 0.95, d) * up;
				if (p.w < 0.5) {
					sand = max(sand, s);
				} else {
					grav = max(grav, s);
				}
			}
			// (the layers are read only where they lie; the gradients are taken outside the branches)
			vec2 um = xz / 2.4;
			vec2 us = xz / 1.6;
			vec2 ug = xz / 1.8;
			if (m > 0.0) {
				a = mix(a, textureGrad(mud_alb, um, dmx, dmy).rgb * vec3(0.66, 0.58, 0.52), m);
				nm = mix(nm, textureGrad(mud_nor, um, dmx, dmy).rgb, m);
				rough = mix(rough, 0.8, m);
			}
			a = mix(a, a * 0.7, rut);      // (the tracks a shade darker, churned)
			if (sand > 0.0) {
				a = mix(a, textureGrad(sand_alb, us, dmx * 1.5, dmy * 1.5).rgb * vec3(0.98, 0.84, 0.66), sand);
				nm = mix(nm, textureGrad(sand_nor, us, dmx * 1.5, dmy * 1.5).rgb, sand);
				rough = mix(rough, 0.9, sand);
			}
			if (grav > 0.0) {
				a = mix(a, textureGrad(grav_alb, ug, dmx * 1.333, dmy * 1.333).rgb * 0.78, grav);
				nm = mix(nm, textureGrad(grav_nor, ug, dmx * 1.333, dmy * 1.333).rgb, grav);
				rough = mix(rough, 0.85, grav);
			}
		}
		// a slab: the trowelled cement's pale patches, and the setting-out marks sprayed at each column on the grid lines (fluorescent orange, half worn off)
		if (marks > 0.0) {
			a = mix(a, a * 1.3 + vec3(0.02), smoothstep(0.6, 0.72, n2) * marks * 0.6 * up);
			vec2 g = (xz - grid.xy) / grid.zw;
			vec2 dd = (g - round(g)) * grid.zw;      // metres from the nearest column, along x and along z
			float cx = smoothstep(0.035, 0.012, abs(abs(dd.x) - 0.6)) * step(abs(dd.y), 0.35);
			float cz = smoothstep(0.035, 0.012, abs(abs(dd.y) - 0.6)) * step(abs(dd.x), 0.35);
			float dash = smoothstep(0.02, 0.006, abs(dd.x - 0.9)) * step(0.45, fract(w_pos.z * 0.9)) * step(abs(dd.y), 2.4);
			float k = max(max(cx, cz), dash * 0.7) * marks * up * smoothstep(0.2, 0.55, n3 * 0.7 + n1 * 0.4);
			a = mix(a, vec3(0.9, 0.24, 0.04) * 0.55, k);
			rough = mix(rough, 0.7, k);
		}
		// wet: all of it a little, the low spots and the tracks under water
		w = wet * up * (0.4 + 0.6 * smoothstep(0.3, 0.72, n1));
		pd = puddles * up * smoothstep(0.6 + 0.08 * sand_base, 0.7 + 0.08 * sand_base, texture(noise_tex, xz * 0.075 + 0.37).r * 0.7 + n2 * 0.3);
		pd = max(pd, puddles * rut * smoothstep(0.35, 0.55, n2 + n3 * 0.25));
		pd *= (1.0 - sand) * (1.0 - grav * 0.7);
		a *= mix(1.0, 0.7, w);
		rough = mix(rough, rough * 0.42, w * (1.0 - m * 0.6) * (1.0 - 0.65 * sand_base));      // (wet mud stays dull: glossy, its normal map glittered; damp sand only darkens)
		a = mix(a, a * 0.35, pd);
		rough = mix(rough, 0.06, pd);
		nm = mix(nm, vec3(0.5, 0.5, 1.0), pd * 0.9);
	}
	ALBEDO = a;
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	METALLIC = 0.0;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 1.0 - m * 0.4;
	// the mirror: the night sky over the water and the wet, the city's haze along the horizon
	float k = pd + w * 0.2;
	if (k > 0.0) {
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float fres = 0.02 + 0.98 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
		vec3 env = mix(prog_hemi_ground, prog_hemi_sky, smoothstep(-0.05, 0.3, rv.y)) * 0.318;
		env += haze * pow(1.0 - abs(rv.y), 7.0) * (0.6 + 0.8 * n3);
		EMISSION = env * fres * mirror * k;
	}
}
