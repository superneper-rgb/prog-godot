class_name DhGround
extends RefCounted
## THE DOZING HILLS' ground (levels/dozing_hills/dh_level.gd): the valley on the sleeping giant's back, modelled the way the PS1 Spyro games modelled theirs:
## a few thousand big polygons, flat tops that end in a crisp lip, near-vertical walls, one surface to a polygon, and all the light painted into the vertex colours.
## (2026-11-30, the user's verdict on the audit: the smoothed 1 m height grid read as modern terrain, so the land is rebuilt as chunky low-poly on the same layout.)
## Authored as ZONES, south to north (+Z is the way on). A zone is a polygon with its own height; where two zones meet at different heights a wall is built between them.
##   the tail meadow   Z_PLATEAU, 6 m up, where Tommy starts looking north over everything; a stone-sided ramp (Z_RAMP) down its north end
##   the east shelf    Z_SHELF, a ledge on the east cliff you can only glide to from the meadow (the first secret)
##   the bowl          Z_BASE: the west knoll and its spring, the stream (a sand bed), the elder's rise
##   the ravine        Z_RAVINE, 10 m deep with the river in it; the breathing knolls stand in it (dh_knolls.gd); its west end slopes back up to the bowl
##   the far bank      Z_LEDGE and three terraces (Z_T1, Z_T2, Z_LOOKOUT) with a stone stair (Z_STAIR) up them; the first long glide goes from the lookout's lip
##   the lake          Z_BASE again: a basin with the tower island (Z_ISLAND) in it; the north shore is the meadow the thief crosses
##   the fur-hills     Z_HILL: cliffs wall the valley on both sides (solid continuous masses: the originals drew no fog, so the world hides its own distance)
## How it is built (bake): a loose 4 m grid (jittered, so nothing sits on a lattice) is cut by the zone polygons and by the surface overlays (the paths, the
## stream); every piece is one zone and one surface, so surfaces change on polygon edges, never across one. The pieces are drawn and collided as the same triangles.
## The light is painted per vertex (_paint_top, _paint_wall): warm where the low sun reaches, the sky's violet where a cliff or a tree shades it (real cast shadows,
## marched over a height raster), dark at the foot of every wall, bright on every lip. dh_ground.gdshader multiplies the soft point-sampled tiles by it.

const X0 := -100.0
const X1 := 100.0
const Z0 := -130.0
const Z1 := 202.0
const CELL := 4.0
const PLATEAU_Y := 6.0
const LEDGE_Y := 6.0
const RAVINE_Y := -10.0
const RIVER_Y := -8.4            # the river in the ravine
const LAKE_Y := -2.0             # the lake
const STREAM_Y := -0.32          # the stream across the bowl (shallow: a wade)
const LOOKOUT_Y := 10.5
const SHELF_Y := 4.6
const ISLAND := Vector2(-4.0, 96.0)
const ISLAND_Y := 3.0
const FALL_Y := -24.0
## the north (2026-12-01, the rest of the level past the slice): the ring knoll on the west of the north meadow (a mesa you reach up the breathing standing stones),
## the hamlet's terrace on the east with a ramp up its south-west corner, and the chin plaza under the giant's face where the last fight is
const MOUND_Y := 8.0
const MOUND_C := Vector2(-40.0, 146.0)
const HAMLET_Y := 4.2
const HRAMP_Z := Vector2(127.5, 136.0)      # the hamlet ramp's foot and head
const CHIN_Y := 2.4
## the stream's course across the bowl (from the spring at the west knoll's foot to the ravine's lip, where it falls)
const STREAM: Array[Vector2] = [Vector2(-30.0, -7.0), Vector2(-17.0, -11.0), Vector2(-4.0, -8.0), Vector2(9.0, -3.0), Vector2(17.0, 3.0), Vector2(19.0, 7.5)]
## the worn path: spawn, down the ramp, round the bowl, to the ravine's lip
const PATH: Array[Vector2] = [Vector2(0.0, -80.0), Vector2(0.0, -60.0), Vector2(0.0, -44.0), Vector2(0.0, -30.0), Vector2(-6.0, -20.0), Vector2(-3.0, -12.0),
	Vector2(2.0, -2.0), Vector2(0.0, 4.0)]
const PATH2: Array[Vector2] = [Vector2(-3.0, -20.0), Vector2(-14.0, -26.0), Vector2(-26.0, -30.0), Vector2(-36.0, -20.0), Vector2(-34.0, -8.0)]      # round the west knoll
const PATH3: Array[Vector2] = [Vector2(2.0, -24.0), Vector2(12.0, -27.0), Vector2(20.0, -29.0)]      # to the elder's tower
const PATH4: Array[Vector2] = [Vector2(0.0, 41.0), Vector2(4.0, 44.0), Vector2(2.0, 49.0), Vector2(-2.0, 52.0), Vector2(0.0, 58.0)]      # up the terraces
const PATH5: Array[Vector2] = [Vector2(-2.0, 126.0), Vector2(1.0, 136.0), Vector2(-1.0, 150.0), Vector2(0.0, 164.0)]      # the north shore to the giant's chin
const PATH6: Array[Vector2] = [Vector2(1.0, 131.0), Vector2(12.0, 129.5), Vector2(22.5, 129.0), Vector2(22.5, 136.5), Vector2(28.0, 137.5)]      # up the hamlet's ramp to the bell-keeper's door
## the valley's walls: x of the west and east cliff at each z (piecewise linear)
const WALL_Z: Array[float] = [-130.0, -104.0, -92.0, -40.0, 0.0, 34.0, 39.0, 62.0, 70.0, 124.0, 160.0, 200.0]
const WALL_W: Array[float] = [-24.0, -26.0, -34.0, -46.0, -46.0, -42.0, -15.0, -15.0, -58.0, -60.0, -54.0, -60.0]
const WALL_E: Array[float] = [24.0, 26.0, 34.0, 46.0, 46.0, 47.0, 32.0, 32.0, 62.0, 64.0, 58.0, 60.0]

## The zones. The order is also who wins where two overlap, and whose height a shared corner takes when they are nearly level.
enum { Z_HILL, Z_ISLAND, Z_STAIR, Z_LOOKOUT, Z_T2, Z_T1, Z_LEDGE, Z_RAMP, Z_PLATEAU, Z_SHELF, Z_RAVINE, Z_MOUND, Z_HAMLET, Z_HRAMP, Z_BASE }      # (at most 16: corner * 16 + zone keys)
## The surfaces: one tile each (dh_level.gd _materials)
enum { S_GRASS, S_PATH, S_SAND, S_ROCK, S_STONE, S_COUNT }
const WELD := 0.35               # two zones this near in height at a corner share it: no wall, no crack
const ROW := 4.0                 # a wall is cut into rows this tall, so its paint has somewhere to change
const SHADOW_STEP := 3.0
const HM := 2.0                  # the height raster the shadows march over, metres a sample

