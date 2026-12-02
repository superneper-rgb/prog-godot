class_name BadDream
extends Robot
## BAD DREAMS (kinds "grumble" and "crust", THE DOZING HILLS 2026-11-30, working names): the sleeping giant's bad dreams, hatched out as grumpy little creatures that wander its back.
## Soft and funny, never scary; pop one and it bursts back into good dreams (beads, levels/dozing_hills/dh_beads.gd drop()). The read is one glance:
##   GRUMBLE  a small round storm-cloud puff with one big cross eye under a heavy brow. Soft: one swing of the blade pops it, or two pistol shots. It hops after you in
##            little bounces, puffs itself up (the tell) and bumps into you; then it sits there dizzy for a moment (the window).
##   CRUST    a bad dream that grew a hard shell: bullets ping off it (no damage, a spark and a tink), and so does a fist. THE BLADE cracks it: the first swing that
##            lands splits the shell and knocks it off (crack()), and what is left is a soft little dream sitting there dizzy, which the next hit of anything pops.
##            So a blade combo cleans one up (crack, pop) and the gun alone never can. It trundles after you, rocks back on its shell (the tell) and rams; then it is
##            stuck on its back legs, rocking (the window). Without its shell it scampers faster and bumps softer.
## (2026-11-30, the user: no cap-spin dash; Tommy's weapons here are the blade and his pistol. The dash used to do the cracking: dashed() is gone.)
## Spawn: Game.spawn_enemy({x, y, z, yaw}, {"kind": "grumble" | "crust", "no_respawn": true}). Its view: enemies/bad_dream_view.gd. The level despawns the corpse (corpse_t).

const GRUMBLE_HP := 20.0          # one blade swing (50) pops it; the pistol (12) in two
const CRUST_HP := 10.0            # what is under the shell: once the shell is off, any one hit pops it (the pistol's 12 too)
const CRACK_STUN := 0.9           # it sits dizzy this long after losing its shell: the combo's next swing lands 0.2 to 0.6 s after the one that cracked it
const NOTICE := 14.0
const FEEL := 5.0
const PACK := 18.0

var dream := true                 # fx/fx.gd: glitter, not sparks, oil or sap; audio/creature_audio.gd: its view plays its own sounds
var crust := false
var cracked := false              # the blade knocked its shell off: a soft dream now
var bump_hit := false             # the last bump connected (the view)
var ping_t := 0.0                 # something just pinged off the shell (the view; dh_dreams.gd's hint)
var ping_pt := Vector3.ZERO
var wander_to := Vector2.ZERO
var wander_t := 0.0
var drop_value := 2               # what it bursts into (dh_dreams.gd sets it)


func _init(w: World, p_id: int, p_x: float, p_z: float, p_y: float, o: Dictionary = {}) -> void:
	var spec: Dictionary = o.get("spawn", {})
	crust = String(spec.get("kind", "grumble")) == "crust"
	ai = AiTable.new()
	ai.hp = CRUST_HP if crust else GRUMBLE_HP
	ai.r = 0.55 if crust else 0.45
	ai.h = 1.0 if crust else 1.1
	ai.walk = 1.4 if crust else 2.0
	ai.run = 3.4 if crust else 4.4
	ai.accel = 8.0
	ai.alert_delay = randf_range(0.3, 0.7)
	ai.reach = 1.7 if crust else 1.5
	ai.m_wind = 0.6 if crust else 0.45
	ai.m_act = 0.35 if crust else 0.28
	ai.m_hit = 0.12
	ai.m_rec = 1.1 if crust else 0.9
	ai.m_dmg = 10.0 if crust else 7.0
	ai.s_min = 1e9                 # no shot
	ai.s_max = 0.0
	ai.flinch = 0.22
	ai.flinch_cd = 0.3
	ai.stagger = CRACK_STUN if crust else 0.6      # (a Crust's only stagger is the crack)
	ai.stagger_immune = 1.5
	ai.poise_max = 25.0
	super._init(w, p_id, p_x, p_z, p_y, o)
	name = "CRUST" if crust else "GRUMBLE"
	bark_set = {}
	speech = false
	mute = true
	squad_ai = true
	shoot_ring = randf_range(3.5, 5.5)
	r = ai.r
	h = ai.h
	max = ai.hp
	hp = ai.hp
	if crust:
		data["impervious"] = true
		data["on_hit"] = _shell_hit


func reset(first: bool) -> void:
	super.reset(first)
	wander_to = Vector2(hx, hz)
	wander_t = 0.0


## Something hit the shell (Combat.damage gives an impervious target's on_hit the point, where it came from and how hard, but not what it was). The blade is told
## from the rest by its own book: BladeSim notes every target a swing has touched (hit_ids) just before it deals the damage, and only swings while the sword is out.
## The blade cracks the shell; a bullet, a fist or a stomp pings off.
func _shell_hit(pt: Variant, from: Variant, _amount: float) -> void:
	var bl: BladeSim = Game.combat.blade
	if bl.stage > 0 and bl.hit_ids.has(self):
		crack(from)
	else:
		_pinged(pt, from)


