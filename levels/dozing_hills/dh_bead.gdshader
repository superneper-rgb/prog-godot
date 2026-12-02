// THE DOZING HILLS' dreambeads (dh_beads.gd): faceted droplets that turn and bob where they lie, lit from inside in their colour (the instance colour), with a bright glint
// sweeping over the facets. Flat facets from the screen derivatives: a cut gem, not a smooth ball.
shader_type spatial;
render_mode unshaded, cull_back;

varying vec3 inst_pos;
varying vec3 lpos;

void vertex() {
	inst_pos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float ph = inst_pos.x * 0.7 + inst_pos.z * 0.3;
	float a = TIME * 2.2 + ph;
	mat3 rot = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
	lpos = VERTEX;
	VERTEX = rot * VERTEX + vec3(0.0, 0.1 * sin(TIME * 2.6 + ph), 0.0);
	NORMAL = rot * NORMAL;
}

void fragment() {
	vec3 col = COLOR.rgb;
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float facet = 0.5 + 0.5 * dot(n, normalize(vec3(0.4, 0.8, 0.5)));
	float rim = pow(1.0 - abs(dot(n, normalize(VIEW))), 2.0);
	float sweep = smoothstep(0.92, 1.0, sin(TIME * 3.0 + lpos.y * 9.0 + inst_pos.x));
	vec3 c = col * (0.7 + 0.6 * facet) + col * rim * 0.5 + vec3(1.0) * sweep * 0.6;      // (bright: always the brightest thing around)
	ALBEDO = c;
}
