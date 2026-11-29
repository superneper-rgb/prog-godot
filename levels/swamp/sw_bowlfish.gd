class_name SwBowlfish
extends Node3D
## The Bowlfish's village (levels/swamp/swamp_level.gd): the swamp's second, on the island east of the Old Stones. Squat swamp fish who walk about with their heads in bowls of water; they
## live in big clay pots (some standing, some lying on their sides with the mouth for a door) round a small dark pool they top their bowls up from. In the middle stands what they took
## off the ship: its cockpit canopy, turned upside down and sunk in the mud, full of swamp water: the best bath in the swamp, and one of them never gets out of it. The chief sits on the
## pilot's seat beside it. Bring the chief ten crystals and every bowl gets one (their water warms and lights up), they tip the bath out, and the canopy is Prog's.
## The Bowlfish themselves are enemies/bowlfish_npc.gd (loaded by path, so the village stands without them). Talk goes through the shared dialogue (core/dialogue.gd), lines in
## levels/swamp/sw_lines.gd. Story flags: swMet_bowlfish (the chief's first talk), swPaid_bowlfish, swPart_bowlfish, swTalk_bf_<kind>.

const C := Vector2(66.0, 60.0)                       # the island's middle
const BATH := Vector3(67.5, 0.0, 61.5)               # the canopy's middle (y from the floor)
const BATH_YAW := 0.5
const BATH_L := 1.75                                 # its half length, half width, depth (the canopy is a long glass bubble)
const BATH_W := 1.05
const BATH_D := 0.85
const SEAT := Vector3(63.6, 0.0, 58.4)               # the pilot's seat: the chief's place
const POOL := Vector2(57.0, 73.0)                    # (sw_ground.gd's POOLS: their topping-up pool)
## pot houses: x, z, radius, height, lying (1: on its side, the mouth a door facing the middle)
const POTS := [[72.5, 52.0, 1.5, 3.0, 0.0], [74.0, 64.0, 1.3, 2.6, 1.0], [60.0, 50.5, 1.4, 2.8, 1.0], [70.0, 71.0, 1.6, 3.2, 0.0], [58.5, 62.0, 1.1, 2.2, 0.0], [76.0, 57.5, 0.9, 1.8, 0.0]]
## the fish: kind, x, z, yaw (-99: face the bath)
const FISH := [["chief", 63.6, 59.4, -99.0], ["bather", 67.5, 61.5, 2.2], ["fisher", 61.1, 67.1, -0.61], ["kid", 70.5, 57.0, -99.0]]
const TALK := {"chief": "BOWLFISH CHIEF", "bather": "BOWLFISH", "fisher": "BOWLFISH", "kid": "BOWLFISH KID"}

var lv: SwampLevel
var bath: Node3D                     # the canopy, the water in it and its frame (tipped out after the trade)
var bath_water: MeshInstance3D
var fish: Dictionary = {}            # kind -> the BowlfishNpc (or nothing, if their script is not there yet)
var pot_lights: Array[OmniLight3D] = []
var _tip := -1.0                     # >= 0 while the bath is tipped out (seconds into it)
var _warm := 0.0                     # 0 .. 1: the bowls warming after the trade
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _clay: StandardMaterial3D
var _metal: StandardMaterial3D
var _glass: StandardMaterial3D
var _water: StandardMaterial3D
var _pad: StandardMaterial3D
var _lamp: StandardMaterial3D
var _mouth: StandardMaterial3D


func _init(level: SwampLevel) -> void:
	lv = level
	name = "BowlfishVillage"
	_rng.seed = 5150


func ground(x: float, z: float) -> float:
	return lv.ground.ground_y(x, z)


func build() -> void:
	_materials()
	_pots()
	_bath()
	_seat()
	_odds()
	_fish()
	_talkers()
	if Game.story_get("swPaid_bowlfish"):
		call_deferred(&"_after_trade")


