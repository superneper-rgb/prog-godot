// FOINT WAREHOUSE's painted steel (levels/foint_warehouse/fw_kit.gd `paint`): a coat of paint over bare steel, worn through on the bevelled edges the kit marks (vertex alpha above 0.8),
// scuffed on the flats, rusted where the metal shows and the shade is low, the way the worker robots' concept wears. Hazard paint is the same coat with diagonal stripes.
// UVs are metres (the kit lays them), so stripes and scuffs keep their size on any part; vertex colour rgb is the kit's painted shade.
shader_type spatial;

uniform vec3 paint : source_color = vec3(0.85, 0.62, 0.1);
uniform vec3 paint2 : source_color = vec3(0.035, 0.035, 0.04);
uniform float stripes = 0.0;             // 1: diagonal hazard stripes of paint and paint2
uniform float stripe_w = 0.2;            // metres a stripe is wide
uniform vec3 bare : source_color = vec3(0.56, 0.56, 0.58);
uniform vec3 rust : source_color = vec3(0.26, 0.11, 0.045);
uniform float wear = 0.32;               // how much of each edge is worn to the metal
uniform float scuff = 0.12;              // how much of the flat faces is
uniform float rough = 0.48;
uniform float metal_paint = 0.15;
uniform float grime = 0.35;              // dark dirt in the low shade
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float detail_tile = 1.6;
uniform float detail_depth = 0.3;

varying vec3 w_pos;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 col = paint;
	if (stripes > 0.5) {
		float s = fract((UV.x + UV.y) / (stripe_w * 2.0));
		col = mix(paint, paint2, smoothstep(0.48, 0.52, s) - smoothstep(0.98, 1.0, s));
	}
	float n1 = texture(noise_tex, UV * 0.21 + w_pos.y * 0.031).r;
	float n2 = texture(noise_tex, UV * 3.1 + vec2(0.37, 0.11)).r;
	float n3 = texture(noise_tex, UV * 6.1 + vec2(0.71, 0.53)).r;
	float edge = clamp((COLOR.a - 0.8) * 5.0, 0.0, 1.0);
	float t_edge = 1.0 - wear;
	float t_flat = 1.0 - scuff * 0.5;
	float t = mix(t_flat, t_edge, edge);
	float chip = n2 * 0.65 + n3 * 0.35;
	float worn = smoothstep(t - 0.025, t + 0.025, chip);
	float shade = COLOR.r;
	float rusty = worn * smoothstep(0.45, 0.75, n1 + (1.0 - shade) * 0.5);
	vec3 metal_col = mix(bare * (0.75 + 0.35 * n3), rust * (0.7 + 0.6 * n2), rusty);
	vec3 a = mix(col * (0.86 + 0.22 * n1), metal_col, worn);
	// the thin dark rim a chip leaves round itself
	float rim = smoothstep(t - 0.07, t - 0.025, chip) * (1.0 - worn);
	a *= 1.0 - rim * 0.35;
	a *= mix(1.0, mix(0.45, 1.0, n1), grime * (1.0 - shade * 0.7));
	ALBEDO = a * shade;
	ROUGHNESS = mix(rough * (0.85 + 0.3 * n3), mix(0.46, 0.88, rusty), worn);
	METALLIC = mix(metal_paint, mix(0.62, 0.2, rusty), worn);
	NORMAL_MAP = texture(detail_n, UV / detail_tile).rgb;
	NORMAL_MAP_DEPTH = detail_depth * (0.4 + worn);
}
