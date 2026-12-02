// THE DOZING HILLS' falls (dh_props.gd): the stream dropping into the ravine, the water tile point-sampled and scrolling down, lighter, soft at the sides.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D tex : source_color, filter_nearest, repeat_enable;

void vertex() {
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec2 uv = vec2(UV.x * 0.8, UV.y * 2.5 - TIME * 1.4);
	vec3 c = texture(tex, uv.yx).rgb;
	c = mix(c, vec3(0.92, 0.98, 1.0), 0.45);
	float edge = smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x);
	ALBEDO = c;
	ALPHA = edge * 0.85 * smoothstep(0.0, 0.06, UV.y);
}
