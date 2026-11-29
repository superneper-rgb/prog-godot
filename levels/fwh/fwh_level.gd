class_name FwhLevel
extends Level
## FOINT WAREHOUSE (slice), new 2026-11-24: the warehouse heist, built stretch by stretch, each judged before the next (docs/foint_warehouse.md). First: the ROOF in the rain (RAILJACK in), DISPATCH (the first
## fight: where FOINT fires its parcels over the city), the PARCEL LINE (a jumping course on conveyor belts). Second: SORTING (a fight under the tower that decides what you get), the MACHINE HALL (jumps over a
## furnace) and FREIGHT (a dock full of robots, and the carriage down). Third: the SCRAP CRANES (a jumping course), RECLAMATION (a fight with ramming heavies), CONTAINMENT (the vault, Batch 07, the biggest
## fight), OUTBOUND (up a shaft ahead of the Slag Compactor) and THE YARD (the Foreman, the van). One FwhSection each;
## fwh_layout.gd (the static pieces: colliders here, and what tools/fwh dresses and bakes), fwh_art.gd (the baked art and the moving models), fwh_machines.gd (what moves and carries),
## fwh_doors.gd (where robots come from), fwh_nav.gd (their floors), fwh_outside.gd (the city, the sky, the rain), fwh_sound.gd (what it all sounds like).
## One Blockout runs the stages, F6 checkpoints, the objective panel and respawning; its arrow and beam are off: the painted line, the lit doors and the safety posters lead.

const SECTION_SCRIPTS: Array[GDScript] = [preload("res://levels/fwh/fwh_roof.gd"), preload("res://levels/fwh/fwh_dispatch.gd"), preload("res://levels/fwh/fwh_parcel.gd")]
## A stretch being built is loaded only in a developer's game (FWH_NEXT=1), so nobody walks into a half-made room; NEXT_DONE opens it. Now: everything from Sorting to the Yard (2026-11-25).
const NEXT_SCRIPTS: Array[String] = ["res://levels/fwh/fwh_sorting.gd", "res://levels/fwh/fwh_machine.gd", "res://levels/fwh/fwh_freight.gd",
	"res://levels/fwh/fwh_scrap.gd", "res://levels/fwh/fwh_reclaim.gd", "res://levels/fwh/fwh_vault.gd", "res://levels/fwh/fwh_outbound.gd", "res://levels/fwh/fwh_apron.gd"]
const NEXT_DONE := true

## A zone's air: what lights whoever is in it (sky colour, ground colour, strength), its haze.
class Air:
	var sky: Color
	var ground: Color
	var k: float
	var fog: Color
	var dens: float
	func _init(p_sky: Color, p_ground: Color, p_k: float, p_fog: Color, p_dens: float) -> void:
		sky = p_sky
		ground = p_ground
		k = p_k
		fog = p_fog
		dens = p_dens

