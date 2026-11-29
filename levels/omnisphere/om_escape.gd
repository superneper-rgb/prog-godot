class_name OmEscape
extends RefCounted
## OMNISPHERE: THE PODIUM. The JS escape.js (and the port) was "the collapse": maintenance brackets up the outside of the drum, a run along the top of the conduit under surges you had to be airborne for, a span Juniper caught, debris that hit you from the sky. Reworked (user, 2026-11-20: nothing in it used the jetpack, the surges and the falling rock were hazards nobody could read, and FOINT never really tried to stop you). Now:
## JUNIPER WALKS OUT (unchanged: punches the west wall, tears the lower siphon lines out, leaps to the island, hauls himself up the podium; every footfall shakes the floor, and whatever FOINT has under his feet is finished).
## THE CROSSING: the first of his halos (om_flight.gd) carry you over the magma from the breach to the podium.
## THE BATTLE OF THE PODIUM: under the sphere, on 140 m of open deck, FOINT lands everything: four dropship squads and a gunship. You hold it alone until he tops the rim; from then on he is in the fight (om_ally.gd).
## THE THROW: he holds his hands out. Fly into them and he throws you 140 m up, round the outside of the riser, onto the containment ring.
## The bridge south still drops segment by segment when he is freed. The art is exported; the conduit stays up as scenery (a crashing gunship takes a piece of it).

# the four squads. hover: where the dropship stops (degrees round the sphere's axis, metres out); each soldier: [kind, heavy variant or costume, gun, degrees, metres out]. All of it on the north half: the conduit hangs over the south
const SQUADS := [
	{"hover": [290.0, 20.0], "squad": [["goon", "security", "smg", 275.0, 26.0], ["goon", "security", "pistol", 305.0, 22.0], ["goon", "security", "smg", 320.0, 30.0], ["robot", "assault", "", 290.0, 14.0]]},
	{"hover": [215.0, 34.0], "squad": [["goon", "hazmat", "", 205.0, 30.0], ["robot", "suppression", "", 222.0, 38.0], ["drone", "", "", 200.0, 24.0], ["drone", "", "", 232.0, 28.0]]},
	{"hover": [335.0, 30.0], "squad": [["robot", "elite", "", 335.0, 26.0], ["goon", "security", "smg", 322.0, 34.0], ["goon", "security", "smg", 350.0, 34.0]]},
	{"hover": [250.0, 36.0], "squad": [["robot", "assault", "", 250.0, 30.0], ["goon", "hazmat", "", 264.0, 36.0], ["drone", "", "", 238.0, 30.0], ["drone", "", "", 256.0, 22.0]]},
]
# what stands on the podium to fight round (new: it was 140 m of bare plate). [kind, metres east of the sphere's axis, metres south of it, yaw]. All of it clear of Juniper's two walks across and of where the dropships set down
const PROPS := [
	["pylon", 35.0, 25.0, .4], ["crates", 27.0, 33.0, -.3], ["wall", 21.0, 17.0, .9],
	["pylon", -30.0, -34.0, 0.0], ["pylon", 1.0, -41.0, .2], ["pylon", 31.0, -31.0, 0.0],
	["crates", -15.0, -31.0, .5], ["crates", 16.0, -29.0, -.4], ["wall", -24.0, -45.0, .3], ["wall", 22.0, -44.0, -.3],
	["crates", -44.0, -22.0, .2], ["wall", 48.0, -16.0, 1.4],
]
const GUN_HP := 600.0
const THROW_T := 3.3      # seconds from his hands to the ring
const THROW_TO := 192.0   # degrees round the axis where you come down (north of the riser's feed bridge at 180)
const RING_Y := 170.02    # the ring's deck (OmSummit.DECK)


## the podium's surface at radius r from the sphere's axis, as landmark.js draws it: flat at 31 to r 40, a gentle fall to 29 at r 64, then a chamfer down to the rim at r 70 (23). null = off the podium
static func podium_y(r: float) -> Variant:
	if r <= 40.0:
		return 31.0
	if r <= 64.0:
		return 31.0 - (r - 40.0) / 12.0
	if r <= 70.0:
		return 29.0 - (r - 64.0)
	return null


class Fall:
	var s: World.Solid
	var g: Node3D
	var z := 0.0
	var fall := 0.0
	var v := 0.0
	var rot := 0.0
	var at := 0.0
	var rails: Array[World.Solid] = []      # (the bridge's side rails ride with the piece)


class Piece:
	var s0 := 0.0
	var s1 := 0.0
	var g: Node3D
	var solids: Array = []
	var gone := false


## the gunship over the podium: strafing passes across wherever PROG stands
class Gun:
	var s: OmCraft.Gunship
	var T: OmProp
	var hb: OmCraft.Hitboxes
	var pos := Vector3.ZERO
	var yaw := 0.0
	var bank := 0.0
	var t := 0.0
	var ph := "wait"
	var pts: Array = []
	var dur := 0.0
	var fire_t := 0.0
	var crash_v := Vector3.ZERO
	var done := false
	var wait_t := 2.0


