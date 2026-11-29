// FOINT WAREHOUSE (slice): lit signs and advert screens: the texture itself glows, times the colour in the vertices. `flicker` > 0: a tired tube.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never;

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float gain = 1.0;

varying vec3 v_w;

void vertex() {
	v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * (0.0012 * distance(CAMERA_POSITION_WORLD, v_w));
}

void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = t.rgb * COLOR.rgb * COLOR.rgb * 4.0 * gain;
	ALPHA = t.a;
}
