// FOINT WAREHOUSE (slice): the city's ground far below (levels/fwh/fwh_outside.gd): near-black blocks, wet streets between them with their lamps and a little traffic, all of it going into the lit mist the
// towers stand in. Quiet on purpose: it is what is under the skyline, not a thing to look at.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 mist : source_color = vec3(0.15, 0.10, 0.21);
uniform vec3 block_c : source_color = vec3(0.045, 0.036, 0.065);
uniform vec3 street_c : source_color = vec3(0.075, 0.055, 0.11);

varying vec3 w;

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// the lamps and cars of the street that runs along `along`; off: metres off its middle
vec3 street(float off, float along, float id) {
	float ao = abs(off);
	float busy = h1(vec2(id, 3.7));
	float seg = floor(along / 21.0);
	vec2 l = vec2(ao - 5.6, (fract(along / 21.0) - 0.5) * 21.0);
	float on = step(0.3, h1(vec2(seg, id + sign(off))));
	vec3 c = mix(vec3(0.62, 0.36, 0.62), vec3(0.8, 0.5, 0.45), busy) * (exp(-dot(l, l) * 0.5) * 0.5 + exp(-dot(l, l) * 0.03) * 0.1) * on;
	float dir = sign(off);
	float s = along * dir + TIME * (12.0 + 6.0 * h1(vec2(id, dir)));
	vec2 q = vec2(ao - 2.4, (fract(s / 17.0) - 0.5) * 17.0);
	c += (dir > 0.0 ? vec3(0.6, 0.66, 0.75) : vec3(0.75, 0.08, 0.05)) * exp(-dot(q, q) * 0.8) * step(1.0 - busy * 0.5, h1(vec2(floor(s / 17.0), id)));
	return c * (0.35 + 0.65 * busy);
}

void fragment() {
	float d = length(w.xz - CAMERA_POSITION_WORLD.xz);
	vec2 p = mat2(vec2(0.956, 0.292), vec2(-0.292, 0.956)) * w.xz;
	vec2 cell = vec2(96.0, 68.0);
	vec2 id = floor(p / cell + 0.5);
	vec2 o = (fract(p / cell + 0.5) - 0.5) * cell;
	float sx = 1.0 - smoothstep(6.0, 8.0, abs(o.x));
	float sz = 1.0 - smoothstep(6.0, 8.0, abs(o.y));
	vec2 b = floor(p / cell);
	vec3 c = mix(block_c * (0.6 + 0.8 * h1(b)), street_c, max(sx, sz));
	c += street(o.x, p.y, id.x) * smoothstep(18.0, 5.0, abs(o.x));
	c += street(o.y, p.x, id.y + 91.0) * smoothstep(18.0, 5.0, abs(o.y));
	ALBEDO = mix(c, mist, smoothstep(10.0, 420.0, d) * 0.72 + 0.26);
}
