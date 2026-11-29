// OMNISPHERE: one of Juniper's halos (om_flight.gd): a hoop of his lightning hung in the air. Additive; the crackle runs round the hoop (UV.x) and never sits still.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(0.36, 1.0, 0.62);
instance uniform float amt = 1.0;
instance uniform float seed = 0.0;
instance uniform float heat = 0.0;

float hh(float p) {
	return fract(sin(p * 127.1) * 43758.5453);
}

float n1(float p) {
	float i = floor(p);
	float f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hh(i), hh(i + 1.0), f);
}

void fragment() {
	float crackle = n1(UV.x * 46.0 + TIME * 9.0 + seed) * 0.6 + n1(UV.x * 97.0 - TIME * 17.0 + seed * 3.1) * 0.4;
	float hot = clamp(smoothstep(0.5, 0.92, crackle) + heat, 0.0, 1.0);
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.6);
	vec3 col = mix(tint, vec3(1.0), hot * 0.85);
	ALBEDO = col * (0.5 + hot * 1.7) * (0.35 + 0.65 * rim) * amt;
}
