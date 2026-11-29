// The Pale Punk's skin (JS createPalePunkNPC's onBeforeCompile): eyelids and cutscene facial fx work in bind-space face coordinates, so they follow the skinned head and cover every UV island of the atlas.
shader_type spatial;
uniform sampler2D map : source_color, filter_linear_mipmap;
uniform float npc_blink = 0.0;
uniform float npc_bloodshot = 0.0;
uniform float npc_blood_tears = 0.0;
uniform float npc_mouth = 0.0;
uniform float npc_brow = 0.0;
uniform float npc_grim = 0.0;
uniform float npc_shot = 0.0;
uniform vec3 flash = vec3(0.0);
varying vec3 npc_face_position;

void vertex() {
	npc_face_position = CUSTOM0.xyz;
}

void fragment() {
	vec3 col = texture(map, UV).rgb;
	float wet_blood = 0.0;
	float front = smoothstep(0.04, 0.082, npc_face_position.z);
	if (front > 0.001) {
		float eye_x = npc_face_position.x < 0.0 ? -0.093 : 0.085;
		vec2 eye = (npc_face_position.xy - vec2(eye_x, 1.434)) / vec2(0.043, 0.044);
		float r_eye = length(eye);

		// Escalating horror contrast: pale gaunt skin, sunken dark eye hollows, forehead stress creases
		if (npc_grim > 0.0) {
			float lum = dot(col, vec3(0.299, 0.587, 0.114));
			vec3 pale = mix(col, vec3(lum) * vec3(0.95, 0.92, 0.90), 0.42 * npc_grim * front);
			// Dark under-eye hollows & gaunt cheek shadows
			vec2 bag = (npc_face_position.xy - vec2(eye_x, 1.388)) / vec2(0.056, 0.028);
			float eye_bag = (1.0 - smoothstep(0.3, 1.15, length(bag))) * (1.0 - smoothstep(1.395, 1.425, npc_face_position.y));
			vec2 cheek = (vec2(abs(npc_face_position.x), npc_face_position.y) - vec2(0.088, 1.362)) / vec2(0.048, 0.042);
			float hollow = (1.0 - smoothstep(0.2, 1.1, length(cheek)));
			// Horizontal forehead stress lines above brows
			float fh_mask = smoothstep(1.482, 1.495, npc_face_position.y) * (1.0 - smoothstep(1.522, 1.538, npc_face_position.y)) * (1.0 - smoothstep(0.085, 0.125, abs(npc_face_position.x)));
			float fh_lines = smoothstep(0.55, 0.92, sin((npc_face_position.y - 1.485) * 420.0)) * fh_mask;
			float shade = clamp(eye_bag * 0.58 + hollow * 0.34 + fh_lines * 0.48, 0.0, 0.72) * npc_grim * front;
			col = mix(pale, pale * vec3(0.26, 0.22, 0.24), shade);
		}

		// Inflamed arterial sclera veins & bloodshot eye rims
		if (npc_bloodshot > 0.0 && npc_face_position.z > 0.075) {
			float sclera = smoothstep(0.36, 0.55, r_eye) * (1.0 - smoothstep(0.86, 1.05, r_eye));
			float ang = atan(eye.y, eye.x);
			float v1 = smoothstep(0.70, 0.96, sin(ang * 11.0 + r_eye * 14.0 + sin(ang * 4.0) * 1.4) * 0.5 + 0.5);
			float v2 = smoothstep(0.74, 0.97, sin(ang * 17.0 - r_eye * 10.0) * 0.5 + 0.5);
			float rim = smoothstep(0.75, 0.96, r_eye) * (1.0 - smoothstep(0.96, 1.15, r_eye));
			float red = clamp(sclera * (0.20 + 0.78 * max(v1, v2)) + rim * 0.65, 0.0, 1.0) * npc_bloodshot;
			col = mix(col, vec3(0.62, 0.02, 0.02), red);
		}

		// Animated screaming mouth cavity (synced to speech / meltdown)
		if (npc_mouth > 0.01 && npc_face_position.z > 0.072) {
			float mx = npc_face_position.x + 0.004;
			float my = npc_face_position.y - 1.356;
			float rx = 0.036 + 0.020 * npc_mouth;
			float ry = 0.006 + 0.028 * npc_mouth;
			vec2 mp = vec2(mx / rx, my / ry);
			float rm = length(mp);
			float cavity = (1.0 - smoothstep(0.76, 1.0, rm)) * front;
			float lip_ring = (1.0 - smoothstep(0.92, 1.24, rm)) * (1.0 - cavity) * front;
			float teeth = smoothstep(0.22, 0.45, mp.y) * (1.0 - smoothstep(0.72, 0.92, abs(mp.x))) * cavity * smoothstep(0.32, 0.58, npc_mouth);
			vec3 m_col = mix(vec3(0.08, 0.012, 0.015), vec3(0.84, 0.80, 0.72), teeth * 0.88);
			col = mix(col, col * 0.38, lip_ring * 0.72 * clamp(npc_mouth * 1.6, 0.0, 1.0));
			col = mix(col, m_col, cavity * clamp(npc_mouth * 1.8, 0.0, 1.0));
		}

		// Furious V-slanted furrowed eyebrows slamming down toward nose bridge
		if (npc_brow > 0.01 && npc_face_position.z > 0.072) {
			float ax = abs(npc_face_position.x);
			float in_x = smoothstep(0.018, 0.032, ax) * (1.0 - smoothstep(0.118, 0.140, ax));
			float brow_y = 1.474 + (ax - 0.032) * (0.14 + 0.22 * npc_brow) - 0.012 * npc_brow;
			float dy = abs(npc_face_position.y - brow_y);
			float brow = (1.0 - smoothstep(0.007, 0.016, dy)) * in_x * npc_brow * front;
			// Vertical anger crease right between brows
			float furrow = (1.0 - smoothstep(0.003, 0.009, abs(ax - 0.014))) * smoothstep(1.456, 1.466, npc_face_position.y) * (1.0 - smoothstep(1.486, 1.496, npc_face_position.y)) * npc_brow * front;
			col = mix(col, vec3(0.06, 0.045, 0.045), clamp(brow * 0.92 + furrow * 0.65, 0.0, 0.95));
		}

		// Glossy crimson blood tears streaming from lower eyelids down both cheeks (stopping cleanly above jaw)
		if (npc_blood_tears > 0.0) {
			float dx = npc_face_position.x - eye_x;
			float down = 1.406 - npc_face_position.y;
			float wobble = sin(npc_face_position.y * 78.0 + eye_x * 35.0) * 0.004;
			float max_len = 0.092 * npc_blood_tears;
			float in_y = smoothstep(-0.006, 0.010, down) * (1.0 - smoothstep(max_len - 0.016, max_len + 0.008, down));
			float w = mix(0.022, 0.009, clamp(down / 0.095, 0.0, 1.0));
			float main_stream = (1.0 - smoothstep(w * 0.42, w, abs(dx + wobble))) * in_y;
			float side_stream = (1.0 - smoothstep(0.004, 0.010, abs(dx - sign(eye_x) * 0.016 - wobble * 0.7))) * smoothstep(0.0, 0.014, down) * (1.0 - smoothstep(max_len * 0.68, max_len * 0.86, down));
			float lower_pool = (1.0 - smoothstep(0.75, 1.06, r_eye)) * (1.0 - smoothstep(-0.70, -0.25, eye.y)) * npc_blood_tears;
			float tear = clamp(main_stream + side_stream * 0.85 + lower_pool * 0.9, 0.0, 1.0) * front;
			col = mix(col, vec3(0.42, 0.010, 0.012), tear * 0.94);
			wet_blood = max(wet_blood, tear);
		}

		// Forehead bullet wound + blood drip down bridge of nose
		if (npc_shot > 0.0) {
			vec2 wound = (npc_face_position.xy - vec2(0.0, 1.482)) / vec2(0.032, 0.032);
			float rw = length(wound);
			float hole = (1.0 - smoothstep(0.28, 0.54, rw)) * front;
			float ring = (1.0 - smoothstep(0.44, 1.18, rw)) * 0.92 * front;
			float drip = (1.0 - smoothstep(0.007, 0.020, abs(npc_face_position.x + sin(npc_face_position.y * 65.0) * 0.003))) * (1.0 - smoothstep(1.455, 1.485, npc_face_position.y)) * smoothstep(1.315, 1.340, npc_face_position.y) * front;
			float b = clamp(ring + drip * 0.88, 0.0, 1.0) * npc_shot;
			col = mix(col, vec3(0.40, 0.008, 0.010), b);
			col = mix(col, vec3(0.035, 0.004, 0.005), hole * npc_shot);
			wet_blood = max(wet_blood, b);
		}

		// Eyelids (on top of bloodshot sclera)
		if (npc_blink > 0.0 && npc_face_position.z > 0.08) {
			float area = 1.0 - smoothstep(0.88, 1.0, r_eye);
			float opening = (1.0 - npc_blink) * 1.12;
			float lid = smoothstep(opening - 0.045, opening + 0.045, abs(eye.y));
			lid = mix(lid, 1.0, smoothstep(0.95, 1.0, npc_blink));
			vec3 skin = vec3(0.55, 0.43, 0.32);
			float crease = (1.0 - smoothstep(0.015, 0.085, abs(eye.y))) * smoothstep(0.9, 1.0, npc_blink);
			skin *= 1.0 - crease * 0.38;
			col = mix(col, skin, area * lid);
		}
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.82, 0.14, wet_blood);
	METALLIC = 0.0;
	EMISSION = flash;
}
