// JS FlailSwingTrail: luminous white-core, ice-blue-edge whip fan following the moving flail head.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

void fragment() {
	float edge = max(0.0, 1.0 - abs(UV.y * 2.0 - 1.0));
	float w = pow(edge, 0.55);
	float core = pow(edge, 1.8);
	vec3 col = mix(vec3(0.30, 0.72, 1.0), vec3(1.0, 0.99, 1.0), core * 0.90);
	ALBEDO = col;
	ALPHA = COLOR.a * w * 0.85;
}