func _materials() -> void:
	_clay = StandardMaterial3D.new()
	_clay.vertex_color_use_as_albedo = true
	_clay.roughness = 0.85
	_metal = StandardMaterial3D.new()
	_metal.albedo_color = Color(0.2, 0.21, 0.24)
	_metal.metallic = 0.8
	_metal.roughness = 0.42
	_glass = StandardMaterial3D.new()      # the canopy: dark tinted glass, a bright edge where the moon catches it
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.albedo_color = Color(0.42, 0.55, 0.62, 0.32)
	_glass.metallic = 0.3
	_glass.roughness = 0.06
	_glass.rim_enabled = true
	_glass.rim = 0.6
	_glass.rim_tint = 0.2
	_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_water = StandardMaterial3D.new()      # murky green bath water, still as glass
	_water.albedo_color = Color(0.05, 0.09, 0.06)
	_water.roughness = 0.04
	_water.metallic = 0.2
	_pad = StandardMaterial3D.new()
	_pad.vertex_color_use_as_albedo = true
	_pad.roughness = 0.5
	_mouth = StandardMaterial3D.new()
	_mouth.albedo_color = Color.BLACK
	_mouth.emission_enabled = true
	_mouth.emission = Color(0.3, 0.62, 0.5)
	_mouth.emission_energy_multiplier = 1.2
	_lamp = StandardMaterial3D.new()
	_lamp.albedo_color = Color.BLACK
	_lamp.emission_enabled = true
	_lamp.emission = Color(0.85, 0.9, 1.0)
	_lamp.emission_energy_multiplier = 3.0


func _node(g: PlantBuild.Geo, mat: Material, shadows: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = g.mesh(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


# ---- the pot houses ------------------------------------------------------------------------------------------------------------------------------------------------------

## A big clay pot (a fat belly, a narrow neck, a lip), sunk a little in the mud, moss on its shoulders and a cold dim glow in its mouth (warm once the village is paid).
## Lying ones are on their side with the mouth facing the middle: the door.
func _pots() -> void:
	var all := PlantBuild.Geo.new()
	var moss := PlantBuild.Geo.new()
	for d: Array in POTS:
		var x: float = d[0]
		var z: float = d[1]
		var r: float = d[2]
		var h: float = d[3]
		var lying := float(d[4]) > 0.5
		var prof := PackedVector2Array()
		var cols := PackedInt32Array()
		var n := 12
		for i in n + 1:
			var u := float(i) / n
			var belly := sin(PI * clampf(u / 0.82, 0.0, 1.0))
			var rr := r * (0.55 + 0.45 * belly) if u < 0.82 else r * lerpf(0.5, 0.62, smoothstep(0.82, 1.0, u))      # the belly, then the neck flaring to the lip
			prof.append(Vector2(maxf(rr, 0.05), h * u))
			cols.append(0x7a5c48 if i % 4 != 2 else 0x584032)      # (fired clay with a banded glaze; at 0x4a3226 they were black cut-outs once the moonlight was laid over them)
		var g := PlantBuild.lathe(prof, cols, 16, 0, 0.0, 0.05, x * 2.3, false)
		var yaw := atan2(C.x - x, C.y - z)
		var y0 := ground(x, z)
		var xf: Transform3D
		if lying:      # on its side, the mouth (its top, +Y) turned to face the middle, sunk a third of its width in the mud
			xf = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y0 + r * 0.62, z) - Vector3(sin(yaw), 0.0, cos(yaw)) * h * 0.5)
		else:
			xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y0 - 0.25, z))
		all.merge(g, xf)
		for k in 5:      # moss on its shoulders
			var a := TAU * k / 5.0 + _rng.randf()
			var p := xf * Vector3(sin(a) * r * 0.75, h * 0.68, cos(a) * r * 0.75)
			moss.merge(PlantBuild.blob(0.32, Vector3(1.4, 0.45, 1.1), 0.4, 0x16241c, 0x2a4030, k * 3.0 + x, 8, 5), Transform3D(Basis(Vector3.UP, a), p))
		# the mouth's glow, and its light (cold and dim until the trade)
		var mouth := xf * Vector3(0.0, h * 0.97, 0.0)
		var glow := MeshInstance3D.new()      # the dark inside, lit: a disc in the mouth (one shared material, its colour warms after the trade)
		var dm := CylinderMesh.new()
		dm.top_radius = r * 0.5
		dm.bottom_radius = r * 0.5
		dm.height = 0.02
		dm.radial_segments = 12
		glow.mesh = dm
		glow.material_override = _mouth
		glow.transform = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, h * 0.9, 0.0))
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(glow)
		var l := OmniLight3D.new()
		l.light_color = Color(0.45, 0.75, 0.62)
		l.light_energy = 0.35
		l.omni_range = 3.5
		l.position = mouth + (Vector3(sin(yaw), 0.0, cos(yaw)) * 0.6 if lying else Vector3.UP * 0.4)
		add_child(l)
		pot_lights.append(l)
		if lying:
			lv.world.add({"kind": "disc", "cx": x - sin(yaw) * h * 0.5, "cz": z - cos(yaw) * h * 0.5, "r": h * 0.5, "bottom": y0 - 1.0, "top": y0 + r * 1.5, "tag": "wall"})
		else:
			lv.world.add({"kind": "disc", "cx": x, "cz": z, "r": r * 0.98, "bottom": y0 - 1.0, "top": y0 + h - 0.25, "tag": "wall"})
	_node(all, _clay).name = "Pots"      # (not cooled like the plants: the moon already tints them, and cooled they read as blue plastic)
	_node(moss, lv.flora.m["knee"], false).name = "PotMoss"


