class_name SwGround
extends RefCounted
## The swamp's floor and water (levels/swamp/swamp_level.gd). One height field, authored as a short list of features (islands, causeways, pools, the crash furrow) over a gentle noise floor
## that sits just under the water, baked once at load into a grid. ground_y() reads the grid. The grid becomes one vertex-coloured mesh (sw_ground.gdshader) and World's collider, and a
## float texture the water shader reads to know how deep it is. The water is one opaque sheet at WATER_Y (murky: you see the floor only where it breaks the surface) and `surf` answers
## the player's swim test: it is "water" wherever the floor is under the surface, and the player only swims where it is deep enough to fall into.
## Every feature is one line in a list below: move or remove it there and restart.

const WATER_Y := 0.0
const STEP := 1.0
const X0 := -330.0
const X1 := 330.0
const Z0 := -165.0
const Z1 := 490.0                # (2026-11-29: the swamp grew to Tabora's size, user: "the level needs to be far bigger". It was -130..130 x -140..200, and 130 before 2026-11-28)
const DEEP := -4.2                 # outside the play area the floor falls away to this

## Islands and hummocks: x, z, radius, top height, edge width. The top is flat-ish (the noise keeps a little of its roll).
const ISLANDS := [
	[8.0, -66.0, 7.0, 0.42, 4.0],       # the mud bank Prog is thrown onto
	[-14.0, -70.0, 6.0, 0.3, 3.0],
	[-42.0, 20.0, 16.0, 0.62, 6.0],     # the Lampmoth village
	[-30.0, 34.0, 7.0, 0.5, 4.0],
	[-57.0, 10.0, 6.0, 0.45, 4.0],
	[24.0, -34.0, 3.2, 0.32, 2.5],      # Knee grove: two hummocks with an ore each
	[33.0, -26.0, 3.6, 0.36, 2.5],
	[20.0, -22.0, 2.4, 0.18, 2.0],
	[-58.0, -40.0, 13.0, 0.14, 5.0],    # Glowhollow: a damp floor just over the water
	[-70.0, -32.0, 5.0, 0.55, 4.0],
	[-48.0, -52.0, 6.0, 0.6, 4.0],
	[-66.0, -54.0, 5.0, 0.7, 4.0],
	[46.0, 38.0, 13.0, 0.82, 5.0],      # the Old Stones
	[30.0, 14.0, 5.0, 0.4, 4.0],
	[-10.0, 74.0, 6.0, 0.9, 4.0],       # the lookout over the open water to the north
	[14.0, -8.0, 6.0, 0.36, 4.0],
	[-18.0, 8.0, 4.5, 0.32, 3.0],
	[55.0, -30.0, 6.0, 0.4, 4.0],
	# ---- 2026-11-28: the rest of the swamp ----
	[66.0, 60.0, 13.0, 0.55, 5.0],    # the Bowlfish village
	[24.0, 102.0, 12.0, 0.5, 5.0],    # the spit the ship came down on
	[4.0, 6.0, 7.0, 0.3, 4.0],        # the Reedbeds: three ore in the reeds between the village and the Old Stones
	[20.0, 54.0, 2.4, 0.3, 1.6],      # the Drowned grove: two hummocks out in the pool, an ore on each
	[29.0, 63.0, 2.6, 0.32, 1.6],
	[60.0, 92.0, 10.0, 0.16, 4.0],    # the Glowmere: the second extra-glowy floor (Blisterbloats)
	[78.0, -44.0, 6.0, 0.4, 4.0],     # the east fen
	[-6.0, 104.0, 8.0, 0.5, 4.0],     # Mother's bank: her front leg lies on it
	[-20.0, 92.0, 5.0, 0.4, 3.0],
	[78.0, 80.0, 5.0, 0.45, 4.0],
	[-70.0, 40.0, 4.0, 0.4, 3.0],
	[40.0, 130.0, 6.0, 0.4, 4.0],
	# ---- 2026-11-29: the swamp at Tabora's size. Five regions round the old swamp, each a crystal field with its own landmark (sw_regions.gd) ----
	# THE ANTLER FLATS (east): a broad mud plain just over the water, where something enormous sheds its antlers
	[175.0, -30.0, 46.0, 0.12, 14.0],
	[236.0, 8.0, 34.0, 0.12, 12.0],
	[200.0, 46.0, 30.0, 0.14, 10.0],
	[228.0, -78.0, 26.0, 0.12, 10.0],
	[158.0, -62.0, 9.0, 0.42, 4.0],   # the antlers' footings
	[228.0, 24.0, 8.0, 0.42, 4.0],
	[182.0, 56.0, 8.0, 0.42, 4.0],
	# THE PUFFBALL BARRENS (west): hummocky dry ground where the giant puffballs grow
	[-170.0, -40.0, 30.0, 0.7, 10.0],
	[-214.0, -8.0, 26.0, 0.9, 10.0],
	[-200.0, -78.0, 22.0, 0.6, 8.0],
	[-150.0, 12.0, 18.0, 0.55, 8.0],
	[-246.0, -52.0, 18.0, 0.8, 8.0],
	# THE DROWNED GIANT (north-west): the shores round the lake its bones lie in
	[-128.0, 248.0, 14.0, 0.5, 6.0],
	[-242.0, 332.0, 14.0, 0.5, 6.0],
	[-146.0, 336.0, 12.0, 0.45, 5.0],
	[-238.0, 228.0, 12.0, 0.4, 5.0],
	# THE CHORUS (north-east): the stand of giant hollow reeds
	[195.0, 285.0, 40.0, 0.5, 12.0],
	[232.0, 352.0, 22.0, 0.5, 8.0],
	[160.0, 228.0, 18.0, 0.45, 8.0],
	# the in-between: lone hummocks with a deposit or two
	[122.0, 122.0, 7.0, 0.45, 4.0],
	[-118.0, 112.0, 7.0, 0.45, 4.0],
	[-104.0, -98.0, 7.0, 0.45, 4.0],
	[112.0, -100.0, 7.0, 0.45, 4.0],
	[-262.0, 152.0, 8.0, 0.45, 4.0],
	[262.0, 150.0, 8.0, 0.45, 4.0],
	[-92.0, 420.0, 8.0, 0.45, 4.0],
	[112.0, 428.0, 8.0, 0.45, 4.0],
]
## Islands raised after the pools are dug (an island inside a lake): same columns as ISLANDS
const LATE_ISLANDS := [
	[15.0, 318.0, 13.0, 0.62, 5.0],     # the Heart: the island in the middle of the Deep Mere
	[-48.0, 352.0, 6.0, 0.4, 3.5],      # the mere's west and east rocks
	[80.0, 282.0, 6.0, 0.4, 3.5],
	[-188.0, 247.0, 6.0, 0.42, 3.0],    # the bar the giant's front leg came down on (its way up, sw_regions.gd)
	[-185.0, 284.0, 5.0, 0.35, 2.5],    # the bar inside its ribs
]
## The Crystal-backs' lairs (2026-11-30: the serpent took the Briar Dervish's place, and its pools the eight bramble rings' islands): x, z, the pool's radius, its bank's.
## A ragged bank of dry ground round a deep round pool: the pool is the serpent's (enemies/crystalback.gd), the bank and the trees on it are where you fight it from (sw_fights.gd).
const LAIRS := [
	[-8.0, 52.0, 12.0, 22.0],         # between the village and the lookout (the Bramble Ring)
	[74.0, 20.0, 10.0, 19.0],         # east
	[54.0, 112.0, 10.0, 19.0],        # north, past the ship
	[-62.0, 68.0, 10.0, 19.0],        # west
	[-46.0, -80.0, 9.5, 18.0],        # south, by the crash
	[226.0, -66.0, 11.0, 20.0],       # the Antler Flats
	[-238.0, 34.0, 10.5, 19.0],       # the Puffball Barrens
	[240.0, 398.0, 11.0, 20.0],       # the Chorus
]
const LAIR_DEEP := 3.6
const LAIR_EDGE := 4.5               # (the pool is flat-bottomed and deep this far inside its radius: where the serpent swims)

