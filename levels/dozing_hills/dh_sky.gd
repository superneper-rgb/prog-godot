class_name DhSky
extends Node3D
## THE DOZING HILLS' sky (dh_level.gd), built the way the PS1 Spyro games built theirs: polygons with a colour at each corner, smoothly shaded between them
## (Al Hastings' technique; the artists painted them vertex by vertex, and Insomniac found the sky set a world's mood more than anything else). No textures, no
## noise: every shape is a handful of polygons and every colour is worked out here, once, at load. Four meshes that follow the camera:
##   Dome    a low-poly dome at night (user, 2026-11-30: lean toward the PS1 Spyro night levels): a magenta afterglow low in the west-north-west where the
##           sun went down, violet over it, a deep navy-indigo top, a cool blue patch round the moon. Saturated, as those skies were.
##   Stars   small quads, diamonds and a few four-pointed ones where the dome is deep (the top and the east), none near the afterglow or the horizon; they
##           twinkle in the vertex shader (dh_sky_alpha.gdshader).
##   Lights  the big pale moon low over the north-north-east (seas, craters, a soft ring and a wide blue glow). It is the level's light.
##   Clouds  banks low on the horizon and long thin bands at every height (the night levels' streaks), all from chunky polygons: a lit edge toward the afterglow (pink, lilac),
##           a violet body and a navy underside, painted flat enough that the facets show. Placed by hand in _clouds().
## (2026-11-30: reworked from a smooth gradient with a sun, a moon and thin bands; an audit found it right in technique and nearly empty.)

const R := 900.0
const SEG := 48
const RINGS := 18
const EL_MIN := -0.35                # the dome's lowest ring, radians under the horizon
const FACET := 0.45                  # how flat a cloud polygon is painted: 0 smooth from corner to corner, 1 one colour a polygon

# the dome's gradient (sRGB). Night (user, 2026-11-30: lean toward the PS1 Spyro night levels): saturated, the way those skies were, not softened. A magenta
# afterglow low where the sun went down, violet over it, a deep navy-indigo top; the moon's side cool blue.
const HZ_SUN := Color("d861a8")      # the horizon where the sun went down
const HZ_SIDE := Color("8a5ccc")     # to either side of it
const HZ_FAR := Color("5068c0")      # opposite it
const MID_SUN := Color("6a38b0")     # the violet above
const MID_FAR := Color("3a3ca0")
const TOP_SUN := Color("221a64")     # the deep top
const TOP_FAR := Color("121650")
const SEAM := Color("5a8ae0")        # a cool blue seam between horizon and violet
const BELOW := Color("221e58")       # under the horizon

## Pockets of colour painted into the dome, in this order: [azimuth, elevation, radius (all degrees), colour, strength]. Azimuth 0 is north (+Z, the way the
## level runs) and grows toward +X, the moon's side, which is on your left as you face north; the level calls that east and the sun's side west.
## (the sun's and the moon's own are added in _pockets(), from the level's SUN_DIR and MOON_DIR)
const POCKETS: Array = [
	[112.0, 50.0, 38.0, "0e0e3e", 0.5],       # a navy pool high in the east
	[128.0, 9.0, 30.0, "4a78c8", 0.4],        # blue low in the east-south-east
	[178.0, 24.0, 30.0, "8a4ab8", 0.4],       # a violet patch in the south
	[-22.0, 13.0, 20.0, "c05aa8", 0.34],      # a magenta streak low in the north-north-west
	[-135.0, 30.0, 28.0, "7a3aa8", 0.3],      # purple in the south-west
]

# the clouds' colours (sRGB) by how near the sun they are: [far from it, to the side, near it]
const CL_HI: Array[Color] = [Color("a8b4f4"), Color("d8a0e8"), Color("ff9cc8")]      # the lit edge
const CL_BODY: Array[Color] = [Color("5a5cbc"), Color("7a4ab8"), Color("a84aa8")]
const CL_LO: Array[Color] = [Color("26246e"), Color("33206e"), Color("4a2272")]      # the underside

var lv: DozingHillsLevel
var tris := 0                        # how many triangles the whole sky is
var stars := 0                       # and how many stars
var _sun_az := 0.0
var _sun_el := 0.0

static var _pk_dir := PackedVector3Array()
static var _pk_cos := PackedFloat32Array()
static var _pk_str := PackedFloat32Array()
static var _pk_col := PackedColorArray()
static var _sun_h := Vector2.ZERO