class Debris:
	var chunk: MeshInstance3D
	var vv := Vector3.ZERO
	var w := 0.0


var lv: ExportedLevel
var W: World
var root: Node3D
var sec: OmSecurity
var sets: OmSets
var craft: OmCraft
var audio: OmAudio
var marks: OmMarks
var act2: OmAct2
var ally: OmAlly
var flight: OmFlight
var alarm: Callable
var jun: OmJuniper
var J: Dictionary
var OMNI: Vector3
var bridge: Array[Fall] = []
var pieces: Array[Piece] = []
var path: OmPath
var PATH: Array = []
var gun: Gun = null
var debris: Array[Debris] = []
var esc := {"on": false, "t": 0.0, "boom_t": 2.0}
var bt := {"on": false, "t": 0.0, "sent": 0, "next_t": 0.0, "gun_t": -1.0, "won": false, "up": false}
var th := {"ph": "off", "t": 0.0, "r0": 58.0, "y0": 48.0, "prev_y": 0.0}
var hand: OmFlight.Halo
var stomp_cd := 0.0
var spots := {}
var on_throw := Callable()      # he has let go of you: the level starts the finale's score
var chunk_mesh: BoxMesh
var chunk_mat: StandardMaterial3D


func _init(p_lv: ExportedLevel, p_sec: OmSecurity, p_sets: OmSets, p_craft: OmCraft, p_audio: OmAudio, p_marks: OmMarks, p_act2: OmAct2, p_ally: OmAlly, p_flight: OmFlight, p_alarm: Callable) -> void:
	lv = p_lv
	W = lv.world
	sec = p_sec
	sets = p_sets
	craft = p_craft
	audio = p_audio
	marks = p_marks
	act2 = p_act2
	ally = p_ally
	flight = p_flight
	alarm = p_alarm
	jun = act2.jun
	J = OmAct2.J
	OMNI = OmMarks.OMNI
	root = Node3D.new()
	root.name = "OmEscape"
	lv.add_child(root)
	var data: Dictionary = lv.info.data.omni_data.conduit
	path = OmPath.new(data.pts, data.len)
	var sol := VhKit.solids(W)
	for i in 8:
		var b := Fall.new()
		b.s = (sol["bridge-%d" % i] as Array)[0]
		b.g = VhKit.one(lv, "om-bridge-%d" % i)
		b.z = -122.0 - i * 12.0 - 6.0
		b.rails = OmRails.bridge_rails(W, b.z)
		b.rot = (randf() - .5) * .6
		bridge.append(b)
	var specs: Array = data.pieces
	for i in specs.size():
		var d: Dictionary = specs[i]
		var pc := Piece.new()
		pc.s0 = d.s0
		pc.s1 = d.s1
		pc.g = VhKit.one(lv, "om-pc-%d" % i)
		pc.solids = sol.get("pc-%d" % i, [])
		pieces.append(pc)
	# ---- Juniper's walk: out of the drum, punch the west panel, through his hole with arms in, tear the lower siphon lines out on the pad, leap to the island, haul up the podium, into the battle (waits fight), then across to the west side under the ring (waits power: where he throws you from, and where the ending finds him)
	var jx: float = J.x
	var jz: float = J.z
	PATH = [{"x": jx - 6.0, "y": 18.0, "z": jz + 3.0}, {"x": jx - 24.0, "y": 18.0, "z": jz + 5.0}, {"x": jx - 36.0, "y": 18.0, "z": jz, "punch": true, "yaw": -PI / 2.0},
		{"x": jx - 50.0, "y": 18.0, "z": jz, "tuck": true},
		{"x": jx - 50.0, "y": 18.0, "z": jz, "punch": true, "id": "rip", "yaw": 2.47},
		{"x": jx - 52.0, "y": 18.0, "z": jz - 6.0, "tuck": true}, {"x": jx - 60.0, "y": 8.0, "z": jz - 17.0, "leap": true, "tuck": true},
		_opy(11.25, 79.0, 8.0, {"tuck": true, "id": "wade", "wait": "climb"}),      # (he waits in the magma at the podium's foot until the battle is ten seconds old: you hold it alone first)
		_opy(11.25, 79.0, 25.0, {"climb": true, "yaw": _inward(11.25)}),
		_opy(11.25, 74.0, 29.8, {"climb": true}),
		_opy(11.25, 63.0, podium_y(63.0), {"climb": true, "id": "top"}),
		_opy(330.0, 24.0, 31.0, {"wait": "fight", "id": "fight", "yaw": -2.2}),
		_opy(180.0, 58.0, podium_y(58.0), {"wait": "power", "id": "power", "yaw": PI / 2.0})]
	chunk_mesh = BoxMesh.new()
	chunk_mesh.size = Vector3(3.0, 2.0, 1.5)
	chunk_mat = MsKit.std(0x5c3a26, .9, .2)
	var pad := _polar(180.0, 50.0, 18.0)
	var land := _op(25.0, 57.0)
	spots = {"pad": pad, "land": land, "centre": _op(300.0, 14.0), "hands": Vector3(OMNI.x - 54.6, 40.6, OMNI.z), "under": _op(205.0, 44.0), "ring": _ring_pt(THROW_TO, 79.0, RING_Y)}
	# ---- his halos: over the magma to the podium, and along the north side of it to where his hands will be
	var p0 := Vector3(pad.x, pad.y, pad.z)
	flight.line("cross", [p0.lerp(land, .3) + Vector3(0, 9.0, 0), p0.lerp(land, .68) + Vector3(0, 13.0, 0)], {"to": land + Vector3(0, 4.0, 0)})
	var sky: Array = []
	for q: Array in [[352.0, 50.0, 44.0], [318.0, 45.0, 46.0], [284.0, 44.0, 47.0], [250.0, 44.0, 46.0], [216.0, 47.0, 44.0]]:
		var a := deg_to_rad(float(q[0]))
		sky.append(Vector3(OMNI.x + cos(a) * float(q[1]), q[2], OMNI.z + sin(a) * float(q[1])))
	flight.line("sky", sky, {"to": spots.hands})
	hand = flight.line("hands", [spots.hands], {"r": 4.6, "push": 0.0, "up": 0.0})[0]
	flight.on_take = _on_take
	_dress()


