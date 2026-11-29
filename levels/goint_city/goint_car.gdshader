// GOINT CITY's sky traffic (goint_air.gd): hover pods flying their lanes, evenly spaced, nobody overtaking (GOINT's order). One MultiMesh holds every pod; each pod's lane and place on
// it are in its INSTANCE_CUSTOM and this shader flies it, so the CPU never touches a pod:
//   a ring lane round the statue: (radius > 50, height, start metres, speed m/s, its sign the way round)
//   a straight lane across the city through the statue: (bearing in radians < 7, height, start metres, speed, its sign the way along); pods keep right, so each line is two lanes
// The pod is modelled nose along +z. part picks the surface: 0 paint, 1 trim, 2 canopy, 3 thrusters and under-glow.
shader_type spatial;

#include "res://levels/goint_city/goint.gdshaderinc"

uniform int part = 0;
uniform float half_len = 1150.0;      // a straight lane runs this far either side of the statue
uniform vec3 paint_a : source_color = vec3(0.95, 0.94, 0.9);
uniform vec3 paint_b : source_color = vec3(0.24, 0.6, 1.0);
uniform vec3 paint_c : source_color = vec3(1.0, 0.55, 0.16);
uniform vec3 paint_d : source_color = vec3(1.0, 0.81, 0.45);
uniform vec3 trim : source_color = vec3(1.0, 0.81, 0.45);
uniform vec3 glow : source_color = vec3(0.24, 0.6, 1.0);

varying float seed;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	seed = fract(float(INSTANCE_ID) * 0.6180339 + c.z * 0.013);
	float h = c.y + sin(TIME * 1.1 + c.z * 0.37) * 0.3;
	vec3 pos;
	vec3 fwd;
	vec3 up = vec3(0.0, 1.0, 0.0);
	float sc = 1.0;
	if (c.x > 50.0) {
		float a = (c.z + TIME * c.w) / c.x;
		vec3 out_ = vec3(sin(a), 0.0, cos(a));
		pos = out_ * c.x + vec3(0.0, h, 0.0);
		fwd = vec3(cos(a), 0.0, -sin(a)) * sign(c.w);
		up = normalize(up - out_ * 0.14);       // banked into the turn
	} else {
		float s = mod(c.z + TIME * abs(c.w), 2.0 * half_len) - half_len;
		vec3 dir = vec3(sin(c.x), 0.0, cos(c.x)) * sign(c.w);
		vec3 right = vec3(-dir.z, 0.0, dir.x);
		pos = dir * s + right * 6.0 + vec3(0.0, h, 0.0);
		fwd = dir;
		sc = 1.0 - smoothstep(half_len - 150.0, half_len - 10.0, abs(s));     // they come and go far out in the haze
	}
	vec3 side = normalize(cross(up, fwd));
	up = cross(fwd, side);
	mat3 b = mat3(side, up, fwd);
	VERTEX = pos + b * (VERTEX * sc);
	NORMAL = b * NORMAL;
	TANGENT = b * TANGENT;
}

void fragment() {
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 rv = goint_reflect_world(VIEW, NORMAL, INV_VIEW_MATRIX);
	vec3 env = goint_sky_rough(rv, 0.12);
	if (part == 0) {
		vec3 paint = seed < 0.55 ? paint_a : (seed < 0.72 ? paint_b : (seed < 0.86 ? paint_c : paint_d));
		ALBEDO = paint * COLOR.rgb;
		ROUGHNESS = 0.18;
		SPECULAR = 0.6;
		AO = COLOR.a;
		EMISSION = env * goint_fresnel(0.05, ndv) * COLOR.a;
	} else if (part == 1) {
		ALBEDO = trim;
		METALLIC = 1.0;
		ROUGHNESS = 0.25;
		EMISSION = mix(env, vec3(dot(env, vec3(0.3, 0.5, 0.2))) * 1.1, 0.65) * trim * 0.6;
	} else if (part == 2) {
		ALBEDO = vec3(0.02, 0.03, 0.05);
		ROUGHNESS = 0.05;
		SPECULAR = 0.6;
		EMISSION = env * (0.15 + goint_fresnel(0.06, ndv) * 0.9);
	} else {
		ALBEDO = vec3(0.0);
		EMISSION = glow * 3.0;
	}
}
