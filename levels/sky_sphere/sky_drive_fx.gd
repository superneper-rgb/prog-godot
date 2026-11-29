class_name SkyDriveFx
extends Node
## The Overcurrent's sound and nitro exhaust: the player's engine, wind, boost, slide and scrape, the rivals' engines, hits, pass-bys, pickups and the race's signals.
## The sounds are real files, assets/sfx/race/*.wav, built by tools/race_audio/ (2026-11-21: generated takes, cut and levelled there; before that everything here was a sine or a noise
## burst synthesized at load, and the user's word for it was "no good sound effects").
## The engine is five real engines held at one pitch each (a race car low in its revs, a rotary, the race car higher, the same flat out, a superbike), crossfaded up the scale and pitched
## to one note, so it deepens and screams as a real one does; under them the lowest band again an octave down and a jet turbine's thrust, over them a turbine whine that follows the
## speed and nothing else, and a throb at the line. Off the throttle the whole engine goes behind a low-pass (its own bus, made in build() and removed with this node). The note climbs in four thruster stages: at each one it drops
## a fifth and climbs again, so it keeps rising through the whole of an acceleration while the whine tells the true speed. STAGES off: one long climb.
## How to drive it: build() once; start() and stop() round a race; suspend() for a pause; every frame drive() for the player's craft and rival() for each rival; and as things happen
## cue() / cue_at(), impact() / impact_at(), whoosh(), boost_on() and hold(). Everything is loaded and every player made in build(): nothing is allocated in play.

## The first twelve are what the race has always asked for (each now a real sound). The rest name one thing each.
enum Cue { TICK, GO, BOOST, SCRAPE, CRASH, TAKEDOWN, SMASH, ITEM, DROP, ZAP, HARPOON, SHELL,
	COUNT, CHECKPOINT, FINISH, ICON, ICON_RED, ITEM_BOX, ROULETTE_SET, NEAR_MISS, MINI_1, MINI_2, MINI_3, MINI_FIRE, TRICK, PAD,
	LATCH, SHELL_HIT, PULSE, OVERCHARGE, CRUSHER, BALL, COLLAPSE, EXPLODE }
enum Hit { WALL, CRAFT, LAND, PROP, EXPLODE, CRUSHER }     ## what was hit: impact() and impact_at()
enum Pass { PYLON, GANTRY, TUNNEL, CRAFT, BALL }           ## what went by: whoosh()
enum Hold { ROULETTE, REEL, SHELL }                        ## sounds that last while something does: hold()

const DIR := "res://assets/sfx/race/"
const ENGINE_BUS := &"RaceEngine"
const MASTER_DB := -7.0            # the loops (engine, wind, boost, slide) against the rest of the game: the engine at top speed sits near -22 dBFS RMS, as the old synthesized one did
const SHOTS_DB := -3.0             # the one-shots: a full-strength hit peaks near -6 dBFS (the game's own vehicle crash peaks at 0)
const TOP := 82.0                  # the craft's top speed without boost, m/s (RaceCar.V_TOP)
const ENGINE_F: Array[float] = [82.2, 99.9, 161.1, 204.7, 233.2]     # the note each engine band holds as recorded, Hz (tools/race_audio/process.py prints them: a rebuilt band, a new number)
const RIVAL_F := 203.8                                                # ... and the rivals' loop
const STAGES := true
const STAGE_UP: Array[float] = [28.0, 50.0, 70.0]                    # m/s where the next thruster stage cuts in (the last runs on through the boost, so a boost only climbs)
const STAGE_DOWN := 6.0                                               # ... and how far under it the speed must fall before it drops back
const STAGE_TOP := 125.0
const STAGE_F_LO: Array[float] = [50.0, 90.0, 122.0, 152.0]           # the note at the bottom and the top of each stage
const STAGE_F_HI: Array[float] = [112.0, 152.0, 188.0, 262.0]
const F_IDLE := 50.0
const F_TOP := 176.0               # the note at TOP in the last stage
const LP_SHUT := 900.0             # the engine's low-pass off the throttle, Hz ...
const LP_OPEN := 16000.0           # ... and on it
const SOUND_C := 240.0             # the speed of sound for the rivals' doppler (slower than air's: the shift is half as big again)
const RIVALS := 6
const RIVAL_REACH := 190.0
const POOL := 10

static var _ribbon: ArrayMesh


