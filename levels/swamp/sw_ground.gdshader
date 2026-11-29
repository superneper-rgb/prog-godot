// The swamp's floor (levels/swamp/sw_ground.gd): dark violet-brown mud, blue-green moss on the dry tops, a wet gloss at the waterline, paler trodden mud on the causeways and the
// train's furrow, and specks of glowing moss. Vertex colour: r wet, g moss, b trodden, a glow specks. Big painted patches, not fine noise: the PS2 look reads in the shapes.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 mud : source_color = vec3(0.075, 0.06, 0.07);
uniform vec3 mud2 : source_color = vec3(0.11, 0.085, 0.08);
uniform vec3 moss : source_color = vec3(0.05, 0.11, 0.1);
uniform vec3 moss2 : source_color = vec3(0.09, 0.17, 0.13);
uniform vec3 trod : source_color = vec3(0.16, 0.13, 0.12);
uniform vec3 wet : source_color = vec3(0.03, 0.035, 0.045);
uniform vec3 speck : source_color = vec3(0.35, 1.0, 0.8);
uniform float speck_energy = 1.1;
uniform float bump = 0.9;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wp.xz;
	float n0 = texture(noise_tex, uv * 0.021).r;
	float n1 = texture(noise_tex, uv * 0.083 + 0.37).r;
	float n2 = texture(noise_tex, uv * 0.31 + 0.71).r;
	vec3 m = mix(mud, mud2, smoothstep(0.35, 0.7, n0 * 0.7 + n1 * 0.3));
	vec3 g = mix(moss, moss2, smoothstep(0.4, 0.75, n1 * 0.6 + n2 * 0.4));
	float mk = smoothstep(0.35, 0.65, COLOR.g + (n1 - 0.5) * 0.6);
	vec3 col = mix(m, g, mk);
	col = mix(col, trod * (0.8 + 0.4 * n2), smoothstep(0.2, 0.8, COLOR.b));
	float w = smoothstep(0.2, 0.9, COLOR.r + (n2 - 0.5) * 0.25);
	col = mix(col, wet, w * 0.75);
	ALBEDO = col;
	ROUGHNESS = mix(0.88 - mk * 0.05, 0.22, w);
	SPECULAR = mix(0.3, 0.6, w);
	NORMAL_MAP = texture(noise_nrm, uv * 0.12).xyz;
	NORMAL_MAP_DEPTH = bump * (1.0 - w * 0.6);
	// glowing moss specks: small cells that pulse very slowly, only where a says
	float cell = texture(noise_tex, uv * 0.9 + 0.13).r;
	float s = smoothstep(0.8, 0.84, cell) * COLOR.a;
	EMISSION = speck * s * speck_energy * (0.75 + 0.25 * sin(TIME * 0.7 + n0 * 30.0));
}
