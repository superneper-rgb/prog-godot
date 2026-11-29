// THE SWORD's smear (combat/weapon_view.gd AnimBlade): a fan from the blade's root to its tip over the last few frames, bright at the tip, fading with age.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

void fragment() {
	float tip = UV.y;
	float body = pow(tip, 1.6);
	vec3 col = mix(vec3(0.18, 0.62, 1.0), vec3(0.85, 1.0, 1.0), pow(tip, 4.0));
	ALBEDO = col;
	ALPHA = COLOR.a * COLOR.a * body * 0.75;
}