## Causeways: raised mud paths (half width, height) through the shallows, so the main routes are dry. Each is a polyline.
const CAUSEWAYS := [
	[3.2, 0.34, [[6.0, -62.0], [-4.0, -44.0], [-18.0, -24.0], [-30.0, -6.0], [-38.0, 8.0]]],       # crash -> village
	[2.6, 0.3, [[6.0, -62.0], [16.0, -46.0], [24.0, -34.0]]],                                         # crash -> Knee grove
	[2.6, 0.3, [[-18.0, -24.0], [-36.0, -32.0], [-52.0, -38.0]]],                                     # -> Glowhollow
	[2.8, 0.32, [[33.0, -26.0], [40.0, -10.0], [44.0, 10.0], [46.0, 28.0]]],                         # Knee grove -> Old Stones
	[2.6, 0.3, [[-28.0, 26.0], [-14.0, 34.0], [-8.0, 42.0]]],                                         # village -> Bramble Ring
	[2.4, 0.28, [[-26.0, 22.0], [-4.0, 18.0], [14.0, 22.0], [30.0, 30.0], [36.0, 36.0]]],            # village -> Old Stones
	[2.2, 0.28, [[-4.0, 62.0], [-8.0, 70.0]]],                                                         # Bramble Ring -> lookout
	[2.4, 0.3, [[40.0, -10.0], [48.0, -12.0]]],                                                       # -> the lily pool's shore
	# ---- 2026-11-28 ----
	[2.8, 0.32, [[52.0, 46.0], [60.0, 52.0]]],                                                         # Old Stones -> the Bowlfish
	[2.6, 0.3, [[64.0, 72.0], [62.0, 84.0]]],                                                          # the Bowlfish -> the Glowmere
	[2.8, 0.32, [[56.0, 98.0], [44.0, 102.0], [34.0, 102.0]]],                                         # the Glowmere -> the ship
	[2.6, 0.3, [[-11.0, 80.0], [-14.0, 88.0], [-10.0, 98.0]]],                                         # the lookout -> Mother's bank
	[2.6, 0.3, [[13.0, 103.0], [2.0, 104.0]]],                                                         # the ship -> Mother's bank
	[2.4, 0.28, [[34.0, 108.0], [44.0, 111.0]]],                                                       # the ship -> the north bramble
	[2.4, 0.28, [[-46.0, 32.0], [-56.0, 58.0]]],                                                       # the village -> the west bramble
	[2.4, 0.28, [[-16.0, -72.0], [-37.0, -78.0]]],                                                     # the crash -> the south bramble
	[2.4, 0.28, [[38.0, -34.0], [56.0, -40.0], [73.0, -43.0]]],                                        # Knee grove -> the east fen
	[2.4, 0.28, [[44.0, 12.0], [64.0, 18.0]]],                                                         # -> the east bramble
	# ---- 2026-11-29: out to the new regions ----
	[2.8, 0.32, [[86.0, 24.0], [110.0, 14.0], [135.0, -4.0], [152.0, -20.0]]],                       # the east bramble -> the Antler Flats
	[2.4, 0.28, [[84.0, -46.0], [112.0, -50.0], [116.0, -90.0]]],                                     # the east fen -> the south-east hummock
	[2.4, 0.28, [[112.0, -50.0], [148.0, -58.0]]],                                                    # -> the first antler
	[2.8, 0.32, [[-60.0, 14.0], [-90.0, 6.0], [-124.0, -8.0], [-146.0, -22.0]]],                     # the village -> the Puffball Barrens
	[2.4, 0.28, [[-72.0, -46.0], [-100.0, -54.0], [-130.0, -62.0]]],                                  # the Glowhollow -> the barrens
	[2.4, 0.28, [[-60.0, -80.0], [-100.0, -96.0]]],                                                   # the south bramble -> the south-west hummock
	[2.8, 0.32, [[-70.0, 80.0], [-92.0, 128.0], [-112.0, 186.0], [-126.0, 236.0]]],                  # the west bramble -> the Drowned Giant
	[2.4, 0.28, [[-92.0, 128.0], [-112.0, 114.0]]],                                                   # -> the west hummock
	[2.8, 0.32, [[30.0, 114.0], [36.0, 150.0], [30.0, 196.0], [22.0, 238.0]]],                       # the ship -> the Deep Mere's south shore
	[2.8, 0.32, [[70.0, 104.0], [96.0, 150.0], [126.0, 198.0], [150.0, 224.0]]],                     # the Glowmere -> the Chorus
	[2.4, 0.28, [[96.0, 150.0], [118.0, 126.0]]],                                                     # -> the east hummock
	[2.4, 0.28, [[-130.0, 260.0], [-96.0, 280.0], [-62.0, 290.0]]],                                   # the Drowned Giant -> the Deep Mere's west shore
	[2.4, 0.28, [[92.0, 282.0], [124.0, 284.0], [158.0, 280.0]]],                                     # the Deep Mere's east shore -> the Chorus
	[2.4, 0.28, [[-200.0, 52.0], [-236.0, 100.0], [-258.0, 146.0], [-246.0, 218.0]]],               # the barrens -> the far west -> the giant's south shore
	[2.4, 0.28, [[240.0, 58.0], [256.0, 104.0], [262.0, 146.0], [244.0, 230.0]]],                    # the flats -> the far east -> the Chorus
	[2.4, 0.28, [[-30.0, 392.0], [-88.0, 414.0]]],                                                    # north of the mere: the far hummocks
	[2.4, 0.28, [[60.0, 392.0], [108.0, 424.0]]],
]
## Pools: x, z, radius, depth below the water, edge. Deep enough to swim in.
const POOLS := [
	[61.0, -6.0, 13.0, 3.2, 5.0],       # the lily pool under the hollow cypress
	[-22.0, -50.0, 6.0, 2.4, 4.0],
	[8.0, 30.0, 7.0, 2.2, 4.0],
	[-52.0, 44.0, 8.0, 2.6, 5.0],
	[24.0, 58.0, 9.0, 2.8, 5.0],      # (the Drowned grove)
	[57.0, 73.0, 6.0, 2.4, 4.0],      # the Bowlfish's topping-up pool (2026-11-28)
	[-34.0, 122.0, 20.0, 1.7, 7.0],   # the water Mother lies in: shallow enough for her belly to rest on the floor
	[-70.0, 100.0, 8.0, 2.6, 5.0],
	# ---- 2026-11-29 ----
	[15.0, 318.0, 70.0, 3.2, 12.0],   # THE DEEP MERE: the big water north of the old swamp (the Heart is an island in its middle: LATE_ISLANDS)
	[-185.0, 286.0, 46.0, 2.8, 10.0], # the lake the Drowned Giant lies in
	[150.0, 20.0, 14.0, 2.4, 6.0],    # a tarn on the Antler Flats
	[256.0, -36.0, 12.0, 2.2, 5.0],
	[-180.0, 32.0, 10.0, 2.2, 5.0],   # between the puffballs
	[-130.0, -72.0, 9.0, 2.0, 4.0],
	[216.0, 250.0, 12.0, 2.6, 5.0],   # the Chorus's channels (fallen reeds bridge them)
	[168.0, 322.0, 14.0, 2.6, 6.0],
	[122.0, 150.0, 9.0, 2.4, 4.0],    # the in-between
	[-150.0, 150.0, 10.0, 2.4, 5.0],
	[-60.0, 200.0, 9.0, 2.2, 4.0],
	[200.0, 120.0, 11.0, 2.4, 5.0],
	[-230.0, 190.0, 9.0, 2.2, 4.0],
]
## The play area: a rounded box. Past it the floor drops to DEEP under a wall of trees.
const PLAY_X := 290.0           # (2026-11-29: 580 x 575 m, Ratchet & Clank 2's Tabora is about 600 x 560 of open desert. The old swamp, 172 x 248 m, is now its heart)
const PLAY_ZS := -125.0
const PLAY_ZN := 450.0
const PLAY_ROUND := 70.0
## The train's furrow: from where it hit the water to where it stopped against the cypress.
const FURROW_A := Vector2(1.0, -96.0)
const FURROW_B := Vector2(-3.0, -58.0)

