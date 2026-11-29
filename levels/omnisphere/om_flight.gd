class_name OmFlight
extends RefCounted
## OMNISPHERE: THE FLIGHT. New (user, 2026-11-20: the finale had nothing for the jetpack to do: a pipe to run along, a lift to stand in, ledges, a railed walkway). Three things live here.
## THE CHARGED PACK: once Juniper is free the AEROLIFT-7 carries his current: more than twice the burn, a harder climb, and half again the speed while it burns.
## JUNIPER'S HALOS: hoops of his lightning hung in the air along the way. Fly through one and the tank is full again, the pack relights and you are thrown on toward the next. A line of them is a road you fly under your own control (steer, climb, drop, shoot), not a ride: miss one and the tank you have left is all you have.
## THE CATCH: fall off the road and you are set back on the last solid place the level named, at once: no long wait for the magma, no damage.

const FUEL := 2.4             # seconds of burn on a charged pack (1.0 before)
const RISE := 9.5             # Config.jet_max_rise on a charged pack (7.5)
const AIR := 1.7              # Config.jet_air (1.25)
const SPEED := 1.5            # run speed while a charged pack burns (Player.slow_mul, here a speed-up)
const HEX := 0x5dffa0
const HOT := 0xe8fff8
const SHADER := preload("res://levels/omnisphere/om_halo.gdshader")


class Halo:
	var p := Vector3.ZERO
	var dir := Vector3.FORWARD      # where it throws you (unit)
	var r := 5.0
	var push := 16.0                # m/s along dir, fading over a second
	var up := 10.0                  # your climb is at least this as you leave it
	var group := ""
	var on := false
	var k := 0.0                    # 0..1 formed
	var cd := 0.0
	var hit := 0.0                  # the flash as you go through
	var wait := 0.0                 # it forms this long after its line is called
	var node: Node3D
	var hoop: MeshInstance3D
	var soft: MeshInstance3D
	var glow: MeshInstance3D
	var next: Halo = null


var lv: ExportedLevel
var jet: JetpackKit
var audio: OmAudio
var ally: OmAlly
var root: Node3D
var halos: Array[Halo] = []
var thread: OmRibbon
var thread_t := 0.0
var mat: ShaderMaterial
var hoop_mesh: TorusMesh
var soft_mesh: TorusMesh
var charged := false
var base_fuel := 1.0
var base_rise := 7.5
var base_air := 1.25
var boost := Vector3.ZERO
var home := Vector3.ZERO
var home_yaw := 0.0
var floor_y := -INF      # below this he is caught and set back at home (-INF: no catch)
var taken := 0
var on_take := Callable()      # (halo)
var t := 0.0
var fov_k := 0.0      # the lens opens as a halo throws you, and a little while a charged pack burns
var burn_k := 0.0


func _init(p_lv: ExportedLevel, p_jet: JetpackKit, p_audio: OmAudio, p_ally: OmAlly) -> void:
	lv = p_lv
	jet = p_jet
	audio = p_audio
	ally = p_ally
	base_fuel = jet.fuel
	base_rise = Config.jet_max_rise
	base_air = Config.jet_air
	root = Node3D.new()
	root.name = "OmFlight"
	lv.add_child(root)
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	hoop_mesh = MsKit.torus(1.0, .035, 64, 6)      # unit hoops, scaled to each halo's radius
	soft_mesh = MsKit.torus(1.0, .11, 48, 6)
	thread = OmRibbon.new(root, HEX, .5)


## Juniper's current in the pack (or out of it again)
func charge(on: bool) -> void:
	charged = on
	jet.charged = on
	jet.fuel = FUEL if on else base_fuel
	if jet.on:
		jet.equip(true)
	Config.jet_max_rise = RISE if on else base_rise
	Config.jet_air = AIR if on else base_air


## a line of halos through pts (Vector3), each throwing you at the next; the last throws you at o.to (or on along the line). o: r, push, up
func line(group: String, pts: Array, o: Dictionary = {}) -> Array[Halo]:
	var made: Array[Halo] = []
	var prev: Halo = null
	for i in pts.size():
		var h := Halo.new()
		h.p = pts[i]
		h.group = group
		h.r = o.get("r", 5.0)
		h.push = o.get("push", 16.0)
		h.up = o.get("up", 10.0)
		var to: Vector3 = pts[i + 1] if i + 1 < pts.size() else o.get("to", h.p + (h.p - (pts[i - 1] as Vector3) if i > 0 else Vector3.FORWARD))
		h.dir = (to - h.p).normalized()
		h.wait = i * .16
		_build(h)
		if prev != null:
			prev.next = h
		prev = h
		halos.append(h)
		made.append(h)
	return made


func _build(h: Halo) -> void:
	h.node = Node3D.new()
	h.node.position = h.p
	var flat := Vector3(h.dir.x, h.dir.y * .35, h.dir.z).normalized()      # the hoop faces the way it throws, tipped only a little toward a climb or a drop
	h.node.quaternion = Quaternion(Vector3.UP, flat)      # (a TorusMesh's axis is +Y)
	h.node.visible = false
	root.add_child(h.node)
	h.hoop = _piece(h, hoop_mesh, 1.0)
	h.soft = _piece(h, soft_mesh, .32)
	h.glow = MsKit.sprite8(h.node, HEX, 0.0, h.r * 2.2)


