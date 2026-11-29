shader_type spatial;
render_mode blend_add, depth_draw_never, cull_front, unshaded, fog_disabled;
// Lord Caliber's signature golden-amber power aura shell (evoking the glowing outline in the Club 9 clip).

uniform float strength : hint_range(0.0, 1.5) = 0.0;
uniform float shell_width = 0.022;
uniform vec3 col_inner : source_color = vec3(1.0, 0.72, 0.18);
uniform vec3 col_outer : source_color = vec3(1.0, 0.38, 0.06);

varying float v_height;

void vertex() {
	float t = TIME;
	float wave = sin(VERTEX.y * 14.0 - t * 6.5) * 0.25 + sin(VERTEX.x * 19.0 + VERTEX.z * 17.0 + t * 5.0) * 0.15;
	float grow = shell_width * clamp(strength, 0.0, 1.3) * (1.0 + wave);
	VERTEX += NORMAL * grow;
	v_height = VERTEX.y;
}

void fragment() {
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 1.65);
	float pulse = 0.82 + 0.18 * sin(TIME * 5.2 - v_height * 9.0);
	vec3 col = mix(col_outer, col_inner, rim);
	ALBEDO = col * (rim * 1.45 + 0.15) * pulse * strength;
	ALPHA = clamp((rim * 0.95 + 0.12) * strength, 0.0, 1.0);
}