# ---- the bath: the ship's canopy -----------------------------------------------------------------------------------------------------------------------------------------

## The canopy, upside down: a long glass bubble in a heavy metal frame (the rim, three ribs, the hinge lugs), sunk in the mud and full of murky water, lily pads on top.
func _bath() -> void:
	bath = Node3D.new()
	bath.name = "TheBath"
	var gy := ground(BATH.x, BATH.z)
	bath.position = Vector3(BATH.x, gy + 0.32, BATH.z)
	bath.rotation.y = BATH_YAW
	add_child(bath)
	var glass := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 1.0           # (a half sphere: the lower hemisphere, scaled into the canopy's bubble)
	sm.is_hemisphere = true
	sm.radial_segments = 24
	sm.rings = 8
	glass.mesh = sm
	glass.material_override = _glass
	glass.rotation.x = PI      # (the hemisphere's dome turned down: the canopy upside down)
	glass.scale = Vector3(BATH_W, BATH_D, BATH_L)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bath.add_child(glass)
	# the water, just under the rim
	bath_water = MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 1.0
	wm.bottom_radius = 1.0
	wm.height = 0.02
	wm.radial_segments = 24
	bath_water.mesh = wm
	bath_water.material_override = _water
	bath_water.scale = Vector3(BATH_W * 0.97, 1.0, BATH_L * 0.97)
	bath_water.position.y = -0.1
	bath.add_child(bath_water)
	# the frame: a rim of short straight pieces round the ellipse, three ribs across under the glass, the hinge lugs at one end, the latch at the other
	var b := UfBuild.new(lv.world)
	b.mats["metal"] = _metal
	var n := 20
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var p0 := Vector3(sin(a0) * BATH_W, 0.0, cos(a0) * BATH_L)
		var p1 := Vector3(sin(a1) * BATH_W, 0.0, cos(a1) * BATH_L)
		var m := (p0 + p1) * 0.5
		var d := p1 - p0
		b.obox("metal", Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), m), Vector3(0.07, 0.06, d.length() * 0.5 + 0.02))
	for k in 3:
		var zz := (k - 1) * BATH_L * 0.55
		var w := BATH_W * sqrt(1.0 - pow(zz / BATH_L, 2.0))
		for j in 6:      # (a rib follows the bubble: short pieces down and back up)
			var u0 := -1.0 + 2.0 * j / 6.0
			var u1 := -1.0 + 2.0 * (j + 1) / 6.0
			var q0 := Vector3(u0 * w, -BATH_D * sqrt(maxf(0.0, 1.0 - u0 * u0)) * sqrt(maxf(0.0, 1.0 - pow(zz / BATH_L, 2.0))), zz)
			var q1 := Vector3(u1 * w, -BATH_D * sqrt(maxf(0.0, 1.0 - u1 * u1)) * sqrt(maxf(0.0, 1.0 - pow(zz / BATH_L, 2.0))), zz)
			var mq := (q0 + q1) * 0.5
			var dq := q1 - q0
			b.obox("metal", Transform3D(Basis(Vector3.FORWARD, -atan2(dq.y, dq.x)), mq), Vector3(dq.length() * 0.5 + 0.01, 0.035, 0.04))
	for s: float in [-1.0, 1.0]:
		b.obox("metal", Transform3D(Basis.IDENTITY, Vector3(s * 0.45, 0.05, -BATH_L - 0.08)), Vector3(0.1, 0.1, 0.14))      # the hinge lugs
	b.obox("metal", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.04, BATH_L + 0.06)), Vector3(0.22, 0.06, 0.08))                  # the latch
	b.commit(bath)
	# lily pads on the water (somebody's idea of nice)
	var pads := PlantBuild.Geo.new()
	for k in 4:
		var a := _rng.randf() * TAU
		var rr := _rng.randf_range(0.2, 0.7)
		var p := Vector3(sin(a) * rr * BATH_W, -0.085, cos(a) * rr * BATH_L)
		var lp := PlantBuild.lathe(PackedVector2Array([Vector2(0.01, 0.0), Vector2(0.22, 0.0)]), PackedInt32Array([0x1e3a26, 0x2e5032]), 10, 0, 0.0, 0.0, k * 5.0, false)
		pads.merge(lp, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), p))
	var pm := MeshInstance3D.new()
	pm.mesh = pads.mesh(_pad)
	pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bath.add_child(pm)
	lv.world.add({"kind": "disc", "cx": BATH.x, "cz": BATH.z, "r": BATH_W + 0.1, "bottom": gy - 1.0, "top": gy + 0.45, "tag": "wall"})


