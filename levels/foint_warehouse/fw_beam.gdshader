// FOINT WAREHOUSE's light shafts (levels/foint_warehouse/fw_kit.gd `shaft`): an open cone under a lamp, added to the picture, brightest at the lamp (vertex alpha 1) and gone at its far end (0),
// thinning toward the cone's silhouette so it reads as lit haze rather than a solid, and fading away as the camera comes close or walks into it. No light in the world: the haze is painted.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.82, 0.55);
uniform float strength = 0.18;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 w_pos;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float along = COLOR.a;
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float near = smoothstep(0.8, 4.5, -VERTEX.z);
	float dust = 0.75 + 0.5 * texture(noise_tex, w_pos.xz * 0.15 + vec2(w_pos.y * 0.08, TIME * 0.012)).r;
	ALBEDO = color * strength * along * along * smoothstep(0.05, 0.7, facing) * near * dust;
}
