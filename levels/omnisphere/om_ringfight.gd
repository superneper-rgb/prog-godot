class_name OmRingFight
extends RefCounted
## OMNISPHERE: the fight for the containment ring, 170 m up. Reworked (user, 2026-11-20). The 2026-11-15 version met three garrisons one after another on the walkway, each one wired to its emitter by green arcs that kept its shutters shut until the last guard died, with 8 m gaps to hop between them: a corridor, a lock, and nothing for the jetpack.
## NOW: each emitter has a DECK (om_decks.gd), a real floor to fight on, and its capacitors are open the moment its fight starts: FOINT's garrison is there to kill you, not to hold a door shut. Shoot the emitter through them. At half its charge a second dropship comes. When it blows, the current it held fries what is left of its garrison and goes home to Juniper, and the whole stretch of ring on to the next emitter falls away: Juniper hangs HALOS in the gap (om_flight.gd) and you fly them, 80 and then 110 m of open air round the outside of the sphere. THE GUNSHIP holds the last emitter: Juniper, part charged, puts a bolt into it at each third of its health (it reels, hangs low and takes double damage); shot down, it goes into the emitter and takes it with it. THE RUN: the ring falls away sector by sector from behind you, the walkway ahead loses three sections, and the lifter waits off the far end: run, burn, and jump for it.
## The ring no longer turns (the decks are bolted to it): it sits at ROT, so emitter A is at 160.8 degrees round the sphere's axis, B at 280.8, C at 40.8, and you come up onto it at 192, between A and the stretch that falls.
## The ring is one exported mesh, so every section that can fall is cut out of it at load (triangles clipped on the section's edges) into a piece of its own, and the outer rail is cut away along each deck. Its colliders are 48 fixed 7.5 degree sectors.

const SEC := TAU / 48.0
const GAP_H := 3.0 * PI / 180.0      # half a gap of the run: 6 degrees is 8.1 m along the middle of the walkway
const GAP_AT := [6, 8, 10]      # the run's gaps: sectors past the last emitter's own
const RM := 77.25      # the walkway's middle, and its two rails
const R_IN := 73.35
const R_OUT := 81.15
const FLOOR_TOP := 170.02
# the Omnisphere's axis, the ring's deck and walkway radii: OmSummit's own values (copied: the two scripts cannot read each other's constants both ways)
const OX := -340.0
const OY := 168.0
const OZ := -310.0
const DECK := OY + 2.02
const R0 := 73.0
const R1 := 81.5
const ROT := -18.0 * SEC      # where the ring sits (its mesh's angle 0 is at world angle 135 degrees)
const FLY := [[9, 16], [22, 32]]      # the stretches that fall after emitter A and after B (the ring's own sectors, first to last)
const FLY_HALOS := [      # the halos hung in each: [degrees round the axis, metres out, metres over the deck], and where the last one throws you
	[[210.0, 85.0, 7.0], [224.0, 93.0, 13.0], [238.0, 97.0, 16.0], [251.0, 93.0, 12.0], [262.0, 87.0, 7.0]],
	[[307.0, 85.0, 7.0], [320.0, 93.0, 13.0], [334.0, 98.0, 17.0], [348.0, 98.0, 17.0], [2.0, 95.0, 13.0], [14.0, 91.0, 9.0], [24.0, 89.0, 6.0]],
]
const FLY_TO := [[274.5, 88.0, 2.0], [34.5, 88.0, 2.0]]      # onto the near end of the next emitter's deck
const FLY_FROM := [199.0, 296.5]      # the lip you leave from (degrees), on the walkway's middle
const LAND := 192.0      # where the throw puts you
const RUN_FROM := 33      # the run: these sectors (the ring's own frame) fall behind you, from the last emitter's apron on
const RUN_N := 17
const ZONE_AT := 13      # sectors into the run: from here on a jump is the way out
const BOSS_HP := 700.0
# the garrisons, in their deck's own frame (om_decks.gd: u along the ring, v out from the deck's inner edge; v < 0 is the ring's walkway). up: a drone's height, or the gantry
const SQUADS := [
	{"first": [{"kind": "goon", "costume": "security", "gun": "smg", "u": -8.0, "v": 8.0}, {"kind": "goon", "costume": "security", "gun": "smg", "u": 9.0, "v": 10.0}, {"kind": "goon", "costume": "security", "gun": "pistol", "u": 2.0, "v": 14.0}, {"kind": "robot", "heavy": "assault", "u": -2.0, "v": 5.0}, {"kind": "goon", "costume": "hazmat", "u": 12.0, "v": 5.0}],
		"more": [{"kind": "drone", "u": -6.0, "v": 9.0, "up": 6.0}, {"kind": "drone", "u": 7.0, "v": 8.0, "up": 7.0}, {"kind": "robot", "heavy": "suppression", "u": 0.0, "v": 16.8, "up": 6.0}]},
	{"first": [{"kind": "robot", "heavy": "suppression", "u": -8.0, "v": 16.8, "up": 6.0}, {"kind": "robot", "heavy": "suppression", "u": 8.0, "v": 16.8, "up": 6.0}, {"kind": "goon", "costume": "security", "gun": "smg", "u": -10.0, "v": 5.0}, {"kind": "goon", "costume": "security", "gun": "smg", "u": 10.0, "v": 7.0}, {"kind": "goon", "costume": "hazmat", "u": 0.0, "v": 11.0}, {"kind": "drone", "u": -4.0, "v": 8.0, "up": 7.0}, {"kind": "drone", "u": 5.0, "v": 12.0, "up": 6.0}],
		"more": [{"kind": "robot", "heavy": "elite", "u": 0.0, "v": 7.0}, {"kind": "drone", "u": -9.0, "v": 10.0, "up": 7.0}, {"kind": "drone", "u": 9.0, "v": 9.0, "up": 6.0}]},
	{"first": [{"kind": "robot", "heavy": "elite", "u": 3.0, "v": 9.0}, {"kind": "robot", "heavy": "assault", "u": -9.0, "v": 7.0}, {"kind": "goon", "costume": "security", "gun": "smg", "u": 9.0, "v": 13.0}, {"kind": "goon", "costume": "security", "gun": "smg", "u": -5.0, "v": 14.0}]},
]