# ---- the chief's seat, and the rest of the loot --------------------------------------------------------------------------------------------------------------------------

## The pilot's seat, torn out of the cockpit: a moulded seat and back, a headrest, the harness hanging off it, sunk on its rails in the mud, facing the bath.
func _seat() -> void:
	var b := UfBuild.new(lv.world)
	b.mats["metal"] = _metal
	b.mats["pad"] = b.mat("pad", Color(0.13, 0.12, 0.14), {"roughness": 0.9})
	b.mats["strap"] = b.mat("strap", Color(0.42, 0.24, 0.08), {"roughness": 0.8})
	var gy := ground(SEAT.x, SEAT.z)
	var yaw := atan2(BATH.x - SEAT.x, BATH.z - SEAT.z)
	var B := Basis(Vector3.UP, yaw)
	var o := Vector3(SEAT.x, gy, SEAT.z)
	for s: float in [-1.0, 1.0]:
		b.obox("metal", Transform3D(B, o + B * Vector3(s * 0.28, 0.08, 0.0)), Vector3(0.04, 0.08, 0.45))      # the rails
	b.obox("pad", Transform3D(B, o + B * Vector3(0.0, 0.38, 0.05)), Vector3(0.34, 0.09, 0.34))                    # the seat
	b.obox("pad", Transform3D(B * Basis(Vector3.RIGHT, -0.22), o + B * Vector3(0.0, 0.95, -0.34)), Vector3(0.34, 0.5, 0.09))      # the back
	b.obox("pad", Transform3D(B * Basis(Vector3.RIGHT, -0.22), o + B * Vector3(0.0, 1.58, -0.48)), Vector3(0.2, 0.14, 0.08))      # the headrest
	b.obox("metal", Transform3D(B, o + B * Vector3(0.0, 0.24, 0.05)), Vector3(0.3, 0.06, 0.3))
	for s: float in [-1.0, 1.0]:      # the harness straps, hanging slack over the front
		b.obox("strap", Transform3D(B * Basis(Vector3.RIGHT, 0.12), o + B * Vector3(s * 0.15, 0.85, -0.22)), Vector3(0.04, 0.42, 0.012))
	b.commit(self)
	lv.world.add({"kind": "box", "cx": o.x, "cz": o.z, "hx": 0.38, "hz": 0.5, "yaw": yaw, "bottom": gy - 0.5, "top": gy + 0.5, "tag": "wall"})