## the podium's furniture: grounding pylons, stacked freight, blast barriers. Boxes in the level's own paint, each one solid
func _dress() -> void:
	var paint: Material = VhKit.meshes(VhKit.one(lv, "om-plinth"))[0].get_active_material(0)
	var dark := MsKit.std(0x1b1c20, .6, .6)
	var amber := MsKit.std(0xe0a010, .5, .3)
	amber.emission_enabled = true
	amber.emission = MsKit.lin(0xe0a010)
	amber.emission_energy_multiplier = .35
	for q: Array in PROPS:
		var x := OMNI.x + float(q[1])
		var z := OMNI.z + float(q[2])
		var py: Variant = podium_y(U.hyp(float(q[1]), float(q[2])))
		var g := Node3D.new()
		g.position = Vector3(x, (float(py) if py != null else 31.0) - .12, z)
		g.rotation.y = q[3]
		root.add_child(g)
		# each box: [x, z (the prop's own frame), width, depth, bottom, top, material, solid]
		var boxes: Array = []
		match String(q[0]):
			"pylon":
				boxes = [[0.0, 0.0, 2.3, 2.3, 0.0, .5, dark, true], [0.0, 0.0, 1.5, 1.5, .5, 5.2, paint, true], [0.0, 0.0, 1.9, 1.9, 5.2, 5.6, amber, true]]
				var lamp := MsKit.sprite8(g, 0x6dffb8, .7, 2.4)
				lamp.position.y = 6.3
			"crates":
				boxes = [[-1.3, 0.0, 2.4, 1.5, 0.0, 1.3, paint, true], [1.3, .1, 2.4, 1.5, 0.0, 1.3, paint, true], [-.4, 0.0, 2.1, 1.4, 1.3, 2.45, paint, true],
					[-1.3, 0.0, 2.46, 1.56, .5, .68, amber, false], [1.3, .1, 2.46, 1.56, .5, .68, amber, false], [-.4, 0.0, 2.16, 1.46, 1.75, 1.93, amber, false]]
			"wall":
				boxes = [[0.0, 0.0, 5.4, .8, 0.0, 1.25, dark, true], [0.0, 0.0, 5.46, .86, 1.05, 1.2, amber, false], [-2.3, .5, .5, 1.2, 0.0, .5, dark, false], [2.3, .5, .5, 1.2, 0.0, .5, dark, false]]
		var cs := cos(g.rotation.y)
		var sn := sin(g.rotation.y)
		for b: Array in boxes:
			var bm := BoxMesh.new()
			bm.size = Vector3(b[2], float(b[5]) - float(b[4]), b[3])
			var m := MeshInstance3D.new()
			m.mesh = bm
			m.material_override = b[6]
			m.position = Vector3(b[0], (float(b[4]) + float(b[5])) / 2.0, b[1])
			g.add_child(m)
			if b[7]:
				W.add({"kind": "box", "cx": x + float(b[0]) * cs + float(b[1]) * sn, "cz": z - float(b[0]) * sn + float(b[1]) * cs, "hx": float(b[2]) / 2.0, "hz": float(b[3]) / 2.0, "yaw": g.rotation.y,
					"bottom": g.position.y + float(b[4]), "top": g.position.y + float(b[5]), "tag": "cover"})


func _polar(deg: float, r: float, y: float) -> Dictionary:
	var a := deg_to_rad(deg)
	return {"x": float(J.x) + cos(a) * r, "y": y, "z": float(J.z) + sin(a) * r, "a": a}


func _opy(deg: float, r: float, y: Variant, extra: Dictionary) -> Dictionary:
	var a := deg_to_rad(deg)
	var d := {"x": OMNI.x + cos(a) * r, "y": float(y), "z": OMNI.z + sin(a) * r}
	d.merge(extra)
	return d


