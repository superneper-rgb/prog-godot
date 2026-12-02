class_name Crystalback
extends Robot
## THE CRYSTAL-BACK (kind "crystalback"; made 2026-11-30 for the swamp, where it takes the Briar Dervish's place): the user asked for "a serpent that comes out of the water and
## shoots lasers", the beam laid "in a line slowly after the player" as Ratchet & Clank 2's dune monsters and ice leviathans do, and picked this one's look (the Crystal-back) over
## the first, the Glassgullet. A heavy armoured swamp gar of the deep pools, black-plum, scuted down its back, a long toothy snout with a bulb at its tip, gold slit eyes, and pink
## DORBATELEPHINIUM crystals grown up through its back plates. It draws their light up its back and lets it out of its mouth as a beam. Kill it and three of them break off and
## spill (levels/swamp/sw_fights.gd throws them).
##   SURFACE  bubbles and a pink glow come up where it will break the water, then it bursts up out of it and roars: too close and the burst throws you. Every other time it
##            comes up at the edge of its pool nearest you (an ambush: from there it strikes at once).
##   BEAM     the light runs up its back and its jaw drops; the beam lands short of you and crawls after you, slower than you run. Keep moving. Cover stops it (it burns what is
##            in the way) and it cannot reach you under the water.
##   SHARDS   it rears and whips its body, and flings crystals off its back high over you; each comes down on a pink ring (where you are, where you are running, round you)
##            and bursts. Strafe out of the rings. It throws them when you hide from its beam, since they come down over cover. 3, 5, 7 of them by its third.
##   SWEEP    (from its second third) it swings its head out to one side and rakes the beam across at your distance: jump it, or step in or out of its arc.
##   STRIKE   come up on its bank and it rears back and strikes down at you, its jaws landing where you stood. Its head stays down a moment after, dazed: that is the time to hit it.
##   DIVE     after three attacks, or when it has been hurt enough, it arches over and goes under, and comes up somewhere else in its pool. Each third of its health it
##            dives at once, and comes back up enraged: shards at once, and from its last third it chains its attacks (a beam straight into a sweep, a strike into shards).
## (2026-12-01, the user: "not at all formidable in combat". It died in about six seconds of rifle fire, its beam did 12, and it stood idle for seconds between attacks. Now:
## more health, harder hits, much less idling, the shards, the ambush and the chains.)
##   DIES     the beam sputters out, it thrashes, rolls and falls across the water, its crystals going out one by one (crystalback_view.gd).
## `mv` is the move, `mt` its clock. The view poses from `base` (where the body comes out of the water), `rise`, `head`, `look_yaw`, `pitch`, `jaw`, `glow`, `swell` and the beam
## (`beam_on`, `mouth`, `beam_hit`); gameplay never reads the view. x / z (the shootable cylinder) follow the neck: the head can be shot wherever it leans. `head` is the back of
## its skull; its snout reaches SNOUT on from there.