## A stack of spare bowls (glass, by the chief's pot: spare heads, as far as anyone here is concerned), a drying rack of reeds hung with lily pads, and the ship's landing lamp
## stuck on a pole, still faintly lit.
func _odds() -> void:
	var p := Vector3(61.5, ground(61.5, 54.5), 54.5)
	for k in 4:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.28 - k * 0.025
		sm.height = sm.radius * 2.0
		sm.radial_segments = 14
		sm.rings = 8
		mi.mesh = sm
		mi.material_override = _glass
		mi.position = p + Vector3([0.0, 0.5, 0.25, 0.18][k], [0.28, 0.27, 0.75, 1.18][k], [0.0, 0.1, 0.05, 0.08][k])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	# the drying rack: two posts, a pole, the pads hung over it
	var rk := PlantBuild.Geo.new()
	var r0 := Vector3(72.0, ground(72.0, 67.0), 67.0)
	var ax := Vector3(0.94, 0.0, -0.34)
	for s: float in [-1.0, 1.0]:
		var foot := r0 + ax * s * 1.3
		rk.merge(PlantBuild.tube(PackedVector3Array([foot - Vector3.UP * 0.3, foot + Vector3.UP * 1.7]), 0.06, 0.05, 5, 0x3a3226, 0x2c261e, 0.2, s * 4.0))
	rk.merge(PlantBuild.tube(PackedVector3Array([r0 - ax * 1.5 + Vector3.UP * 1.6, r0 + ax * 1.5 + Vector3.UP * 1.6]), 0.04, 0.04, 5, 0x3a3226, 0x3a3226))
	for k in 5:
		var at := r0 + ax * (-1.0 + k * 0.5) + Vector3.UP * 1.6
		rk.merge(PlantBuild.leaf(0.8, 0.35, 0.3, 0.4, 0x1e3a26, 0x3c5a36, 5, 3), Transform3D(Basis(ax, PI * 0.5 + 0.2) * Basis(Vector3.UP, 0.3 * k), at))
	SwFlora._cool(rk)
	_node(rk, lv.flora.m["knee"]).name = "DryingRack"
	# the landing lamp on a pole
	var lp := Vector3(64.0, ground(64.0, 66.5), 66.5)
	var b := UfBuild.new(lv.world)
	b.mats["metal"] = _metal
	b.ocyl("metal", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), lp + Vector3.UP * 1.3), 0.05, 1.3, 6)
	b.ocyl("metal", Transform3D(Basis(Vector3.RIGHT, -0.6), lp + Vector3(0.0, 2.65, 0.08)), 0.2, 0.12, 12)
	b.commit(self)
	var lens := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.16
	cm.bottom_radius = 0.16
	cm.height = 0.02
	lens.mesh = cm
	lens.material_override = _lamp
	lens.transform = Transform3D(Basis(Vector3.RIGHT, -0.6 + PI * 0.5), lp + Vector3(0.0, 2.72, 0.2))
	lens.name = "LampLens"
	add_child(lens)
	var ll := SpotLight3D.new()
	ll.light_color = Color(0.85, 0.9, 1.0)
	ll.light_energy = 2.0
	ll.spot_range = 12.0
	ll.spot_angle = 38.0
	ll.name = "LampLight"
	add_child(ll)
	ll.look_at_from_position(lp + Vector3(0.0, 2.72, 0.25), Vector3(BATH.x, ground(BATH.x, BATH.z), BATH.z))
	lv.world.add({"kind": "disc", "cx": lp.x, "cz": lp.z, "r": 0.12, "bottom": lp.y - 0.5, "top": lp.y + 2.8, "tag": "wall"})