## a point on the podium's deck, by degrees round the sphere's axis and metres out
func _op(deg: float, r: float) -> Vector3:
	var a := deg_to_rad(deg)
	var y: Variant = podium_y(r)
	return Vector3(OMNI.x + cos(a) * r, float(y) if y != null else 31.0, OMNI.z + sin(a) * r)


func _ring_pt(deg: float, r: float, y: float) -> Vector3:
	var a := deg_to_rad(deg)
	return Vector3(OMNI.x + cos(a) * r, y, OMNI.z + sin(a) * r)


static func _inward(deg: float) -> float:      # facing the sphere's axis from that side
	var a := deg_to_rad(deg)
	return atan2(-cos(a), -sin(a))


func free_juniper() -> void:
	jun.breakout(PATH, {
		"smash": func() -> void: act2.smash_frame(),
		"stomp": _stomp,
		"ground": _ground,
		"grip": func(p: Vector3) -> void:
			Game.fx.dust(Vector3(p.x, p.y + 19.0, p.z), 6, 3.0)
			Game.fx.shake = maxf(Game.fx.shake, .5)
			audio.play_at("groan", p),
		"land": func(p: Vector3) -> void:
			Game.fx.shake = maxf(Game.fx.shake, 1.4)
			if p.y < .5:
				Game.fx.sparks(Vector3(p.x, .3, p.z), 60, 14.0, null, 0xff8a30)
				audio.play_at("splash", p)
			else:
				Game.fx.dust(Vector3(p.x, p.y + .3, p.z), 14, 5.0)
			audio.play_at("boomBig", p),
		"punch": func(p: Dictionary) -> void:
			if p.get("id", "") == "rip":
				var at := Vector3(p.x, p.y, p.z)
				if marks != null:
					marks.rip_lines()
				audio.play_at("groan", at)
				audio.play_at("emBlow", at)
				Game.fx.shake = maxf(Game.fx.shake, 1.6)
			else:
				act2.breach_west(),
		"arrive": func() -> void: audio.play_at("groan", Vector3(OMNI.x, 40.0, OMNI.z)),
	}, 3.6)


func _stomp(p: Vector3, side: float) -> void:
	var P: Player = Game.player
	var d := U.hyp(P.x - p.x, P.z - p.z) if P != null else 1e9
	Game.fx.shake = maxf(Game.fx.shake, minf(1.6, 40.0 / maxf(10.0, d)))
	var yaw := jun.group.rotation.y
	var fx_ := p.x + cos(yaw) * side * 5.0
	var fz := p.z - sin(yaw) * side * 5.0
	ally.stomp(Vector3(fx_, p.y, fz), Game.combat)      # (new: whatever FOINT has standing where his foot lands)
	if p.y < .5:
		Game.fx.sparks(Vector3(fx_, .2, fz), 26, 9.0, null, 0xff8a30)
		Game.fx.dust(Vector3(fx_, .4, fz), 10, 5.0)
		if d < 120.0:
			audio.play_at("splash", Vector3(fx_, 0, fz))
	else:
		Game.fx.dust(Vector3(fx_, p.y + .3, fz), 8, 3.0)
		if d < 90.0:
			audio.play_at("boom", Vector3(fx_, p.y, fz))


## the podium under his feet (read 7 m in: his toes are on its rise)
func _ground(x: float, z: float) -> Variant:
	var r := U.hyp(x - OMNI.x, z - OMNI.z)
	if r >= 63.5:
		return null
	return podium_y(maxf(0.0, r - 7.0))


func collapse_bridge() -> void:
	for i in bridge.size():
		bridge[i].at = .4 + (bridge.size() - 1 - i) * .35
	act2.door_s.lock(true)
	audio.pa("evac")


func _fall_piece(b: Fall, dt: float, floor_y: float) -> void:
	b.v += 20.0 * dt
	b.g.position.y -= b.v * dt
	b.g.rotation.z += b.rot * dt
	var top := b.g.position.y
	b.s.set_span(top - .8, top)
	for r: World.Solid in b.rails:
		r.set_span(top, top + OmRails.H)
	if b.g.position.y < floor_y:
		b.s.set_off(true)
		for r: World.Solid in b.rails:
			r.set_off(true)
		b.g.visible = false


## a piece of the conduit comes down (a gunship went into it)
func _blow_piece(pc: Piece) -> void:
	if pc.gone:
		return
	pc.gone = true
	for s: World.Solid in pc.solids:
		s.set_off(true)
	pc.g.visible = false
	var m := path.at((pc.s0 + pc.s1) / 2.0)
	sets.boom(m.x, m.y + 2.0, m.z, 8.0, 0.0, {"harmless": true})
	audio.play_at("groan", m)
	for _k in 6:
		var d := Debris.new()
		d.chunk = MsKit.part(root, chunk_mesh, chunk_mat, m + Vector3((randf() - .5) * 8.0, (randf() - .5) * 4.0, (randf() - .5) * 8.0))
		d.chunk.scale = Vector3(.7 + randf(), .5 + randf(), .7 + randf())
		d.vv = Vector3((randf() - .5) * 10.0, 3.0 + randf() * 6.0, (randf() - .5) * 10.0)
		d.w = (randf() - .5) * 6.0
		debris.append(d)


