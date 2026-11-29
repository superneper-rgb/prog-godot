// Sawn timber on a box or a disc (levels/palace: scaffold boards, toe boards and treads, pallets, lumber stacks, sole plates, bearers, ladders, cable drums): the grain laid along the board's
// own length whichever way it lies, each board its own shade and age, the galvanised bands on a scaffold board's ends, worn arrises, mud and cement splash low down, damp. Made for a
// MultiMesh of unit boxes (PalaceKit.Batch): the board's size is read from its transform, so no part needs UVs.
shader_type spatial;

uniform sampler2D wood_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_rough : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.8, 0.66, 0.5);
uniform float variety = 0.3;         // how far one board's shade and age stray from the next
uniform float bands = 0.0;           // 1: galvanised bands on the ends of boards longer than 1.2 m (scaffold boards)
uniform float grime = 1.0;           // mud and cement splash
uniform float base_y = -10.0;        // the ground: the mud splashes up from here
uniform float grain = 1.1;           // metres of board one repeat of the grain covers

varying vec3 l_pos;
varying vec3 l_size;
varying vec3 l_nor;
varying vec3 w_pos;
varying float seed;

float comp(vec3 v, int i) {
	return i == 0 ? v.x : (i == 1 ? v.y : v.z);
}

vec3 axis(int i) {
	return i == 0 ? vec3(1.0, 0.0, 0.0) : (i == 1 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0));
}

int long_axis(vec3 s) {
	return s.x >= s.y ? (s.x >= s.z ? 0 : 2) : (s.y >= s.z ? 1 : 2);
}

int face_axis(vec3 n) {
	vec3 a = abs(n);
	return a.x > a.y ? (a.x > a.z ? 0 : 2) : (a.y > a.z ? 1 : 2);
}

void vertex() {
	l_size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	l_pos = VERTEX * l_size;
	l_nor = NORMAL;
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	seed = fract(sin(dot(MODEL_MATRIX[3].xyz, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	// the normal map's axes follow the grain: across the board, then along it
	int la = long_axis(l_size);
	int na = face_axis(NORMAL);
	int aa = na == la ? (la + 1) % 3 : 3 - na - la;
	TANGENT = axis(aa);
	BINORMAL = axis(na == la ? 3 - na - aa : la);
}

void fragment() {
	int la = long_axis(l_size);
	int na = face_axis(l_nor);
	bool end_grain = na == la;
	int aa = end_grain ? (la + 1) % 3 : 3 - na - la;
	float along = comp(l_pos, la);
	float across = comp(l_pos, aa);
	vec2 uv = end_grain ? vec2(across, comp(l_pos, 3 - na - aa)) * 3.0 + seed : vec2(across / grain + seed * 5.3, along / grain + seed * 11.7);
	vec3 a = texture(wood_alb, uv).rgb;
	float rough = texture(wood_rough, uv).r;
	vec3 nm = texture(wood_nor, uv).rgb;
	// each board its own: lighter or darker, fresher (yellower) or older (greyer)
	float s2 = fract(seed * 7.13);
	a *= tint * 2.1 * mix(1.0 - variety, 1.0 + variety * 0.6, seed);
	float grey = dot(a, vec3(0.3, 0.59, 0.11));
	a = mix(a, vec3(grey) * vec3(0.94, 0.97, 1.03), s2 * variety * 1.6);
	if (end_grain) {
		a *= 0.62;
	}
	// the arrises worn pale
	float e = comp(l_size, aa) * 0.5 - abs(across);
	a = mix(a, a * 1.4, (1.0 - smoothstep(0.0, 0.014, e)) * 0.55);
	// a scaffold board's galvanised end bands
	float le = comp(l_size, la);
	float de = le * 0.5 - abs(along);
	float band = bands * step(1.2, le) * step(de, 0.055) * step(0.012, de);
	// mud splashed up from the ground, cement and plaster flecks, a damp shine
	float nn = texture(noise_tex, w_pos.xz * 0.35 + w_pos.y * 0.21).r;
	float n2 = texture(noise_tex, w_pos.xz * 1.9 + w_pos.yy * vec2(1.3, 0.7)).r;
	float muck = grime * clamp(smoothstep(base_y + 1.0, base_y, w_pos.y) * 0.9 + smoothstep(0.62, 0.82, nn) * 0.45, 0.0, 1.0);
	a = mix(a, vec3(0.12, 0.095, 0.075), muck * 0.7);
	float cem = grime * smoothstep(0.72, 0.77, n2) * smoothstep(0.35, 0.65, nn);
	a = mix(a, vec3(0.5, 0.5, 0.48), cem * 0.75);
	rough = mix(rough, 0.95, cem);
	a = mix(a, vec3(0.36, 0.37, 0.39), band);
	ALBEDO = a;
	ROUGHNESS = mix(clamp(rough * 0.85, 0.3, 1.0), 0.45, band);
	METALLIC = band * 0.8;
	NORMAL_MAP = mix(nm, vec3(0.5, 0.5, 1.0), band);
}