# ---- the fish ------------------------------------------------------------------------------------------------------------------------------------------------------------

func _fish() -> void:
	var path := "res://enemies/bowlfish_npc.gd"
	if not ResourceLoader.exists(path) or not ResourceLoader.exists("res://assets/swamp/bowlfish_chief.gltf"):      # (the Bowlfish are being made: the village stands without them)
		return
	var scr: GDScript = load(path)
	for d: Array in FISH:
		var kind: String = d[0]
		var npc: Node3D = scr.new(kind)
		var v: Variant = npc.get(&"view")
		if v == null or (v as Object).get(&"pose") == null:
			npc.free()
			continue
		add_child(npc)
		var p := fish_at(kind)
		npc.call(&"place", p.x, p.y, p.z, _yaw_of(d))
		if kind == "bather" and npc.has_method(&"set_bathing"):
			npc.call(&"set_bathing", true)
		if kind == "fisher" and npc.has_method(&"set_gaze"):
			npc.call(&"set_gaze", Vector3(POOL.x, SwGround.WATER_Y, POOL.y))
		fish[kind] = npc


func _yaw_of(d: Array) -> float:
	var yaw: float = d[3]
	if yaw < -50.0:
		yaw = atan2(BATH.x - float(d[1]), BATH.z - float(d[2]))
	return yaw


## where a fish stands (the bather sits in the bath, its water just under the rim)
func fish_at(kind: String) -> Vector3:
	for d: Array in FISH:
		if d[0] == kind:
			var y := ground(d[1], d[2])
			if kind == "bather":
				y = ground(BATH.x, BATH.z) + 0.32 - 0.36      # (seated so the bowl and shoulders clear the water and the fins reach the rim)
			return Vector3(d[1], y, d[2])
	return Vector3(C.x, 0.0, C.y)


func _talkers() -> void:
	for d: Array in FISH:
		var kind: String = d[0]
		var p := fish_at(kind)
		var def := {"id": "bowlfish_" + kind, "name": TALK[kind], "x": p.x, "y": ground(p.x, p.z), "z": p.z, "yaw": _yaw_of(d), "radius": 2.6 if kind != "chief" else 3.0,
			"color": "#9fe0c0", "voice_pitch": 1.25 if kind == "kid" else 0.75, "type_rate": 28.0, "lines": _lines_for.bind(kind), "on_end": _talked.bind(kind),
			"shot": {"cam_dist": 3.0, "cam_side": 1.0, "cam_y": 1.2, "look_y": 0.75}}
		if kind == "bather":
			def["shot"] = {"cam_dist": 3.2, "cam_side": 1.2, "cam_y": 1.1, "look_y": 0.4, "spot_fwd": 2.0}
		if fish.has(kind):
			def["actor"] = fish[kind]
		Game.dialogue.add_talker(def)


func _L(ids: Array) -> Array:
	var out: Array = []
	for id: String in ids:
		out.append(SwLines.talk(id))
	return out


func _lines_for(kind: String) -> Array:
	var seen := Game.story_get("swTalk_bf_" + kind)
	var price := int(SwampLevel.PRICES["bowlfish"])
	match kind:
		"chief":
			if Game.story_get("swPaid_bowlfish"):
				return _L(["c_after_01"])
			if not Game.story_get("swMet_bowlfish"):
				return _L(["c_meet_01", "p_c_01", "c_meet_02", "p_c_02", "c_meet_03"])
			if lv.crystals.count() >= price:
				return _L(["c_trade_01", "c_trade_02"])
			return _L(["c_wait_01"])
		"bather":
			return _L(["h_02"] if seen or Game.story_get("swPaid_bowlfish") else ["h_01", "h_02"])
		"fisher":
			return _L(["f_02"] if seen else ["f_01", "p_f_01", "f_02"])
		"kid":
			return _L(["j_02"] if seen else ["j_01", "j_02", "p_j_01"])
	return []