const HP := 1600.0                 # (1150 until 2026-12-01: six seconds of rifle fire)
const BODY_R := 1.7                # the shootable cylinder round the neck
const TOP := 7.2                   # the head over the water, standing up
const LEAN := 2.2                  # how far the head stands out in front of where the body comes up
const SNOUT := 3.0                 # from the back of its skull to between its jaws (the beam comes out there, and that is what lands on you when it strikes)
const WARN_T := 1.0                # bubbles and glow before it breaks the water
const RISE_T := 1.3                # (0.8 for the Glassgullet: the Crystal-back's breach heaves up and roars, crystalback_view.gd)
const SINK_T := 0.85
const BURST_R := 4.5               # breaking the water this close throws you
const BURST_DMG := 24.0
const SWIM_V := 12.0               # under the water, to its next spot (7.5 until 2026-12-01)
const SURFACE_WAIT := 0.4          # there, before the bubbles start (1.2 until 2026-12-01)
const LOOM_T := Vector2(0.45, 0.9) # between attacks (x / PHASE_K; 0.9 .. 1.6 until 2026-12-01)
const CHARGE_T := [0.0, 0.95, 0.85, 0.72]
const BEAM_T := [0.0, 4.2, 4.6, 5.0]
const BEAM_V := [0.0, 4.4, 5.0, 5.6]        # how fast its beam crawls after you (you run 6.2 m/s, sprint 8.7; 3.6 / 4.3 / 5.0 until 2026-12-01)
const BEAM_SHORT := 0.55           # it lands this far along the way to you (from the body), at least BEAM_MIN out
const BEAM_MIN := 5.0
const BEAM_MAX := 44.0             # farther than this and it does not fire
const BEAM_R := 1.15               # how close to the burning point counts as in it
const BEAM_DMG := 16.0
const BEAM_CD := 0.5               # between two burns
const HURL_T := [0.0, 1.0, 0.9, 0.8]        # the shards: it rears and gathers the light this long, then flings them
const HURL_AFTER := 0.45           # its body still whipping after the throw
const SHARDS := [0, 3, 5, 7]       # how many it flings
const SHARD_FLY := 1.25            # in the air (each one after the first lands a little later: a run of thumps, not one)
const SHARD_STEP := 0.11
const SHARD_R := 2.3               # a shard's burst
const SHARD_DMG := 15.0
const SHARD_N := 8                 # the most in the air at once
const BEAM_HOLD := 0.6             # after a burn the beam lingers where it hit you, so the shove gets you out of it (without it, one beam stood in killed you)
const BEAM_PUSH := 6.5
const SWEEP_ARC := 2.3             # radians it rakes across
const SWEEP_V := 10.5              # m/s along the arc at your distance (a jump clears it)
const SWEEP_T := 0.75              # its head swings out to the side first
const STRIKE_R := 9.5              # on its bank this close (from where the body comes up), it strikes (7.5 until 2026-12-01)
const STRIKE_WIND := 0.62
const STRIKE_DOWN := 0.2
const STRIKE_STAY := 0.9
const STRIKE_UP := 0.55
const STRIKE_DMG := 32.0
const STRIKE_AT := 2.6             # the strike's reach round where it lands
const DIVE_AFTER := 3              # attacks before it dives (one more each third)
const DIVE_DMG := 0.22             # or this fraction of its health taken since it came up
const AWAY_T := 4.0                # you out of its reach this long: it goes under and waits
const P2 := 0.66
const P3 := 0.33
const PHASE_K := [1.0, 1.0, 1.15, 1.3]

var heavy_boss := true
var boss_bar := "THE CRYSTAL-BACK"
var plant := true                  # fx/fx.gd: sap and a squelch when hit, no sparks or smoking wreck (it is no robot)
var mv := &"warn"
var mt := 0.0
var phase := 1
var phase_due := 0
var pool := Vector3.ZERO           # its pool: x, z, the radius it swims in (set by the level through `zone`)
var water_y := 0.0
var base := Vector2.ZERO           # where its body comes up out of the water
var swim_to := Vector2.ZERO
var rise := 0.0                    # 0 under the water .. 1 standing up
var under := true
var head := Vector3.ZERO           # the back of its skull (the neck's end)
var look_yaw := 0.0
var pitch := 0.0                   # its head, nose down
var hh := TOP                      # the head's height over the water
var lean := LEAN
var jaw := 0.0                     # 0 shut .. 1 wide
var glow := 0.3                    # its crystals' light
var swell := 0.0                   # the light gathering before a beam (it runs up its back)
var beam_on := false
var beam_at := Vector3.ZERO        # where the beam is crawling to (on the floor or the water)
var beam_hit := Vector3.ZERO       # where it really lands (something in the way burns instead)
var beam_wet := false              # it lands on water
var mouth := Vector3.ZERO
var sweep_a := 0.0                 # the sweep: the angle it is at, where it ends, which way, at what distance
var sweep_end := 0.0
var sweep_dir := 1.0
var sweep_r := 10.0
var strike_to := Vector3.ZERO
var strike_hit := false
var attacks := 0
var hp_up := HP                    # its health when it last came up
var beam_cd := 0.0
var beam_hold := 0.0
var away_t := 0.0
var burst_done := false
var close_next := false           # every other time it comes up close to you (where it can strike) rather than a beam's comfortable reach away
var shards: Array[Shard] = []      # the crystals it has flung (the view draws them and their rings)
var shard_n := 0                   # how many it has ever flung (a shard's `n`: the view tells a new throw from an old one)
var enraged := false               # it has just come up into a new third: it opens with shards, at once
var turn := 0                      # its place in its round of attacks (from each time it comes up)
var fall_yaw := 0.0                # dying, it falls across the water this way, its head this far out (its crystals spill there)
var fall_reach := 7.0
var ground_y: Callable             # the level's floor (x, z) -> y; the world's when not given