## a mesh being painted: triangles with a colour at each corner
class Buf:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()

	## one triangle, colours in sRGB. `facet` pulls the three corners toward their average (the alpha stays as given, so soft edges stay soft).
	func tri(p0: Vector3, c0: Color, p1: Vector3, c1: Color, p2: Vector3, c2: Color, facet: float = 0.0, t: Vector2 = Vector2.ZERO) -> void:
		if facet > 0.0:
			var m := Color((c0.r + c1.r + c2.r) / 3.0, (c0.g + c1.g + c2.g) / 3.0, (c0.b + c1.b + c2.b) / 3.0)
			c0 = Color(lerpf(c0.r, m.r, facet), lerpf(c0.g, m.g, facet), lerpf(c0.b, m.b, facet), c0.a)
			c1 = Color(lerpf(c1.r, m.r, facet), lerpf(c1.g, m.g, facet), lerpf(c1.b, m.b, facet), c1.a)
			c2 = Color(lerpf(c2.r, m.r, facet), lerpf(c2.g, m.g, facet), lerpf(c2.b, m.b, facet), c2.a)
		v.append(p0)
		v.append(p1)
		v.append(p2)
		c.append(_lin(c0))
		c.append(_lin(c1))
		c.append(_lin(c2))
		uv.append(t)
		uv.append(t)
		uv.append(t)

	## (the mesh's colours are linear; the alpha is not a colour)
	func _lin(col: Color) -> Color:
		var lc := col.srgb_to_linear()
		lc.a = col.a
		return lc

	func mesh() -> ArrayMesh:
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


## one cloud mass being painted (_puff)
class Cloud:
	var az := 0.0                    # where it is anchored on the dome (radians)
	var el := 0.0
	var base := 0.0                  # its flat underside, degrees above the anchor
	var base_a := 0.85               # how solid the underside is (0: it fades out into the haze)
	var haze := 0.0                  # how far its colours sink into the sky's (the far banks)
	var rr := R * 0.93


func _init(level: DozingHillsLevel) -> void:
	lv = level
	name = "Sky"


func build() -> void:
	_pockets()
	var S := DozingHillsLevel.SUN_DIR.normalized()
	_sun_az = atan2(S.x, S.z)
	_sun_el = asin(S.y)
	_dome()
	_stars()
	_lights()
	_clouds()


## a direction from an azimuth and an elevation (radians): azimuth 0 is north (+Z) and grows toward +X
static func dir(az: float, el: float) -> Vector3:
	return Vector3(cos(el) * sin(az), sin(el), cos(el) * cos(az))


## the pockets as unit directions and cosines, worked out once
static func _pockets() -> void:
	if _pk_dir.size() > 0:
		return
	var S := DozingHillsLevel.SUN_DIR.normalized()
	var M := DozingHillsLevel.MOON_DIR.normalized()
	_sun_h = Vector2(S.x, S.z).normalized()
	var saz := atan2(S.x, S.z)
	var list: Array = []
	for p: Array in POCKETS:
		list.append([dir(deg_to_rad(float(p[0])), deg_to_rad(float(p[1]))), float(p[2]), Color(String(p[3])), float(p[4])])
	list.append([M, 34.0, Color("4a64c8"), 0.5])                                          # the cool patch round the moon
	list.append([M, 13.0, Color("a8b8f4"), 0.5])
	list.append([dir(saz, asin(S.y) + deg_to_rad(15.0)), 30.0, Color("9a3aa8"), 0.45])       # a purple bloom over where the sun went, reaching up into the violet
	list.append([S, 48.0, Color("d4549c"), 0.45])                                         # magenta round it
	list.append([S, 22.0, Color("ff8a9a"), 0.7])                                         # and a last pink-coral glow on the horizon
	for p: Array in list:
		_pk_dir.append(p[0])
		_pk_cos.append(cos(deg_to_rad(float(p[1]))))
		_pk_col.append(p[2])
		_pk_str.append(float(p[3]))


