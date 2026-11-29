// FOINT WAREHOUSE (slice): painted marks on what moves (a leaf's stencils, a parcel's label), lit like it.
shader_type spatial;
render_mode cull_back, shadows_disabled, depth_draw_never;

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;

void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = t.rgb * mix(0.4, 1.0, clamp(COLOR.r * COLOR.r * 4.0, 0.0, 1.0));
	ALPHA = t.a;
	ROUGHNESS = 0.8;
}
