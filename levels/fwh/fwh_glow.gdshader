// FOINT WAREHOUSE (slice): lamp glass: unlit, its colour (square-rooted over LMAX) in the vertices.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform float gain = 1.0;
uniform float accent_k = 0.0;

void fragment() {
	vec3 c = COLOR.rgb * COLOR.rgb * 4.0 * gain;
	float hi = max(c.r, max(c.g, c.b));
	c = mix(c, vec3(0.0, 1.0, 1.0) * hi, accent_k * smoothstep(0.3, 0.6, (c.r - c.b) / max(hi, 0.001)) * smoothstep(0.1, 0.25, c.g / max(hi, 0.001)));      // amber turns to the accent, red (danger) stays
	ALBEDO = c;
}