class Exhaust:
	var jets: Array[MeshInstance3D] = []

	func _init(parent: Node3D, ports: Array[Vector3], color: Color) -> void:
		var glow := ShaderMaterial.new()
		glow.shader = preload("res://levels/sky_sphere/sky_plume.gdshader")
		glow.set_shader_parameter(&"plasma", color)
		for at: Vector3 in ports:
			var jet := SkyGeometry.part(parent, SkyDriveFx.ribbon_mesh(), glow, Transform3D(Basis.IDENTITY, at))
			jet.extra_cull_margin = 3.0
			jet.hide()
			jets.append(jet)

	func drive(revs: float, boost: float, time: float) -> void:
		for i in jets.size():
			var jet := jets[i]
			jet.visible = revs > 0.01 or boost > 0.01
			if jet.visible:
				var flutter := 0.95 + 0.05 * sin(time * 39.0 + i * 4.0)
				var width := 0.17 + revs * 0.08 + boost * 0.18
				jet.scale = Vector3(width, width, (0.46 + revs * 1.47 + boost * 6.6) * flutter)
				jet.set_instance_shader_parameter(&"power", boost)


## One looping layer: its player, and the level it is easing toward. Silent, it is paused where it stands.
class Loop:
	var player: AudioStreamPlayer
	var gain := 0.0

	func _init(owner: Node, stream: AudioStream, bus: StringName) -> void:
		player = AudioStreamPlayer.new()
		player.bus = bus
		player.stream = stream
		player.volume_db = -80.0
		owner.add_child(player)

	## target: linear, 1 = the file as written. rate: how fast the level follows, per second.
	func drive(target: float, pitch: float, dt: float, rate: float, master: float) -> void:
		if player.stream == null:
			return
		gain = U.damp(gain, target, rate, dt)
		if gain > 0.0006 or target > 0.0006:
			if not player.playing:
				player.play(randf() * player.stream.get_length())
			player.stream_paused = false
			player.volume_db = linear_to_db(maxf(gain * master, 0.00002))
			player.pitch_scale = clampf(pitch, 0.1, 4.0)
		elif player.playing and not player.stream_paused:
			gain = 0.0
			player.stream_paused = true

	func hush() -> void:
		gain = 0.0
		player.stop()


## The takes of one sound: never the same one twice running, and not again before its gap is up.
class Family:
	var takes: Array[AudioStream] = []
	var last := -1
	var gap := 0.05               # seconds before it may sound again (the same hit reported twice in a frame, a pad that fires every frame it is touched)
	var at := -99.0

	func pick() -> AudioStream:
		if takes.is_empty():
			return null
		var i := randi() % takes.size()
		if takes.size() > 1 and i == last:
			i = (i + 1) % takes.size()
		last = i
		return takes[i]


## What a cue plays and how.
class Spec:
	var family: Family = null
	var db := 0.0
	var pitch := 1.0
	var jitter := 0.0             # the pitch varies this much either way
	var unit := 18.0              # placed (cue_at): metres at which it is at full level
	var duck := 0.0               # how much it pushes the engine and wind down for a moment


## A placed one-shot. follow: it rides beside the camera (a pass-by) instead of staying where it happened.
class Voice:
	var player: AudioStreamPlayer3D
	var follow := false
	var offset := Vector3.ZERO


var counts := {}                    # tests: how many times each file was started (counting on)
var counting := false
var _master := 1.0
var _running := false
var _suspended := false
var _engine_lp: AudioEffectLowPassFilter
var _flat: AudioStreamPlayer
var _poly: AudioStreamPlaybackPolyphonic
var _voices: Array[Voice] = []
var _voice_i := 0
var _rivals: Array[AudioStreamPlayer3D] = []
var _rival_tune: Array[float] = []
var _specs: Array[Spec] = []
var _bands: Array[Loop] = []
var _sub: Loop
var _whine: Loop
var _thrust: Loop
var _idle: Loop
var _wind: Loop
var _mag: Loop
var _burn: Loop
var _skid: Loop
var _scrape: Loop
var _reel: Loop
var _shell: Loop
var _loops: Array[Loop] = []
var _ignite: Family
var _tail: Family
var _tick: Family
var _hit_light: Family
var _hit_heavy: Family
var _hit_craft: Family
var _land: Family
var _smash: Family
var _explode: Family
var _crusher: Family
var _pass: Array[Family] = []
# what the player's craft is doing (drive)
var _speed := 0.0
var _throttle := 0.0
var _boost := 0.0
var _slip := 0.0
var _scraping := 0.0
var _airborne := false
var _magnetic := false
# the engine's own state
var _f := F_IDLE                    # the engine's note now, Hz
var _stage := 0
var _shift := 0.0                   # just changed stage: a short dip
var _load := 0.0
var _burning := false
var _lit_at := -99.0                # when the boost last cracked, and when its burn began
var _burn_from := 0.0
var _tail_at := -99.0
var _duck := 0.0
var _mag_on := 0.0
var _clock := 0.0
var _holds: Array[bool] = [false, false, false]
var _tick_t := 0.0
var _pass_at: Array[float] = [-99.0, -99.0, -99.0, -99.0, -99.0]
var _cam_was := Vector3.ZERO
var _cam_fresh := false
var _listener_vel := Vector3.ZERO


