// GOINT CITY's pool water: a shallow reflecting pool over a white and GOINT-blue mosaic, brim full. Opaque: the floor is drawn in here (tiles bent by the ripples, caustics moving on them,
// turquoise with depth), the sky and the sun on top by fresnel. Ripples are two scrolling noise normals; the sun's glints are Godot's specular on a near-mirror.
shader_type spatial;

#include "res://levels/goint_city/goint.gdshaderinc"

uniform vec3 shallow : source_color = vec3(0.55, 0.88, 0.92);
uniform vec3 deep : source_color = vec3(0.1, 0.52, 0.78);
uniform vec3 tile_a : source_color = vec3(0.95, 0.96, 0.97);
uniform vec3 tile_b : source_color = vec3(0.24, 0.6, 1.0);
uniform float depth = 0.33;
uniform float tile = 0.25;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float t = TIME;
	vec2 n1 = vec2(texture(grain, p * 0.21 + vec2(t * 0.031, t * 0.017)).r, texture(grain, p * 0.21 + vec2(0.37 - t * 0.022, 0.61 + t * 0.027)).r) - 0.5;
	vec2 n2 = vec2(texture(grain, p * 0.83 + vec2(-t * 0.07, t * 0.05)).r, texture(grain, p * 0.83 + vec2(0.13 + t * 0.06, 0.29 - t * 0.04)).r) - 0.5;
	vec2 slope = n1 * 0.22 + n2 * 0.1;
	vec3 nw = normalize(vec3(-slope.x, 1.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	vec3 cam = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 rd = normalize(wpos - cam);
	// the floor, seen through the water: offset along the view by the depth (refraction squeezes it), bent by the ripples
	vec3 rr = refract(rd, nw, 0.75);
	vec2 fp = p + rr.xz / max(-rr.y, 0.2) * depth + slope * 0.08;
	vec2 tq = fp / tile;
	vec2 tc = floor(tq);
	float h = goint_hash(tc);
	float band = step(0.5, fract(fp.x * 0.08 + 0.25));
	vec3 tl = mix(tile_a, tile_b, step(0.9 - 0.3 * band, h));
	float grout = max(goint_joint(fp.x, tile, 0.02), goint_joint(fp.y, tile, 0.02));
	tl *= 1.0 - 0.25 * grout;
	float ca = texture(grain, fp * 0.55 + vec2(t * 0.05, t * 0.03)).r;
	float cb = texture(grain, fp * 0.55 + vec2(0.5 - t * 0.04, 0.2 + t * 0.045)).r;
	float caustic = pow(clamp(1.0 - abs(ca - cb) * 3.0, 0.0, 1.0), 6.0);
	float path = depth / max(-rd.y, 0.15);
	vec3 water = mix(shallow, deep, clamp(path * 0.9, 0.0, 1.0));
	vec3 floor_c = tl * water * (0.85 + 0.9 * caustic);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fr = goint_fresnel(0.02, ndv);
	vec3 rv = goint_reflect_world(VIEW, NORMAL, INV_VIEW_MATRIX);
	vec3 sky = goint_sky(rv, false);
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.04;
	SPECULAR = 0.5;
	EMISSION = floor_c * (1.0 - fr) * 0.75 + sky * fr;
}
