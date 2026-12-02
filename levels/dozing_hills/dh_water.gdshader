// THE DOZING HILLS' water (dh_level.gd), as the PS1 drew it: a flat see-through sheet with a soft wave texture, point-sampled, sliding two ways at once,
// tinted by the sky's warm light; no reflections, no depth effects. flow: the river and the stream run along +x.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled, specular_disabled;

uniform sampler2D tex : source_color, filter_nearest, repeat_enable;
uniform vec3 tint : source_color = vec3(0.95, 0.9, 1.0);
uniform float flow = 0.0;
uniform float alpha = 0.72;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 v = VERTEX;
	v.y += 0.04 * sin(TIME * 1.3 + wpos.x * 0.4 + wpos.z * 0.3);
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(v, 1.0);
}

void fragment() {
	vec2 uv = wpos.xz * 0.22;
	vec3 a = texture(tex, uv + vec2(TIME * (0.03 + flow * 0.12), TIME * 0.02)).rgb;
	vec3 b = texture(tex, uv * 0.7 + vec2(-TIME * (0.02 + flow * 0.08), TIME * 0.035)).rgb;
	vec3 c = mix(a, b, 0.5) * tint;
	ALBEDO = c;
	ALPHA = alpha;
}