## the low sun and the colours the level's light is painted in (dh_level.gd lights the props with the same)
## (user, 2026-11-30: night, after the PS1 Spyro night levels: the moon is the light, the grass goes teal in it and deep blue in the shade, the cliffs lilac and indigo)
const SUN := Vector3(0.45, 0.4, 0.8)        # from the ground to the moon (north-north-east): dh_level.gd MOON_DIR
const SUN_COL := Vector3(0.72, 0.8, 1.0)
const SKY_COL := Vector3(0.5, 0.46, 0.95)
const BOUNCE_COL := Vector3(0.28, 0.42, 0.46)
const WARM := Vector3(0.62, 0.9, 1.0)       # grass in the moonlight (a multiplier on the tile: it turns the green toward teal)
const COOL := Vector3(0.24, 0.32, 0.74)      # ... and in the shade: deep night blue
const WALL_WARM := Vector3(0.64, 0.6, 0.94) 
const WALL_COOL := Vector3(0.34, 0.32, 0.78)
const HILL_TINT := Vector3(0.7, 0.78, 0.95)    # the fur-hills' tops are far scenery: a step back from the valley floor


class Zone:
	extends RefCounted
	var id := 0
	var surf := -1               # an overlay's surface (-1: a height zone)
	var poly := PackedVector2Array()
	var box := Rect2()

	func _init(p_id: int, p_poly: PackedVector2Array, p_surf: int = -1) -> void:
		id = p_id
		poly = p_poly
		surf = p_surf
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for p: Vector2 in poly:
			lo = lo.min(p)
			hi = hi.max(p)
		box = Rect2(lo, hi - lo)

	func has(p: Vector2) -> bool:
		return box.has_point(p) and Geometry2D.is_point_in_polygon(p, poly)


## the water surfaces: Player swims in them (world.water.at), the level draws them
class Water:
	extends RefCounted
	var g: DhGround

	func _init(p_g: DhGround) -> void:
		g = p_g

	func at(x: float, z: float) -> Variant:
		var s := g.water_y(x, z)
		if is_nan(s):
			return null
		return s


var water: Water
var zones: Array[Zone] = []          # the height zones, first wins
var overlays: Array[Zone] = []       # the surface overlays (the stream, the paths), first wins
var spots: Array[Vector3] = []       # x, z, radius of what stands on the ground (towers, trees, bushes: dh_props.gd): a painted shadow under each
var tris := PackedVector3Array()     # every triangle, three points each: the tops first (n_top of them), then the walls
var n_top := 0
var open_edges: Array[Vector2] = []      # seams that did not meet (a check: empty when the build is sound)
var _noise := FastNoiseLite.new()
var _noise2 := FastNoiseLite.new()
var _ni := 0
var _nj := 0
var _grid := PackedVector2Array()
var _zmask := PackedInt32Array()
var _omask := PackedInt32Array()
var _vp := PackedVector2Array()      # every corner's place
var _vkey: Dictionary = {}           # snapped place -> corner
var _pc_poly: Array[PackedInt32Array] = []
var _pc_zone := PackedInt32Array()
var _pc_surf := PackedInt32Array()
var _vy: Dictionary = {}             # corner * 16 + zone -> its height in that zone
var _vzones: Dictionary = {}         # corner -> zones that meet at it
var _lip: Dictionary = {}            # corner * 16 + zone -> the wall dropping away from it
var _foot: Dictionary = {}           # ... the wall standing over it
var _vcol: Dictionary = {}
var _hm := PackedFloat32Array()
var _hm_w := 0
var _hm_d := 0
var _spot_grid: Dictionary = {}
var _sv: Array[PackedVector3Array] = []
var _sc: Array[PackedColorArray] = []
var _su: Array[PackedVector2Array] = []
var _si: Array[PackedInt32Array] = []
var _sk: Array[Dictionary] = []
var _buckets: Dictionary = {}
var _edges: Dictionary = {}
var _sun := Vector3.ZERO
var _away := Vector2.ZERO


func _init() -> void:
	_noise.seed = 31
	_noise.frequency = 0.035
	_noise.fractal_octaves = 3
	_noise2.seed = 77
	_noise2.frequency = 0.11
	_noise2.fractal_octaves = 2
	_sun = SUN.normalized()
	_away = -Vector2(_sun.x, _sun.z).normalized()
	water = Water.new(self)
	_layout()


# ---------------------------------------------------------------- shapes

## signed distance to a rounded rectangle (negative inside)
static func rbox(x: float, z: float, cx: float, cz: float, hx: float, hz: float, r: float) -> float:
	var qx := absf(x - cx) - hx + r
	var qz := absf(z - cz) - hz + r
	return Vector2(maxf(qx, 0.0), maxf(qz, 0.0)).length() + minf(maxf(qx, qz), 0.0) - r


## 1 well inside, 0 outside: an edge `w` metres wide at distance 0
static func inside(d: float, w: float) -> float:
	return 1.0 - smoothstep(-w * 0.5, w * 0.5, d)


static func seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func line_dist(p: Vector2, pts: Array[Vector2]) -> float:
	var d := INF
	for i in pts.size() - 1:
		d = minf(d, seg_dist(p, pts[i], pts[i + 1]))
	return d


static func _walls(z: float, xs: Array[float]) -> float:
	if z <= WALL_Z[0]:
		return xs[0]
	for i in WALL_Z.size() - 1:
		if z <= WALL_Z[i + 1]:
			return lerpf(xs[i], xs[i + 1], (z - WALL_Z[i]) / (WALL_Z[i + 1] - WALL_Z[i]))
	return xs[xs.size() - 1]


## 0..1 from whole numbers, the same every run
static func rnd(i: int, j: int, s: int = 0) -> float:
	return float(hash(Vector3i(i, j, s)) & 0xFFFF) / 65535.0


## the cliff line's x at z (side -1 west, +1 east): the table, broken up a little
func wall_x(z: float, side: float) -> float:
	if side < 0.0:
		return _walls(z, WALL_W) + 3.0 * _noise2.get_noise_2d(0.0, z * 0.5)
	return _walls(z, WALL_E) + 3.0 * _noise2.get_noise_2d(50.0, z * 0.5)


static func _pv(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, a.size(), 2):
		out.append(Vector2(float(a[i]), float(a[i + 1])))
	return out


## a ribbon along a line: `half` metres either side, its edges wandering by `wob` of that (a worn path is never ruled)
static func ribbon(pts: Array[Vector2], half: float, step: float, wob: float, seed_: int) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var n := maxi(1, roundi(a.distance_to(b) / step))
		for k in n:
			line.append(a.lerp(b, float(k) / n))
	line.append(pts[pts.size() - 1])
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in line.size():
		var a := line[maxi(i - 1, 0)]
		var b := line[mini(i + 1, line.size() - 1)]
		var t := (b - a).normalized()
		var nrm := Vector2(-t.y, t.x)
		var at := line[i]
		if i == 0:
			at -= t * half * 0.6
		elif i == line.size() - 1:
			at += t * half * 0.6
		left.append(at + nrm * half * (1.0 + wob * (rnd(i, seed_) * 2.0 - 1.0)))
		right.append(at - nrm * half * (1.0 + wob * (rnd(i, seed_ + 9) * 2.0 - 1.0)))
	right.reverse()
	left.append_array(right)
	return left


