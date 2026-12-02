// Opening cutscene rain streaks: wraps in a 34 x 24 x 34 box around the camera, clips cleanly under a shelter/awning box (no RainCover raycast needed).
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, skip_vertex_transform, cull_disabled;

#include "res://levels/shaders/common.gdshaderinc"

uniform float speed = 25.0;
uniform float len = 0.85;
uniform float slant = 0.08;
uniform float drift = -0.05;
uniform float opacity = 0.36;
uniform float width = 0.0065;
uniform float below = 8.0;
uniform vec4 roof_box = vec4(1000.0, 1000.0, 1000.0, 1000.0); // x0, z0, x1, z1
uniform float roof_y = 2.6;
uniform float floor_y = 0.0;

varying float v_y;
varying float v_cut;
varying float v_a;
varying vec2 v_uv;

float hash(float n) {
	return fract(sin(n) * 43758.5453123);
}

void vertex() {
	vec3 b = VERTEX;
	float h = hash(dot(b, vec3(12.9898, 78.233, 37.719)));
	vec3 cam = CAMERA_POSITION_WORLD;
	float fall = TIME * speed * (0.88 + 0.24 * h);
	float y0 = cam.y - below;
	vec3 p = vec3(
		cam.x + mod(b.x + fall * drift - cam.x + 17.0, 34.0) - 17.0,
		y0 + mod(b.y - fall - y0, 24.0),
		cam.z + mod(b.z - cam.z + 17.0, 34.0) - 17.0
	);
	vec3 a = vec3(slant, len, 0.0) * (0.8 + 0.4 * hash(h * 7.13));
	vec3 mid = p + a * 0.5;
	vec3 to_cam = cam - mid;
	float dist = max(length(to_cam), 0.05);
	vec3 side = cross(a, to_cam);
	side = length(side) > 1e-5 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	float px = 2.0 * dist / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1]);
	float w = max(width, px * 1.45);
	vec3 q = p + a * UV.y + side * (UV.x * 2.0 - 1.0) * w * 0.5;
	float under = step(roof_box.x, p.x) * step(p.x, roof_box.z) * step(roof_box.y, p.z) * step(p.z, roof_box.w);
	v_cut = mix(floor_y, roof_y, under);
	v_y = q.y;
	v_uv = UV;
	vec2 off = abs(p.xz - cam.xz);
	v_a = (width / w)
		* smoothstep(0.3, 1.3, dist)
		* (1.0 - smoothstep(13.0, 17.0, max(off.x, off.y)))
		* smoothstep(0.0, 1.8, p.y - y0) * (1.0 - smoothstep(22.0, 24.0, p.y - y0))
		* (0.85 + 0.15 * hash(h * 3.71));
	VERTEX = (VIEW_MATRIX * vec4(q, 1.0)).xyz;
}

void fragment() {
	if (v_y < v_cut) {
		discard;
	}
	float across = 1.0 - abs(v_uv.x * 2.0 - 1.0);
	float along = smoothstep(0.0, 0.22, v_uv.y) * (1.0 - smoothstep(0.62, 1.0, v_uv.y));
	ALBEDO = srgb_decode(vec3(0.64, 0.70, 0.84));
	ALPHA = clamp(opacity * 2.5 * v_a * smoothstep(0.0, 0.85, across) * along, 0.0, 0.62);
}