## a crystal flung off its back: from `a` up in an arc to `b`, `t` of `fly` seconds along
class Shard:
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var t := 0.0
	var fly := 1.0
	var live := false
	var n := 0
	var wet := false                 # it comes down in the water


func _init(w: World, p_id: int, p_x: float, p_z: float, p_y: float, o: Dictionary = {}) -> void:
	ai = AiTable.new()
	ai.r = BODY_R
	ai.h = TOP + 2.0
	ai.walk = 0.0
	ai.run = 0.0
	ai.alert_delay = 0.1
	ai.flinch = 0.0
	ai.flinch_cd = 9.0
	ai.stagger = 0.1
	ai.stagger_immune = 99.0
	ai.poise_max = 1e9
	super._init(w, p_id, p_x, p_z, p_y, o)
	heavy = true
	boss = true
	name = "THE CRYSTAL-BACK"
	bark_set = {}
	speech = false
	mute = true
	r = BODY_R
	h = TOP + 2.0
	max = HP
	hp = HP
	var sp: Dictionary = o.get("spawn", {}) if o.get("spawn") is Dictionary else {}      # (Game.spawn_enemy passes the level's options on as "spawn")
	water_y = float(sp.get("water_y", p_y))
	pool = Vector3(p_x, p_z, float(sp.get("pool_r", 8.0)))
	base = Vector2(p_x, p_z)
	swim_to = base
	for i in SHARD_N:
		shards.append(Shard.new())


func reset(first: bool) -> void:
	super.reset(first)
	mv = &"warn"
	mt = 0.0
	phase = 1
	phase_due = 0
	rise = 0.0
	under = true
	hh = TOP
	lean = LEAN
	jaw = 0.0
	glow = 0.3
	swell = 0.0
	beam_on = false
	attacks = 0
	hp_up = max
	beam_cd = 0.0
	away_t = 0.0
	burst_done = false
	enraged = false
	turn = 0
	for s: Shard in shards:
		s.live = false
	shot_cd = 1e9


func _k() -> float:
	return PHASE_K[phase]


## the floor (or the water, where it is over the floor) under a point
func surface_y(px: float, pz: float) -> float:
	var g := -INF
	if ground_y.is_valid():
		g = float(ground_y.call(px, pz))
	else:
		g = world.ground_height(px, pz, 1.0, water_y + 30.0)
	return maxf(g, water_y) if g > -INF else water_y


func _shielded() -> bool:
	return under or rise < 0.45


func hurt(amount: float, from: Variant, _kb: float, pt: Variant, kill: bool) -> void:
	if _shielded() or state == &"dead":      # under the water: nothing reaches it
		hp += amount
		if kill:
			dead = false
		return
	# a third can't be skipped: it holds just under the line until it has dived and come up again (as the Dervish's thirds did)
	var gate: float = [0.0, P2, P3, 0.0][phase] - 0.03
	if gate > 0.0 and hp < max * gate:
		amount = maxf(0.0, amount - (max * gate - hp))
		hp = max * gate
		kill = false
		dead = false
	super.hurt(amount, from, 0.0, pt, kill)


func _go(_dt: float, _ang: float, _speed: float, _still: bool) -> void:
	lvx = 0.0
	lvz = 0.0
	kvx = 0.0
	kvz = 0.0


func update(dt: float, en: Enemies, P: Player) -> void:
	E = en
	immune_t = 99.0
	shot_cd = 1e9
	beam_cd = maxf(0.0, beam_cd - dt)
	beam_hold = maxf(0.0, beam_hold - dt)
	if zone != null:
		pool = Vector3(float(zone["x"]), float(zone["z"]), maxf(2.0, float(zone.get("swim", zone["leash"]))))
	if state == &"dead":
		beam_on = false
		jaw = lerpf(jaw, 1.0, minf(1.0, dt * 4.0))
		glow = maxf(0.0, glow - dt * 0.25)
	elif P != null:
		if state != &"pursue":      # it came up for a fight
			known = Known.at(P.x, P.z)
			seen_t = 0.0
			alert_why = "spawn"
			set_(&"pursue")
		var f := hp / max
		var want := 3 if f < P3 else (2 if f < P2 else 1)
		if want > phase and phase_due < want:
			phase_due = want
	super.update(dt, en, P)
	_shards(dt, P)
	_place()


