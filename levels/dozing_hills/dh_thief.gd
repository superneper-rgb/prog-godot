class_name DhThief
extends Node3D
## THE DOZING HILLS' bell thief chase (dh_level.gd; 2026-12-01, the rest of the level past the slice). Spyro 1's egg thieves, done the PROG way.
##   THE GETAWAY  Pim wakes, finds the lullaby bells gone, and the thief (its model: dh_tenders.gd Thief) bursts out from behind the island tower and strides across the lake
##                on its stilts to the north meadow. The camera follows it a moment. It waits there, jingling its sack at you (it is that sort of creature).
##   THE CHASE    Come close and it runs: a loop round the north meadow (LOOP), up the hamlet's ramp and across its terrace, past the giant's chin, round behind the ring
##                knoll and back along the shore. It is a little faster than Tommy, so you catch it by cutting across the loop or at its corners (RESTS), where it
##                stops to taunt you. Fall far behind and it slows to let you catch up (the old thieves did too).
##   THE CATCH    Only the blade catches it: bullets whizz past (it hops aside; a hint says so once). Each blade hit knocks it over and a bell flies out of the sack in a spray
##                of beads; then it bolts. The third hit and it drops the whole sack and scampers off over the wall. Walk over the sack: the bells are yours (dhBells).
## Saved: dhThiefSeen (it has run off to the meadow), dhBells (caught). Reloaded mid-chase, it waits on the meadow again.

const INTRO: Array[Vector3] = [Vector3(-6.0, 0.0, 103.0), Vector3(2.0, 0.0, 112.0), Vector3(14.0, 0.0, 121.0), Vector3(30.0, 0.0, 127.0)]
const INTRO_SPEED := 10.0
const TRACK_T := 2.6
## The loop round the north meadow, closed (the last point runs back to the first). x, z.
const LOOP: Array[Vector2] = [Vector2(30.0, 127.0), Vector2(22.5, 128.5), Vector2(22.5, 136.8), Vector2(34.0, 146.0), Vector2(46.0, 150.0), Vector2(44.0, 157.5),
	Vector2(40.0, 162.0), Vector2(20.0, 170.0), Vector2(0.0, 176.0), Vector2(-20.0, 172.0), Vector2(-44.0, 162.0), Vector2(-30.0, 158.0), Vector2(-16.0, 151.5),
	Vector2(-8.0, 138.0), Vector2(-10.0, 128.0), Vector2(10.0, 126.0)]
const RESTS: Array[int] = [4, 8, 10, 14]      # the corners where it stops to taunt
const REST_T := 2.2
const WAKE_R := 13.0                  # come this close and it runs
const SPEED := 6.9                    # (Tommy runs at 6.2)
const SPEED_NEAR := 8.4               # right on its tail
const SPEED_FAR := 4.2                # far behind: it dawdles
const BOLT := 10.5                    # after a hit
const BOLT_T := 2.0
const STUN_T := 1.1
const HITS := 3
const BELL_BEADS := 4                 # each bell knocked out: this many 5-beads
const ID := 97700

enum { HIDDEN, INTRO_RUN, WAITING, CHASE, STUN, FLEE, GONE }

var lv: DozingHillsLevel
var model: DhTenders.Thief
var state := HIDDEN
var hits := 0
var _pts: Array[Vector3] = []         # the loop, as points
var _cum: Array[float] = []           # distance along it at each point
var _len := 0.0
var _s := 0.0                         # where it is along the loop
var _next_rest := 0
var _rest := 0.0
var _stun := 0.0
var _bolt := 0.0
var _intro_i := 0
var _track := 0.0
var _y := 0.0
var _yaw := 0.0
var _flee_to := Vector3.ZERO
var _flee_t := 0.0
var _hinted := false
var _target: Target
var _in_targets := false
var _bells: AudioStreamPlayer3D
var _sack: Node3D
var _sack_t := 0.0
var _ding: AudioStream


