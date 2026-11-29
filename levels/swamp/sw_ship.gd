class_name SwShip
extends Cutscene
## The crashed ship (levels/swamp/swamp_level.gd), on the mud spit in the north between the villages, and the flight home. A small, old two-seat courier, nose down in the mud
## where it came in, picked apart by the swamp's villagers: its glass canopy is the Bowlfish's bath, the coil off its spine is the Lampmoths' "bright", its engine core is in Mother's
## throat. Nobody out here knows what it is; Prog does. Walk up to it and he looks it over (a talker in the shared dialogue, Prog's own lines); with all three parts it is fixed and
## the flight home plays: locked angles, hard cuts (memory: cutscene-and-boss-feel), the ship lifting off the spit and going away north over the swamp, then FOINT CITY.
## Built in code (UfBuild): chunky panels, a faded cream and teal paint with a rust-orange band, PS2-era and readable from across the swamp. The parts show in place only when it flies.
## It is the level's `cine` while `on` (core/view.gd). X skips to the end. Story flags: swShipSeen, swFlown.

const AT := Vector3(24.0, 0.0, 102.0)                 # the ship's middle (y from the floor)
const YAW := 2.5                                      # its nose toward the south-east, the furrow behind it to the north-west
const PITCH := 0.13                                   # nose down in the mud
const ROLL := 0.07
const STAND := {"x": 20.5, "y": 0.6, "z": 98.0, "yaw": 0.9}      # where Prog stands to look it over (the home stage's spawn)
const T_FLY := 15.0                                   # the flight's length

var lv: SwampLevel
var play := false
var t := 0.0
var root: Node3D                      # the whole ship (moved when it flies)
var parts: Dictionary = {}            # "lampmoth" / "bowlfish" / "mossback" -> its installed part (hidden until the flight)
var lamps: Array[OmniLight3D] = []
var _noz: Array[MeshInstance3D] = []
var _panel: OmniLight3D
var _trail: OmniLight3D
var _pt := 0.0
var _rest: Transform3D
var _said := false
var _hum: AudioStreamPlayer3D = null
var _rng := RandomNumberGenerator.new()


func setup(level: SwampLevel) -> void:
	lv = level
	name = "Ship"
	_rng.seed = 1999
	root = Node3D.new()
	root.name = "TheShip"
	lv.add_child(root)
	var gy := lv.ground.ground_y(AT.x, AT.z)
	_rest = Transform3D(Basis(Vector3.UP, YAW) * Basis(Vector3.RIGHT, PITCH) * Basis(Vector3.FORWARD, ROLL), Vector3(AT.x, gy - 0.25, AT.z))
	root.transform = _rest
	_build()
	_furrow()
	_collide(gy)
	Game.dialogue.add_talker({"id": "swamp_ship", "name": "THE SHIP", "x": STAND.x, "y": lv.ground.ground_y(STAND.x, STAND.z), "z": STAND.z, "yaw": 0.9, "radius": 3.2,
		"color": "#cfd8e0", "lines": _lines, "on_end": _talked, "shot": {"cam_dist": 4.2, "cam_side": 1.6, "cam_y": 1.6, "look_y": 1.2, "spot_fwd": 0.0, "spot_side": 0.0}})


# ---- the model -----------------------------------------------------------------------------------------------------------------------------------------------------------