# ------------------------------------------------------------------------------------------------ the crossing
## the crossing objective is live: his first halos, over the magma
func cross() -> void:
	var pad: Dictionary = spots.pad
	flight.show("cross", true, ally.chest())
	flight.safety(Vector3(pad.x, pad.y, pad.z), -PI / 2.0, 9.0)
	jun.hurry(1.7)
	if flight.taken == 0:
		Game.hud.toast("HIS HALOS: FLY THROUGH  -  FULL TANK, AND A THROW", 3.6)


# ------------------------------------------------------------------------------------------------ the battle
func _send(n: int) -> void:
	var q: Dictionary = SQUADS[n]
	var h := _op(float(q.hover[0]), float(q.hover[1]))
	var ha := deg_to_rad(float(q.hover[0]))
	var out := Vector3(cos(ha), 0.0, sin(ha))
	var side := Vector3(-out.z, 0.0, out.x)
	var squad: Array = []
	for s: Array in q.squad:
		var p := _op(float(s[3]), float(s[4]))
		var d := {"kind": s[0], "land": [p.x, p.y + (5.0 if s[0] == "drone" else 0.0), p.z]}
		if s[0] == "robot":
			d["heavy"] = s[1]
		elif s[0] == "goon":
			d["costume"] = s[1]
			if s[2] != "":
				d["gun"] = s[2]
		squad.append(d)
	var from := OMNI + out * 250.0 + side * 40.0
	var leave := OMNI + out * 270.0 - side * 90.0
	sec.inject({"via": "ship", "in_t": 4.0, "squad": squad, "from": [from.x, 118.0, from.z], "hover": [h.x, h.y + 11.0, h.z], "leave": [leave.x, 140.0, leave.z]})


## the podium objective is live: FOINT lands
func battle() -> void:
	if bt.on:
		return
	bt.on = true
	bt.t = 0.0
	bt.sent = 0
	bt.next_t = 0.0
	bt.gun_t = 15.0
	bt.won = false
	bt.up = false
	sec.open_wave("podium")
	flight.show("cross", true)
	flight.show("sky", true, ally.chest())
	var land: Vector3 = spots.land
	flight.safety(land, -2.6, 12.0)
	jun.hurry(1.8)
	alarm.call(40.0)
	Game.hud.toast("DROPSHIPS  -  HOLD THE PODIUM", 2.8)


func battle_won() -> bool:
	return bt.won


func _alive() -> int:
	var n := 0
	if sec.cur_wave != null:
		for r: Robot in sec.cur_wave.spawned:
			if not r.dead and not r.gone:
				n += 1
	return n


func _update_battle(dt: float, P: Player, _C: Combat) -> void:
	if not bt.on or bt.won:
		return
	bt.t = float(bt.t) + dt
	if float(bt.t) > 10.0:
		jun.go("climb")
	# he has topped the rim: from here on he is in it
	var jp := jun.group.position
	if not bt.up and jun.out.on and U.hyp(jp.x - OMNI.x, jp.z - OMNI.z) < 62.0 and jp.y > 27.0:
		bt.up = true
		ally.on = true
		ally.rate = .65      # (he is in the fight, not the whole of it: at the drum's pace he cleared the podium by himself)
		Game.hud.toast("JUNIPER IS UP", 2.2)
	var alive := _alive()
	var pending := sec.cur_wave.pending if sec.cur_wave != null else 0
	bt.next_t = float(bt.next_t) - dt
	var sent: int = bt.sent
	if sent < SQUADS.size() and float(bt.next_t) <= 0.0:
		# the first two come at once; the second pair waits until the first is nearly done (or half a minute has gone)
		if sent < 2 or sent == 3 or (alive <= 1 and pending == 0) or float(bt.t) > 40.0:
			_send(sent)
			bt.sent = sent + 1
			bt.next_t = 5.0
	if float(bt.gun_t) > 0.0:
		bt.gun_t = float(bt.gun_t) - dt
		if float(bt.gun_t) <= 0.0:
			_launch_gun()
	if sent >= SQUADS.size() and pending == 0 and alive == 0 and float(bt.next_t) < 0.0 and float(bt.gun_t) <= 0.0 and (gun == null or gun.done):
		bt.won = true
		ally.on = false
		Game.hud.toast("THE PODIUM IS HIS", 2.6)


