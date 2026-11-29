class_name FwhForeman
extends RefCounted
## THE FOREMAN (FOINT WAREHOUSE, the Yard): the export loader, the level's boss. Rebuilt 2026-11-25 on the original warehouse's Foreman (levels/warehouse/wh_foreman.gd,
## after JS boss.js and foreman-pose.js) when the user rated the 11-23 one far below it in everything: life size again (that one stood at 0.85), its stride walk that
## plants a foot every 0.56 s, its eight attacks, each with its wind-up and its mark on the floor (the ram's lane, missile rings, purge lanes, the press's mark, the low
## fork sweep, the rivet fan, the pile driver's waves, falling cargo), chains of them from phase 2, the eye that opens slowly after every attack, its sound cues, the
## chassis high enough to run under. One pose (pose()) drives the model, the weapon origins and the hits, as in the original.
## Changed from the original: the cargo falls where he is standing (the original's three spots were fixed), the purge lanes are the level's, and from the 11-23 one:
## every hit drains the bar through armour (the open eye takes 3x), a health cell is knocked out of it every 12% of its hp, the shake of its weight.
## Simulation only: FwhForemanView draws it. Boss space: +z its front, +x its press side, -x its fork side, metres.

const ID := 97100
const HP := 7000.0
const ARMOR := 0.3
const EYE := 3.0
const CELL_EVERY := 0.12
const CELL_HP := 30.0
const PHASE_2 := 0.66
const PHASE_3 := 0.33
const INTRO := 2.0
const TRANSITION := 1.6
const RECOVERY: Array[float] = [4.2, 3.6, 3.1]
# its walk
const STRIDE := 0.56
const TURN := 1.05
const STEP := 2.1
const MAX_WAIT := 3.0
const WINDUP_TURN := 2.1
# the attacks (the original's tuning, JS levels/warehouse tuning.boss)
const RAM_WARN := 1.35
const RAM_DUR := 0.8
const RAM_REACH := 13.0
const RAM_R := 3.8
const RAM_DMG := 26.0
const SALVO_WARN := 1.25
const SALVO_GAP := 0.65
const SALVO_SHOTS: Array[int] = [3, 4, 6]
const SALVO_R := 2.35
const SALVO_DMG := 20.0
const PURGE_WARN := 2.2
const PURGE_DUR := 3.6
const PURGE_H := 1.1
const PURGE_DMG := 18.0
const STAMP_WARN := 1.4
const STAMP_LOCK := 0.65
const STAMP_R := 2.6
const STAMP_DMG := 22.0
const SWEEP_WARN := 1.5
const SWEEP_DUR := 1.35
const SWEEP_DMG := 18.0
const SWEEP_H := 1.0
const BURST_WARN := 1.4
const BURST_SHOTS := 3
const BURST_GAP := 0.25
const BURST_RAYS: Array[int] = [5, 7, 9]
const BURST_SPREAD := 0.09
const BURST_SPEED := 17.0
const BURST_DMG := 6.0
const POUND_WARN := 1.6
const POUND_SPEED := 8.0
const POUND_MAX := 38.0
const POUND_DMG := 22.0
const POUND_H := 1.0
const POUND_EVERY := 1.1
const DROP_WARN := 1.6
const DROP_LOCK := 0.9
const DROP_R := 2.4
const DROP_DMG := 24.0
const DROP_HOLD := 6.0
const CARGO := 2.0                  # half a crate's side; it stands 1.2 high
const SEQ := {1: ["ram", "burst", "salvo", "sweep", "stamp"], 2: ["purge", "ram", "pound", "salvo", "drop"], 3: ["purge", "ram", "salvo", "pound", "drop"]}
const LABELS := {"ram": "FREIGHT RAM", "salvo": "MISSILE SALVO", "purge": "DECK PURGE", "stamp": "PRESS: dodge the raised hammer", "sweep": "FORK: jump the low sweep",
	"burst": "RIVETS: strafe through the gaps", "pound": "PILE DRIVER: jump the shockwave", "drop": "CARGO: clear the falling freight"}
const CHASSIS_R := 3.3
const CHASSIS_BOTTOM := 4.0
const FOOT_R := 1.25


## Where its two hands are and how its body leans, in boss space: one pose for the model, the weapons and the hits.
class Pose:
	var press := Vector3(5.2, 2.8, 3.0)
	var fork := Vector3(-5.2, 3.1, 3.0)
	var bob := 0.0
	var lean := 0.0
	var cannon_yaw := 0.0
	var cannon_pitch := 0.0
	var sweep := false

	func copy() -> Pose:
		var p := Pose.new()
		p.press = press
		p.fork = fork
		p.bob = bob
		p.lean = lean
		p.cannon_yaw = cannon_yaw
		p.cannon_pitch = cannon_pitch
		p.sweep = sweep
		return p


## A foot on the ground (world x, z; y is how high it is lifted), and which way it points.
class Foot:
	var p := Vector3.ZERO
	var yaw := 0.0


## One step of its walk: the body moves from one place to the next while one foot swings to its new spot.
class Stride:
	var t := 0.0
	var x0 := 0.0
	var z0 := 0.0
	var yaw0 := 0.0
	var x1 := 0.0
	var z1 := 0.0
	var yaw1 := 0.0
	var foot := 0
	var from := Vector3.ZERO
	var from_yaw := 0.0
	var dest := Vector3.ZERO


class Missile:
	var at := Vector3.ZERO
	var age := 0.0
	var hit := false


class Wave:
	var at := Vector3.ZERO
	var r := 0.0
	var hit := false


class Lane:
	var c := Vector3.ZERO
	var hx := 0.0
	var hz := 0.0
	var cool := 0.0