var world: World
var nx := 0
var nz := 0
var h := PackedFloat32Array()      # the floor, row by row (z), STEP apart
var tr := PackedFloat32Array()     # how trodden each point is (trodden()): baked with the floor (2026-11-29: working it out per point from every causeway was 2 s of the load at this size)
var tex: ImageTexture              # the same as a float texture, for the water
var surf := Surf.new()
var _n1 := FastNoiseLite.new()
var _n2 := FastNoiseLite.new()
var _n3 := FastNoiseLite.new()      # the broad mudbanks and channels outside the old swamp (2026-11-29)


## World.water: the water's height wherever the floor is under it
class Surf:
	extends RefCounted
	var level := WATER_Y
	var g: SwGround
	func at(x: float, z: float) -> Variant:
		if g != null and g.ground_y(x, z) < level - 0.05:
			return level
		return null


func _init(w: World) -> void:
	world = w
	surf.g = self
	_n1.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_n1.frequency = 0.028
	_n1.fractal_octaves = 3
	_n1.seed = 41
	_n2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_n2.frequency = 0.11
	_n2.fractal_octaves = 2
	_n2.seed = 77
	_n3.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_n3.frequency = 0.011
	_n3.fractal_octaves = 3
	_n3.seed = 913


## 0 inside the play area, rising to 1 a few metres past its edge
static func outside(x: float, z: float) -> float:
	var cz := (PLAY_ZS + PLAY_ZN) * 0.5
	var hz := (PLAY_ZN - PLAY_ZS) * 0.5
	var qx := absf(x) - (PLAY_X - PLAY_ROUND)
	var qz := absf(z - cz) - (hz - PLAY_ROUND)
	var d := Vector2(maxf(qx, 0.0), maxf(qz, 0.0)).length() + minf(maxf(qx, qz), 0.0) - PLAY_ROUND
	return smoothstep(-4.0, 10.0, d)


