// GOINT CITY's glass: the ribbon windows and the shopfronts. What it shows is the sky and the city opposite (a skyline in the reflection, sunlit stone and windows), and, where you look
// straight in, rooms behind it (interior mapping: one box per room on the UV grid, walls, floor, a lit ceiling, blinds at the glass, no geometry). Thin frames every `mullion` metres.
// UV is metres along and up the glass (goint_kit.gd); TANGENT runs along it. The glass is vertical.
shader_type spatial;

#include "res://levels/goint_city/goint.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.62, 0.78, 0.95);     // the coating's colour, over what it reflects
uniform float f0 = 0.1;
uniform vec2 room = vec2(4.5, 3.6);       // a room's width along the glass and its floor-to-ceiling height
uniform float depth = 7.0;
uniform float sill = 0.6;                 // the room's floor is this far below the glass's bottom edge
uniform float mullion = 1.5;
uniform vec3 frame : source_color = vec3(0.93, 0.92, 0.88);
uniform float inside = 0.35;              // how bright the rooms are against the daylight
uniform float blinds = 1.0;
uniform float shop = 0.0;                 // 1: a shop's floor, deep, bright, no blinds
uniform vec3 accent : source_color = vec3(0.24, 0.6, 1.0);
uniform vec3 skyline : source_color = vec3(0.86, 0.83, 0.76);   // the city seen in the glass
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;
varying vec3 wnrm;
varying vec3 wtan;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wtan = normalize((MODEL_MATRIX * vec4(TANGENT.xyz, 0.0)).xyz);
}

// the sky as the glass reflects it, with the city's skyline low on the horizon all round (a band of sunlit stone and dark window rows)
vec3 glass_sky(vec3 r) {
	vec3 c = goint_sky_rough(r, 0.04);
	float az = atan(r.x, r.z);
	float h = 0.035 + 0.11 * texture(grain, vec2(az * 0.9, 0.31)).r + 0.05 * step(0.62, texture(grain, vec2(az * 3.1, 0.71)).r);
	if (r.y > 0.0 && r.y < h) {
		float rows = step(0.5, fract(r.y * 70.0));
		float lit = 0.55 + 0.45 * clamp(dot(normalize(vec3(-r.x, 0.0, -r.z)), normalize(vec3(g_sun_dir.x, 0.0, g_sun_dir.z))), 0.0, 1.0);
		vec3 b = skyline * lit * mix(1.0, 0.55, rows);
		c = mix(c, b * g_horizon * 1.9, 0.85);
	}
	return c;
}

void fragment() {
	vec3 N = normalize(wnrm);
	vec3 T = normalize(wtan - N * dot(wtan, N));
	vec3 B = cross(T, N);
	B *= sign(B.y + 0.0001);
	vec3 cam = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 rd = normalize(wpos - cam);
	// the room this pixel looks into, in its own unit box: x across, y floor to ceiling, z into the building
	vec2 q = vec2(UV.x, UV.y + sill) / room;
	vec2 cell = floor(q);
	vec2 f = fract(q);
	float h = goint_hash(cell + vec2(17.0 * floor(wpos.x * 0.01), 3.0 * floor(wpos.z * 0.01)));
	float dep = depth * (shop > 0.5 ? 1.6 : (0.8 + 0.4 * h));
	vec3 rn = vec3(dot(rd, T) / room.x, dot(rd, B) / room.y, max(dot(rd, -N), 0.02) / dep);
	vec3 ro = vec3(f, 0.0);
	float tx = (rn.x > 0.0 ? 1.0 - ro.x : -ro.x) / (abs(rn.x) < 0.0001 ? 0.0001 : rn.x);
	float ty = (rn.y > 0.0 ? 1.0 - ro.y : -ro.y) / (abs(rn.y) < 0.0001 ? 0.0001 : rn.y);
	float tz = 1.0 / rn.z;
	float t = min(tx, min(ty, tz));
	vec3 hit = ro + rn * t;
	vec3 wall = mix(vec3(0.92, 0.9, 0.86), vec3(0.78, 0.86, 0.96), step(0.7, h));
	vec3 col;
	if (t == tz) {
		col = wall * 0.8;
		// the back wall: a screen in some rooms (GOINT blue), a gold stripe in others
		float scr = step(0.25, hit.x) * step(hit.x, 0.75) * step(0.35, hit.y) * step(hit.y, 0.75) * step(0.55, fract(h * 7.3));
		col = mix(col, accent * 1.4, scr);
	} else if (t == ty) {
		col = rn.y > 0.0 ? vec3(1.0) * (0.9 + 0.6 * step(0.3, fract(hit.x * 2.0)) * step(0.3, fract(hit.z * 3.0))) : vec3(0.62, 0.5, 0.38) * (0.7 + 0.3 * hit.z);
	} else {
		col = wall * 0.7;
	}
	col *= mix(1.0, 0.55, hit.z);            // light falls off toward the back
	col *= (0.7 + 0.6 * h) * inside;
	if (shop > 0.5) {
		col = mix(col, accent * 1.6 * inside, step(0.82, hit.z) * step(0.2, hit.y) * step(hit.y, 0.6));
	}
	// blinds at the glass, let down to a different height in each room
	float bl = (1.0 - shop) * blinds * step(0.35, h);
	float down = 1.0 - (0.15 + 0.6 * fract(h * 13.7));
	if (bl > 0.5 && f.y > down) {
		col = vec3(0.95, 0.94, 0.9) * inside * (0.85 + 0.15 * step(0.5, fract(UV.y * 9.0)));
	}
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fr = goint_fresnel(f0, ndv);
	vec3 rv = goint_reflect_world(VIEW, NORMAL, INV_VIEW_MATRIX);
	vec3 refl = glass_sky(rv) * tint;
	float fm = goint_joint(UV.x, mullion, 0.07);
	float ao = COLOR.a;
	ALBEDO = mix(vec3(0.0), frame, fm);
	ROUGHNESS = mix(0.06, 0.4, fm);
	METALLIC = 0.0;
	SPECULAR = mix(0.5, 0.4, fm);
	AO = ao;
	EMISSION = mix(col * (1.0 - fr) + refl * fr * 1.15, vec3(0.0), fm) * ao;
}
