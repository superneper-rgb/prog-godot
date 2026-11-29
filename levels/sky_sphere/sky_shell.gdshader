// The SkySphere's skin from inside (sky_venue.gd), 760 m in radius: a glass dome over a tower district of Neo-Gotham (user, 2026-11-21: the
// derelict rust shell had "nothing neo goth about it"). Above the rim it is glazing in a geodesic lattice: the night is seen through it (the
// sky and moon of sky_dome_sky.gdshaderinc, the megacity beyond the glass as ranks of far towers along the horizon and a carpet of lights
// below it), with the lattice black against it. Below the rim it is the hull: tier on tier of decks with long strip windows, buttresses
// between them, dark plate at the bottom. The sky is at infinity (it moves with nothing); the lattice and the hull are on the skin, so
// they slide against it as the craft moves, and they take the level's haze by their real distance. (2026-11-18: rusted plate with torn panels.)
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;

#include "res://levels/sky_sphere/sky_dome_sky.gdshaderinc"

uniform float radius = 760.0;
uniform float rim = -0.06;                             // the hull's rim as a height on the unit sphere: glass above
uniform vec3 mass = vec3(0.055, 0.039, 0.094);         // the structure's dark (a display colour, as every colour here: SkyLook.paint)
uniform vec3 mass_lit = vec3(0.13, 0.11, 0.24);        // ... where the sky's light lies on it
uniform vec3 win_cool = vec3(0.25, 0.8, 1.0);
uniform vec3 win_pale = vec3(0.72, 0.9, 1.0);
uniform vec3 win_warm = vec3(1.0, 0.62, 0.22);
uniform vec3 beacon = vec3(1.0, 0.16, 0.1);

varying vec3 w_pos;
varying vec3 radial;

const float FLOOR_H = 4.2;         // the hull's decks: floor to floor
const float TIER = 10.0;           // floors to a tier (a ledge at every tenth)
const float SECTORS = 48.0;        // buttresses round the hull

void vertex() {
	radial = normalize(VERTEX);
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// How much of a pixel `px` wide, centred `d` from the middle of a bar of half width `w`, the bar covers.
float cover(float d, float w, float px) {
	return clamp((min(d + px * 0.5, w) - max(d - px * 0.5, -w)) / px, 0.0, 1.0);
}

// Metres from this point of the skin to the nearest bar of a triangle lattice with n cells round the equator; the pane it is in.
float lattice(float lon, float lat, float n, out vec3 pane) {
	float dth = TAU / n;
	float dph = TAU / 96.0 * 0.866;            // the rings keep one spacing all the way up
	float c = lat / dph;
	float a = lon / dth + 0.5 * c;
	float b = lon / dth - 0.5 * c;
	float cl = max(cos(lat), 0.04);
	float ga = sqrt(1.0 / (dth * dth * cl * cl) + 0.25 / (dph * dph));
	float da = (0.5 - abs(fract(a) - 0.5)) / ga;
	float db = (0.5 - abs(fract(b) - 0.5)) / ga;
	float dc = (0.5 - abs(fract(c) - 0.5)) * dph;
	pane = floor(vec3(a, b, c));
	return min(min(da, db), dc) * radius;
}

// The megacity beyond the glass: three ranks of towers along the horizon, each paler than the one in front, a few windows and beacons on
// the nearer two. d: the view direction; ang: radians under a pixel.
vec3 far_city(vec3 sky, vec3 d, float ang) {
	float az = atan(d.x, d.z) / TAU + 0.5;
	vec3 c = sky;
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float n = 168.0 - fk * 52.0;
		float x = az * n + fk * 17.3;
		float id = floor(x);
		float fx = fract(x);
		float h1 = sk_hash11(id + fk * 91.0);
		float h2 = sk_hash11(id * 1.7 + 5.0 + fk * 33.0);
		float tall = h1 * h1;
		float top = -0.035 + (0.025 + 0.016 * fk) + tall * (0.035 + 0.036 * fk);
		float half_w = 0.2 + 0.3 * h2;
		// a needle on some, a cut top on others
		float needle = step(0.72, h2) * (1.0 - smoothstep(0.0, 0.06, abs(fx - 0.5))) * 0.035 * (0.5 + fk * 0.4);
		float cut = step(h2, 0.3) * (fx - 0.5) * 0.03;
		float body = 1.0 - smoothstep(half_w - ang * n * 0.16, half_w + ang * n * 0.16, abs(fx - 0.5));
		float up = top + cut;
		float m = body * (1.0 - smoothstep(up - ang, up + ang, d.y));
		m = max(m, (1.0 - smoothstep(up + needle - ang, up + needle + ang, d.y)) * step(0.0001, needle));
		vec3 far_mass = mix(sky_hor, mass, 0.42 + 0.24 * fk);
		// windows: short level dashes, sparser on the far rank
		vec2 g = vec2(fx * (5.0 + 3.0 * h1), d.y * (260.0 + 60.0 * fk));
		float lit = step(0.86 - 0.05 * fk, sk_hash12(floor(g) + id * 3.1)) * step(0.25, fract(g.y)) * step(fract(g.y), 0.7);
		lit *= body;
		lit *= clamp(1.0 - ang * 520.0, 0.0, 1.0) * step(0.5, fk);
		vec3 wc = mix(win_cool, win_pale, step(0.7, sk_hash11(id * 5.3 + floor(g.y))));
		far_mass += wc * lit * 0.3 * fk;
		// a beacon at the tip of the tall ones
		float tip = up + needle;
		float bl = step(0.55, tall) * step(0.5, fk) * exp(-(pow((fx - 0.5) / (ang * n * 1.4 + 0.004), 2.0) + pow((d.y - tip) / (ang * 1.4 + 0.0006), 2.0)));
		c = mix(c, far_mass, m);
		c += beacon * bl * 0.9 * (0.6 + 0.4 * step(0.5, fract(TIME * 0.55 + h1)));
	}
	return c;
}

