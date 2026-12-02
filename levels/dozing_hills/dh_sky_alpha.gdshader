// THE DOZING HILLS' sky, the see-through parts (dh_sky.gd): the stars, the moon, the sun and the clouds, vertex colours with their own alpha, unlit, behind
// everything. The stars twinkle here, at the corners: a star's UV carries its own phase (x) and how deep it dims (y); everything else has y = 0 and stays as painted.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

void vertex() {
	float tw = 0.5 + 0.5 * sin(TIME * (1.1 + fract(UV.x * 7.31) * 2.4) + UV.x * 6.2832);
	COLOR.a *= 1.0 - UV.y * tw;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a;
}
