// GOINT CITY's sky dome: the endless clear noon (goint.gdshaderinc's sky), the sun's disc, and Dyo, pale in the daylight, the same ringed body FOINT CITY sees in its night.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_front, depth_draw_never, shadows_disabled, skip_vertex_transform;

#include "res://levels/goint_city/goint.gdshaderinc"

uniform vec3 sun_disc = vec3(40.0, 36.0, 30.0);
uniform vec3 dyo_dir = vec3(0.4, 0.45, 0.8);        // toward Dyo (unit)
uniform float dyo_r = 0.03;                          // its angular radius (radians)
uniform vec3 dyo_lit = vec3(0.62, 0.7, 0.86);        // the daylit face, washed into the blue
uniform float dyo_tilt = 0.42;

varying vec3 wdir;

void vertex() {
	wdir = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz;
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	POSITION.z = POSITION.w * 0.000001;       // at the far plane (reverse Z: 0 is far): nothing is ever behind the sky
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 d = normalize(wdir);
	vec3 c = goint_sky(d, true);
	float s = dot(d, g_sun_dir);
	c += sun_disc * smoothstep(0.99988, 0.99994, s);
	// Dyo: a pale disc with its sunlit side toward the sun, and a thin ring across it, all low contrast against the blue
	vec3 ax = normalize(cross(dyo_dir, vec3(0.0, 1.0, 0.0)));
	vec3 ay = cross(ax, dyo_dir);
	vec2 q = vec2(dot(d, ax), dot(d, ay)) / dyo_r;
	float on = step(0.0, dot(d, dyo_dir));
	float rr = length(q);
	float disc = (1.0 - smoothstep(0.96, 1.0, rr)) * on;
	vec3 sp = normalize(vec3(q, sqrt(max(1.0 - rr * rr, 0.0))));
	vec3 sl = normalize(vec3(dot(g_sun_dir, ax), dot(g_sun_dir, ay), dot(g_sun_dir, dyo_dir)));
	float lit = clamp(dot(sp, sl) * 0.7 + 0.45, 0.0, 1.0);
	c = mix(c, mix(c, dyo_lit, 0.55 * lit), disc);
	float ca = cos(dyo_tilt);
	float sa = sin(dyo_tilt);
	vec2 rq = vec2(q.x * ca - q.y * sa, (q.x * sa + q.y * ca) * 4.2);
	float ring = length(rq);
	float band = smoothstep(1.45, 1.55, ring) * (1.0 - smoothstep(2.1, 2.3, ring)) * on;
	float behind = step(0.0, rq.y) * disc;
	c = mix(c, dyo_lit * 0.95, band * 0.32 * (1.0 - behind));
	ALBEDO = c;
}