class Ram:
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var feet: Array[Vector3] = []
	var yaws: Array[float] = []
	var hit := false


class Cargo:
	var solid: World.Solid
	var at := Vector3.ZERO
	var left := 0.0


class Cell:
	var from := Vector3.ZERO
	var p := Vector3.ZERO
	var t := 0.0
	var taken := false


var world: World
var home := Vector3.ZERO
var home_yaw := 0.0
var area := Rect2()                 # where its middle may stand (x, z)
var lanes: Array[Rect2] = []        # the purge's floor lanes (x, z); the one he stands in goes live (and the next, in phase 3)
var on_message: Callable            # (text) -> the level shows it
var on_phase: Callable              # (phase) -> the level sends its support

var x := 0.0
var z := 0.0
var yaw := 0.0
var bob := 0.0
var hp := HP
var phase := 1
var mode := "waiting"               # waiting | intro | fight | transition | dying | dead
var move := ""                      # "" (walking) | ram salvo purge stamp sweep burst pound drop | recover | link
var mt := 0.0
var time := 0.0
var index := 0
var chain := 0
var next_move := ""
var exposed := false
var closing := false
var recovery := 0.0
var flash := 0.0
var kick := 0.0                     # a hit's jolt through the body
var label := ""
var dead := false
var walking := false
var steps := 0
var feet: Array[Foot] = []
var marks: Array[Vector3] = []
var waves: Array[Wave] = []
var missiles: Array[Missile] = []
var grid: Array[Lane] = []
var ram: Ram = null
var cargo: Array[Cargo] = []
var cells: Array[Cell] = []
var aim := Vector3.ZERO
var has_aim := false
var release: Pose = null
var sweep_a := 0.0
var events: Array[Dictionary] = []  # for the view: {"t": "step"|"impact"|"land"|..., "at": Vector3}

var _step := 0
var _locked := Vector3.ZERO
var _has_lock := false
var _stride: Stride = null
var _walk_t := 0.0
var _next_foot := 0
var _to_cell := 0.0

var chassis: World.Solid
var foot_solids: Array[World.Solid] = []
var crates: Array[World.Solid] = []
var cam: World.Solid
var t_body: Target
var t_legs: Target
var t_eye: Target


func _init(w: World, at: Vector3, face: float, p_area: Rect2, p_lanes: Array[Rect2]) -> void:
	world = w
	home = at
	home_yaw = face
	area = p_area
	lanes = p_lanes
	chassis = world.add({"kind": "disc", "cx": at.x, "cz": at.z, "hx": CHASSIS_R, "hz": CHASSIS_R, "r": CHASSIS_R, "bottom": CHASSIS_BOTTOM, "top": 9.5, "tag": "boss"})
	for i in 2:
		foot_solids.append(world.add({"kind": "disc", "cx": at.x, "cz": at.z, "hx": FOOT_R, "hz": FOOT_R, "r": FOOT_R, "bottom": 0.0, "top": 1.0, "tag": "boss"}))
	for i in 3:
		crates.append(world.add({"kind": "box", "cx": at.x, "cz": at.z, "hx": CARGO, "hz": CARGO, "bottom": 0.0, "top": 1.2, "tag": "cargo", "off": true}))
	# The boom must not swing into it (it has no collider the camera sees): a camera-only box over its shoulders and pods, off while he is inside its footprint.
	cam = world.add_camera_blocker({"kind": "box", "cx": at.x, "cz": at.z, "hx": 6.3, "hz": 4.4, "bottom": 0.0, "top": 40.0, "off": true})
	t_body = _make_target(0, 3.4, 4.0, 6.0, "body")
	t_legs = _make_target(1, 3.9, 0.0, 4.2, "legs")
	t_eye = _make_target(2, 1.3, 5.9, 2.6, "eye")
	reset()


func _make_target(k: int, r: float, y: float, h: float, part: String) -> Target:
	var t := Target.new(ID + k, home.x, home.z, y, {"r": r, "h": h, "max": 1e6, "hp": 1e6, "w": 0.0})
	t.boss = true
	t.heavy = true
	t.data["impervious"] = true
	t.data["foreman_part"] = part
	t.data["on_hit"] = func(_pt: Variant, _from: Variant, amount: float) -> void: _hit(part, amount)
	return t


func bind(on: bool) -> void:
	var C := Game.combat
	if C == null:
		return
	for t: Target in [t_body, t_legs, t_eye]:
		C.targets.erase(t)
		if on:
			C.targets.append(t)


# ---- boss space ---------------------------------------------------------------------------------------------------------------------------------------------------------------

static func smooth(v: float) -> float:
	v = clampf(v, 0.0, 1.0)
	return v * v * (3.0 - 2.0 * v)


## Boss space -> world (y unchanged)
func wp(lx: float, ly: float, lz: float) -> Vector3:
	return wp_at(x, z, yaw, lx, ly, lz)


static func wp_at(bx: float, bz: float, byaw: float, lx: float, ly: float, lz: float) -> Vector3:
	var c := cos(byaw)
	var s := sin(byaw)
	return Vector3(bx + lx * c + lz * s, ly, bz + lz * c - lx * s)


## World -> boss space (y unchanged)
func lp(p: Vector3) -> Vector3:
	var c := cos(yaw)
	var s := sin(yaw)
	var dx := p.x - x
	var dz := p.z - z
	return Vector3(dx * c - dz * s, p.y, dz * c + dx * s)


# ---- state --------------------------------------------------------------------------------------------------------------------------------------------------------------------