func _die() -> void:
	super._die()
	respawn_t = 1e9
	corpse_t = 9.0
	mv = &""
	beam_on = false
	under = false
	var P: Player = E.P if E != null else null
	fall_yaw = look_yaw + randf_range(-0.5, 0.5)      # (toward you, more or less: what it swallowed spills where you can reach it)
	fall_reach = 7.0
	if P != null:
		fall_reach = clampf(Vector2(P.x - base.x, P.z - base.y).length() - 2.5, 4.5, 9.0)


## where its crystals spill when it has fallen (sw_fights.gd): off its back where it came down, and on along that way to the first dry ground, so they land on
## the bank you fought it from rather than out on its pool
func spill_at() -> Vector3:
	var fx := sin(fall_yaw)
	var fz := cos(fall_yaw)
	var d := fall_reach
	while d < fall_reach + 16.0:
		var g: float = float(ground_y.call(base.x + fx * d, base.y + fz * d)) if ground_y.is_valid() else water_y
		if g > water_y + 0.05:
			d += 1.2
			break
		d += 0.5
	var px := base.x + fx * d
	var pz := base.y + fz * d
	return Vector3(px, surface_y(px, pz) + 1.0, pz)


## the shootable cylinder follows the neck; under the water it is out of reach
func _place() -> void:
	var fx := sin(look_yaw)
	var fz := cos(look_yaw)
	head = Vector3(base.x + fx * lean, water_y + hh - (1.0 - rise) * (TOP + 4.0), base.y + fz * lean)
	var mid := Vector2(base.x, base.y).lerp(Vector2(head.x, head.z), 0.62)
	x = mid.x
	z = mid.y
	bx = x
	bz = z
	y = water_y - 0.6 if not under else water_y - h - 4.0
	var c := cos(pitch)
	mouth = head + Vector3(fx * c, -sin(pitch), fz * c) * SNOUT + Vector3(0.0, -0.15, 0.0)


func _mv_to(m: StringName) -> void:
	mv = m
	mt = 0.0


