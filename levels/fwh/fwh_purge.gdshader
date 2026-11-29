// THE FOREMAN's deck purge (levels/fwh/fwh_foreman_view.gd): a floor lane that charges, then goes live. Charging: amber hazard stripes crawling along it, brighter
// as the charge builds and at its edges. Live: a white-blue electric field, a crackle of bright veins that jump every few frames, its edges burning (it must read on
// the Yard's blue floor, which a plain blue tint did not). Additive, unlit, on a unit plane scaled to the lane.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

uniform float live = 0.0;           // 0 charging, 1 live
uniform float charge = 0.0;         // 0..1 while charging
uniform vec2 size = vec2(54.0, 14.0);   // the lane in metres (for stripes that keep their width)
uniform vec3 amber : source_color = vec3(1.0, 0.55, 0.1);
uniform vec3 volt : source_color = vec3(0.55, 0.85, 1.0);

float h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 m = UV * size;                                         // metres along / across
	vec2 e2 = min(UV, 1.0 - UV) * size;
	float edge = 1.0 - smoothstep(0.0, 0.6, min(e2.x, e2.y));   // a bright rim 0.6 m in
	vec3 c;
	float a;
	if (live < 0.5) {
		float stripe = step(0.5, fract((m.x + m.y) * 0.25 - TIME * 1.5));
		float pulse = 0.6 + 0.4 * sin(TIME * 14.0);
		a = (0.05 + 0.22 * charge * stripe * pulse) + edge * (0.25 + 0.5 * charge);
		c = amber;
	} else {
		float tick = floor(TIME * 18.0);
		vec2 q = m * vec2(0.35, 0.9) + vec2(tick * 3.1, tick * 1.7);
		float v = abs(n(q) - 0.5) + abs(n(q * 2.3 + 7.0) - 0.5) * 0.5;      // ridged: thin lines where it crosses the middle
		float vein = 1.0 - smoothstep(0.0, 0.1, v);
		float flick = 0.75 + 0.25 * sin(TIME * 61.0) * sin(TIME * 23.0);
		a = (0.34 + vein * 1.3) * flick + edge * 1.3;
		c = mix(volt, vec3(1.0), vein * 0.6);
	}
	ALBEDO = c * a * 1.6;
	ALPHA = 1.0;
}
