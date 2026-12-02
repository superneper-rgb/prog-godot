class_name SwLooks
extends Node
## The swamp's neighbourhoods (levels/swamp/swamp_level.gd; 2026-11-30, the user: the level "could use a little more diversity in the appearance of areas while still keeping the
## visual feel"). The old swamp in the middle keeps its look; each region round it (sw_regions.gd) leans its own way inside the same moonlit, misty, glowing night:
##   THE ANTLER FLATS     pale silver clay, tufts of moon-grey grass, greyer crowns, pale mint glow, a clearer, greyer mist
##   THE PUFFBALL BARRENS dusty olive ground, yellow-green crowns, little puffballs underfoot, lime spores drifting, a faint green mist
##   THE DROWNED GIANT    bone-pale shores scattered with broken bones, cold blue-grey crowns, ice-blue glow, a cold mist
##   THE DEEP MERE        violet peat, violet lilies on the black water, violet glow and mist
##   THE CHORUS           deep teal moss, young hollow reeds with a glowing ring each, teal fireflies and mist
## REGIONS drives all of it: the ground shader's tint (sw_ground.gdshader's reg_* uniforms), the tints sw_flora.gd gives crowns, reeds, pads and knees (tint()), the glow patches and
## fireflies, the ground cover (MultiMeshes, built once here at load), and the mist, which eases toward the region the camera is in (PostFx.mist_mul, put back when the level goes).
## Only colours and small scatter: every region is still the same swamp under the same moon.