static func seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Bake the grid: the noise floor, then each feature over its own box only
func bake() -> void:
	nx = int(round((X1 - X0) / STEP)) + 1
	nz = int(round((Z1 - Z0) / STEP)) + 1
	h.resize(nx * nz)
	for iz in nz:
		var z := Z0 + iz * STEP
		for ix in nx:
			var x := X0 + ix * STEP
			var base := -0.42 + 0.22 * _n1.get_noise_2d(x, z) + 0.09 * _n2.get_noise_2d(x, z)
			var wild := smoothstep(0.0, 40.0, _past_core(x, z))      # (0 in the old swamp, which keeps its floor exactly)
			if wild > 0.0:
				base += wild * (0.14 + 1.0 * _n3.get_noise_2d(x, z))
			h[iz * nx + ix] = lerpf(base, DEEP, outside(x, z))
	for c: Array in CAUSEWAYS:
		var hw: float = c[0]
		var top: float = c[1]
		var pts: Array = c[2]
		for i in pts.size() - 1:
			var a := Vector2(pts[i][0], pts[i][1])
			var b := Vector2(pts[i + 1][0], pts[i + 1][1])
			_raise_box(minf(a.x, b.x) - hw - 4.0, maxf(a.x, b.x) + hw + 4.0, minf(a.y, b.y) - hw - 4.0, maxf(a.y, b.y) + hw + 4.0, func(p: Vector2) -> float:
				return 1.0 - smoothstep(hw * 0.55, hw + 3.0, seg_dist(p, a, b)), top)
	for d: Array in ISLANDS + _lair_banks():
		var c := Vector2(d[0], d[1])
		var r: float = d[2]
		var e: float = d[4]
		var wob := 0.22 if r >= 18.0 else 0.0      # (the big new ones get a ragged shore; the old swamp's all stay round)
		_raise_box(c.x - r * (1.0 + wob) - e, c.x + r * (1.0 + wob) + e, c.y - r * (1.0 + wob) - e, c.y + r * (1.0 + wob) + e, func(p: Vector2) -> float:
			return 1.0 - smoothstep(r - e * 0.35, r + e, _wobbled(p, c, r, wob)), d[3])
	for d: Array in POOLS + _lair_pools():
		var c := Vector2(d[0], d[1])
		var r: float = d[2]
		var e: float = d[4]
		var bottom: float = WATER_Y - float(d[3])
		var wob := 0.16 if r >= 40.0 else (float(d[5]) if d.size() > 5 else 0.0)
		_box(c.x - r * (1.0 + wob) - e, c.x + r * (1.0 + wob) + e, c.y - r * (1.0 + wob) - e, c.y + r * (1.0 + wob) + e, func(p: Vector2, y: float) -> float:
			var w := 1.0 - smoothstep(r - e, r + e * 0.4, _wobbled(p, c, r, wob))
			return minf(y, lerpf(y, bottom + 0.25 * _n2.get_noise_2d(p.x * 2.0, p.y * 2.0), w)))
	for d: Array in LATE_ISLANDS:
		var c := Vector2(d[0], d[1])
		var r: float = d[2]
		var e: float = d[4]
		_raise_box(c.x - r - e, c.x + r + e, c.y - r - e, c.y + r + e, func(p: Vector2) -> float:
			return 1.0 - smoothstep(r - e * 0.35, r + e, p.distance_to(c)), d[3])
	# the furrow: a gouge with mud thrown up either side, deepest where it first hit
	_box(minf(FURROW_A.x, FURROW_B.x) - 8.0, maxf(FURROW_A.x, FURROW_B.x) + 8.0, FURROW_A.y - 4.0, FURROW_B.y + 3.0, func(p: Vector2, y: float) -> float:
		var d := seg_dist(p, FURROW_A, FURROW_B)
		var along := clampf((p.y - FURROW_A.y) / (FURROW_B.y - FURROW_A.y), 0.0, 1.0)
		var gouge := (1.0 - smoothstep(0.8, 2.6, d)) * lerpf(0.55, 0.25, along)
		var ridge := exp(-pow((d - 3.4) / 1.1, 2.0)) * lerpf(0.75, 0.45, along) * (0.8 + 0.4 * _n2.get_noise_2d(p.x * 3.0, p.y * 3.0))
		return y - gouge + ridge)
	_bake_trodden()
	_texture()


