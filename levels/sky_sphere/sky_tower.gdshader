// The SkySphere's towers (levels/sky_sphere/sky_city.gd): every shaft, setback, fin, crown, mast and skybridge of the district is one
// instance of a few unit meshes, all on this material. The look is Neo-Gotham as the Batman Beyond frames paint it (the palette and the
// window logic follow FOINT CITY's levels/shaders/city_facade.gdshader): near-black violet mass in two tones (the faces turned to the moon a
// step lighter), light in long strips, vertical runs and scattered dashes of cyan and blue-white, amber the odd one out. Painted light like
// the city's (unshaded), with a real response on top: wet walls and glass carry the sky by Fresnel, so a face seen along its length takes
// the horizon's pink and one looking up takes the dark. Everything is drawn in metres on the wall and filtered by the size of the pixel, so
// a floor, a window and a run of light each fade to their average as they shrink: nothing sparkles at 300 km/h.
//
// Mesh: UV on a side face = (metres along it from its middle, its half width at that height), both in unit space; UV2.x = which local axis
// the face runs along (0 x, 1 z), or 2 for a roof or an underside (UV = local x, z).
// Instance: CUSTOM = (seed, style, glow, kind): style 0 strips, 1 vertical runs, 2 dashes, 3 curtain glass, 4 monolith;
// kind 0 a shaft with windows, 1 plain structure, 2 a skybridge, 3 a light (its style then picks the colour: 0 by its seed, 0.3 cyan,
// 0.5 blue-white, 0.7 amber). COLOR = (the height its windows stop under: its tower's roof, which mass, busy: 0..1 how much more of
// it is lit than a tower's usual share, unused).
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

#include "res://levels/sky_sphere/sky_dome_sky.gdshaderinc"

uniform vec3 mass_a = vec3(0.055, 0.039, 0.094);       // display colours, as every colour here (SkyLook.paint)
uniform vec3 mass_b = vec3(0.039, 0.051, 0.11);
uniform vec3 mass_c = vec3(0.078, 0.039, 0.106);
uniform vec3 mass_lit = vec3(0.13, 0.11, 0.24);        // what the moon adds to a face turned to it
uniform vec3 win_cool = vec3(0.25, 0.8, 1.0);
uniform vec3 win_pale = vec3(0.72, 0.9, 1.0);
uniform vec3 win_warm = vec3(1.0, 0.62, 0.22);

varying vec3 w_pos;
varying vec3 w_nrm;
varying vec2 f_uv;
varying float l_y;
varying flat float f_axis;
varying flat vec4 inst;
varying flat vec4 tw;
varying flat vec3 f_size;
varying flat vec3 w_tan;      // the way a side face's metres run, in the world

const float FH = 4.2;      // floor to floor

void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mat3 turn = mat3(MODEL_MATRIX[0].xyz / s.x, MODEL_MATRIX[1].xyz / s.y, MODEL_MATRIX[2].xyz / s.z);
	w_nrm = normalize(turn * (NORMAL / s));
	f_axis = UV2.x;
	f_uv = UV2.x > 1.5 ? UV * s.xz : UV * (UV2.x < 0.5 ? s.x : s.z);
	l_y = VERTEX.y * s.y;
	f_size = s;
	vec3 run = UV2.x < 0.5 ? MODEL_MATRIX[0].xyz / s.x : MODEL_MATRIX[2].xyz / s.z;
	w_tan = UV.y > 10.0 ? vec3(w_nrm.z, 0.0, -w_nrm.x) : run;      // (a drum's facets run round it)
	inst = INSTANCE_CUSTOM;
	tw = COLOR;
}

// How much of a pixel `px` wide, centred `d` from the middle of a band of half width `w`, the band covers.
float cover(float d, float w, float px) {
	return clamp((min(d + px * 0.5, w) - max(d - px * 0.5, -w)) / px, 0.0, 1.0);
}

// A lit room seen through its glass, as a share of its light: p = (metres along the room, metres above its floor) on the glass, rd the
// view into it (x along the wall, y up, z into the building), size = (the room's width, its ceiling, its depth), h its own number.
// The back wall with a dark run of furniture along its foot, the ceiling with its light panels, the floor, the side walls.
float room(vec2 p, vec3 rd, vec3 size, float h) {
	float tz = size.z / rd.z;
	float ty = (rd.y > 0.0 ? size.y - p.y : -p.y) / (abs(rd.y) > 1e-4 ? rd.y : 1e-4);
	float tx = (rd.x > 0.0 ? size.x - p.x : -p.x) / (abs(rd.x) > 1e-4 ? rd.x : 1e-4);
	float t = min(tz, min(ty, tx));
	vec3 q = vec3(p, 0.0) + rd * t;
	float shade;
	if (t == tz) {
		shade = 0.66 * ((q.y < 1.0 && fract(q.x / size.x + h) < 0.7) ? 0.42 : 1.0);
	} else if (t == ty) {
		shade = rd.y > 0.0 ? 0.5 + 0.9 * step(abs(fract(q.z / 2.6 + h) - 0.5), 0.12) * step(abs(q.x / size.x - 0.5), 0.36) : 0.26;
	} else {
		shade = 0.36 + 0.3 * q.z / size.z;
	}
	return shade;
}

