// FOINT WAREHOUSE (slice): the far city (levels/fwh/fwh_outside.gd): FOINT CITY's towers round the plant at night, Neo-Gotham read: near-black violet mass, dense runs of cyan and
// blue-white strip windows, the odd amber one. Each tower is one instance of a unit box; the windows are laid in world space on its faces (floors every 3.4 m, bays every 2.6 m),
// lit in runs that a per-floor hash switches on and off, so no texture is needed and no two towers read alike.
shader_type spatial;
render_mode unshaded, fog_disabled;

uniform vec3 mass : source_color = vec3(0.03, 0.022, 0.045);
uniform vec3 cyan : source_color = vec3(0.35, 0.85, 1.0);
uniform vec3 white : source_color = vec3(0.78, 0.86, 1.0);
uniform vec3 amber : source_color = vec3(1.0, 0.6, 0.22);
uniform vec3 haze : source_color = vec3(0.06, 0.05, 0.11);
uniform float haze_far = 620.0;
uniform vec3 mist : source_color = vec3(0.15, 0.10, 0.21);

varying vec3 w_pos;
varying vec3 w_nor;
varying float seed;

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	seed = fract(MODEL_MATRIX[3].x * 0.0137 + MODEL_MATRIX[3].z * 0.0071);
}

void fragment() {
	float along = abs(w_nor.x) > 0.5 ? w_pos.z : w_pos.x;
	float fl = floor(w_pos.y / 3.4);
	float bay = floor(along / 2.6);
	vec2 cell = vec2(fract(along / 2.6), fract(w_pos.y / 3.4));
	float win = step(0.12, cell.x) * step(cell.x, 0.92) * step(0.3, cell.y) * step(cell.y, 0.72);
	// a floor is lit in runs: whole stretches on, whole stretches dark
	float run = floor(bay / (3.0 + floor(h1(vec2(fl, seed * 91.0)) * 9.0)));
	float lit = step(0.42, h1(vec2(run * 1.7 + seed * 33.0, fl * 3.1)));
	float k = h1(vec2(bay + seed * 17.0, fl));
	vec3 lc = k < 0.07 ? amber : (k < 0.45 ? white : cyan);
	float top_fade = smoothstep(0.0, 6.0, w_pos.y);
	vec3 c = mass + lc * win * lit * (0.55 + 0.45 * h1(vec2(bay, fl + seed))) * 1.6 * top_fade;
	if (w_nor.y > 0.5) c = mass * 0.7;
	float d = length(w_pos - CAMERA_POSITION_WORLD);
	c = mix(c, haze, clamp(d / haze_far, 0.0, 0.72));
	ALBEDO = mix(c, mist, smoothstep(70.0, -6.0, w_pos.y) * 0.92);       // their feet stand in the street's lit mist
}