## a bullet (or a punch) on the shell: nothing gets through; it turns to look and comes for you
func _pinged(pt: Variant, from: Variant) -> void:
	ping_t = 0.25
	if pt is Vector3:
		ping_pt = pt
	elif pt is Dictionary:
		ping_pt = Vector3(pt.x, pt.y, pt.z)
	else:
		ping_pt = Vector3(x, y + 0.7, z)
	flash = 0.6
	if E != null and E.P != null:
		_know(E.P.x, E.P.z)
		seen_t = 0.0
	if E != null and (state == &"idle" or state == &"return" or state == &"search"):
		alert_why = "hit"
		set_(&"alert")
	if from != null:
		var dx: float = x - from.x
		var dz: float = z - from.z
		var l := sqrt(dx * dx + dz * dz)
		if l > 0.01:
			kvx += dx / l * 0.6
			kvz += dz / l * 0.6


## The blade on the shell: it splits and flies off (the view does the halves), the dream under it is knocked back along the swing and sits there dizzy and bare:
## no longer impervious, CRUST_HP soft, lighter on its feet and softer in the bump.
func crack(from: Variant) -> void:
	if cracked or dead:
		return
	cracked = true
	data["impervious"] = false
	data.erase("on_hit")
	flash = 1.0
	var dx: float = (x - from.x) if from != null else 0.0
	var dz: float = (z - from.z) if from != null else 0.0
	var l := sqrt(dx * dx + dz * dz)
	if l < 0.01:
		dx = sin(yaw + PI)
		dz = cos(yaw + PI)
		l = 1.0
	hit_x = dx / l
	hit_z = dz / l
	hit_heavy = true
	kvx += hit_x * 3.0
	kvz += hit_z * 3.0
	h = 0.8
	ai.walk = 2.0
	ai.run = 4.6
	ai.m_dmg = 7.0
	ai.m_wind = 0.5
	poise = 0.0
	slot = &""
	if E == null:
		return
	if E.P != null:
		_know(E.P.x, E.P.z)
		seen_t = 0.0
	if state == &"stagger":
		state_t = 0.0
	else:
		set_(&"stagger")


func wake(spread: bool) -> void:
	if dead or not (state == &"idle" or state == &"return" or state == &"search"):
		return
	var P := E.P if E != null else null
	if P != null:
		_know(P.x, P.z)
		seen_t = 0.0
	alert_why = "sight" if spread else "pack"
	set_(&"alert")
	if not spread:
		state_t = -randf_range(0.1, 0.5)
		return
	for o: Robot in E.robots:
		if o is BadDream and o != self and not o.dead and U.hyp(o.x - x, o.z - z) < PACK and absf(o.y - y) < 4.0:
			(o as BadDream).wake(false)


func update(dt: float, en: Enemies, P: Player) -> void:
	E = en
	ping_t = maxf(0.0, ping_t - dt)
	if not dead and P != null and not P.dead and state == &"idle" and Config.ai_freeze == 0 and not dev_passive:
		var d := U.hyp(P.x - x, P.z - z)
		if absf(P.y - y) < 3.5 and (d < FEEL or (d < NOTICE and _look(dt, P, false))):
			wake(true)
	super.update(dt, en, P)


## Alone: potters about near where it hatched, stopping to sulk.
func _patrol(dt: float) -> void:
	if pause > 0.0:
		pause -= dt
		_go(dt, 0.0, 0.0, true)
		return
	wander_t += dt
	if U.hyp(wander_to.x - x, wander_to.y - z) < 0.4 or wander_t > 7.0:
		wander_t = 0.0
		pause = randf_range(1.2, 3.5)
		for k in 6:
			var a := randf() * TAU
			var rr := randf_range(1.0, 3.5)
			var c := Vector2(hx + sin(a) * rr, hz + cos(a) * rr)
			if not world.blocked(c.x, c.y, y, ai.h, ai.r, ai.step) and absf(world.ground_height(c.x, c.y, ai.r, y + ai.step) - y) < 0.5:
				wander_to = c
				break
		return
	_go(dt, _steer(wander_to.x, wander_to.y), 1.0, false)
	_face(dt, atan2(vx, vz), 3.0)


## The bump (a Grumble) or the ram (a Crust): a short dart at you, one hit at m_hit
func _attack(dt: float, P: Player, dx: float, dz: float, dist: float) -> void:
	if atk != &"melee":
		super._attack(dt, P, dx, dz, dist)
		return
	a_u = minf(1.0, state_t / ai.m_act)
	var room := dist - (r + Config.radius + 0.1)
	var f := (7.0 if crust and not cracked else 6.0) if state_t < 0.16 and room > 0.0 else 0.0
	_go(dt, yaw, f, f == 0.0)
	if not hit_done and state_t >= ai.m_hit:
		hit_done = true
		var fc := absf(U.wrap_angle(atan2(dx, dz) - yaw))
		var dy := P.y - y
		var ok := not P.dead and dist <= ai.reach + Config.radius and fc < 0.9 and dy > -0.8 and dy < 1.2      # (a jump clears it)
		bump_hit = ok
		E.push({"t": "robot_atk", "id": id, "kind": "melee", "ph": "hit" if ok else "miss", "x": x + sin(yaw) * 1.0, "y": y + 0.6, "z": z + cos(yaw) * 1.0})
		if ok:
			E.c.hurt_player(P, ai.m_dmg, x, z, "melee")
			P.invuln = maxf(P.invuln, 1.0)      # (gentle: after one bump no dream can bump you for a second, so a pack never chains you; the old platformers' hit-and-blink)
	if state_t >= ai.m_act:
		set_(&"recover")


func _die() -> void:
	super._die()
	corpse_t = 1.4
