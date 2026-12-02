// UNDER THE WATER (fx/underwater.gd, 2026-11-29): a full-screen pass drawn while the camera is below a world's water. Murk that swallows the distance (each level sets its
// colour and how far you see), the surface seen from underneath (a bright window straight up, a dull silver mirror further out, both rippling), soft shafts of light from
// above that fade with depth, a slow wobble, and the edges closing in and pulsing as the air runs out (the only sign of it: no meter).
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float surface_y = 0.0;
uniform vec3 murk : source_color = vec3(0.05, 0.12, 0.14);
uniform vec3 deep : source_color = vec3(0.01, 0.02, 0.03);
uniform vec3 sky_glow : source_color = vec3(0.35, 0.45, 0.55);
uniform float vis = 12.0;            // metres to where the murk has taken two thirds of it
uniform float air = 1.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);      // (a 2 x 2 quad: the whole screen, whatever the camera)
}

void fragment() {
	vec2 wob = (texture(noise_tex, SCREEN_UV * 1.7 + vec2(TIME * 0.031, TIME * 0.023)).rg - 0.5) * 0.007;
	vec2 uv = clamp(SCREEN_UV + wob, vec2(0.001), vec2(0.999));
	float d = texture(depth_tex, uv).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, d, 1.0);
	vp.xyz /= vp.w;
	float dist = length(vp.xyz);
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 dir = normalize((INV_VIEW_MATRIX * vec4(vp.xyz, 0.0)).xyz);
	vec3 col = min(textureLod(screen_tex, uv, 0.0).rgb, vec3(1.2));      // (no glints off things under the water: the light down here is soft)
	float below = max(surface_y - cam.y, 0.0);
	// the surface from underneath
	if (dir.y > 0.001) {
		float ts = (surface_y - cam.y) / dir.y;
		if (ts < dist) {
			dist = ts;
			vec3 hit = cam + dir * ts;
			float n = texture(noise_tex, hit.xz * 0.07 + vec2(TIME * 0.02, -TIME * 0.015)).r;
			float n2 = texture(noise_tex, hit.xz * 0.19 - vec2(TIME * 0.035, TIME * 0.01)).g;
			float window = smoothstep(0.6, 0.9, dir.y);       // Snell's window: straight up the light comes through
			vec3 mirror = murk * 1.8;
			col = mix(mirror, sky_glow, window) * (0.7 + 0.6 * n * n2 * 2.0);
		}
	}
	float fog = 1.0 - exp(-dist / vis);
	vec3 water = mix(murk, deep, clamp(below / 14.0, 0.0, 1.0));
	col = mix(min(col, vec3(0.7)) * vec3(0.38, 0.6, 0.55), water, fog);      // (the moon hardly reaches the bottom: what is down here is dim and green)
	// light from above, in soft shafts that move with the surface and fade the deeper you are
	float up = max(dir.y, 0.0);
	float shaft = pow(up, 1.6) * smoothstep(0.35, 0.8, texture(noise_tex, vec2(dir.x * 2.2 + TIME * 0.012, dir.z * 2.2 - TIME * 0.009)).r);
	col += sky_glow * shaft * 0.35 * exp(-below * 0.18);
	// the air running out: the edges close in and pulse with his heart
	float low = clamp((0.35 - air) / 0.35, 0.0, 1.0);
	vec2 c = SCREEN_UV - 0.5;
	float beat = 0.5 + 0.5 * sin(TIME * (5.0 + 4.0 * low));
	float vig = smoothstep(0.22, 0.75, length(c) * (1.0 + low * 0.6)) * (0.3 + low * (0.55 + 0.3 * beat));
	col *= 1.0 - clamp(vig, 0.0, 0.95);
	ALBEDO = col;
}
