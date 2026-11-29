// FOINT WAREHOUSE (slice): everything else baked, lit per vertex. COLOR.rgb is the light (square-rooted), COLOR.a the alarm's; UV2.x marks a chamfer.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

#include "res://levels/fwh/fwh_surface.gdshaderinc"

varying vec3 v_w;
varying vec3 v_n;

void vertex() {
	v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = fw_shade(t, COLOR.rgb, COLOR.a, UV2.x, v_w, normalize(v_n), normalize(CAMERA_POSITION_WORLD - v_w));
}