var AIR := {
	"roof": Air.new(Color("8c98d8"), Color("3a3138"), 1.9, Color("1a1530"), 0.0056),
	"dispatch": Air.new(Color("cfe2ea"), Color("3a4a50"), 2.0, Color("0b1b24"), 0.0060),
	"parcel": Air.new(Color("cfe2ea"), Color("3a4a50"), 2.7, Color("0b1b24"), 0.0068),
	"sorting": Air.new(Color("cfe2ea"), Color("3a4a50"), 2.7, Color("0b1b24"), 0.0060),
	"machine": Air.new(Color("b8d2e0"), Color("24606c"), 2.6, Color("0a1a22"), 0.0062),
	"freight": Air.new(Color("cfe2ea"), Color("3a4a50"), 2.7, Color("0b1b24"), 0.0056),
	"scrap": Air.new(Color("cfe2ea"), Color("24525c"), 2.5, Color("081a22"), 0.0064),
	"reclaim": Air.new(Color("cfe2ea"), Color("3a4a50"), 2.6, Color("0b1b24"), 0.0056),
	"vault": Air.new(Color("d8ecf2"), Color("44565c"), 2.7, Color("0c2029"), 0.0054),
	"outbound": Air.new(Color("cfe2ea"), Color("5a3038"), 2.5, Color("0b1920"), 0.0060),
	"yard": Air.new(Color("9fb4d0"), Color("30363c"), 2.0, Color("0e1626"), 0.0052),
}
## A room's palette over its paint (the user's for Dispatch, 2026-11-25): 30% petroleum, 25% cold steel, 20% navy teal, 10% olive, 7% blackened steel, 5% sage; the 3% turquoise is the line and the glow.
const PETROL := Color("27596b")
const COLD := Color("557b8c")
const NAVY := Color("122d3e")
const OLIVE := Color("34492a")
const BLACK := Color("0a1216")
const SAGE := Color("587a66")
const PAINT := {"wall_lower": PETROL, "wall_upper": NAVY, "wall_violet": PETROL, "wall_green": PETROL, "wall_blue": PETROL, "wall_dock": PETROL, "hull_slate": PETROL, "hull_teal": PETROL, "floor_plate": COLD, "floor_concrete": COLD,
	"steel": COLD, "hull_yellow": OLIVE, "hull_orange": NAVY, "hull_red": NAVY, "hull_cream": SAGE, "pod_cream": SAGE, "pod_teal": PETROL, "pod_red": NAVY, "trim": SAGE, "cast": BLACK, "rubber": BLACK, "belt": BLACK, "grate": BLACK,
	"cont_red": NAVY, "cont_teal": PETROL, "cont_cream": COLD, "cont_orange": OLIVE, "roof": NAVY}
## How far each zone's baked light leans to the cold (a room with a fire in it keeps some of the fire).
const LEAN := {"roof": 0.8, "dispatch": 0.85, "parcel": 0.95, "sorting": 0.8, "machine": 0.6, "freight": 0.85, "shaft": 0.85, "scrap": 0.8, "reclaim": 0.85, "vault": 0.85, "outbound": 0.7, "yard": 0.8}
const GAIN := {"roof": 1.9, "dispatch": 1.1, "parcel": 2.0, "sorting": 2.7, "machine": 2.2, "freight": 2.5, "shaft": 2.5, "scrap": 2.4, "reclaim": 2.4, "vault": 2.4, "outbound": 2.4, "yard": 1.5}     # each zone's baked light, up or down
const SHEEN := {"roof": 4.0, "dispatch": 0.7, "parcel": 3.0, "sorting": 2.4, "machine": 2.6, "freight": 2.2, "shaft": 2.2, "scrap": 1.6, "reclaim": 1.4, "vault": 1.6, "outbound": 1.4, "yard": 2.6}     # and how strongly its wet or painted surfaces throw the room back

var lay: FwhLayout
var art: FwhArt
var mach: FwhMachines
var doors: FwhDoors
var out: FwhOutside
var snd: FwhSound
var puffs: FwhPuffs
var curtains: FwhCurtains
var bo: Blockout = null
var sections: Array[FwhSection] = []
var next := NEXT_DONE or OS.get_environment("FWH_NEXT") == "1"
var alarm := false
var loadout: Array = ["pistol", "legacy_smg"]      # what Prog has when he gets here (user, 2026-11-24): the service pistol and the SMG
var equip := "pistol"
var kills: Array = []             # fall volumes: [x0, x1, z0, z1, y]: below y inside one puts him back on the last landing
var zone := "roof"                # where the camera is
var _air := ""
var _mix := 1.0
var _from: Air
var _plates: Array = []           # [Label3D, key]
var _pad := false

var look := {"ao": 0.25, "ao_radius": 1.0, "ao_fade": 50.0, "bloom": 0.55, "bloom_threshold": 0.95, "bloom_knee": 0.3, "scurve": 0.12, "saturation": 0.98, "vignette": 0.34, "vignette_tint": [0.008, 0.0, 0.028], "grain": 0.015}