## the lairs' banks as islands, and their pools (a little ragged) as pools
static func _lair_banks() -> Array:
	var out: Array = []
	for l: Array in LAIRS:
		out.append([l[0], l[1], l[3], 0.42, 6.0])
	return out


static func _lair_pools() -> Array:
	var out: Array = []
	for l: Array in LAIRS:
		out.append([l[0], l[1], l[2], LAIR_DEEP, LAIR_EDGE, 0.1])
	return out


## how worn each point is: a causeway's middle, the furrow (a box round each piece of path, as the floor's features are)
func _bake_trodden() -> void:
	tr.resize(nx * nz)
	tr.fill(0.0)
	for c: Array in CAUSEWAYS:
		var hw: float = c[0]
		var pts: Array = c[2]
		for i in pts.size() - 1:
			var a := Vector2(pts[i][0], pts[i][1])
			var b := Vector2(pts[i + 1][0], pts[i + 1][1])
			_mark(minf(a.x, b.x) - hw, maxf(a.x, b.x) + hw, minf(a.y, b.y) - hw, maxf(a.y, b.y) + hw, func(p: Vector2) -> float:
				var d := seg_dist(p, a, b)
				if d >= hw:
					return 0.0
				return (1.0 - smoothstep(hw * 0.25, hw * 0.9, d)) * (0.55 + 0.45 * _n2.get_noise_2d(p.x * 3.1, p.y * 3.1)))
	_mark(minf(FURROW_A.x, FURROW_B.x) - 6.0, maxf(FURROW_A.x, FURROW_B.x) + 6.0, FURROW_A.y - 6.0, FURROW_B.y + 6.0, func(p: Vector2) -> float:
		return 1.0 - smoothstep(2.5, 5.5, seg_dist(p, FURROW_A, FURROW_B)))


