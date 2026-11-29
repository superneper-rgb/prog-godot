class_name FwhFight
extends RefCounted
## FOINT WAREHOUSE: one room's fight, as squads (user, 2026-11-24: no more ten of one kind out of one hole; a good number of robots as the fodder, fewer spiders, a drone or two thrown in, a heavy with its
## escort). A squad is a mix that comes out of one or two doors together. The next one comes when the one before is nearly down and he has had a breath, or when he has run on far enough to meet it; a squad
## that belongs to a place he has left is skipped. Doors do the opening and the walking out (FwhDoors); who goes where once they are out is the shared robots' own (enemies/robot_squad.gd).

class Squad:
	var id := ""
	var send: Array = []             # [door, [kinds], seconds after the squad's start]
	var after := 2                   # it waits until this few of those before are left (a heavy counts as two) ...
	var patience := 22.0             # ... or this long, if there are not too many
	var rest := 1.2                  # and then a breath
	var when := Callable()           # (P) -> bool: he is where it meets him
	var skip := Callable()           # (P) -> bool: never mind it
	var cue := Callable()            # as it starts

const CROWD := 10                    # nobody new while this many are still after him

var doors: FwhDoors
var squads: Array[Squad] = []
var at := 0                          # squads started (or skipped)
var t := 0.0                         # since the last one started
var _calm := 0.0


func _init(p_doors: FwhDoors) -> void:
	doors = p_doors


## o: {after, patience, rest, when, skip, cue}
func squad(id: String, send: Array, o: Dictionary = {}) -> Squad:
	var s := Squad.new()
	s.id = id
	s.send = send
	s.after = o.get("after", 2)
	s.patience = o.get("patience", 22.0)
	s.rest = o.get("rest", 1.2)
	s.when = o.get("when", Callable())
	s.skip = o.get("skip", Callable())
	s.cue = o.get("cue", Callable())
	squads.append(s)
	return s


func reset() -> void:
	at = 0
	t = 0.0
	_calm = 0.0


## Security that is out and on him (the staff is not counted, nor who has been left behind on another storey), and whoever is still behind a door that has opened.
func alive() -> int:
	var n := 0
	var P := Game.player
	for r in doors.bots:
		if r.dead or r.gone or r is WorkerBot:
			continue
		if not r.drone and P != null and r.t > 9.0 and (absf(r.y - P.y) > 4.0 or U.hyp(r.x - P.x, r.z - P.z) > 44.0):
			continue
		n += 2 if r.heavy_kind != "" else 1
	for d in doors.doors:
		if d.opened:
			n += d.queue.size()
	return n


func over() -> bool:
	return at >= squads.size()


func last_down() -> bool:
	return over() and not squads.is_empty() and doors.left(squads[squads.size() - 1].id) == 0


func start(i: int) -> void:
	var s := squads[i]
	at = i + 1
	t = 0.0
	_calm = 0.0
	for e: Array in s.send:
		doors.send(e[0], e[1], s.id, float(e[2]) if e.size() > 2 else 0.4)
	if s.cue.is_valid():
		s.cue.call()


func tick(dt: float, P: Player) -> void:
	t += dt
	if over():
		return
	var s := squads[at]
	if s.skip.is_valid() and s.skip.call(P):
		at += 1
		_calm = 0.0
		return
	var n := alive()
	_calm = _calm + dt if (n <= s.after and t > 2.5) or (t > s.patience and n <= CROWD) else 0.0
	if _calm >= s.rest and (not s.when.is_valid() or s.when.call(P)):
		start(at)
