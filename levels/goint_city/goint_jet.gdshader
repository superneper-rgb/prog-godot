// A fountain jet in GOINT CITY's pool: a clear arc of water, streaks running along it (UV.x is metres along the arc), brighter at its edges where you see through more water, broken
// into spray toward the end. Drawn after the opaque world, never writing depth.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

#include "res://levels/goint_city/goint.gdshaderinc"

uniform float speed = 4.0;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

void fragment() {
	float s1 = texture(grain, vec2(UV.x * 0.35 - TIME * speed * 0.35, UV.y * 0.5)).r;
	float s2 = texture(grain, vec2(UV.x * 1.3 - TIME * speed * 1.1, UV.y * 1.7 + 0.3)).r;
	float ndv = abs(dot(NORMAL, VIEW));
	float edge = pow(1.0 - ndv, 1.5);
	float end = smoothstep(0.75, 1.0, UV.y);       // UV.y: 0 at the nozzle, 1 where it lands
	float a = (0.18 + 0.55 * edge + 0.35 * s2) * (1.0 - end * smoothstep(0.35, 0.75, s1));
	vec3 rv = goint_reflect_world(VIEW, NORMAL, INV_VIEW_MATRIX);
	ALBEDO = vec3(0.82, 0.92, 1.0);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	EMISSION = goint_sky(rv, false) * (0.25 + 0.5 * edge) + vec3(0.12, 0.16, 0.2) * s2;
	ALPHA = clamp(a, 0.0, 0.9);
}