# ------------------------------------------------------------------ setup ----

func build() -> void:
	name = "RaceSound"
	_master = db_to_linear(MASTER_DB)
	_make_engine_bus()
	_flat = AudioStreamPlayer.new()
	var many := AudioStreamPolyphonic.new()
	many.polyphony = 24
	_flat.stream = many
	_flat.bus = &"SFX"
	add_child(_flat)
	for i in POOL:
		var v := Voice.new()
		v.player = AudioStreamPlayer3D.new()
		v.player.bus = &"SFX"
		v.player.max_distance = 420.0
		v.player.panning_strength = 1.8
		v.player.attenuation_filter_cutoff_hz = 7000.0
		v.player.attenuation_filter_db = -12.0
		add_child(v.player)
		_voices.append(v)
	var rival_loop := _stream("rival")
	for i in RIVALS:
		var p := AudioStreamPlayer3D.new()
		p.bus = &"SFX"
		p.stream = rival_loop
		p.unit_size = 14.0
		p.max_db = -6.0                 # (a rival alongside is as loud as the player's own engine, never louder)
		p.max_distance = RIVAL_REACH + 20.0
		p.attenuation_filter_cutoff_hz = 4200.0
		p.attenuation_filter_db = -18.0
		p.panning_strength = 1.5
		add_child(p)
		_rivals.append(p)
		_rival_tune.append(0.92 + 0.035 * float((i * 5) % RIVALS))      # each rival's engine sits at its own pitch
	for i in ENGINE_F.size():
		_bands.append(_loop("eng-%d" % i, ENGINE_BUS))
	_sub = _loop("eng-0", ENGINE_BUS)
	_thrust = _loop("eng-thrust", ENGINE_BUS)
	_idle = _loop("eng-idle", ENGINE_BUS)
	_whine = _loop("eng-whine")
	_wind = _loop("wind")
	_mag = _loop("mag-hum")
	_burn = _loop("boost-burn")
	_skid = _loop("skid")
	_scrape = _loop("scrape")
	_reel = _loop("reel")
	_shell = _loop("shell-hum")
	_ignite = _family("boost-ignite", 3)
	_ignite.gap = 0.45
	_tail = _family("boost-tail")
	_tick = _family("tick")
	_hit_light = _family("hit-light", 3)
	_hit_heavy = _family("hit-heavy", 3)
	_hit_craft = _family("hit-craft", 3)
	_land = _family("land", 3)
	_smash = _family("smash", 3)
	_explode = _family("explode", 3)
	_crusher = _family("crusher", 2)
	_pass = [_family("whoosh-pylon", 3), _family("whoosh-gantry"), _family("whoosh-tunnel"), _family("whoosh-craft"), _family("ball-swoosh")]
	_specs.resize(Cue.size())
	var beep := _family("beep")
	var swish := _family("near-miss")
	var settle := _family("roulette-set")
	_spec(Cue.TICK, beep, -4.0)
	_spec(Cue.COUNT, beep, -4.0)
	_spec(Cue.GO, _family("go"), -2.0)
	_spec(Cue.BOOST, _ignite, -3.0, 1.0, 0.04, 18.0, 0.5)
	_spec(Cue.PAD, _ignite, -5.0, 1.1, 0.04, 18.0, 0.4)
	_spec(Cue.SCRAPE, _hit_light, -6.0, 1.0, 0.06)
	_spec(Cue.CRASH, _hit_heavy, -2.0, 1.0, 0.06, 26.0, 0.6)
	_spec(Cue.TAKEDOWN, _family("takedown"), -2.0, 1.0, 0.0, 18.0, 0.8)
	_spec(Cue.SMASH, _smash, -5.0, 1.0, 0.08, 18.0, 0.3)
	_spec(Cue.ITEM, settle, -2.0)
	_spec(Cue.ROULETTE_SET, settle, -2.0)
	_spec(Cue.ITEM_BOX, _family("item-box"), -5.0, 1.0, 0.03)
	_spec(Cue.DROP, _family("mine-drop"), -4.0, 1.0, 0.04, 14.0)
	_spec(Cue.ZAP, _family("mine-zap"), -3.0, 1.0, 0.05, 22.0, 0.5)
	_spec(Cue.HARPOON, _family("harpoon-fire"), -3.0, 1.0, 0.04, 16.0)
	_spec(Cue.LATCH, _family("harpoon-latch"), -3.0, 1.0, 0.04, 14.0)
	_spec(Cue.SHELL, _family("shell-up"), -3.0, 1.0, 0.0, 16.0)
	_spec(Cue.SHELL_HIT, _family("shell-hit"), -2.0, 1.0, 0.06, 20.0, 0.4)
	_spec(Cue.PULSE, _family("pulse"), -1.0, 1.0, 0.03, 30.0, 0.7)
	_spec(Cue.OVERCHARGE, _family("overcharge"), -6.0, 1.0, 0.0, 16.0)
	_spec(Cue.CHECKPOINT, _family("checkpoint"), -2.0)
	_spec(Cue.FINISH, _family("finish"), -3.0)
	_spec(Cue.ICON, _family("icon"), -3.0, 1.0, 0.05)
	_spec(Cue.ICON_RED, _family("icon-red"), -3.0, 1.0, 0.03)
	_spec(Cue.NEAR_MISS, swish, -3.0, 1.0, 0.08)
	_spec(Cue.TRICK, swish, -5.0, 1.4, 0.05)
	_spec(Cue.MINI_1, _family("mini-1"), -5.0)
	_spec(Cue.MINI_2, _family("mini-2"), -4.0)
	_spec(Cue.MINI_3, _family("mini-3"), -3.0)
	_spec(Cue.MINI_FIRE, _family("mini-fire"), -1.0, 1.0, 0.05, 18.0, 0.3)
	_spec(Cue.CRUSHER, _crusher, -1.0, 1.0, 0.06, 30.0, 0.4)
	_spec(Cue.BALL, _pass[Pass.BALL], -3.0, 1.0, 0.06, 22.0)
	_spec(Cue.COLLAPSE, _family("collapse"), -1.0, 1.0, 0.03, 40.0, 0.5)
	_spec(Cue.EXPLODE, _explode, -3.0, 1.0, 0.06, 30.0, 0.5)