## a section of the ring that can fall: a gap of the run, or a whole sector (the run's, or a flight's)
class Gap:
	var c := 0.0      # centre, as an angle in the ring's own frame
	var span := -1      # a gap: the stretch after emitter `span`
	var L := 0      # its sector in the ring's own frame
	var piece: MeshInstance3D
	var pivot := Vector3.ZERO
	var spin := Vector3.ZERO
	var fall := -1.0
	var gone := false
	var sector := -1      # the collider sector it took out
	var stubs: Array[World.Solid] = []      # a gap's [floor, inner rail, outer rail] x the two sides
	var buf: Buf


## vertex data being built: a copy of the ring's arrays (the main mesh) or an empty set (a piece)
class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var tg := PackedFloat32Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var off := Vector3.ZERO

	## the point t of the way from source vertex i to j
	func emit(src: Array, i: int, j: int, t: float) -> void:
		var sv: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		v.append(sv[i].lerp(sv[j], t) - off)
		if src[Mesh.ARRAY_NORMAL] != null:
			var a: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
			n.append(a[i].lerp(a[j], t).normalized())
		if src[Mesh.ARRAY_TANGENT] != null:
			var a: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
			for k in 4:
				tg.append(lerpf(a[i * 4 + k], a[j * 4 + k], t))
		if src[Mesh.ARRAY_COLOR] != null:
			var a: PackedColorArray = src[Mesh.ARRAY_COLOR]
			col.append(a[i].lerp(a[j], t))
		if src[Mesh.ARRAY_TEX_UV] != null:
			var a: PackedVector2Array = src[Mesh.ARRAY_TEX_UV]
			uv.append(a[i].lerp(a[j], t))
		if src[Mesh.ARRAY_TEX_UV2] != null:
			var a: PackedVector2Array = src[Mesh.ARRAY_TEX_UV2]
			uv2.append(a[i].lerp(a[j], t))

	func arrays(src: Array) -> Array:
		var out: Array = []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = v
		if src[Mesh.ARRAY_NORMAL] != null:
			out[Mesh.ARRAY_NORMAL] = n
		if src[Mesh.ARRAY_TANGENT] != null:
			out[Mesh.ARRAY_TANGENT] = tg
		if src[Mesh.ARRAY_COLOR] != null:
			out[Mesh.ARRAY_COLOR] = col
		if src[Mesh.ARRAY_TEX_UV] != null:
			out[Mesh.ARRAY_TEX_UV] = uv
		if src[Mesh.ARRAY_TEX_UV2] != null:
			out[Mesh.ARRAY_TEX_UV2] = uv2
		return out


## the gunship over the last emitter
class Boss:
	var s: OmCraft.Gunship
	var T: OmProp
	var hb: OmCraft.Hitboxes
	var t := 0.0
	var ph := "in"      # in -> fight <-> stagger -> crash -> done
	var from := Vector3.ZERO
	var fire_t := 3.0
	var burst := 0
	var missile_t := 7.0
	var lift := 0.0
	var lv := 0.0
	var stag_t := 0.0
	var strikes := 0
	var last_hp := 0.0
	var crash_t := 0.0
	var crash_from := Vector3.ZERO


var lv: ExportedLevel
var W: World
var sec: OmSecurity
var sets: OmSets
var audio: OmAudio
var marks: OmMarks
var craft: OmCraft
var act2: OmAct2
var ally: OmAlly
var flight: OmFlight
var jun: OmJuniper
var ems: Array
var ring: Node3D
var root: Node3D
var decks: OmDecks
var gaps: Array[Gap] = []      # the run's three gaps
var secs: Array[Gap] = []      # the run's sectors, in the order they fall
var fsecs: Array = [[], []]      # the two flights' sectors (Gap), in the order they fall
var flown: Array[bool] = [false, false]      # that stretch has gone
var floors: Array = []      # the walkway's 48 sector floors and their rails, by world sector
var rails: Array = []
var act := -1      # the emitter whose fight is on
var live_t := 0.0
var more := false
var wave: OmSecurity.Wave
var later: Array = []
var safe := Vector3.ZERO
var safe_ok := false
var boss: Boss
var boss_due := false
var on_boss_down := Callable()      # the gunship went into the last emitter
var jbolt: OmRibbon
var jbolt_t := -1.0
var jbolt_re := 0.0
var exit_on := false
var front := -1.0      # how far the collapse has got, metres along the run (-1: not started)
var fall_em: Node3D      # the last emitter's wreck goes down with its sector
var fall_em_t := -1.0


