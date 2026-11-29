// FOINT WAREHOUSE (slice): the baked surfaces' shared look. A painted texture times its baked light, a lighter line along every chamfer, a soft sheen off what is round the room, the alarm's own
// baked light (kept apart, so it can pulse), and the brief lights of play (levels/shaders/flash_light.gdshaderinc). Unlit by real lamps: those are for what moves.
#include "res://levels/shaders/flash_light.gdshaderinc"

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // alpha: 1 paint, lower bare metal
uniform sampler2D env : source_color, filter_linear_mipmap, repeat_enable;                  // the room, as a blurred panorama
uniform float gloss = 0.2;
uniform float edge_light = 0.5;
uniform float gain = 1.0;                 // the room's baked light, up or down
uniform float alarm = 0.0;                // how far the alarm is on (its pulse)
uniform vec3 alarm_color : source_color = vec3(1.0, 0.12, 0.06);
uniform float env_gain = 1.0;

// a room's own colours, without painting or baking again (fwh_level.gd PALETTE): its paint becomes this colour (the texture's light and dark kept), its light leans to that one
uniform vec3 paint : source_color = vec3(0.0);
uniform float paint_k = 0.0;
uniform vec3 light_to : source_color = vec3(1.0);
uniform float light_k = 0.0;

const float LMAX = 4.0;                   // tools/fwh/pack.py

vec3 fw_env(vec3 d, float lod) {
	return textureLod(env, vec2(atan(d.x, d.z) * 0.15915494 + 0.5, acos(clamp(d.y, -1.0, 1.0)) * 0.31830988), lod).rgb * env_gain;
}

// enc: the baked light (rgb) and the alarm's (a), square-rooted. alarm_a: already 0..1 square-rooted.
vec3 fw_shade(vec4 t, vec3 base_enc, float alarm_enc, float edge, vec3 wpos, vec3 wn, vec3 view_w) {
	vec3 lit = base_enc * base_enc * LMAX * gain;
	lit = mix(lit, light_to * dot(lit, vec3(0.3, 0.5, 0.2)), light_k);
	lit += alarm_color * (alarm_enc * alarm_enc * LMAX * alarm);
	vec3 base = t.rgb;
	if (paint_k > 0.0) {
		float mean = max(dot(textureLod(tex, vec2(0.5), 12.0).rgb, vec3(0.3, 0.5, 0.2)), 0.005);      // its smallest mip: the whole texture's average
		base = mix(base, min(paint * (dot(base, vec3(0.3, 0.5, 0.2)) / mean), vec3(0.95)), paint_k);
	}
	base = mix(base, min(base * 1.5 + 0.05, vec3(0.95)), edge * edge_light);
	float bare = clamp((1.0 - t.a) * 1.25, 0.0, 1.0);
	vec3 r = reflect(-view_w, wn);
	float ndv = clamp(dot(wn, view_w), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 4.0);
	float l = dot(lit, vec3(0.3, 0.5, 0.2));
	vec3 e = fw_env(r, 2.0);
	vec3 sheen = e * (gloss * (0.12 + 0.88 * fres) + bare * 0.5 * (0.3 + 0.7 * fres));
	vec3 c = base * lit * (1.0 - bare * 0.35) + sheen * (0.35 + 0.65 * clamp(l * 1.4, 0.0, 1.0)) * mix(vec3(1.0), base * 2.0, bare);
	c += flash_light(wpos, wn, base * 0.9 + 0.04);
	return c;
}