func _build() -> void:
	var b := UfBuild.new(lv.world)
	b.mats["paint"] = b.mat("paint", Color(0.74, 0.72, 0.64), {"roughness": 0.55, "metallic": 0.25})      # (at 0.5 it was a black cut-out under the moon)
	b.mats["teal"] = b.mat("teal", Color(0.18, 0.4, 0.42), {"roughness": 0.5, "metallic": 0.3})
	b.mats["band"] = b.mat("band", Color(0.62, 0.26, 0.1), {"roughness": 0.65, "metallic": 0.2})
	b.mats["metal"] = lv.bowlfish._metal
	b.mats["dark"] = b.mat("dark", Color(0.03, 0.03, 0.035), {"roughness": 0.9})
	var I := Basis.IDENTITY
	var Z := Basis(Vector3.RIGHT, PI * 0.5)      # (UfBuild's cylinders run along +Z already; this one stands them up)
	# the fuselage: one rounded body turned on a lathe (tail cone, a fat middle with the rust-orange band round it, a long nose), squashed flatter than it is wide, and a spine
	var prof := PackedVector2Array([Vector2(0.35, -3.9), Vector2(0.75, -3.3), Vector2(1.0, -2.2), Vector2(1.08, -0.9), Vector2(1.1, 0.2), Vector2(1.1, 0.7), Vector2(1.06, 1.6),
		Vector2(0.92, 2.9), Vector2(0.7, 4.0), Vector2(0.42, 4.8), Vector2(0.12, 5.35)])
	var cols := PackedInt32Array([0x2e6668, 0xbdb8a4, 0xbdb8a4, 0xbdb8a4, 0x9e4218, 0x9e4218, 0xbdb8a4, 0xbdb8a4, 0x2e6668, 0x2e6668, 0x203c40])
	var fus := PlantBuild.lathe(prof, cols, 18, 0, 0.0, 0.0, 0.0, true)
	var fm := MeshInstance3D.new()
	var fmat := StandardMaterial3D.new()
	fmat.vertex_color_use_as_albedo = true
	fmat.roughness = 0.5
	fmat.metallic = 0.25
	fm.mesh = fus.mesh(fmat)
	fm.transform = Transform3D(Basis.from_scale(Vector3(1.15, 0.72, 1.0)) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 1.15, 0.0))
	root.add_child(fm)
	b.obox("paint", Transform3D(I, Vector3(0.0, 1.85, -1.1)), Vector3(0.45, 0.14, 2.0))      # the spine
	# the cockpit: an open hole in the top at the front, dark inside, two seats' backs showing (the canopy is in the Bowlfish's mud)
	b.obox("dark", Transform3D(I, Vector3(0.0, 1.75, 2.35)), Vector3(0.82, 0.2, 1.0))
	for s: float in [-1.0, 1.0]:
		b.obox("metal", Transform3D(I, Vector3(s * 0.86, 1.92, 2.35)), Vector3(0.05, 0.06, 1.05))      # the canopy's empty rails
		b.obox("dark", Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(s * 0.36, 2.0, 1.8)), Vector3(0.26, 0.32, 0.06))      # the seat backs
	# the wings: stubby and swept, one tip broken off and hanging
	for s: float in [-1.0, 1.0]:
		var wb := Basis(Vector3.UP, s * 0.35)
		b.obox("paint", Transform3D(wb, Vector3(s * 2.9, 0.95, -0.6)), Vector3(1.9, 0.12, 1.1))
		b.obox("teal", Transform3D(wb, Vector3(s * 4.3, 0.95, -1.05)), Vector3(0.5, 0.14, 0.95))
	b.obox("paint", Transform3D(Basis(Vector3.UP, -0.35) * Basis(Vector3.FORWARD, -0.7), Vector3(-5.1, 0.5, -1.3)), Vector3(0.45, 0.1, 0.7))      # the broken tip
	# the tail: a fin raked back, two small tailplanes
	b.obox("paint", Transform3D(Basis(Vector3.RIGHT, -0.45), Vector3(0.0, 2.5, -3.3)), Vector3(0.1, 1.0, 0.85))
	b.obox("band", Transform3D(Basis(Vector3.RIGHT, -0.45), Vector3(0.0, 3.05, -3.58)), Vector3(0.11, 0.18, 0.5))
	for s: float in [-1.0, 1.0]:
		b.obox("teal", Transform3D(Basis(Vector3.UP, s * 0.4), Vector3(s * 1.4, 1.5, -3.4)), Vector3(0.9, 0.07, 0.45))
	# the engines: two pods at the back of the body, nozzles glowing when it flies
	for s: float in [-1.0, 1.0]:
		b.ocyl("metal", Transform3D(I, Vector3(s * 1.55, 1.05, -2.0)), 0.52, 1.5, 14)
		b.ocyl("dark", Transform3D(I, Vector3(s * 1.55, 1.05, -3.55)), 0.42, 0.08, 14)
		b.ocyl("teal", Transform3D(I, Vector3(s * 1.55, 1.05, -0.3)), 0.56, 0.18, 14)
	# the engine bay on the spine: its hatch torn open and lying back, the empty socket ring (the core is in Mother)
	b.ocyl("dark", Transform3D(Z, Vector3(0.0, 2.05, -1.9)), 0.5, 0.12, 16)
	b.ocyl("metal", Transform3D(Z, Vector3(0.0, 2.12, -1.9)), 0.58, 0.05, 16)
	b.obox("paint", Transform3D(Basis(Vector3.RIGHT, -2.2), Vector3(0.0, 2.35, -2.95)), Vector3(0.62, 0.05, 0.6))
	# the coil's cradle on the spine behind the cockpit: two arms with nothing in them (the bright hangs in the Lampmoths' tree)
	for s: float in [-1.0, 1.0]:
		b.obox("metal", Transform3D(I, Vector3(s * 0.75, 2.35, 0.6)), Vector3(0.06, 0.32, 0.12))
	# the landing struts: one down, one folded under the mud
	b.ocyl("metal", Transform3D(Z, Vector3(1.0, 0.2, -1.2)), 0.08, 0.5, 6)
	b.obox("metal", Transform3D(I, Vector3(1.0, -0.25, -1.2)), Vector3(0.3, 0.05, 0.4))
	b.mats["panel"] = b.glow("panel", Color(0.45, 1.0, 0.6), 2.2)
	b.obox("panel", Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.0, 2.1, 3.3)), Vector3(0.6, 0.12, 0.03))      # the instrument panel, still lit after all this time
	b.commit(root)
	_panel = OmniLight3D.new()      # (it flickers: the eye goes to the open cockpit from across the spit)
	_panel.light_color = Color(0.5, 1.0, 0.65)
	_panel.light_energy = 1.2
	_panel.omni_range = 4.5
	_panel.position = Vector3(0.0, 2.1, 2.9)
	root.add_child(_panel)
	# the parts, in place, hidden until the flight
	var br := lv.village.bright.duplicate() as Node3D
	br.visible = false
	br.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.95), Vector3(0.0, 2.55, 0.6))
	root.add_child(br)
	parts["lampmoth"] = br
	var cn := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 1.0
	sm.is_hemisphere = true
	sm.radial_segments = 24
	sm.rings = 8
	cn.mesh = sm
	cn.material_override = lv.bowlfish._glass
	cn.scale = Vector3(0.88, 0.65, 1.15)
	cn.position = Vector3(0.0, 1.92, 2.35)
	cn.visible = false
	cn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cn)
	parts["bowlfish"] = cn
	var co := lv.mossback.core.duplicate() as Node3D
	co.visible = false
	co.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.9), Vector3(0.0, 2.1, -1.9))
	root.add_child(co)
	parts["mossback"] = co
	# the nozzles' glow and the running lights (off until the flight)
	var hot := StandardMaterial3D.new()
	hot.albedo_color = Color.BLACK
	hot.emission_enabled = true
	hot.emission = Color(1.0, 0.62, 0.35)
	hot.emission_energy_multiplier = 0.0
	for s: float in [-1.0, 1.0]:
		var nz := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.36
		cm.bottom_radius = 0.36
		cm.height = 0.04
		nz.mesh = cm
		nz.material_override = hot
		nz.transform = Transform3D(Z, Vector3(s * 1.55, 1.05, -3.64))
		root.add_child(nz)
		_noz.append(nz)
	_trail = OmniLight3D.new()      # (the engines' light on the water and the trees as it lifts; what is left of it, far off, in the last shot)
	_trail.light_color = Color(1.0, 0.6, 0.32)
	_trail.light_energy = 0.0
	_trail.omni_range = 14.0
	_trail.position = Vector3(0.0, 1.0, -4.6)
	root.add_child(_trail)
	for p: Vector3 in [Vector3(-5.0, 1.0, -1.4), Vector3(4.9, 1.0, -1.4), Vector3(0.0, 3.5, -3.7)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.2, 0.15) if p.x < 0.0 else (Color(0.3, 1.0, 0.45) if p.x > 0.0 else Color(1.0, 1.0, 1.0))
		l.light_energy = 0.0
		l.omni_range = 3.0
		l.position = p
		root.add_child(l)
		lamps.append(l)