func build() -> void:
	world.fall_reset_y = -90.0
	world.target_spots = []            # no shooting-range dummies here; the clerk's target stands far off under the plant
	world.clerk_spot = [0.0, -400.0]
	world.pickup_spots = [[-10.0, -26.0, 24.0], [22.0, 16.0, 18.0], [-23.0, 45.0, 12.0], [22.0, 33.0, 12.0], [12.0, 14.0, 12.0], [30.0, 28.0, 12.0], [75.5, -11.0, 12.0], [50.5, -2.4, 14.0]]
	if next:
		(world.pickup_spots as Array).append_array([[84.0, 24.6, 8.5], [119.0, -5.2, 8.5], [108.6, 12.2, 4.2], [134.6, 40.4, 3.0], [88.0, 44.4, 3.0], [130.0, -1.0, 3.0], [160.0, 43.6, 3.2], [191.6, 47.0, -4.2], [148.0, 60.0, -4.2],
			[137.0, 68.0, -4.2], [121.0, 78.4, -10.0], [179.4, 78.0, -10.0], [130.6, 95.6, -4.0], [169.0, 94.0, -4.0], [121.4, 126.6, -10.0], [178.6, 126.6, -10.0], [150.0, 86.6, -10.0], [147.0, 121.0, -10.0], [153.0, 107.6, -10.0],
			[161.0, 152.0, -9.4], [147.0, 173.4, -12.0], [91.0, 147.0, -22.0], [91.0, 193.0, -22.0], [64.3, 166.0, -22.0], [72.8, 170.0, -18.0], [55.8, 170.0, -18.0], [40.0, 146.0, -22.0], [40.0, 194.0, -22.0],
			[24.6, 157.0, -22.0], [24.6, 183.0, -22.0], [-4.0, 196.0, -18.0], [-25.6, 170.0, -22.0], [-4.0, 164.4, -22.0], [-14.0, 144.4, -22.0], [4.0, 189.0, -22.0], [-32.0, 133.6, -5.4], [0.4, 102.2, -17.4],
			[-47.0, 120.6, 0.0], [-75.0, 91.0, 0.0], [-75.0, 145.0, 0.0], [-101.0, 104.0, 0.0], [-101.0, 132.0, 0.0], [-62.0, 118.0, 0.0]])
	art = FwhArt.new(self)
	art.load_models()
	lay = FwhLayout.new(world)
	mach = FwhMachines.new(world)
	doors = FwhDoors.new(self, world)
	out = FwhOutside.new(self, world)
	out.sky()
	out.city(Vector3(0.0, 0.0, 0.0), 260.0, 900.0, 170, Rect2(-130.0, -130.0, 260.0, 260.0))
	out.ground(-0.5)
	out.build_rain(1300)
	puffs = FwhPuffs.new(self)
	curtains = FwhCurtains.new()
	snd = FwhSound.new(self)
	bo = Blockout.new(self, {"id": id, "name": "FOINT WAREHOUSE", "on_enter_stage": _on_enter_stage, "complete_text": "Batch 07 delivered" if next else "Sorting is shut: the end of this slice", "on_complete": _on_complete})
	bo._guide_on = false
	bo._guide_root.visible = false
	for scr: GDScript in SECTION_SCRIPTS:
		var s: FwhSection = scr.new(self)
		sections.append(s)
		s.build()
	if next:
		for path: String in NEXT_SCRIPTS:
			var s: FwhSection = (load(path) as GDScript).new(self)
			sections.append(s)
			s.build()
	curtains.build(self)
	for s in sections:
		s.stages(bo)
	bo.build_checkpoints()
	for z: String in GAIN:
		if FwhArt.exists(z) and (next or z in ["roof", "dispatch", "parcel"]):
			var env := "res://assets/fwh/%s_env.png" % (z if z != "shaft" else "freight")
			art.load_zone(z, load(env if ResourceLoader.exists(env) else "res://assets/fwh/freight_env.png"), float(GAIN[z]), float(SHEEN[z]))
	for s in sections:
		var z := s.node.name.to_lower()
		art.recolour(z, PAINT, Color(0.82, 0.96, 1.0), float(LEAN[z]), s.node)
	art.recolour("shaft", PAINT, Color(0.82, 0.96, 1.0), float(LEAN["shaft"]), section("Freight").node if next else section("Roof").node)
	_set_air("roof", true)
	Game.view.apply_render_state({"background": Color("0d0b18"), "tone_mapping": View.TONE_ACES, "exposure": 1.25, "sun": [Color("aebcf0"), 0.55], "sun_cast": false, "clip": [0.1, 1600.0]})


