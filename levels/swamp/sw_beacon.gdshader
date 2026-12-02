// The glow a big DORBATELEPHINIUM deposit throws up into the mist (levels/swamp/sw_crystals.gd, 2026-11-29): a soft magenta column standing over it, turned to face you,
// so on the big swamp you can pick out a deposit from a long way off, as Tabora's crystals glint across its desert. It fades out as you come close (the crystals' own light takes over).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.24, 0.78, 1.0);
uniform float energy = 0.55;
uniform float near_fade = 22.0;
uniform float pulse = 0.0;          // the site was just cleared: it swells

varying float v_fade;

void vertex() {
	vec3 org = MODEL_MATRIX[3].xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 to = cam - org;
	to.y = 0.0;
	to = normalize(to + vec3(1e-4, 0.0, 0.0));
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to));
	float w = length(MODEL_MATRIX[0].xyz);
	float h = length(MODEL_MATRIX[1].xyz);
	vec3 wp = org + right * VERTEX.x * w + vec3(0.0, 1.0, 0.0) * VERTEX.y * h;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
	float d = length(cam - org);
	v_fade = smoothstep(near_fade, near_fade * 2.2, d) * (1.0 - 0.75 * smoothstep(180.0, 420.0, d));      // (no fog on an additive glow: it thins with distance itself)
}

void fragment() {
	float hgt = 1.0 - UV.y;                           // 0 at the deposit, 1 at the top
	float side = 1.0 - abs(UV.x * 2.0 - 1.0);
	side *= side * side;
	float rise = smoothstep(0.0, 0.06, hgt) * pow(1.0 - hgt, 1.7);
	float flick = 0.85 + 0.15 * sin(TIME * 1.3 + MODEL_MATRIX[3].x * 0.7) * sin(TIME * 0.71 + MODEL_MATRIX[3].z);
	float a = side * rise * flick * (v_fade + pulse * 1.5);
	ALBEDO = tint.rgb * energy * (1.0 + pulse * 2.0) * a;
}
