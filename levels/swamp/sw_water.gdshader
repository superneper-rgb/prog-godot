// The swamp's water (levels/swamp/sw_ground.gd): opaque, near-black and glassy, so it mirrors the glow and the moon (screen-space reflections do the mirroring). It knows the floor's
// depth from a float texture of the height field: where it is shallow it turns a murky green-brown and loses some of its gloss, and at the very edge it darkens into the mud with a faint
// scum line. Slow ripples from two drifting normal maps, and rings that spread from whoever wades or swims through it (`wakes`: up to four, xz and strength).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform sampler2D noise_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D floor_h : filter_linear, repeat_disable;
uniform vec4 floor_rect = vec4(-130.0, -140.0, 0.0038, 0.0037);
uniform vec3 deep_col : source_color = vec3(0.006, 0.01, 0.018);
uniform vec3 shallow_col : source_color = vec3(0.03, 0.04, 0.035);
uniform vec3 scum : source_color = vec3(0.1, 0.13, 0.1);
uniform float rough_deep = 0.035;
uniform float rough_shallow = 0.14;
uniform float ripple = 0.22;
uniform vec4 wakes[4];

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wp.xz;
	vec2 g = (uv - floor_rect.xy) * floor_rect.zw;
	float fh = -4.0;
	if (g.x > 0.0 && g.x < 1.0 && g.y > 0.0 && g.y < 1.0) {
		fh = texture(floor_h, g).r;
	}
	float depth = max(0.0, wp.y - fh);
	float shal = 1.0 - smoothstep(0.0, 0.9, depth);
	vec3 n1 = texture(noise_nrm, uv * 0.045 + TIME * vec2(0.006, 0.0025)).xyz;
	vec3 n2 = texture(noise_nrm, uv * 0.13 - TIME * vec2(0.004, 0.007)).xyz;
	vec3 n = normalize(mix(n1, n2, 0.5) * 2.0 - 1.0);
	vec2 ring = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		vec4 w = wakes[i];
		if (w.w > 0.001) {
			vec2 d = uv - w.xy;
			float r = length(d);
			float a = sin(r * 10.0 - TIME * 8.0) * exp(-r * 0.75) * smoothstep(0.15, 0.6, r) * w.w;
			ring += d / max(r, 0.001) * a;
		}
	}
	vec3 nm = normalize(vec3(n.xy * ripple * (1.0 - shal * 0.5) + ring * 0.9, 1.0));
	NORMAL_MAP = nm * 0.5 + 0.5;
	float drift = texture(noise_tex, uv * 0.06 + TIME * 0.002).r;
	vec3 col = mix(deep_col, shallow_col, shal * 0.85);
	float edge = 1.0 - smoothstep(0.0, 0.08, depth);
	col = mix(col, scum * (0.6 + 0.6 * drift), edge * 0.5);
	ALBEDO = col;
	ROUGHNESS = mix(rough_deep, rough_shallow, shal) + edge * 0.25 + drift * 0.02;
	METALLIC = 0.0;
	SPECULAR = 0.7;
}