func on_enter() -> void:
	doors.set_leaves(true)
	for s in sections:
		doors.navs.append_array(s.navs())
	doors.set_leaves(false)
	bo.on_level_entered()
	_warm()


## Everyone who will walk out of a door, drawn once under the roof where nobody sees it: the first of a kind costs 60 to 200 ms to make, and that belongs to the loading.
func _warm() -> void:
	var at := Vector3(-9.4, 20.6, -55.0)
	var made: Array[Robot] = []
	if next:
		Game.enemy_views.add_batch(RobotGfx.heavy_gfx("suppression").batch)
		Game.enemy_views.add_batch(RobotGfx.heavy_gfx("assault").batch)
	for kind: String in ["robot", "drone", "spider", "gun", "ram", "worker_punch", "worker_jack", "worker_bumper"]:
		if next or kind == "robot" or kind.begins_with("worker"):
			var r := doors.spawn(kind, at + Vector3(float(made.size()) * 1.2 - 3.6, 0.0, 0.0), 0.0)
			if r != null:
				made.append(r)
	# the heavies' aiming laser and its dot
	var show: Array[Node3D] = []
	if next:
		var im := ImmediateMesh.new()
		im.surface_begin(Mesh.PRIMITIVE_LINES)
		im.surface_add_vertex(Vector3.ZERO)
		im.surface_add_vertex(Vector3(1.0, 0.0, 0.0))
		im.surface_end()
		var mi := MeshInstance3D.new()
		mi.mesh = im
		mi.material_override = VhKit.unlit(0xff2020, 0.9)
		mi.position = at
		add_child(mi)
		show.append(mi)
		var dot := MsKit.sprite8(self, 0xff3020, 0.9, 0.35)
		dot.position = at
		show.append(dot)
		# the Foreman's tells (its purge lanes, warning rings, cells)
		var y := section("Yard")
		if y != null:
			show.append_array((y.get(&"view") as FwhForemanView).warm_meshes(self, at + Vector3(0.0, 1.0, 0.0)))
	for i in 14:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	for n in show:
		n.queue_free()
	for r in made:
		doors.bots.erase(r)
		Game.despawn_enemy(r)
	for i in range(doors.heavies.size() - 1, -1, -1):
		if made.has(doors.heavies[i].r):
			doors.heavies[i].dispose()
			doors.heavies.remove_at(i)


func on_exit() -> void:
	for s in sections:
		s.leave()
	bo.dispose()
	doors.clear()
	snd.stop()


func _on_enter_stage(_b: Blockout, info: Dictionary) -> void:
	if info.get("retry", false):
		mach.sync(0.0)
		mach.last_pad = null


## As far as this slice goes.
func _on_complete(_b: Blockout) -> void:
	if not next:
		snd.say("h_end")


func section(nm: String) -> FwhSection:
	for s in sections:
		if s.node.name == nm:
			return s
	return null


func tick(dt: float) -> void:
	var P := Game.player
	bo.update(dt, P, Game.combat)
	mach.update(dt, P)
	doors.update(dt, P)
	for s in sections:
		s.tick(dt, P)
	snd.update(dt, P)
	puffs.update(dt)
	curtains.update(P, doors.bots)
	if P != null and not P.dead:
		for k: Array in kills:
			if P.x > float(k[0]) and P.x < float(k[1]) and P.z > float(k[2]) and P.z < float(k[3]) and P.y < float(k[4]):
				fall_back(P)
				break
	if Inp.using_pad != _pad:
		_pad = Inp.using_pad
		for p: Array in _plates:
			(p[0] as Label3D).text = _key(p[1])