func _exit_tree() -> void:
	var bus := AudioServer.get_bus_index(ENGINE_BUS)
	if bus >= 0:
		AudioServer.remove_bus(bus)      # (the level's own bus goes with the level)


func start() -> void:
	_running = true
	_suspended = false
	_flat.stream_paused = false
	_flat.play()
	_poly = _flat.get_stream_playback() as AudioStreamPlaybackPolyphonic
	_speed = 0.0
	_throttle = 0.0
	_boost = 0.0
	_slip = 0.0
	_scraping = 0.0
	_airborne = false
	_magnetic = false
	_f = F_IDLE
	_stage = 0
	_shift = 0.0
	_load = 0.0
	_burning = false
	_duck = 0.0
	_mag_on = 0.0
	_cam_fresh = false
	_listener_vel = Vector3.ZERO
	for i in _holds.size():
		_holds[i] = false


func stop() -> void:
	_running = false
	for l: Loop in _loops:
		l.hush()
	for p: AudioStreamPlayer3D in _rivals:
		p.stop()
	for v: Voice in _voices:
		v.player.stop()
	_flat.stop()
	_poly = null
	if _engine_lp != null:
		_engine_lp.cutoff_hz = LP_OPEN


func suspend(paused: bool) -> void:
	if paused == _suspended:
		return
	_suspended = paused
	_flat.stream_paused = paused
	for v: Voice in _voices:
		v.player.stream_paused = paused
	if paused:
		for l: Loop in _loops:
			l.player.stream_paused = true
		for p: AudioStreamPlayer3D in _rivals:
			p.stream_paused = true
	# (unpaused, each loop and rival comes back on its next drive() / rival() if it should be heard)


# -------------------------------------------------------------- every frame ----

## The player's craft, once a frame. speed m/s along the nose; throttle 0..1; boost 0..1 (RaceCar.boost_amt: the boost's crack and its tail are fired here from its rise and fall);
## slip 0..1 how hard it is sliding; scrape the wall contact's closing speed, m/s (RaceCar.scrape); airborne no pad down; magnetic on a loop's or the roll's deck.
func drive(dt: float, speed: float, throttle: float, boost: float, slip: float, scrape: float, airborne: bool, magnetic: bool) -> void:
	_speed = maxf(0.0, speed)
	_throttle = clampf(throttle, 0.0, 1.0)
	_boost = clampf(boost, 0.0, 1.5)
	_slip = clampf(slip, 0.0, 1.0)
	_scraping = maxf(0.0, scrape)
	_airborne = airborne
	_magnetic = magnetic
	_frame(dt)


