// Debris netting tied to the scaffold's outside (levels/palace/palace_dress.gd): a knitted mesh you can see through, its threads drawn from the UV (metres) and fading to an even veil
// with distance so it never shimmers, lit from both sides and glowing a little where a lamp is behind it. Sagging and creased by its mesh, stained low down.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled;

uniform vec3 color : source_color = vec3(0.1, 0.26, 0.2);
uniform float opacity = 0.62;        // the veil's cover from afar
uniform float pitch = 0.012;         // metres between threads
uniform float thread = 0.18;         // how much of each cell its threads cover (each way, 0..0.5)
uniform float gap = 0.12;            // what shows between the threads: netting's knit, nothing for a welded mesh
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 g = UV / pitch;
	vec2 fw = fwidth(g);
	vec2 f = abs(fract(g) - 0.5);
	vec2 th = smoothstep(vec2(thread) + fw, vec2(thread) - fw, 0.5 - f);
	float wire = max(th.x, th.y);
	float far = smoothstep(0.25, 0.6, max(fw.x, fw.y));
	float n = texture(noise_tex, UV * 0.11).r;
	ALBEDO = color * (0.75 + 0.5 * n);
	ROUGHNESS = 0.85;
	BACKLIGHT = color * 0.6;
	ALPHA = mix(mix(gap, 0.95, wire), opacity, far) * (0.85 + 0.3 * n);
}
