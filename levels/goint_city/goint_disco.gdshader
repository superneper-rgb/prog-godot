// The founder's disco balls (he is a disco toad): a sphere of small mirrors in rings of latitude, each set a touch off true, turning slowly. Every mirror shows the sky or the sunlit city
// below it and throws the sun back as a hard glint; dark grout between them. Drawn on a SphereMesh centred on its node, so the facets live in the mesh's own space.
shader_type spatial;

#include "res://levels/goint_city/goint.gdshaderinc"

uniform float rows = 24.0;             // mirror rings from pole to pole
uniform float spin = 0.12;             // radians per second
uniform vec3 tint : source_color = vec3(0.93, 0.95, 1.0);

varying vec3 opos;

void vertex() {
	opos = VERTEX;
}

mat3 roty(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));
}

void fragment() {
	mat3 turn = roty(TIME * spin);
	vec3 p = turn * normalize(opos);
	float lat = asin(clamp(p.y, -1.0, 1.0));
	float v = (lat / PI + 0.5) * rows;
	float ri = floor(v);
	float latc = ((ri + 0.5) / rows - 0.5) * PI;
	float cols = max(4.0, floor(2.0 * rows * cos(latc) + 0.5));
	float u = (atan(p.x, p.z) / TAU + 0.5) * cols;
	float ci = floor(u);
	float lonc = ((ci + 0.5) / cols - 0.5) * TAU;
	vec3 fn = vec3(sin(lonc) * cos(latc), sin(latc), cos(lonc) * cos(latc));
	float h = goint_hash(vec2(ri, ci));
	fn = normalize(fn + (vec3(goint_hash(vec2(ci, ri) + 3.1), goint_hash(vec2(ri + 7.0, ci)), h) - 0.5) * 0.08);
	vec3 wn = normalize((MODEL_MATRIX * vec4(transpose(turn) * fn, 0.0)).xyz);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	// grout: the lines between mirrors, antialiased in facet units
	vec2 e = abs(fract(vec2(u, v)) - 0.5);
	vec2 w = fwidth(vec2(u, v));
	float g = max(smoothstep(0.5 - w.x * 1.5 - 0.04, 0.5 - 0.02, e.x), smoothstep(0.5 - w.y * 1.5 - 0.04, 0.5 - 0.02, e.y));
	g = mix(g, 0.1, smoothstep(0.12, 0.35, max(w.x, w.y)));     // mirrors smaller than a few pixels: the grout's average, not a black ball
	vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 rw = reflect(-vw, wn);
	vec3 env = goint_sky(rw, false) * tint * (0.8 + 0.35 * h);
	float glint = pow(max(dot(rw, g_sun_dir), 0.0), 900.0) * 30.0;
	ALBEDO = vec3(0.04);
	METALLIC = 1.0;
	ROUGHNESS = mix(0.06, 0.6, g);
	SPECULAR = 0.5;
	EMISSION = mix(env + g_glow * glint, vec3(0.015), g);
}