## Back to its place, waiting, at full health (a retry; the original's mid-fight checkpoints are not kept: a retry starts the fight over).
func reset() -> void:
	_clear_bolts()
	mode = "waiting"
	phase = 1
	hp = HP
	time = 0.0
	move = ""
	mt = 0.0
	index = 0
	chain = 0
	next_move = ""
	dead = false
	exposed = false
	closing = false
	flash = 0.0
	kick = 0.0
	marks.clear()
	waves.clear()
	missiles.clear()
	grid.clear()
	ram = null
	release = null
	has_aim = false
	x = home.x
	z = home.z
	yaw = home_yaw
	bob = 0.0
	steps = 0
	walking = false
	label = "THE FOREMAN"
	feet.clear()
	for s: float in [-1.0, 1.0]:
		var f := Foot.new()
		f.p = wp(s * 2.35, 0.0, 0.7)
		f.yaw = yaw
		feet.append(f)
	_step = 0
	_has_lock = false
	_stride = null
	_walk_t = 0.0
	_next_foot = 0
	_to_cell = HP * CELL_EVERY
	for q in cargo:
		q.solid.set_off(true)
	cargo.clear()
	for s in crates:
		s.set_off(true)
	cells.clear()
	events.clear()
	chassis.set_off(false)
	for s in foot_solids:
		s.set_off(false)
	_sync()


## Stand it here, its feet under it (tests, checkpoints)
func place(px: float, pz: float, pyaw: float) -> void:
	x = px
	z = pz
	yaw = pyaw
	_stride = null
	for i in feet.size():
		feet[i].p = wp(2.35 if i == 1 else -2.35, 0.0, 0.7)
		feet[i].yaw = yaw
	_sync()


## Wake up and fight.
func start() -> void:
	if mode != "waiting":
		return
	mode = "intro"
	mt = 0.0
	label = "THE FOREMAN: POWERING UP"
	bind(true)
	_snd("charge")


func core_aperture() -> float:
	if mode != "fight" or move != "recover":
		return 0.0
	return minf(smooth(mt / 0.45), smooth((recovery - mt) / 0.55))


## How far the dying fall has gone, 0..1
func fall() -> float:
	if mode == "dying":
		return smooth(mt / 3.2)
	return 1.0 if dead else 0.0


func sweep_frame() -> Vector4:
	var u := smooth((mt - SWEEP_WARN) / SWEEP_DUR)
	var a := -0.85 + 1.7 * u
	var settle := smooth(mt / SWEEP_WARN)
	return Vector4(-4.7 + sin(a) * 5.0, 3.1 - 2.45 * settle, 1.5 + cos(a) * 5.0, a)


## One pose drives the model, the weapon origins and the hits (JS foreman-pose.js).
func pose() -> Pose:
	var t := mt
	var P := Pose.new()
	P.bob = bob
	var mv := move if mode == "fight" else ""
	if mv == "stamp" and not marks.is_empty():
		var p := lp(marks[0])
		var rise := smooth(t / 0.75)
		var strike := smooth((t - STAMP_WARN + 0.25) / 0.25)
		var retract := smooth((t - STAMP_WARN - 0.24) / 0.65)
		P.press = Vector3(5.2 + (p.x - 5.2) * rise, 2.8 + 8.0 * rise - (10.8 - p.y) * strike + 2.8 * retract, 3.0 + (p.z - 3.0) * rise)
		P.lean = -0.13 * rise + 0.24 * strike
	if mv == "sweep":
		var f := sweep_frame()
		var v := smooth(t / 0.85)
		P.fork = Vector3(-5.2 + (f.x + 5.2) * v, f.y, 3.0 + (f.z - 3.0) * v)
		P.cannon_yaw = f.w * v
		P.lean = 0.06 * sin(f.w)
		P.sweep = true
	if mv == "burst":
		var recoil := exp(-fposmod(t - BURST_WARN, BURST_GAP) * 16.0) if t >= BURST_WARN else 0.0
		var v := smooth(t / 0.9)
		P.fork = Vector3(-5.2 + 0.4 * v, 3.1 + 3.9 * v, 3.0 + 3.0 * v - recoil * 0.7)
		P.lean = -recoil * 0.065
	if mv == "pound":
		var again := phase == 3 and t > POUND_WARN + 0.22 and t < POUND_WARN + POUND_EVERY
		var clock := t - POUND_WARN - 0.22 if again else t
		var windup := POUND_EVERY - 0.22 if again else POUND_WARN
		var strike := smooth((clock - windup + 0.3) / 0.3)
		var lift := smooth(clock / (0.4 if again else 0.9))
		P.press = Vector3(4.5, 2.8 + 8.0 * lift - 10.8 * strike, 5.0)
		P.fork = Vector3(-4.5, 3.0 + 6.0 * lift - 8.4 * strike, 5.0)
		P.bob -= strike * 0.55
		P.lean = -0.12 * lift + 0.22 * strike
	if mv == "drop":
		var lift := smooth(t / 0.75)
		var rel := smooth((t - DROP_WARN + 0.3) / 0.3)
		P.press = Vector3(6.8, 2.8 + 5.2 * lift - 0.8 * rel, 4.0)
		P.fork = Vector3(-6.8, 3.1 + 4.9 * lift - 0.8 * rel, 4.0)
		P.lean = -0.09 * lift
	if walking:
		var swing := sin(time * PI / STRIDE)
		P.press.z += swing * 0.45
		P.fork.z -= swing * 0.45
	if mv == "ram":
		var u := smooth(t / RAM_WARN)
		P.press = Vector3(5.5, 3.5 + u, 4.5)
		P.fork = Vector3(-5.5, 3.5 + u, 4.5)
		P.lean = 0.18 * u
	if mv == "salvo":
		P.lean = -0.1
		P.press.y += 0.6 * sin(t * 3.0)
		P.fork.y += 0.5
	if mv == "purge":
		var u := smooth(t / 0.75)
		P.press = Vector3(5.8, 2.8 + 4.0 * u, 3.0)
		P.fork = Vector3(-5.8, 3.1 + 4.0 * u, 3.0)
		P.lean = -0.08 * u
	if mv == "recover" or mv == "link":
		var u := smooth(t / 0.65)
		if release != null:
			P.press = release.press.lerp(P.press, u)
			P.fork = release.fork.lerp(P.fork, u)
			P.lean = release.lean * (1.0 - u)
			P.cannon_yaw = release.cannon_yaw * (1.0 - u)
			P.cannon_pitch = release.cannon_pitch * (1.0 - u)
		P.bob -= 0.18 * sin(minf(1.0, t / 0.8) * PI)
	if mv == "burst" and has_aim:
		var a := lp(aim)
		var dx := a.x - P.fork.x
		var dz := a.z - P.fork.z
		P.cannon_yaw = atan2(dx, dz)
		P.cannon_pitch = atan2(P.fork.y - a.y, Vector2(dx, dz).length())
	if mode == "transition":
		# a shudder as it shifts up a gear
		var u := sin(minf(1.0, mt / TRANSITION) * PI)
		P.press.y += 1.6 * u
		P.fork.y += 1.4 * u
		P.lean -= 0.1 * u
	P.lean += kick
	return P


