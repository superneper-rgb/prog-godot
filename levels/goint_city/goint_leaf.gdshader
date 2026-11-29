// GOINT CITY's clipped greenery: topiary balls, hedges, nothing allowed to grow wild. Dense small leaves in world space (triplanar noise for colour and bumps), lighter new growth on
// top where the sun reaches, deeper green inside the shape (vertex alpha), sun glowing through the leaves at the edges.
shader_type spatial;
render_mode diffuse_burley;

#include "res://levels/goint_city/goint.gdshaderinc"

uniform vec3 leaf : source_color = vec3(0.3, 0.56, 0.17);
uniform vec3 young : source_color = vec3(0.64, 0.8, 0.27);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an = abs(wnrm);
	vec2 q = an.y > max(an.x, an.z) ? wpos.xz : (an.x > an.z ? wpos.zy : wpos.xy);
	float l1 = texture(grain, q * 3.1).r;
	float l2 = texture(grain, q * 7.7).r;
	float l0 = texture(grain, q * 0.4).r;
	float clump = smoothstep(0.35, 0.75, l1 * 0.6 + l2 * 0.4);
	vec3 c = mix(leaf * 0.55, leaf, clump);
	c = mix(c, young, smoothstep(0.55, 0.95, wnrm.y) * smoothstep(0.45, 0.8, l2) * 0.7);
	c *= 0.85 + 0.3 * l0;
	// leaf bumps: the noise's slope bends the normal
	vec3 bump = vec3(l1 - 0.5, l2 - 0.5, (l1 + l2) * 0.5 - 0.5) * 0.9;
	vec3 nw = normalize(wnrm + bump);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ALBEDO = c * COLOR.rgb;
	ROUGHNESS = 0.7;
	SPECULAR = 0.35;
	BACKLIGHT = vec3(0.3, 0.42, 0.1) * clump;
	AO = mix(1.0, COLOR.a, 0.6) * (0.8 + 0.2 * clump);
	AO_LIGHT_AFFECT = 0.5;
	vec3 rv = goint_reflect_world(VIEW, NORMAL, INV_VIEW_MATRIX);
	EMISSION = goint_sky_rough(rv, 0.8) * 0.03 * clump * COLOR.a;
}