## The layout: every zone's outline, hand-placed (chunky, a little off square: repeatable shapes that are not on a grid). Shared edges use the very same points.
func _layout() -> void:
	# the cliffs: everything outside the two wall lines
	var zs: Array[float] = []
	var z := Z0 - 2.0
	while z < Z1 + 2.0:
		zs.append(z)
		z += 6.0
	zs.append(Z1 + 2.0)
	for b: float in WALL_Z:
		zs.append(b)
	zs.sort()
	var west := PackedVector2Array([Vector2(X0 - 2.0, Z0 - 2.0)])
	var east := PackedVector2Array([Vector2(X1 + 2.0, Z0 - 2.0)])
	var last := -INF
	for v: float in zs:
		if v - last < 1.5:
			continue
		last = v
		west.append(Vector2(wall_x(v, -1.0), v))
		east.append(Vector2(wall_x(v, 1.0), v))
	west.append(Vector2(X0 - 2.0, Z1 + 2.0))
	east.append(Vector2(X1 + 2.0, Z1 + 2.0))
	zones.append(Zone.new(Z_HILL, west))
	zones.append(Zone.new(Z_HILL, east))
	# the island
	zones.append(Zone.new(Z_ISLAND, _pv([-4.0, 85.5, 3.0, 87.5, 7.5, 93.0, 7.0, 100.0, 3.0, 105.5, -4.0, 107.0, -11.0, 105.0, -15.5, 99.0, -15.0, 92.0, -10.5, 87.0])))
	# the stair up the terraces: a ribbon along the path, cutting through each riser
	var sx: Array = [45.5, 3.4, 47.0, 2.8, 49.0, 2.0, 50.0, 0.67, 52.0, -2.0, 53.0, -1.67, 54.5, -1.17]
	var stair := PackedVector2Array()
	for i in range(0, sx.size(), 2):
		stair.append(Vector2(float(sx[i + 1]) + 2.3, float(sx[i])))
	for i in range(sx.size() - 2, -1, -2):
		stair.append(Vector2(float(sx[i + 1]) - 2.3, float(sx[i])))
	zones.append(Zone.new(Z_STAIR, stair))
	# the far bank: the ledge and its terraces. The line at z 38 is shared with the ravine, point for point.
	var l38: Array = [-30.0, 38.0, -24.0, 38.0, -18.0, 38.3, -12.0, 37.8, -6.0, 38.2, 0.0, 37.9, 6.0, 38.3, 12.0, 37.9, 18.5, 38.0, 25.0, 38.2, 32.0, 37.9, 40.0, 38.0, 48.0, 38.0, 56.0, 38.0]
	zones.append(Zone.new(Z_LOOKOUT, _pv([-24.0, 53.0, 18.5, 53.0, 18.5, 58.5, 16.0, 61.0, 12.0, 62.2, 6.0, 62.6, 0.0, 62.2, -6.0, 62.5, -12.0, 62.0, -18.0, 62.3, -24.0, 62.0])))
	zones.append(Zone.new(Z_T2, _pv([-24.0, 50.0, 18.5, 50.0, 18.5, 53.0, -24.0, 53.0])))
	zones.append(Zone.new(Z_T1, _pv([-24.0, 47.0, 18.5, 47.0, 18.5, 50.0, -24.0, 50.0])))
	var ledge: Array = []
	for i in range(2, 18, 2):      # the shared line from x -24 to 18.5
		ledge.append_array([l38[i], l38[i + 1]])
	ledge.append_array([18.5, 47.0, -24.0, 47.0])
	zones.append(Zone.new(Z_LEDGE, _pv(ledge)))
	# the ramp down from the tail meadow, and the meadow
	zones.append(Zone.new(Z_RAMP, _pv([-5.5, -45.0, 5.5, -45.0, 5.5, -27.0, -5.5, -27.0])))
	zones.append(Zone.new(Z_PLATEAU, _pv([-14.0, -42.0, 14.0, -42.5, 19.5, -46.0, 22.5, -54.0, 22.0, -66.0, 23.0, -78.0, 20.0, -88.0, 13.0, -93.5, 0.0, -94.5,
		-12.0, -94.0, -19.5, -89.0, -22.5, -79.0, -22.0, -66.0, -23.0, -55.0, -19.0, -46.0])))
	# the east shelf (it runs into the cliff, which cuts it)
	zones.append(Zone.new(Z_SHELF, _pv([33.5, -60.5, 54.0, -61.0, 54.0, -46.0, 34.5, -46.5])))
	# the north: the ring knoll (a chunky ten-sided mesa), the hamlet's terrace and its ramp (the ramp's head shares the terrace's points)
	var mound := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0 + 0.2
		var rr := 10.0 + 1.4 * (rnd(i, 71) - 0.5)
		mound.append(MOUND_C + Vector2(sin(a), cos(a)) * rr)
	zones.append(Zone.new(Z_MOUND, mound))
	zones.append(Zone.new(Z_HRAMP, _pv([19.5, HRAMP_Z.x, 25.5, HRAMP_Z.x, 25.5, HRAMP_Z.y, 19.5, HRAMP_Z.y])))
	zones.append(Zone.new(Z_HAMLET, _pv([19.5, HRAMP_Z.y, 25.5, HRAMP_Z.y, 34.0, 135.5, 44.0, 136.5, 50.5, 140.0, 51.0, 150.0, 47.0, 157.5, 36.0, 158.5, 24.0, 157.0, 18.0, 150.5, 17.5, 141.0])))
	# the ravine: its east end runs into the cliff; its north edge is the shared line
	var rav: Array = [56.0, 30.0, 56.0, 14.0, 56.0, 6.0, 48.0, 5.8, 40.0, 6.3, 32.0, 5.7, 24.0, 6.2, 16.0, 6.0, 8.0, 5.6, 0.0, 6.1, -8.0, 5.8, -16.0, 6.3, -24.0, 5.9, -29.0, 6.5,
		-33.0, 9.0, -36.0, 14.0, -37.0, 22.0, -36.0, 30.0, -33.5, 35.0]
	rav.append_array(l38)
	zones.append(Zone.new(Z_RAVINE, _pv(rav)))
	# the surfaces laid over the zones: the stream's bed and its banks, then the paths
	overlays.append(Zone.new(Z_BASE, ribbon(STREAM, 1.25, 3.2, 0.12, 3), S_SAND))
	overlays.append(Zone.new(Z_BASE, ribbon(STREAM, 2.8, 3.2, 0.06, 4), S_GRASS))
	# the lake's sand: the basin up to a little over the water line, walked round in chunky steps (a beach drawn as one shape, not cell by cell)
	var beach := PackedVector2Array()
	for a in 44:
		var dir := Vector2(sin(TAU * a / 44.0), cos(TAU * a / 44.0))
		var r := 12.0
		while r < 95.0 and base_y(2.0 + dir.x * r, 96.0 + dir.y * r) < LAKE_Y + 0.55:
			r += 1.0
		beach.append(Vector2(2.0, 96.0) + dir * (r + 0.8 * (rnd(a, 61) - 0.5)))
	beach.reverse()      # (counter-clockwise, as the other outlines are)
	overlays.append(Zone.new(Z_BASE, beach, S_SAND))
	var k := 11
	for pth: Array[Vector2] in [PATH, PATH2, PATH3, PATH4, PATH5, PATH6]:
		overlays.append(Zone.new(-1, ribbon(pth, 1.65, 3.4, 0.22, k), S_PATH))
		k += 5


# ---------------------------------------------------------------- heights

func zone_at(x: float, z: float) -> int:
	var p := Vector2(x, z)
	for zn: Zone in zones:
		if zn.has(p):
			return zn.id
	return Z_BASE