# ---- the gunship
func _launch_gun() -> void:
	if gun != null:
		return
	var c := Gun.new()
	c.s = craft.gunship()
	c.s.group.scale = Vector3.ONE * 1.25
	var start := Vector3(OMNI.x + 40.0, 96.0, OMNI.z - 210.0)
	c.s.group.position = start
	c.pos = start
	c.T = OmProp.make(9790, start.x, start.z, start.y, 4.5, 3.4, GUN_HP)
	c.T.dead = false
	Game.combat.targets.append(c.T)
	c.hb = OmCraft.Hitboxes.new(c.T)
	audio.play_at("gunshipPass", start)
	Game.hud.toast("GUNSHIP", 2.0)
	gun = c
	ally.sky_T = c.T
	ally.sky_pos = func() -> Vector3: return c.s.group.position


func _gun_pass(P: Player) -> void:
	var c := gun
	var a := randf_range(-.5, .5) + (0.0 if randf() < .5 else PI)      # east-west, either way: clear of the legs and under the sphere
	var n := Vector3(cos(a), 0.0, sin(a))
	var over := Vector3(P.x, maxf(P.y, 31.0) + 9.5, P.z)
	c.pts = [c.pos, over - n * 58.0 + Vector3(0, 20, 0), over, over + n * 58.0 + Vector3(0, 22, 0)]
	c.dur = 5.0
	c.t = 0.0
	c.ph = "pass"
	audio.play_at("gunshipPass", c.pos)


func _free_gun() -> void:
	if gun == null:
		return
	gun.s.free_model()
	gun.T.dead = true
	gun.hb.drop()
	gun = null
	ally.sky_T = null


func _update_gun(dt: float, P: Player, C: Combat) -> void:
	var c := gun
	if c == null or c.done:
		return
	c.t += dt
	c.s.update(dt)
	var g := c.s.group
	var T := c.T
	if c.ph != "crash" and T.hp <= 0.0:
		c.ph = "crash"
		T.dead = true
		c.hb.drop()
		ally.sky_T = null
		# it goes down toward the magma off the nearest rim, burning
		var out := Vector3(g.position.x - OMNI.x, 0.0, g.position.z - OMNI.z).normalized()
		c.crash_v = out * 16.0 + Vector3(0, 3.0, 0)
		audio.play_at("boomBig", g.position)
		Game.fx.explosion(g.position, 4.0)
		Game.hud.toast("GUNSHIP DOWN", 2.0)
	if c.ph == "crash":
		c.crash_v.y -= 14.0 * dt
		g.position += c.crash_v * dt
		g.rotation.z += dt * 2.6
		g.rotation.x += dt * .7
		if randf() < dt * 12.0:
			Game.fx.explosion(g.position + Vector3((randf() - .5) * 4.0, 1.0, (randf() - .5) * 4.0), 1.4)
		var ground := W.ground_height(g.position.x, g.position.z, 1.0, g.position.y + 1.0)
		if g.position.y < maxf(1.0, ground + .5):
			sets.boom(g.position.x, g.position.y + 1.0, g.position.z, 9.0, 0.0, {"harmless": true})
			marks.far_boom(g.position + Vector3(0, 6.0, 0), 12.0, .6)
			audio.play_at("splash", g.position)
			g.visible = false
			c.done = true
		return
	var want := c.yaw
	var bank := 0.0
	if c.ph == "wait":
		c.wait_t -= dt
		c.pos.y += sin(c.t) * .02
		if c.wait_t <= 0.0 and P != null:
			_gun_pass(P)
	elif c.ph == "pass":
		var u := minf(1.0, c.t / c.dur)
		c.pos = _bez(c.pts, u)
		var v2 := _bez(c.pts, minf(1.0, u + .02))
		if U.hyp(v2.x - c.pos.x, v2.z - c.pos.z) > .05:
			want = atan2(v2.x - c.pos.x, v2.z - c.pos.z)
			bank = -atan2(sin(want - c.yaw), cos(want - c.yaw)) * 2.4
		if P != null and not P.dead and C != null and u > .3 and u < .68:
			c.fire_t -= dt
			if c.fire_t <= 0.0:
				var o := g.position + Vector3(0, -2, 0)
				var dd := Vector3(P.x - o.x, P.y + 1.0 - o.y, P.z - o.z).normalized()
				dd.x += (randf() - .5) * .1
				dd.z += (randf() - .5) * .1
				C.enemies.fire_from(T.id, o.x, o.y, o.z, dd.x, dd.y, dd.z, {"kind": "plasma", "speed": 40.0, "dmg": 6.0, "r": .2})
				c.fire_t = .12
		if u >= 1.0:
			c.ph = "wait"
			c.wait_t = 1.6 + randf() * 1.6
	g.position = c.pos
	c.yaw += atan2(sin(want - c.yaw), cos(want - c.yaw)) * minf(1.0, dt * 3.0)
	c.bank += (bank - c.bank) * minf(1.0, dt * 3.0)
	g.rotation = Vector3(-.1, c.yaw, clampf(c.bank, -.7, .7))
	c.hb.sync(g.position.x, g.position.y, g.position.z, c.yaw)


static func _bez(p: Array, u: float) -> Vector3:
	var v := 1.0 - u
	return (p[0] as Vector3) * (v * v * v) + (p[1] as Vector3) * (3.0 * v * v * u) + (p[2] as Vector3) * (3.0 * v * u * u) + (p[3] as Vector3) * (u * u * u)