## The old per-frame pair (drive() is both and more).
func rev(dt: float, speed: float, load: float, boost: float) -> void:
	_speed = maxf(0.0, speed)
	_throttle = clampf(load, 0.0, 1.0)
	_boost = clampf(boost, 0.0, 1.5)
	_frame(dt)


func slide(_dt: float, amount: float, scrape: float) -> void:
	_slip = clampf(amount, 0.0, 1.0)
	_scraping = maxf(0.0, scrape)


## A rival's engine, once a frame each (index 0..5): where it is, how it moves, revs 0..1 (its speed over the top speed does), alive false while it is wrecked or not racing.
func rival(index: int, at: Vector3, velocity: Vector3, revs: float, alive: bool) -> void:
	if index < 0 or index >= _rivals.size():
		return
	var p := _rivals[index]
	if p.stream == null:
		return
	var cam := get_viewport().get_camera_3d()
	var hear := alive and _running and not _suspended and cam != null
	var to := Vector3.ZERO
	var dist := 0.0
	if hear:
		to = cam.global_position - at
		dist = to.length()
		hear = dist < RIVAL_REACH
	if not hear:
		if p.playing and not p.stream_paused:
			p.stream_paused = true
		return
	var n := to / maxf(dist, 0.01)
	# doppler by hand (the engine's own needs the camera's tracking switched on, and a camera cut would throw it): how fast the two are closing along the line between them
	var shift := clampf((SOUND_C - _listener_vel.dot(n)) / maxf(SOUND_C - velocity.dot(n), 60.0), 0.6, 1.7)
	var k := clampf(revs, 0.0, 1.4)
	p.global_position = at
	p.pitch_scale = lerpf(86.0, F_TOP, minf(k, 1.0)) * (1.0 + 0.3 * maxf(k - 1.0, 0.0)) / RIVAL_F * _rival_tune[index] * shift      # (its note at full revs: the player's own at top speed)
	p.volume_db = lerpf(-10.0, -1.0, minf(k, 1.0)) + MASTER_DB
	if not p.playing:
		p.play(randf() * p.stream.get_length())
	p.stream_paused = false