## the open ground: the bowl, the lake's basin, the north meadow
func base_y(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var n1 := _noise.get_noise_2d(x, z)
	var y := 0.15 * n1      # (gently rolling, not lumpy: the originals' floors were near flat)
	var dk := p.distance_to(Vector2(-27.0, -19.0)) / 12.0      # the west knoll (the spring's hill)
	if dk < 1.0:
		y = maxf(y, 3.6 * pow(1.0 - dk * dk, 1.6))
	var de := p.distance_to(Vector2(23.0, -30.0)) / 9.0        # the elder's rise
	if de < 1.0:
		y = maxf(y, 1.4 * pow(1.0 - de * de, 1.4))
	if z < 10.0 and z > -16.0:                                  # the stream's bed
		y = lerpf(y, -0.85, 1.0 - smoothstep(1.25, 2.8, line_dist(p, STREAM)))
	if x > 17.0 and z > 36.0 and z < 63.5:                      # the east ramp: level with the ledge (z 41) down to the lake shore (z 62)
		var u := clampf((z - 41.0) / 21.0, 0.0, 1.0)
		y = lerpf(LEDGE_Y, -0.4, u)
	var kl := inside(rbox(x, z, 2.0, 96.0, 56.0, 31.0, 16.0) + 1.5 * n1, 9.0)      # the lake
	y = lerpf(y, -5.2 + 0.4 * n1, kl)
	if z > 118.0:                                               # the north meadow, rising to the giant's neck
		y = maxf(y, 1.6 * smoothstep(118.0, 132.0, z) + 0.5 * n1)
	if z > 148.0:                                               # the chin plaza under the giant's face (2026-12-01: was the neck ridge rising to 7 m)
		y = maxf(y, CHIN_Y * smoothstep(148.0, 168.0, z) + 0.25 * n1)
	return y


## a zone's height at x, z (each zone is smooth inside itself; the walls are where zones meet)
func zone_y(id: int, x: float, z: float) -> float:
	match id:
		Z_HILL:
			var out := maxf(maxf(wall_x(z, -1.0) - x, x - wall_x(z, 1.0)), 0.0)
			var y := 14.5 + 4.0 * _noise.get_noise_2d(x * 0.5, z * 0.5) + 0.42 * minf(out, 22.0)
			return y + 4.0 * (1.0 - smoothstep(0.0, 16.0, absf(z - 50.0) - 14.0))      # (higher beside the far bank: no hopping onto the cliff from the lookout)
		Z_ISLAND:
			return ISLAND_Y + 0.2 * _noise.get_noise_2d(x, z)
		Z_STAIR:
			return lerpf(LEDGE_Y, LOOKOUT_Y, clampf((z - 45.5) / 9.0, 0.0, 1.0))
		Z_LOOKOUT:
			return LOOKOUT_Y
		Z_T2:
			return 9.0
		Z_T1:
			return 7.5
		Z_LEDGE:
			return LEDGE_Y + 0.1 * _noise.get_noise_2d(x, z)
		Z_RAMP:
			return PLATEAU_Y * (1.0 - clampf((z + 43.0) / 16.0, 0.0, 1.0))
		Z_PLATEAU:
			return PLATEAU_Y + 0.2 * _noise.get_noise_2d(x, z)
		Z_SHELF:
			return SHELF_Y
		Z_MOUND:
			return MOUND_Y + 0.15 * _noise.get_noise_2d(x, z)
		Z_HAMLET:
			return HAMLET_Y + 0.1 * _noise.get_noise_2d(x, z)
		Z_HRAMP:
			var u := clampf((z - HRAMP_Z.x) / (HRAMP_Z.y - HRAMP_Z.x), 0.0, 1.0)
			return lerpf(base_y(x, HRAMP_Z.x), HAMLET_Y, u)
		Z_RAVINE:
			var f := RAVINE_Y + 0.6 * _noise2.get_noise_2d(x, z)
			if x < -17.0:      # its west end slopes back up to the bowl
				var e := clampf((-17.0 - x) / 18.0, 0.0, 1.0)
				f = lerpf(f, 0.0, e * e * (3.0 - 2.0 * e))
			return f
	return base_y(x, z)


## the authored height at x, z (what the shadows are marched over; ground_y reads the built triangles)
func hard_y(x: float, z: float) -> float:
	return zone_y(zone_at(x, z), x, z)


# ---------------------------------------------------------------- queries

## the ground under x, z: the built triangles (what is drawn and collided)
func ground_y(x: float, z: float) -> float:
	var cx := clampf(x, X0 + 0.01, X1 - 0.01)
	var cz := clampf(z, Z0 + 0.01, Z1 - 0.01)
	var key := int(floorf((cz - Z0) / CELL)) * 1024 + int(floorf((cx - X0) / CELL))
	var best := -INF
	if _buckets.has(key):
		var list: Array = _buckets[key]
		for t: int in list:
			var a := tris[t * 3]
			var b := tris[t * 3 + 1]
			var c := tris[t * 3 + 2]
			var d := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
			if absf(d) < 1e-9:
				continue
			var u := ((b.z - c.z) * (cx - c.x) + (c.x - b.x) * (cz - c.z)) / d
			var v := ((c.z - a.z) * (cx - c.x) + (a.x - c.x) * (cz - c.z)) / d
			var w := 1.0 - u - v
			if u >= -0.001 and v >= -0.001 and w >= -0.001:
				best = maxf(best, u * a.y + v * b.y + w * c.y)
	if best == -INF:
		return hard_y(cx, cz)
	return best


func normal_at(x: float, z: float) -> Vector3:
	var e := 1.0
	return Vector3(ground_y(x - e, z) - ground_y(x + e, z), 2.0 * e, ground_y(x, z - e) - ground_y(x, z + e)).normalized()


## the water's surface at x, z, or NAN where there is none
func water_y(x: float, z: float) -> float:
	if z > 58.0 and z < 136.0 and x > -62.0 and x < 66.0:
		return LAKE_Y if ground_y(x, z) < LAKE_Y + 0.6 else NAN
	if z > 5.0 and z < 40.0 and x > -38.0 and x < 50.0:
		return RIVER_Y if ground_y(x, z) < RIVER_Y + 0.6 else NAN
	if z < 8.0 and z > -16.0 and line_dist(Vector2(x, z), STREAM) < 2.6:
		return STREAM_Y if ground_y(x, z) < STREAM_Y + 0.3 else NAN
	return NAN


# ---------------------------------------------------------------- the build

## Build everything but the nodes: the pieces, their heights, the walls, the paint. `spots` (x, z, radius) is what will stand on the ground.
func bake() -> void:
	_ni = int((X1 - X0) / CELL)
	_nj = int((Z1 - Z0) / CELL)
	for s in S_COUNT:
		_sv.append(PackedVector3Array())
		_sc.append(PackedColorArray())
		_su.append(PackedVector2Array())
		_si.append(PackedInt32Array())
		_sk.append({})
	_make_grid()
	_mark()
	_cut()
	_heights()
	_raster()
	_bucket_spots()
	_wall_pass()
	_tops()
	_index()


## the loose grid: 4 m, every inner corner nudged up to a metre, and the nearest corner pulled under each tree and tower so its shadow has a vertex to sit on
func _make_grid() -> void:
	_grid.resize((_ni + 1) * (_nj + 1))
	for j in _nj + 1:
		for i in _ni + 1:
			var p := Vector2(X0 + i * CELL, Z0 + j * CELL)
			if i > 0 and i < _ni and j > 0 and j < _nj:
				p += Vector2(rnd(i, j, 1) * 2.0 - 1.0, rnd(i, j, 2) * 2.0 - 1.0)
			_grid[j * (_ni + 1) + i] = p
	var taken: Dictionary = {}
	for s: Vector3 in spots:
		var i := roundi((s.x - X0) / CELL)
		var j := roundi((s.y - Z0) / CELL)
		if i <= 0 or i >= _ni or j <= 0 or j >= _nj:
			continue
		var k := j * (_ni + 1) + i
		if taken.has(k) or Vector2(s.x, s.y).distance_to(Vector2(X0 + i * CELL, Z0 + j * CELL)) > 1.8:
			continue
		taken[k] = true
		_grid[k] = Vector2(s.x, s.y)


## which cells each outline runs through (those are cut; the rest are wholly one zone)
func _mark() -> void:
	_zmask.resize(_ni * _nj)
	_omask.resize(_ni * _nj)
	_zmask.fill(0)
	_omask.fill(0)
	for k in zones.size():
		_mark_poly(zones[k].poly, _zmask, 1 << k)
	for k in overlays.size():
		_mark_poly(overlays[k].poly, _omask, 1 << k)


func _mark_poly(poly: PackedVector2Array, mask: PackedInt32Array, bit: int) -> void:
	var n := poly.size()
	for e in n:
		var a := poly[e]
		var b := poly[(e + 1) % n]
		var steps := maxi(1, ceili(a.distance_to(b)))
		for s in steps + 1:
			var p := a.lerp(b, float(s) / steps)
			var ci := int(floorf((p.x - X0) / CELL))
			var cj := int(floorf((p.y - Z0) / CELL))
			for dj in range(-1, 2):
				for di in range(-1, 2):
					var i := ci + di
					var j := cj + dj
					if i >= 0 and i < _ni and j >= 0 and j < _nj:
						mask[j * _ni + i] |= bit


static func _key(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x * 50.0), roundi(p.y * 50.0))


