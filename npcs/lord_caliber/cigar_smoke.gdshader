shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_back;
// Soft feathered cigar smoke puff (fades smoothly to zero at sphere edges so puffs look wispy, never hard circles).

void fragment() {
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float soft = pow(ndv, 1.85);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * soft;
}