const PALE := 0xd8fff0                               # pale mint-white (the Flats' glow)
const ICE := 0xa8e4ff                                # ice blue (the Giant's)
const INNER := 0.55                                  # a region is all itself inside this fraction of its radius, and fades out to the radius
## centre, radius (a little inside sw_regions.gd's THIN, so no region reaches the old swamp), then what it does to each thing (colours multiply; 1 = as the old swamp):
## mud / moss: the ground's colours; moss_n: how much moss grows; speck_n / speck: the glowing moss specks; crown, bark, moss_hang, reed, knee, pad: sw_flora.gd's instance tints
## (linear albedo: the crowns' teal has almost no red, so turning them olive or violet takes a big red factor);
## mist: the height mist's colour; glow: its mushroom colours; fly: its fireflies (HDR)
const REGIONS := [
	{"id": "flats", "at": Vector2(195.0, -15.0), "r": 106.0, "mud": Color(1.85, 1.78, 1.55), "moss_n": 0.35, "moss": Color(1.25, 1.12, 0.85), "speck_n": 0.6, "speck": Color(0.8, 1.0, 0.92),
		"crown": Color(2.2, 1.0, 1.25), "bark": Color(1.35, 1.32, 1.28), "moss_hang": Color(1.3, 1.25, 1.12), "reed": Color(1.45, 1.35, 1.15), "knee": Color(1.35, 1.3, 1.25), "pad": Color(1.1, 1.05, 0.95),
		"mist": Color(1.2, 1.18, 0.88), "glow": [PALE, SwFlora.MINT], "fly": Color(1.7, 2.3, 2.1)},
	{"id": "barrens", "at": Vector2(-190.0, -35.0), "r": 88.0, "mud": Color(1.6, 1.45, 0.85), "moss_n": 0.75, "moss": Color(2.0, 1.4, 0.45), "speck_n": 1.3, "speck": Color(0.72, 1.0, 0.36),
		"crown": Color(3.0, 1.05, 0.45), "bark": Color(1.2, 1.1, 0.82), "moss_hang": Color(1.3, 1.22, 0.75), "reed": Color(1.3, 1.2, 0.8), "knee": Color(1.2, 1.12, 0.9), "pad": Color(1.2, 1.1, 0.8),
		"mist": Color(1.05, 1.3, 0.72), "glow": [SwFlora.LIME, SwFlora.MINT], "fly": Color(1.6, 2.6, 0.5)},
	{"id": "giant", "at": Vector2(-185.0, 286.0), "r": 76.0, "mud": Color(1.8, 1.9, 2.2), "moss_n": 0.5, "moss": Color(0.85, 1.0, 1.45), "speck_n": 1.0, "speck": Color(0.62, 0.9, 1.0),
		"crown": Color(1.45, 1.0, 1.4), "bark": Color(1.5, 1.55, 1.68), "moss_hang": Color(1.25, 1.35, 1.55), "reed": Color(1.25, 1.35, 1.5), "knee": Color(1.4, 1.45, 1.55), "pad": Color(0.85, 0.95, 1.15),
		"mist": Color(1.1, 1.25, 1.3), "glow": [ICE, SwFlora.CYAN], "fly": Color(1.3, 2.1, 3.0)},
	{"id": "mere", "at": Vector2(15.0, 318.0), "r": 94.0, "mud": Color(1.0, 0.78, 1.35), "moss_n": 1.0, "moss": Color(1.2, 0.7, 1.45), "speck_n": 1.2, "speck": Color(0.62, 0.5, 1.0),
		"crown": Color(3.2, 0.75, 1.9), "bark": Color(1.05, 0.9, 1.22), "moss_hang": Color(1.1, 0.9, 1.28), "reed": Color(1.0, 0.85, 1.2), "knee": Color(1.05, 0.95, 1.15), "pad": Color(1.0, 0.85, 1.15),
		"mist": Color(1.3, 0.9, 1.25), "glow": [SwFlora.VIOLET, SwFlora.CYAN], "fly": Color(1.9, 1.1, 3.0)},
	{"id": "chorus", "at": Vector2(195.0, 292.0), "r": 94.0, "mud": Color(0.85, 1.0, 1.0), "moss_n": 1.6, "moss": Color(0.6, 1.35, 1.3), "speck_n": 1.3, "speck": Color(0.36, 1.0, 0.86),
		"crown": Color(0.75, 1.2, 1.3), "bark": Color(0.9, 1.1, 1.05), "moss_hang": Color(0.85, 1.2, 1.1), "reed": Color(0.85, 1.15, 1.1), "knee": Color(0.9, 1.1, 1.1), "pad": Color(0.85, 1.1, 1.05),
		"mist": Color(0.78, 1.3, 1.1), "glow": [SwFlora.MINT, SwFlora.CYAN], "fly": Color(0.7, 2.8, 2.3)},
]
const MIST_EASE := 0.8              # how fast the mist turns as you cross into a region (1/s): over a few seconds' walk, never a cut

var lv: SwampLevel
var F: SwFlora
var G: SwGround
var rng := RandomNumberGenerator.new()
var _bone: ShaderMaterial
var _puff: ShaderMaterial
var _reed: ShaderMaterial
var _mist := Color(1.0, 1.0, 1.0)


func _init(level: SwampLevel) -> void:
	lv = level
	F = level.flora
	G = level.ground
	rng.seed = 3011
	name = "Looks"


## how much of region i a point is (1 inside INNER of its radius, 0 past it)
static func weight(i: int, x: float, z: float) -> float:
	var R: Dictionary = REGIONS[i]
	var r: float = R["r"]
	return 1.0 - smoothstep(r * INNER, r, (R["at"] as Vector2).distance_to(Vector2(x, z)))


## what a region does to one kind of thing at a point (sw_flora.gd multiplies its instance tints by this); white in the old swamp
static func tint(x: float, z: float, kind: String) -> Color:
	var c := Color(1.0, 1.0, 1.0, 1.0)
	for i in REGIONS.size():
		var w := weight(i, x, z)
		if w > 0.0:
			c = c.lerp(REGIONS[i][kind] as Color, w)
	c.a = 1.0
	return c