func _mark(x0: float, x1: float, z0: float, z1: float, f: Callable) -> void:
	var i0 := clampi(int(floor((x0 - X0) / STEP)), 0, nx - 1)
	var i1 := clampi(int(ceil((x1 - X0) / STEP)), 0, nx - 1)
	var j0 := clampi(int(floor((z0 - Z0) / STEP)), 0, nz - 1)
	var j1 := clampi(int(ceil((z1 - Z0) / STEP)), 0, nz - 1)
	for j in range(j0, j1 + 1):
		var z := Z0 + j * STEP
		for i in range(i0, i1 + 1):
			var k := j * nx + i
			tr[k] = maxf(tr[k], f.call(Vector2(X0 + i * STEP, z)))


## how far past the old swamp's play area (172 x 248 m, 2026-11-28) a point is: 0 inside it
static func _past_core(x: float, z: float) -> float:
	return Vector2(maxf(absf(x) - 86.0, 0.0), maxf(maxf(-98.0 - z, z - 150.0), 0.0)).length()


## the distance from c, stretched round the circle by a slow wave so a big shore is not a perfect ring (wob: how much)
func _wobbled(p: Vector2, c: Vector2, r: float, wob: float) -> float:
	var d := p.distance_to(c)
	if wob <= 0.0:
		return d
	var a := (p - c).angle()
	var k := 1.0 + wob * (0.6 * sin(a * 3.0 + c.x * 0.1) + 0.4 * _n3.get_noise_2d(c.x + cos(a) * 60.0, c.y + sin(a) * 60.0))
	return d / k