func _pursue(dt: float, P: Player, dx: float, dz: float, _dist: float, _sees: bool) -> void:
	known = Known.at(P.x, P.z)
	seen_t = 0.0
	mt += dt
	var dist := Vector2(P.x - base.x, P.z - base.y).length()
	var to_p := atan2(P.x - base.x, P.z - base.y)
	beam_on = false
	strike_hit = false
	swell = maxf(0.0, swell - dt * 2.0)
	if P.dead and not under and mv != &"dive":
		_mv_to(&"dive")
	match mv:
		&"warn":      # bubbles and glow where it will come up (the view)
			under = true
			rise = 0.0
			look_yaw = to_p
			pitch = 0.2
			glow = lerpf(glow, 1.0, minf(1.0, dt * 3.0))
			if mt >= WARN_T:
				_mv_to(&"rise")
				under = false
				burst_done = false
		&"rise":
			rise = minf(1.0, mt / RISE_T)
			hh = TOP + 0.8 * sin(rise * PI)
			lean = LEAN
			look_yaw = U.damp_angle(look_yaw, to_p, 6.0, dt)
			pitch = lerpf(-0.5, 0.25, rise)
			jaw = 0.8 * sin(rise * PI)
			if not burst_done:
				burst_done = true
				if dist < BURST_R and P.y < water_y + 2.5:
					_shove(P, BURST_DMG, base.x, base.y, 11.0, 7.0)
			if mt >= RISE_T:
				hp_up = hp
				attacks = 0
				turn = 0
				if phase_due > phase:
					enraged = true
				phase = maxi(phase, phase_due)
				_mv_to(&"loom")
		&"loom":      # between attacks: it sways and watches you
			_stand(dt, to_p)
			if phase_due > phase:
				_mv_to(&"dive")
				return
			if dist > BEAM_MAX:
				away_t += dt
				if away_t > AWAY_T:
					_mv_to(&"dive")
				return
			away_t = 0.0
			if dist < STRIKE_R and P.y < water_y + 3.0 and not P.dead:
				_mv_to(&"rear")
				return
			if enraged and mt >= 0.25:      # up into a new third: shards at once
				enraged = false
				_mv_to(&"hurl")
				return
			if attacks >= DIVE_AFTER + phase - 1 or hp < hp_up - max * DIVE_DMG:
				_mv_to(&"dive")
				return
			if mt >= randf_range(LOOM_T.x, LOOM_T.y) / _k():
				# its round: beam, shards (and a sweep from its second third); shards whenever you hide from the beam, since they come down over cover
				var round_: Array = [[&"charge", &"hurl"], [&"charge", &"hurl", &"swing"], [&"charge", &"hurl", &"swing"]][phase - 1]
				var pick: StringName = round_[turn % round_.size()]
				turn += 1
				if pick != &"hurl" and not _sees_you(P):
					pick = &"hurl"
				if pick == &"swing" and dist <= 7.0:
					pick = &"charge"
				_open(pick, dist, to_p)
		&"charge":      # the light runs up its back, the jaw drops, it draws its head back
			var ct: float = CHARGE_T[phase]
			var u := minf(1.0, mt / ct)
			_stand(dt, to_p)
			hh = TOP + 0.6 * u
			lean = LEAN - 0.7 * u
			jaw = 0.75 * u
			swell = u
			glow = lerpf(0.5, 1.6, u)
			pitch = lerpf(pitch, _pitch_to(Vector3(P.x, P.y, P.z)), minf(1.0, dt * 5.0))
			if phase_due > phase:
				_mv_to(&"dive")
				return
			if mt >= ct:
				var away := Vector2(P.x - base.x, P.z - base.y)
				var L := maxf(away.length(), 0.01)
				var land := maxf(BEAM_MIN, L * BEAM_SHORT)
				beam_at = Vector3(base.x + away.x / L * land, 0.0, base.y + away.y / L * land)
				beam_at.y = surface_y(beam_at.x, beam_at.z)
				attacks += 1
				_mv_to(&"beam")
		&"beam":
			_beam(dt, P)
			if phase_due > phase:
				_mv_to(&"dive")
				return
			if mt >= BEAM_T[phase]:
				if phase >= 3 and dist > 7.0 and dist < BEAM_MAX:      # (its last third: the beam goes straight into a sweep)
					_open(&"swing", dist, to_p)
				else:
					_mv_to(&"loom")
		&"hurl":      # it rears and whips its body, and the shards fly off its back
			var ht: float = HURL_T[phase]
			var u7 := minf(1.0, mt / ht)
			look_yaw = U.damp_angle(look_yaw, to_p, 5.0, dt)
			hh = lerpf(hh, TOP + 1.2 * u7, minf(1.0, dt * 6.0))
			lean = lerpf(lean, LEAN - 1.3 * u7, minf(1.0, dt * 6.0))
			pitch = lerpf(pitch, -0.55 * u7, minf(1.0, dt * 6.0))
			jaw = 0.6 * u7
			swell = u7
			glow = lerpf(0.5, 1.9, u7)
			if phase_due > phase:
				_mv_to(&"dive")
				return
			if mt >= ht:
				_throw(P)
				attacks += 1
				_mv_to(&"hurled")
		&"hurled":    # its body still whipping, its head thrown forward
			lean = lerpf(lean, LEAN + 0.6, minf(1.0, dt * 8.0))
			hh = lerpf(hh, TOP, minf(1.0, dt * 5.0))
			pitch = lerpf(pitch, 0.35, minf(1.0, dt * 8.0))
			jaw = lerpf(jaw, 0.9, minf(1.0, dt * 10.0))
			glow = lerpf(glow, 0.6, minf(1.0, dt * 3.0))
			look_yaw = U.damp_angle(look_yaw, to_p, 3.0, dt)
			if mt >= HURL_AFTER:
				_mv_to(&"loom")
		&"swing":      # the head swings out to where the sweep starts
			var u2 := minf(1.0, mt / SWEEP_T)
			look_yaw = U.damp_angle(look_yaw, sweep_a, 7.0, dt)
			hh = TOP + 0.3
			lean = LEAN - 0.4
			jaw = 0.75 * u2
			swell = u2
			glow = lerpf(0.5, 1.6, u2)
			var at0 := Vector3(base.x + sin(sweep_a) * sweep_r, 0.0, base.y + cos(sweep_a) * sweep_r)
			pitch = lerpf(pitch, _pitch_to(at0), minf(1.0, dt * 6.0))
			if mt >= SWEEP_T:
				attacks += 1
				_mv_to(&"sweep")
		&"sweep":      # the beam rakes across at your distance
			var step := SWEEP_V * _k() / sweep_r * dt
			sweep_a += sweep_dir * step
			beam_at = Vector3(base.x + sin(sweep_a) * sweep_r, 0.0, base.y + cos(sweep_a) * sweep_r)
			beam_at.y = surface_y(beam_at.x, beam_at.z)
			look_yaw = sweep_a
			_fire(dt, P)
			if sweep_dir * U.wrap_angle(sweep_a - sweep_end) >= 0.0 or phase_due > phase:
				_mv_to(&"loom")
		&"rear":      # you came up on its bank: it rears back ...
			var u3 := minf(1.0, mt / STRIKE_WIND)
			look_yaw = U.damp_angle(look_yaw, to_p, 8.0, dt)
			hh = TOP + 1.6 * u3
			lean = LEAN - 1.6 * u3
			pitch = lerpf(pitch, -0.35, minf(1.0, dt * 6.0))
			jaw = 0.5 * u3
			if u3 < 0.8:
				strike_to = Vector3(P.x, surface_y(P.x, P.z), P.z)
			if mt >= STRIKE_WIND:
				_mv_to(&"strike")
		&"strike":    # ... and strikes down where you stood
			var u4 := minf(1.0, mt / STRIKE_DOWN)
			var far := Vector2(strike_to.x - base.x, strike_to.z - base.y)
			var reach := clampf(far.length() - 1.0 - SNOUT * cos(0.55), 0.5, STRIKE_R + 1.0)
			look_yaw = atan2(far.x, far.y)
			lean = lerpf(LEAN - 1.6, reach, u4 * u4)
			hh = lerpf(TOP + 1.6, strike_to.y - water_y + 0.9 + SNOUT * sin(0.55), u4 * u4)
			pitch = lerpf(-0.35, 0.55, u4)
			jaw = 1.0
			if u4 >= 1.0 and not burst_done:
				burst_done = true
				strike_hit = true
				var d := Vector2(P.x - strike_to.x, P.z - strike_to.z).length()
				if d < STRIKE_AT and absf(P.y - strike_to.y) < 1.8:
					_shove(P, STRIKE_DMG, strike_to.x - sin(look_yaw), strike_to.z - cos(look_yaw), 12.0, 6.0)
			if mt >= STRIKE_DOWN + STRIKE_STAY:
				burst_done = false
				_mv_to(&"recoil")
		&"recoil":
			var u5 := minf(1.0, mt / STRIKE_UP)
			lean = lerpf(lean, LEAN, minf(1.0, dt * 6.0))
			hh = lerpf(hh, TOP, minf(1.0, dt * 6.0))
			pitch = lerpf(pitch, 0.25, minf(1.0, dt * 5.0))
			jaw = lerpf(jaw, 0.0, minf(1.0, dt * 5.0))
			if u5 >= 1.0:
				attacks += 1
				if phase >= 3 and not P.dead:      # (its last third: a strike goes straight into shards, after you as you back off)
					_mv_to(&"hurl")
				else:
					_mv_to(&"loom")
		&"dive":      # head over and down into the water
			var u6 := minf(1.0, mt / SINK_T)
			rise = 1.0 - u6 * u6
			pitch = lerpf(pitch, 1.3, minf(1.0, dt * 5.0))
			lean = lerpf(lean, LEAN + 1.5, minf(1.0, dt * 3.0))
			jaw = lerpf(jaw, 0.0, minf(1.0, dt * 6.0))
			glow = lerpf(glow, 0.5, minf(1.0, dt * 3.0))
			if mt >= SINK_T:
				under = true
				swim_to = _next_spot(P)
				_mv_to(&"swim")
		&"swim":      # under the water, a glow and a wake crossing its pool
			under = true
			rise = 0.0
			var to := swim_to - base
			var st := SWIM_V * dt
			if to.length() > st:
				base += to.normalized() * st
				look_yaw = atan2(to.x, to.y)
			else:
				base = swim_to
				var near_p := Vector2(P.x - base.x, P.z - base.y).length()
				if not P.dead and near_p < BEAM_MAX - 8.0 and mt > SURFACE_WAIT:
					_mv_to(&"warn")
		_:
			_mv_to(&"loom")


