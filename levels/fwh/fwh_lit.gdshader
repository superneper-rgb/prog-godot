// FOINT WAREHOUSE (slice): what moves (doors' leaves, parcels, the sorter, loaders): the same painted textures, shaded by its own hollows (COLOR, baked) and lit by the room's real lamps.
// UV2.x marks a chamfer.
shader_type spatial;
render_mode cull_back, shadows_disabled, diffuse_lambert;

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float gloss = 0.2;
uniform float edge_light = 0.5;
uniform vec3 paint : source_color = vec3(0.0);      // (fwh_surface.gdshaderinc)
uniform float paint_k = 0.0;
uniform float lift = 0.0;        // a little of its own light, for what must read in the dark
uniform vec3 hot : source_color = vec3(0.0);

void fragment() {
	vec4 t = texture(tex, UV);
	if (paint_k > 0.0) {
		float mean = max(dot(textureLod(tex, vec2(0.5), 12.0).rgb, vec3(0.3, 0.5, 0.2)), 0.005);
		t.rgb = mix(t.rgb, min(paint * (dot(t.rgb, vec3(0.3, 0.5, 0.2)) / mean), vec3(0.95)), paint_k);
	}
	vec3 base = mix(t.rgb, min(t.rgb * 1.5 + 0.05, vec3(0.95)), UV2.x * edge_light);
	float bare = clamp((1.0 - t.a) * 1.25, 0.0, 1.0);
	float ao = clamp(COLOR.r * COLOR.r * 4.0, 0.0, 1.0);
	ALBEDO = base * mix(0.3, 1.0, ao);
	AO = mix(0.4, 1.0, ao);
	ROUGHNESS = clamp(0.75 - gloss * 0.6 - bare * 0.2, 0.25, 1.0);
	METALLIC = bare * 0.6;
	SPECULAR = 0.4;
	EMISSION = base * lift + hot;
}