## The sky's colour in a direction (sRGB): what the dome's corners are painted, pockets and all (not the clouds, the stars, the sun's disc or the moon's).
static func col(d: Vector3) -> Color:
	_pockets()
	var y := d.y
	var h := Vector2(d.x, d.z)
	var hl := h.length()
	var tw := 0.5                                    # 1 over the sun's side of the horizon, 0 opposite it
	if hl > 0.0001:
		tw = h.dot(_sun_h) / maxf(hl, 0.62) * 0.5 + 0.5      # (fading out toward the zenith, where there are no sides)
	var c := HZ_FAR.lerp(HZ_SIDE, smoothstep(0.0, 0.55, tw)).lerp(HZ_SUN, smoothstep(0.6, 1.0, tw))
	c = c.lerp(MID_FAR.lerp(MID_SUN, tw), smoothstep(0.02, lerpf(0.28, 0.38, tw), y))                             # pink horizon -> violet
	var side := 1.0 - absf(tw * 2.0 - 1.0)         # (1 at right angles to the sun)
	var seam := smoothstep(0.09, 0.2, y) * (1.0 - smoothstep(0.22, 0.38, y))
	c = c.lerp(SEAM, seam * (0.1 + 0.5 * side))                                                                # the teal seam between them
	c = c.lerp(TOP_FAR.lerp(TOP_SUN, tw), smoothstep(lerpf(0.2, 0.34, tw), lerpf(0.8, 0.96, tw), y))             # -> the deep top (night comes up from the east)
	for i in _pk_dir.size():
		var k := d.dot(_pk_dir[i])
		var k0 := _pk_cos[i]
		if k > k0:
			var f := (k - k0) / (1.0 - k0)
			c = c.lerp(_pk_col[i], f * f * (3.0 - 2.0 * f) * _pk_str[i])
	c = c.lerp(BELOW, smoothstep(0.0, -0.2, y))
	return c


## The dome: rings of corners, every other ring turned half a step so the triangles alternate, each corner nudged a little and painted a touch warmer or cooler
## than col() says, so the gradient looks laid on by hand and its facets show a little.
func _dome() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2611
	var b := Buf.new()
	var rows: Array[PackedVector3Array] = []
	var cols: Array[PackedColorArray] = []
	for r in RINGS + 1:
		var el := EL_MIN + (PI * 0.5 - EL_MIN) * pow(float(r) / RINGS, 1.3)      # (more rings near the horizon, where the colour changes)
		var row := PackedVector3Array()
		var crow := PackedColorArray()
		var top := r == RINGS                # (the last ring is one point, the zenith: one colour, or it shows as a pinwheel)
		for s in SEG:
			var jit := 0.0 if top else rng.randf_range(-0.16, 0.16)
			var a := TAU * (float(s) + 0.5 * float(r % 2) + jit) / SEG
			var e := el + (0.0 if (top or r == 0) else rng.randf_range(-0.012, 0.012))
			var v := dir(a, e)
			var c := col(v)
			var w := rng.randf_range(-1.0, 1.0)
			c = c.lerp(Color(1.0, 0.82, 0.86) if w > 0.0 else Color(0.62, 0.7, 1.0), absf(w) * 0.035 * cos(el))      # (less toward the top, where the triangles are slivers)
			row.append(v * R)
			crow.append(c)
		rows.append(row)
		cols.append(crow)
	for r in RINGS:
		for s in SEG:
			var s1 := (s + 1) % SEG
			if r % 2 == 0:      # the ring above is the one turned half a step
				b.tri(rows[r][s], cols[r][s], rows[r][s1], cols[r][s1], rows[r + 1][s], cols[r + 1][s])
				b.tri(rows[r][s1], cols[r][s1], rows[r + 1][s1], cols[r + 1][s1], rows[r + 1][s], cols[r + 1][s])
			else:
				b.tri(rows[r][s], cols[r][s], rows[r][s1], cols[r][s1], rows[r + 1][s1], cols[r + 1][s1])
				b.tri(rows[r][s], cols[r][s], rows[r + 1][s1], cols[r + 1][s1], rows[r + 1][s], cols[r + 1][s])
	_add(b, "res://levels/dozing_hills/dh_sky.gdshader", -100, "Dome")


# ---- the stars ---------------------------------------------------------------------------------------------------------------------------------------------------------------

## how thick the stars are in a direction, 0..1: thick at the top and in the east, thinning to none toward the horizon and the sun, with a river of them arching over the east
func _star_weight(d: Vector3, S: Vector3, M: Vector3, river: Vector3) -> float:
	var h := Vector2(d.x, d.z)
	var hl := h.length()
	var away := 0.5                                  # 1 opposite the sun, 0 on its side
	if hl > 0.0001:
		away = 0.5 - 0.5 * h.dot(_sun_h) / maxf(hl, 0.62)
	var lo := lerpf(0.6, 0.2, away)                  # (the east carries them much lower down)
	var w := smoothstep(lo - 0.06, lo + 0.34, d.y)
	w *= 1.0 - smoothstep(0.2, 0.72, d.dot(S))
	var m := d.dot(M)
	if m > cos(deg_to_rad(7.5)):
		return 0.0                                   # (none on the moon)
	w *= lerpf(0.35, 1.0, 1.0 - smoothstep(cos(deg_to_rad(22.0)), cos(deg_to_rad(9.0)), m))      # few in its glow
	var rv := d.dot(river)
	w *= 0.42 + 1.1 * exp(-rv * rv / 0.02)
	return clampf(w, 0.0, 1.0)