## you died: the base robot stops chasing (search); this one goes under and stays there
func _search(dt: float, P: Player, _saw: bool) -> void:
	_pursue(dt, P, 0.0, 0.0, 0.0, false)


## standing up between attacks: it sways back to its height and turns to you
func _stand(dt: float, to_p: float) -> void:
	look_yaw = U.damp_angle(look_yaw, to_p, 2.6 * _k(), dt)
	hh = lerpf(hh, TOP, minf(1.0, dt * 3.0))
	lean = lerpf(lean, LEAN, minf(1.0, dt * 3.0))
	pitch = lerpf(pitch, 0.3, minf(1.0, dt * 3.0))
	jaw = lerpf(jaw, 0.0, minf(1.0, dt * 5.0))
	glow = lerpf(glow, 0.5, minf(1.0, dt * 2.0))
	rise = 1.0


## start an attack: the beam's charge, the shards, or the sweep's swing out to one side
func _open(m: StringName, dist: float, to_p: float) -> void:
	if m == &"swing":
		sweep_dir = 1.0 if randf() < 0.5 else -1.0
		sweep_r = clampf(dist, 7.0, BEAM_MAX - 2.0)
		sweep_a = to_p - sweep_dir * SWEEP_ARC * 0.5
		sweep_end = to_p + sweep_dir * SWEEP_ARC * 0.5
	_mv_to(m)


