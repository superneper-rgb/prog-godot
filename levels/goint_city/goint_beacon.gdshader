// The beacons on GOINT CITY's antennas and tower tops (Ratchet & Clank's red dots): a lamp that flashes now and then, each on its own beat. The beat is the vertex colour's alpha
// (goint_towers.gd sets it per beacon), so every lamp of one mesh still keeps its own time.
shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://levels/goint_city/goint.gdshaderinc"     // (only so the shared sky values every GOINT material is given have somewhere to land)

uniform vec3 color : source_color = vec3(1.0, 0.14, 0.08);
uniform float rate = 0.55;            // flashes per second

void fragment() {
	float t = fract(TIME * rate + COLOR.a * 7.31);
	float on = smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(0.12, 0.3, t));
	ALBEDO = color * (0.55 + 3.2 * on);
}