# ---- hits ---------------------------------------------------------------------------------------------------------------------------------------------------------------------

## A hit on one of its parts: armour takes a little, the open eye a lot; every hit drains the bar.
func _hit(part: String, amount: float) -> void:
	if mode != "fight":
		return
	var open := part == "eye" and exposed
	var d := amount * (EYE if open else ARMOR)
	hp = maxf(0.0, hp - d)
	flash = 1.0
	kick = minf(0.09, kick + (0.03 if open else 0.006))
	var C := Game.combat
	var p := Vector3(t_eye.x, t_eye.y + 1.3, t_eye.z) if part == "eye" else Vector3(x, 5.0 + bob, z)
	C.events.append({"t": "dmg", "x": p.x, "y": p.y + 0.5, "z": p.z, "amount": roundi(d), "kill": false, "crowd": false})
	C.events.append({"t": "hit", "x": p.x, "y": p.y, "z": p.z, "npc": false, "crowd": false, "robot": true, "ux": 0.0, "uz": 0.0, "gy": 0.0, "tid": ID})
	_to_cell -= d
	if _to_cell <= 0.0 and hp > 0.0:
		_to_cell += HP * CELL_EVERY
		_drop_cell()
	if hp <= 0.0:
		_die()
		return
	var ph := 3 if hp <= HP * PHASE_3 else (2 if hp <= HP * PHASE_2 else 1)
	if ph > phase:
		phase = ph
		chain = 0
		grid.clear()
		missiles.clear()
		ram = null
		mode = "transition"
		mt = 0.0
		index = 0
		move = ""
		exposed = false
		walking = false
		_stride = null
		marks.clear()
		waves.clear()
		_clear_bolts()
		label = "PILE DRIVER ONLINE" if ph == 2 else "FOREMAN OVERDRIVE"
		if on_message.is_valid():
			on_message.call(label + " / " + ("YOUR BREAK IS OVER." if ph == 2 else "OVERTIME. NO EXCEPTIONS."))
		_snd("purge")
		_snd("charge")
		_shake(0.6)
		if on_phase.is_valid():
			on_phase.call(ph)


func _die() -> void:
	mode = "dying"
	mt = 0.0
	move = ""
	exposed = false
	walking = false
	label = "FOREMAN DISABLED"
	grid.clear()
	missiles.clear()
	ram = null
	_snd("shutdown")
	_clear_bolts()
	waves.clear()
	marks.clear()
	for q in cargo:
		q.solid.set_off(true)
	cargo.clear()
	bind(false)


## A health cell knocked out of it, flung toward the player: it lands and waits; walk into it for CELL_HP.
func _drop_cell() -> void:
	var P := Game.player
	var c := Cell.new()
	c.from = Vector3(x, 6.0 + bob, z)
	var d := Vector2(P.x - x, P.z - z) if P != null else Vector2(sin(yaw), cos(yaw))
	d = d.normalized() if d.length() > 0.1 else Vector2(sin(yaw), cos(yaw))
	var to := Vector2(x, z) + d * 7.0
	var g := world.ground_height(to.x, to.y, 0.3, 4.0)
	c.p = Vector3(to.x, (g if is_finite(g) else 0.0) + 0.45, to.y)
	cells.append(c)


func _clear_bolts() -> void:
	var C := Game.combat
	if C == null or C.enemies == null:
		return
	var L: Array = C.enemies.bolts
	for i in range(L.size() - 1, -1, -1):
		if L[i].owner == ID:
			L.remove_at(i)


func _hurt(P: Player, d: float) -> void:
	if Game.combat != null:
		Game.combat.hurt_player(P, d, x, z, "bolt")


func _snd(cue: String) -> void:
	var S: Variant = Game.sfx
	if S != null and S.enemy_audio != null and S.enemy_audio.has_method(&"boss_cue"):
		S.enemy_audio.boss_cue(cue, self)


func _shake(a: float) -> void:
	if Game.fx != null:
		Game.fx.shake = maxf(Game.fx.shake, a)