## Built once at load, after the flora and before its patches are flushed and the lights placed (so the regions' glows are in the running for a light)
func build() -> void:
	var J := "res://levels/jungle_test/"
	var nz := {"noise_tex": lv.noise, "noise_nrm": lv.noise_nrm}
	_bone = lv.shader_mat(J + "jungle_bark.gdshader", nz.merged({"scale": 0.5, "stretch": 0.7, "bump": 0.6, "moss_color": Color(0.08, 0.15, 0.16), "moss": 0.35, "moss_low": 0.6, "vein": 0.0}))
	_puff = lv.shader_mat(J + "jungle_bark.gdshader", nz.merged({"scale": 0.7, "stretch": 1.0, "bump": 0.5, "moss_color": Color(0.1, 0.1, 0.16), "moss": 0.2, "moss_low": 0.3, "vein": 0.0}))
	_reed = lv.shader_mat(J + "jungle_bark.gdshader", nz.merged({"scale": 0.25, "stretch": 0.08, "bump": 0.9, "moss_color": Color(0.06, 0.14, 0.12), "moss": 0.5, "moss_low": 1.0, "vein": 0.0}))
	_ground()
	_patches()
	_grass()
	_pebbles()
	_bones()
	_lilies()
	_young_reeds()
	_flies()


# ---- the ground --------------------------------------------------------------------------------------------------------------------------------------------------------------

func _ground() -> void:
	var at := PackedVector4Array()
	var mud := PackedVector4Array()
	var moss := PackedVector4Array()
	var spk := PackedVector3Array()
	for R: Dictionary in REGIONS:
		var r: float = R["r"]
		at.append(Vector4((R["at"] as Vector2).x, (R["at"] as Vector2).y, r * INNER, r))
		var md: Color = R["mud"]
		var ms: Color = R["moss"]
		mud.append(Vector4(md.r, md.g, md.b, float(R["moss_n"])))
		moss.append(Vector4(ms.r, ms.g, ms.b, float(R["speck_n"])))
		var s := (R["speck"] as Color).srgb_to_linear()      # (the shader's own speck colour is a source_color: the array is linear)
		spk.append(Vector3(s.r, s.g, s.b))
	var m: ShaderMaterial = lv.mats["ground"]
	m.set_shader_parameter(&"reg_at", at)
	m.set_shader_parameter(&"reg_mud", mud)
	m.set_shader_parameter(&"reg_moss", moss)
	m.set_shader_parameter(&"reg_speck", spk)


## each region's own glow: mushroom patches in its colours where people will be (flora.patch; they join the level's glow list, so a few of them get a light)
func _patches() -> void:
	var at := {
		"flats": [[158.0, -62.0, 7.0, 26], [228.0, 24.0, 7.0, 26], [182.0, 56.0, 7.0, 26], [242.0, -30.0, 5.0, 14]],
		"barrens": [[-170.0, -40.0, 10.0, 40], [-214.0, -8.0, 8.0, 30], [-200.0, -78.0, 8.0, 30], [-150.0, 12.0, 6.0, 18]],
		"giant": [[-128.0, 248.0, 9.0, 34], [-146.0, 336.0, 8.0, 30], [-238.0, 228.0, 8.0, 26], [-242.0, 332.0, 8.0, 26]],
		"mere": [[15.0, 318.0, 10.0, 44], [-48.0, 352.0, 4.0, 14], [80.0, 282.0, 4.0, 14], [22.0, 244.0, 5.0, 16]],
		"chorus": [[176.0, 262.0, 10.0, 40], [232.0, 352.0, 8.0, 30], [160.0, 228.0, 8.0, 26], [205.0, 300.0, 6.0, 16]],
	}
	for R: Dictionary in REGIONS:
		for p: Array in at[R["id"]]:
			F.patch(Vector2(p[0], p[1]), float(p[2]), int(p[3]), R["glow"], 0.9, 2.4)


