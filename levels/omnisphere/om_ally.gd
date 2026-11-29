class_name OmAlly
extends RefCounted
## OMNISPHERE: JUNIPER FIGHTS ON YOUR SIDE. New (user, 2026-11-20): his current used to be a hazard to PROG (a floor that shocked you for standing on it, surges down the conduit, arcs that armoured the guards). Now it is only ever a weapon pointed at FOINT, and it grows with every arm you free: a freed LOWER arm slams whoever walks into his reach, a freed UPPER arm throws bolts at whoever is on you, a cuff coming off sends a NOVA across the room, and once he walks, his feet finish what they land on. Nothing in this file can hurt PROG. It also draws every one of his bolts (one ribbon mesh, rebuilt a few times a second).

const SLAM_REACH := 16.0
const SLAM_R := 9.0
const SLAM_DMG := 500.0
const CAST_DMG := 130.0
const CAST_RANGE := 110.0
const STOMP_R := 7.5
const STOMP_DMG := 450.0
const SKY_DMG := 150.0


class Zap:
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var arm := -1      # >= 0: it leaves this arm's hand, wherever that is now; -2: his chest
	var to: Robot = null      # it follows him while he stands
	var to_y := 1.2
	var t := 0.0
	var dur := .34
	var w := .42


var jun: OmJuniper
var sets: OmSets
var audio: OmAudio
var W: World
var ribbon: OmRibbon      # the white core of every bolt...
var glow: OmRibbon      # ...and the wide green one under it
var light: OmniLight3D
var zaps: Array[Zap] = []
var on := false
var rate := 1.0      # 1 = the drum's pace; the belt and the podium run him hotter
var slam_t := 2.5
var cast_t := 1.5
var re_t := 0.0
var flash := 0.0
var kills := 0
var sky_T: OmProp = null      # a gunship he may throw at as well: the level sets it, and says where it is
var sky_pos := Callable()


func _init(lv: ExportedLevel, p_jun: OmJuniper, p_sets: OmSets, p_audio: OmAudio) -> void:
	jun = p_jun
	sets = p_sets
	audio = p_audio
	W = lv.world
	var root := Node3D.new()
	root.name = "OmAlly"
	lv.add_child(root)
	glow = OmRibbon.new(root, 0x38e890, .4)
	ribbon = OmRibbon.new(root, 0xeafff6)
	light = OmniLight3D.new()
	light.light_color = MsKit.srgb(0xb8ffe8)
	light.omni_range = 60.0
	light.light_energy = 0.0
	root.add_child(light)


func chest() -> Vector3:
	return jun.group.position + Vector3(0, 11.0, 0)


func _alive(r: Robot) -> bool:
	return not r.dead and not r.gone


## one bolt, drawn for a moment: from an arm's hand (arm >= 0), his chest (arm -2) or a fixed point (a), to a robot or a fixed point (b)
func zap(arm: int, a: Vector3, to: Robot, b: Vector3, w: float = .42, dur: float = .34) -> void:
	var z := Zap.new()
	z.arm = arm
	z.a = a
	z.to = to
	z.b = b
	if to != null:
		z.to_y = .4 if to.drone else (to.h if to.h != 0.0 else 1.8) * .6
	z.w = w
	z.dur = dur
	zaps.append(z)
	re_t = 0.0


func _hit(r: Robot, dmg: float, from: Vector3, kb: float, C: Combat) -> void:
	var was := r.dead
	C.damage(r, dmg, {"x": from.x, "z": from.z}, kb)
	var p := Vector3(r.x, r.y + 1.0, r.z)
	Game.fx.sparks(p, 26, 9.0, null, 0xc8fff0)
	if r.dead and not was:
		kills += 1
		Game.fx.explosion(p, 1.8)