func _init(p_lv: ExportedLevel, p_sec: OmSecurity, p_sets: OmSets, p_audio: OmAudio, p_marks: OmMarks, p_craft: OmCraft, p_act2: OmAct2, p_ally: OmAlly, p_flight: OmFlight, p_ems: Array) -> void:
	lv = p_lv
	W = lv.world
	sec = p_sec
	sets = p_sets
	audio = p_audio
	marks = p_marks
	craft = p_craft
	act2 = p_act2
	ally = p_ally
	flight = p_flight
	jun = act2.jun
	ems = p_ems
	ring = marks.ring
	ring.rotation.y = ROT
	root = Node3D.new()
	root.name = "OmRingFight"
	lv.add_child(root)
	jbolt = OmRibbon.new(root, 0xd8fff2)
	var taken := {}
	for g: int in GAP_AT:
		var G := Gap.new()
		G.span = 2
		G.L = (_em_sector(2) + g) % 48
		G.c = (G.L + .5) * SEC
		taken[G.L] = true
		gaps.append(G)
	for k in RUN_N:
		var L := (RUN_FROM + k) % 48
		if taken.has(L):
			continue
		var G := Gap.new()
		G.L = L
		G.c = (L + .5) * SEC
		secs.append(G)
	for f in 2:
		for L in range(int(FLY[f][0]), int(FLY[f][1]) + 1):
			var G := Gap.new()
			G.L = L % 48
			G.c = (G.L + .5) * SEC
			(fsecs[f] as Array).append(G)
	for G: Gap in _all():
		G.spin = Vector3(randf_range(-.5, .5), 0.0, randf_range(-.5, .5))
	_cut()
	_find_sectors()
	for G in gaps:
		for _sd in 2:
			G.stubs.append(W.add({"kind": "box", "cx": 0.0, "cz": 0.0, "hx": 4.25, "hz": .5, "top": FLOOR_TOP, "bottom": FLOOR_TOP - 2.6, "tag": "floor"}))
			for _k in 2:
				G.stubs.append(W.add({"kind": "box", "cx": 0.0, "cz": 0.0, "hx": .13, "hz": .5, "top": FLOOR_TOP + 1.25, "bottom": FLOOR_TOP, "tag": "wall"}))
		for s in G.stubs:
			s.set_off(true)
	decks = OmDecks.new(lv, audio, ring, [em_angle(0), em_angle(1), em_angle(2)])
	_open_decks()
	for f in 2:
		var pts: Array = []
		for q: Array in FLY_HALOS[f]:
			pts.append(pt(q[0], q[1], q[2]))
		flight.line("f%d" % f, pts, {"to": pt(FLY_TO[f][0], FLY_TO[f][1], FLY_TO[f][2])})
	var prev := flight.on_take
	flight.on_take = func(h: OmFlight.Halo) -> void:
		if prev.is_valid():
			prev.call(h)
		_on_halo(h)


## you went through one of the halos between two emitters: the core beside you answers (a bolt off the cage into the hoop, the sphere flaring)
func _on_halo(h: OmFlight.Halo) -> void:
	if not h.group.begins_with("f"):
		return
	var c := Vector3(OX, OY, OZ)
	var from := c + (h.p - c).normalized() * 64.0
	ally.zap(-1, from, null, h.p, .55, .5)
	marks.flare(1.0)
	marks.far_boom(from, 9.0, .35)


func _all() -> Array:
	return gaps + secs + (fsecs[0] as Array) + (fsecs[1] as Array)


## a point by degrees round the sphere's axis, metres out and metres over the ring's deck
static func pt(deg: float, r: float, up: float = 0.0) -> Vector3:
	var a := deg_to_rad(deg)
	return Vector3(OX + cos(a) * r, DECK + up, OZ + sin(a) * r)


## where emitter k is, as a world angle (radians)
func em_angle(k: int) -> float:
	return float(ems[k].a) - ROT


func _em_sector(k: int) -> int:
	return int(floor(float(ems[k].a) / SEC))


static func _sector(q: float) -> int:
	return int(floor(fposmod(q, TAU) / SEC)) % 48


## which piece the ring's own angle a belongs to (an index into `all`, -1 = the ring itself). A gap owns the middle of its sector; the slivers either side go with the neighbours
func _owner(a: float, own: PackedInt32Array, is_gap: PackedByteArray, all: Array) -> int:
	var si := _sector(a)
	if is_gap[si] != 0:
		var d := angle_difference((all[own[si]] as Gap).c, a)
		if absf(d) <= GAP_H:
			return own[si]
		return own[(si + (1 if d > 0.0 else 47)) % 48]
	return own[si]


