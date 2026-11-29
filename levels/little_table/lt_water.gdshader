// THE LITTLE TABLE bioluminescent twilight sea shader:
// translucent turquoise-indigo shallow water with drifting wave crests, cellular caustics, and warm horizon sheen.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform vec3 deep_col : source_color = vec3(0.06, 0.24, 0.38);
uniform vec3 shallow_col : source_color = vec3(0.14, 0.62, 0.66);
uniform vec3 crest_col : source_color = vec3(0.58, 0.96, 0.92);
uniform float opacity = 0.84;

varying vec3 v_world;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wp.x * 0.28 + TIME * 1.45) * 0.07 + cos(wp.z * 0.24 - TIME * 1.15) * 0.06;
	v_world = wp;
}

void fragment() {
	vec2 p = v_world.xz * 0.18;
	float w1 = sin(p.x * 2.1 + TIME * 1.2 + sin(p.y * 1.7 - TIME * 0.8));
	float w2 = cos(p.y * 2.5 - TIME * 1.05 + cos(p.x * 1.9 + TIME * 0.7));
	float crest = smoothstep(0.45, 0.98, 0.5 + 0.25 * (w1 + w2));
	float caustic = smoothstep(0.68, 0.99, abs(sin(p.x * 4.2 + w2 * 1.4) * cos(p.y * 4.2 + w1 * 1.4)));
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.8);

	vec3 base = mix(deep_col, shallow_col, 0.45 + 0.35 * sin(length(v_world.xz) * 0.045));
	base = mix(base, crest_col, crest * 0.28 + caustic * 0.22);
	base = mix(base, vec3(0.95, 0.66, 0.56), fres * 0.55);

	ALBEDO = base;
	ROUGHNESS = 0.16;
	SPECULAR = 0.75;
	EMISSION = crest_col * (caustic * 0.28 + crest * 0.14);
	ALPHA = clamp(opacity + fres * 0.12, 0.0, 0.95);
}