func _vid(p: Vector2) -> int:
	var k := _key(p)
	if _vkey.has(k):
		return int(_vkey[k])
	for dj in range(-1, 2):      # (two cuts of the same corner can land either side of a rounding step: take a neighbour that is the same point)
		for di in range(-1, 2):
			var k2 := k + Vector2i(di, dj)
			if _vkey.has(k2) and _vp[int(_vkey[k2])].distance_squared_to(p) < 0.0004:
				_vkey[k] = _vkey[k2]
				return int(_vkey[k2])
	var id := _vp.size()
	_vp.append(p)
	_vkey[k] = id
	return id


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	var n := p.size()
	for i in n:
		a += p[i].cross(p[(i + 1) % n])
	return absf(a) * 0.5


## Cut every grid cell by the zones, then by the overlays: each piece is one zone and one surface.
func _cut() -> void:
	for j in _nj:
		for i in _ni:
			var ci := j * _ni + i
			var quad := PackedVector2Array([_grid[j * (_ni + 1) + i], _grid[j * (_ni + 1) + i + 1], _grid[(j + 1) * (_ni + 1) + i + 1], _grid[(j + 1) * (_ni + 1) + i]])
			var mid := (quad[0] + quad[1] + quad[2] + quad[3]) * 0.25
			var zm := _zmask[ci]
			var om := _omask[ci]
			if zm == 0 and om == 0:
				var zid := zone_at(mid.x, mid.y)
				_piece(quad, zid, _default_surf(zid, mid))
				continue
			var polys: Array[PackedVector2Array] = []
			var pz := PackedInt32Array()
			var rem: Array[PackedVector2Array] = [quad]
			for k in zones.size():
				if rem.is_empty():
					break
				var zn := zones[k]
				if zm & (1 << k):
					var next: Array[PackedVector2Array] = []
					for r: PackedVector2Array in rem:
						for q: PackedVector2Array in Geometry2D.intersect_polygons(r, zn.poly):
							if not Geometry2D.is_polygon_clockwise(q) and _area(q) > 0.002:
								polys.append(q)
								pz.append(zn.id)
						for q: PackedVector2Array in Geometry2D.clip_polygons(r, zn.poly):
							if not Geometry2D.is_polygon_clockwise(q) and _area(q) > 0.002:
								next.append(q)
					rem = next
				elif zn.has(mid):
					for r: PackedVector2Array in rem:
						polys.append(r)
						pz.append(zn.id)
					rem = []
			for r: PackedVector2Array in rem:
				polys.append(r)
				pz.append(Z_BASE)
			# the overlays
			var out: Array[PackedVector2Array] = []
			var oz := PackedInt32Array()
			var os := PackedInt32Array()
			for pi in polys.size():
				var zid := pz[pi]
				var left: Array[PackedVector2Array] = [polys[pi]]
				if om != 0 and zid != Z_HILL and zid != Z_RAVINE and zid != Z_ISLAND and zid != Z_SHELF:
					for k in overlays.size():
						if not (om & (1 << k)) or left.is_empty():
							continue
						var ov := overlays[k]
						if ov.id == Z_BASE and zid != Z_BASE:      # (the stream is the bowl's only)
							continue
						var next: Array[PackedVector2Array] = []
						for r: PackedVector2Array in left:
							for q: PackedVector2Array in Geometry2D.intersect_polygons(r, ov.poly):
								if not Geometry2D.is_polygon_clockwise(q) and _area(q) > 0.002:
									out.append(q)
									oz.append(zid)
									os.append(ov.surf)
							for q: PackedVector2Array in Geometry2D.clip_polygons(r, ov.poly):
								if not Geometry2D.is_polygon_clockwise(q) and _area(q) > 0.002:
									next.append(q)
						left = next
				for r: PackedVector2Array in left:
					var c := Vector2.ZERO
					for v: Vector2 in r:
						c += v
					out.append(r)
					oz.append(zid)
					os.append(_default_surf(zid, c / r.size()))
			_tfix(out)
			for pi in out.size():
				_piece(out[pi], oz[pi], os[pi])


## what a zone is surfaced with where no overlay lies on it
func _default_surf(zid: int, at: Vector2) -> int:
	match zid:
		Z_STAIR, Z_RAMP, Z_HRAMP:
			return S_PATH
		Z_RAVINE:
			return S_SAND if zone_y(zid, at.x, at.y) < RIVER_Y + 1.2 else S_GRASS
	return S_GRASS


## Pieces cut from one cell must agree along their shared edges: a corner one piece has on an edge is given to every piece that edge belongs to (or the walls
## built from those edges would not meet).
func _tfix(polys: Array[PackedVector2Array]) -> void:
	var pts := PackedVector2Array()
	var seen: Dictionary = {}
	for p: PackedVector2Array in polys:
		for v: Vector2 in p:
			var k := _key(v)
			if not seen.has(k):
				seen[k] = true
				pts.append(v)
	for pi in polys.size():
		var p := polys[pi]
		var out := PackedVector2Array()
		var n := p.size()
		for i in n:
			var a := p[i]
			var b := p[(i + 1) % n]
			out.append(a)
			var ab := b - a
			var l2 := ab.length_squared()
			if l2 < 1e-6:
				continue
			var ka := _key(a)
			var kb := _key(b)
			var ins: Array = []
			for c: Vector2 in pts:
				var ac := c - a
				var t := ac.dot(ab) / l2
				if t <= 0.002 or t >= 0.998 or absf(ac.cross(ab)) > 0.012 * sqrt(l2):
					continue
				var kc := _key(c)
				if kc == ka or kc == kb:
					continue
				ins.append([t, c])
			if ins.size() > 1:
				ins.sort_custom(func(u: Array, v: Array) -> bool: return float(u[0]) < float(v[0]))
			for e: Array in ins:
				out.append(e[1])
		polys[pi] = out