## can its beam reach you from where its head is (nothing solid between its jaws and you)
func _sees_you(P: Player) -> bool:
	var to := Vector3(P.x, P.y + 1.0, P.z) - mouth
	var L := to.length()
	if L < 0.5:
		return true
	var u := to / L
	return world.ray_clear(mouth.x, mouth.y, mouth.z, u.x, u.y, u.z, L, 0.02) >= L - 0.6


## the shards fly: the first where you are going, the rest round you (one each side of your way, then a ring), landing one after another
func _throw(P: Player) -> void:
	var n: int = SHARDS[phase]
	var pv := Vector2(P.vx, P.vz)
	var at := Vector2(P.x, P.z)
	var lead := at + pv.limit_length(8.0) * SHARD_FLY * 0.8
	var way := atan2(pv.x, pv.y) if pv.length() > 1.0 else atan2(P.x - base.x, P.z - base.y)
	var spots: Array[Vector2] = [lead, at]
	var ring_r := randf_range(3.8, 4.8)
	for i in maxi(0, n - 2):
		var a := way + PI * 0.5 + TAU * float(i) / float(maxi(1, n - 2)) + randf_range(-0.25, 0.25)
		spots.append(at + Vector2(sin(a), cos(a)) * ring_r)
	var from := Vector3(base.x, water_y, base.y) + Vector3(sin(look_yaw), 0.0, cos(look_yaw)) * (lean * 0.4) + Vector3.UP * (hh * 0.6)
	var k := 0
	for s: Shard in shards:
		if k >= mini(n, spots.size()):
			break
		if s.live:
			continue
		var p := spots[k]
		var off := p - Vector2(base.x, base.y)      # (never under its own chin)
		if off.length() < BEAM_MIN:
			p = Vector2(base.x, base.y) + (off.normalized() if off.length() > 0.01 else Vector2(sin(look_yaw), cos(look_yaw))) * BEAM_MIN
		var gy := surface_y(p.x, p.y)
		shard_n += 1
		s.n = shard_n
		s.a = from + Vector3(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5), randf_range(-1.0, 1.0))
		s.b = Vector3(p.x, gy, p.y)
		s.wet = gy <= water_y + 0.05
		s.t = 0.0
		s.fly = SHARD_FLY + SHARD_STEP * float(k)
		s.live = true
		k += 1


## the shards in the air come down; one that lands where you are bursts on you
func _shards(dt: float, P: Player) -> void:
	for s: Shard in shards:
		if not s.live:
			continue
		s.t += dt
		if s.t < s.fly:
			continue
		s.live = false
		if P == null or P.dead or state == &"dead":
			continue
		var d := Vector2(P.x - s.b.x, P.z - s.b.z).length()
		if d < SHARD_R and P.y - s.b.y < 2.2 and P.y - s.b.y > -1.0:
			_shove(P, SHARD_DMG, s.b.x, s.b.z, 7.0, 4.5, "explosion")


func _pitch_to(p: Vector3) -> float:
	var flat := Vector2(p.x - head.x, p.z - head.z).length()
	return clampf(atan2(head.y - p.y, maxf(flat, 0.5)), -0.4, 1.35)