## Stars: small polygons, never a texture. Most are a quad about a pixel and a half of the 360-line output across (squared to the horizon, so they land as pixels),
## some are diamonds, a few are four-pointed. Each carries its own twinkle phase and depth in its UV for the vertex shader.
func _stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8128
	var b := Buf.new()
	var S := DozingHillsLevel.SUN_DIR.normalized()
	var M := DozingHillsLevel.MOON_DIR.normalized()
	var river := dir(_sun_az, deg_to_rad(28.0))      # the river of stars is the great circle at right angles to this: it tips over away from the sun
	var tints: Array[Color] = [Color("fff8ea"), Color("fff8ea"), Color("d6e4ff"), Color("ffe0ee"), Color("ffeeb4")]
	var rr := R * 0.985
	var n := 0
	for i in 2400:
		var y := rng.randf_range(0.1, 1.0)
		var a := rng.randf() * TAU
		var pick := rng.randf()
		var kind := rng.randf()
		var bright := rng.randf()
		var tint := tints[rng.randi() % tints.size()]
		var ph := rng.randf()
		var d := Vector3(sqrt(1.0 - y * y) * sin(a), y, sqrt(1.0 - y * y) * cos(a))
		var w := _star_weight(d, S, M, river)
		if pick > w * 0.75:
			continue
		n += 1
		var t := Vector3.UP.cross(d)
		t = t.normalized() if t.length() > 0.02 else Vector3.RIGHT
		var u := d.cross(t)
		var at := d * rr
		var fade := smoothstep(0.0, 0.3, w)          # (they come in faint at the edge of where they live)
		if kind > 0.955:
			# a bright one: four points and a core
			var core := rr * 0.003
			var arm := rr * rng.randf_range(0.0095, 0.014)
			var cc := Color(1.0, 1.0, 1.0, 1.0)
			var ce := Color(tint.r, tint.g, tint.b, 0.0)
			var tw := Vector2(ph, 0.3)
			for q in 4:
				var ax := (t if q % 2 == 0 else u) * (1.0 if q < 2 else -1.0)
				var sd := (u if q % 2 == 0 else t) * core
				b.tri(at + sd, cc, at + ax * arm, ce, at - sd, cc, 0.0, tw)
			_star_quad(b, at, t * core, u * core, Color(1.0, 1.0, 1.0, 1.0), tw)
		elif kind > 0.76:
			# a diamond
			var hs := rr * rng.randf_range(0.0028, 0.0036)
			var cd := Color(tint.r, tint.g, tint.b, lerpf(0.75, 1.0, bright) * fade)
			var tw2 := Vector2(ph, 0.45)
			b.tri(at + t * hs, cd, at + u * hs, cd, at - t * hs, cd, 0.0, tw2)
			b.tri(at - t * hs, cd, at - u * hs, cd, at + t * hs, cd, 0.0, tw2)
		else:
			var hq := rr * rng.randf_range(0.0019, 0.0025)
			var cq := Color(tint.r, tint.g, tint.b, lerpf(0.4, 0.9, bright) * fade)
			_star_quad(b, at, t * hq, u * hq, cq, Vector2(ph, 0.6))
	_add(b, "res://levels/dozing_hills/dh_sky_alpha.gdshader", -99, "Stars")
	stars = n


func _star_quad(b: Buf, at: Vector3, t: Vector3, u: Vector3, c: Color, tw: Vector2) -> void:
	b.tri(at - t - u, c, at + t - u, c, at + t + u, c, 0.0, tw)
	b.tri(at - t - u, c, at + t + u, c, at - t + u, c, 0.0, tw)


# ---- the moon ---------------------------------------------------------------------------------------------------------------------------------------------------------

func _lights() -> void:
	var b := Buf.new()
	_moon(b)      # (the sun is down: only its afterglow, painted into the dome)
	_add(b, "res://levels/dozing_hills/dh_sky_alpha.gdshader", -98, "Lights")


