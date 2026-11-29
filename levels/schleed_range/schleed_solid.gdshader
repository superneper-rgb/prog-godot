// SCHLEEDTECH RANGE 09 solid surface shader: hand-painted PS2-era textures with vertex occlusion (COLOR.a), crevice grime,
// bare-metal roughness breakup from the paint alpha channel, and a warm golden-hour rim highlight.
shader_type spatial;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float rough = 0.65;
uniform float metal = 0.0;
uniform float spec = 0.32;
uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float rim_amt = 0.14;
uniform float emissive_gain = 0.0;

void fragment() {
	vec4 tex = texture(albedo_tex, UV * uv_scale);
	// Paint alpha stores wear: 1.0 = painted surface, 0.2 = chipped bare metal
	float paint = clamp((tex.a - 0.2) / 0.8, 0.0, 1.0);
	float ao = COLOR.a;
	vec3 alb = tex.rgb * tint * COLOR.rgb * mix(0.62, 1.0, ao);
	ALBEDO = alb;
	ROUGHNESS = mix(clamp(rough * 0.45, 0.18, 0.9), rough, paint);
	METALLIC = mix(max(metal, 0.55), metal, paint);
	SPECULAR = spec;
	AO = ao;
	AO_LIGHT_AFFECT = 0.35;
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 3.5);
	EMISSION = alb * emissive_gain + vec3(0.95, 0.52, 0.24) * fres * rim_amt * ao;
}
