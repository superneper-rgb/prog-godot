// GOINT CITY's ground: one shader for everything you walk on, picked by `kind`. 0 the Premium Circle's paving in rings round the statue (polar, with gold inlay rings), 1 sidewalk slabs
// (staggered rectangles on the world grid), 2 the pod roads (UV: metres along, metres across), 3 mown lawn in stripes. Polished stone shows the sky at a low angle. Vertex colour: tint, alpha the occlusion.
shader_type spatial;
render_mode cull_back;

#include "res://levels/goint_city/goint.gdshaderinc"

uniform int kind = 0;
uniform vec3 stone : source_color = vec3(0.86, 0.83, 0.76);
uniform vec3 stone_b : source_color = vec3(0.8, 0.78, 0.74);     // the second stone, mixed in by slab
uniform vec3 gold : source_color = vec3(1.0, 0.78, 0.42);
uniform vec2 center = vec2(0.0);           // kind 0: the paving's middle (the statue)
uniform float ring_w = 2.4;
uniform float slab = 2.2;
uniform vec4 inlay = vec4(28.0, 56.0, 96.0, 0.28);   // kind 0: gold rings at these radii, w wide
uniform vec2 slab_size = vec2(1.5, 0.75);  // kind 1
uniform int axis = 0;                      // kind 1: rows along x (0) or z (1)
uniform vec3 concrete : source_color = vec3(0.74, 0.73, 0.7);
uniform float lanes = 4.0;                 // kind 2
uniform float lane_w = 3.6;
uniform vec3 guide : source_color = vec3(0.25, 0.62, 1.0);
uniform float guide_glow = 1.3;
uniform vec3 grass : source_color = vec3(0.36, 0.6, 0.2);
uniform vec2 stripe_dir = vec2(1.0, 0.0);  // kind 3
uniform float stripe_w = 2.6;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float g0 = texture(grain, p * 0.031).r;
	float g1 = texture(grain, p * 0.37).r;
	float g2 = texture(grain, p * 2.9).r;
	vec3 alb = stone;
	float rough = 0.38;
	float metal = 0.0;
	float ao = COLOR.a;
	vec3 glow = vec3(0.0);
	if (kind == 0) {
		vec2 rel = p - center;
		float r = length(rel);
		float a = atan(rel.x, rel.y) / 6.2831853 + 0.5;
		float ri = floor(r / ring_w);
		float rm = (ri + 0.5) * ring_w;
		float n = max(floor(6.2831853 * rm / slab), 8.0);
		float off = goint_hash(vec2(ri, 3.1)) ;
		float seg = a * n + off;
		float si = floor(seg);
		float h = goint_hash(vec2(ri, si));
		alb = mix(stone, stone_b, step(0.62, h)) * (0.95 + 0.1 * h);
		float arc = 6.2831853 * max(r, 0.5) / n;
		float j = max(goint_joint(r, ring_w, 0.014), goint_joint(seg * arc, arc, 0.014));
		alb *= 1.0 - 0.28 * j;
		rough = mix(0.32 + 0.1 * g1, 0.75, j);
		ao *= 1.0 - 0.35 * j;
		float w = inlay.w * 0.5;
		float aa = fwidth(r) + 0.0001;
		float gi = 1.0 - smoothstep(w, w + aa, min(min(abs(r - inlay.x), abs(r - inlay.y)), abs(r - inlay.z)));
		alb = mix(alb, gold, gi);
		metal = gi * 0.45;
		rough = mix(rough, 0.32, gi);
	} else if (kind == 1) {
		vec2 q = axis == 0 ? p : p.yx;
		float row = floor(q.y / slab_size.y);
		float sx = q.x / slab_size.x + 0.5 * mod(row, 2.0);
		float h = goint_hash(vec2(floor(sx), row));
		alb = mix(stone, stone_b, step(0.55, h)) * (0.94 + 0.12 * h);
		float j = max(goint_joint(q.y, slab_size.y, 0.012), goint_joint(sx * slab_size.x, slab_size.x, 0.012));
		alb *= 1.0 - 0.3 * j;
		rough = mix(0.4 + 0.12 * g1, 0.8, j);
		ao *= 1.0 - 0.3 * j;
	} else if (kind == 2) {
		float across = UV.y;
		alb = concrete * (0.93 + 0.1 * g0 + 0.05 * g2);
		rough = 0.55 + 0.15 * g1;
		float jx = goint_joint(UV.x, 9.0, 0.02);
		alb *= 1.0 - 0.18 * jx;
		for (float l = 0.0; l < 8.0; l += 1.0) {
			if (l >= lanes) { break; }
			float c = (l + 0.5) * lane_w;
			float aa = fwidth(across) + 0.0001;
			float s = 1.0 - smoothstep(0.07, 0.07 + aa * 1.5, abs(across - c));
			alb = mix(alb, guide * 0.35, s);
			glow += guide * guide_glow * s;
			rough = mix(rough, 0.12, s);
		}
		float e0 = 1.0 - smoothstep(0.06, 0.06 + fwidth(across) + 0.0001, abs(across - 0.35));
		float e1 = 1.0 - smoothstep(0.06, 0.06 + fwidth(across) + 0.0001, abs(across - (lanes * lane_w - 0.35)));
		float eg = max(e0, e1);
		alb = mix(alb, gold, eg);
		metal = max(metal, eg);
	} else {
		vec2 sd = normalize(stripe_dir);
		float t = dot(p, sd) / stripe_w;
		float par = mod(floor(t), 2.0) * 2.0 - 1.0;
		vec3 vw = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		float facing = dot(normalize(vw.xz + vec2(0.0001)), sd);
		float shade = 1.0 + 0.11 * par * facing;
		alb = grass * shade * (0.86 + 0.22 * g1 + 0.12 * g2) * mix(0.9, 1.05, g0);
		rough = 0.9;
	}
	alb *= COLOR.rgb;
	ALBEDO = alb;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.5;
	AO = ao;
	AO_LIGHT_AFFECT = 0.25;
	vec3 r = goint_reflect_world(VIEW, NORMAL, INV_VIEW_MATRIX);
	float ndv = dot(NORMAL, VIEW);
	float f = goint_fresnel(mix(0.04, 1.0, metal), ndv);
	vec3 refl = goint_sky_rough(r, rough) * f * (1.0 - rough * 0.85) * ao;
	EMISSION = refl * mix(vec3(1.0), alb, metal) + glow;
}
