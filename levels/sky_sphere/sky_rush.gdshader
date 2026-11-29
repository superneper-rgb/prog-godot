// The Overcurrent's speed on the glass (sky_race_ui.gd puts it over the world, under the instruments): the picture smears outward from the
// middle as the craft goes faster, harder on a boost, a few thin streaks of air rush past the rim, the colours part a little on a boost,
// and a hit flashes the rim. The middle of the frame, where the craft and the road ahead are, stays sharp. (2026-11-21: speed was 36 drawn
// lines. The first cut of this drew a streak in every other lane, bright, from the middle out: it buried the picture.)
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float speed = 0.0;      // 0..1: from cruising to flat out
uniform float boost = 0.0;      // 0..1: the boost in the engine
uniform float hit = 0.0;        // 0..1: something just hit the craft
uniform vec3 streak_tint = vec3(0.7, 0.82, 1.0);
uniform vec3 hit_tint = vec3(1.0, 0.36, 0.12);

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - vec2(0.5, 0.47);
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float r = length(d * vec2(aspect, 1.0)) * 1.25;
	// the smear: eight taps back toward the middle, none there, most at the rim
	float smear = (speed * 0.018 + boost * 0.05) * smoothstep(0.2, 1.0, r);
	float jitter = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 col = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float t = (float(i) + jitter) / 8.0;
		col += texture(screen, uv - d * smear * t).rgb;
	}
	col /= 8.0;
	// a boost parts the colours toward the rim, a little
	float split = boost * 0.0025 * smoothstep(0.4, 1.1, r);
	if (split > 0.0002) {
		col.r = mix(col.r, texture(screen, uv - d * (smear + split)).r, 0.5);
		col.b = mix(col.b, texture(screen, uv - d * (smear - split)).b, 0.5);
	}
	// streaks of air: one short dash to an angular lane, running outward near the rim, only a few lanes at a time
	float ang = atan(d.y, d.x * aspect) / 6.2831853 + 0.5;
	float lanes = 150.0;
	float lane = floor(ang * lanes);
	float seed = fract(sin(lane * 91.73) * 43758.5453);
	float across = abs(fract(ang * lanes) - 0.5);
	float run = fract(TIME * (1.1 + seed * 0.9) * (1.0 + boost * 1.2) + seed * 13.0);
	float head = mix(0.55, 1.3, run);
	float len = (0.04 + 0.08 * speed + 0.12 * boost) * (0.5 + seed);
	float dash = smoothstep(head - len, head - len * 0.25, r) * (1.0 - smoothstep(head - 0.008, head, r));
	float thin = 1.0 - smoothstep(0.0, 0.05, across);
	float lit = step(0.88 - 0.14 * boost, fract(seed * 7.31 + floor(TIME * 1.7 + seed * 5.0) * 0.37));
	float streak = dash * thin * lit * sin(run * 3.14159) * (speed * 0.1 + boost * 0.22) * smoothstep(0.5, 0.85, r);
	col += streak_tint * streak;
	// a boost darkens the rim, a hit flashes it
	col *= 1.0 - boost * 0.2 * smoothstep(0.6, 1.25, r);
	col += hit_tint * hit * 0.45 * smoothstep(0.5, 1.2, r);
	COLOR = vec4(col, 1.0);
}
