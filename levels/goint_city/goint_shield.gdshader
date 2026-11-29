// GOINT Life Assurance's energy shield, the canon blue (Schleed's are orange and stronger): a see-through dome of light, brightest at its rim, a hex lattice drifting up it and a slow
// pulse. Added on top of what is behind it; writes no depth.
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

#include "res://levels/goint_city/goint.gdshaderinc"

uniform vec3 color : source_color = vec3(0.24, 0.6, 1.0);
uniform float energy = 1.6;

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

// distance to the nearest hex cell edge (0 on an edge)
float hex_edge(vec2 p) {
	const vec2 s = vec2(1.0, 1.7320508);
	vec4 hc = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - hc.xy * s, p - (hc.zw + 0.5) * s);
	vec2 q = dot(h.xy, h.xy) < dot(h.zw, h.zw) ? h.xy : h.zw;
	q = abs(q);
	return 0.5 - max(dot(q, s * 0.5), q.x);
}

void fragment() {
	float ndv = abs(dot(NORMAL, VIEW));
	float rim = pow(1.0 - ndv, 2.2);
	float ang = atan(lpos.x, lpos.z);
	vec2 hp = vec2(ang * 3.2, lpos.y * 2.6 - TIME * 0.35);
	float e = hex_edge(hp);
	float lines = 1.0 - smoothstep(0.0, 0.06 + fwidth(e), e);
	float pulse = 0.75 + 0.25 * sin(TIME * 2.1 - lpos.y * 2.5);
	float a = (0.05 + rim * 0.75 + lines * 0.25 * (0.4 + rim)) * pulse;
	ALBEDO = color * energy * a;
}