func _init(level: DozingHillsLevel) -> void:
	lv = level
	name = "Thief"


func build() -> void:
	model = DhTenders.Thief.new(lv)
	model.scale = Vector3.ONE * 1.3
	add_child(model)
	model.visible = false
	if ResourceLoader.exists("res://assets/sfx/dozing_hills/bells_loop.wav"):
		var st := (load("res://assets/sfx/dozing_hills/bells_loop.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * st.mix_rate) - 1
		_bells = AudioStreamPlayer3D.new()
		_bells.stream = st
		_bells.bus = &"SFX"
		_bells.unit_size = 14.0
		_bells.max_distance = 140.0
		_bells.volume_db = 2.0
		model.add_child(_bells)
	_ding = load("res://assets/sfx/dozing_hills/bead_big.wav") if ResourceLoader.exists("res://assets/sfx/dozing_hills/bead_big.wav") else null
	for p: Vector2 in LOOP:
		_pts.append(Vector3(p.x, 0.0, p.y))
	_cum.append(0.0)
	for i in _pts.size():
		var a := _pts[i]
		var b := _pts[(i + 1) % _pts.size()]
		_len += Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
		_cum.append(_len)
	_target = Target.new(ID, LOOP[0].x, LOOP[0].y, 0.0, {"r": 0.9, "h": 3.4, "max": 999.0, "hp": 999.0, "w": 0.0, "impervious": true, "on_hit": _hit})
	# what it carries: the bells' beads (each bell knocked out sprays BELL_BEADS 5-beads)
	lv.beads.reserve(HITS * BELL_BEADS * 5)
	if Game.story_get("dhBells"):
		lv.beads.count_taken(HITS * BELL_BEADS * 5)
		state = GONE
	elif Game.story_get("dhThiefSeen"):
		_wait()


## Pim's talk is over: out it comes from behind the island tower
func intro() -> void:
	if state != HIDDEN:
		return
	state = INTRO_RUN
	_intro_i = 0
	model.visible = true
	_y = _ground(INTRO[0].x, INTRO[0].z)
	model.position = Vector3(INTRO[0].x, _y, INTRO[0].z)
	if _bells != null:
		_bells.play()
	var shout: Variant = lv.tenders.line("p_03", "Hey! Those are ours! Without the bells it's going to wake up!")
	var text: String = shout if shout is String else String(shout["text"])
	Game.hud.subtitle({"name": "PIM", "text": text, "speech": true, "dur": 3.2})
	if shout is Dictionary:
		var p := AudioStreamPlayer.new()
		p.stream = load(String(shout["clip"]))
		p.bus = &"SFX"
		add_child(p)
		p.finished.connect(p.queue_free)
		p.play()
	_track = TRACK_T


func _wait() -> void:
	state = WAITING
	model.visible = true
	_s = 0.0
	_next_rest = 0
	_y = _ground(LOOP[0].x, LOOP[0].y)
	model.position = Vector3(LOOP[0].x, _y, LOOP[0].y)
	if _bells != null and not _bells.playing:
		_bells.play()
	_join()


## its own ground: the land, or the lake's top (it strides over the water on its stilts)
func _ground(x: float, z: float) -> float:
	var g := lv.ground.ground_y(x, z)
	var w := lv.ground.water_y(x, z)
	return maxf(g, w) if not is_nan(w) else g


func _join() -> void:
	if not _in_targets and Game.combat != null:
		Game.combat.targets.append(_target)
		_in_targets = true


func _leave() -> void:
	if _in_targets and Game.combat != null:
		Game.combat.targets.erase(_target)
	_in_targets = false


## where along the loop -> a point on it, and the way it runs there
func _at(s: float) -> Array:
	s = fposmod(s, _len)
	var i := 0
	while i < _pts.size() - 1 and _cum[i + 1] < s:
		i += 1
	var a := _pts[i]
	var b := _pts[(i + 1) % _pts.size()]
	var u := (s - _cum[i]) / maxf(_cum[i + 1] - _cum[i], 0.01)
	return [a.lerp(b, u), atan2(b.x - a.x, b.z - a.z), i]


func update(dt: float) -> void:
	var P := Game.player
	match state:
		HIDDEN, GONE:
			_sack_update(dt)
			return
		INTRO_RUN:
			var to := INTRO[_intro_i + 1]
			var at := model.position
			var d := Vector2(to.x - at.x, to.z - at.z)
			var step := INTRO_SPEED * dt
			if d.length() <= step:
				_intro_i += 1
				if _intro_i >= INTRO.size() - 1:
					Game.story_set("dhThiefSeen")
					_wait()
					return
			else:
				var n := d.normalized() * step
				_y = _ground(at.x + n.x, at.z + n.y)
				model.position = Vector3(at.x + n.x, _y, at.z + n.y)
				_yaw = atan2(d.x, d.y)
			model.pose(model.position, _yaw, dt, 1.0)
			if _track > 0.0:
				_track -= dt
				Game.rig.yaw = lerp_angle(Game.rig.yaw, atan2(model.position.x - P.x, model.position.z - P.z), minf(1.0, dt * 4.0))
		WAITING:
			_yaw = lerp_angle(_yaw, atan2(P.x - model.position.x, P.z - model.position.z), minf(1.0, dt * 5.0))
			model.pose(model.position, _yaw, dt, 0.0)
			_sync()
			if Vector2(P.x - model.position.x, P.z - model.position.z).length() < WAKE_R and absf(P.y - model.position.y) < 4.0:
				state = CHASE
				_rest = 0.0
				_next_rest = 0
		CHASE:
			_run(dt, P)
		STUN:
			_stun -= dt
			model.pose(model.position, _yaw, dt, -1.0)
			_sync()
			if _stun <= 0.0:
				if hits >= HITS:
					_drop_sack()
				else:
					state = CHASE
					_bolt = BOLT_T
					_rest = 0.0
		FLEE:
			_flee_t += dt
			var at := model.position
			var d := Vector2(_flee_to.x - at.x, _flee_to.z - at.z)
			var n := Vector2.ZERO
			if d.length() > 0.5:
				n = d.normalized() * BOLT * dt
				_y = _ground(at.x + n.x, at.z + n.y)
				_yaw = atan2(d.x, d.y)
			var hop := maxf(0.0, _flee_t - 2.2) * 12.0      # a last big bound up over the wall
			model.pose(Vector3(at.x + n.x, _y + hop, at.z + n.y), _yaw, dt, 1.0)
			if _flee_t > 3.4:
				state = GONE
				model.visible = false
				if _bells != null:
					_bells.stop()
	_sack_update(dt)


## round the loop: faster when you are close, slower when you are far, a stop at each corner
func _run(dt: float, P: Player) -> void:
	var here := model.position
	var dist := Vector2(P.x - here.x, P.z - here.z).length()
	if _rest > 0.0:
		_rest -= dt
		_yaw = lerp_angle(_yaw, atan2(P.x - here.x, P.z - here.z), minf(1.0, dt * 6.0))
		model.pose(here, _yaw, dt, 0.0)
		_sync()
		if dist < 2.4:      # (too close: it cuts the taunt short)
			_rest = minf(_rest, 0.25)
		return
	var v := SPEED
	if _bolt > 0.0:
		_bolt -= dt
		v = BOLT
	elif dist < 7.0:
		v = SPEED_NEAR
	elif dist > 26.0:
		v = SPEED_FAR
	var s0 := _s
	_s += v * dt
	# a corner it stops at
	var ri: int = RESTS[_next_rest % RESTS.size()]
	var rs := _cum[ri]
	var lap := floorf(s0 / _len) * _len
	if s0 < lap + rs and _s >= lap + rs and _bolt <= 0.0:
		_s = lap + rs
		_rest = REST_T
		_next_rest += 1
	elif s0 < lap + rs and _s >= lap + rs:
		_next_rest += 1      # (bolting past it after a hit)
	var r: Array = _at(_s)
	var p: Vector3 = r[0]
	var gy := _ground(p.x, p.z)
	_y = gy if gy >= _y else move_toward(_y, gy, 11.0 * dt)      # (off the terrace's edge it drops, a hop down)
	_yaw = lerp_angle(_yaw, float(r[1]), minf(1.0, dt * 10.0))
	model.pose(Vector3(p.x, _y, p.z), _yaw, dt, v / SPEED)
	_sync()


func _sync() -> void:
	var p := model.position
	_target.x = p.x
	_target.z = p.z
	_target.bx = p.x
	_target.bz = p.z
	_target.y = p.y


## Combat.damage on the thief (it is "impervious": combat draws nothing itself). The blade catches it; anything else whizzes past.
func _hit(_pt: Variant, from: Variant, _amount: float) -> void:
	if state != CHASE and state != WAITING:
		return
	var bl: BladeSim = Game.combat.blade
	if not (bl.stage > 0 and bl.hit_ids.has(_target)):
		model.dodge()
		if not _hinted:
			_hinted = true
			Game.hud.toast("Too quick for bullets. Catch it with the blade!", 3.5)
		return
	hits += 1
	state = STUN
	_stun = STUN_T
	_rest = 0.0
	var at := model.position + Vector3(0.0, 2.6, 0.0)
	lv.beads._burst(at, 2, BELL_BEADS)
	Game.fx.sparks(at, 22, 3.6, null, 0xffd860)
	model.lose_bell()
	if _ding != null:
		var p := AudioStreamPlayer3D.new()
		p.stream = _ding
		p.bus = &"SFX"
		p.position = at
		add_child(p)
		p.finished.connect(p.queue_free)
		p.play()
	if from != null:
		_yaw = atan2(float(from.x) - model.position.x, float(from.z) - model.position.z)


## the third hit: the sack drops, and off it goes over the nearest wall
func _drop_sack() -> void:
	state = FLEE
	_flee_t = 0.0
	_leave()
	var at := model.position
	model.drop_sack()
	_sack = Node3D.new()
	_sack.name = "BellSack"
	add_child(_sack)
	_sack.position = at + Vector3(0.0, 2.5, 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = DhTenders.Thief.sack_geo().mesh(lv.mats["vc"])
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sack.add_child(mi)
	_sack_t = 0.0
	var side := -1.0 if at.x < 0.0 else 1.0
	var wx := DhGround._walls(at.z, DhGround.WALL_W if side < 0.0 else DhGround.WALL_E)
	_flee_to = Vector3(wx - side * 2.0, 0.0, at.z + 6.0)


func _sack_update(dt: float) -> void:
	if _sack == null:
		return
	_sack_t += dt
	var gy := lv.ground.ground_y(_sack.position.x, _sack.position.z)
	_sack.position.y = maxf(gy, _sack.position.y - dt * 9.0)
	_sack.rotation.y += dt * 1.5
	var P := Game.player
	if _sack_t > 0.6 and Vector3(P.x, P.y + 0.5, P.z).distance_to(_sack.position) < 1.8:
		Game.fx.sparks(_sack.position + Vector3(0.0, 0.5, 0.0), 30, 3.0, null, 0xffe070)
		_sack.queue_free()
		_sack = null
		Game.story_set("dhBells")
		Game.hud.toast("THE LULLABY BELLS", 3.0)
		if _ding != null:
			var p := AudioStreamPlayer.new()
			p.stream = _ding
			p.bus = &"SFX"
			add_child(p)
			p.finished.connect(p.queue_free)
			p.play()


func _exit_tree() -> void:
	_leave()