func _piece(h: Halo, mesh: Mesh, amt: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.scale = Vector3.ONE * h.r * .82      # (drawn a little inside what counts: a near miss still takes it)
	m.set_instance_shader_parameter(&"amt", amt)
	m.set_instance_shader_parameter(&"seed", randf() * 40.0)
	m.set_meta(&"amt", amt)
	h.node.add_child(m)
	return m


## call a line up (or let it go). from: where his bolts come from as each hoop forms (null: they just form)
func show(group: String, on: bool = true, from: Variant = null) -> void:
	for h in halos:
		if h.group != group or h.on == on:
			continue
		h.on = on
		h.cd = h.wait if on else 0.0
		if on and from != null and ally != null:
			ally.zap(-1, from, null, h.p, .3, .3 + h.wait)


func shown(group: String) -> bool:
	for h in halos:
		if h.group == group and h.on:
			return true
	return false


## a halo that rides something (his hands): put it where that is now
func move(h: Halo, p: Vector3) -> void:
	h.p = p
	h.node.position = p


## the catch: below `below` he is set back at p
func safety(p: Vector3, yaw: float, below: float) -> void:
	home = p
	home_yaw = yaw
	floor_y = below


func reset() -> void:
	for h in halos:
		h.on = false
		h.k = 0.0
		h.hit = 0.0
		h.node.visible = false
	boost = Vector3.ZERO
	floor_y = -INF
	taken = 0
	thread.node.visible = false
	fov_k = 0.0
	burn_k = 0.0
	Game.rig.fov_add = 0.0


func _take(h: Halo, P: Player) -> void:
	h.cd = 1.1
	h.hit = 1.0
	taken += 1
	P.grounded = false
	P.jumping = false
	P.coyote_t = 0.0
	P.air_jump = true
	P.jet_on = true      # the pack is lit and the tank is full: hold A and keep flying
	P.jet_fuel = Config.jet_fuel
	P.vy = maxf(P.vy, h.up)
	boost = Vector3(h.dir.x, 0.0, h.dir.z) * h.push
	fov_k = 9.0
	Game.fx.sparks(Vector3(P.x, P.y + 1.0, P.z), 30, 9.0, null, 0xc8fff0)
	audio.play_at("arc", h.p)
	if on_take.is_valid():
		on_take.call(h)


func update(dt: float, P: Player) -> void:
	t += dt
	if P == null:
		return
	var chest := Vector3(P.x, P.y + 1.0, P.z)
	var any := false
	for h in halos:
		if not h.on and h.k <= 0.0:
			continue
		h.cd = maxf(0.0, h.cd - dt)
		var forming := h.on and (h.k > 0.0 or h.cd <= 0.0)
		h.k = move_toward(h.k, 1.0 if forming else 0.0, dt * (3.5 if h.on else 2.5))
		h.hit = maxf(0.0, h.hit - dt * 2.2)
		h.node.visible = h.k > 0.01
		if not h.node.visible:
			continue
		any = true
		var e := h.k * h.k * (3.0 - 2.0 * h.k)
		var pulse := 1.0 + sin(t * 5.0 + h.p.x) * .03 + h.hit * .5
		for m: MeshInstance3D in [h.hoop, h.soft]:
			m.scale = Vector3.ONE * (h.r * .82 * e * pulse)
			m.set_instance_shader_parameter(&"amt", float(m.get_meta(&"amt")) * e * (1.0 - h.hit * .4))
			m.set_instance_shader_parameter(&"heat", h.hit)
		h.hoop.rotation.y = t * .6
		MsKit.opa(h.glow, (.1 + h.hit * .7) * e)
		if h.on and h.k > .6 and h.cd <= 0.0 and not P.dead and P.mode == &"normal" and chest.distance_to(h.p) < h.r:
			_take(h, P)
	# ---- the thread from each halo to the next: the road, drawn
	thread_t -= dt
	if not any:
		thread.node.visible = false
	elif thread_t <= 0.0:
		thread_t = .07
		thread.clear()
		for h in halos:
			if h.next != null and h.k > .5 and h.next.k > .5 and (h.p.distance_to(chest) < 220.0):
				thread.ribbon(h.p, h.next.p, 9, h.p.distance_to(h.next.p) * .05, .07)
		thread.flush()
		thread.node.visible = true
	# ---- the throw, fading; the charged pack's speed
	if boost.length_squared() > .25:
		if P.grounded or P.dead or P.mode != &"normal":
			boost = Vector3.ZERO
		else:
			P.ix = boost.x
			P.iz = boost.z
			boost *= exp(-dt * 1.2)
	if charged and P.jetting and (P.slow_t <= 0.0 or P.slow_mul >= 1.0):
		P.slow_t = .1
		P.slow_mul = SPEED
	fov_k = maxf(0.0, fov_k - dt * 7.0)
	burn_k = move_toward(burn_k, 1.0 if charged and P.jetting else 0.0, dt * 3.0)
	Game.rig.fov_add = fov_k + burn_k * 4.0      # (the rig keeps what a level writes: written every frame, zeroed in reset)
	# ---- the catch
	if floor_y > -INF and not P.dead and P.y < floor_y:
		P.x = home.x
		P.y = home.y + .05
		P.z = home.z
		P.vx = 0.0
		P.vy = 0.0
		P.vz = 0.0
		P.ix = 0.0
		P.iz = 0.0
		P.yaw = home_yaw
		P.grounded = false
		P.invuln = maxf(P.invuln, 1.2)
		boost = Vector3.ZERO
		Game.rig.snap_to(P)
		Game.fx.sparks(Vector3(P.x, P.y + 1.0, P.z), 40, 8.0, null, 0xc8fff0)
		audio.play_at("arc", home)
