// The Overcurrent's deck, walls and edges (levels/sky_sphere/sky_course.gd) in Neo-Gotham's night (user, 2026-11-21: the rusted, sodium-lit
// deck was "ugly looking nothing neo goth about it"): wet near-black violet asphalt that carries the magenta sky and the moon, pale edge
// lines and a broken centre line, light studs down both edges that streak at speed, dark composite barriers with a broken strip of light
// along the top (cyan-white; red where the road is dangerous; magenta on a magnetic deck), the lamps' pools every 38 m (sky_set_pieces.gd
// stands the poles at the same places), and on a magnetic deck chevrons of current running the way the craft go.
// Everything a driver judges speed by is here on purpose: the studs, the broken strip, the centre dashes, the pools, the joints in a tunnel.
// UV: x metres across from the right edge, y metres along. UV2: x the surface kind (0 deck, 1 wall face, 2 wall top, 3 side, 4 underside,
// 5 open-edge lip, 6 a tunnel's wall, 7 a tunnel's roof), y the sector (0 open road, 1 catwalk grating, 2 painted hazard zone, 3 poured
// slabs (the Ribs), 4 inside a tunnel). COLOR: r 0.5+ magnetic / 0.25 branch, g 0..1 across, b the strip's width / 20.
// A tunnel has a rib of light every 8 m, up both walls and across the roof: at 300 km/h ten of them go by a second.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

#include "res://levels/sky_sphere/sky_dome_sky.gdshaderinc"

uniform sampler2D plate_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plate_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plate_rough : hint_roughness_g, filter_linear_mipmap, repeat_enable;
uniform sampler2D asphalt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D concrete_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D concrete_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 sodium = vec3(0.8, 0.74, 1.0);          // the road lamps (the name is the old floodlights')
uniform vec3 deck_col = vec3(0.026, 0.022, 0.048);
uniform vec3 wall_col = vec3(0.04, 0.03, 0.075);
uniform vec3 line_col = vec3(0.72, 0.9, 1.0);
uniform vec3 strip_col = vec3(0.25, 0.8, 1.0);
uniform vec3 danger_col = vec3(1.0, 0.16, 0.1);
uniform vec3 mag_col = vec3(0.95, 0.2, 0.9);

varying flat float kind;
varying flat float sector;
varying vec4 tint;
varying vec3 world_n;
varying vec3 world_p;

float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(123.2, 71.9))) * 41633.19);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.13 + 7.1) * 0.3 + noise(p * 4.7 + 3.3) * 0.15;
}