func _piece(poly: PackedVector2Array, zid: int, surf: int) -> void:
	var ids := PackedInt32Array()
	for v: Vector2 in poly:
		var id := _vid(v)
		if ids.is_empty() or (ids[ids.size() - 1] != id and ids[0] != id):
			ids.append(id)
	if ids.size() < 3:
		return
	_pc_poly.append(ids)
	_pc_zone.append(zid)
	_pc_surf.append(surf)


## every corner's height in every zone that meets at it; nearly level zones share the corner (the first in the list's height)
func _heights() -> void:
	for pi in _pc_poly.size():
		var zid := _pc_zone[pi]
		for v: int in _pc_poly[pi]:
			if not _vzones.has(v):
				_vzones[v] = [zid]      # (an Array: it is shared, where a packed array in a Dictionary is a copy)
			elif not (_vzones[v] as Array).has(zid):
				(_vzones[v] as Array).append(zid)
	for v: int in _vzones:
		var list: Array = _vzones[v]
		list.sort()
		var p := _vp[v]
		var ys := PackedFloat32Array()
		for k in list.size():
			var y := zone_y(int(list[k]), p.x, p.y)
			for e in k:
				if absf(ys[e] - y) < WELD:
					y = ys[e]
					break
			ys.append(y)
			_vy[v * 16 + int(list[k])] = y


func _y(v: int, zid: int) -> float:
	return float(_vy[v * 16 + zid])


## the height raster the cast shadows are marched over
func _raster() -> void:
	_hm_w = int((X1 - X0) / HM) + 1
	_hm_d = int((Z1 - Z0) / HM) + 1
	_hm.resize(_hm_w * _hm_d)
	for j in _hm_d:
		for i in _hm_w:
			_hm[j * _hm_w + i] = hard_y(X0 + i * HM, Z0 + j * HM)


## how deep in shadow a point is, 0..1: walk toward the low sun and see whether the land stands over the ray
func _shade(x: float, y: float, z: float) -> float:
	var hx := _sun.x / Vector2(_sun.x, _sun.z).length()
	var hz := _sun.z / Vector2(_sun.x, _sun.z).length()
	var rise := _sun.y / Vector2(_sun.x, _sun.z).length()
	var d := SHADOW_STEP
	var worst := 0.0
	while d < 90.0:
		var ry := y + rise * d
		if ry > 27.0:
			break
		var i := int((x + hx * d - X0) / HM + 0.5)
		var j := int((z + hz * d - Z0) / HM + 0.5)
		if i < 0 or i >= _hm_w or j < 0 or j >= _hm_d:
			break
		worst = maxf(worst, (_hm[j * _hm_w + i] - ry) / 2.2)
		if worst >= 1.0:
			return 1.0
		d += SHADOW_STEP
	return clampf(worst, 0.0, 1.0)


func _bucket_spots() -> void:
	for k in spots.size():
		var s := spots[k]
		var c := Vector2(s.x, s.y) + _away * s.z * 0.5
		for dj in range(-1, 2):
			for di in range(-1, 2):
				var key := (int(floorf(c.y / 8.0)) + dj) * 4096 + int(floorf(c.x / 8.0)) + di
				if not _spot_grid.has(key):
					_spot_grid[key] = []
				(_spot_grid[key] as Array).append(k)


## how much a tree's, a bush's or a tower's painted shadow darkens the ground here (it lies a little away from the sun)
func _spot_shade(x: float, z: float) -> float:
	var key := int(floorf(z / 8.0)) * 4096 + int(floorf(x / 8.0))
	if not _spot_grid.has(key):
		return 0.0
	var best := 0.0
	var p := Vector2(x, z)
	for k: int in (_spot_grid[key] as Array):
		var s := spots[k]
		var d := p.distance_to(Vector2(s.x, s.y) + _away * s.z * 0.5)
		best = maxf(best, 1.0 - smoothstep(s.z * 0.55, s.z * 1.9, d))
	return best


# ---------------------------------------------------------------- the paint

## The light on the ground, painted the way the PS1 Spyro games' coloured vertex shading was (Insomniac's colour notes: the shading carries the colour and the light
## over soft textures, and the sky's colour shows in it). A multiplier on the tile: warm gold where the low sun reaches, the sky's violet where a cliff shades it,
## darker and bluer at the foot of a wall and under whatever stands on the grass, brighter on a lip (where it is safe to stand reads at a glance), and big soft
## patches of yellower and bluer green so no meadow is one colour.
func _paint_top(x: float, y: float, z: float, zid: int, key: int) -> Vector3:
	var e := 1.5
	var n := Vector3(zone_y(zid, x - e, z) - zone_y(zid, x + e, z), 2.0 * e, zone_y(zid, x, z - e) - zone_y(zid, x, z + e)).normalized()
	var facing := clampf((n.dot(_sun) - _sun.y) * 1.9, -0.45, 0.55)
	var sh := _shade(x, y + 0.5, z)
	var m := (WARM * (1.0 + facing)).lerp(COOL * (1.0 + 0.4 * facing), sh)
	var pn := _noise.get_noise_2d(x * 0.55 + 40.0, z * 0.55 - 17.0)
	var hn := clampf(_noise.get_noise_2d(x * 0.8 - 90.0, z * 0.8 + 33.0) * 2.2, -1.0, 1.0)
	m *= 1.0 + 0.12 * pn
	m *= Vector3(1.0, 1.0, 1.0).lerp(Vector3(1.1, 1.03, 0.84) if hn > 0.0 else Vector3(0.88, 0.99, 1.12), absf(hn))
	if _foot.has(key):      # under a wall: in its shade
		var fk := clampf(float(_foot[key]) / 5.0, 0.0, 1.0)
		m = m.lerp(m * Vector3(0.5, 0.54, 0.82), 0.85 * fk)
	if _lip.has(key):       # a lip: catches the light
		m *= 1.0 + 0.2 * clampf(float(_lip[key]) / 3.0, 0.0, 1.0) * (1.0 - 0.6 * sh)
	var pk := _spot_shade(x, z)
	if pk > 0.0:
		m = m.lerp(Vector3(0.2, 0.28, 0.66), 0.85 * pk)
	if zid == Z_HILL:
		m *= HILL_TINT * (1.0 + 0.16 * pn)
	elif y > 5.0 and sh < 0.5:      # a little more moonlight on the high tops
		m += Vector3(0.0, 0.03, 0.06) * clampf((y - 5.0) / 12.0, 0.0, 1.0)
	return _wet(m, x, y, z)


## under the water everything goes blue-green with depth
func _wet(m: Vector3, x: float, y: float, z: float) -> Vector3:
	var wy := NAN
	if z > 58.0 and z < 136.0 and x > -62.0 and x < 66.0:
		wy = LAKE_Y
	elif z > 5.0 and z < 40.0 and x > -38.0 and x < 50.0:
		wy = RIVER_Y
	elif z < 9.0 and z > -16.0:
		wy = STREAM_Y
	if not is_nan(wy) and y < wy:
		var dd := clampf((wy - y) / 4.0, 0.0, 1.0)
		return m * Vector3(0.75, 0.92, 1.0).lerp(Vector3(0.35, 0.55, 0.7), dd)
	return m