## the furrow it ploughed coming in: two ridges of mud thrown up behind it, a few torn-up roots
func _furrow() -> void:
	var g := PlantBuild.Geo.new()
	var back := Vector3(-sin(YAW), 0.0, -cos(YAW))
	var side := Vector3(cos(YAW), 0.0, -sin(YAW))
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		for k in 8:
			var u := k / 7.0
			var p := AT + back * (4.0 + u * 16.0) + side * s * (1.8 + 0.4 * sin(u * 5.0))
			p.y = lv.ground.ground_y(p.x, p.z) - 0.1
			pts.append(p)
		g.merge(PlantBuild.tube(PlantBuild.curve(pts, 3), 0.55, 0.2, 7, 0x2a2018, 0x3a3020, 0.4, s * 7.0, true, 0.45))
	for k in 5:
		var p := AT + back * _rng.randf_range(5.0, 18.0) + side * _rng.randf_range(-3.0, 3.0)
		p.y = lv.ground.ground_y(p.x, p.z)
		var d := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(0.3, 0.9), _rng.randf_range(-1.0, 1.0)).normalized()
		g.merge(PlantBuild.tube(PlantBuild.curve(PackedVector3Array([p, p + d * 0.8 + side * 0.3, p + d * 1.6]), 3), 0.1, 0.03, 5, 0x3a3226, 0x2a241c))
	SwFlora._cool(g)
	var mi := MeshInstance3D.new()
	mi.name = "ShipFurrow"
	mi.mesh = g.mesh(lv.flora.m["knee"])
	lv.add_child(mi)


