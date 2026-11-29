// THE LITTLE TABLE spectral & sympathetic-reality additive shader:
//   mode 0.0: Emerald Glass Sky-Hand (crisp Fresnel outline, rippled glass ribs)
//   mode 1.0: Royal Violet-Gold 20x Titan Echo (spectral silhouette of Prog/Tommy)
//   mode 2.0: Golden/Emerald Sympathetic Tether Beams, Shockwave Rings & Drop Telegraphs
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(0.18, 0.96, 0.62);
uniform float opacity = 0.65;
uniform float mode = 0.0;
uniform float pulse = 0.0;

void fragment() {
	float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 1.85);
	float scan = 0.5 + 0.5 * sin(UV.y * 28.0 - TIME * 4.5);

	if (mode < 0.5) {
		float pat = 0.14 + fres * 0.88 + scan * 0.14 + pulse * 0.35;
		vec3 col = mix(tint, vec3(0.75, 1.0, 0.88), fres * 0.55);
		ALBEDO = col * clamp(pat * opacity, 0.0, 0.95);
		ALPHA = 1.0;
	} else if (mode < 1.5) {
		float band = smoothstep(0.65, 1.0, abs(sin(UV.y * 18.0 - TIME * 7.0)));
		float pat = 0.18 + fres * 0.92 + band * 0.28;
		vec3 col = mix(tint, vec3(1.0, 0.86, 0.42), fres * 0.5 + pulse * 0.4);
		ALBEDO = col * clamp(pat * opacity, 0.0, 0.96);
		ALPHA = 1.0;
	} else {
		float wave = 0.45 + 0.55 * sin(UV.y * 16.0 - TIME * 9.0);
		float edge = smoothstep(0.72, 1.0, abs(UV.y - 0.5) * 2.0);
		float pat = 0.35 + wave * 0.45 + fres * 0.45 + edge * 0.35;
		vec3 col = mix(tint, vec3(1.0, 0.94, 0.72), pulse * 0.45 + fres * 0.25);
		ALBEDO = col * clamp(pat * opacity, 0.0, 0.96);
		ALPHA = 1.0;
	}
}