void fragment() {
	vec3 to = w_pos - CAMERA_POSITION_WORLD;
	float dist = length(to);
	vec3 V = to / dist;
	vec3 n = normalize(w_nrm);
	float u = f_uv.x;
	float y = w_pos.y;
	float du = max(fwidth(u), 0.0004);
	float dy = max(fwidth(y), 0.0004);
	float dl = max(fwidth(l_y), 0.0004);
	float dr = max(max(fwidth(f_uv.x), fwidth(f_uv.y)), 0.0004);
	float seed = inst.x;
	float kind = inst.w;
	float top = tw.x;
	float h1 = sk_hash11(seed * 91.7 + 1.0);
	float h2 = sk_hash11(seed * 37.3 + 5.0);
	float h3 = sk_hash11(seed * 13.9 + 9.0);
	vec3 mass = tw.y < 0.34 ? mass_a : (tw.y < 0.67 ? mass_b : mass_c);
	float cosv = max(dot(-V, n), 0.0);
	float fres = pow(1.0 - cosv, 5.0);
	float ndl = max(dot(n, moon_dir), 0.0);
	vec3 env = dome_sky_soft(reflect(V, n));
	float open_sky = mix(0.3, 1.0, smoothstep(top - 260.0, top - 10.0, y));      // deep in a canyon a face sees more towers than sky
	float near = clamp(1.0 - du * 3.0, 0.0, 1.0);                               // fine detail: within a hundred metres or so
	vec3 col;
	vec3 glow = vec3(0.0);
	if (f_axis > 1.5) {
		// ---- a roof (or the underside of a bridge)
		vec2 q = f_uv;
		vec2 hf = f_size.xz * 0.5;
		float edge = min(hf.x - abs(q.x), hf.y - abs(q.y));
		float fine = clamp(1.0 - dr * 1.5, 0.0, 1.0);
		if (n.y > 0.0) {
			vec3 roof = mass * 1.5 + mass_lit * (0.3 + 0.7 * ndl) + env * (0.02 + 0.3 * fres) * 0.5;
			// roof plant: dark blocks in a grid, back from the parapet; the parapet itself a lighter rim
			vec2 g = q / 7.5 + seed * 40.0;
			vec2 gf = fract(g);
			float blk = step(0.5, sk_hash12(floor(g))) * step(0.16, gf.x) * step(gf.x, 0.84) * step(0.2, gf.y) * step(gf.y, 0.8) * step(4.0, edge);
			roof *= 1.0 - 0.5 * blk * fine;
			roof = mix(roof, mass_lit * 1.7, cover(edge, 0.7, dr) * 0.7 * fine);
			col = roof;
			if (kind < 0.5) {
				// a line of light inside the parapet on some, a pad ring on a few
				vec3 lc = h2 > 0.8 ? win_pale : win_cool;
				glow += lc * cover(edge - 2.4, 0.2, dr) * step(0.5, max(h1, tw.z)) * 0.85;
				float pad_r = min(hf.x, hf.y) * 0.42;
				glow += win_pale * cover(length(q) - pad_r, 0.3, dr) * step(0.78, h3) * step(9.0, pad_r) * 0.7;
			}
		} else {
			col = mass * 0.55;
			if (kind > 1.5 && kind < 2.5) {
				// under a skybridge: a row of small lights along it
				float along = f_size.x > f_size.z ? q.x : q.y;
				float across = f_size.x > f_size.z ? q.y : q.x;
				float spot = 1.0 - smoothstep(0.25, 0.6, length(vec2((fract(along / 9.0) - 0.5) * 9.0, across)));
				glow += win_pale * spot * 0.8 * fine;
			}
		}
	} else if (kind > 2.5) {
		// ---- a light: a band, a ring or a sign of solid colour
		col = mass;
		vec3 by_seed = h1 > 0.9 ? win_warm : (h1 > 0.6 ? win_pale : win_cool);
		glow = (inst.y < 0.1 ? by_seed : (inst.y < 0.4 ? win_cool : (inst.y < 0.6 ? win_pale : win_warm))) * 0.86;
	} else {
		// ---- a wall
		float streak = 0.75 + 0.5 * sk_noise(vec2(u * 0.9 + seed * 50.0, y * 0.035));
		vec3 wall = mass * (0.7 + 0.3 * streak) + mass_lit * ndl * (0.55 + 0.45 * streak);
		wall += env * (0.03 + 0.97 * fres) * 0.24 * streak * open_sky;
		float half_w = f_uv.y;
		float in_m = half_w - abs(u);                         // metres in from the face's nearer corner
		float light = 0.0;      // lit glass under this pixel, 0..1
		float glass = 0.0;      // glass, lit or dark
		float tone = 0.0;       // which colour its light is
		float hot = 1.0;
		if (kind < 0.5) {
			int sty = int(inst.y * 4.999);
			float from_top = top - y;
			float body = step(8.0 + 8.0 * h2, from_top);       // the crown has no windows
			float belt_every = 70.0 + 60.0 * h3;
			float bq = fract((y + seed * 300.0) / belt_every) * belt_every;
			float belt = step(bq, 2.0 * FH);                   // a plant floor: two floors blind, a line of light on some
			float pier = 1.0 - smoothstep(1.3 - du, 1.3 + du, in_m);
			float field = body * (1.0 - belt) * (1.0 - pier);
			float fl = floor(y / FH);
			float fy = y - fl * FH;
			if (sty == 1) {
				// vertical runs: bars of light up the face, lit in long stretches
				float bay = 4.5 + 5.0 * h1;
				float bw = 0.55 + 0.6 * h2;
				float cx = (u + 400.0) / bay;
				float ci = floor(cx);
				float bx = (fract(cx) - 0.5) * bay;
				float share = mix(0.3 + 0.45 * h3, 0.9, tw.z);
				float on = step(1.0 - share, 0.7 * sk_noise1(y / (40.0 + 50.0 * h1) + ci * 7.3 + seed * 40.0) + 0.3 * sk_hash11(ci + seed * 9.0));
				float slab = cover(min(fy, FH - fy), 0.16, dy) * clamp(1.0 - dy * 2.0, 0.0, 1.0);
				float far1 = smoothstep(0.4, 1.2, du / bw);
				float far2 = smoothstep(0.35, 0.9, du / bay);
				glass = mix(cover(bx, bw, du), 2.0 * bw / bay, far1) * field;
				light = mix(glass * on * (1.0 - 0.75 * slab), share * 2.0 * bw / bay * field, far2);
				tone = sk_hash11(ci * 3.1 + seed * 17.0) * (h2 > 0.45 ? 0.96 : 0.7);
				hot = 0.7 + 0.5 * sk_hash11(ci * 5.7 + seed * 3.0);
			} else if (sty == 3) {
				// curtain glass: a whole face of big lit panes, a few of them bright
				float bay = 3.2;
				vec2 pc = vec2(floor((u + 400.0) / bay), fl);
				vec2 pf = vec2((fract((u + 400.0) / bay) - 0.5) * bay, fy - FH * 0.5);
				float pane = cover(pf.x, bay * 0.5 - 0.14, du) * cover(pf.y, FH * 0.5 - 0.3, dy);
				float ph = sk_hash12(pc + seed * 23.0);
				float far2 = max(smoothstep(0.35, 0.9, du / bay), smoothstep(0.35, 0.9, dy / FH));
				glass = pane * field;
				light = mix(glass * (0.3 + 0.7 * step(0.62, ph)), 0.5 * field, far2);
				tone = 0.75 + 0.2 * ph;
				hot = mix(0.3 + 0.6 * ph * ph, 0.5, far2);
			} else {
				// strips (0), dashes (2), a monolith's few lights (4): one band of glass a floor, lit in runs
				float sill = sty == 2 ? 1.5 : 1.1;
				float head = sty == 2 ? 2.4 : (sty == 4 ? 2.3 : 2.75);
				float run_w = sty == 2 ? 4.0 + 4.0 * h1 : 6.0 + 12.0 * h1;
				float ten = sk_hash12(vec2(floor(fl / (3.0 + 5.0 * h2)), seed * 57.0));      // a stretch of floors is asleep, half awake or blazing
				float share = ten < 0.25 ? 0.05 : (ten > 0.78 ? 0.92 : 0.25 + 0.45 * fract(ten * 9.7));
				share = sty == 2 ? 0.1 + 0.16 * h3 : (sty == 4 ? 0.035 : share);
				share = mix(share, max(share, 0.86), tw.z);
				float cell = floor((u + 400.0) / run_w + sk_hash11(fl * 3.7 + seed * 91.0) * 5.0);
				float on = step(1.0 - share, 0.6 * sk_noise1(cell * 0.45 + fl * 13.0 + seed * 7.0) + 0.4 * sk_hash12(vec2(cell, fl + seed * 31.0)));
				float band = cover(fy - (sill + head) * 0.5, (head - sill) * 0.5, dy);
				float far2 = max(smoothstep(0.35, 0.9, dy / FH), smoothstep(0.35, 0.9, du / run_w));
				glass = band * field;
				light = mix(glass * on, share * (head - sill) / FH * field, far2);
				tone = sk_hash12(vec2(cell * 1.3 + seed * 5.0, fl)) * (h3 > 0.6 ? 1.0 : 0.76);
				hot = (0.55 + 0.6 * sk_hash11(cell * 7.1 + fl)) * (ten > 0.78 ? 1.2 : 1.0);
				if (sty == 4) {
					// the monolith's signature: one slit of light down its upper floors
					float slit = cover(u - (h1 - 0.5) * half_w * 1.1, 0.55, du) * step(from_top, 110.0 + 260.0 * h3) * body;
					light = max(light, slit);
					glass = max(glass, slit);
					tone = mix(tone, 0.8, slit);
					hot = mix(hot, 1.25, slit);
				}
			}
			// near enough to see in: the room behind the glass, by where the eye is; the mullions across it
			if (near > 0.0) {
				float room_w = 5.4 + 3.6 * h3;
				float ri = floor((u + 400.0) / room_w);
				vec3 rd = vec3(dot(V, w_tan), V.y, max(dot(V, -n), 0.04));
				float inner = room(vec2((u + 400.0) - ri * room_w, fy), rd, vec3(room_w, 3.5, 5.0 + 5.0 * sk_hash11(ri + fl * 7.0)), sk_hash11(ri * 3.3 + fl));
				light *= mix(1.0, 0.25 + inner, near);
				light *= 1.0 - 0.65 * cover((fract(u / 1.8) - 0.5) * 1.8, 0.05, du) * near;
			}
			// the crown's line of light, and a plant floor's
			float crown = cover(from_top - 2.2, 0.45, dy) * step(0.45, h1) * (1.0 - pier);
			float bline = cover(bq - FH, 0.14, dy) * step(0.5, h2) * step(bq, 2.0 * FH) * (1.0 - pier) * body;
			glow += (h3 > 0.85 ? win_pale : win_cool) * (crown * 0.95 + bline * 0.6);
			// the slab's edge at every floor, catching the sky
			wall += mass_lit * 0.35 * cover(fy, 0.07, dy) * near * body;
		} else if (kind < 1.5) {
			// plain structure: a fin or a crown; a line of light up the tall thin ones
			float tall = step(18.0, f_size.y) * step(2.5, half_w) * step(half_w, 9.0) * step(0.5, h1);
			glow += win_cool * cover(u, 0.2, du) * tall * step(3.0, l_y) * step(l_y, f_size.y - 3.0) * 0.85;
		} else {
			// a skybridge: one long band of lit glass down each side, mullioned
			float band = cover(l_y - f_size.y * 0.52, f_size.y * 0.22, dl);
			glass = band;
			light = band * (0.75 + 0.25 * step(0.3, fract(u / 14.0 + seed * 9.0)));
			light *= 1.0 - 0.6 * cover((fract(u / 2.4) - 0.5) * 2.4, 0.06, du) * near;
			tone = 0.6 + 0.3 * h1;
			hot = 0.85;
		}
		// corners catch the light: a thin line down each
		wall += mass_lit * 0.7 * cover(in_m, 0.1, du) * clamp(1.0 - du * 1.2, 0.0, 1.0);
		// from close: the cladding's joints, a grain in it, the mullions in the dark glass
		float close = clamp(1.0 - du * 9.0, 0.0, 1.0);
		if (close > 0.0) {
			float joint = max(cover((fract(u / 3.6) - 0.5) * 3.6, 0.025, du), cover((fract(y / FH) - 0.5) * FH, 0.03, dy));
			wall *= 1.0 - 0.3 * joint * close;
			wall *= 1.0 - 0.14 * close * (sk_noise(vec2(u * 2.3, y * 2.3) + seed * 30.0) - 0.5);
		}
		// glass with no light behind it: darker than the wall, and the sky lies in it
		vec3 pane_c = mass * 0.45 + mass_lit * ndl * 0.2 + env * (0.05 + 0.95 * fres) * 0.62 * open_sky;
		pane_c += mass_lit * 0.4 * cover((fract(u / 1.8) - 0.5) * 1.8, 0.04, du) * close;
		col = mix(wall, pane_c, glass);
		vec3 wc = tone < 0.72 ? win_cool : (tone < 0.965 ? win_pale : win_warm);
		glow += wc * light * hot * inst.z;
	}
	// the level's haze, by distance: a far tower sinks into the sky behind it, its lights last
	float fog = haze(dist);
	vec3 behind = mix(haze_col, dome_sky_soft(V), 0.3);
	ALBEDO = to_frame(mix(col, behind, fog) + glow * (1.0 - 0.8 * fog));
}