## A NOVA: a cuff came off and what he was holding in goes out across the room. Every FOINT body within radius takes dmg; PROG takes nothing
func nova(dmg: float, radius: float, C: Combat) -> void:
	var c := chest()
	var jp := jun.group.position
	if C != null:
		for r: Robot in C.enemies.robots:
			if _alive(r) and U.hyp(r.x - jp.x, r.z - jp.z) < radius:
				zap(-2, c, r, Vector3.ZERO, .55, .7)
				_hit(r, dmg, jp, 9.0, C)
	for k in 14:      # and the rest of it goes to ground round him
		var a := randf() * TAU
		var d := radius * (.25 + randf() * .6)
		var x := jp.x + cos(a) * d
		var z := jp.z + sin(a) * d
		var gy := W.ground_height(x, z, .3, jp.y + 6.0)
		if gy > -INF:
			zap(-2, c, null, Vector3(x, gy, z), .34, .4 + k * .035)
			Game.fx.sparks(Vector3(x, gy + .2, z), 12, 7.0, null, 0xc8fff0)
	var gy0 := W.ground_height(jp.x + 6.0, jp.z, .3, jp.y + 3.0)
	var fy := (gy0 if gy0 > -INF else jp.y) + .15
	Game.fx.ripple(jp.x, fy, jp.z, radius, .75, .6)
	sets.after(.16, func() -> void: Game.fx.ripple(jp.x, fy, jp.z, radius * .7, .7, .4))
	Game.fx.shake = maxf(Game.fx.shake, 1.5)
	flash = 1.0
	audio.play("bolt")
	audio.play("junSurge")


## his foot came down at p (the walk's stomp): whatever FOINT had standing there is finished
func stomp(p: Vector3, C: Combat) -> void:
	if C == null:
		return
	for r: Robot in C.enemies.robots:
		if _alive(r) and not r.drone and U.hyp(r.x - p.x, r.z - p.z) < STOMP_R and absf(r.y - p.y) < 6.0:
			_hit(r, STOMP_DMG, p, 12.0, C)


func _free(i: int) -> bool:
	return jun.arms[i].free > .9


func _try_slam(C: Combat) -> bool:
	var jp := jun.group.position
	var yaw := jun.group.rotation.y
	var best: Robot = null
	var bd := SLAM_REACH
	for r: Robot in C.enemies.robots:
		if not _alive(r) or r.drone or r.dev_passive:
			continue
		var d := U.hyp(r.x - jp.x, r.z - jp.z)
		if d < bd and r.y - jp.y > -6.0 and r.y - jp.y < 8.0:
			bd = d
			best = r
	if best == null:
		return false
	var lx := (best.x - jp.x) * cos(yaw) - (best.z - jp.z) * sin(yaw)      # > 0: on his left
	var pick := -1
	for i: int in [2, 3]:
		if _free(i) and jun.arms[i].slam_t <= 0.0 and (pick < 0 or jun.arms[i].s * lx > 0.0):
			pick = i
	if pick < 0:
		return false
	jun.slam(pick)
	var A := jun.arms[pick]
	var victim := best
	sets.after(.55, func() -> void:
		var hp := jun.hand_world(A)
		var gy := W.ground_height(hp.x, hp.z, .5, hp.y + 4.0)
		var at := Vector3(hp.x, (gy if gy > -INF else hp.y) + .4, hp.z)
		sets.boom(at.x, at.y, at.z, 6.5, 0.0, {"harmless": true})
		Game.fx.ripple(at.x, at.y - .25, at.z, SLAM_R, .5, .5)
		var C2: Combat = Game.combat
		if C2 == null:
			return
		for r: Robot in C2.enemies.robots:
			if _alive(r) and not r.drone and (r == victim or U.hyp(r.x - at.x, r.z - at.z) < SLAM_R) and U.hyp(r.x - jun.group.position.x, r.z - jun.group.position.z) < SLAM_REACH + 4.0:
				_hit(r, SLAM_DMG, jun.group.position, 11.0, C2))
	return true