## A wall: lit warm where it faces the sun and nothing shades it, violet where it does not; bright at its top, dark and cool at its foot (s runs 0 at the top
## to 1 at the foot); each corner a little lighter or darker than the next, so a far cliff with its texture gone is still a painted thing and not a flat colour.
func _paint_wall(x: float, y: float, z: float, n: Vector3, s: float, lit: float, seed_: int) -> Vector3:
	var k := maxf(n.dot(_sun), 0.0)
	var m := WALL_COOL.lerp(WALL_WARM * (0.82 + 0.4 * k), clampf(lit * 1.7, 0.0, 1.0))
	m *= lerpf(1.12, 0.58, pow(s, 0.8))
	m = m.lerp(m * Vector3(0.78, 0.84, 1.18), 0.55 * s)
	var band := roundi(y / ROW)      # the strata: each level of the cliff its own shade, the same all the way along it
	m *= (0.86 + 0.28 * rnd(band, 77, 3)) * (0.93 + 0.14 * rnd(seed_, band, 5))
	return _wet(m, x, y, z)


# ---------------------------------------------------------------- the walls

## Wherever two pieces of different zones share an edge at different heights, a wall.
func _wall_pass() -> void:
	for pi in _pc_poly.size():
		var ids := _pc_poly[pi]
		var n := ids.size()
		for i in n:
			var a := ids[i]
			var b := ids[(i + 1) % n]
			var key := mini(a, b) * 131072 + maxi(a, b)
			if not _edges.has(key):
				_edges[key] = pi
				continue
			var pj := int(_edges[key])
			_edges[key] = -1
			if pj >= 0 and _pc_zone[pj] != _pc_zone[pi]:
				_wall(pi, pj, a, b)
	for key: int in _edges:      # an edge only one piece has, inside the map: a seam that did not meet (there should be none)
		if int(_edges[key]) >= 0:
			var m := (_vp[key / 131072] + _vp[key % 131072]) * 0.5
			if m.x > X0 + 0.1 and m.x < X1 - 0.1 and m.y > Z0 + 0.1 and m.y < Z1 - 0.1:
				open_edges.append(m)


func _centre(pi: int) -> Vector2:
	var c := Vector2.ZERO
	for v: int in _pc_poly[pi]:
		c += _vp[v]
	return c / _pc_poly[pi].size()


func _wall(pi: int, pj: int, a: int, b: int) -> void:
	var zi := _pc_zone[pi]
	var zj := _pc_zone[pj]
	var da := _y(a, zi) - _y(a, zj)
	var db := _y(b, zi) - _y(b, zj)
	if absf(da) < 0.02 and absf(db) < 0.02:
		return
	var pa := _vp[a]
	var pb := _vp[b]
	if da * db < -0.0004:      # the two zones cross along this edge: two triangles, one facing each way
		var t := da / (da - db)
		var px := pa.lerp(pb, t)
		var yx := lerpf(_y(a, zi), _y(b, zi), t)
		_wall_part(pa, _y(a, zi), _y(a, zj), px, yx, yx, pi if da > 0.0 else pj, pj if da > 0.0 else pi, a, -1)
		_wall_part(px, yx, yx, pb, _y(b, zi), _y(b, zj), pi if db > 0.0 else pj, pj if db > 0.0 else pi, -1, b)
		return
	var up := pi if da + db > 0.0 else pj
	_wall_part(pa, _y(a, zi), _y(a, zj), pb, _y(b, zi), _y(b, zj), up, pj if up == pi else pi, a, b)


## one wall between p and q: `up` is the piece on top, `low` the one at its foot (a, b: the corners, or -1 for a point made on the edge)
func _wall_part(p: Vector2, p1: float, p2: float, q: Vector2, q1: float, q2: float, up: int, low: int, a: int, b: int) -> void:
	var tp := maxf(p1, p2)
	var bp := minf(p1, p2)
	var tq := maxf(q1, q2)
	var bq := minf(q1, q2)
	var zu := _pc_zone[up]
	var zl := _pc_zone[low]
	for e: Array in [[a, tp - bp], [b, tq - bq]]:
		var v := int(e[0])
		if v < 0:
			continue
		_lip[v * 16 + zu] = maxf(float(_lip.get(v * 16 + zu, 0.0)), float(e[1]))
		_foot[v * 16 + zl] = maxf(float(_foot.get(v * 16 + zl, 0.0)), float(e[1]))
	var d := q - p
	var ln := d.length()
	if ln < 0.01:
		return
	var n2 := Vector2(-d.y, d.x) / ln
	var dl := n2.dot(_centre(low) - p)      # it faces the lower piece, away from the upper one; whichever of the two lies further off the edge decides
	var du := n2.dot(_centre(up) - p)      # (a sliver's middle sits almost on the edge and cannot be trusted)
	if (dl < 0.0) if absf(dl) >= absf(du) else (du > 0.0):
		n2 = -n2
	var n := Vector3(n2.x, 0.0, n2.y)
	var built := zu == Z_STAIR or zu == Z_RAMP or ((zu == Z_T1 or zu == Z_T2 or zu == Z_LOOKOUT) and (zl == Z_T1 or zl == Z_T2 or zl == Z_LEDGE))
	var surf := S_STONE if built else S_ROCK
	var mid := (p + q) * 0.5 + n2 * 0.7
	var lit := (1.0 - _shade(mid.x, (tp + tq + bp + bq) * 0.25, mid.y)) * (1.0 if n.dot(_sun) > 0.02 else 0.0)
	var tiles := maxf(1.0, roundf(ln / 3.4))
	var seed_ := hash(_key(p)) & 0xFFFF
	var seed2 := hash(_key(q)) & 0xFFFF
	# Each end is a column cut at the same fixed heights as every other wall's, so the next wall along shares its corners exactly (no cracks) and the strata run on.
	var cp := _column(tp, bp)
	var cq := _column(tq, bq)
	var vp: Array[Vector3] = []
	var vq: Array[Vector3] = []
	var kp: Array[Vector3] = []
	var kq: Array[Vector3] = []
	for y: float in cp:
		vp.append(Vector3(p.x, y, p.y))
		kp.append(_paint_wall(p.x, y, p.y, n, (tp - y) / maxf(tp - bp, 0.01), lit, seed_))
	for y: float in cq:
		vq.append(Vector3(q.x, y, q.y))
		kq.append(_paint_wall(q.x, y, q.y, n, (tq - y) / maxf(tq - bq, 0.01), lit, seed2))
	var sc := 0.3
	var i := 0
	var j := 0
	while i < vp.size() - 1 or j < vq.size() - 1:
		var step_p := j >= vq.size() - 1 or (i < vp.size() - 1 and cp[i + 1] >= cq[j + 1])
		if step_p:
			_wall_tri(surf, n, vp[i], kp[i], Vector2(0.0, -vp[i].y * sc), vq[j], kq[j], Vector2(tiles, -vq[j].y * sc), vp[i + 1], kp[i + 1], Vector2(0.0, -vp[i + 1].y * sc))
			i += 1
		else:
			_wall_tri(surf, n, vp[i], kp[i], Vector2(0.0, -vp[i].y * sc), vq[j], kq[j], Vector2(tiles, -vq[j].y * sc), vq[j + 1], kq[j + 1], Vector2(tiles, -vq[j + 1].y * sc))
			j += 1