void vertex() {
	kind = UV2.x;
	sector = UV2.y;
	tint = COLOR;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// the lamps' pools: a pole every 38 m, alternating sides, light falling across the deck from it
float pools(float along, float across, float width) {
	float k = floor((along - 19.0) / 38.0 + 0.5);
	float pole_at = k * 38.0 + 19.0;
	float side = mod(k, 2.0) < 1.0 ? width : 0.0;
	vec2 d = vec2(along - pole_at, (across - side) * 0.8);
	return exp(-dot(d, d) / 150.0);
}

// a strip of light broken into 7 m lengths with a gap between: what the eye counts at speed
float broken(float along, float len, float gap) {
	float f = fract(along / len) * len;
	return smoothstep(0.0, 0.12, f) * (1.0 - smoothstep(len - gap, len - gap + 0.12, f));
}

void fragment() {
	float across = UV.x;
	float along = UV.y;
	float width = max(tint.b * 20.0, 0.01);
	float x01 = tint.g;
	float magnetic = step(0.4, tint.r);
	float hazard = step(1.5, sector) * step(sector, 2.5);
	float slabs = step(2.5, sector);
	float tunnel = step(3.5, sector);
	float rib = 1.0 - smoothstep(0.1, 0.22, abs(fract(along / 8.0) - 0.5) * 8.0);      // the tunnel's ribs of light
	float grime = fbm(vec2(across * 0.35, along * 0.05));
	float pool = pools(along, across, width) * (1.0 - tunnel);
	vec3 strip = mix(mix(strip_col, danger_col, hazard), mag_col, magnetic);
	vec3 col;
	float rough = 0.6;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	float wet = 0.0;
	float mirror = 0.0;      // how much of the sky the surface carries
	if (kind < 0.5) {
		// ---- the deck
		vec2 tuv = vec2(across, along) / 5.0;
		float grain = dot(texture(asphalt_tex, tuv).rgb, vec3(0.333));
		col = deck_col * (0.55 + 0.9 * grain) * (0.75 + 0.5 * grime);
		NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(plate_normal, tuv * 0.8).rgb, 0.35);
		// standing water where the deck dips, and long wet tracks down the lines craft take
		float puddle = smoothstep(0.52, 0.68, fbm(vec2(across * 0.16, along * 0.045) + 3.7));
		float track = smoothstep(0.55, 0.9, noise(vec2(across * 0.9, along * 0.01)));
		wet = clamp(0.45 + 0.55 * max(puddle, track * 0.6), 0.0, 1.0);
		rough = mix(0.5, 0.07, puddle) * mix(1.0, 0.7, track);
		col *= mix(1.0, 0.6, puddle);
		mirror = 0.1 + 0.9 * max(puddle, track * 0.45);      // (the dry deck stays near black; the water is what shines)
		float d_edge = min(across, width - across);
		// paint: pale edge lines and a broken centre line, worn
		float chip = 0.55 + 0.45 * smoothstep(0.3, 0.6, noise(vec2(across * 3.0, along * 0.7)));
		float edge_line = 1.0 - smoothstep(0.11, 0.17, abs(d_edge - 0.75));
		float centre = (1.0 - smoothstep(0.08, 0.13, abs(across - width * 0.5))) * step(fract(along / 9.0), 0.36);
		float paint = max(edge_line, centre * (1.0 - hazard)) * chip;
		col = mix(col, line_col * 0.5, paint * 0.8);
		emit += line_col * paint * 0.16;
		if (hazard > 0.5) {
			// a painted hazard zone: red chevrons down both edges
			float near_edge = 1.0 - smoothstep(1.5, 1.9, d_edge);
			float chev = step(0.5, fract((along + d_edge * 0.8) / 2.4));
			col = mix(col, mix(vec3(0.012), danger_col * 0.5, chev), 0.75 * chip * near_edge * step(1.0, d_edge));
			emit += danger_col * chev * near_edge * step(1.0, d_edge) * 0.1;
		} else if (sector > 0.5 && sector < 1.5) {
			// catwalk grating: steel bars over the void
			vec2 g = fract(vec2(across * 2.4, along * 6.0));
			float bar = clamp(step(g.x, 0.22) + step(g.y, 0.3), 0.0, 1.0);
			col = mix(vec3(0.002), deck_col * 2.2 * (0.6 + 0.6 * grain), bar);
			rough = 0.35;
			metal = 0.7;
			wet *= bar;
			mirror *= bar;
		} else if (slabs > 0.5) {
			// poured slabs: a joint every 8 m, the thump the eye feels
			float joint = 1.0 - smoothstep(0.03, 0.09, abs(fract(along / 8.0 + 0.5) - 0.5));
			col *= 1.0 - joint * 0.65;
			rough = max(rough, joint * 0.8);
		}
		if (tunnel > 0.5) {
			// under a roof: no sky on the water, each rib's light lying across the wet floor instead
			col *= 0.7;
			mirror *= 0.12;
			float under = exp(-abs(fract(along / 8.0) - 0.5) * 8.0 * 0.9);
			emit += strip_col * under * (0.035 + 0.11 * wet);
		}
		if (magnetic > 0.5) {
			// a magnetic deck: chevrons of current running the way the craft go, brighter toward the middle
			float v = abs(across - width * 0.5) / (width * 0.5);
			float run = fract((along - v * 5.0) / 9.0 - TIME * 2.6);
			float chev = smoothstep(0.0, 0.025, run) * (1.0 - smoothstep(0.035, 0.3, run));      // a thin bright front and a tail (thick bars strobed)
			float rail = 1.0 - smoothstep(0.86, 0.97, v);
			col = mix(col, vec3(0.012, 0.008, 0.024), 0.5);
			emit += mag_col * chev * rail * (0.5 + 0.5 * (1.0 - v)) * 0.8;
			emit += mix(mag_col, line_col, 0.5) * (1.0 - smoothstep(0.0, 0.05, abs(v - 0.9))) * 1.0;
		}
		// light studs down both edges, 6 m apart, a few dead: they streak at speed
		float sy = (fract(along / 6.0) - 0.5) * 6.0;
		float stud = 1.0 - smoothstep(0.1, 0.2, length(vec2(sy * 0.45, d_edge - 0.32)));
		float alive = step(0.12, hash12(vec2(floor(along / 6.0), step(across, width * 0.5))));
		emit += strip * stud * alive * 2.6;
		// the wall's strip of light lying on the wet deck beside it
		emit += strip * exp(-d_edge * 0.55) * wet * 0.085 * (1.0 - step(4.5, kind));
		// the lamps' pools
		emit += sodium * pool * (0.022 + 0.03 * grain) + sodium * pool * pool * mirror * 0.07;
	} else if (kind < 2.5) {
		// ---- the barrier: dark composite panels, a seam every 4 m, the strip of light along the top of the inner face
		vec2 cuv = vec2(along / 3.0, (kind < 1.5 ? x01 : across) * 0.5);
		float grain = dot(texture(concrete_tex, cuv).rgb, vec3(0.333));
		col = wall_col * (0.6 + 0.8 * grain) * (0.7 + 0.5 * grime);
		NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(concrete_normal, cuv).rgb, 0.5);
		rough = 0.42;
		metal = 0.25;
		float seam = 1.0 - smoothstep(0.02, 0.05, abs(fract(along / 4.0) - 0.5) * 4.0);
		col *= 1.0 - seam * 0.6;
		float lit = broken(along, 7.0, 0.9);
		if (kind < 1.5) {
			col *= mix(0.45, 1.0, smoothstep(0.0, 0.5, x01));
			float band = 1.0 - smoothstep(0.045, 0.075, abs(x01 - 0.84));
			emit += strip * band * lit * 2.4;
			emit += strip * exp(-abs(x01 - 0.84) * 9.0) * lit * 0.1;
			// a red reflector low on the face every 12 m, and now and then a block of the race's own amber
			float refl = 1.0 - smoothstep(0.1, 0.16, length(vec2((fract(along / 12.0) - 0.5) * 12.0 * 0.5, (x01 - 0.3) * 1.2)));
			emit += danger_col * refl * 0.9;
			float block = floor(along / 28.0);
			float sign_on = step(0.86, hash12(vec2(block, sector + 3.0)));
			float sgn = step(0.2, fract(along / 28.0)) * step(fract(along / 28.0), 0.42) * step(0.2, x01) * step(x01, 0.66);
			emit += vec3(1.0, 0.62, 0.22) * sgn * sign_on * 0.5 * (0.7 + 0.3 * step(0.5, fract(along / 0.9)));
		} else {
			emit += strip * lit * 0.22 * (1.0 - smoothstep(0.0, 0.25, across));
		}
		emit += sodium * pool * (0.02 + 0.02 * grain);
		mirror = 0.3;
	} else if (kind < 4.5) {
		// ---- sides and underside: dark structure, ribs every 4 m, the odd service light (seen from the leg of road below)
		float grain = dot(texture(rust_tex, vec2(along / 4.0, across / 4.0)).rgb, vec3(0.333));
		col = wall_col * (0.45 + 0.7 * grain);
		rough = 0.55;
		metal = 0.4;
		if (kind > 3.5) {
			float rib = step(0.84, fract(along / 4.0));
			col *= 0.55 + rib * 0.6;
			float lamp_cell = floor(along / 16.0);
			float lamp = (1.0 - smoothstep(0.12, 0.3, length(vec2((fract(along / 16.0) - 0.5) * 16.0, across - width * (0.25 + 0.5 * hash12(vec2(lamp_cell, 2.0)))))));
			emit += mix(strip_col, danger_col, step(0.7, hash12(vec2(lamp_cell, 9.0)))) * lamp * step(0.35, hash12(vec2(lamp_cell, 5.0))) * 2.0;
		}
	} else if (kind < 5.5) {
		// ---- an open edge's lip: a red strip of light and chevrons, so the drop reads at speed
		float stripe = step(0.5, fract(along / 1.5));
		col = mix(vec3(0.012), danger_col * 0.45, stripe) * (0.6 + 0.4 * grime);
		emit += danger_col * broken(along, 4.0, 1.0) * 1.3;
		rough = 0.5;
	} else if (kind < 6.5) {
		// ---- a tunnel's wall: dark panels, a rail of light at shoulder height, a rib of light every 8 m
		float h = x01 * width;
		float grain = dot(texture(concrete_tex, vec2(along / 3.0, h / 3.0)).rgb, vec3(0.333));
		col = wall_col * (0.5 + 0.7 * grain);
		float seam = 1.0 - smoothstep(0.02, 0.05, abs(fract(along / 4.0) - 0.5) * 4.0);
		col *= 1.0 - seam * 0.55;
		col *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.06, abs(h - 3.6)));
		rough = 0.38;
		metal = 0.3;
		float rail = 1.0 - smoothstep(0.05, 0.09, abs(h - 2.3));
		emit += strip_col * rail * broken(along, 8.0, 1.2) * 1.5;
		emit += line_col * rib * 2.6;
		emit += strip_col * exp(-abs(fract(along / 8.0) - 0.5) * 8.0 * 1.2) * 0.07;
		mirror = 0.0;
	} else {
		// ---- a tunnel's roof: dark, the ribs crossing it, a thin line down the middle
		col = wall_col * 0.5;
		rough = 0.5;
		emit += line_col * rib * 2.6;
		emit += strip_col * (1.0 - smoothstep(0.08, 0.14, abs(across - width * 0.5))) * broken(along, 8.0, 3.0) * 0.9;
		emit += strip_col * exp(-abs(fract(along / 8.0) - 0.5) * 8.0 * 1.2) * 0.05;
		mirror = 0.0;
	}
	// the wet deck and the gloss of the barriers carry the sky: a painted reflection of the dome, strongest at a glancing angle
	vec3 view_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n_w = normalize(world_n + vec3(noise(world_p.xz * 0.7) - 0.5, 0.0, noise(world_p.zx * 0.7 + 9.0) - 0.5) * 0.05);
	if (!FRONT_FACING) {
		n_w = -n_w;
	}
	float ndv = clamp(dot(n_w, view_w), 0.0, 1.0);
	float fres = 0.03 + 0.97 * pow(1.0 - ndv, 4.0);
	emit += to_frame(dome_sky_soft(reflect(-view_w, n_w))) * fres * mirror * 0.5;
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.6;
	EMISSION = emit;
}
