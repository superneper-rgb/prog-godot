// THE CRYSTAL-BACK's crystals (enemies/crystalback_view.gd, 2026-11-30): the DORBATELEPHINIUM grown up through its back plates. Each vertex carries its colour (a deep root to
// a hot tip, as built in tools/crystalback/build.py) and, in alpha, how far along the body its crystal grows (0 the tail .. 1 the crest behind the skull). They glow with
// a slow heartbeat (`glow`), brightest face-on (so each facet reads). Charging, the light runs up its back from the tail to the crest (`wave`, a hot band at its front, lit behind it); dying,
// they go out from the crest down, one by one, flickering at the edge (`dark`).
shader_type spatial;
render_mode cull_back;

instance uniform float glow = 1.0;
instance uniform float wave = 0.0;
instance uniform float dark = 2.0;
instance uniform float flash = 0.0;

varying float v_along;

void vertex() {
	v_along = COLOR.a;
}

float hash(float x) {
	return fract(sin(x * 91.7 + 3.1) * 43758.5453);
}

void fragment() {
	vec3 c = COLOR.rgb;
	float a = v_along;
	float lit = (1.0 - smoothstep(wave - 0.1, wave, a)) * step(0.001, wave);
	float band = exp(-pow((a - wave) / 0.05, 2.0)) * step(0.001, wave) * step(wave, 1.05);
	float gone = smoothstep(dark, dark + 0.015, a);
	float edge = 1.0 - smoothstep(0.0, 0.07, abs(a - dark));
	float fl = step(0.45, hash(floor(a * 97.0) + floor(TIME * 16.0)));
	float alive = (1.0 - gone) * mix(1.0, fl, edge);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = c * mix(0.12, 0.35, alive);
	ROUGHNESS = 0.1;
	SPECULAR = 0.7;
	EMISSION = c * mix(0.25, 2.4, face * face) * glow * (1.0 + 0.9 * lit + 1.6 * band) * alive * 0.3 + vec3(1.0, 0.6, 0.9) * flash * 0.6;
}