func _try_cast(P: Player, C: Combat) -> bool:
	var pick := -1
	for i: int in [0, 1]:
		if _free(i) and jun.arms[i].cast_t <= 0.0:
			pick = i
	if pick < 0:
		return false
	var jp := jun.group.position
	var best: Robot = null
	var bs := -1e9
	for r: Robot in C.enemies.robots:
		if not _alive(r) or r.dev_passive or U.hyp(r.x - jp.x, r.z - jp.z) > CAST_RANGE:
			continue
		var s := randf() * 6.0 + (22.0 if r.drone else 0.0) - (14.0 if r.heavy else 0.0)
		if P != null:
			s += maxf(0.0, 42.0 - U.hyp(r.x - P.x, r.z - P.z))      # the ones on PROG first
		if s > bs:
			bs = s
			best = r
	if sky_T != null and not sky_T.dead and sky_pos.is_valid() and (best == null or randf() < .45) and (sky_pos.call() as Vector3).distance_to(chest()) < CAST_RANGE:
		jun.cast(pick)
		sets.after(.32, func() -> void:
			if sky_T == null or sky_T.dead or not sky_pos.is_valid():
				return
			var sp: Vector3 = sky_pos.call()
			zap(pick, Vector3.ZERO, null, sp, .6, .42)
			sky_T.hp -= SKY_DMG
			Game.fx.explosion(sp, 2.6)
			Game.fx.sparks(sp, 60, 16.0, null, 0xc8fff0)
			flash = maxf(flash, .8)
			audio.play("bolt"))
		return true
	if best == null:
		return false
	jun.cast(pick)
	var victim := best
	sets.after(.32, func() -> void:
		var C2: Combat = Game.combat
		if C2 == null or not _alive(victim):
			return
		zap(pick, Vector3.ZERO, victim, Vector3.ZERO)
		_hit(victim, CAST_DMG, jun.group.position, 6.0, C2)
		flash = maxf(flash, .5)
		audio.play_at("arc", Vector3(victim.x, victim.y + 1.0, victim.z)))
	return true


func reset() -> void:
	on = false
	rate = 1.0
	slam_t = 2.5
	cast_t = 1.5
	kills = 0
	sky_T = null
	zaps.clear()
	ribbon.node.visible = false
	glow.node.visible = false
	light.light_energy = 0.0
	flash = 0.0


func update(dt: float, P: Player, C: Combat) -> void:
	if on and C != null:
		slam_t -= dt * rate
		cast_t -= dt * rate
		if slam_t <= 0.0:
			var n := (1 if _free(2) else 0) + (1 if _free(3) else 0)
			slam_t = (5.0 / n if _try_slam(C) else .5) if n > 0 else 1.0
		if cast_t <= 0.0:
			var n := (1 if _free(0) else 0) + (1 if _free(1) else 0)
			cast_t = (6.4 / n if _try_cast(P, C) else .6) if n > 0 else 1.0
	# ---- the bolts
	flash = maxf(0.0, flash - dt * 2.6)
	light.position = chest()
	light.light_energy = flash * 9.0
	if zaps.is_empty():
		if ribbon.node.visible:
			ribbon.node.visible = false
			glow.node.visible = false
		return
	for i in range(zaps.size() - 1, -1, -1):
		zaps[i].t += dt
		if zaps[i].t >= zaps[i].dur:
			zaps.remove_at(i)
	re_t -= dt
	if re_t <= 0.0:
		re_t = .045
		ribbon.clear()
		glow.clear()
		for z in zaps:
			var a := z.a
			if z.arm >= 0:
				a = jun.hand_world(jun.arms[z.arm])
			elif z.arm == -2:
				a = chest()
			var b := z.b
			if z.to != null:
				b = Vector3(z.to.x, z.to.y + z.to_y, z.to.z)
			var L := a.distance_to(b)
			var k := 1.0 - z.t / z.dur
			var n := clampi(int(L / 2.2), 6, 26)
			var jag := clampf(L * .1, 1.0, 8.0)
			var w := z.w * (.45 + .55 * k)
			seed(int(z.t * 22.0) * 7919 + int(a.x * 13.0) + int(b.z * 7.0))      # the two layers of one bolt take the same jagged path (and it holds for a frame or two, then jumps)
			glow.ribbon(a, b, n, jag, w * 1.9, 2 if L > 14.0 else 0)
			seed(int(z.t * 22.0) * 7919 + int(a.x * 13.0) + int(b.z * 7.0))
			ribbon.ribbon(a, b, n, jag, w * .5, 2 if L > 14.0 else 0)
		randomize()
		ribbon.flush()
		glow.flush()
	var vis := not zaps.is_empty() and randf() > .1
	ribbon.node.visible = vis
	glow.node.visible = vis