## The weight of a footfall: a short vertical thud in the camera, by how close it is.
func _thud(at: Vector3, a: float) -> void:
	var P := Game.player
	if Game.fx == null or P == null:
		return
	var d := Vector2(at.x - P.x, at.z - P.z).length()
	var k := a * clampf(1.0 - (d - 6.0) / 30.0, 0.15, 1.0)
	if k > Game.fx.vertical_shake * (Game.fx.vertical_shake_t / 0.1):
		Game.fx.vertical_shake = k
		Game.fx.vertical_shake_t = 0.1


# ---- the fight ----------------------------------------------------------------------------------------------------------------------------------------------------------------

## The point on its reach toward him (the press's mark)
func _contact(P: Player) -> Vector3:
	var d := Vector2(P.x - x, P.z - z)
	var L := d.length()
	if L == 0.0:
		d = Vector2(0, 1)
		L = 1.0
	var r := minf(12.0, L)
	return Vector3(x + d.x / L * r, 0.0, z + d.y / L * r)


## Can its middle stand here? Inside its area and clear of everything solid up to its hips within its body's radius (its own solids aside).
func _free(px: float, pz: float) -> bool:
	if not area.has_point(Vector2(px, pz)):
		return false
	for s in foot_solids:
		s.set_off(true)
	var bad := world.blocked(px, pz, 0.0, 4.0, 3.9, 0.35)
	for s in foot_solids:
		s.set_off(dead)
	return not bad


func begin(nm: String, P: Player) -> void:
	if nm == "recover":
		_expose()
		return
	_snd("charge")
	missiles.clear()
	grid.clear()
	ram = null
	has_aim = false
	move = nm
	mt = 0.0
	_step = 0
	_has_lock = false
	exposed = false
	marks.clear()
	waves.clear()
	walking = false
	bob = 0.0
	_stride = null
	label = LABELS[nm]
	match nm:
		"ram":
			var d := Vector2(P.x - x, P.z - z)
			var L := maxf(0.001, d.length())
			var reach := 0.0
			var r := 0.5
			while r <= minf(RAM_REACH, L):
				if not _free(x + d.x / L * r, z + d.y / L * r):
					break
				reach = r
				r += 0.5
			if reach < 2.0:
				begin("salvo", P)
				return
			ram = Ram.new()
			ram.from = Vector2(x, z)
			ram.to = Vector2(x + d.x / L * reach, z + d.y / L * reach)
			for f in feet:
				ram.feet.append(f.p)
				ram.yaws.append(f.yaw)
			yaw = atan2(d.x, d.y)
		"purge":
			var k := _lane_of(P)
			var pick: Array[int] = [k]
			if phase == 3 and lanes.size() > 1:
				pick.append((k + 1) % lanes.size())
			for i in pick:
				var R := lanes[i]
				var q := Lane.new()
				q.c = Vector3(R.get_center().x, 0.0, R.get_center().y)
				q.hx = R.size.x * 0.5
				q.hz = R.size.y * 0.5
				grid.append(q)
		"stamp":
			marks.append(_contact(P))
		"drop":
			var n := 3 if phase == 3 else 2
			var base := Vector3(P.x, 0.0, P.z)
			var spots := [Vector2.ZERO, Vector2(5.5, 3.5), Vector2(-5.0, 4.5), Vector2(4.0, -5.5), Vector2(-5.5, -4.0)]
			for s: Vector2 in spots:
				if marks.size() >= n:
					break
				var c := _cargo_spot(base + Vector3(s.x, 0.0, s.y))
				if c != Vector3.INF:
					marks.append(c)


## The lane he is in, or the nearest
func _lane_of(P: Player) -> int:
	var best := 0
	var bd := INF
	for i in lanes.size():
		var R := lanes[i]
		var c := Vector2(clampf(P.x, R.position.x, R.end.x), clampf(P.z, R.position.y, R.end.y))
		var d := c.distance_to(Vector2(P.x, P.z))
		if d < bd:
			bd = d
			best = i
	return best


## Where a crate can come down near p: on the yard floor, clear of what stands there and of the other crates; INF if nowhere close.
func _cargo_spot(p: Vector3) -> Vector3:
	var R := area.grow(5.0)
	for k in 6:
		var a := float(k) * 1.1
		var q := p + (Vector3(cos(a), 0.0, sin(a)) * (2.5 if k < 3 else 5.0) if k > 0 else Vector3.ZERO)
		q.x = clampf(q.x, R.position.x + CARGO, R.end.x - CARGO)
		q.z = clampf(q.z, R.position.y + CARGO, R.end.y - CARGO)
		var clear := true
		for m in marks:
			if absf(m.x - q.x) < CARGO * 2.2 and absf(m.z - q.z) < CARGO * 2.2:
				clear = false
		for s in foot_solids:
			s.set_off(true)
		if clear and not world.blocked(q.x, q.z, 0.0, 3.0, CARGO * 1.1, 0.25) and Vector2(q.x - x, q.z - z).length() > 5.0:
			for s in foot_solids:
				s.set_off(dead)
			return q
		for s in foot_solids:
			s.set_off(dead)
	return Vector3.INF


func _expose() -> void:
	release = pose()
	move = "recover"
	mt = 0.0
	exposed = false
	closing = false
	marks.clear()
	waves.clear()
	label = "EYE OPENING: get ready"
	_snd("vent")
	recovery = RECOVERY[phase - 1]


func _finish(_P: Player) -> void:
	var nxt: String = {"ram": "stamp", "purge": "salvo", "drop": "burst"}.get(move, "")
	if move == "burst" and phase == 3:
		nxt = "salvo"
	if phase >= 2 and chain < (2 if phase == 3 else 1) and nxt != "":
		chain += 1
		release = pose()
		move = "link"
		next_move = nxt
		mt = 0.0
		marks.clear()
		waves.clear()
		grid.clear()
		missiles.clear()
		label = "OVERTIME"
		return
	_expose()