# ------------------------------------------------------------------------------------------------ the throw
## the throw objective is live: he goes to the west side and holds his hands out
func offer() -> void:
	bt.won = true
	ally.on = false
	jun.go("climb")
	jun.go("fight")
	jun.hurry(3.0)
	if th.ph == "off":
		th.ph = "walk"
	flight.show("sky", true)
	var u: Vector3 = spots.under
	flight.safety(u, -1.2, 12.0)


func _on_take(h: OmFlight.Halo) -> void:
	if h.group == "hands" and th.ph == "offer":
		th.ph = "catch"
		th.t = 0.0
		flight.show("hands", false)
		flight.boost = Vector3.ZERO
		jun.brace()
		jun.hold(.25, 5.0)
		act2.say("fall")      # "Please don't fall."
		var P: Player = Game.player
		if P != null:
			P.invuln = maxf(P.invuln, THROW_T + 4.0)


func _pin(P: Player) -> void:
	var hp := jun.hands() + Vector3(0.0, .5, 0.0)
	P.x = hp.x
	P.y = hp.y
	P.z = hp.z
	P.vx = 0.0
	P.vy = 0.0
	P.vz = 0.0
	P.ix = 0.0
	P.iz = 0.0
	P.grounded = false


## where the throw has him at u (0..1): out round the riser's north side, up past the ring's outer rail, and in over the walkway
func _throw_pos(u: float) -> Vector3:
	var v := 1.0 - u
	var r := v * v * v * float(th.r0) + 3.0 * v * v * u * 100.0 + 3.0 * v * u * u * 92.0 + u * u * u * 79.0
	var y := v * v * v * float(th.y0) + 3.0 * v * v * u * 90.0 + 3.0 * v * u * u * (RING_Y + 15.0) + u * u * u * (RING_Y + 2.5)
	var s := clampf(u / .45, 0.0, 1.0)
	var a := deg_to_rad(180.0 + (THROW_TO - 180.0) * s * s * (3.0 - 2.0 * s))
	return Vector3(OMNI.x + cos(a) * r, y, OMNI.z + sin(a) * r)


func _update_throw(dt: float, P: Player) -> void:
	var ph: String = th.ph
	if ph == "off" or ph == "done" or P == null:
		return
	th.t = float(th.t) + dt
	if ph == "walk":
		if jun.out.waiting == "power":
			th.ph = "offer"
			jun.hold(.42, 2.5)
			flight.show("hands", true, ally.chest())
			Game.hud.toast("FLY INTO HIS HANDS", 3.0)
	elif ph == "offer":
		flight.move(hand, jun.hands() + Vector3(0.0, 1.6, 0.0))
	elif ph == "catch":
		_pin(P)
		if float(th.t) > .9:
			th.ph = "heave"
			th.t = 0.0
			jun.hold(1.0, 16.0)
			audio.play("junSurge")
	elif ph == "heave":
		_pin(P)
		if float(th.t) > .26:
			th.ph = "fly"
			th.t = 0.0
			th.r0 = U.hyp(P.x - OMNI.x, P.z - OMNI.z)
			th.y0 = P.y
			th.prev_y = P.y
			Game.fx.shake = maxf(Game.fx.shake, 2.0)
			audio.play("bolt")
			audio.play_at("boomBig", Vector3(P.x, P.y, P.z))
			Game.rig.pull_dist = 11.0
			Game.rig.pull_fov = 14.0
			Game.rig.pull_t = 1.0
			if on_throw.is_valid():
				on_throw.call()
			ally.zap(-2, Vector3.ZERO, null, _throw_pos(.5), .6, .6)
			sets.after(.9, func() -> void:
				jun.hold(0.0, 2.0)
				jun.wave(true))
			sets.after(5.5, func() -> void: jun.wave(false))
	elif ph == "fly":
		var u := minf(1.0, float(th.t) / THROW_T)
		var e := 1.0 - pow(1.0 - u, 1.8)
		var p := _throw_pos(e)
		P.x = p.x
		P.z = p.z
		P.y = p.y
		P.vx = 0.0
		P.vz = 0.0
		P.vy = clampf((p.y - float(th.prev_y)) / maxf(dt, 1e-3), -5.0, 40.0)
		th.prev_y = p.y
		P.grounded = false
		P.yaw = atan2(OMNI.x - P.x, OMNI.z - P.z)
		P.jet_on = true
		P.jet_fuel = Config.jet_fuel
		Game.time_scale = .4 if e > .9 and e < .985 else 1.0      # the top of it, the core filling the sky: a breath
		if randf() < dt * 30.0:
			Game.fx.sparks(p - Vector3(0, .5, 0), 6, 6.0, null, 0xc8fff0)
		if u >= 1.0:
			th.ph = "done"
			Game.time_scale = 1.0
			Game.rig.pull_t = 0.0
			P.vy = 0.0
			P.air_jump = true
			var home: Vector3 = spots.ring
			flight.safety(home, atan2(OMNI.x - home.x, OMNI.z - home.z) - PI / 2.0, RING_Y - 26.0)


