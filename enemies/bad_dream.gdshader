// THE BAD DREAMS drawn the PS1 way (enemies/bad_dream_view.gd puts it on its two models in place of RigidBatch's solid shader; the same batch, the same data texture
// and material table). The light is worked out once per vertex (Gouraud) from the level's low sun and its sky and grass colours, exactly as the level's props do it
// (levels/dozing_hills/dh_prop.gdshader), and interpolated across the polygon: no per-pixel light, no specular, no rim, no shadows. A highlight is paint: it is in
// the vertex colours. A row whose material is unshaded (mat_pbr.z = 4) shows its colour as painted whatever the light: the eyes, the glowing cracks.
// The copy's flash (texel 0, r: the view sets it) whitens the whole body for a moment, the way the old platformers blinked an enemy that was hit.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled, specular_disabled;

uniform sampler2D data : filter_nearest, repeat_disable;
uniform vec4 mat_albedo[24];    // rgb: the row's linear colour (the vertex colour multiplies it)
uniform vec4 mat_pbr[24];       // z: kind: 4 = as painted, anything else = lit
uniform vec3 sun_dir = vec3(-0.78, 0.36, 0.51);
uniform vec3 sun_col : source_color = vec3(1.0, 0.82, 0.62);
uniform vec3 sky_col : source_color = vec3(0.62, 0.52, 0.8);
uniform vec3 ground_col : source_color = vec3(0.42, 0.48, 0.32);
uniform vec3 flash_col : source_color = vec3(1.0, 0.96, 1.0);

const int PARAMS = 11;

varying vec3 v_col;

void vertex() {
	int row = INSTANCE_ID;
	int slot = int(UV2.x + 0.5);
	int m = int(UV2.y + 0.5);
	float flash = texelFetch(data, ivec2(0, row), 0).r;
	int base = PARAMS + slot * 3;
	vec4 r0 = texelFetch(data, ivec2(base, row), 0);
	vec4 r1 = texelFetch(data, ivec2(base + 1, row), 0);
	vec4 r2 = texelFetch(data, ivec2(base + 2, row), 0);
	vec4 h = vec4(VERTEX, 1.0);
	vec3 w = vec3(dot(r0, h), dot(r1, h), dot(r2, h));
	vec3 n = vec3(dot(r0.xyz, NORMAL), dot(r1.xyz, NORMAL), dot(r2.xyz, NORMAL));
	float nl = length(n);
	n = nl > 1e-5 ? n / nl : vec3(0.0, 1.0, 0.0);
	vec3 light = vec3(1.0);
	if (int(mat_pbr[m].z + 0.5) != 4) {
		vec3 wn = normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz);
		float k = max(dot(wn, normalize(sun_dir)), 0.0);
		light = mix(ground_col, sky_col, wn.y * 0.5 + 0.5) + sun_col * k;
	}
	v_col = mix(mat_albedo[m].rgb * COLOR.rgb * light, flash_col, clamp(flash, 0.0, 1.0) * 0.75);
	VERTEX = w;
	NORMAL = n;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	ALBEDO = v_col;
}
