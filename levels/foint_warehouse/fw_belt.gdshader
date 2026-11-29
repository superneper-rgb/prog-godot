// FOINT WAREHOUSE's conveyor belts (levels/foint_warehouse/fw_machines.gd `belt`): black rubber with raised cleats, run along the belt at its own speed (UV.y is metres along it, UV.x across),
// worn grey in the middle where the parcels ride, with a painted hazard edge. `speed` is the belt's surface speed in m/s, the same number that carries the player.
shader_type spatial;
render_mode cull_disabled;

uniform float speed = 1.5;
uniform float cleat = 0.45;              // metres from one cleat to the next
uniform vec3 rubber : source_color = vec3(0.045, 0.045, 0.05);
uniform vec3 worn_col : source_color = vec3(0.16, 0.16, 0.17);
uniform float width = 2.0;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

void fragment() {
	float v = UV.y - TIME * speed;
	float c = fract(v / cleat);
	float ridge = smoothstep(0.0, 0.06, c) - smoothstep(0.14, 0.2, c);
	float across = abs(UV.x / width - 0.5) * 2.0;
	float n = texture(noise_tex, vec2(UV.x * 0.7, v * 0.35)).r;
	vec3 a = mix(rubber, worn_col, (1.0 - across) * 0.45 * n);
	a = mix(a, a * 2.2, ridge);
	ALBEDO = a * COLOR.rgb;
	ROUGHNESS = mix(0.7, 0.45, ridge);
	METALLIC = 0.0;
}
