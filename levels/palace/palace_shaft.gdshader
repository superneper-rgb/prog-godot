// A flood's beam in the bay's damp air (levels/palace/palace_dress.gd): an open cone from the lamp to where it lands, added, brightest at the lamp and along the cone's middle as you see
// it, gone at its edges, its end and where it meets a surface (the depth buffer), with a slow drift of dust through it. The cheap volumetric of the games this one looks back to.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_linear;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.85, 0.92, 1.0);
uniform float strength = 0.05;

varying float v_along;
varying vec3 w_pos;

void vertex() {
	v_along = 0.5 - VERTEX.y;      // 0 at the lamp (the cone's top), 1 at its far end
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float side = abs(dot(normalize(NORMAL), VIEW));
	float body = pow(side, 2.2);
	float along = (1.0 - smoothstep(0.15, 1.0, v_along)) * smoothstep(0.0, 0.06, v_along);
	float scene = texture(depth_tex, SCREEN_UV).r;
	vec4 sp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene, 1.0);
	float soft = clamp((-sp.z / sp.w - (-VERTEX.z)) / 1.5, 0.0, 1.0);
	float near = smoothstep(0.5, 3.0, -VERTEX.z);
	float dust = 0.75 + 0.5 * texture(noise_tex, w_pos.xz * 0.15 + vec2(TIME * 0.012, w_pos.y * 0.08 - TIME * 0.02)).r;
	ALBEDO = color * strength * body * along * soft * near * dust;
}