func _frame(dt: float) -> void:
	if not _running or _suspended or dt <= 0.0:
		return
	_clock += dt
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var at := cam.global_position
		var v := (at - _cam_was) / dt
		if _cam_fresh and v.length() < 220.0:      # (faster than that is a cut, not a move)
			_listener_vel = _listener_vel.lerp(v, 1.0 - exp(-10.0 * dt))
		_cam_was = at
		_cam_fresh = true
		for vo: Voice in _voices:
			if vo.follow and vo.player.playing:
				vo.player.global_position = cam.global_transform * vo.offset
	var pace := clampf(_speed / TOP, 0.0, 1.5)
	var boost := minf(_boost, 1.0)
	# --- load: on the throttle or the boost; it comes on at once and falls away slower
	var load_want := clampf(_throttle * 0.86 + _boost * 0.5 + 0.06, 0.0, 1.0)
	_load = U.damp(_load, load_want, 14.0 if load_want > _load else 5.0, dt)
	# --- the note: up through the stages with the speed
	var f_want := lerpf(F_IDLE, F_TOP, pace)
	if STAGES:
		if _stage < STAGE_UP.size() and _speed > STAGE_UP[_stage]:
			_stage += 1
			_shift = 1.0
		elif _stage > 0 and _speed < STAGE_UP[_stage - 1] - STAGE_DOWN:
			_stage -= 1
		var s0 := 0.0 if _stage == 0 else STAGE_UP[_stage - 1]
		var s1 := STAGE_UP[_stage] if _stage < STAGE_UP.size() else STAGE_TOP
		f_want = lerpf(STAGE_F_LO[_stage], STAGE_F_HI[_stage], clampf((_speed - s0) / (s1 - s0), 0.0, 1.1))
	f_want *= 1.0 + 0.05 * boost + (0.06 if _airborne else 0.0) - 0.04 * (1.0 - _load)
	# held on the grid (or stopped), the throttle revs it free (no higher than the first stage soon reaches: off the line the note must climb, not sag back)
	var free := clampf(1.0 - _speed / 12.0, 0.0, 1.0) * _throttle
	var following := 16.0
	if free > 0.0:
		f_want = lerpf(f_want, 78.0, free * 0.85)
		following = 7.0
	_f = U.damp(_f, f_want, following, dt)
	_shift = maxf(0.0, _shift - dt * 7.0)
	_duck = maxf(0.0, _duck - dt * 2.5)
	var revs := clampf((_f - F_IDLE) / (F_TOP - F_IDLE), 0.0, 1.2)
	var m := _master * (1.0 - 0.32 * minf(_duck, 1.0))
	# --- the engine: the two bands either side of the note, both pitched to it
	var last := ENGINE_F.size() - 1
	var bi := 0
	while bi < last - 1 and _f >= ENGINE_F[bi + 1]:
		bi += 1
	var bt := clampf(log(_f / ENGINE_F[bi]) / log(ENGINE_F[bi + 1] / ENGINE_F[bi]), 0.0, 1.0)
	var level := lerpf(0.5, 1.0, minf(revs, 1.0)) * lerpf(0.6, 1.0, _load) * (1.0 - 0.25 * _shift)
	for j in ENGINE_F.size():
		var w := 0.0
		if j == bi:
			w = cos(bt * PI * 0.5)
		elif j == bi + 1:
			w = sin(bt * PI * 0.5)
		_bands[j].drive(w * level, _f / ENGINE_F[j], dt, 30.0, m)
	# and the lowest band again an octave under the note once the note has left it behind: the weight under the scream (its partials sit on the same grid)
	_sub.drive(smoothstep(105.0, 160.0, _f) * 0.5 * level, _f * 0.5 / ENGINE_F[0], dt, 30.0, m)
	_thrust.drive(_load * (0.3 + 0.7 * minf(revs, 1.0)) * 0.6 + boost * 0.2, 0.75 + 0.4 * revs, dt, 14.0, m)
	_idle.drive((1.0 - smoothstep(4.0, 20.0, _speed)) * 0.4 * (1.0 - 0.5 * _load), 0.95 + 0.25 * _load, dt, 8.0, m)
	_whine.drive(lerpf(0.07, 0.5, minf(pace, 1.0)) * (0.6 + 0.4 * _load) + 0.12 * boost, (420.0 + 1080.0 * pace) / 1000.0, dt, 20.0, m)
	if _engine_lp != null:
		# off the throttle the engine goes behind the low-pass; standing at the line it stays a third open, or the idle is only a rumble
		_engine_lp.cutoff_hz = LP_SHUT * pow(LP_OPEN / LP_SHUT, maxf(_load, 0.32 * (1.0 - minf(pace * 3.0, 1.0))))
	# --- air
	var rush := pow(minf(pace, 1.4), 1.8) * 0.85 + boost * 0.2 + (0.15 * pace if _airborne else 0.0)
	_wind.drive(rush, 0.6 + 0.65 * pace, dt, 8.0, m)
	_mag_on = U.damp(_mag_on, 1.0 if _magnetic else 0.0, 7.0, dt)
	_mag.drive(_mag_on * 0.85, 0.85 + 0.3 * pace, dt, 30.0, _master)
	# --- boost: the crack as it comes on, the burn while it lasts, the tail as it goes
	if not _burning and _boost > 0.3:
		_burning = true
		_burn_from = _clock
		if _ready_for(_ignite):
			_light(clampf(0.6 + 0.4 * _boost, 0.0, 1.0))
	elif _burning and _boost < 0.15:
		_cut()
	_burn.drive(boost, 0.95 + 0.1 * pace, dt, 22.0 if boost > _burn.gain else 9.0, _master)
	# --- sliding and grinding
	_skid.drive(0.0 if _airborne else pow(_slip, 0.8) * 0.9, 0.82 + 0.22 * _slip + 0.18 * pace, dt, 16.0, _master)
	_scrape.drive(clampf(_scraping / 6.0, 0.0, 1.0) * 1.1, 0.85 + 0.3 * pace, dt, 26.0, _master)
	# --- what is being held
	_reel.drive(0.7 if _holds[Hold.REEL] else 0.0, 1.0 + 0.15 * pace, dt, 20.0, _master)
	_shell.drive(0.8 if _holds[Hold.SHELL] else 0.0, 1.0, dt, 10.0, _master)
	if _holds[Hold.ROULETTE]:
		_tick_t -= dt
		if _tick_t <= 0.0:
			_tick_t = 0.07
			_play(_tick.pick(), -6.0, randf_range(0.96, 1.04))


# ------------------------------------------------------------ as things happen ----

## One of the race's sounds, straight to the ears (the player's own events, signals, stingers).
func cue(sound: Cue) -> void:
	var s := _specs[sound]
	if s == null or s.family == null:
		return
	if not _ready_for(s.family):
		return
	if s.family == _ignite:
		_light(db_to_linear(s.db + 3.0), s.pitch)
		return
	_duck = maxf(_duck, s.duck)
	_play(s.family.pick(), s.db, s.pitch * randf_range(1.0 - s.jitter, 1.0 + s.jitter))