## a random point in region i's middle, or Vector3.INF; y is the floor there
func _spot(i: int, k: float = 0.9) -> Vector3:
	var R: Dictionary = REGIONS[i]
	var a := rng.randf() * TAU
	var d := sqrt(rng.randf()) * float(R["r"]) * k
	var p := (R["at"] as Vector2) + Vector2(sin(a), cos(a)) * d
	if SwGround.outside(p.x, p.y) > 0.15:
		return Vector3.INF
	return Vector3(p.x, G.ground_y(p.x, p.y), p.y)


func _index(id: String) -> int:
	for i in REGIONS.size():
		if REGIONS[i]["id"] == id:
			return i
	return -1


# ---- THE ANTLER FLATS: moon-grey grass -----------------------------------------------------------------------------------------------------------------------------------

func _grass() -> void:
	var g := PlantBuild.Geo.new()
	for i in 6:      # (8 blades of 4 segments were 270k triangles over the Flats: 6 of 3 look the same from a walk)
		var ln := rng.randf_range(0.45, 0.95)
		var lf := PlantBuild.leaf(ln, 0.055, rng.randf_range(0.3, 0.8), 0.15, 0x3e4a46, 0xb4c0b6, 3, 1)
		g.merge(lf, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.55, -0.12)), Vector3(rng.randf_range(-0.18, 0.18), -0.05, rng.randf_range(-0.18, 0.18))))
	var fi := _index("flats")
	var xfs: Array[Transform3D] = []
	var tries := 0
	while xfs.size() < 1400 and tries < 9000:
		tries += 1
		var p := _spot(fi)
		if p == Vector3.INF or p.y < 0.02 or p.y > 1.4 or rng.randf() > weight(fi, p.x, p.z):
			continue
		if G.trodden(p.x, p.z) > 0.12 or F.kept_out(p.x, p.z, -1.5) or F.near_tree(p.x, p.z, -0.4):
			continue
		var s := rng.randf_range(0.7, 1.35)
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s)), p))
	F.instances(g.mesh(F.m["reed"]), xfs, F.tints(xfs.size(), 0.16), false, 85.0, "MoonGrass")


# ---- THE PUFFBALL BARRENS: little puffballs underfoot, spores in the air -------------------------------------------------------------------------------------------------

func _pebbles() -> void:
	var g := PlantBuild.Geo.new()      # a clump of three to five little puffballs
	var n := 4
	for k in n:
		var a := TAU * k / n + rng.randf_range(-0.4, 0.4)
		var r := rng.randf_range(0.12, 0.32)
		var off := Vector3(sin(a), 0.0, cos(a)) * rng.randf_range(0.1, 0.45) * float(k > 0)
		g.merge(PlantBuild.blob(r, Vector3(1.0, 0.8, 1.0), 0.08, 0x5e5470, 0xcfc4dc, k * 3.0, 8, 6), Transform3D(Basis.IDENTITY, off - Vector3.UP * r * 0.25))
	var bi := _index("barrens")
	var xfs: Array[Transform3D] = []
	var tries := 0
	while xfs.size() < 260 and tries < 3000:
		tries += 1
		var p := Vector3.INF
		if rng.randf() < 0.55:      # round the big ones' feet
			var pf: Array = SwRegions.PUFFS[rng.randi() % SwRegions.PUFFS.size()]
			var a := rng.randf() * TAU
			var d := float(pf[2]) + rng.randf_range(0.6, 3.2)
			p = Vector3(float(pf[0]) + sin(a) * d, 0.0, float(pf[1]) + cos(a) * d)
			p.y = G.ground_y(p.x, p.z)
		else:
			p = _spot(bi, 0.8)
		if p == Vector3.INF or p.y < 0.04 or G.trodden(p.x, p.z) > 0.2 or F.kept_out(p.x, p.z, -0.5) or F.near_tree(p.x, p.z, -0.2):
			continue
		var clear := true
		for pf: Array in SwRegions.PUFFS:
			if Vector2(p.x - float(pf[0]), p.z - float(pf[1])).length() < float(pf[2]) + 0.5:
				clear = false
				break
		if not clear:
			continue
		var s := rng.randf_range(0.7, 1.4)
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))
	F.instances(g.mesh(_puff), xfs, F.tints(xfs.size(), 0.12), false, 90.0, "LittlePuffs")
	for c: Vector2 in [Vector2(-186.0, -26.0), Vector2(-205.0, -20.0), Vector2(-180.0, -70.0), Vector2(-228.0, -40.0), Vector2(-160.0, 0.0)]:      # spores drifting
		F.particles(Transform3D(Basis.IDENTITY, Vector3(c.x, 1.8, c.y)), Vector3(20.0, 1.8, 20.0), 80, 0.055, REGIONS[bi]["fly"], 9.0)


