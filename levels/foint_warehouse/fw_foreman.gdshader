// THE FOREMAN's paint (levels/foint_warehouse/fw_foreman.gd): the old warehouse Foreman's riveted plate maps (its seams, rivets, streaks and hazard bands) kept as
// the detail and repainted in FOINT WAREHOUSE's colours: the plate's brightness against its own average sets how light or dark the new paint is there.
// Over that, the kit's wear: scuffs worn through to bare steel, rust where the metal shows low down, and grime that gathers toward the feet.
shader_type spatial;

uniform vec3 paint : source_color = vec3(0.86, 0.6, 0.07);
uniform sampler2D plate : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float plate_mean = 0.5;           // the plate map's average brightness
uniform float detail = 0.9;               // how much of the plate's light and dark comes through
uniform vec3 bare : source_color = vec3(0.56, 0.56, 0.58);
uniform vec3 rust : source_color = vec3(0.26, 0.11, 0.045);
uniform float scuff = 0.16;
uniform float rough = 0.5;
uniform float metal_paint = 0.2;
uniform float grime = 0.45;
uniform float grime_top = 4.0;            // metres above the Foreman's feet where the dirt stops
uniform float foot_y = 0.0;               // world height of its feet
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float detail_depth = 0.35;
uniform vec3 flash_col : source_color = vec3(1.0, 0.35, 0.15);
uniform float flash = 0.0;                // a hit's red pulse

varying vec3 w_pos;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 t = texture(plate, UV).rgb;
	float l = dot(t, vec3(0.3, 0.59, 0.11));
	float k = clamp(l / max(plate_mean, 0.01), 0.0, 1.7);
	// the brushed streaks only tint lightly (under yellow they read as wood grain); the panel seams and rivet shadows stay dark
	float shade = mix(1.0, k, detail * 0.45) * mix(0.5, 1.0, smoothstep(0.3, 0.62, k));
	float n1 = texture(noise_tex, UV * 0.37 + w_pos.y * 0.043).r;
	float n2 = texture(noise_tex, UV * 2.7 + vec2(0.37, 0.11)).r;
	float n3 = texture(noise_tex, UV * 5.3 + vec2(0.71, 0.53)).r;
	float chip = n2 * 0.65 + n3 * 0.35;
	float worn = smoothstep(1.0 - scuff * 0.5 - 0.025, 1.0 - scuff * 0.5 + 0.025, chip) * step(0.25, shade);
	float low = 1.0 - clamp((w_pos.y - foot_y) / grime_top, 0.0, 1.0);
	float rusty = worn * smoothstep(0.45, 0.75, n1 + low * 0.5);
	vec3 metal_col = mix(bare * (0.75 + 0.35 * n3), rust * (0.7 + 0.6 * n2), rusty);
	vec3 a = mix(paint * (0.88 + 0.2 * n1), metal_col, worn) * shade;
	float rim = smoothstep(1.0 - scuff * 0.5 - 0.07, 1.0 - scuff * 0.5 - 0.025, chip) * (1.0 - worn);
	a *= 1.0 - rim * 0.3;
	a *= mix(1.0, mix(0.4, 1.0, n1), grime * low);
	ALBEDO = a;
	ROUGHNESS = mix(rough * (0.85 + 0.3 * n3), mix(0.46, 0.88, rusty), worn);
	METALLIC = mix(metal_paint, mix(0.62, 0.2, rusty), worn);
	NORMAL_MAP = texture(detail_n, UV * 2.0).rgb;
	NORMAL_MAP_DEPTH = detail_depth * (0.4 + worn);
	EMISSION = flash_col * flash * 0.6;
}