## raise the floor inside a box towards `top` by weight(p) (never lowers it)
func _raise_box(x0: float, x1: float, z0: float, z1: float, weight: Callable, top: float) -> void:
	_box(x0, x1, z0, z1, func(p: Vector2, y: float) -> float:
		var w: float = weight.call(p)
		if w <= 0.0:
			return y
		var t := top + 0.07 * _n2.get_noise_2d(p.x * 1.7, p.y * 1.7)
		return maxf(y, lerpf(y, t, w)))


func _box(x0: float, x1: float, z0: float, z1: float, f: Callable) -> void:
	var i0 := clampi(int(floor((x0 - X0) / STEP)), 0, nx - 1)
	var i1 := clampi(int(ceil((x1 - X0) / STEP)), 0, nx - 1)
	var j0 := clampi(int(floor((z0 - Z0) / STEP)), 0, nz - 1)
	var j1 := clampi(int(ceil((z1 - Z0) / STEP)), 0, nz - 1)
	for j in range(j0, j1 + 1):
		var z := Z0 + j * STEP
		for i in range(i0, i1 + 1):
			var k := j * nx + i
			h[k] = f.call(Vector2(X0 + i * STEP, z), h[k])


func _texture() -> void:
	var img := Image.create_from_data(nx, nz, false, Image.FORMAT_RF, h.to_byte_array())      # (the floor's own bytes: set_pixel per point was a third of a second at this size)
	tex = ImageTexture.create_from_image(img)


## where the water shader finds the floor: x0, z0, 1 / width, 1 / depth (texel centres line up with the grid's points)
func tex_rect() -> Vector4:
	var w := (nx - 1) * STEP
	var d := (nz - 1) * STEP
	return Vector4(X0 - STEP * 0.5, Z0 - STEP * 0.5, 1.0 / (w + STEP), 1.0 / (d + STEP))