# ---- THE DROWNED GIANT: broken bones on the shores -----------------------------------------------------------------------------------------------------------------------

func _bones() -> void:
	var B := SwRegions.BONE_LO
	var BH := SwRegions.BONE_HI
	var shapes: Array[PlantBuild.Geo] = []
	var v := PlantBuild.Geo.new()      # a vertebra: a squat knob with two short spines
	v.merge(PlantBuild.blob(1.0, Vector3(0.5, 0.34, 0.42), 0.15, B, BH, 1.0, 10, 7))
	v.merge(PlantBuild.thorn(Vector3(0.0, 0.2, 0.0), Vector3(0.2, 1.0, 0.0), 0.55, 0.1, B, BH))
	v.merge(PlantBuild.thorn(Vector3(0.0, 0.0, 0.25), Vector3(0.0, 0.2, 1.0), 0.45, 0.09, B, BH))
	shapes.append(v)
	var rib := PackedVector3Array()      # a rib: an arc out of the mud and back in
	for k in 7:
		var u := k / 6.0
		rib.append(Vector3(lerpf(-1.4, 1.4, u), sin(u * PI) * 0.9 - 0.25, 0.25 * sin(u * PI * 0.5)))
	shapes.append(PlantBuild.tube(PlantBuild.curve(rib, 3), 0.11, 0.06, 6, B, BH, 0.1, 2.0))
	var lb := PlantBuild.tube(PackedVector3Array([Vector3(-0.9, 0.05, 0.0), Vector3(0.9, 0.12, 0.0)]), 0.11, 0.1, 7, B, BH, 0.05, 3.0)      # a long bone, knobbed at both ends
	lb.merge(PlantBuild.blob(1.0, Vector3(0.22, 0.18, 0.2), 0.1, B, BH, 4.0, 8, 6), Transform3D(Basis.IDENTITY, Vector3(-0.95, 0.06, 0.0)))
	lb.merge(PlantBuild.blob(1.0, Vector3(0.2, 0.17, 0.2), 0.1, B, BH, 5.0, 8, 6), Transform3D(Basis.IDENTITY, Vector3(0.95, 0.13, 0.0)))
	shapes.append(lb)
	var gi := _index("giant")
	var by: Array = [[], [], []]
	var tries := 0
	var n := 0
	while n < 90 and tries < 4000:
		tries += 1
		var p := _spot(gi, 1.0)
		if p == Vector3.INF or p.y < -0.45 or p.y > 0.55 or F.kept_out(p.x, p.z, 0.0) or G.trodden(p.x, p.z) > 0.15 or F.near_tree(p.x, p.z, 0.3):
			continue
		var s := rng.randf_range(0.7, 1.5)
		var tilt := Basis(Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized(), rng.randf_range(0.0, 0.25))
		(by[rng.randi() % 3] as Array).append(Transform3D(tilt * Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p - Vector3.UP * 0.12 * s))
		n += 1
	for i in 3:
		var xs: Array[Transform3D] = []
		xs.assign(by[i])
		if not xs.is_empty():
			F.instances(shapes[i].smooth().mesh(_bone), xs, F.tints(xs.size(), 0.1), true, 110.0, "BoneScatter")


# ---- THE DEEP MERE: violet lilies --------------------------------------------------------------------------------------------------------------------------------------------