## The rivet gun on its fork arm: a fan of bolts at where he was when it locked on.
func _fire(P: Player) -> void:
	_snd("rivet")
	var to := _locked if _has_lock else Vector3(P.x, P.y, P.z)
	var p := pose()
	var cy := p.cannon_yaw
	var cp := p.cannon_pitch
	var o := wp(p.fork.x + sin(cy) * cos(cp) * 3.45, p.fork.y - sin(cp) * 3.45, p.fork.z + cos(cy) * cos(cp) * 3.45)
	var d := Vector3(to.x - o.x, to.y + 1.0 - o.y, to.z - o.z)
	var L := maxf(0.001, d.length())
	var n := BURST_RAYS[phase - 1]
	for i in n:
		var a := (float(i) - float(n - 1) / 2.0) * BURST_SPREAD
		var c := cos(a)
		var s := sin(a)
		Game.combat.enemies.fire_from(ID, o.x, o.y, o.z, (d.x * c + d.z * s) / L, d.y / L, (d.z * c - d.x * s) / L, {"dmg": BURST_DMG, "speed": BURST_SPEED, "r": 0.22})
	events.append({"t": "muzzle", "at": o})


## Between attacks it walks toward him a stride at a time, then picks the next attack from its phase's list.
func _walk(dt: float, P: Player) -> void:
	_walk_t += dt
	walking = true
	label = "FOREMAN ADVANCING: keep your distance"
	if _stride == null:
		var d := Vector2(P.x - x, P.z - z)
		var L := d.length()
		var want := atan2(d.x, d.y)
		var turn := wrapf(want - yaw, -PI, PI)
		if _walk_t > MAX_WAIT or (_walk_t > 0.7 and absf(turn) < 0.32 and (L < 14.0 or _walk_t > 1.5)):
			walking = false
			bob = 0.0
			var seq: Array = SEQ[phase]
			var mv: String = seq[index % seq.size()]
			index += 1
			# a circling player or a blocked path must not switch its offence off
			if absf(turn) > 0.65:
				mv = "salvo"
			elif L > 15.0 and (mv == "stamp" or mv == "sweep"):
				mv = "salvo" if L > 23.0 else "ram"
			begin(mv, P)
			return
		var ny := yaw + clampf(turn, -TURN, TURN)
		var nx := x
		var nz := z
		if (L > 10.0 or L < 8.0) and absf(turn) < 1.3:
			for off: float in [0.0, 0.7, -0.7, 1.3, -1.3]:
				var dist := -1.2 if L < 8.0 else STEP
				var tx := x + sin(ny + off) * dist
				var tz := z + cos(ny + off) * dist
				if _free(tx, tz):
					nx = tx
					nz = tz
					break
		var foot := _next_foot
		_next_foot = 1 - _next_foot
		var s := Stride.new()
		s.x0 = x
		s.z0 = z
		s.yaw0 = yaw
		s.x1 = nx
		s.z1 = nz
		s.yaw1 = ny
		s.foot = foot
		s.from = feet[foot].p
		s.from_yaw = feet[foot].yaw
		s.dest = wp_at(nx, nz, ny, 2.35 if foot == 1 else -2.35, 0.0, 1.1)
		_stride = s
	var st := _stride
	st.t += dt
	var u := clampf(st.t / STRIDE, 0.0, 1.0)
	var v := smooth(u)
	x = lerpf(st.x0, st.x1, v)
	z = lerpf(st.z0, st.z1, v)
	yaw = st.yaw0 + (st.yaw1 - st.yaw0) * v
	bob = -0.17 * sin(u * PI)
	var f := feet[st.foot]
	f.p = Vector3(lerpf(st.from.x, st.dest.x, v), sin(u * PI) * 1.05, lerpf(st.from.z, st.dest.z, v))
	f.yaw = st.from_yaw + (st.yaw1 - st.from_yaw) * v
	if u >= 1.0:
		f.p.y = 0.0
		steps += 1
		_snd("step")
		_thud(f.p, 0.22)
		events.append({"t": "step", "at": f.p})
		_stride = null