## The same sound at a place in the world: it fades with distance and comes from its side.
func cue_at(sound: Cue, at: Vector3) -> void:
	var s := _specs[sound]
	if s == null or s.family == null or not _ready_for(s.family):
		return
	_play_at(s.family.pick(), at, s.db, s.pitch * randf_range(1.0 - s.jitter, 1.0 + s.jitter), s.unit)


## The boost coming on, strength 0..1 (a mini-turbo 0.5, the meter or a pad 1): the crack. drive() fires it by itself when boost rises; call this as the boost is given and the two
## count as one.
func boost_on(strength: float = 1.0) -> void:
	if _ready_for(_ignite):
		_light(strength)


## The boost cut short (drive() plays the tail by itself as boost falls away).
func boost_off() -> void:
	if _burning:
		_cut()


## Something hit the player's craft, strength 0..1 (a wall at about 30 m/s closing, a hard landing, is 1). Heard at the ears, not placed.
func impact(kind: Hit, strength: float) -> void:
	var k := clampf(strength, 0.0, 1.0)
	var family := _hit_family(kind, k)
	if not _ready_for(family):
		return
	_duck = maxf(_duck, k * 0.7)
	_play(family.pick(), lerpf(-14.0, 0.0, sqrt(k)) + _hit_trim(kind), randf_range(0.93, 1.07))


## A hit somewhere else on the track (a rival into a wall, a wreck, a crusher coming down).
func impact_at(at: Vector3, kind: Hit, strength: float) -> void:
	var k := clampf(strength, 0.0, 1.0)
	var family := _hit_family(kind, k)
	if not _ready_for(family):
		return
	_play_at(family.pick(), at, lerpf(-12.0, 0.0, sqrt(k)) + _hit_trim(kind), randf_range(0.93, 1.07), 30.0 if kind >= Hit.EXPLODE else 20.0)


## Something going by the player: side -1 on the right .. +1 on the left, closeness 0 (wide) .. 1 (a hair's width). Fire it as the thing is about a tenth of a second ahead:
## every take is loudest that long after it starts. Louder and higher the faster the craft is going.
func whoosh(kind: Pass, side: float, closeness: float) -> void:
	if _clock - _pass_at[kind] < 0.05:
		return
	_pass_at[kind] = _clock
	var pace := clampf(_speed / TOP, 0.0, 1.4)
	var k := clampf(closeness, 0.0, 1.0)
	var db := lerpf(-12.0, 0.0, k) + lerpf(-9.0, 1.0, minf(pace, 1.0))
	var pitch := lerpf(0.85, 1.22, minf(pace, 1.0)) * randf_range(0.94, 1.06)
	var stream := _pass[kind].pick()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		_play(stream, db, pitch)
		return
	var v := _voice()
	v.follow = true
	v.offset = Vector3(-clampf(side, -1.0, 1.0) * lerpf(7.0, 2.5, k), 0.4, -1.5)
	_start(v, stream, cam.global_transform * v.offset, db, pitch, 12.0)


## A sound that lasts while something does: the item roulette spinning (ticks), the harpoon's cable reeling, the ram shell's hum round the player. Off again when it ends.
func hold(kind: Hold, on: bool) -> void:
	_holds[kind] = on
	if kind == Hold.ROULETTE and on:
		_tick_t = 0.0


# ---------------------------------------------------------------- the works ----

## The engine's own bus, into SFX, with the low-pass the throttle opens. Made once; removed in _exit_tree.
func _make_engine_bus() -> void:
	var bus := AudioServer.get_bus_index(ENGINE_BUS)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, ENGINE_BUS)
	AudioServer.set_bus_send(bus, &"SFX")
	while AudioServer.get_bus_effect_count(bus) > 0:
		AudioServer.remove_bus_effect(bus, 0)
	_engine_lp = AudioEffectLowPassFilter.new()
	_engine_lp.cutoff_hz = LP_OPEN
	_engine_lp.resonance = 0.4
	AudioServer.add_bus_effect(bus, _engine_lp)


## May this sound start now? (And if so, it has.)
func _ready_for(family: Family) -> bool:
	if _clock - family.at < family.gap:
		return false
	family.at = _clock
	return true


## The boost's crack. One straight after another is a lighter thing (boost given again and again, as a row of pads does, must not be a row of explosions).
func _light(strength: float, pitch: float = 1.0) -> void:
	var fresh := clampf((_clock - _lit_at) / 2.5, 0.3, 1.0)
	_ignite.at = _clock
	_lit_at = _clock
	if not _burning:
		_burn_from = _clock
	_burning = true
	var k := clampf(strength, 0.0, 1.0) * fresh
	_duck = maxf(_duck, 0.5 * k)
	_play(_ignite.pick(), lerpf(-12.0, -2.0, k), pitch * randf_range(0.96, 1.05))


