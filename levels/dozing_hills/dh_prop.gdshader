// THE DOZING HILLS' props (dh_props.gd and friends), lit the PS1 way: one light per vertex (Gouraud), worked out in the vertex stage from the low sun and the sky's
// colour above and the grass's below, then interpolated across the polygon; no per-pixel light, no shadows. The vertex colour is the object's own tint, the texture
// (point-sampled, no filtering) its surface. map_mode: 0 none, 1 round an object's Y axis (towers, trunks), 2 boxed on the object's own axes (canopies, stones),
// 3 boxed in the world. Far off the texture goes and only the tint and the light stay, as the originals' far meshes were untextured. lit 0: the vertex colour
// as it is (glowing windows, the sky).
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, specular_disabled;

uniform sampler2D tex : source_color, filter_nearest, repeat_enable, hint_default_white;
uniform vec3 tex_avg : source_color = vec3(1.0);
uniform int map_mode = 0;
uniform vec2 tex_scale = vec2(1.0, 1.0);
uniform vec2 scroll = vec2(0.0);
uniform vec3 sun_dir = vec3(-0.78, 0.36, 0.51);
uniform vec3 sun_col : source_color = vec3(1.0, 0.82, 0.62);
uniform vec3 sky_col : source_color = vec3(0.62, 0.52, 0.8);
uniform vec3 ground_col : source_color = vec3(0.42, 0.48, 0.32);
uniform float lit = 1.0;
uniform float gain = 1.0;
uniform float fade_start = 45.0;
uniform float fade_end = 85.0;
uniform float sway = 0.0;              // metres a tree's crown moves in the wind, at 6 m up

varying vec3 vlight;
varying vec3 opos;
varying vec3 onrm;
varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	opos = VERTEX;
	onrm = NORMAL;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float k = max(dot(wnrm, normalize(sun_dir)), 0.0);
	vec3 amb = mix(ground_col, sky_col, wnrm.y * 0.5 + 0.5);
	vlight = mix(vec3(1.0), amb + sun_col * k, lit) * gain;
	vec3 v = VERTEX;
	if (sway > 0.0) {
		vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float h = max(v.y, 0.0) / 6.0;
		v.x += sway * h * h * sin(TIME * 1.1 + base.x * 0.3 + base.z * 0.2);
		v.z += sway * 0.6 * h * h * sin(TIME * 0.9 + base.z * 0.3);
	}
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(v, 1.0);
}

void fragment() {
	vec3 t = vec3(1.0);
	if (map_mode != 0) {
		vec2 uv;
		if (map_mode == 1) {
			uv = vec2((atan(opos.z, opos.x) / 6.2831853 + 0.5) * tex_scale.x, -opos.y * tex_scale.y);
		} else {
			vec3 p = map_mode == 2 ? opos : wpos;
			vec3 n = abs(map_mode == 2 ? onrm : wnrm);
			uv = (n.y > max(n.x, n.z) ? p.xz : (n.x > n.z ? p.zy : p.xy)) * tex_scale;
			if (n.y <= max(n.x, n.z)) {
				uv.y = -uv.y;
			}
		}
		uv += scroll * TIME;
		vec3 tc = texture(tex, uv).rgb;
		float f = smoothstep(fade_start, fade_end, length(wpos - CAMERA_POSITION_WORLD));
		t = mix(tc, tex_avg, f);
	}
	ALBEDO = t * COLOR.rgb * vlight;
}