## cut the sections that can fall out of the ring's mesh: the ring keeps everything else, each section gets a mesh of its own about its own middle (so it can tumble). The outer rail goes along each emitter's deck
func _cut() -> void:
	var mi: MeshInstance3D = null
	for c in ring.get_children():
		if c is MeshInstance3D:
			mi = c
	if mi == null or mi.mesh == null or mi.mesh.get_surface_count() != 1:
		push_warning("OmRingFight: the ring is not one mesh; the gaps will not show")
		return
	var src := mi.mesh.surface_get_arrays(0)
	var sv: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX] if src[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(sv.size()))
	var main := Buf.new()
	main.v = sv
	if src[Mesh.ARRAY_NORMAL] != null:
		main.n = src[Mesh.ARRAY_NORMAL]
	if src[Mesh.ARRAY_TANGENT] != null:
		main.tg = src[Mesh.ARRAY_TANGENT]
	if src[Mesh.ARRAY_COLOR] != null:
		main.col = src[Mesh.ARRAY_COLOR]
	if src[Mesh.ARRAY_TEX_UV] != null:
		main.uv = src[Mesh.ARRAY_TEX_UV]
	if src[Mesh.ARRAY_TEX_UV2] != null:
		main.uv2 = src[Mesh.ARRAY_TEX_UV2]
	var keep := PackedInt32Array()
	var all: Array = _all()
	var own := PackedInt32Array()
	own.resize(48)
	own.fill(-1)
	var is_gap := PackedByteArray()
	is_gap.resize(48)
	for gi in all.size():
		var G: Gap = all[gi]
		own[G.L] = gi
		is_gap[G.L] = 1 if G.span >= 0 else 0
		G.buf = Buf.new()
		G.buf.off = Vector3(cos(G.c) * RM, 0.0, sin(G.c) * RM)
	var plain := PackedByteArray()      # nothing to cut in this sector or next to it
	plain.resize(48)
	for si in 48:
		plain[si] = 1 if own[si] < 0 and own[(si + 1) % 48] < 0 and own[(si + 47) % 48] < 0 else 0
	var rail_y := FLOOR_TOP - ring.position.y - mi.position.y + .05      # above this, out at the rim: the outer rail
	var i := 0
	var n_idx := idx.size()
	var ids := [0, 0, 0]
	var ow := [0, 0, 0]
	var ang := [0.0, 0.0, 0.0]
	while i < n_idx:
		ids[0] = idx[i]
		ids[1] = idx[i + 1]
		ids[2] = idx[i + 2]
		i += 3
		var cen := (sv[ids[0]] + sv[ids[1]] + sv[ids[2]]) / 3.0
		var ca := atan2(cen.z, cen.x)
		if cen.y > rail_y and U.hyp(cen.x, cen.z) > 80.6:      # the outer rail: gone along each emitter's deck (a triangle that straddles the end of a deck goes with its middle)
			var on_deck := false
			for e: Variant in ems:
				if absf(angle_difference(float(e.a), ca)) < 1.5 * SEC:
					on_deck = true
			if on_deck:
				continue
		if plain[_sector(ca)] != 0:
			keep.append(ids[0])
			keep.append(ids[1])
			keep.append(ids[2])
			continue
		for k in 3:
			var p := sv[ids[k]]
			ang[k] = atan2(p.z, p.x)
			ow[k] = _owner(ang[k], own, is_gap, all)
		if ow[0] == ow[1] and ow[1] == ow[2]:
			if ow[0] < 0:
				keep.append(ids[0])
				keep.append(ids[1])
				keep.append(ids[2])
			else:
				var b: Buf = (all[ow[0]] as Gap).buf
				for k in 3:
					b.emit(src, ids[k], ids[k], 0.0)
			continue
		# across one edge between two pieces: find that edge (a sector line or a gap's edge) and split on the plane through the axis there
		var lo := 0.0
		var hi := 0.0
		for k in 3:
			var d := angle_difference(ca, ang[k])
			lo = minf(lo, d)
			hi = maxf(hi, d)
		var be := NAN
		var cands: Array = []
		for k in 3:
			var si := _sector(ang[k])
			cands.append(si * SEC)
			cands.append((si + 1) * SEC)
			if is_gap[si] != 0:
				var gc: float = (all[own[si]] as Gap).c
				cands.append(gc - GAP_H)
				cands.append(gc + GAP_H)
		for cb: float in cands:
			var d := angle_difference(ca, cb)
			if d > lo and d < hi and _owner(cb - .001, own, is_gap, all) != _owner(cb + .001, own, is_gap, all):
				be = cb
				break
		if is_nan(be):      # (should not happen: a triangle is at most 3 degrees wide) leave it on the ring
			keep.append(ids[0])
			keep.append(ids[1])
			keep.append(ids[2])
			continue
		var o_lo := _owner(be - .001, own, is_gap, all)
		var o_hi := _owner(be + .001, own, is_gap, all)
		var pn := Vector3(-sin(be), 0.0, cos(be))
		var los: Array = []
		var his: Array = []
		for k in 3:
			var a: int = ids[k]
			var b: int = ids[(k + 1) % 3]
			var da := sv[a].dot(pn)
			var db := sv[b].dot(pn)
			if da <= 0.0:
				los.append([a, a, 0.0])
			else:
				his.append([a, a, 0.0])
			if (da <= 0.0) != (db <= 0.0):
				var t := da / (da - db)
				los.append([a, b, t])
				his.append([a, b, t])
		for side: Array in [[los, o_lo], [his, o_hi]]:
			var poly: Array = side[0]
			var o: int = side[1]
			for k in range(1, poly.size() - 1):
				for q: Array in [poly[0], poly[k], poly[k + 1]]:
					if o < 0:
						keep.append(main.v.size())
						main.emit(src, q[0], q[1], q[2])
					else:
						(all[o] as Gap).buf.emit(src, q[0], q[1], q[2])
	var mat := mi.get_active_material(0)
	var arr := main.arrays(src)
	arr[Mesh.ARRAY_INDEX] = keep
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, mat)
	mi.mesh = m
	for gi in all.size():
		var G: Gap = all[gi]
		var b := G.buf
		G.buf = null
		if b.v.is_empty():
			continue
		var gm := ArrayMesh.new()
		gm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays(src))
		gm.surface_set_material(0, mat)
		var p := MeshInstance3D.new()
		p.name = "ring-piece-%d" % gi
		p.mesh = gm
		p.layers = mi.layers
		p.cast_shadow = mi.cast_shadow
		G.pivot = mi.position + b.off
		p.position = G.pivot
		ring.add_child(p)
		G.piece = p