func _talked(_d: Variant, kind: String) -> void:
	Game.story_set("swTalk_bf_" + kind)
	if kind != "chief":
		return
	if not Game.story_get("swMet_bowlfish"):
		Game.story_set("swMet_bowlfish")
		lv.crystals.hud.set_count(lv.crystals.count(), true)
		return
	if not Game.story_get("swPaid_bowlfish") and lv.crystals.count() >= int(SwampLevel.PRICES["bowlfish"]):
		trade()


## Ten crystals, one into every bowl (theirs warm and light up), and the bath tipped out: the canopy is Prog's
func trade() -> void:
	Game.story_set("swPaid_bowlfish")
	lv.crystals.hud.set_count(lv.crystals.count(), true)
	_tip = 0.0
	if fish.has("bather") and fish["bather"].has_method(&"set_bathing"):
		fish["bather"].call(&"set_bathing", false)
		var p := Vector3(BATH.x + 1.9, 0.0, BATH.z - 0.6)
		fish["bather"].call(&"place", p.x, ground(p.x, p.z), p.z, atan2(BATH.x - p.x, BATH.z - p.z))
	for k: String in fish:
		var npc: Node3D = fish[k]
		if npc.has_method(&"excite"):
			npc.call(&"excite", 2.5)
	Game.sfx.play_at("splash", BATH.x, ground(BATH.x, BATH.z) + 0.5, BATH.z, {"range": 40.0})
	get_tree().create_timer(3.4).timeout.connect(_take_bath)


func _take_bath() -> void:
	if not is_instance_valid(bath):
		return
	bath.visible = false
	Game.story_set("swPart_bowlfish")
	Game.sfx.play("pickup")
	Game.hud.toast("SHIP PART: THE CANOPY  (%d / 3)" % lv.parts_count(), 3.0)


func _after_trade() -> void:
	_warm = 1.0
	if Game.story_get("swPart_bowlfish"):
		bath.visible = false
	if fish.has("bather") and fish["bather"].has_method(&"set_bathing"):
		fish["bather"].call(&"set_bathing", false)
		var p := Vector3(BATH.x + 1.9, 0.0, BATH.z - 0.6)
		fish["bather"].call(&"place", p.x, ground(p.x, p.z), p.z, atan2(BATH.x - p.x, BATH.z - p.z))


func update(dt: float) -> void:
	_t += dt
	if _tip >= 0.0 and bath.visible:      # the bath tipped up on its hinge end: the water slides out, then it is lifted away
		_tip += dt
		var u := Cutscene.ease_(_tip / 2.4)
		bath.rotation = Vector3(-1.1 * u, BATH_YAW, 0.0)
		bath.position.y = ground(BATH.x, BATH.z) + 0.32 + 0.5 * u
		bath_water.visible = _tip < 1.6
		bath_water.scale.y = 1.0
		bath_water.position.y = -0.1 - 0.5 * u
	if Game.story_get("swPaid_bowlfish"):
		_warm = move_toward(_warm, 1.0, dt * 0.5)
	_mouth.emission = Color(0.3, 0.62, 0.5).lerp(Color(1.0, 0.58, 0.36), _warm)
	_mouth.emission_energy_multiplier = lerpf(0.45, 2.2, _warm)      # (cold they read as flat plates at 1.2: kept a faint glow)
	for l: OmniLight3D in pot_lights:      # the pots' mouths: cold and dim, warm and bright once paid
		l.light_color = Color(0.45, 0.75, 0.62).lerp(Color(1.0, 0.62, 0.42), _warm)
		l.light_energy = lerpf(0.35, 1.3, _warm) * (1.0 + 0.06 * sin(_t * 3.1 + l.position.x))
	for k: String in fish:
		var npc: Node3D = fish[k]
		npc.call(&"update", _t, dt)
		if npc.has_method(&"set_warm"):
			npc.call(&"set_warm", _warm)