func _collide(gy: float) -> void:
	lv.world.add({"kind": "box", "cx": AT.x, "cz": AT.z, "hx": 1.2, "hz": 4.6, "yaw": YAW, "bottom": gy - 1.0, "top": gy + 2.2, "tag": "wall"})
	for s: float in [-1.0, 1.0]:
		var c := _rest * Vector3(s * 3.4, 0.95, -0.7)
		lv.world.add({"kind": "box", "cx": c.x, "cz": c.z, "hx": 2.0, "hz": 1.0, "yaw": YAW + s * 0.35, "bottom": gy - 1.0, "top": c.y + 0.2, "tag": "wall"})


# ---- the talk ------------------------------------------------------------------------------------------------------------------------------------------------------------

func _lines() -> Array:
	if lv.parts_count() >= 3:
		return [SwLines.talk("p_ship_03")]
	if not Game.story_get("swShipSeen"):
		return [SwLines.talk("p_ship_01")]
	return [SwLines.talk("p_ship_02")]


func _talked(_d: Variant) -> void:
	Game.story_set("swShipSeen")
	if lv.parts_count() >= 3:
		start()
	else:
		Game.hud.toast("SHIP PARTS  %d / 3" % lv.parts_count(), 2.4)


# ---- the flight ----------------------------------------------------------------------------------------------------------------------------------------------------------

func start() -> void:
	on = true
	t = 0.0
	_said = false
	enter_cine(true)
	lv.hush = true
	for k: String in parts:
		(parts[k] as Node3D).visible = true
	var an: Animator = Game.animator
	if an != null:
		an.actor.visible = false      # (he is in the cockpit: the camera never comes close enough to see in)
	var p := "res://assets/sfx/swamp/ship_launch.wav"
	if ResourceLoader.exists(p):
		_hum = AudioStreamPlayer3D.new()
		_hum.stream = load(p)
		_hum.bus = &"SFX"
		_hum.unit_size = 14.0
		_hum.max_distance = 400.0
		root.add_child(_hum)
		_hum.play()


func skip() -> void:
	if not on:
		return
	t = T_FLY
	_finish()


func _finish() -> void:
	if not on:
		return
	on = false
	Game.story_set("swFlown")
	var an: Animator = Game.animator
	if an != null:
		an.actor.visible = true
	leave_cine()
	Game.doors.travel({"to": "hub", "loading": "FOINT CITY"})      # (the shared level change: fade, save, swap, fade in. Where he lands in FOINT is the hub's default spawn for now)