## a wall's end from its top to its foot: the heights its rows change at (multiples of ROW, the same for every wall)
static func _column(top: float, bot: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([top])
	var y := floorf((top - 0.8) / ROW) * ROW
	while y > bot + 0.8:
		out.append(y)
		y -= ROW
	out.append(bot)
	return out


var _wall_tris := PackedVector3Array()


func _wall_tri(surf: int, n: Vector3, a: Vector3, ca: Vector3, ua: Vector2, b: Vector3, cb: Vector3, ub: Vector2, c: Vector3, cc: Vector3, uc: Vector2) -> void:
	var cr := (c - a).cross(b - a)
	if cr.length_squared() < 1e-6:
		return
	if cr.dot(n) < 0.0:      # (front faces are clockwise seen from the front: the side the wall faces)
		var t := b
		b = c
		c = t
		var tc := cb
		cb = cc
		cc = tc
		var tu := ub
		ub = uc
		uc = tu
	var base := _sv[surf].size()
	_sv[surf].append_array([a, b, c])
	_sc[surf].append_array([_c(ca), _c(cb), _c(cc)])
	_su[surf].append_array([ua, ub, uc])
	_si[surf].append_array([base, base + 1, base + 2])
	_wall_tris.append_array([a, b, c])


static func _c(m: Vector3) -> Color:
	return Color(clampf(m.x * 0.5, 0.0, 1.0), clampf(m.y * 0.5, 0.0, 1.0), clampf(m.z * 0.5, 0.0, 1.0))      # (dh_ground.gdshader doubles it: the PS1's texture x vertex colour)


# ---------------------------------------------------------------- the tops

const UV_SCALE: Array[float] = [0.42, 0.38, 0.42, 0.3, 0.3]


func _tops() -> void:
	for pi in _pc_poly.size():
		var ids := _pc_poly[pi]
		var zid := _pc_zone[pi]
		var surf := _pc_surf[pi]
		var n := ids.size()
		if n == 3:
			_top_tri(surf, zid, ids[0], ids[1], ids[2])
			continue
		var convex := true
		var sgn := 0.0
		for i in n:
			var cr := (_vp[ids[(i + 1) % n]] - _vp[ids[i]]).cross(_vp[ids[(i + 2) % n]] - _vp[ids[(i + 1) % n]])
			if absf(cr) < 1e-4:
				if n == 4:
					convex = false      # (a quad with a corner on a straight edge: fan it, so that corner is used)
				continue
			if sgn == 0.0:
				sgn = signf(cr)
			elif signf(cr) != sgn:
				convex = false
		if n == 4 and convex:
			if absf(_y(ids[0], zid) - _y(ids[2], zid)) <= absf(_y(ids[1], zid) - _y(ids[3], zid)):      # split along the diagonal that keeps a slope's fold sharp
				_top_tri(surf, zid, ids[0], ids[1], ids[2])
				_top_tri(surf, zid, ids[0], ids[2], ids[3])
			else:
				_top_tri(surf, zid, ids[1], ids[2], ids[3])
				_top_tri(surf, zid, ids[1], ids[3], ids[0])
			continue
		var tri := PackedInt32Array()
		if not (convex or n == 4):      # a piece with a notch in it: ear by ear
			var poly := PackedVector2Array()
			for v: int in ids:
				poly.append(_vp[v])
			tri = Geometry2D.triangulate_polygon(poly)
		if not tri.is_empty():
			for i in range(0, tri.size(), 3):
				_top_tri(surf, zid, ids[tri[i]], ids[tri[i + 1]], ids[tri[i + 2]])
			continue
		var c := Vector2.ZERO      # a fan round its middle: every corner on its edge is used
		for v: int in ids:
			c += _vp[v]
		c /= n
		var cv := _vid(c)
		_vy[cv * 16 + zid] = zone_y(zid, c.x, c.y)
		for i in n:
			_top_tri(surf, zid, cv, ids[i], ids[(i + 1) % n])


func _top_vert(surf: int, zid: int, v: int) -> int:
	var key := v * 16 + zid
	var sk: Dictionary = _sk[surf]
	if sk.has(key):
		return int(sk[key])
	var p := _vp[v]
	var y := float(_vy[key])
	if not _vcol.has(key):
		_vcol[key] = _c(_paint_top(p.x, y, p.y, zid, key))
	var idx := _sv[surf].size()
	_sv[surf].append(Vector3(p.x, y, p.y))
	_sc[surf].append(_vcol[key] as Color)
	_su[surf].append(p * UV_SCALE[surf])
	sk[key] = idx
	return idx


func _top_tri(surf: int, zid: int, a: int, b: int, c: int) -> void:
	var pa := _vp[a]
	var pb := _vp[b]
	var pc := _vp[c]
	var cr := (pb - pa).cross(pc - pa)
	if absf(cr) < 1e-4:
		return
	if cr < 0.0:      # (clockwise seen from above is the face that looks up)
		var t := b
		b = c
		c = t
	var ia := _top_vert(surf, zid, a)
	var ib := _top_vert(surf, zid, b)
	var ic := _top_vert(surf, zid, c)
	_si[surf].append_array([ia, ib, ic])
	tris.append_array([_sv[surf][ia], _sv[surf][ib], _sv[surf][ic]])


## the tops by 4 m square, for ground_y
func _index() -> void:
	n_top = tris.size() / 3
	for t in n_top:
		var a := tris[t * 3]
		var b := tris[t * 3 + 1]
		var c := tris[t * 3 + 2]
		var i0 := int(floorf((minf(a.x, minf(b.x, c.x)) - X0) / CELL))
		var i1 := int(floorf((maxf(a.x, maxf(b.x, c.x)) - X0) / CELL))
		var j0 := int(floorf((minf(a.z, minf(b.z, c.z)) - Z0) / CELL))
		var j1 := int(floorf((maxf(a.z, maxf(b.z, c.z)) - Z0) / CELL))
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var key := j * 1024 + i
				if not _buckets.has(key):
					_buckets[key] = []
				(_buckets[key] as Array).append(t)
	tris.append_array(_wall_tris)
	_wall_tris = PackedVector3Array()
	# (the build's own tables are done with)
	_vkey.clear()
	_vzones.clear()
	_vcol.clear()
	_edges.clear()
	_lip.clear()
	_foot.clear()
	_sk.clear()
	_pc_poly.clear()


## the mesh (one surface a tile) and the collider (the same triangles)
func build(parent: Node3D, world: World, mats: Array[Material]) -> MeshInstance3D:
	world.add_mesh(tris, "floor")
	var m := ArrayMesh.new()
	for s in S_COUNT:
		if _si[s].is_empty():
			continue
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _sv[s]
		arr[Mesh.ARRAY_COLOR] = _sc[s]
		arr[Mesh.ARRAY_TEX_UV] = _su[s]
		arr[Mesh.ARRAY_INDEX] = _si[s]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(m.get_surface_count() - 1, mats[s])
	_sv.clear()
	_sc.clear()
	_su.clear()
	_si.clear()
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	world.add({"kind": "box", "cx": 0.0, "cz": 35.0, "hx": 110.0, "hz": 175.0, "bottom": FALL_Y - 8.0, "top": FALL_Y - 4.0, "tag": "floor"})      # (a net under it all)
	return mi
