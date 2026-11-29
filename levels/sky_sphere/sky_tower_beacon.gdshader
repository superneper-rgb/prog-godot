// The red beacons on the SkySphere's tower tops and mast heads (levels/sky_sphere/sky_city.gd): one soft point of light each, turned to the
// camera, never smaller than a couple of pixels however far off, so the skyline keeps its beacons through the haze as the references do.
// Instance: the scale is its size in metres; CUSTOM = (seed, colour: 0 red, 1 white, 2 cyan, how it burns: 0 steady, 1 a slow pulse, 2 a strobe, unused).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://levels/shaders/common.gdshaderinc"

uniform vec3 red = vec3(1.0, 0.16, 0.1);           // display colours (SkyLook.paint)
uniform vec3 white = vec3(0.9, 0.94, 1.0);
uniform vec3 cyan = vec3(0.25, 0.8, 1.0);
uniform float haze_near = 60.0;
uniform float haze_far = 2400.0;

varying flat vec4 inst;
varying flat float dim;

void vertex() {
	inst = INSTANCE_CUSTOM;
	vec3 at = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz) * 2.6;
	float dist = length(at - CAMERA_POSITION_WORLD);
	// at least a few pixels across: past that distance it holds its size on screen and dims instead
	float least = dist * 0.006 / max(PROJECTION_MATRIX[1][1], 0.1);
	float shown = max(size, least);
	dim = clamp(size / shown, 0.25, 1.0) * (1.0 - 0.7 * clamp((dist - haze_near) / (haze_far - haze_near), 0.0, 1.0));
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 wp = at + (right * VERTEX.x + up * VERTEX.y) * shown;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float core = 1.0 - smoothstep(0.0, 0.3, r);
	float halo = pow(max(1.0 - r, 0.0), 2.2);
	float burn = 1.0;
	if (inst.z > 1.5) {
		burn = step(fract(TIME * 0.9 + inst.x * 7.0), 0.09);
	} else if (inst.z > 0.5) {
		burn = 0.3 + 0.7 * smoothstep(0.0, 0.35, abs(fract(TIME * 0.42 + inst.x * 5.0) - 0.5) * 2.0 - 0.3);
	}
	vec3 c = inst.y < 0.5 ? red : (inst.y < 1.5 ? white : cyan);
	ALBEDO = display_to_radiance(c * (core * 1.3 + halo * 0.8) * burn * dim);      // (added to the frame: what it adds is tone mapped as a light of its own)
}
