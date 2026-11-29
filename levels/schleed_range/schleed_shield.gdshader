// SCHLEEDTECH RANGE 09 orange hard-light energy field:
//   mode 0.0: hard-light bridges/steps (rail-to-center materialization wipe, tremor & shock-band warning, standby rail laser traces)
//   mode 1.0: curved faceted Aegis enemy shield (crisp octagonal frame, low-fill honeycomb hex, damage cracks, localized hit_uv ripple)
//   mode 2.0: kinetic launch chevrons, tether beams, and Boss shockwave rings
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.34, 0.03);
uniform float hex_scale = 2.6;
uniform float opacity = 0.55;
uniform float charge = 1.0;
uniform float warn = 0.0;
uniform float hit_flash = 0.0;
uniform float speed = 0.65;
uniform float reveal = 1.0;
uniform float damage_frac = 0.0;
uniform float mode = 0.0;
uniform vec2 hit_uv = vec2(0.5, 0.5);

float hex_dist(vec2 p) {
	p = abs(p);
	return max(dot(p, normalize(vec2(1.0, 1.7320508))), p.x);
}

float hex_edge(vec2 uv, float scale) {
	vec2 p = uv * scale;
	vec2 r = vec2(1.0, 1.7320508);
	vec2 h = r * 0.5;
	vec2 a = mod(p, r) - h;
	vec2 b = mod(p - h, r) - h;
	vec2 gv = dot(a, a) < dot(b, b) ? a : b;
	float d = 0.5 - hex_dist(gv);
	return 1.0 - smoothstep(0.015, 0.085, d);
}

void vertex() {
	if (mode < 0.5 && warn > 0.01) {
		VERTEX.y += sin(TIME * 46.0 + UV.x * 18.0 + UV.y * 12.0) * 0.026 * warn;
	} else if (mode >= 0.5 && mode < 1.5 && hit_flash > 0.01) {
		VERTEX += NORMAL * (0.045 * hit_flash * sin(TIME * 40.0));
	}
}

void fragment() {
	float fresnel = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2);

	if (mode < 0.5) {
		// Hard-light bridges & platforms: materializes from side emitter rails (rail_d = 1) inward to center (0)
		float rail_d = abs(UV.x - 0.5) * 2.0;
		float thresh = 1.0 - clamp(reveal, 0.0, 1.0);
		float active_mask = step(thresh, rail_d);
		float seam = smoothstep(0.14, 0.0, abs(rail_d - thresh)) * step(0.02, reveal) * step(reveal, 0.985);
		float edge_h = hex_edge(UV, hex_scale);
		float flow = 0.5 + 0.5 * sin(rail_d * 22.0 + TIME * 6.5 * speed);
		float rail_trim = smoothstep(0.84, 1.0, rail_d);
		float end_trim = smoothstep(0.90, 1.0, abs(UV.y - 0.5) * 2.0);
		// Warning waves race down the bridge before dropout
		float wave_band = 0.5 + 0.5 * sin(UV.y * 16.0 - TIME * 16.0);
		float warn_stutter = mix(1.0, 0.45 + 0.75 * wave_band, warn);
		// Standby ghost trace when retracted so players still read the gap alignment cleanly
		float ghost_rail = smoothstep(0.86, 1.0, rail_d) * (0.14 + 0.06 * sin(TIME * 4.0 + UV.y * 8.0));
		float ghost_beam = (1.0 - smoothstep(0.0, 0.035, abs(UV.x - 0.5))) * step(0.55, fract(UV.y * 5.0 - TIME * 0.6)) * 0.10;

		float core_pat = 0.09 + edge_h * 0.72 + flow * 0.14 + (rail_trim + end_trim) * 0.42 + fresnel * 0.35;
		vec3 base_col = mix(tint, vec3(1.0, 0.22, 0.04), warn * 0.55 * wave_band);
		base_col = mix(base_col, vec3(1.0, 0.92, 0.62), seam * 0.85);
		float alpha = active_mask * core_pat * opacity * charge * warn_stutter + seam * 0.75 + (1.0 - active_mask) * (ghost_rail + ghost_beam) * opacity;
		ALBEDO = base_col * clamp(alpha, 0.0, 0.92);
		ALPHA = 1.0;
	} else if (mode < 1.5) {
		// Curved faceted Aegis tactical enemy shield: crisp octagonal frame, low fill so enemy reads behind it
		float edge_h = hex_edge(UV, hex_scale);
		float ux = abs(UV.x - 0.5) * 2.0;
		float uy = abs(UV.y - 0.5) * 2.0;
		float border_d = max(max(ux, uy), (ux + uy) * 0.64);
		float frame = smoothstep(0.84, 0.97, border_d);
		float inner_mask = 1.0 - smoothstep(0.96, 1.01, border_d);
		float scan = 0.5 + 0.5 * sin(UV.y * 18.0 - TIME * speed * 5.0);

		// Damage crack fractures grow as damage_frac rises (0..1)
		float crack_a = 1.0 - smoothstep(0.02, 0.10 - 0.03 * damage_frac, abs(sin((UV.x * 6.5 + sin(UV.y * 9.5 + UV.x * 3.2) * 0.6) * 3.14159)));
		float crack_b = 1.0 - smoothstep(0.02, 0.09 - 0.03 * damage_frac, abs(sin((UV.y * 7.2 - sin(UV.x * 8.4) * 0.55) * 3.14159)));
		float cracks = clamp((crack_a + crack_b) * smoothstep(0.08, 0.85, damage_frac), 0.0, 1.0);

		// Localized radial impact ripple from hit_uv
		float hd = distance(UV, hit_uv);
		float ripple_ring = smoothstep(0.18, 0.0, abs(hd - (1.0 - hit_flash) * 0.55)) * hit_flash;
		float impact_glow = smoothstep(0.32, 0.0, hd) * hit_flash * 0.65;

		float core_pat = 0.045 + edge_h * 0.42 + frame * 0.78 + scan * 0.06 + fresnel * 0.42;
		vec3 shield_col = mix(tint, vec3(1.0, 0.22, 0.08), damage_frac * 0.48);
		shield_col = mix(shield_col, vec3(1.0, 0.88, 0.55), clamp(cracks * 0.65 + impact_glow + ripple_ring, 0.0, 1.0));
		float alpha = (core_pat * opacity * charge + cracks * 0.48 + ripple_ring * 0.75 + impact_glow * 0.45) * inner_mask;
		ALBEDO = shield_col * clamp(alpha, 0.0, 0.88);
		ALPHA = 1.0;
	} else {
		// Kinetic launch chevron / tether beam / shockwave ring
		float pulse = 0.55 + 0.45 * sin(UV.y * 14.0 - TIME * speed * 7.5);
		float stripe = 0.4 + 0.6 * abs(sin(UV.x * 6.28318));
		float edge_rim = smoothstep(0.75, 1.0, abs(UV.y - 0.5) * 2.0);
		float pat = 0.24 + pulse * 0.42 + stripe * 0.25 + edge_rim * 0.35 + fresnel * 0.35;
		vec3 col = mix(tint, vec3(1.0, 0.86, 0.48), hit_flash * 0.7 + warn * 0.3);
		ALBEDO = col * clamp(pat * opacity * charge * reveal, 0.0, 0.95);
		ALPHA = 1.0;
	}
}