func _find_sectors() -> void:
	floors.resize(48)
	rails.resize(48)
	for i in 48:
		rails[i] = []
	for s: World.Solid in W.solids:
		var r := U.hyp(s.cx - OX, s.cz - OZ)
		if r < 72.5 or r > 82.5:
			continue
		var i := _sector(atan2(s.cz - OZ, s.cx - OX))
		if s.tag == "floor" and absf(s.top - FLOOR_TOP) < .05 and r > 75.0 and r < 79.5:
			floors[i] = s
		elif s.tag == "wall" and absf(s.bottom - FLOOR_TOP) < .05 and absf(s.top - FLOOR_TOP - 1.25) < .05:
			(rails[i] as Array).append(s)


## the outer rail's colliders are off along each deck (after every restore too)
func _open_decks() -> void:
	for k in 3:
		var i0 := _sector(em_angle(k))
		for d: int in [-1, 0, 1]:
			for s: World.Solid in rails[(i0 + d + 48) % 48]:
				if U.hyp(s.cx - OX, s.cz - OZ) > 79.0:
					s.set_off(true)


func _after(t: float, fn: Callable) -> void:
	later.append({"t": t, "fn": fn})


# ------------------------------------------------------------------------------------------------ the emitters' fights
## the emitter objective for k is live: its garrison comes
func begin(k: int) -> void:
	if k < 0 or k > 2 or act == k:
		return
	act = k
	live_t = 0.0
	more = false
	sec.open_wave("ring%d" % k)
	wave = sec.cur_wave
	_ship(k, SQUADS[k].first, 3.2)
	var D: OmDecks.Deck = decks.decks[k]
	var home := D.pt(-13.0, -3.0, -.06)
	flight.safety(home, em_angle(k), DECK - 26.0)
	if k == 2:      # the last one: the gunship comes in as the dropship pulls out
		boss_due = true
		_after(7.0, _boss_in)


## emitter k's fight is on and its capacitors are open
func live(k: int) -> bool:
	return act == k and live_t > 2.2


func _ship(k: int, list: Array, in_t: float) -> void:
	var D: OmDecks.Deck = decks.decks[k]
	var q := em_angle(k)
	var squad: Array = []
	for s: Dictionary in list:
		var p := D.pt(float(s.u), float(s.v), float(s.get("up", 0.0)))
		var d := s.duplicate()
		d["land"] = [p.x, p.y, p.z]
		squad.append(d)
	var h := D.pt(0.0, 10.0, 10.5)
	sec.inject({"via": "ship", "in_t": in_t, "squad": squad,
		"from": [OX + cos(q + .5) * 250.0, DECK + 50.0, OZ + sin(q + .5) * 250.0],
		"hover": [h.x, h.y, h.z],
		"leave": [OX + cos(q - .45) * 270.0, DECK + 70.0, OZ + sin(q - .45) * 270.0]})


## an emitter died (n are down now): what it held fries what is left of its garrison, and the ring comes apart a stretch further
func on_kill(n: int) -> void:
	var C: Combat = Game.combat
	var from: Vector3 = (ems[n - 1].cap_glow as Node3D).global_position + Vector3(0.0, 2.6, 0.0)
	sec.abort_ships()      # (a dropship still unloading keeps who it has: nobody lands on a dead emitter)
	if C != null and wave != null:
		for r: Robot in wave.spawned:
			if not r.dead and not r.gone:
				ally.zap(-1, from, r, Vector3.ZERO, .5, .6)
				C.damage(r, 4000.0, {"x": from.x, "z": from.z}, 10.0)
				Game.fx.explosion(Vector3(r.x, r.y + 1.0, r.z), 2.0)
	act = -1
	if n >= 3:
		return
	_after(3.0, func() -> void: _open_flight(n - 1, false))


## the stretch after emitter f falls (instant: a checkpoint load, it is simply not there) and his halos hang in it
func _open_flight(f: int, instant: bool) -> void:
	if flown[f]:
		return
	flown[f] = true
	var list: Array = fsecs[f]
	if instant:
		for G: Gap in list:
			_drop_sector(G, true)
		return
	_lurch()
	for k in list.size():
		var G: Gap = list[k]
		_after(.5 + k * .28, func() -> void: _drop_sector(G, false))
	_after(.9 + list.size() * .28, func() -> void: fly(f))


## the flight objective for f is live: the halos are up, and a fall puts you back on the lip you left
func fly(f: int) -> void:
	if not flown[f]:
		_open_flight(f, true)
	var name := "f%d" % f
	if not flight.shown(name):
		flight.show(name, true, ally.chest())
		Game.hud.toast("THE RING IS GOING  -  FLY HIS HALOS TO EMITTER %s" % "ABC"[f + 1], 3.4)
	var home := pt(FLY_FROM[f], RM)
	flight.safety(home, deg_to_rad(float(FLY_FROM[f])) + PI, DECK - 26.0)      # (facing on round the ring: yaw 0 looks along +z)


func _lurch() -> void:
	audio.play("sphereGroan")
	Game.fx.shake = maxf(Game.fx.shake, 1.6)
	marks.pulse({"max": 260.0, "kick": 1.2})


func _boom_at(q: float) -> void:
	var p := Vector3(OX + cos(q) * RM, DECK, OZ + sin(q) * RM)
	sets.boom(p.x, p.y, p.z, 7.0, 0.0, {"harmless": true})
	Game.fx.explosion(p, 6.0)
	Game.fx.sparks(p, 60, 16.0, null, 0xffc060)
	audio.play_at("boomBig", p)