## a fan of `seg` triangles round `at`, facing the middle of the dome: one colour in the middle, one at the rim
func _disc(b: Buf, at: Vector3, r: float, c_mid: Color, c_edge: Color, seg: int, turn: float = 0.0) -> void:
	var f := at.normalized()
	var t := f.cross(Vector3.UP).normalized()
	var u := t.cross(f)
	for s in seg:
		var a0 := turn + TAU * s / seg
		var a1 := turn + TAU * (s + 1) / seg
		b.tri(at, c_mid, at + (t * cos(a1) + u * sin(a1)) * r, c_edge, at + (t * cos(a0) + u * sin(a0)) * r, c_edge)


## a flat ring round `at` from r0 to r1, with a colour on each edge
func _ring(b: Buf, at: Vector3, r0: float, r1: float, c0: Color, c1: Color, seg: int) -> void:
	var f := at.normalized()
	var t := f.cross(Vector3.UP).normalized()
	var u := t.cross(f)
	for s in seg:
		var a0 := TAU * s / seg
		var a1 := TAU * (s + 1) / seg
		var d0 := t * cos(a0) + u * sin(a0)
		var d1 := t * cos(a1) + u * sin(a1)
		b.tri(at + d0 * r0, c0, at + d1 * r0, c0, at + d1 * r1, c1)
		b.tri(at + d0 * r0, c0, at + d1 * r1, c1, at + d0 * r1, c1)


## The moon: a glow, a soft ring a way out, a disc shaded warm on the side the sun is and lilac on the other (two rings of corners, so it reads round), three soft
## seas and five craters, each a pale disc with a darker one set on it toward the sun, which leaves a lit crescent on the far wall.
func _moon(b: Buf) -> void:
	var d := DozingHillsLevel.MOON_DIR.normalized()
	var at := d * (R * 0.95)
	var t := d.cross(Vector3.UP).normalized()
	var u := t.cross(d)
	var rm := R * 0.15      # (big, as the PS1 Spyro night moons are)
	var S := DozingHillsLevel.SUN_DIR.normalized()
	var sl := Vector2(S.dot(t), S.dot(u)).normalized()      # which way the sun is across its face
	_disc(b, at, R * 0.36, Color(0.62, 0.68, 1.0, 0.4), Color(0.6, 0.62, 1.0, 0.0), 24)
	var ring := Color(0.86, 0.84, 1.0, 0.0)
	var ring_mid := Color(0.86, 0.84, 1.0, 0.2)
	_ring(b, at, rm * 2.05, rm * 2.3, ring, ring_mid, 28)
	_ring(b, at, rm * 2.3, rm * 2.6, ring_mid, ring, 28)
	# the disc
	var lit := Color("fbfaff")
	var mid := Color("dfe2fa")
	var shade := Color("a8acdc")
	var seg := 20
	var at1 := at * 0.997
	var inner: Array = []
	var outer: Array = []
	for s in seg + 1:
		var a := TAU * s / seg
		var n := Vector2(cos(a), sin(a))
		var k := n.dot(sl)
		var dv := t * n.x + u * n.y
		inner.append([at1 + dv * rm * 0.6 + (t * sl.x + u * sl.y) * rm * 0.06, _moon_shade(k * 0.45, lit, mid, shade)])
		outer.append([at1 + dv * rm, _moon_shade(k, lit, mid, shade)])
	var cmid := mid.lerp(lit, 0.4)
	var pc := at1 + (t * sl.x + u * sl.y) * rm * 0.06
	for s in seg:
		b.tri(pc, cmid, inner[s][0], inner[s][1], inner[s + 1][0], inner[s + 1][1])
		b.tri(inner[s][0], inner[s][1], outer[s][0], outer[s][1], outer[s + 1][0], outer[s + 1][1])
		b.tri(inner[s][0], inner[s][1], outer[s + 1][0], outer[s + 1][1], inner[s + 1][0], inner[s + 1][1])
	# the seas: soft darker patches
	var at2 := at * 0.995
	var sea := Color("b4b8e4")
	for m: Array in [[-0.3, 0.26, 0.34, 0.5], [0.24, 0.02, 0.27, 2.1], [-0.02, -0.42, 0.24, 4.0], [0.3, 0.5, 0.2, 1.0]]:
		_disc(b, at2 + (t * float(m[0]) + u * float(m[1])) * rm, rm * float(m[2]), Color(sea.r, sea.g, sea.b, 0.85), Color(sea.r, sea.g, sea.b, 0.0), 7, float(m[3]))
	# the craters
	var at3 := at * 0.993
	for cr: Array in [[0.5, 0.3, 0.12], [-0.52, -0.2, 0.1], [0.3, -0.5, 0.13], [-0.2, 0.64, 0.075], [0.66, -0.12, 0.065], [-0.62, 0.3, 0.06]]:
		var p := at3 + (t * float(cr[0]) + u * float(cr[1])) * rm
		var cr_r := rm * float(cr[2])
		var off := (t * sl.x + u * sl.y) * cr_r * 0.3
		_disc(b, p - off, cr_r, Color("fbfcff"), Color("eceefc"), 8)
		_disc(b, p + off * 0.4, cr_r * 0.88, Color("a4a8d8"), Color("c4c8ec"), 8)


