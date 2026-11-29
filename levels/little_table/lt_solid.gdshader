// THE LITTLE TABLE solid surface shader: painted PS2 surfaces with vertex AO (COLOR.a),
// paint-wear specular contrast from texture alpha, cool violet crevices, and warm lantern rim light.
shader_type spatial;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float rough = 0.62;
uniform float metal = 0.0;
uniform float spec = 0.36;
uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float rim_amt = 0.16;
uniform float emissive_gain = 0.0;

void fragment() {
	vec4 tex = texture(albedo_tex, UV * uv_scale);
	float paint = clamp((tex.a - 0.2) / 0.8, 0.0, 1.0);
	float ao = COLOR.a;
	vec3 alb = tex.rgb * tint * COLOR.rgb * mix(0.58, 1.0, ao);
	ALBEDO = alb;
	ROUGHNESS = mix(clamp(rough * 0.48, 0.18, 0.9), rough, paint);
	METALLIC = mix(max(metal, 0.45), metal, paint);
	SPECULAR = spec;
	AO = ao;
	AO_LIGHT_AFFECT = 0.38;
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 3.2);
	EMISSION = alb * emissive_gain + vec3(0.76, 0.54, 0.92) * fres * rim_amt * ao;
}