## the beam crawls after you
func _beam(dt: float, P: Player) -> void:
	var tgt := Vector3(P.x, surface_y(P.x, P.z), P.z)
	var to := Vector2(tgt.x - beam_at.x, tgt.z - beam_at.z)
	var L := to.length()
	var v: float = BEAM_V[phase] * minf(1.0, 0.55 + mt / 0.8) * (0.0 if beam_hold > 0.0 else 1.0)      # (it eases in: the first moment lands where it lands)
	if L > v * dt:
		beam_at.x += to.x / L * v * dt
		beam_at.z += to.y / L * v * dt
	else:
		beam_at.x = tgt.x
		beam_at.z = tgt.z
	var from_b := Vector2(beam_at.x - base.x, beam_at.z - base.y)
	if from_b.length() < BEAM_MIN:      # never under its own chin
		from_b = from_b.normalized() * BEAM_MIN if from_b.length() > 0.01 else Vector2(sin(look_yaw), cos(look_yaw)) * BEAM_MIN
		beam_at.x = base.x + from_b.x
		beam_at.z = base.y + from_b.y
	beam_at.y = surface_y(beam_at.x, beam_at.z)
	look_yaw = U.damp_angle(look_yaw, atan2(from_b.x, from_b.y), 9.0, dt)
	_fire(dt, P)


## the beam is on: from its mouth to beam_at, or to whatever is in the way; it burns you if you are in it
func _fire(_dt: float, P: Player) -> void:
	beam_on = true
	jaw = lerpf(jaw, 0.9, 0.3)
	swell = 1.0
	glow = 1.9
	hh = lerpf(hh, TOP + 0.6, 0.1)
	lean = lerpf(lean, LEAN, 0.1)
	pitch = _pitch_to(beam_at)
	_place()
	var d := beam_at - mouth
	var L := d.length()
	if L < 0.1:
		beam_hit = beam_at
		return
	var u := d / L
	var clear := world.ray_clear(mouth.x, mouth.y, mouth.z, u.x, u.y, u.z, L, 0.02)
	beam_hit = mouth + u * clear if clear < L - 0.5 else beam_at
	beam_wet = beam_hit.y <= water_y + 0.05 and clear >= L - 0.5
	if P.dead or beam_cd > 0.0:
		return
	var near := Vector2(P.x - beam_hit.x, P.z - beam_hit.z).length()
	var dy := P.y - beam_hit.y
	if near < BEAM_R and dy < 0.85 and dy > -0.6:      # (a jump clears it: about 0.4 s above 0.85 m against the sweep's 0.2 s to pass; under the water it cannot reach)
		beam_cd = BEAM_CD
		beam_hold = BEAM_HOLD
		var side := Vector2(P.x - beam_hit.x, P.z - beam_hit.z)
		if side.length() < 0.2:
			side = Vector2(cos(look_yaw), -sin(look_yaw))
		side = side.normalized()
		_shove(P, BEAM_DMG, P.x - side.x, P.z - side.y, BEAM_PUSH, 3.5, "beam")


## where it comes up next: somewhere else in its pool, every other time close to you
func _next_spot(P: Player) -> Vector2:
	close_next = not close_next
	var want := 6.0 if close_next else 14.0
	var c := Vector2(pool.x, pool.y)
	var pp := Vector2(P.x, P.z)
	if close_next and pp.distance_to(c) < pool.z + STRIKE_R + 4.0:      # the ambush: up at the edge of its pool nearest you, close enough to strike
		var d := pp - c
		var e := c + (d.normalized() if d.length() > 0.01 else Vector2(0.0, 1.0)) * minf(pool.z, maxf(0.0, d.length() - 3.0))
		return e + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
	var best := c
	var best_s := -INF
	for i in 8:
		var a := randf() * TAU
		var rr := pool.z * sqrt(randf_range(0.15, 1.0))
		var p := c + Vector2(sin(a), cos(a)) * rr
		var d_me := p.distance_to(base)
		var d_p := p.distance_to(Vector2(P.x, P.z))
		var s := minf(d_me, 9.0) + randf() * 4.0 - absf(d_p - want) * 0.6      # (somewhere it has not just been, at the distance it wants from you)
		if s > best_s:
			best_s = s
			best = p
	return best


func _shove(P: Player, dmg: float, sx: float, sz: float, push: float, up: float, kind: String = "melee") -> void:
	if not E.c.hurt_player(P, dmg, sx, sz, kind):
		return
	var dx := P.x - sx
	var dz := P.z - sz
	var l := U.hyp(dx, dz)
	if l < 0.01:
		dx = sin(look_yaw)
		dz = cos(look_yaw)
		l = 1.0
	P.ix += dx / l * push
	P.iz += dz / l * push
	if P.mode == &"swim":      # (a swimmer is pushed along the water, not thrown out of it)
		return
	P.vy = maxf(P.vy, up)
	P.grounded = false
	P.mode = &"normal"
	P.ledge = null
