// The swamp's floor (levels/swamp/sw_ground.gd): dark violet-brown mud, blue-green moss on the dry tops, a wet gloss at the waterline, paler trodden mud on the causeways and the
// train's furrow, and specks of glowing moss. Vertex colour: r wet, g moss, b trodden, a glow specks. Big painted patches, not fine noise: the PS2 look reads in the shapes.
// The regions round the old swamp lean their own way (levels/swamp/sw_looks.gd fills reg_*, 2026-11-30): pale silver clay on the Antler Flats, dusty olive in the Puffball Barrens,
// bone-pale shores at the Drowned Giant, violet peat round the Deep Mere, deep teal moss in the Chorus. The old swamp itself is untouched (no region reaches it).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 mud : source_color = vec3(0.1, 0.085, 0.095);       // (2026-11-30, the user: "slightly too dark": every dry colour about a third lighter; was 0.075, 0.06, 0.07)
uniform vec3 mud2 : source_color = vec3(0.145, 0.118, 0.11);     // (was 0.11, 0.085, 0.08)
uniform vec3 moss : source_color = vec3(0.066, 0.14, 0.126);     // (was 0.05, 0.11, 0.1)
uniform vec3 moss2 : source_color = vec3(0.115, 0.205, 0.16);    // (was 0.09, 0.17, 0.13)
uniform vec3 trod : source_color = vec3(0.2, 0.165, 0.15);       // (was 0.16, 0.13, 0.12)
uniform vec3 wet : source_color = vec3(0.03, 0.035, 0.045);
uniform vec3 speck : source_color = vec3(0.35, 1.0, 0.8);
uniform float speck_energy = 1.1;
uniform float bump = 0.9;
// the regions: centre xz, radius where it is all region, radius where it is gone; mud times rgb and how much moss grows (a); moss times rgb and how many glow specks (a); speck colour
uniform vec4 reg_at[5];
uniform vec4 reg_mud[5];
uniform vec4 reg_moss[5];
uniform vec3 reg_speck[5];

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wp.xz;
	float n0 = texture(noise_tex, uv * 0.021).r;
	float n1 = texture(noise_tex, uv * 0.083 + 0.37).r;
	float n2 = texture(noise_tex, uv * 0.31 + 0.71).r;
	vec3 mud_k = vec3(1.0);
	vec3 moss_k = vec3(1.0);
	float moss_n = 1.0;
	float speck_n = 1.0;
	vec3 spk = speck;
	for (int i = 0; i < 5; i++) {
		vec4 a = reg_at[i];
		if (a.w <= a.z) {
			continue;
		}
		float rw = 1.0 - smoothstep(a.z, a.w, distance(uv, a.xy) * (0.9 + 0.2 * n0));      // (the noise frays the edge: no ring where a region starts)
		if (rw > 0.0) {
			mud_k = mix(mud_k, reg_mud[i].rgb, rw);
			moss_n = mix(moss_n, reg_mud[i].a, rw);
			moss_k = mix(moss_k, reg_moss[i].rgb, rw);
			speck_n = mix(speck_n, reg_moss[i].a, rw);
			spk = mix(spk, reg_speck[i], rw);
		}
	}
	vec3 m = mix(mud, mud2, smoothstep(0.35, 0.7, n0 * 0.7 + n1 * 0.3)) * mud_k;
	vec3 g = mix(moss, moss2, smoothstep(0.4, 0.75, n1 * 0.6 + n2 * 0.4)) * moss_k;
	float mk = smoothstep(0.35, 0.65, COLOR.g * moss_n + (n1 - 0.5) * 0.6);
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
	float s = smoothstep(0.8, 0.84, cell) * min(COLOR.a * speck_n, 1.0);
	EMISSION = spk * s * speck_energy * (0.75 + 0.25 * sin(TIME * 0.7 + n0 * 30.0));
}
