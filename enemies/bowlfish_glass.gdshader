// The glass vessel a Bowlfish wears over its head (enemies/bowlfish_npc.gd): front faces of the bowl (or jar), drawn blended over the fish inside. The murky water is not a mesh:
// each pixel follows its view ray through the vessel (an ellipsoid about the vessel's centre) to whatever opaque lies behind (the fish, read from the depth buffer) and absorbs
// along the part of that ray under the water line. The line tilts and ripples with the slosh the script feeds in; bubbles rise from the mouth while it talks; set_warm lights the water
// amber-pink from the crystal at the bottom. All in the vessel's own space (its joint: Y up, +Z its front), which the script keeps unscaled.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 v_centre = vec3(0.0, 0.2, 0.0);      // the vessel's centre and radii (its mesh's box)
uniform vec3 v_radii = vec3(0.25);
uniform vec3 murk : source_color = vec3(0.24, 0.27, 0.12);       // the water near the top
uniform vec3 murk_deep : source_color = vec3(0.1, 0.12, 0.05);   // and at the bottom
uniform float density = 9.0;                       // absorption per metre of water
uniform float silt = 1.0;                          // floating specks
uniform vec3 glass : source_color = vec3(0.75, 0.85, 0.78);
uniform vec3 warm_col : source_color = vec3(1.0, 0.5, 0.38);
uniform vec3 crystal_at = vec3(0.1, 0.05, 0.1);    // where the crystal sits (the warm light's source)
uniform float glow = 1.1;                         // the cold murk's own faint light, so a bowl reads at night as a dim green lantern
uniform float crack = 0.0;                         // the chief's cracked glass
uniform vec3 crack_dir = vec3(0.6, 0.6, 0.5);

instance uniform float warm = 0.0;
instance uniform vec4 slosh = vec4(0.0, 0.0, 0.1, 0.0);     // the water's surface normal's x / y and z / y, its height over the centre, its ripple
instance uniform vec4 bubbles = vec4(0.0, 0.0, 0.0, 0.0);   // the mouth (vessel space) and how many bubbles (0..1)

varying vec3 v_pos;
varying vec3 v_cam;

