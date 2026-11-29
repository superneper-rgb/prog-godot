// The founder's drape (goint_statue.gd): heavy ivory silk. Soft wrapped diffuse, a sheen that rises at grazing angles along the folds, sun coming through where it is thin, and a broad
// gold-embroidered hem near the bottom. Vertex alpha darkens the folds' valleys.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://levels/goint_city/goint.gdshaderinc"

uniform vec3 silk : source_color = vec3(0.95, 0.92, 0.85);
uniform vec3 gold : source_color = vec3(1.0, 0.8, 0.45);
uniform float hem_y = 14.2;          // world height of the hem band's middle
uniform float hem_w = 1.1;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float g = texture(grain, vec2(UV.x * 0.4, wpos.y * 0.05)).r;
	float weave = texture(grain, vec2(UV.x * 9.0, wpos.y * 9.0)).r;
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 alb = silk * (0.96 + 0.06 * g);
	float hem = 1.0 - smoothstep(hem_w * 0.5, hem_w * 0.5 + fwidth(wpos.y) + 0.01, abs(wpos.y - hem_y));
	float edge = 1.0 - smoothstep(0.06, 0.06 + fwidth(wpos.y) + 0.005, abs(abs(wpos.y - hem_y) - hem_w * 0.5 - 0.22));
	float emb = max(hem * (0.75 + 0.25 * step(0.5, fract(UV.x * 1.6 + step(0.5, fract((wpos.y - hem_y) * 2.0)) * 0.5))), edge);
	alb = mix(alb, gold, emb);
	ALBEDO = alb;
	ROUGHNESS = mix(0.42 + 0.1 * weave, 0.3, emb);
	METALLIC = emb * 0.85;
	SPECULAR = 0.35;
	RIM = 0.55 * (1.0 - emb);
	RIM_TINT = 0.45;
	BACKLIGHT = vec3(0.32, 0.28, 0.2) * (1.0 - emb);
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.45;
	vec3 rv = goint_reflect_world(VIEW, NORMAL, INV_VIEW_MATRIX);
	vec3 sheen = goint_sky_rough(rv, 0.6) * pow(1.0 - ndv, 3.0) * 0.35 * (1.0 - emb);
	vec3 fr = alb * goint_fresnel(0.6, ndv);
	EMISSION = (sheen + goint_sky_rough(rv, 0.35) * fr * emb * 0.8) * COLOR.a;
}