## the ship's flight: sits and wakes (0-3), lifts and hovers, shaking off the mud (3-6.5), climbs over the trees turning north (6.5-10), goes away north, small (10-15)
func _ship_xf(tt: float) -> Transform3D:
	var up := Cutscene.ease_(Cutscene.seg(tt, 3.0, 6.0)) * 3.0 + Cutscene.ease_in(Cutscene.seg(tt, 6.0, 15.0)) * 60.0
	var lvl := Cutscene.ease_(Cutscene.seg(tt, 3.0, 5.5))      # it levels out as it lifts
	var turn := Cutscene.ease_(Cutscene.seg(tt, 6.5, 10.0)) * wrapf(0.25 - YAW, -PI, PI)      # round to the north-north-east
	var yaw := YAW + turn
	var fwd := Cutscene.ease_in(Cutscene.seg(tt, 7.5, 15.0)) * 260.0
	var wob := 0.04 * sin(tt * 9.0) * Cutscene.seg(tt, 3.0, 4.0) * (1.0 - Cutscene.seg(tt, 6.0, 7.0))
	var bank := -0.35 * sin(PI * Cutscene.seg(tt, 6.5, 10.0)) * signf(wrapf(0.25 - YAW, -PI, PI))
	var B := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PITCH * (1.0 - lvl) - 0.12 * Cutscene.seg(tt, 7.0, 9.0)) * Basis(Vector3.FORWARD, ROLL * (1.0 - lvl) + wob + bank)
	var o := _rest.origin + Vector3.UP * up + Vector3(sin(yaw), 0.0, cos(yaw)) * fwd
	return Transform3D(B, o)


func update(dt: float) -> void:
	_pt += dt
	_panel.light_energy = 1.2 if fmod(_pt * 0.7, 1.0) > 0.08 or fmod(_pt * 7.0, 1.0) > 0.5 else 0.2
	if not on:
		return
	if Game.ui.dlg_req or (Inp.using_pad and Inp.btn(&"attack").pressed):
		Game.ui.dlg_req = false
		Inp.btn(&"attack").pressed = false
		skip()
		return
	t += dt
	root.transform = _ship_xf(t)
	var wake := Cutscene.seg(t, 0.6, 3.0)      # the lights come on one by one, the nozzles light
	for i in lamps.size():
		lamps[i].light_energy = (1.6 if fmod(t * 1.3 + i * 0.3, 1.0) < 0.5 or i == 2 else 0.4) * clampf(wake * 3.0 - i, 0.0, 1.0)
	for nz: MeshInstance3D in _noz:
		(nz.material_override as StandardMaterial3D).emission_energy_multiplier = 6.0 * Cutscene.seg(t, 1.5, 3.2) + 3.0 * sin(t * 30.0) * Cutscene.seg(t, 3.0, 3.5)
	_trail.light_energy = 5.0 * Cutscene.seg(t, 2.6, 3.6) * (1.0 + 0.15 * sin(t * 40.0))
	if t > 3.0 and t < 6.5:
		Game.fx.shake = maxf(Game.fx.shake, 0.12)
	if t > 10.5 and not _said:
		_said = true
		var st := SwLines.clip("p_fly_01")
		if st != null:
			var cp := Game.view.camera.global_position if Game.view.camera != null else root.position
			Game.sfx.clip_at(st, cp.x, cp.y, cp.z, {"range": 60.0, "gain": 1.2, "voice": true})      # (he says it in the cockpit; heard at the camera)
		Game.hud.subtitle({"name": SwLines.who("p_fly_01"), "text": SwLines.text("p_fly_01"), "dur": (st.get_length() if st != null else 2.4) + 0.4})
	# the shots
	var s := root.position
	var side := Vector3(cos(YAW), 0.0, -sin(YAW))
	var fwd := Vector3(sin(YAW), 0.0, cos(YAW))
	if t < 3.0:      # wide and low across the spit: it sits there and wakes up
		shot(AT + fwd * 11.0 + side * 7.0 + Vector3.UP * 1.4, AT + Vector3.UP * 1.4, 52.0)
	elif t < 6.5:    # low by the engines: it pulls out of the mud and hovers
		shot(AT - fwd * 6.5 + side * 5.0 + Vector3.UP * 0.6, s + Vector3.UP * 1.2, 58.0)
	elif t < 10.0:   # from the Bramble Ring's lookout: it climbs over the trees, turning
		shot(Vector3(-10.0, 6.0, 76.0), s, 38.0)
	else:            # from over the canopy behind it: away north over the swamp toward the moon, the engines a light going small
		shot(Vector3(18.0, 36.0, 92.0), s.lerp(Vector3(s.x, 40.0, s.z + 40.0), 0.3), 42.0)
	if t >= T_FLY:
		_finish()