func update(dt: float, P: Player) -> void:
	if dt <= 0.0 or P == null:
		return
	time += dt
	flash = maxf(0.0, flash - dt * 4.0)
	kick = move_toward(kick, 0.0, dt * 0.35)
	if mode != "fight":
		for f in feet:
			f.p.y = maxf(0.0, f.p.y - dt * 4.0)
	_cells(dt, P)
	for i in range(cargo.size() - 1, -1, -1):
		var q := cargo[i]
		q.left -= dt
		if q.left <= 0.0:
			q.solid.set_off(true)
			events.append({"t": "cargo_gone", "at": q.at})
			cargo.remove_at(i)
	if mode == "waiting" or mode == "dead" or P.dead:
		_sync()
		return
	mt += dt
	if mode == "dying":
		if fmod(mt, 0.35) < dt and mt < 3.0:
			var p := Vector3(x, 0, z) + Vector3(randf_range(-2.5, 2.5), randf_range(4.0, 9.0), randf_range(-2.5, 2.5))
			Game.combat.events.append({"t": "explode", "x": p.x, "y": p.y, "z": p.z, "r": 1.6})
			_shake(0.3)
		if mt >= 3.2:
			mode = "dead"
			dead = true
			label = ""
			_shake(1.0)
			_thud(Vector3(x, 0.0, z), 0.6)
			Game.combat.events.append({"t": "explode", "x": x, "y": 2.0, "z": z, "r": 4.5})
			events.append({"t": "fallen", "at": Vector3(x, 0.0, z)})
			if on_message.is_valid():
				on_message.call("FOREMAN DOWN")
		_sync()
		return
	if mode == "intro" or mode == "transition":
		if mt >= (INTRO if mode == "intro" else TRANSITION):
			mode = "fight"
			move = ""
			mt = 0.0
			_walk_t = 0.0
		_sync()
		return
	if move == "":
		_walk(dt, P)
		_sync()
		return
	var t := mt
	var mv := move
	# Track during the visible wind-up, then commit: no homing ram, no last-frame hammer redirection.
	var tracking := mv == "salvo" or (mv == "stamp" and t < STAMP_WARN - STAMP_LOCK) or (mv == "burst" and not _has_lock) or (mv == "sweep" and t < SWEEP_WARN - 0.4)
	if tracking:
		var dx := P.x - x
		var dz := P.z - z
		# the fork sweeps on its left: face its working arc at him rather than the gap between its shoulders
		var want := atan2(dx, dz) + (atan2(4.7, maxf(6.0, Vector2(dx, dz).length())) if mv == "sweep" else 0.0)
		var turn := wrapf(want - yaw, -PI, PI)
		var lim := WINDUP_TURN * dt
		yaw += clampf(turn, -lim, lim)
	match mv:
		"link":
			if t >= 0.65:
				begin(next_move, P)
		"recover":
			if t > recovery - 0.55 and not closing:
				closing = true
				_snd("latch")
			exposed = core_aperture() > 0.9
			label = "EYE OPENING: get ready" if t < 0.45 else ("EYE CLOSING: move to the next perch" if t > recovery - 0.55 else "EYE OPEN: shoot it")
			if t >= recovery:
				chain = 0
				exposed = false
				move = ""
				mt = 0.0
				_walk_t = 0.0
		"ram":
			var q := ram
			var u := smooth((t - RAM_WARN) / RAM_DUR)
			var dd := (q.to - q.from) * u
			x = q.from.x + dd.x
			z = q.from.y + dd.y
			bob = -0.45 * smooth(t / RAM_WARN) if t < RAM_WARN else 0.35 * sin(u * PI)
			for i in feet.size():
				feet[i].p = Vector3(q.feet[i].x + dd.x, 0.25 * sin(u * PI), q.feet[i].z + dd.y)
			if t >= RAM_WARN and not q.hit and Vector2(P.x - x, P.z - z).length() < RAM_R and P.y < 4.5:
				_hurt(P, RAM_DMG)
				q.hit = true
				_shake(0.7)
			if _step == 0 and t >= RAM_WARN:
				_step = 1
				_snd("ram")
				_shake(0.35)
			if _step == 1 and t >= RAM_WARN + RAM_DUR:
				_step = 2
				_thud(Vector3(x, 0.0, z), 0.5)
				events.append({"t": "skid", "at": wp(0.0, 0.0, 4.6)})
			if t >= RAM_WARN + RAM_DUR + 0.25:
				bob = 0.0
				_finish(P)
		"salvo":
			var shots := SALVO_SHOTS[phase - 1]
			if _step < shots and t >= float(_step) * SALVO_GAP:
				var fl := world.ground_height(P.x, P.z, 0.2, P.y + 0.3)
				var m := Missile.new()
				m.at = Vector3(P.x, fl if is_finite(fl) else maxf(0.0, P.y), P.z)
				missiles.append(m)
				_step += 1
				_snd("missile")
				events.append({"t": "launch", "at": wp(3.3 if _step % 2 == 0 else -3.3, 10.6, -1.2)})
			for m in missiles:
				m.age += dt
				if not m.hit and m.age >= SALVO_WARN:
					m.hit = true
					_snd("impact")
					Game.combat.events.append({"t": "explode", "x": m.at.x, "y": m.at.y, "z": m.at.z, "r": SALVO_R})
					_shake(0.25)
					if Vector2(P.x - m.at.x, P.z - m.at.z).length() < SALVO_R and absf(P.y - m.at.y) < 2.3:
						_hurt(P, SALVO_DMG)
			if t >= float(shots - 1) * SALVO_GAP + SALVO_WARN + 0.45:
				_finish(P)
		"purge":
			if _step == 0 and t >= PURGE_WARN:
				_step = 1
				_snd("purge")
			for q in grid:
				q.cool -= dt
				if t >= PURGE_WARN and q.cool <= 0.0 and absf(P.x - q.c.x) < q.hx and absf(P.z - q.c.z) < q.hz and P.y < PURGE_H:
					_hurt(P, PURGE_DMG)
					q.cool = 0.85
			if t >= PURGE_WARN + PURGE_DUR:
				_finish(P)
		"stamp":
			if t < STAMP_WARN - STAMP_LOCK:
				marks[0] = _contact(P)
			if _step == 0 and t >= STAMP_WARN:
				_step = 1
				_snd("impact")
				var m := marks[0]
				if Vector2(P.x - m.x, P.z - m.z).length() < STAMP_R and absf(P.y - m.y) < 2.5:
					_hurt(P, STAMP_DMG)
				Game.fx.slam_fx(Vector3(m.x, m.y + 0.05, m.z), 2.6)
				_shake(0.8)
				_thud(m, 0.5)
			if t >= STAMP_WARN + 0.8:
				_finish(P)
		"burst":
			if not _has_lock:
				aim = Vector3(P.x, P.y + 1.0, P.z)
				has_aim = true
			if not _has_lock and t >= BURST_WARN * 0.65:
				_locked = Vector3(P.x, P.y, P.z)
				_has_lock = true
				aim = Vector3(P.x, P.y + 1.0, P.z)
			if _step < BURST_SHOTS and t >= BURST_WARN + float(_step) * BURST_GAP:
				_fire(P)
				_step += 1
			if t >= BURST_WARN + float(BURST_SHOTS) * BURST_GAP + 0.3:
				_finish(P)
		"sweep":
			var f := sweep_frame()
			sweep_a = f.w
			var hand := wp(f.x, f.y, f.z)
			var a := yaw + f.w
			var dx := P.x - hand.x
			var dz := P.z - hand.z
			var along := dx * sin(a) + dz * cos(a)
			var cross := absf(dx * cos(a) - dz * sin(a))
			if _step == 0 and t >= SWEEP_WARN and t <= SWEEP_WARN + SWEEP_DUR and absf(along) < 3.2 and cross < 1.55 and P.y < SWEEP_H:
				_hurt(P, SWEEP_DMG)
				_step = 1
			if t >= SWEEP_WARN and t - dt < SWEEP_WARN:
				_snd("sweep")
			if t >= SWEEP_WARN + SWEEP_DUR + 0.35:
				_finish(P)
		"pound":
			var pulses := 2 if phase == 3 else 1
			if _step < pulses and t >= POUND_WARN + float(_step) * POUND_EVERY:
				_snd("impact")
				var w := Wave.new()
				w.at = wp(0.0, 0.0, 5.0)
				waves.append(w)
				Game.fx.slam_fx(w.at + Vector3(0, 0.05, 0), 4.0)
				_shake(1.0)
				_thud(w.at, 0.7)
				_step += 1
			for w in waves:
				var prev := w.r
				w.r = prev + POUND_SPEED * dt
				var d := Vector2(P.x - w.at.x, P.z - w.at.z).length()
				if not w.hit and d >= prev - 0.65 and d <= w.r + 0.65 and P.y < POUND_H:
					_hurt(P, POUND_DMG)
					w.hit = true
			if t >= POUND_WARN + float(pulses - 1) * POUND_EVERY + POUND_MAX / POUND_SPEED:
				_finish(P)
		"drop":
			if t < DROP_WARN - DROP_LOCK and not marks.is_empty():
				var c := _cargo_spot(Vector3(P.x, 0.0, P.z))
				if c != Vector3.INF:
					marks[0] = c
			if _step == 0 and t >= DROP_WARN:
				_step = 1
				_snd("impact")
				_shake(0.6)
				for i in marks.size():
					var m := marks[i]
					var s := crates[i]
					s.place(m.x, m.z)
					s.set_off(false)
					var q := Cargo.new()
					q.solid = s
					q.at = m
					q.left = DROP_HOLD
					cargo.append(q)
					events.append({"t": "land", "at": m})
					if absf(P.x - m.x) < CARGO + 0.3 and absf(P.z - m.z) < CARGO + 0.3 and P.y < 3.0:
						_hurt(P, DROP_DMG)
						P.y = s.top
						P.vy = 0.0
						P.grounded = true
				_thud(marks[0] if not marks.is_empty() else Vector3(x, 0, z), 0.5)
			if t >= DROP_WARN + 0.5:
				_finish(P)
	_sync()


