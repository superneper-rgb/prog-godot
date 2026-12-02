// THE DOZING HILLS' ground (dh_ground.gd), drawn the way the PS1 Spyro games drew theirs: one small soft tile to a polygon, point-sampled, multiplied by Gouraud
// vertex colours that carry all the light (painted in dh_ground.gd: warm where the low sun reaches, the sky's violet where a cliff shades it, dark at the foot of
// every wall, bright on every lip). No real-time light, no shadows. One material a surface (grass, path, sand, rock, stone): which surface a polygon has is decided
// when the land is built, so surfaces change on polygon edges and never across one. Far off the tile goes and the painted colour stays: the originals drew
// distant ground as untextured low-poly meshes (Spyro-Scope shows each level's far and near meshes).
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, specular_disabled;

uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec3 avg : source_color = vec3(0.4, 0.68, 0.27);
uniform float fade_start = 36.0;
uniform float fade_end = 66.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec3 t = texture(tex, UV).rgb;
	float f = smoothstep(fade_start, fade_end, length(wpos - CAMERA_POSITION_WORLD));
	t = mix(t, avg, f);
	ALBEDO = t * COLOR.rgb * 2.0;      // the PS1's texture x vertex colour: a vertex colour of one half leaves the tile as it is
}
