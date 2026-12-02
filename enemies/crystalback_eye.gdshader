// THE CRYSTAL-BACK's eyes (enemies/crystalback_view.gd, 2026-11-30): the iris drawn from each eyeball's iris coordinates (UV: across and up the eye as it looks, -1..1; the back
// of the ball at 2, 2; V turned over by glTF), as the review model drew it (tools/crystalback/build.py eye_mat): a hot sulphur-gold middle going to ember at the edge, streaked, a dark ring round
// it, a vertical black slit, wet. `slit` narrows the pupil (it narrows as it charges and goes wide as it dies); `eye_glow` dims it.
shader_type spatial;
render_mode cull_back;

instance uniform float slit = 1.0;
instance uniform float eye_glow = 1.0;

// (linear values of the review model's sRGB stops)
vec3 iris(float r) {
	vec3 c = mix(vec3(1.0, 0.888, 0.351), vec3(0.888, 0.479, 0.013), smoothstep(0.0, 0.3, r));
	c = mix(c, vec3(0.392, 0.0648, 0.003), smoothstep(0.3, 0.55, r));
	c = mix(c, vec3(0.0423, 0.0044, 0.0012), smoothstep(0.55, 0.66, r));
	return mix(c, vec3(0.0037, 0.0018, 0.0018), smoothstep(0.66, 0.74, r));
}

void fragment() {
	vec2 q = vec2(UV.x, 1.0 - UV.y);      // (glTF turns V over)
	float r = length(q);
	vec3 c = iris(r);
	c *= mix(0.72, 1.0, sin(atan(q.y, q.x) * 23.0) * 0.5 + 0.5);
	float w = mix(0.13, 0.0, clamp(q.y * q.y / 0.46, 0.0, 1.0)) * slit;
	float s = 1.0 - smoothstep(w - 0.012, w + 0.012, abs(q.x));
	s *= step(r, 0.8);
	c = mix(c, vec3(0.0006, 0.0003, 0.0006), s);
	ALBEDO = c;
	EMISSION = c * 1.6 * eye_glow;
	ROUGHNESS = 0.04;
	SPECULAR = 0.8;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.02;
}
