class_name OmDecks
extends RefCounted
## OMNISPHERE: the three EMITTER DECKS. New (user, 2026-11-20: the fight for the ring was three squads met one after another on a railed walkway 8 m wide, a corridor). Each field emitter now has a service deck bolted to the outside of the ring beside it: 32 m by 19 of open plate 170 m up, cover to fight round, a gantry across the back that only a jetpack (or a dropship) reaches, an ammo locker, and no rail on the outside edge: a heavy that charges past you goes over it. Built here from boxes in the level's own paint; the ring's outer rail is cut away along each one by OmRingFight.
## A deck's own frame: u metres along the ring (+ = on toward the next emitter), v metres out from the deck's inner edge.

const IN := 79.6          # the inner edge, just inside the ring's outer rail line (81.15)
const HALF := 16.0
const DEPTH := 19.5
const TOP := 170.08       # 6 cm over the ring's deck where the two overlap (no shared plane)
const GANTRY := 5.2
const OX := -340.0
const OZ := -310.0
# cover: [u, v, along u, along v, height]
const CRATES := [[-9.0, 6.0, 2.6, 1.3, 1.25], [8.0, 5.5, 2.6, 1.3, 1.25], [-3.0, 12.5, 1.3, 2.6, 1.25], [11.0, 13.0, 2.6, 1.3, 1.25]]
const PYLONS := [[-13.5, 15.0], [13.5, 9.0]]
const LOCKER := [14.0, 2.2]


class Deck:
	var k := 0
	var q := 0.0
	var node: Node3D
	var solids: Array[World.Solid] = []
	var locker := Vector3.ZERO
	var lamp: MeshInstance3D
	var cd := 0.0
	var fall := -1.0
	var spin := Vector3.ZERO

	## a point of the deck in the world
	func pt(u: float, v: float, up: float = 0.0) -> Vector3:
		var r := OmDecks.IN + v
		return Vector3(OmDecks.OX + cos(q) * r - sin(q) * u, OmDecks.TOP + up, OmDecks.OZ + sin(q) * r + cos(q) * u)


var lv: ExportedLevel
var W: World
var audio: OmAudio
var ring: Node3D      # the ring they hang on: when the ending drops it, they go with it
var root: Node3D
var decks: Array[Deck] = []
var paint: Material
var red: StandardMaterial3D
var dark: StandardMaterial3D
var amber: StandardMaterial3D


func _init(p_lv: ExportedLevel, p_audio: OmAudio, p_ring: Node3D, angles: Array) -> void:
	lv = p_lv
	W = lv.world
	audio = p_audio
	ring = p_ring
	root = Node3D.new()
	root.name = "OmDecks"
	lv.add_child(root)
	paint = VhKit.meshes(VhKit.one(lv, "om-plinth"))[0].get_active_material(0)      # the level's paint, off a piece that is already there
	red = MsKit.std(0x9a2018, .55, .45)
	dark = MsKit.std(0x1b1c20, .6, .6)
	amber = MsKit.std(0xe0a010, .5, .3)
	amber.emission_enabled = true
	amber.emission = MsKit.lin(0xe0a010)
	amber.emission_energy_multiplier = .35
	for k in angles.size():
		decks.append(_build(k, float(angles[k])))


## one box of a deck: drawn, and (tag != "") solid. u, v: its middle; su, sv: its size along the ring and outward; y0, y1: over the deck
func _box(D: Deck, u: float, v: float, su: float, sv: float, y0: float, y1: float, mat: Material, tag: String = "") -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = Vector3(su, y1 - y0, sv)
	var m := MeshInstance3D.new()
	m.mesh = bm
	m.material_override = mat
	m.position = Vector3(-u, TOP + (y0 + y1) / 2.0, v)      # (the node's +x runs back along the ring: see _build)
	D.node.add_child(m)
	if tag != "":
		var c := D.pt(u, v)
		D.solids.append(W.add({"kind": "box", "cx": c.x, "cz": c.z, "hx": su / 2.0, "hz": sv / 2.0, "yaw": PI / 2.0 - D.q, "bottom": TOP + y0, "top": TOP + y1, "tag": tag}))
	return m