func _update_escape(dt: float, P: Player, C: Combat) -> void:
	var fx: Variant = Game.fx
	# the bridge
	for b in bridge:
		if b.at > 0.0:
			b.at -= dt
			if b.at <= 0.0:
				b.at = 0.0
				b.fall = 1e-3
				sets.boom(-200.0, 16.0, b.z, 6.0, 0.0, {"harmless": true})
				audio.play_at("groan", Vector3(-200.0, 18.0, b.z))
		if b.fall > 0.0 and b.g.visible:
			_fall_piece(b, dt, 4.0)
	for i in range(debris.size() - 1, -1, -1):
		var d := debris[i]
		d.vv.y -= 20.0 * dt
		d.chunk.position += d.vv * dt
		d.chunk.rotation.x += d.w * dt
		if d.chunk.position.y < 0.0:
			d.chunk.queue_free()
			debris.remove_at(i)
	if not esc.on:
		return
	esc.t = float(esc.t) + dt
	# the plant is dying round you: fire in the sky, never on your head (the old falling rock hit PROG for 30 with a second's warning)
	esc.boom_t = float(esc.boom_t) - dt
	if float(esc.boom_t) <= 0.0:
		esc.boom_t = 1.0 + randf() * 1.6
		marks.far_boom(Vector3(float(J.x) + (randf() - .5) * 110.0, 34.0 + randf() * 60.0, float(J.z) + (randf() - .5) * 110.0), 2.5 + randf() * 3.0)
	# under Juniper's feet: you are shoved clear, not hurt
	if P != null and not P.dead and jun.out.on and not jun.out.done and jun.out.phase == "walk" and jun.out.waiting == "" and th.ph != "catch" and th.ph != "heave":
		var jp := jun.group.position
		var d := U.hyp(P.x - jp.x, P.z - jp.z)
		if d < 6.0 and absf(P.y - jp.y) < 5.0 and stomp_cd <= 0.0 and P.grounded:
			stomp_cd = 1.0
			var k := maxf(d, .1)
			P.ix += (P.x - jp.x) / k * 9.0
			P.iz += (P.z - jp.z) / k * 9.0
			P.vy = maxf(P.vy, 7.0)
			P.grounded = false
	stomp_cd = maxf(0.0, stomp_cd - dt)
	_update_battle(dt, P, C)
	_update_gun(dt, P, C)
	_update_throw(dt, P)


func _restore_all() -> void:
	for b in bridge:
		b.fall = 0.0
		b.v = 0.0
		b.at = 0.0
		b.g.visible = true
		b.g.position.y = 18.0
		b.g.rotation = Vector3.ZERO
		b.s.set_off(false)
		b.s.set_span(17.2, 18.0)
		for r: World.Solid in b.rails:
			r.set_off(false)
			r.set_span(18.0, 18.0 + OmRails.H)
	for pc in pieces:
		pc.gone = false
		pc.g.visible = true
		for s: World.Solid in pc.solids:
			s.set_off(false)
	for d in debris:
		d.chunk.queue_free()
	debris.clear()
	_free_gun()
	if marks != null:
		marks.reset_sphere()


## Juniper is free (the release): the bridge goes, he starts walking
func release() -> void:
	free_juniper()
	jun.hurry(1.5)      # (he does not dawdle to the wall: the room is empty and you are waiting on his door)
	collapse_bridge()
	act2.door_s.lock(true)


## the escape stage proper
func start() -> void:
	esc.on = true
	esc.t = 0.0


## obj: the escape stage's objective (0 the breach, 1 the crossing, 2 the podium, 3 the throw, 4.. the ring)
func reset(stage: String, obj: int, retry: bool) -> void:
	var late := stage == "escape"
	var live := late and act2.released and not retry
	esc.on = false
	bt.on = false
	bt.won = false
	bt.up = false
	th.ph = "off" if not late or obj < 4 else "done"
	if Game.time_scale != 1.0:
		Game.time_scale = 1.0
	Game.rig.pull_t = 0.0
	jun.hold(0.0)
	jun.wave(false)
	if live:      # straight on from the release: the bridge is falling, he is walking
		return
	_restore_all()
	if late:
		for b in bridge:
			b.g.visible = false
			b.s.set_off(true)
			for r: World.Solid in b.rails:
				r.set_off(true)
		act2.door_s.lock(true)
		act2.smash_frame(true)
		act2.breach_west(true)
		if not jun.out.on:
			free_juniper()
		jun.skip_to("wade" if obj <= 2 else "power")      # where he would be by now (at the podium's foot until the battle is ten seconds old)
		if obj >= 2:
			jun.hurry(1.8)
		if marks != null:
			marks.rip_lines(true)
		if obj >= 2:
			bt.won = obj > 2
	else:
		act2.door_s.lock(false)


func update(dt: float, P: Player, C: Combat) -> void:
	_update_escape(dt, P, C)
