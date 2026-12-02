// Rainy bus window glass for OpeningIntro Act 2A: dark tinted glass with sliding raindrops, wet trails, and soft passing neon reflections.
shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_never, cull_disabled;

#include "res://levels/shaders/common.gdshaderinc"

uniform float u_time = 0.0;
uniform vec3 neon_tint = vec3(0.32, 0.65, 0.95);
uniform float sweep = 0.0;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float drop_layer(vec2 uv, float t, vec2 grid) {
	vec2 st = uv * grid;
	vec2 id = floor(st);
	float col_rnd = h21(vec2(id.x, 17.3));
	st.y += t * (0.35 + col_rnd * 0.45) + col_rnd * 6.28;
	id = floor(st);
	vec2 f = fract(st) - 0.5;
	float n = h21(id);
	float y_off = sin(t * 1.4 + n * 6.28) * 0.16;
	float x_off = (n - 0.5) * 0.42 + sin(st.y * 2.5 + n * 10.0) * 0.06;
	vec2 d = (f - vec2(x_off, y_off)) * vec2(1.0, 0.55);
	float drop = smoothstep(0.18, 0.04, length(d));
	float trail_w = smoothstep(0.09, 0.015, abs(f.x - x_off));
	float trail_y = smoothstep(-0.45, y_off, f.y) * smoothstep(y_off + 0.08, y_off, f.y);
	return max(drop, trail_w * trail_y * 0.35) * step(0.32, n);
}

void fragment() {
	vec2 uv = UV;
	float t = u_time;
	float d1 = drop_layer(uv, t * 0.9, vec2(18.0, 6.0));
	float d2 = drop_layer(uv + vec2(0.37, 0.19), t * 0.55, vec2(32.0, 10.0)) * 0.65;
	float drops = clamp(d1 + d2, 0.0, 1.0);
	float streak = exp(-pow((uv.x - fract(sweep)) * 5.0, 2.0)) * 0.22;
	float grime = smoothstep(0.35, 1.0, abs(uv.y - 0.5) * 2.0) * 0.35;
	vec3 glass = vec3(0.03, 0.04, 0.07) + neon_tint * (0.12 + streak + drops * 0.85);
	ALBEDO = srgb_decode(glass);
	ALPHA = clamp(0.24 + grime + drops * 0.52 + streak * 0.35, 0.0, 0.88);
}