func _moon_shade(k: float, lit: Color, mid: Color, shade: Color) -> Color:
	return mid.lerp(lit, smoothstep(0.0, 0.9, k)) if k >= 0.0 else mid.lerp(shade, smoothstep(0.0, -0.9, k))


# ---- the clouds --------------------------------------------------------------------------------------------------------------------------------------------------------------

## Where everything is, chosen by hand, in degrees: azimuth 0 is north (+Z, the way the level runs) and grows toward the moon's side (+X); the sun is at about -57
## and 21 up, the moon at about 45 and 38 up. Heaviest and warmest round the sun, with one tower between the sun and the north much bigger than anything else;
## the stretch round the moon is left clear above 12 degrees; sizes differ a lot and the gaps are uneven, so it never reads as wallpaper. Painted back to front:
## the banks, the bands, then the stacks.
func _clouds() -> void:
	var b := Buf.new()
	# banks low on the horizon: [from, to, base, height, seed]
	_bank(b, -108.0, -24.0, 2.0, 11.0, 11)       # under the sun, the biggest
	_bank(b, 0.0, 40.0, 2.0, 7.5, 12)            # north to north-north-east
	_bank(b, 56.0, 112.0, 2.0, 6.0, 13)          # under the moon's side, low and quiet
	_bank(b, 140.0, 216.0, 2.0, 10.0, 14)        # the south
	_bank(b, -164.0, -122.0, 2.0, 8.0, 15)       # the south-west
	# thin bands: [from, span, elevation, thickness, seed]
	_band(b, -98.0, 52.0, 14.0, 1.1, 21)
	_band(b, -78.0, 44.0, 19.3, 0.8, 22)         # across the foot of the sun
	_band(b, -118.0, 40.0, 27.0, 1.0, 23)
	_band(b, -40.0, 34.0, 33.0, 0.9, 24)
	_band(b, -16.0, 46.0, 10.5, 0.9, 25)
	_band(b, 26.0, 40.0, 13.0, 0.7, 26)          # one wisp far under the moon
	_band(b, 92.0, 50.0, 17.0, 1.0, 27)
	_band(b, 150.0, 62.0, 30.0, 1.2, 28)
	_band(b, -172.0, 44.0, 20.0, 0.9, 29)
	# (user, 2026-11-30, the PS1 Spyro night skies: long streaks of cloud, not heaped cumulus; the stacks are gone and more, longer bands took their place)
	_band(b, -60.0, 90.0, 23.0, 1.3, 41)
	_band(b, 10.0, 70.0, 26.0, 1.1, 42)
	_band(b, 60.0, 80.0, 36.0, 1.4, 43)
	_band(b, -150.0, 80.0, 40.0, 1.3, 44)
	_band(b, 120.0, 70.0, 22.0, 1.0, 45)
	_band(b, -30.0, 60.0, 44.0, 1.2, 46)
	_band(b, 180.0, 70.0, 12.0, 1.0, 47)
	_add(b, "res://levels/dozing_hills/dh_sky_alpha.gdshader", -97, "Clouds")


## a cloud colour: `k` is one of CL_HI, CL_BODY, CL_LO; w is how near the sun the cloud is (0 far, 1 near)
func _pal(k: Array[Color], w: float) -> Color:
	return k[0].lerp(k[1], w * 2.0) if w < 0.5 else k[1].lerp(k[2], w * 2.0 - 1.0)


## the three tones of a puff by how a corner faces the light (l: 1 straight at it, -1 away)
func _tone(l: float, hi: Color, body: Color, lo: Color) -> Color:
	return body.lerp(hi, smoothstep(0.05, 0.65, l)) if l >= 0.0 else body.lerp(lo, smoothstep(-0.1, -0.75, l))


