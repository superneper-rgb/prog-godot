// FOINT WAREHOUSE (slice): the plastic strips hung across a doorway (levels/fwh/fwh_curtains.gd). Each instance is one strip hanging from its origin, facing along its z. Whoever walks through pushes the
// strips in front of them along, drags them over their back and lets them fall; the rest only stir.
shader_type spatial;
render_mode cull_disabled, shadows_disabled, diffuse_lambert;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 bodies[8];        // feet, and how tall
uniform vec4 going[8];         // which way (x, z), and 1 if there is anyone in this slot
uniform vec3 who;              // the player's chest: a strip between him and the camera is seen through

varying float v_k;
varying float v_seed;
varying vec3 v_w;
varying vec3 v_glow;           // the light in the room behind, coming through the plastic
varying vec3 v_back;           // and in the one in front, seen from behind

void vertex() {
	vec3 top = MODEL_MATRIX[3].xyz;
	vec3 n = normalize(MODEL_MATRIX[2].xyz);
	vec3 r = normalize(MODEL_MATRIX[0].xyz);
	float len = length(MODEL_MATRIX[1].xyz);
	float k = -VERTEX.y;                          // 0 at the top .. 1 at the foot
	float seed = fract(sin(dot(top.xz, vec2(12.99, 78.23))) * 43758.5);
	float d = sin(TIME * 1.7 + seed * 6.28 + top.x) * 0.025;
	float side = 0.0;
	for (int i = 0; i < 8; i++) {
		if (going[i].w > 0.5) {
			vec3 to = top - bodies[i].xyz;
			float above = to.y;                           // the body stands this far below the strip's top
			if (above > 0.2 && above < len + 1.0) {
				float way = dot(vec3(going[i].x, 0.0, going[i].y), n) >= 0.0 ? 1.0 : -1.0;
				float lat = dot(to, r);
				float s = dot(to, n) * way;                  // how far ahead of the body the strip hangs
				float push = clamp(0.62 - s, 0.0, 1.15) * smoothstep(-1.5, -0.95, s);
				float near = exp(-lat * lat * 2.6);
				d += push * near * way;
				side += sign(lat) * 0.1 * near * smoothstep(1.2, 0.2, abs(s));
			}
		}
	}
	// it hangs from its top: the foot swings out on an arc
	float a = clamp(d / max(len * 0.55, 0.1), -1.2, 1.2) * smoothstep(0.0, 0.75, k);
	vec3 p = VERTEX;
	vec3 w = top + r * (p.x * length(MODEL_MATRIX[0].xyz) + side * k) - vec3(0.0, 1.0, 0.0) * (k * len * mix(1.0, cos(a), 0.8)) + n * (sin(a) * k * len * 0.55 + p.x * p.x * 0.3);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(n + vec3(0.0, sin(a), 0.0) + r * p.x * 2.4, 0.0)).xyz);
	v_k = k;
	v_seed = seed;
	v_glow = COLOR.rgb;
	v_back = INSTANCE_CUSTOM.rgb;
	v_w = w;
}

float bayer(vec2 p) {
	vec2 a = floor(mod(p, 4.0));
	float x = mod(a.x, 2.0) * 2.0 + mod(a.y, 2.0) * 3.0 - 4.0 * mod(a.x, 2.0) * mod(a.y, 2.0);
	vec2 b = floor(a * 0.5);
	float y = b.x * 2.0 + b.y * 3.0 - 4.0 * b.x * b.y;
	return (x * 4.0 + y + 0.5) / 16.0;
}

void fragment() {
	vec3 to = who - CAMERA_POSITION_WORLD;
	float tt = dot(v_w - CAMERA_POSITION_WORLD, to) / max(dot(to, to), 0.01);
	if (tt > 0.0 && tt < 0.96) {
		float off = length(v_w - CAMERA_POSITION_WORLD - to * tt);
		if (bayer(FRAGCOORD.xy) > smoothstep(0.5, 1.7, off)) {
			discard;
		}
	}
	float across = UV.x * 2.0 - 1.0;
	vec3 t = texture(tex, vec2(UV.x * 0.12 + v_seed, v_k * 1.1 + v_seed * 3.0)).rgb;
	float grey = dot(t, vec3(0.33));
	vec3 c = mix(vec3(0.062, 0.058, 0.066), vec3(0.09, 0.08, 0.086), v_seed) * (0.72 + grey * 1.4);
	float dirt = 1.0 - 0.4 * smoothstep(0.55, 1.0, v_k);          // dirty feet
	float edge = 1.0 - 0.35 * smoothstep(0.78, 1.0, abs(across));
	ALBEDO = c * dirt * edge;
	ROUGHNESS = 0.4;
	SPECULAR = 0.5;
	vec3 behind = FRONT_FACING ? v_glow : v_back;
	EMISSION = behind * dirt * edge * (0.45 + 0.75 * sin(clamp(v_k, 0.0, 1.0) * 2.6 + 0.35)) * mix(0.8, 1.15, v_seed) * (0.85 + 0.3 * smoothstep(0.25, 0.0, abs(across + 0.3)));
}