func _lilies() -> void:
	var mi := _index("mere")
	var pads: Array[Transform3D] = []
	var flowers: Array[Transform3D] = []
	for c in 46:
		var ctr := _spot(mi, 0.75)
		if ctr == Vector3.INF or ctr.y > -0.4 or _on_pad_run(Vector2(ctr.x, ctr.z), 5.0):
			continue
		for k in rng.randi_range(4, 9):
			var px := ctr.x + rng.randf_range(-3.5, 3.5)
			var pz := ctr.z + rng.randf_range(-3.5, 3.5)
			if G.ground_y(px, pz) > -0.2 or _on_pad_run(Vector2(px, pz), 3.0):
				continue
			var s := rng.randf_range(0.5, 1.25)
			pads.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(px, SwGround.WATER_Y + 0.006, pz)))
			if rng.randf() < 0.3:
				var fs := rng.randf_range(0.9, 1.6)
				flowers.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * fs), Vector3(px + 0.15, SwGround.WATER_Y + 0.03, pz)))
				if rng.randf() < 0.15:
					F.glows.append([Vector3(px, 0.6, pz), PlantBuild.lin(SwFlora.VIOLET), 0.5])
	# (one MultiMesh each, not one per 40 m chunk: chunked they were 29 more draw calls looking across the Mere)
	F._instances_one(F._pad(0.6).mesh(F.m["pad"]), pads, F.tints(pads.size(), 0.2), false, 140.0).name = "MereLilyPads"
	F._instances_one(F._lily(SwFlora.VIOLET).mesh(F.m["lily"]), flowers, PackedColorArray(), false, 170.0).name = "MereLilies"


## near one of the sinking-pad crossings to the Heart (sw_regions.gd's PAD_RUNS: kept clear so the crossing reads)
static func _on_pad_run(p: Vector2, pad: float) -> bool:
	for r: Array in SwRegions.PAD_RUNS:
		if SwGround.seg_dist(p, r[0], r[1]) < pad:
			return true
	return false


# ---- THE CHORUS: young hollow reeds ------------------------------------------------------------------------------------------------------------------------------------------

## a young reed (sw_regions.gd's giants in little): jointed, a glowing ring at one joint, the top broken off ragged
func _young_reed(r: float, h: float, ring_col: int) -> Array:
	var prof := PackedVector2Array()
	var cols := PackedInt32Array()
	var joint := h / 3.2
	var y := -0.5
	while y < h:
		var at_joint := absf(fposmod(y, joint) - joint * 0.5) > joint * 0.42
		prof.append(Vector2(r * (1.12 if at_joint else 1.0), y))
		cols.append(0x2e3a30 if at_joint else 0x5a6e5e)
		y += 0.45      # (0.3 was 178k more triangles looking into the Chorus, shadows counted)
	prof.append(Vector2(r * 0.9, h))
	cols.append(0x7a8a72)
	var g := PlantBuild.lathe(prof, cols, 10, 0, 0.0, 0.04, h, false)
	var glow := PlantBuild.Geo.new()
	var ring := PackedVector3Array()
	var jy := joint * 2.0
	for k in 11:
		var a := TAU * k / 10.0
		ring.append(Vector3(cos(a), 0.0, sin(a)) * (r * 1.16) + Vector3.UP * jy)
	glow.merge(PlantBuild.tube(ring, 0.045, 0.045, 5, ring_col, SwFlora.CYAN, 0.0, 0.0, false))
	return [g, glow]