## One puff of a cloud: a chunky polygon round (x, y) (degrees off the cloud's anchor, x to your right as you face it, y up). A big one (two = true) is two rings
## of corners: an inner polygon in the body colour, and a rim painted by which way each corner faces, the lit colour toward the sun, the underside's away from
## it. A small one is a single fan. Corners under the cloud's base are pulled up onto it, flat, and take the underside's colour. `dim` holds back the light
## (the puffs in the cloud's own shade). Each puff is a touch lighter or darker than the next, so they part as planes.
func _puff(b: Buf, cl: Cloud, x: float, y: float, rx: float, ry: float, rng: RandomNumberGenerator, dim: float = 0.0, two: bool = true) -> void:
	var caz := cl.az - deg_to_rad(x) / cos(cl.el)
	var cel := cl.el + deg_to_rad(maxf(y, cl.base))
	# where the sun is from here, in the cloud's own flat picture, with some of straight up mixed in so tops stay lighter than undersides
	var L := Vector2(-wrapf(_sun_az - caz, -PI, PI) * cos(cel), _sun_el - cel)
	L = L.normalized() if L.length() > 0.001 else Vector2(0.0, 1.0)
	L = (L + Vector2(0.0, 0.55)).normalized()
	var w := 1.0 - smoothstep(0.25, 1.9, acos(clampf(dir(caz, cel).dot(DozingHillsLevel.SUN_DIR.normalized()), -1.0, 1.0)))
	var hi := _pal(CL_HI, w)
	var body := _pal(CL_BODY, w)
	var lo := _pal(CL_LO, w)
	if cl.haze > 0.0:
		var sky := col(dir(caz, deg_to_rad(5.0)))
		hi = hi.lerp(sky, cl.haze * 0.5)
		body = body.lerp(sky, cl.haze)
		lo = lo.lerp(sky, cl.haze)
	var shift := rng.randf_range(-1.0, 1.0)
	body = body.lerp(hi, shift * 0.16) if shift > 0.0 else body.lerp(lo, -shift * 0.14)
	body = body.lerp(lo, dim)
	var n := 7
	if two:
		n = 8 + (rng.randi() % 3)
	var ph := rng.randf() * TAU
	var c0 := Vector2(x, y)
	var ci := c0 - L * minf(rx, ry) * 0.13
	ci.y = maxf(ci.y, cl.base + ry * 0.3)
	var po: Array[Vector3] = []
	var co: Array[Color] = []
	var pin: Array[Vector3] = []
	var cin: Array[Color] = []
	for i in n:
		var a := ph + TAU * i / n
		var nrm := Vector2(cos(a), sin(a))
		var k := rng.randf_range(0.86, 1.12)
		var l := nrm.dot(L) - dim
		var p := c0 + Vector2(nrm.x * rx, nrm.y * ry) * k
		var c := _tone(l, hi, body, lo)
		if p.y < cl.base:
			p.y = cl.base + rng.randf_range(-0.1, 0.1)
			c = lo.lerp(body, 0.12)
			c.a = cl.base_a
		po.append(_at(cl, p))
		co.append(c)
		if two:
			var q := ci + Vector2(nrm.x * rx, nrm.y * ry) * (0.56 * k)
			var cq := _tone(l * 0.35, hi, body, lo)
			if q.y < cl.base + ry * 0.2:
				q.y = cl.base + ry * 0.2
				cq = body.lerp(lo, 0.6)
				cq.a = lerpf(cl.base_a, 1.0, 0.6)
			pin.append(_at(cl, q))
			cin.append(cq)
	var pm := _at(cl, ci)
	for i in n:
		var j := (i + 1) % n
		if two:
			b.tri(pm, body, pin[i], cin[i], pin[j], cin[j], FACET)
			b.tri(pin[i], cin[i], po[i], co[i], po[j], co[j], FACET)
			b.tri(pin[i], cin[i], po[j], co[j], pin[j], cin[j], FACET)
		else:
			b.tri(pm, body, po[i], co[i], po[j], co[j], FACET)


## a cloud's own flat picture (degrees off its anchor, x to your right as you face it) onto the dome
func _at(cl: Cloud, p: Vector2) -> Vector3:
	return dir(cl.az - deg_to_rad(p.x) / cos(cl.el), cl.el + deg_to_rad(p.y)) * cl.rr