## A missed jump: back on the last landing, no health lost.
func fall_back(P: Player) -> void:
	P.reset()
	P.invuln = maxf(P.invuln, 1.0)
	Game.rig.snap_to(P)
	Game.hud.toast("RETURN TO SENDER", 1.4)
	snd.stamp()


func camera_placed(cam: Vector3, real_dt: float) -> void:
	var z := "dispatch"
	if next and cam.z > 80.0 and (cam.x < 95.2 or cam.z > 130.4 and float(section("Freight").get(&"lift")) > 35.0):
		if cam.x < -42.4:
			z = "yard"
		elif cam.z < 137.0 and cam.x < 6.0:
			z = "outbound"
		elif cam.x < 28.0:
			z = "vault"
		elif cam.x < 95.2:
			z = "reclaim"
		else:
			z = "scrap"
	elif cam.z < (-13.2 if cam.x < 27.0 else -17.0) and cam.x < 79.0 or cam.y > 31.5 or cam.x < -27.5:
		z = "roof"
	elif next and cam.z > 63.0 and cam.x > 100.0:
		z = "freight"
	elif next and cam.x > 139.5:
		z = "machine"
	elif next and cam.x > 79.4:
		z = "sorting"
	elif cam.x > 27.0:
		z = "parcel"
	zone = z
	for s in sections:
		s.seen(z, cam)
	# what can be seen from here: the roof through the lobby's door, Dispatch through it and through the way on, the Parcel Line through the way on
	var d := section("Dispatch")
	var open_top: bool = section("Roof").get(&"door_open")
	var open_low: bool = (d.get(&"d_exit") as FwhDoors.Door).open_f > 0.0
	art.show_zone("roof", z == "roof" or (z == "dispatch" and open_top and cam.z < 20.0 and absf(cam.x) < 16.0))
	art.show_zone("dispatch", z == "dispatch" or (z == "roof" and open_top) or (z == "parcel" and open_low and cam.x < 50.0))
	art.show_zone("parcel", z == "parcel" or (z == "dispatch" and open_low) or (z == "sorting" and cam.x < 110.0))
	d.node.visible = art.zones["dispatch"].node.visible
	curtains.node.visible = z != "roof" or d.node.visible       # (from across a room the curtain still hangs in its doorway)
	section("Parcel").node.visible = art.zones["parcel"].node.visible
	section("Roof").node.visible = art.zones["roof"].node.visible or z == "dispatch"
	if z != _air:
		_set_air(z, false)
	if _mix < 1.0:
		_mix = minf(1.0, _mix + real_dt / 0.8)
		var a: Air = AIR[_air]
		var e := _mix * _mix * (3.0 - 2.0 * _mix)
		Game.view.set_hemi(_from.sky.lerp(a.sky, e), _from.ground.lerp(a.ground, e), lerpf(_from.k, a.k, e))
		Game.view.set_fog_exp2(_from.fog.lerp(a.fog, e), lerpf(_from.dens, a.dens, e))
	var outside := 1.0 if z == "roof" or z == "yard" else 0.0
	out.ground_mi.visible = z == "roof" or z == "yard"      # (it would cut through the Parcel Line's pit)
	out.update(cam, outside, real_dt)
	snd.place(z, real_dt)


func _set_air(z: String, now: bool) -> void:
	var a: Air = AIR[z]
	if _air != "":
		var o: Air = AIR[_air]
		_from = Air.new(o.sky, o.ground, o.k, o.fog, o.dens)
	else:
		_from = a
	_air = z
	_mix = 1.0 if now else 0.0
	if now:
		Game.view.set_hemi(a.sky, a.ground, a.k)
		Game.view.set_fog_exp2(a.fog, a.dens)


## The level's cine (core/view.gd reads it): the Foreman's entrance, the escape.
var cine: Variant:
	get:
		var y := section("Yard")
		return y.call(&"cine") if y != null else null

