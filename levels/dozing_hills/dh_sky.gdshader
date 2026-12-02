// THE DOZING HILLS' sky (dh_sky.gd): what the PS1 Spyro games' skies were, polygons with a colour at each corner (Al Hastings' technique, the artists painted them
// vertex by vertex), here a low-poly dome, cloud bands and a moon whose colours dh_sky.gd works out. Drawn as they are, unlit, behind everything.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

void vertex() {
	// (no snapping: the sky sits at the far plane and follows the camera)
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a;
}