## Paints a list of puffs [x, y, rx, ry, dim], the one nearest the sun first: each next one lays its lit rim over its neighbour's shaded side, which is what parts
## one billow from the next.
func _paint(b: Buf, cl: Cloud, puffs: Array, rng: RandomNumberGenerator, two_over: float = 1.5) -> void:
	var toward := -wrapf(_sun_az - cl.az, -PI, PI)      # (the sun to your right: positive)
	puffs.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) * toward > float(q[0]) * toward)
	for p: Array in puffs:
		var r := minf(float(p[2]), float(p[3]))
		_puff(b, cl, float(p[0]), float(p[1]), float(p[2]), float(p[3]), rng, float(p[4]), r > two_over)


## A bank low on the horizon, from azimuth a0 to a1: a back row of big flattened puffs along a rolling top, and a lower row in front of it in its shade. Its
## foot fades out into the haze, and its colours sit part-way into the sky's, so it reads as far off.
func _bank(b: Buf, a0: float, a1: float, el: float, h: float, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var cl := Cloud.new()
	cl.az = deg_to_rad((a0 + a1) * 0.5)
	cl.el = deg_to_rad(el)
	cl.base_a = 0.0
	cl.haze = 0.35
	cl.rr = R * 0.96
	var span := absf(a1 - a0)
	var hw := span * 0.5
	var peak := rng.randf_range(-0.4, 0.4) * hw
	var roll := rng.randf_range(0.0, TAU)
	for row in 2:
		var hh := h * (1.0 if row == 0 else 0.5)
		var puffs: Array = []
		var x := -hw * (1.0 if row == 0 else 0.82)      # (the front row stops short of the ends, which thin out to the back row alone)
		while x < hw * (1.0 if row == 0 else 0.82):
			var u := x / hw
			var env := pow(maxf(1.0 - u * u, 0.0), 0.45) * lerpf(0.5, 1.0, 1.0 - minf(absf(x - peak) / hw, 1.0)) * (0.8 + 0.2 * sin(x * 0.45 + roll + row * 2.0))
			var r := maxf(hh * 0.5 * env * rng.randf_range(0.85, 1.15), 0.7 if row == 0 else 1.0)
			var rx := r * (rng.randf_range(1.7, 2.4) if row == 0 else rng.randf_range(2.4, 3.3))
			puffs.append([x, r * 0.85, rx, r, 0.0 if row == 0 else 0.22])
			x += rx * rng.randf_range(0.75, 1.05)
		_paint(b, cl, puffs, rng, 2.4)      # (far off and hazy: only its biggest puffs get the two rings)


## A thin band: a long strip of a few kinked quads, tapering and fading at both ends, the sunset's light under it and the body colour on top.
func _band(b: Buf, a0: float, span: float, el: float, th: float, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var S := DozingHillsLevel.SUN_DIR.normalized()
	var n := 7
	var lo: Array[Vector3] = []
	var hi: Array[Vector3] = []
	var clo: Array[Color] = []
	var chi: Array[Color] = []
	for k in n + 1:
		var u := float(k) / n
		var a := deg_to_rad(a0 + span * u)
		var e := deg_to_rad(el + rng.randf_range(-0.35, 0.35) + 0.6 * sin(u * 5.0 + sd))
		var ht := deg_to_rad(th * pow(sin(u * PI), 0.7) * rng.randf_range(0.7, 1.2))
		var d := dir(a, e)
		var w := 1.0 - smoothstep(0.25, 1.9, acos(clampf(d.dot(S), -1.0, 1.0)))
		var under := _pal(CL_HI, w)
		var over := _pal(CL_BODY, w).lerp(_pal(CL_HI, w), 0.25)
		var alpha := sin(u * PI)
		lo.append(dir(a, e - ht) * (R * 0.95))
		hi.append(dir(a, e + ht * 0.8) * (R * 0.95))
		clo.append(Color(under.r, under.g, under.b, alpha * 0.92))
		chi.append(Color(over.r, over.g, over.b, alpha * 0.8))
	for k in n:
		b.tri(lo[k], clo[k], hi[k], chi[k], lo[k + 1], clo[k + 1], 0.3)
		b.tri(lo[k + 1], clo[k + 1], hi[k], chi[k], hi[k + 1], chi[k + 1], 0.3)


func _add(b: Buf, shader: String, priority: int, nm: String) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load(shader)
	mat.render_priority = priority
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = b.mesh()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 16384.0
	add_child(mi)
	@warning_ignore("integer_division")
	tris += b.v.size() / 3