## a gap of the run opens (instant: it is simply not there)
func _drop(G: Gap, instant: bool) -> void:
	if G.gone:
		return
	G.gone = true
	var q := G.c - ring.rotation.y
	var i := _sector(q)
	G.sector = i
	if floors[i] != null:
		(floors[i] as World.Solid).set_off(true)
	for s: World.Solid in rails[i]:
		s.set_off(true)
	var k := 0
	for sd: float in [-1.0, 1.0]:
		var qa := q + sd * (GAP_H + (SEC / 2.0 - GAP_H) / 2.0)
		for r: float in [RM, R_IN, R_OUT]:
			var s := G.stubs[k]
			k += 1
			s.place(OX + cos(qa) * r, OZ + sin(qa) * r, -qa)
			s.set_off(false)
	if G.piece == null:
		return
	if instant:
		G.piece.visible = false
		return
	G.fall = 0.0
	_boom_at(q)


## a whole sector goes (and the stubs of any gap beside it)
func _drop_sector(G: Gap, instant: bool = false) -> void:
	if G.gone:
		return
	G.gone = true
	var q := G.c - ring.rotation.y
	var i := _sector(q)
	G.sector = i
	if floors[i] != null:
		(floors[i] as World.Solid).set_off(true)
	for s: World.Solid in rails[i]:
		s.set_off(true)
	for g in gaps:
		if g.L == (G.L + 1) % 48:
			for k in 3:
				g.stubs[k].set_off(true)
		elif g.L == (G.L + 47) % 48:
			for k in 3:
				g.stubs[3 + k].set_off(true)
	if instant:
		if G.piece != null:
			G.piece.visible = false
		return
	if G.piece != null:
		G.fall = 0.0
	var es := _em_sector(2)
	if G.L >= es - 1 and G.L <= es + 1:      # the last emitter's deck hangs on these three
		decks.drop(2)
	if G.L == es:      # and its wreck stands on this one
		var e: Variant = ems[2]
		fall_em = e.g
		fall_em_t = 0.0
		for s: World.Solid in e.body:
			s.set_off(true)
	_boom_at(q)
	marks.far_boom(Vector3(OX + cos(q) * RM, DECK - 6.0, OZ + sin(q) * RM), 9.0, .5)


func _restore(G: Gap) -> void:
	if G.gone:
		if floors[G.sector] != null:
			(floors[G.sector] as World.Solid).set_off(false)
		for s: World.Solid in rails[G.sector]:
			s.set_off(false)
	for s in G.stubs:
		s.set_off(true)
	G.gone = false
	G.fall = -1.0
	if G.piece != null:
		G.piece.visible = true
		G.piece.position = G.pivot
		G.piece.rotation = Vector3.ZERO


## put back for a stage (re)start. dead = emitters already down: the ring is as it stood after that many (those stretches gone)
func reset(dead: int, _escape: bool) -> void:
	later.clear()
	for G: Gap in _all():
		_restore(G)
	flown = [false, false]
	_boss_free()
	boss_due = false
	jbolt_t = -1.0
	jbolt.node.visible = false
	exit_on = false
	front = -1.0
	if fall_em != null:
		fall_em.position.y = 0.0
		fall_em.rotation = Vector3.ZERO
	fall_em = null
	fall_em_t = -1.0
	for s: World.Solid in ems[2].body:
		s.set_off(false)
	act = -1
	live_t = 0.0
	more = false
	wave = null
	safe_ok = false
	ring.rotation.y = ROT
	decks.reset()
	_open_decks()
	for f in mini(dead, 2):
		_open_flight(f, true)


# ------------------------------------------------------------------------------------------------ the gunship
func _boss_in() -> void:
	if boss != null:
		return
	var b := Boss.new()
	b.s = craft.gunship()
	b.s.group.scale = Vector3.ONE * 1.25
	var q := em_angle(2)
	b.from = Vector3(OX + cos(q + .5) * 290.0, DECK + 60.0, OZ + sin(q + .5) * 290.0)
	b.s.group.position = b.from
	b.T = OmProp.make(9790, b.from.x, b.from.z, b.from.y, 4.5, 3.4, BOSS_HP)
	b.T.dead = false
	Game.combat.targets.append(b.T)
	b.hb = OmCraft.Hitboxes.new(b.T)
	b.last_hp = BOSS_HP
	boss = b
	audio.play_at("gunshipPass", b.from)
	Game.hud.toast("GUNSHIP  -  BRING IT DOWN ON THE EMITTER", 3.2)


func _boss_free() -> void:
	if boss == null:
		return
	boss.s.free_model()
	boss.T.dead = true
	boss.hb.drop()
	boss = null


## where the gunship flies: back and forth off the outside of the last emitter's deck
func _boss_path(b: Boss) -> Vector3:
	var q := em_angle(2) + sin(b.t * .2) * .36
	var r := RM + 34.0 + cos(b.t * .31) * 5.0
	return Vector3(OX + cos(q) * r, DECK + 12.0 + sin(b.t * .7) * 2.5, OZ + sin(q) * r)


## Juniper puts a bolt into it: it reels
func _strike() -> void:
	var b := boss
	if b == null or b.ph == "crash" or b.ph == "done":
		return
	jun.hold(1.0, 7.0)
	jun.brace()
	jbolt_t = 0.0
	audio.play("bolt")
	audio.play("junSurge")
	var p := b.s.group.position
	Game.fx.explosion(p, 3.0)
	Game.fx.sparks(p, 80, 18.0, null, 0xc8fff0)
	Game.fx.shake = maxf(Game.fx.shake, 1.2)
	b.T.hp -= 60.0
	b.last_hp = b.T.hp
	b.ph = "stagger"
	b.stag_t = 5.0
	b.burst = 0
	Game.hud.toast("JUNIPER HIT IT  -  IT IS WIDE OPEN", 2.6)
	_after(2.5, func() -> void: jun.hold(0.0, 2.0))