## The boost going out: its tail, if it burned long enough to have one and the last tail is not still in the air.
func _cut() -> void:
	_burning = false
	if _clock - _burn_from > 0.3 and _clock - _tail_at > 0.9:
		_tail_at = _clock
		_play(_tail.pick(), -7.0, randf_range(0.95, 1.05))


func _hit_family(kind: Hit, k: float) -> Family:
	match kind:
		Hit.CRAFT:
			return _hit_craft
		Hit.LAND:
			return _land
		Hit.PROP:
			return _smash
		Hit.EXPLODE:
			return _explode
		Hit.CRUSHER:
			return _crusher
	return _hit_heavy if k > 0.45 else _hit_light


func _hit_trim(kind: Hit) -> float:
	match kind:
		Hit.PROP:
			return -4.0
		Hit.EXPLODE:
			return -3.0
		Hit.CRUSHER:
			return -1.0
	return -2.0


func _play(stream: AudioStream, db: float, pitch: float) -> void:
	if stream == null or _poly == null or not _running:
		return
	if counting:
		counts[stream.resource_path.get_file()] = int(counts.get(stream.resource_path.get_file(), 0)) + 1
	_poly.play_stream(stream, 0.0, db + SHOTS_DB, clampf(pitch, 0.1, 4.0))


func _play_at(stream: AudioStream, at: Vector3, db: float, pitch: float, unit: float) -> void:
	if stream == null or not _running:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		_play(stream, db - 6.0, pitch)
		return
	if cam.global_position.distance_squared_to(at) > 400.0 * 400.0:
		return
	var v := _voice()
	v.follow = false
	_start(v, stream, at, db, pitch, unit)


func _voice() -> Voice:
	# the next one that is free, else the next one whatever it is doing
	for k in _voices.size():
		var v := _voices[(_voice_i + k) % _voices.size()]
		if not v.player.playing:
			_voice_i = (_voice_i + k + 1) % _voices.size()
			return v
	var taken := _voices[_voice_i]
	_voice_i = (_voice_i + 1) % _voices.size()
	return taken


func _start(v: Voice, stream: AudioStream, at: Vector3, db: float, pitch: float, unit: float) -> void:
	if counting:
		counts[stream.resource_path.get_file()] = int(counts.get(stream.resource_path.get_file(), 0)) + 1
	v.player.stream = stream
	v.player.global_position = at
	v.player.unit_size = unit
	v.player.max_db = db + SHOTS_DB
	v.player.volume_db = db + SHOTS_DB
	v.player.pitch_scale = clampf(pitch, 0.1, 4.0)
	v.player.stream_paused = _suspended
	v.player.play()


func _stream(file: String) -> AudioStream:
	var path := DIR + file + ".wav"
	if not ResourceLoader.exists(path):
		push_warning("race sound missing: " + path + " (node tools/race_audio/build.mjs builds it)")
		return null
	return load(path) as AudioStream


func _loop(file: String, bus: StringName = &"SFX") -> Loop:
	var l := Loop.new(self, _stream(file), bus)
	_loops.append(l)
	return l


## The takes of a sound: file-1.wav .. file-n.wav, or file.wav alone (count 0).
func _family(file: String, count: int = 0) -> Family:
	var f := Family.new()
	if count == 0:
		var one := _stream(file)
		if one != null:
			f.takes.append(one)
		return f
	for i in count:
		var take := _stream("%s-%d" % [file, i + 1])
		if take != null:
			f.takes.append(take)
	return f


func _spec(sound: Cue, family: Family, db: float, pitch: float = 1.0, jitter: float = 0.0, unit: float = 18.0, duck: float = 0.0) -> void:
	var s := Spec.new()
	s.family = family
	s.db = db
	s.pitch = pitch
	s.jitter = jitter
	s.unit = unit
	s.duck = duck
	_specs[sound] = s


static func ribbon_mesh() -> ArrayMesh:
	if _ribbon != null:
		return _ribbon
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	const CORNERS: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for i in 3:
		var across := Vector3.RIGHT.rotated(Vector3.BACK, PI * i / 3.0)
		for uv: Vector2 in CORNERS:
			mesh.set_uv(uv)
			mesh.add_vertex(across * ((uv.x * 2.0 - 1.0) * lerpf(1.0, 0.38, uv.y)) + Vector3.FORWARD * uv.y)
	_ribbon = mesh.commit()
	return _ribbon
