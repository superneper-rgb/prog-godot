shader_type spatial;
// THE DOZING HILLS: the giant's yawn, a column of warm breath rising in front of its mouth (dh_north.gd). Soft streaks drifting up a see-through cylinder,
// fading at its foot and its top; flat colour, no light (the PS1 drew such things as plain semi-transparent polygons).
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.82, 0.9, 1.0);
uniform float strength = 0.0;      // 0 off .. 1 full (the yawn fades it in and out)

void fragment() {
	float u = UV.x * 6.2831853;
	float v = UV.y;
	float s1 = 0.5 + 0.5 * sin(v * 26.0 + TIME * 5.0 + sin(u * 3.0) * 1.6);
	float s2 = 0.5 + 0.5 * sin(v * 11.0 + TIME * 3.1 + u * 2.0);
	float band = smoothstep(0.55, 1.0, s1 * 0.65 + s2 * 0.45);
	float ends = smoothstep(0.0, 0.08, 1.0 - v) * smoothstep(0.0, 0.25, v);
	ALBEDO = tint.rgb;
	ALPHA = clamp((0.08 + 0.32 * band) * ends * strength, 0.0, 1.0);
}