func _cells(dt: float, P: Player) -> void:
	for i in range(cells.size() - 1, -1, -1):
		var c := cells[i]
		c.t += dt
		if c.t >= 0.8 and P != null and not P.dead and Vector3(c.p.x, c.p.y, c.p.z).distance_to(Vector3(P.x, P.y + 0.6, P.z)) < 1.4 and P.hp < P.max_hp:
			P.hp = minf(P.max_hp, P.hp + CELL_HP)
			events.append({"t": "cell", "at": c.p})
			cells.remove_at(i)
		elif c.t > 25.0:
			cells.remove_at(i)


## Its solids, its camera box and its shootable parts follow the pose.
func _sync() -> void:
	var p := pose()
	var f := fall()
	var sink := f * 3.4
	chassis.place(x, z)
	chassis.set_span(CHASSIS_BOTTOM - sink, 9.5 + p.bob - sink)
	chassis.set_off(dead)
	for i in foot_solids.size():
		var s := foot_solids[i]
		var fp := feet[i].p if i < feet.size() else Vector3(x, 0, z)
		s.place(fp.x, fp.z)
		s.set_span(fp.y, fp.y + 1.0)
		s.set_off(dead)
	cam.place(x, z, yaw)
	var P := Game.player
	var inside := true
	if P != null:
		var l := lp(Vector3(P.x, 0, P.z))
		inside = absf(l.x) < 6.3 + 1.0 and absf(l.z) < 4.4 + 1.0
	cam.set_off(mode == "waiting" or dead or inside)
	var pitch := p.lean + f * 0.38
	var core := wp(0.0, 7.2 * cos(pitch) - 3.7 * sin(pitch) + p.bob - sink, 7.2 * sin(pitch) + 3.7 * cos(pitch))
	var live := mode == "fight"
	for t: Target in [t_body, t_legs]:
		t.x = x
		t.z = z
		t.bx = x
		t.bz = z
		t.kx = 0.0
		t.kz = 0.0
		t.hp = t.max
		t.dead = not live
		t.respawn_t = 1e9
	t_body.y = 4.0 + p.bob - sink
	t_eye.x = core.x
	t_eye.z = core.z
	t_eye.bx = core.x
	t_eye.bz = core.z
	t_eye.y = core.y - 1.3
	t_eye.kx = 0.0
	t_eye.kz = 0.0
	t_eye.hp = t_eye.max
	t_eye.dead = not live
	t_eye.respawn_t = 1e9
