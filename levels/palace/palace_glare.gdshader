// A lamp's glare (levels/palace/palace_dress.gd): a soft disc that faces the camera, white at the heart and the lamp's own colour (the MultiMesh instance colour) round it, with a faint
// horizontal streak. Added, never darkening. The instance's scale is its size in metres; the custom data is the way the lamp faces (xyz) and how much that matters (w: 1 a flood that
// only glares when you look into it, 0 a bare bulb). It dims close up so a lamp you walk past does not white out the screen.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled, skip_vertex_transform;

uniform float gain = 1.0;
varying vec2 v_uv;
varying float v_fade;

void vertex() {
	v_uv = VERTEX.xy * 2.0;
	vec3 c = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 to_cam = normalize(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz);
	float face = mix(1.0, smoothstep(0.05, 0.75, dot(normalize(INSTANCE_CUSTOM.xyz + vec3(0.0, 1e-4, 0.0)), to_cam)), INSTANCE_CUSTOM.w);
	v_fade = smoothstep(1.5, 7.0, -c.z) * face;
	VERTEX = c + vec3(VERTEX.x * s * 2.4, VERTEX.y * s, 0.0);
}

void fragment() {
	vec2 p = v_uv * vec2(2.4, 1.0);
	float d = length(p);
	float core = exp(-d * d * 18.0);
	float halo = exp(-d * 3.2) * 0.35;
	float streak = exp(-abs(v_uv.y) * 22.0) * (1.0 - smoothstep(0.0, 1.0, abs(v_uv.x))) * 0.22;
	float rim = 1.0 - smoothstep(0.8, 1.0, max(abs(v_uv.x), abs(v_uv.y)));
	ALBEDO = mix(COLOR.rgb, vec3(1.0), core * 0.7) * (core + halo + streak) * gain * v_fade * rim;
}