func _young_reeds() -> void:
	var protos: Array[ArrayMesh] = []
	var hs := [3.6, 5.4, 7.4]
	var rs := [0.26, 0.34, 0.42]
	for k in 3:
		var parts := _young_reed(rs[k], hs[k], SwFlora.MINT if k != 1 else 0x7affe0)
		protos.append(F.surfaces([[parts[0], _reed], [parts[1], F.m["cap"]]]))
	var ci := _index("chorus")
	var by: Array = [[], [], []]
	var placed: Array[Vector3] = []
	var tries := 0
	var clumps := 0
	while clumps < 34 and tries < 2000:
		tries += 1
		var c := _spot(ci, 0.95)
		if c == Vector3.INF or c.y < -0.9 or c.y > 0.45 or F.kept_out(c.x, c.z, 1.5) or G.trodden(c.x, c.z) > 0.05 or F.near_tree(c.x, c.z, 1.0):
			continue
		var far := true
		for q: Vector3 in placed:
			if Vector2(c.x - q.x, c.z - q.z).length() < 9.0:
				far = false
				break
		if not far:
			continue
		placed.append(c)
		clumps += 1
		for k in rng.randi_range(2, 5):
			var a := rng.randf() * TAU
			var p := Vector3(c.x + sin(a) * rng.randf_range(0.0, 2.6), 0.0, c.z + cos(a) * rng.randf_range(0.0, 2.6))
			p.y = G.ground_y(p.x, p.z)
			if F.kept_out(p.x, p.z, 0.5) or G.trodden(p.x, p.z) > 0.05:
				continue
			var pi := rng.randi() % 3
			var s := rng.randf_range(0.85, 1.2)
			var lean := Basis(Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized(), rng.randf_range(0.0, 0.07))
			(by[pi] as Array).append(Transform3D(lean * Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))
			lv.world.add({"kind": "disc", "cx": p.x, "cz": p.z, "r": float(rs[pi]) * s, "bottom": p.y - 1.5, "top": p.y + float(hs[pi]) * s, "tag": "wall"})
			if rng.randf() < 0.12:
				F.glows.append([p + Vector3.UP * float(hs[pi]) * s * 0.6, PlantBuild.lin(SwFlora.MINT), 0.35])
	for k in 3:
		var xs: Array[Transform3D] = []
		xs.assign(by[k])
		if not xs.is_empty():
			F._instances_one(protos[k], xs, PackedColorArray(), true, 150.0).name = "YoungReeds"      # (one each: chunked, three shapes of two surfaces were 66 more draw calls)


# ---- in the air --------------------------------------------------------------------------------------------------------------------------------------------------------------

## each region's fireflies in its own colour (the Barrens' are its spores: _pebbles)
func _flies() -> void:
	var spots := {"flats": [[Vector3(190.0, 1.6, -20.0), Vector3(40.0, 1.4, 40.0), 60]],
		"giant": [[Vector3(-150.0, 2.2, 290.0), Vector3(24.0, 2.2, 30.0), 70], [Vector3(-232.0, 2.2, 270.0), Vector3(20.0, 2.2, 40.0), 60]],
		"mere": [[Vector3(15.0, 1.6, 318.0), Vector3(40.0, 1.6, 40.0), 120]],
		"chorus": [[Vector3(195.0, 3.0, 292.0), Vector3(44.0, 3.0, 44.0), 130]]}
	for R: Dictionary in REGIONS:
		for s: Array in spots.get(R["id"], []):
			F.particles(Transform3D(Basis.IDENTITY, s[0]), s[1], int(s[2]), 0.07, R["fly"], 7.0)


# ---- every frame -------------------------------------------------------------------------------------------------------------------------------------------------------------

## the mist leans toward the region the camera is in
func update(dt: float) -> void:
	var post: PostFx = Game.view.post if Game.view != null else null
	var cam := get_viewport().get_camera_3d()
	if post == null or cam == null:
		return
	var p := cam.global_position
	var want := tint(p.x, p.z, "mist")
	_mist = _mist.lerp(want, 1.0 - exp(-MIST_EASE * dt))
	post.mist_mul = Vector3(pow(_mist.r, 2.2), pow(_mist.g, 2.2), pow(_mist.b, 2.2))      # (the mist is mixed in linear: the list is in screen colours)


func _exit_tree() -> void:
	if Game.view != null and Game.view.post != null:
		Game.view.post.mist_mul = Vector3.ONE
