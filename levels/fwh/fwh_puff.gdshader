// FOINT WAREHOUSE (slice): soft fire, smoke and steam (levels/fwh/fwh_puffs.gd). Each instance is one puff: its whole life is worked out here from what it was born with, so a puff costs no script after
// the call that made it. Premultiplied: COLOR.a is how much it covers (smoke), custom.x how much it only adds (fire).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float now = 0.0;

varying vec4 v_c;
varying vec3 v_k;      // add, how old (0..1), seed
varying vec2 v_q;

void vertex() {
	vec3 p0 = MODEL_MATRIX[3].xyz;
	vec3 vel = MODEL_MATRIX[0].xyz;
	vec3 sz = MODEL_MATRIX[1].xyz;       // life, size when born, size when gone
	vec3 fl = MODEL_MATRIX[2].xyz;       // when born, rise m/s, drag
	float t = now - fl.x;
	float u = t / max(sz.x, 0.01);
	float seed = fract(fl.x * 7.31 + p0.x * 1.7 + p0.z * 3.3 + vel.x);
	if (u < 0.0 || u >= 1.0) {
		VERTEX = vec3(0.0);
	} else {
		float drag = max(fl.z, 0.05);
		vec3 c = p0 + vel * (1.0 - exp(-drag * t)) / drag + vec3(0.0, fl.y * t, 0.0);
		float s = mix(sz.y, sz.z, 1.0 - (1.0 - u) * (1.0 - u)) * 0.5;
		float a = seed * 6.2831853 + (seed - 0.5) * 1.6 * t;
		vec2 q = VERTEX.xy * 2.0;
		vec2 r = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a));
		VERTEX = (VIEW_MATRIX * vec4(c, 1.0)).xyz + vec3(q * s, 0.0);
		v_q = r;
	}
	v_c = COLOR;
	v_k = vec3(INSTANCE_CUSTOM.x, clamp(u, 0.0, 1.0), seed);
}

void fragment() {
	float r = length(v_q);
	float n = texture(noise, v_q * 0.24 + vec2(v_k.z * 7.0, v_k.z * 3.0 - v_k.y * 0.12)).r;
	float n2 = texture(noise, v_q * 0.55 - vec2(v_k.z * 5.0, v_k.y * 0.2)).r;
	float body = (n * 0.65 + n2 * 0.35 - 0.5) * 1.25;
	float a = smoothstep(1.0, 0.42, r - body * 0.55);
	// it comes apart as it ages
	a *= smoothstep(v_k.y * 1.1 - 0.35, v_k.y * 1.1 + 0.15, n * 0.6 + n2 * 0.4 + 0.12) * smoothstep(1.0, 0.75, r);
	float fade = (1.0 - v_k.y) * smoothstep(0.0, 0.06, v_k.y + 0.02);
	vec3 hot = v_c.rgb * mix(vec3(1.0), vec3(1.0, 0.42, 0.2), smoothstep(0.15, 0.8, v_k.y + r * 0.35));       // fire cools to red at its edges and as it dies
	vec3 cool = v_c.rgb * (0.72 + 0.42 * clamp(0.5 - v_q.y * 0.5 + body * 0.6, 0.0, 1.0));
	float cover = v_c.a * a * fade * (1.0 - v_k.x);
	ALBEDO = cool * cover + hot * a * fade * v_k.x * v_c.a;
	ALPHA = cover;
}
