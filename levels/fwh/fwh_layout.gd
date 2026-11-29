class_name FwhLayout
extends RefCounted
## FOINT WAREHOUSE (slice): the static layout, piece by piece. Every piece is a collider here and a named, styled box in `pieces`; tools/fwh/ models and bakes the art from those (dump() writes them out),
## so what you stand on and what you see are the same numbers. Nothing is drawn here: what you see is FwhArt's.

var world: World
var zone := "roof"
var pieces: Array[Dictionary] = []     # what tools/fwh models


func _init(w: World) -> void:
	world = w


## A box x0..x1, y0..y1, z0..z1. o: {art: false (collider only), id, tag, any art hints}
func box(style: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, o: Dictionary = {}) -> World.Solid:
	if o.get("art", true):
		pieces.append({"zone": zone, "style": style, "kind": "box", "b": [x0, x1, y0, y1, z0, z1], "o": o})
	return world.add({"kind": "box", "cx": (x0 + x1) * 0.5, "cz": (z0 + z1) * 0.5, "hx": (x1 - x0) * 0.5, "hz": (z1 - z0) * 0.5, "bottom": y0, "top": y1, "tag": String(o.get("tag", style))})


## A floor slab with its top at `top`.
func slab(style: String, x0: float, x1: float, z0: float, z1: float, top: float, thick: float = 0.8, o: Dictionary = {}) -> World.Solid:
	return box(style, x0, x1, top - thick, top, z0, z1, o)


## A ramp over x0..x1 / z0..z1 rising from y0 to y1 toward `dir` ("+z", "-z", "+x", "-x"), `thick` under its low edge.
func ramp(style: String, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, dir: String, thick: float = 0.8, o: Dictionary = {}) -> World.Solid:
	pieces.append({"zone": zone, "style": style, "kind": "ramp", "b": [x0, x1, y0, y1, z0, z1], "dir": dir, "thick": thick, "o": o})
	var d := Vector3(0, 0, 1) if dir == "+z" else (Vector3(0, 0, -1) if dir == "-z" else (Vector3(1, 0, 0) if dir == "+x" else Vector3(-1, 0, 0)))
	var along_z := absf(d.z) > 0.5
	var run := (z1 - z0) if along_z else (x1 - x0)
	var wide := (x1 - x0) if along_z else (z1 - z0)
	return world.add({"kind": "ramp", "cx": (x0 + x1) * 0.5, "cz": (z0 + z1) * 0.5, "hx": wide * 0.5, "hz": run * 0.5, "yaw": atan2(d.x, d.z), "bottom": y0 - thick, "top": y1, "top_low": y0, "tag": String(o.get("tag", style))})


## A room's walls, inside faces x0..x1 / z0..z1, from y0 (their foot) to y1, and its ceiling; tools/fwh/art_deep.py dresses them. opens: {"n": [[a0, a1, y0, y1], ...]} holes in the side at z0 (n), z1 (s),
## x0 (w), x1 (e), along x or z. o: {ceiling: false, dado: the height its floor lies at, look: ...}
func hall(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, opens: Dictionary, o: Dictionary = {}) -> void:
	pieces.append({"zone": zone, "style": "hall", "kind": "hall", "b": [x0, x1, y0, y1, z0, z1], "opens": opens, "o": o})
	var t := 0.8
	for side: String in ["n", "s", "w", "e"]:
		var along := side == "n" or side == "s"
		var a0 := x0 - t if along else z0
		var a1 := x1 + t if along else z1
		var w0: float = {"n": z0 - t, "s": z1, "w": x0 - t, "e": x1}[side]
		var holes: Array = opens.get(side, [])
		var cuts: Array[float] = [a0, a1]
		for h: Array in holes:
			cuts.append(float(h[0]))
			cuts.append(float(h[1]))
		cuts.sort()
		for i in cuts.size() - 1:
			var p := cuts[i]
			var q := cuts[i + 1]
			if q - p < 0.01:
				continue
			var here: Array = holes.filter(func(h: Array) -> bool: return p >= float(h[0]) - 0.001 and q <= float(h[1]) + 0.001)
			here.sort_custom(func(m: Array, n: Array) -> bool: return float(m[2]) < float(n[2]))
			var y := y0
			for h: Array in here + [[p, q, y1, y1]]:
				if float(h[2]) - y > 0.01:
					if along:
						guard(p, q, y, float(h[2]), w0, w0 + t, "wall")
					else:
						guard(w0, w0 + t, y, float(h[2]), p, q, "wall")
				y = float(h[3])
	if o.get("ceiling", true):
		guard(x0 - t, x1 + t, y1, y1 + 1.0, z0 - t, z1 + t, "ceiling")


## A passage between two rooms: its side walls and ceiling (x0..x1 / z0..z1 inside; it runs along z or x), its floor with the rest of the floor's pieces.
func passage(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, along: String, o: Dictionary = {}) -> Array[World.Solid]:
	pieces.append({"zone": zone, "style": "passage", "kind": "passage", "b": [x0, x1, y0, y1, z0, z1], "along": along, "o": o})
	var out: Array[World.Solid] = []
	if along == "z":
		out.append(guard(x0 - 0.8, x0, y0, y1, z0, z1, "wall"))
		out.append(guard(x1, x1 + 0.8, y0, y1, z0, z1, "wall"))
	else:
		out.append(guard(x0, x1, y0, y1, z0 - 0.8, z0, "wall"))
		out.append(guard(x0, x1, y0, y1, z1, z1 + 0.8, "wall"))
	out.append(guard(x0 - 0.8, x1 + 0.8, y1, y1 + 0.8, z0, z1, "ceiling"))
	if o.get("floor", true):
		out.append(guard(x0 - 0.8, x1 + 0.8, y0 - 0.8, y0, z0, z1, "floor"))
	return out


## Something the art alone needs to know (a door's frame, a sign, a lamp).
func mark(style: String, at: Vector3, o: Dictionary = {}) -> void:
	pieces.append({"zone": zone, "style": style, "kind": "mark", "at": [at.x, at.y, at.z], "o": o})


## A railing along p..q (standing on p.y): the art draws it, a thin collider here. h: its height.
func rail(p: Vector3, q: Vector3, style: String = "rail", h: float = 1.1, o: Dictionary = {}) -> void:
	pieces.append({"zone": zone, "style": style, "kind": "rail", "p": [p.x, p.y, p.z], "q": [q.x, q.y, q.z], "h": h, "o": o})
	var d := Vector2(q.x - p.x, q.z - p.z)
	var L := d.length()
	# a sloping rail is a row of short colliders, or it would be a wall as high as its top end
	var n := maxi(1, ceili(absf(q.y - p.y) / 0.6))
	for i in n:
		var a := p.lerp(q, float(i) / float(n))
		var b := p.lerp(q, float(i + 1) / float(n))
		world.add({"kind": "box", "cx": (a.x + b.x) * 0.5, "cz": (a.z + b.z) * 0.5, "hx": 0.06, "hz": L * 0.5 / float(n), "yaw": atan2(d.x, d.y), "bottom": minf(a.y, b.y) - 0.4, "top": maxf(a.y, b.y) + h, "tag": "rail"})


## A collider the art has no piece for (a guard over an edge, the inside of a machine).
func guard(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, tag: String = "guard") -> World.Solid:
	return box("void", x0, x1, y0, y1, z0, z1, {"art": false, "tag": tag})


## The layout as JSON for tools/fwh (dev): where to put the art.
func dump(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return "cannot write " + path
	f.store_string(JSON.stringify({"pieces": pieces}, "\t"))
	return "wrote %s: %d pieces" % [path, pieces.size()]