func _update_boss(dt: float, P: Player, C: Combat) -> void:
	var b := boss
	if b == null or b.ph == "done":
		return
	b.t += dt
	b.s.update(dt)
	var g := b.s.group
	var T := b.T
	if b.ph == "crash":      # down into the emitter it was covering
		b.crash_t += dt
		var u := minf(1.0, b.crash_t / 1.7)
		var to: Vector3 = (ems[2].cap_glow as Node3D).global_position + Vector3(0.0, 2.0, 0.0)
		g.position = b.crash_from.lerp(to, u * u)
		g.rotation.z += dt * 3.4
		g.rotation.x += dt * .9
		if randf() < dt * 14.0:
			Game.fx.explosion(g.position + Vector3((randf() - .5) * 4.0, 1.0, (randf() - .5) * 4.0), 1.6)
		if u >= 1.0:
			sets.boom(to.x, to.y, to.z, 10.0, 0.0, {"harmless": true})
			Game.fx.explosion(to, 8.0)
			Game.fx.sparks(to, 120, 20.0, null, 0xffc060)
			Game.fx.shake = maxf(Game.fx.shake, 2.0)
			audio.play_at("boomBig", to)
			g.visible = false
			b.ph = "done"
			boss_due = false
			if on_boss_down.is_valid():      # (the emitter went with it: nothing left to shoot)
				on_boss_down.call()
		return
	# hits during a stagger count twice
	if b.ph == "stagger" and T.hp < b.last_hp:
		T.hp -= b.last_hp - T.hp
	b.last_hp = T.hp
	if T.hp <= 0.0:
		b.ph = "crash"
		b.crash_t = 0.0
		b.crash_from = g.position
		T.dead = true
		b.hb.drop()
		audio.play_at("boomBig", g.position)
		Game.fx.explosion(g.position, 4.0)
		Game.hud.toast("GUNSHIP DOWN")
		return
	if b.ph != "in" and b.strikes < 2 and T.hp <= BOSS_HP * (1.0 - (b.strikes + 1) / 3.0):
		b.strikes += 1
		jun.hold(1.0, 6.0)
		_after(.6, _strike)
	var want_p := _boss_path(b)
	var pos := want_p
	if b.ph == "in":
		var u := minf(1.0, b.t / 4.5)
		pos = b.from.lerp(want_p, 1.0 - pow(1.0 - u, 3.0))
		if u >= 1.0:
			b.ph = "fight"
	elif b.ph == "stagger":
		b.stag_t -= dt
		var q := atan2(want_p.z - OZ, want_p.x - OX)
		var low := Vector3(OX + cos(q) * (RM + 27.0), DECK + 6.5, OZ + sin(q) * (RM + 27.0))
		pos = g.position.lerp(low, minf(1.0, dt * 1.6))
		if randf() < dt * 10.0:
			Game.fx.sparks(g.position + Vector3((randf() - .5) * 5.0, 0.0, (randf() - .5) * 5.0), 10, 8.0, null, 0xc8fff0)
		if b.stag_t <= 0.0:
			b.ph = "fight"
			b.fire_t = 1.5
	else:
		pos = g.position.lerp(want_p, minf(1.0, dt * 1.4))
	# over the deck's gantry (or anything else up here): climb and settle at limited speed, never a snap
	var lift_want := OmCraft.hull_lift(W, pos.x, pos.y + 5.0, pos.z, 0.0, 0.0, 10.0) if b.ph != "in" else 0.0
	var tv := clampf((lift_want - b.lift) * 2.2, -2.2, 7.0)
	b.lv += (tv - b.lv) * minf(1.0, dt * 3.5)
	b.lift = maxf(0.0, b.lift + b.lv * dt)
	g.position = pos
	var py := pos.y + b.lift
	g.position.y = py
	if P != null:
		g.rotation.y = atan2(P.x - pos.x, P.z - pos.z)
	g.rotation.x = 0.0
	g.rotation.z = -.15 + (sin(b.t * 9.0) * .35 if b.ph == "stagger" else 0.0)
	b.hb.sync(pos.x, py, pos.z, g.rotation.y)
	if b.ph != "fight" or P == null or P.dead or C == null:
		return
	b.fire_t -= dt
	b.missile_t -= dt
	if b.fire_t <= 0.0:
		if b.burst <= 0:
			b.burst = 7
		var o := g.position + Vector3(0, -2, 0)
		var d := Vector3(P.x - o.x, P.y + 1.0 - o.y, P.z - o.z).normalized()
		d.x += (randf() - .5) * .06
		d.z += (randf() - .5) * .06
		C.enemies.fire_from(T.id, o.x, o.y, o.z, d.x, d.y, d.z, {"kind": "plasma", "speed": 36.0, "dmg": 7.0, "r": .2})
		b.burst -= 1
		b.fire_t = .13 if b.burst > 0 else 3.2
	if b.missile_t <= 0.0:
		b.missile_t = 8.0
		for k in 2:
			var to := Vector3(P.x + (randf() - .5) * 5.0, DECK, P.z + (randf() - .5) * 5.0)
			sets.after(k * .3, func() -> void:
				if boss == b and b.ph == "fight" and is_instance_valid(b.s.group):
					act2._missile(b.s.group.position + Vector3(0, -1.5, 0), to))


# ------------------------------------------------------------------------------------------------ the run
## how far along the run a point is, in metres from where the collapse starts (negative: behind it)
func _run_s(x: float, z: float) -> float:
	return angle_difference(RUN_FROM * SEC - ring.rotation.y, atan2(z - OZ, x - OX)) * RM