float hash1(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void vertex() {
	v_pos = VERTEX;
	v_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 rd = normalize(v_pos - v_cam);
	// where the ray leaves the vessel
	vec3 q = (v_pos - v_centre) / v_radii;
	vec3 dq = rd / v_radii;
	float a = dot(dq, dq);
	float b = dot(q, dq);
	float c = dot(q, q) - 1.0;
	float t_exit = max((-b + sqrt(max(b * b - a * c, 0.0))) / a, 0.0);
	// what is behind (the fish): its distance along the ray, from the depth buffer (view space has the vessel's scale)
	float z = texture(depth_tex, SCREEN_UV).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	vp.xyz /= vp.w;
	float t_scene = length(vp.xyz - VERTEX);
	float t_end = min(t_exit, t_scene);
	// the water: under a tilted, rippling plane
	vec3 n = normalize(vec3(slosh.x, 1.0, slosh.y));
	vec3 p0 = v_pos - v_centre;
	float rip = slosh.w * sin(p0.x * 41.0 + p0.z * 29.0 + TIME * 7.0) + slosh.w * 0.6 * sin(p0.z * 53.0 - p0.x * 17.0 - TIME * 9.0);
	float lev = slosh.z + rip;
	float s0 = dot(p0, n) - lev;
	float s1 = s0 + dot(rd, n) * t_end;
	float t0 = 0.0;
	float t1 = 0.0;
	float surf = 0.0;
	if (s0 < 0.0 && s1 < 0.0) {
		t1 = t_end;
	} else if (s0 < 0.0 || s1 < 0.0) {
		float tc = s0 / (s0 - s1) * t_end;
		if (s0 < 0.0) {
			t1 = tc;
		} else {
			t0 = tc;
			t1 = t_end;
			surf = 1.0;      // looking down through the air onto the water
		}
	}
	float L = max(0.0, t1 - t0);
	float aw = 1.0 - exp(-density * L);
	// the water's colour: darker and greener low down
	vec3 pm = p0 + rd * (t0 + t1) * 0.5;
	float lowness = clamp(0.5 - pm.y / (v_radii.y * 1.6), 0.0, 1.0);
	vec3 wcol = mix(murk, murk_deep, lowness);
	// silt: a few specks drifting in the water, sampled at two depths
	float sp = 0.0;
	if (L > 0.0) {
		for (int i = 0; i < 2; i++) {
			vec3 s = p0 + rd * mix(t0, t1, 0.3 + 0.4 * float(i));
			s.y += TIME * 0.006;
			vec3 cell = floor(s / 0.028);
			vec3 off = vec3(hash1(cell), hash1(cell + 3.1), hash1(cell + 7.7)) * 0.028;
			float d = length(s - (cell * 0.028 + off));
			sp += smoothstep(0.0032, 0.0015, d) * step(0.45, hash1(cell + 1.3));
		}
		sp *= silt;
	}
	// bubbles from the mouth
	float bub = 0.0;
	int nb = int(bubbles.w * 7.0 + 0.5);
	float top = lev + v_centre.y;
	for (int i = 0; i < 7; i++) {
		if (i >= nb) {
			break;
		}
		float fi = float(i);
		float ph = fract(TIME * 0.75 + fi * 0.143 + hash1(vec3(fi)) * 0.3);
		vec3 bp = bubbles.xyz + vec3(sin(fi * 2.1 + TIME * 3.0) * 0.012 + (hash1(vec3(fi, 1.0, 0.0)) - 0.5) * 0.05, 0.0, cos(fi * 1.3 + TIME * 2.6) * 0.012);
		bp.y = mix(bubbles.y, top - 0.01, ph);
		float r = 0.004 + 0.004 * hash1(vec3(fi, 2.0, 0.0));
		vec3 oc = v_pos - bp;
		float bb = dot(oc, rd);
		float h = bb * bb - (dot(oc, oc) - r * r);
		if (h > 0.0) {
			float th = -bb - sqrt(h);
			if (th > 0.0 && th < t_end) {
				float rim = 1.0 - sqrt(h) / r;
				bub = max(bub, 0.35 + 0.65 * rim);
			}
		}
	}
	// the glass: a fresnel edge, the back wall's edge where nothing is in front of it, and the chief's cracks
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float fb = 0.0;
	if (t_exit < t_scene) {
		vec3 ne = normalize((q + dq * t_exit) / v_radii);
		fb = pow(1.0 - abs(dot(ne, rd)), 4.0) * 0.5;
	}
	float ck = 0.0;
	if (crack > 0.0) {
		vec3 dir = normalize(p0 / v_radii);
		vec3 cd = normalize(crack_dir);
		float r = acos(clamp(dot(dir, cd), -1.0, 1.0));
		vec3 tx = normalize(cross(cd, vec3(0.0, 1.0, 0.01)));
		vec3 ty = cross(cd, tx);
		float th = atan(dot(dir, ty), dot(dir, tx));
		float rays = abs(fract(th * 1.1141 + sin(r * 31.0) * 0.06 + sin(r * 9.0) * 0.1) - 0.5);
		float ring = abs(fract(r * 7.0 + th * 0.2) - 0.5);
		ck = crack * (1.0 - smoothstep(0.25, 0.75, r)) * (smoothstep(0.03, 0.0, rays) + smoothstep(0.022, 0.0, ring) * step(0.2, r) * 0.7);
	}
	// together
	float alpha = aw * 0.9 + surf * 0.18 * (1.0 - aw);
	vec3 col = wcol * (1.0 + surf * 0.35);
	col = mix(col, vec3(0.42, 0.42, 0.3), clamp(sp, 0.0, 1.0));
	alpha = alpha + sp * 0.5 * (1.0 - alpha);
	col = mix(col, vec3(0.85, 0.9, 0.85), bub);
	alpha = alpha + bub * 0.75 * (1.0 - alpha);
	float g = clamp(f * 0.75 + fb + ck * 0.8, 0.0, 1.0);
	col = mix(col, glass, g);
	alpha = alpha + g * (1.0 - alpha);
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 0.97);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	// warm: the water lit from the crystal at its bottom, brightest near it; cold: the faintest glow, so the murk reads at night
	float near_c = exp(-length(pm - (crystal_at - v_centre)) * 7.0);
	EMISSION = wcol * glow * aw * (1.0 - 0.4 * lowness) + warm_col * warm * aw * (0.35 + 1.1 * near_c) + vec3(0.9, 0.95, 0.9) * bub * 0.15 + glass * g * 0.05;
}