// Under the horizon, through the glass: the lights of the city the sphere hangs over, a grid of them thinning into its haze.
vec3 city_below(vec3 d, float ang) {
	float down = max(-d.y, 0.0005);
	vec2 g = d.xz / down * 46.0;
	float reach = length(d.xz) / down;
	vec2 cell = floor(g);
	vec2 f = fract(g) - 0.5;
	float h = sk_hash12(cell);
	float px = ang / down * 46.0 / down;               // cells under a pixel, along the view
	float dot_ = (1.0 - smoothstep(0.1, 0.3, length(f))) * step(0.62, h);
	float street = (1.0 - smoothstep(0.02, 0.06, abs(f.x))) * step(0.5, sk_hash11(cell.x)) + (1.0 - smoothstep(0.02, 0.06, abs(f.y))) * step(0.5, sk_hash11(cell.y + 40.0));
	float fine = clamp(1.0 - px * 1.6, 0.0, 1.0);
	vec3 lc = h > 0.93 ? win_warm : (h > 0.82 ? win_pale : win_cool);
	float thin = exp(-reach * 0.16);
	return (lc * dot_ * 0.55 + win_cool * street * 0.05) * fine * thin + win_cool * 0.045 * thin * (1.0 - fine);
}

void fragment() {
	vec3 p = normalize(radial);
	vec3 to = w_pos - CAMERA_POSITION_WORLD;
	float dist = length(to);
	vec3 V = to / dist;
	float mpp = max(max(length(dFdx(w_pos)), length(dFdy(w_pos))), 0.001);       // metres of skin under this pixel
	float ang = max(max(length(dFdx(V)), length(dFdy(V))), 0.00001);            // radians under it
	float lon = atan(p.x, p.z);
	float lat = asin(clamp(p.y, -1.0, 1.0));
	float fog = haze(dist);
	float h_m = (p.y - rim) * radius;                 // metres above the rim, up the sphere's axis
	vec3 col;
	if (p.y > rim) {
		// ---- the glazing: the night outside, then the panes, then the lattice
		vec3 sky = dome_sky(V);
		if (V.y < 0.16 && V.y > -0.08) {
			sky = far_city(sky, V, ang);
		}
		if (V.y < 0.0) {
			sky += city_below(V, ang) * smoothstep(0.0, -0.03, V.y);
		}
		// the lattice thins out toward the crown, a ring beam where it changes
		float n = lat < 0.907 ? 96.0 : (lat < 1.2245 ? 48.0 : 24.0);
		vec3 pane;
		float bar = lattice(lon, lat, n, pane);
		float ring = min(abs(lat - 0.907), abs(lat - 1.2245)) * radius;
		float crown = (1.5 - lat) * radius;             // the oculus ring at the top
		float hp = sk_hash13(pane + n);
		// the panes: each a little its own tint, a few blanked off, the dome's own lights faint in the glass where it is seen at a slant
		float slant = pow(1.0 - abs(dot(V, p)), 3.0);
		vec3 glass = sky * (0.9 + 0.12 * hp) + win_cool * 0.05 * slant;
		glass = mix(glass, mass_lit, step(0.972, hp) * 0.9);
		float bars = max(cover(bar, 0.55, mpp), max(cover(ring, 2.6, mpp), cover(crown, 5.0, mpp)));
		bars = max(bars, lat > 1.5 ? 1.0 : 0.0);
		vec3 steel = mix(mass, haze_col, fog);
		col = mix(glass, steel, bars);
	} else {
		// ---- the hull: tiers of decks with strip windows, buttresses, plate at the bottom
		float wall = sqrt(max(1.0 - p.y * p.y, 0.0));  // 1 where the skin stands upright, 0 at the bottom
		float sec = lon / TAU * SECTORS;
		float sid = floor(sec);
		float sx = fract(sec);
		float rh = radius * max(wall, 0.05);
		float butt_m = (0.5 - abs(sx - 0.5)) * TAU / SECTORS * rh;          // metres from the nearest buttress line
		float y = w_pos.y;
		float fl = floor(y / FLOOR_H);
		float fy = y - fl * FLOOR_H;
		float tier = floor(fl / TIER);
		float in_tier = fl - tier * TIER;
		// the wall itself: darker under each ledge, the sky's light on the ledges' tops, plates seamed where near
		float plate = 0.8 + 0.4 * sk_noise(vec2(lon * 70.0, y * 0.03));
		vec3 base = mix(mass, mass_lit, 0.28 * plate);
		float ledge = step(TIER - 1.5, in_tier);
		base = mix(base, mass_lit * 1.25, ledge * smoothstep(1.2, 3.6, fy) * 0.8);
		base *= 1.0 - 0.45 * (1.0 - ledge) * smoothstep(TIER - 4.0, TIER - 1.0, in_tier + fy / FLOOR_H);
		float seam = cover(min(fy, FLOOR_H - fy), 0.05, mpp) * clamp(1.0 - mpp * 3.0, 0.0, 1.0);
		base *= 1.0 - 0.4 * seam;
		// windows: one strip a floor, lit in runs; a tier and sector is asleep, half awake or blazing
		float runs = 480.0 * (0.6 + 0.8 * sk_hash11(tier * 7.0 + 3.0));
		float cell = floor(lon / TAU * runs + sk_hash11(fl * 3.7) * 9.0);
		float act = sk_hash12(vec2(tier, sid));
		float share = act < 0.22 ? 0.04 : (act > 0.8 ? 0.85 : 0.2 + 0.5 * fract(act * 7.3));
		float on = step(1.0 - share, 0.55 * sk_noise1(cell * 0.37 + fl * 11.0) + 0.45 * sk_hash12(vec2(cell, fl)));
		float strip = cover(fy - 2.0, 0.75, mpp);
		float deep = smoothstep(-0.92, -0.55, p.y);                         // no windows on the bottom plate
		float hc = sk_hash12(vec2(cell * 1.3, fl + 9.0));
		vec3 wc = hc > 0.965 ? win_warm : (hc > 0.7 ? win_pale : win_cool);
		float average = share * 0.357;                                      // far off a floor is under a pixel: the wall takes the strips' average
		float far_k = smoothstep(1.2, 3.0, mpp);
		vec3 glow = wc * mix(on * strip, average, far_k) * (1.0 - ledge) * deep * (0.55 + 0.6 * sk_hash11(cell + fl));
		// dark glass where a run is off: it still takes the sky
		vec3 Rv = reflect(V, -p);
		base = mix(base, base * 0.6 + dome_sky_soft(Rv) * 0.18, strip * (1.0 - on) * (1.0 - ledge) * deep * (1.0 - far_k));
		// buttresses: a dark fin up the wall at every sector line, a light line up some of them
		float fin = cover(butt_m, 3.2, mpp);
		base = mix(base, mass * 0.7, fin * deep);
		glow *= 1.0 - fin;
		float fin_light = cover(butt_m, 0.22, mpp) * step(0.6, sk_hash11(round(sec) + 7.0)) * deep * smoothstep(-0.8, -0.3, p.y);
		glow += win_cool * fin_light * 0.8;
		// the bottom plate: a few work lights in a grid, far down in the haze
		vec2 bg = p.xz * radius / 46.0;
		float bl = (1.0 - smoothstep(0.03, 0.09, length(fract(bg) - 0.5))) * step(0.8, sk_hash12(floor(bg))) * (1.0 - deep);
		glow += win_pale * bl * 0.8 * clamp(1.0 - mpp * 0.25, 0.0, 1.0);
		col = mix(base + glow, haze_col, fog);
	}
	// the rim beam between them: a dark band round the whole sphere, a line of light along it, a beacon at every buttress
	float rim_d = abs(h_m);
	float beam = cover(rim_d, 7.0, mpp);
	float lon_m = (0.5 - abs(fract(lon / TAU * SECTORS) - 0.5)) * TAU / SECTORS * radius;
	vec3 beam_col = mass + win_cool * cover(abs(h_m + 2.5), 0.45, mpp) * 0.8;
	float blink = 0.35 + 0.65 * step(0.5, fract(TIME * 0.5 + floor(lon / TAU * SECTORS) * 0.37));
	float bd = length(vec2(lon_m, h_m - 4.0));
	beam_col += beacon * (1.0 - smoothstep(1.2 + mpp, 2.6 + mpp * 1.5, bd)) * blink;
	col = mix(col, mix(beam_col, haze_col, fog), beam);
	ALBEDO = to_frame(col);
}