func ground_y(x: float, z: float) -> float:
	var fx := clampf((x - X0) / STEP, 0.0, nx - 1.001)
	var fz := clampf((z - Z0) / STEP, 0.0, nz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var k := j * nx + i
	var a := h[k]
	var b := h[k + 1]
	var c := h[k + nx]
	var d := h[k + nx + 1]
	# the same split the mesh uses (a-b-d / a-d-c), so a foot lands on the drawn floor
	if u >= v:
		return a + (b - a) * u + (d - b) * v
	return a + (d - c) * u + (c - a) * v


func normal_at(x: float, z: float) -> Vector3:
	var e := 0.6
	return Vector3(ground_y(x - e, z) - ground_y(x + e, z), 2.0 * e, ground_y(x, z - e) - ground_y(x, z + e)).normalized()


## The floor's mesh and collider. Colour: r = wet (at or under the waterline), g = moss, b = trodden mud (paths and the furrow), a = glow-moss specks.
## The mesh is cut into TILE x TILE metre tiles so what is off screen is culled in pieces; the collider is one height field (World.add_heightmap).
const TILE := 64
func build(parent: Node3D, mat: Material) -> void:
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var col := PackedColorArray()
	pos.resize(nx * nz)
	nor.resize(nx * nz)
	col.resize(nx * nz)
	for j in nz:
		var z := Z0 + j * STEP
		for i in nx:
			var x := X0 + i * STEP
			var k := j * nx + i
			var y := h[k]
			pos[k] = Vector3(x, y, z)
			var hl := h[k - 1] if i > 0 else y
			var hr := h[k + 1] if i < nx - 1 else y
			var hd := h[k - nx] if j > 0 else y
			var hu := h[k + nx] if j < nz - 1 else y
			nor[k] = Vector3(hl - hr, 2.0 * STEP, hd - hu).normalized()
			if y < -1.2:      # (under deep water nobody sees the floor's colour: the noise is spent on what shows)
				col[k] = Color(1.0, 0.0, 0.0, 0.0)
				continue
			var wet := 1.0 - smoothstep(-0.05, 0.22, y - WATER_Y)
			var moss := clampf(0.55 + 0.7 * _n1.get_noise_2d(x * 2.3, z * 2.3), 0.0, 1.0) * smoothstep(0.0, 0.3, y)
			var trod := tr[k]
			var spec := smoothstep(0.35, 0.75, _n2.get_noise_2d(x * 1.9 + 300.0, z * 1.9)) * smoothstep(0.05, 0.35, y) * (1.0 - trod)
			col[k] = Color(wet, moss, trod, spec)
	world.add_heightmap(h, nx, nz, X0, Z0, "floor")
	world.add({"kind": "box", "cx": (X0 + X1) * 0.5, "cz": (Z0 + Z1) * 0.5, "hx": (X1 - X0) * 0.5, "hz": (Z1 - Z0) * 0.5, "bottom": DEEP - 6.0, "top": DEEP - 2.0, "tag": "floor"})      # (a net under it all)
	var idx_cache: Dictionary = {}      # "w,d" -> the index list of a tile that size (every full tile shares one)
	var tj := 0
	while tj < nz - 1:
		var j1 := mini(tj + TILE, nz - 1)
		var ti := 0
		while ti < nx - 1:
			var i1 := mini(ti + TILE, nx - 1)
			var w := i1 - ti + 1
			var d := j1 - tj + 1
			var tp := PackedVector3Array()
			var tn := PackedVector3Array()
			var tc := PackedColorArray()
			var lo := INF
			var hi := -INF
			for j in range(tj, j1 + 1):
				var r0 := j * nx + ti
				tp.append_array(pos.slice(r0, r0 + w))
				tn.append_array(nor.slice(r0, r0 + w))
				tc.append_array(col.slice(r0, r0 + w))
			for k in range(0, tp.size(), 7):
				lo = minf(lo, tp[k].y)
				hi = maxf(hi, tp[k].y)
			if hi < DEEP + 0.3:      # all of it under the deep water past the edge: nobody sees it
				ti = i1
				continue
			var key := "%d,%d" % [w, d]
			if not idx_cache.has(key):
				var idx := PackedInt32Array()
				idx.resize((w - 1) * (d - 1) * 6)
				var t := 0
				for j in d - 1:
					for i in w - 1:
						var a := j * w + i
						# front faces are clockwise seen from above: a-b-d, a-d-c (the split ground_y() uses)
						idx[t] = a
						idx[t + 1] = a + 1
						idx[t + 2] = a + w + 1
						idx[t + 3] = a
						idx[t + 4] = a + w + 1
						idx[t + 5] = a + w
						t += 6
				idx_cache[key] = idx
			var arr: Array = []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = tp
			arr[Mesh.ARRAY_NORMAL] = tn
			arr[Mesh.ARRAY_COLOR] = tc
			arr[Mesh.ARRAY_INDEX] = idx_cache[key]
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.surface_set_material(0, mat)
			var mi := MeshInstance3D.new()
			mi.name = "Ground"
			mi.mesh = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mi)
			ti = i1
		tj = j1


## how worn a point is: on a causeway's middle or in the furrow (baked: _bake_trodden)
func trodden(x: float, z: float) -> float:
	var i := clampi(int(round((x - X0) / STEP)), 0, nx - 1)
	var j := clampi(int(round((z - Z0) / STEP)), 0, nz - 1)
	return tr[j * nx + i]


## The water: one sheet far past the edge in every direction (fog swallows its end)
func water(parent: Node3D, mat: Material) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400.0, 1400.0)
	pm.subdivide_width = 8
	pm.subdivide_depth = 8
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = pm
	mi.material_override = mat
	mi.position = Vector3(0.0, WATER_Y, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
