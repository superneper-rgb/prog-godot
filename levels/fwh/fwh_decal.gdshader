// FOINT WAREHOUSE (slice): painted marks laid over the baked surfaces (the route line, stencils, posters, stains): the texture's alpha cuts them out, lit per vertex like what they lie on.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never;

#include "res://levels/fwh/fwh_surface.gdshaderinc"

varying vec3 v_w;
varying vec3 v_n;

void vertex() {
	v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// lifted a little more the farther it is, so it never flickers into its surface
	VERTEX += NORMAL * (0.0012 * distance(CAMERA_POSITION_WORLD, v_w));
}

void fragment() {
	vec4 t = texture(tex, UV);
	float a = t.a;
	t.a = 1.0;
	if (light_k > 0.0) {      // a recoloured room: the line in its accent
		t.rgb = mix(t.rgb, vec3(0.0, 1.0, 1.0) * max(t.g, t.b), smoothstep(0.15, 0.4, min(t.g, t.b) - t.r));
	}
	ALBEDO = fw_shade(t, COLOR.rgb, COLOR.a, 0.0, v_w, normalize(v_n), normalize(CAMERA_POSITION_WORLD - v_w));
	ALPHA = a;
}