func _build(k: int, q: float) -> Deck:
	var D := Deck.new()
	D.k = k
	D.q = q
	D.node = Node3D.new()
	D.node.name = "deck-%d" % k
	D.node.position = Vector3(OX + cos(q) * IN, 0.0, OZ + sin(q) * IN)
	D.node.rotation.y = PI / 2.0 - q      # its +z runs out from the sphere's axis, its +x back along the ring
	root.add_child(D.node)
	D.spin = Vector3(randf_range(-.3, .3), 0.0, randf_range(.25, .45))
	# the plate, its ribs and the struts back under the ring
	_box(D, 0.0, DEPTH / 2.0, HALF * 2.0, DEPTH, -.5, 0.0, paint, "floor")
	for u: float in [-12.0, 0.0, 12.0]:
		_box(D, u, DEPTH / 2.0 + .4, .7, DEPTH - 1.0, -2.0, -.5, red)
		var st := _box(D, u, 9.0, .5, 20.5, -6.0, -5.5, red)
		st.rotation.x = -.38      # from under the outer edge down and in to the ring's lower flange
		st.position.y = TOP - 5.6
	_box(D, 0.0, DEPTH - .5, HALF * 2.0, .7, -2.0, -.5, red)
	# the outside edge and the two ends: a kerb you see, not a rail that stops anything
	_box(D, 0.0, DEPTH - .18, HALF * 2.0, .36, 0.0, .16, amber)
	for s: float in [-1.0, 1.0]:
		_box(D, s * (HALF - .18), DEPTH / 2.0 + 1.0, .36, DEPTH - 2.0, 0.0, .16, amber)
	# cover
	for c: Array in CRATES:
		_box(D, c[0], c[1], c[2], c[3], 0.0, c[4], paint, "cover")
		_box(D, c[0], c[1], float(c[2]) + .06, float(c[3]) + .06, float(c[4]) - .3, float(c[4]) - .18, amber)
	for p: Array in PYLONS:
		_box(D, p[0], p[1], 1.1, 1.1, 0.0, 4.4, red, "cover")
		_box(D, p[0], p[1], 1.5, 1.5, 4.4, 4.7, dark, "cover")
	# the gantry across the back
	_box(D, 0.0, 16.8, 24.0, 3.2, GANTRY - .3, GANTRY, paint, "plat")
	for u: float in [-11.5, 0.0, 11.5]:
		_box(D, u, 18.1, .5, .5, 0.0, GANTRY - .3, red, "cover")
		_box(D, u, 15.5, .5, .5, 0.0, GANTRY - .3, red, "cover")
	_box(D, 0.0, 18.3, 24.0, .12, GANTRY + .95, GANTRY + 1.07, red)
	for u: float in [-12.0, -6.0, 0.0, 6.0, 12.0]:
		_box(D, u, 18.3, .12, .12, GANTRY, GANTRY + 1.0, red)
	# the ammo locker: walk into it
	_box(D, LOCKER[0], LOCKER[1], 1.5, 1.0, 0.0, 1.05, dark, "cover")
	_box(D, LOCKER[0], LOCKER[1], 1.56, 1.06, .62, .8, amber)
	D.locker = D.pt(LOCKER[0], LOCKER[1])
	D.lamp = MsKit.sprite8(D.node, 0xffb43c, .8, 1.6)
	D.lamp.position = Vector3(-float(LOCKER[0]), TOP + 1.7, LOCKER[1])
	# its name on the plate
	var s := Label3D.new()
	s.text = "EMITTER %s" % "ABC"[k]
	s.font_size = 96
	s.pixel_size = 9.0 / 600.0
	s.modulate = Color(.902, .667, .078, .85)
	s.outline_size = 0
	s.shaded = false
	s.double_sided = true
	D.node.add_child(s)
	s.position = Vector3(0.0, TOP + .03, 9.5)
	s.rotation = Vector3(-PI / 2.0, PI, 0.0)      # flat on the plate, read from the ring side
	return D


## the deck goes down with the ring under it (the run)
func drop(k: int) -> void:
	var D := decks[k]
	if D.fall >= 0.0:
		return
	D.fall = 0.0
	for s in D.solids:
		s.set_off(true)


func reset() -> void:
	for D in decks:
		D.fall = -1.0
		D.cd = 0.0
		D.node.visible = true
		D.node.position.y = 0.0
		D.node.rotation = Vector3(0.0, PI / 2.0 - D.q, 0.0)
		for s in D.solids:
			s.set_off(false)


func update(dt: float, P: Player, C: Combat) -> void:
	var dy := ring.position.y - OmMarks.OMNI.y
	for D in decks:
		if dy < -.01 or not ring.visible:      # the ending: the ring is coming down (or gone), and what is left of them with it
			D.node.visible = ring.visible and D.fall < 0.0
			D.node.position.y = dy
			continue
		if D.fall >= 0.0:
			D.fall += dt
			D.node.position.y = -9.0 * D.fall * D.fall
			D.node.rotation.x = D.spin.x * D.fall
			D.node.rotation.z = D.spin.z * D.fall
			if D.fall > 6.0:
				D.node.visible = false
			continue
		D.cd = maxf(0.0, D.cd - dt)
		MsKit.opa(D.lamp, .55 + .3 * sin(Time.get_ticks_msec() * .006) if D.cd <= 0.0 else 0.0)
		if P != null and C != null and not P.dead and D.cd <= 0.0 and absf(P.y - TOP) < 1.6 and U.hyp(P.x - D.locker.x, P.z - D.locker.z) < 2.3:
			D.cd = 20.0
			for i: int in C.owned:
				var w: Variant = Weapons.WEAPONS[i]
				if w != null:
					C.ammo[i] = w.mag_size
					C.reserve[i] = w.max - w.mag_size
			Game.hud.toast("FOINT ARMS LOCKER  -  AMMO RESTOCKED", 2.2)
			audio.play_at("kiosk", D.locker)
