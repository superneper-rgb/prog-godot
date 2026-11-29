// FOINT WAREHOUSE (slice): the big flat surfaces, lit by the zone's lightmap (UV2). COLOR.r marks a chamfer.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

#include "res://levels/fwh/fwh_surface.gdshaderinc"

uniform sampler2D lm : filter_linear, repeat_disable;
uniform float scroll = 0.0;        // a conveyor's rubber: COLOR.r is its speed (10 m/s at 1), the texture runs along it

varying vec3 v_w;
varying vec3 v_n;

void vertex() {
	v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 t = texture(tex, UV + vec2(0.0, TIME * COLOR.r * 5.0 * scroll));
	vec4 l = textureLod(lm, UV2, 0.0);
	ALBEDO = fw_shade(t, l.rgb, clamp((l.a - 0.25) / 0.75, 0.0, 1.0), COLOR.r * (1.0 - scroll), v_w, normalize(v_n), normalize(CAMERA_POSITION_WORLD - v_w));
}
