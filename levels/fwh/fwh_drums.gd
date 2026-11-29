class_name FwhDrums
extends RefCounted
## FOINT WAREHOUSE: volt drums (the old warehouse's): fat yellow batteries left standing about. Shoot one and it arcs for a moment, then goes off: robots near it are flung, other drums near it go too, and
## so does he if he is close.

const HP := 20.0
const RADIUS := 5.4
const ENEMY_DMG := 95.0
const PLAYER_R := 3.8
const PLAYER_DMG := 18.0
const FUSE := 0.4
const CHAIN := 0.2

class Drum:
	var at := Vector3.ZERO
	var group := ""
	var node: Node3D
	var target: Target
	var solid: World.Solid
	var light: OmniLight3D
	var fuse := 0.0
	var alive := false

var lv: FwhLevel
var list: Array[Drum] = []
var _next_id := 97400


func _init(p_lv: FwhLevel) -> void:
	lv = p_lv


## One drum standing at `at`, under `parent`; its group is armed together.
func add(group: String, at: Vector3, parent: Node3D) -> void:
	var d := Drum.new()
	d.group = group
	d.at = at
	d.node = lv.art.model("volt_drum", parent)
	d.node.position = at
	d.node.rotation.y = randf() * TAU
	d.solid = lv.world.add({"kind": "disc", "cx": at.x, "cz": at.z, "r": 0.5, "bottom": at.y, "top": at.y + 1.3, "tag": "drum"})
	d.light = lv.lamp(at + Vector3(0.0, 1.0, 0.0), Color(0.4, 0.85, 1.0), 0.9, 4.5, parent)
	_show(d, false)
	list.append(d)


func _show(d: Drum, on: bool) -> void:
	d.node.visible = on
	d.solid.set_off(not on)
	d.light.visible = on


## Stand a group's drums up again (a checkpoint), or take them away.
func arm(group: String, on: bool = true) -> void:
	for d in list:
		if d.group != group:
			continue
		if d.target != null:
			Game.combat.targets.erase(d.target)
			d.target = null
		d.alive = on
		d.fuse = 0.0
		_show(d, on)
		if on:
			d.target = Target.new(_next_id, d.at.x, d.at.z, d.at.y, {"r": 0.5, "h": 1.3, "max": HP, "hp": HP, "w": 0.0})
			d.target.crowd = true           # (auto-aim is for enemies; a drum is shot on purpose)
			_next_id += 1
			Game.combat.targets.append(d.target)


func update(dt: float, P: Player) -> void:
	for d in list:
		if not d.alive:
			continue
		var t := d.target
		t.x = d.at.x
		t.z = d.at.z
		t.bx = d.at.x
		t.bz = d.at.z
		t.kx = 0.0
		t.kz = 0.0
		if d.fuse > 0.0:
			d.fuse -= dt
			d.light.light_energy = 3.0 + 4.0 * randf()
			d.node.scale = Vector3.ONE * (1.0 + 0.06 * randf())
			if d.fuse <= 0.0:
				_blow(d, P)
		else:
			d.light.light_energy = 0.9 + 0.3 * sin(Game.time * 3.0 + d.at.x)
			if t.hp < t.max or t.dead:
				d.fuse = FUSE
				Game.fx.sparks(d.at + Vector3(0.0, 1.1, 0.0), 14, 4.0, null, 0x8fe8ff)


func _blow(d: Drum, P: Player) -> void:
	d.alive = false
	d.node.scale = Vector3.ONE
	var C := Game.combat
	C.targets.erase(d.target)
	d.target = null
	_show(d, false)
	C.events.append({"t": "explode", "x": d.at.x, "y": d.at.y + 0.7, "z": d.at.z, "r": RADIUS * 0.85})
	Game.fx.sparks(d.at + Vector3(0.0, 0.9, 0.0), 40, 9.0, null, 0x8fe8ff)
	for o in list:
		if o.alive and o.fuse <= 0.0 and o.at.distance_to(d.at) < RADIUS + 1.2:
			o.fuse = CHAIN
	for T: Target in C.targets.duplicate():
		if T.dead or T.npc or T.boss or T.crowd or not T.robot:
			continue
		var dist := U.hyp(T.x - d.at.x, T.z - d.at.z)
		var reach := RADIUS + T.r
		if dist > reach or absf(T.y - d.at.y) > 4.0:
			continue
		var f := 1.0 - minf(1.0, dist / reach) * 0.5
		C.damage(T, ENEMY_DMG * f, {"x": d.at.x, "z": d.at.z}, 8.0 * f)
	if P != null and not P.dead:
		var pd := U.hyp(P.x - d.at.x, P.z - d.at.z)
		if pd < PLAYER_R and absf(P.y - d.at.y) < 2.6:
			C.hurt_player(P, PLAYER_DMG * (1.0 - pd / PLAYER_R * 0.5), d.at.x, d.at.z, "bolt")


func dispose() -> void:
	for d in list:
		if d.target != null:
			Game.combat.targets.erase(d.target)
			d.target = null
