class_name GointSkyline
extends RefCounted
## The rest of GOINT CITY as it is seen from the slice: the Standard and Basic rings (rounded blocks between the spokes), a crowd of towers rising out of them that grows taller toward
## the edge of the city (the far versions of goint_towers.gd: 2026-11-23, the Ratchet & Clank pass, where the first slice had plain banded blocks and nine round towers), GOINT Life
## Assurance's headquarters (a colossal ring standing on edge: the O of GOINT, a giant mirror ball hanging in it) and low hills on the horizon. The blocks' walls are one band of the far
## shader each (goint_far.gdshader draws the floors). Nothing out here is walkable yet: the plan (docs/goint_city.md) builds it for real later.

const HQ_BEARING := 1.05          # radians from +z: off to the right of the slice's view up the boulevard, clear of the statue
const HQ_DIST := 760.0
const HQ_R := 120.0               # to the ring's middle line
const HQ_TUBE := 21.0


const KINDS := [GointTowers.Kind.POD, GointTowers.Kind.STACK, GointTowers.Kind.RINGS, GointTowers.Kind.BULB, GointTowers.Kind.SAIL, GointTowers.Kind.STACK, GointTowers.Kind.POD,
	GointTowers.Kind.DISCO]


static func build(kit: GointKit, lv: GointCityLevel, rng_seed: int = 5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var mats := lv.gl.mats
	var bs := GointCorner.spoke_bearings()
	# the rings of blocks: [inner radius, depth, floors min, floors max, gap from the spoke axis, tower heights min, max]
	for ring: Array in [[470.0, 30.0, 2, 4, 34.0, 70.0, 120.0], [545.0, 34.0, 2, 5, 34.0, 90.0, 150.0], [640.0, 40.0, 2, 4, 40.0, 110.0, 190.0], [740.0, 36.0, 2, 4, 40.0, 130.0, 230.0]]:
		var r0: float = ring[0]
		var dep: float = ring[1]
		for i in 6:
			var b0 := bs[i]
			var b1 := b0 + TAU / 6.0
			var gap: float = ring[4]
			var a0 := b0 + asin(gap / r0)
			var a1 := b1 - asin(gap / r0)
			# cut each crescent into two or three blocks with side streets between
			var cuts := 2 + rng.randi() % 2
			for k in cuts:
				var s0 := lerpf(a0, a1, float(k) / cuts) + (0.0 if k == 0 else 14.0 / r0)
				var s1 := lerpf(a0, a1, float(k + 1) / cuts)
				var poly := PackedVector2Array()
				poly.append_array(GointKit.arc(Vector2.ZERO, r0, s0, s1, 8.0))
				poly.append_array(GointKit.arc(Vector2.ZERO, r0 + dep, s1, s0, 8.0))
				var loop := GointKit.rounded(poly, 9.0, 4.0)
				var floors := rng.randi_range(ring[2], ring[3])
				_block(kit, loop, floors)
				# a tower or two on most blocks, clear of the HQ
				var mid := (s0 + s1) * 0.5
				if absf(wrapf(mid - HQ_BEARING, -PI, PI)) < 0.22:
					continue
				var top := GointArch.H_GROUND + floors * GointArch.H_FLOOR + GointArch.BAND + 0.15
				var count := 1 + (1 if (s1 - s0) * r0 > 70.0 and rng.randf() < 0.6 else 0)
				for t in count:
					if rng.randf() < 0.15:
						continue
					var a := lerpf(s0, s1, (float(t) + 0.5) / count + rng.randf_range(-0.08, 0.08))
					var d := r0 + dep * 0.5
					var rr := minf(dep * 0.5 - 2.5, rng.randf_range(8.0, 14.0))
					var kind: int = KINDS[rng.randi() % KINDS.size()]
					GointTowers.tower(kit, lv, Vector3(sin(a) * d, top, cos(a) * d), kind, rng.randf_range(ring[5], ring[6]), rr, rng, true)
	_hq(kit, lv)
	kit.flush(lv, mats, "Skyline", false)
	_hills(kit, rng)
	kit.flush(lv, mats, "Hills", false, false)


## a far block: an arcade of glass, a wall of floors, a roof
static func _block(kit: GointKit, loop: PackedVector2Array, floors: int) -> void:
	var top := GointArch.H_GROUND + floors * GointArch.H_FLOOR + GointArch.BAND
	kit.sweep(&"far", loop, PackedVector3Array([Vector3(-0.2, 0.0, 0.7), Vector3(-0.2, top, 1.0)]), true, Color.WHITE, 0.15)
	kit.cap(&"roof", GointKit.offset(loop, -0.2, true), top + 0.15, true, Color.WHITE)


## GOINT Life Assurance headquarters: a ring standing on edge, its foot set in a podium, floors of glass running round it, and in the O a giant mirror ball hanging on a gold rod
static func _hq(kit: GointKit, lv: GointCityLevel) -> void:
	var c := Vector2(sin(HQ_BEARING), cos(HQ_BEARING)) * HQ_DIST
	var facing := HQ_BEARING + PI * 0.5            # the ring's plane faces the plaza
	var ax := Vector3(cos(HQ_BEARING), 0.0, -sin(HQ_BEARING))     # in its plane, across the view
	var up := Vector3.UP
	var nrm := Vector3(sin(HQ_BEARING), 0.0, cos(HQ_BEARING))     # its plane's normal (toward and away from the plaza)
	var centre := Vector3(c.x, HQ_R + HQ_TUBE * 0.4, c.y)
	var p := kit.part(&"far_hq")
	var segs := 72
	var sides := 16
	var base := p.pos.size()
	for i in segs + 1:
		var t := TAU * float(i) / segs
		var mid := centre + (ax * cos(t) + up * sin(t)) * HQ_R
		var out := (ax * cos(t) + up * sin(t))
		for k in sides:
			var s := TAU * float(k) / sides
			var n := out * cos(s) + nrm * sin(s)
			p.add(mid + n * HQ_TUBE, n, Vector3.UP.cross(n).normalized() if absf(n.y) < 0.99 else Vector3.RIGHT, Vector2(t * HQ_R, s * HQ_TUBE), Color.WHITE)
	for i in segs:
		for k in sides:
			var a0 := base + i * sides + k
			var a1 := base + i * sides + (k + 1) % sides
			var b0 := a0 + sides
			var b1 := a1 + sides
			var fn := p.nrm[a0] + p.nrm[b1]
			p.tri(a0, b0, b1, fn)
			p.tri(a0, b1, a1, fn)
	# the podium it stands in
	var pod := GointKit.rounded(PackedVector2Array([Vector2(-70, -40), Vector2(70, -40), Vector2(70, 40), Vector2(-70, 40)]), 30.0, 6.0)
	var turned := PackedVector2Array()
	for q in pod:
		turned.append(c + Vector2(q.x * cos(facing) + q.y * sin(facing), -q.x * sin(facing) + q.y * cos(facing)))
	_block(kit, GointKit.loop_out(turned), 5)
	var ball := 56.0
	var inner := HQ_R - HQ_TUBE
	kit.lathe(&"gold", centre + Vector3(0, ball - 2.0, 0), PackedVector3Array([Vector3(6.0, 0.0, 1.0), Vector3(2.2, 4.0, 1.0), Vector3(2.2, inner - ball + 4.0, 1.0)]), 16, Color.WHITE)
	GointTowers.disco_ball(lv, centre, ball, true, &"disco_big")


## low hills all round the horizon, lost in the haze
static func _hills(kit: GointKit, rng: RandomNumberGenerator) -> void:
	var p := kit.part(&"hill")
	var n := 180
	var base := p.pos.size()
	var phase := rng.randf() * TAU
	for i in n + 1:
		var a := TAU * float(i) / n
		var h := 60.0 + 70.0 * (0.5 + 0.5 * sin(a * 3.0 + phase)) * (0.6 + 0.4 * sin(a * 7.0 + phase * 2.0)) + 25.0 * sin(a * 13.0)
		var d := Vector3(sin(a), 0.0, cos(a))
		p.add(d * 3100.0 + Vector3.UP * -2.0, -d, Vector3.UP, Vector2(a, 0.0), Color.WHITE)
		p.add(d * 3300.0 + Vector3.UP * h, (-d + Vector3.UP * 0.6).normalized(), Vector3.UP, Vector2(a, 1.0), Color.WHITE)
	for i in n:
		var a0 := base + i * 2
		var b0 := a0 + 2
		p.tri(a0, b0, b0 + 1, p.nrm[a0])
		p.tri(a0, b0 + 1, a0 + 1, p.nrm[a0])
