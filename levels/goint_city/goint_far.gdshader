// GOINT CITY seen from afar (goint_skyline.gd): the same white banded buildings as the near ones, drawn by the shader instead of modelled. A wall is cut into floors by world height:
// the enamel band with its nose catching the light, a gold sill line, a band of glass showing the sky. No geometry per floor, so a whole district costs a few triangles.
shader_type spatial;

#include "res://levels/goint_city/goint.gdshaderinc"

uniform vec3 enamel : source_color = vec3(0.95, 0.94, 0.92);
uniform vec3 gold : source_color = vec3(1.0, 0.8, 0.45);
uniform vec3 glass : source_color = vec3(0.3, 0.45, 0.62);
uniform float floor_h = 4.0;
uniform float base_y = 6.65;      // the first band's underside (the arcade below is glass)
uniform float band_h = 1.18;      // how much of each floor is white band (the rest glass)
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float y = wpos.y - base_y;
	float f = fract(y / floor_h) * floor_h;
	float band = step(0.0, y) * (1.0 - step(band_h, f));
	float sill = step(band_h, f) * (1.0 - step(band_h + 0.12, f)) * step(0.0, y);
	float g = texture(grain, wpos.xz * 0.05 + vec2(wpos.y * 0.01)).r;
	vec3 rv = goint_reflect_world(VIEW, NORMAL, INV_VIEW_MATRIX);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 alb = mix(vec3(0.0), enamel, band);
	alb = mix(alb, gold, sill);
	ALBEDO = alb;
	ROUGHNESS = mix(0.06, 0.3, band + sill);
	METALLIC = sill;
	SPECULAR = 0.5;
	AO = COLOR.a;
	float fr = goint_fresnel(0.12, ndv);
	vec3 win = glass * (0.5 + 0.4 * g) * 0.4 + goint_sky_rough(rv, 0.1) * fr;
	EMISSION = (1.0 - band - sill) * win + goint_sky_rough(rv, 0.3) * goint_fresnel(0.05, ndv) * band * 0.6;
}
