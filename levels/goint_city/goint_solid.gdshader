// GOINT CITY's solid surfaces: ivory stone, white enamel, warm render, gold, all one shader told apart by uniforms. Fine grain in world space (triplanar) so nothing is a flat colour up close,
// optional panel joints on the UV grid (metres), brushed streaks for metal. Polished surfaces show goint.gdshaderinc's sky; a metal's own colour tints what it shows.
// windows: rows of punched, rounded window slots on the UV grid (the towers, goint_towers.gd: Ratchet & Clank's warm-lit slots in white walls), some lit, the rest dark glass showing
// the sky. Where a window gets smaller than a few pixels it fades to the wall's average, so a far tower does not shimmer.
// Vertex colour: tint (linear) and, in alpha, the occlusion built into the shape.
shader_type spatial;

#include "res://levels/goint_city/goint.gdshaderinc"

uniform vec3 base : source_color = vec3(0.92, 0.9, 0.86);
uniform float rough = 0.4;
uniform float metal = 0.0;
uniform float f0 = 0.04;
uniform float joints = 0.0;
uniform vec2 panel = vec2(3.0, 1.4);
uniform float brushed = 0.0;
uniform float grain_amt = 0.05;
uniform float shine = 1.0;           // how much of the sky the surface shows
uniform float windows = 0.0;
uniform vec2 win_step = vec2(2.4, 3.6);   // a window every x metres along, a row every y metres up
uniform vec2 win_size = vec2(1.1, 1.7);
uniform float win_round = 0.3;
uniform vec3 win_lit : source_color = vec3(1.0, 0.84, 0.55);   // a lit room through the glass
uniform float win_lit_amt = 0.4;          // the share of windows lit
uniform vec3 win_glass : source_color = vec3(0.1, 0.2, 0.34);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// the grain is laid on along the face's main axis (one read per scale instead of three: the walls, floors and roofs here all face along an axis or close to it)
	vec3 an = abs(wnrm);
	vec2 q = an.y > max(an.x, an.z) ? wpos.xz : (an.x > an.z ? wpos.zy : wpos.xy);
	float g0 = texture(grain, q * 0.021).r;
	float g1 = texture(grain, q * 0.29).r;
	float g2 = texture(grain, q * 2.3).r;
	vec3 alb = base * COLOR.rgb * (1.0 + grain_amt * (g0 - 0.5) * 2.0 + grain_amt * 0.6 * (g2 - 0.5));
	float r = clamp(rough + (g1 - 0.5) * 0.12, 0.03, 1.0);
	float ao = COLOR.a;
	if (joints > 0.5) {
		float j = max(goint_joint(UV.x, panel.x, 0.012), goint_joint(UV.y, panel.y, 0.012));
		alb *= 1.0 - 0.22 * j;
		r = mix(r, 0.8, j);
		ao *= 1.0 - 0.3 * j;
	}
	if (brushed > 0.5) {
		float st = texture(grain, vec2(UV.x * 0.015, UV.y * 9.0)).r;
		r = clamp(rough * (0.75 + 0.5 * st), 0.03, 1.0);
	}
	vec3 rv = goint_reflect_world(VIEW, NORMAL, INV_VIEW_MATRIX);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float wmask = 0.0;
	vec3 wcol = vec3(0.0);
	if (windows > 0.5) {
		vec2 wq = UV / win_step;
		vec2 cell = floor(wq);
		vec2 f = (fract(wq) - 0.5) * win_step;          // metres from the window's middle
		vec2 hs = win_size * 0.5 - vec2(win_round);
		vec2 dd = abs(f) - hs;
		float sd = length(max(dd, 0.0)) + min(max(dd.x, dd.y), 0.0) - win_round;
		float aa = fwidth(sd) * 0.8 + 0.0005;
		float px = max(fwidth(UV.x), fwidth(UV.y));
		float far = smoothstep(win_size.x * 0.12, win_size.x * 0.45, px);      // 1: windows below a few pixels
		float area = win_size.x * win_size.y / (win_step.x * win_step.y);
		wmask = mix(1.0 - smoothstep(-aa, aa, sd), area * 0.8, far);
		float lip = (1.0 - smoothstep(-aa, aa, sd - 0.1)) - (1.0 - smoothstep(-aa, aa, sd));
		alb *= 1.0 - 0.3 * lip * (1.0 - far);        // the frame's shadow line round the opening
		float h = goint_hash(cell);
		float lit = step(h, win_lit_amt);
		vec3 room = mix(win_glass * 0.35, win_lit * (0.45 + 0.35 * fract(h * 31.7)), lit);
		room = mix(room, win_glass * 0.35 + win_lit * 0.3 * win_lit_amt, far);
		room *= mix(0.55, 1.0, smoothstep(win_size.y * 0.5, -win_size.y * 0.3, f.y) + far);   // the lintel shades the top of the room
		float wf = goint_fresnel(0.08, ndv);
		wcol = room * (1.0 - wf) + goint_sky_rough(rv, 0.05) * wf * 1.1;
	}
	alb = mix(alb, vec3(0.02), wmask);
	r = mix(r, 0.06, wmask);
	ALBEDO = alb;
	ROUGHNESS = r;
	METALLIC = metal * (1.0 - wmask);
	SPECULAR = 0.5;
	AO = ao;
	AO_LIGHT_AFFECT = 0.2;
	vec3 fr = mix(vec3(goint_fresnel(f0, ndv)), alb + (1.0 - alb) * pow(1.0 - ndv, 5.0), metal);
	vec3 env = goint_sky_rough(rv, r);
	// a metal shows the sky's light more than its blue, so gold under a blue sky still reads as gold (a polished metal here sees the city's white and gold round it as much as the sky)
	env = mix(env, vec3(dot(env, vec3(0.3, 0.5, 0.2))) * 1.1, 0.65 * metal);
	EMISSION = mix(env * fr * (1.0 - r * 0.8) * shine, wcol, wmask) * ao;
}