## the lifter's place: off the far end of the run (a world angle)
func pickup_angle() -> float:
	return (RUN_FROM + ZONE_AT + 2.5) * SEC - ring.rotation.y


## far enough along the run that going off the ring is the way out (before that a fall puts you back)
func in_zone(P: Player) -> bool:
	return not exit_on or (P != null and _run_s(P.x, P.z) >= ZONE_AT * SEC * RM - 1.0)


## the last emitter is gone: the stretch ahead loses its three sections, then the ring starts to go from behind
func start_exit() -> void:
	if exit_on:
		return
	exit_on = true
	front = -1.0
	var k := 0
	for G in gaps:
		_after(4.2 + k * .4, func() -> void: _drop(G, false))
		k += 1
	_after(5.6, func() -> void: front = 0.0)


func _update_exit(dt: float, P: Player) -> void:
	# the last piece of ring he stood on (never the lip of a gap): where a fall short of the lifter puts him back, ahead of the collapse
	if P.grounded and absf(P.y - DECK) < .3:
		var r := U.hyp(P.x - OX, P.z - OZ)
		if r > R0 + .5 and r < R1 - .5:
			var q := atan2(P.z - OZ, P.x - OX)
			var clear := true
			for G in gaps:
				if G.gone and absf(angle_difference(G.c - ring.rotation.y, q)) < GAP_H + .03:
					clear = false
			if clear:
				safe = Vector3(P.x, DECK, P.z)
				safe_ok = true
	if in_zone(P):
		flight.floor_y = -INF      # past here a fall is the jump: the dive takes it
	else:
		var s := maxf(maxf(front, 0.0) + 14.0, _run_s(safe.x, safe.z) if safe_ok else 30.0)
		var q := RUN_FROM * SEC - ring.rotation.y + s / RM
		for G in gaps:      # never onto a hole
			if G.gone and absf(angle_difference(G.c - ring.rotation.y, q)) < GAP_H + .03:
				q = G.c - ring.rotation.y + GAP_H + .06
		flight.safety(Vector3(OX + cos(q) * RM, DECK, OZ + sin(q) * RM), -q, DECK - 14.0)
	if front < 0.0:
		return
	var me := _run_s(P.x, P.z)
	var behind := me - front
	front = minf(RUN_N * SEC * RM, front + dt * (6.0 + clampf((behind - 16.0) / 30.0, 0.0, 1.0) * 9.0))
	for G in secs:
		if not G.gone and front >= fposmod(float(G.L - RUN_FROM), 48.0) * SEC * RM:
			_drop_sector(G)
	if randf() < dt * 5.0:      # the stretch already gone keeps going off behind you
		var s := front - 10.0 - randf() * 60.0
		var q := RUN_FROM * SEC - ring.rotation.y + s / RM
		marks.far_boom(Vector3(OX + cos(q) * RM, DECK - randf() * 20.0, OZ + sin(q) * RM), randf_range(6.0, 11.0), .3)


## live: the emitters are still being fought
func update(dt: float, P: Player, C: Combat, live_now: bool) -> void:
	for i in range(later.size() - 1, -1, -1):
		later[i].t = float(later[i].t) - dt
		if float(later[i].t) <= 0.0:
			var f: Callable = later[i].fn
			later.remove_at(i)
			f.call()
	for G: Gap in _all():
		if G.fall >= 0.0:
			G.fall += dt
			G.piece.position = G.pivot + Vector3(0.0, -9.0 * G.fall * G.fall, 0.0)
			G.piece.rotation = G.spin * G.fall
			if G.fall > 5.0:
				G.fall = -1.0
				G.piece.visible = false
	if fall_em_t >= 0.0:
		fall_em_t += dt
		fall_em.position.y = -9.0 * fall_em_t * fall_em_t
		if fall_em_t > 5.0:
			fall_em_t = -1.0
	decks.update(dt, P, C)
	# the fight that is on: half the emitter's charge gone, and FOINT sends more
	if live_now and act >= 0 and not ems[act].dead:
		live_t += dt
		var T: OmProp = ems[act].T
		if not more and SQUADS[act].has("more") and live(act) and T.hp < T.max * .5:
			more = true
			_ship(act, SQUADS[act].more, 3.0)
			Game.hud.toast("DROPSHIP", 1.8)
	_update_boss(dt, P, C)
	if jbolt_t >= 0.0:      # Juniper's bolt up into the gunship
		jbolt_t += dt
		jbolt_re -= dt
		if jbolt_re <= 0.0 and boss != null:
			jbolt_re = .045
			var a := jun.group.position + Vector3(0, 11.0, 0)
			var c := boss.s.group.position
			jbolt.clear()
			jbolt.ribbon(a, c, 26, 12.0, 1.1, 4)
			jbolt.ribbon(a, c, 20, 18.0, .5, 2)
			jbolt.flush()
		jbolt.node.visible = randf() > .12
		jbolt.set_alpha(minf(1.0, (1.0 - jbolt_t / .9) * 2.2))
		if jbolt_t >= .9 or boss == null:
			jbolt_t = -1.0
			jbolt.node.visible = false
	if wave != null and sec.cur_wave == wave and C != null:
		for r: Robot in wave.spawned:
			if not r.dead and not r.gone and not r.drone and r.y < DECK - 10.0:      # off the deck: he is not coming back
				C.damage(r, 1e4, {"x": r.x, "z": r.z}, 0.0)
	if P == null or P.dead:
		return
	if exit_on:
		_update_exit(dt, P)