var checkpoints: Array:
	get:
		return bo.checkpoints if bo != null else []


func load_checkpoint(which: Variant) -> bool:
	return bo.load_cp(which)


## A real lamp for what moves (the baked surfaces do not see it).
func lamp(at: Vector3, color: Color, energy: float, reach: float, parent: Node3D = null) -> OmniLight3D:
	if color.g > 0.5 and lay.zone != "dispatch":
		color = color.lerp(Color(0.8, 0.95, 1.0), 0.75)      # (the house light; red stays red)
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.0
	l.light_specular = 0.5
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 48.0
	l.distance_fade_length = 16.0
	(parent if parent != null else self).add_child(l)
	return l


## The plate under a safety poster: which button does what it forbids, for the pad or the keys in hand.
func plate(at: Vector3, n: Vector2, key: String, size: float = 0.2) -> void:
	var l := Label3D.new()
	l.font = load("res://assets/fonts/Rajdhani-Bold.ttf")
	l.font_size = 96
	l.pixel_size = size / 70.0
	l.modulate = Color(0.86, 0.70, 0.44)
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.text = _key(key)
	l.position = at + Vector3(n.x, 0.0, n.y) * 0.012
	l.rotation.y = atan2(n.x, n.y)
	add_child(l)
	_plates.append([l, key])


static func _key(k: String) -> String:
	var p := Inp.using_pad
	match k:
		"jump":
			return "A" if p else "SPACE"
		"jump2":
			return "A, A" if p else "SPACE, SPACE"
		"strike":
			return "X" if p else "V"
		"shoot":
			return "RT" if p else "LEFT MOUSE"
		"strafe":
			return "LB + A" if p else "F + SPACE"
		"hack":
			return "B" if p else "E"
		"sprint":
			return "L3" if p else "SHIFT"
		"leap":
			return "RB + A" if p else "C + SPACE"
		"slam":
			return "A, A, X" if p else "SPACE, SPACE, V"
		"flip":
			return "LB + A" if p else "F + SPACE"
	return k


## A conveyor belt from a to b (its top at a.y), w wide, carrying at `speed` m/s from a toward b. Its frame and rubber are the baked art's.
func belt(a: Vector3, b: Vector3, w: float, speed: float, o: Dictionary = {}) -> FwhMachines.Belt:
	lay.pieces.append({"zone": lay.zone, "style": "belt", "kind": "belt", "a": [a.x, a.y, a.z], "e": [b.x, b.y, b.z], "w": w, "speed": speed, "o": o})
	var dir := (b - a).normalized()
	var side := Vector3(dir.z, 0.0, -dir.x)
	var xs := [a.x - side.x * w * 0.5, a.x + side.x * w * 0.5, b.x - side.x * w * 0.5, b.x + side.x * w * 0.5]
	var zs := [a.z - side.z * w * 0.5, a.z + side.z * w * 0.5, b.z - side.z * w * 0.5, b.z + side.z * w * 0.5]
	var x0: float = xs.min()
	var x1: float = xs.max()
	var z0: float = zs.min()
	var z1: float = zs.max()
	var s := world.add({"kind": "box", "cx": (x0 + x1) * 0.5, "cz": (z0 + z1) * 0.5, "hx": (x1 - x0) * 0.5, "hz": (z1 - z0) * 0.5, "bottom": a.y - 0.7, "top": a.y, "tag": "belt"})
	return mach.belt(s, dir * speed)


## A parcel going round `path` (time -> offset from `at`): a model, a collider under it, carrying whoever stands on it.
func parcel(nm: String, size: Vector3, at: Vector3, parent: Node3D, path: Callable, solid: bool = true) -> FwhMachines.Mover:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	art.model(nm, n)
	var s := world.add({"kind": "box", "cx": at.x, "cz": at.z, "hx": size.x * 0.5, "hz": size.z * 0.5, "bottom": at.y, "top": at.y + size.y, "tag": "parcel"})
	if not solid:
		s.set_off(true)
	return mach.mover(s, n, path)
