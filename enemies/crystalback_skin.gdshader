// THE CRYSTAL-BACK's hide, bone and teeth (enemies/crystalback_view.gd, 2026-11-30). Its look was made in Blender and baked (tools/crystalback/rig.py): the skin (body,
// skull, jaw) into colour and normal maps, everything else (plates, horns, gill flaps, teeth, gums, lids) into its vertex colours, occlusion and all, with its roughness in
// alpha (`vcol`). Just out of the water it is wet (glossier and a shade darker, drying off over a few seconds); a faint violet rim keeps its shape against the swamp's dark;
// a hit flashes it pink-white.
shader_type spatial;
render_mode cull_back;

uniform bool vcol = false;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool use_normal = false;
uniform float normal_k = 0.8;
uniform float rough = 0.42;
uniform float lift = 1.0;                // (the baked colours are the review's, lit by its moon and rim lights: lifted a little to read in the swamp's dark)
uniform vec3 rim_col : source_color = vec3(0.55, 0.45, 0.95);
uniform float rim_k = 0.3;
instance uniform float flash = 0.0;
instance uniform float wet = 0.0;

void fragment() {
	vec3 c;
	float r;
	if (vcol) {
		c = COLOR.rgb;
		r = COLOR.a;
	} else {
		c = texture(albedo_tex, UV).rgb;
		r = rough;
	}
	c *= lift * mix(1.0, 0.82, wet);
	ALBEDO = mix(c, vec3(1.0, 0.72, 0.9), flash * 0.55);
	ROUGHNESS = mix(r, 0.14, wet);
	SPECULAR = 0.5 + 0.25 * wet;
	if (use_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = normal_k;
	}
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = rim_col * fr * rim_k + vec3(1.0, 0.45, 0.8) * flash * 0.7;
}
