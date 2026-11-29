class_name SrNav
extends WhNav
## SCHLEEDTECH RANGE 09 floor navigation graph covering Zone 2's mid-gorge platform, Zone 3's two-tier
## Live-Fire Shield Court, Zone 4's Foundry Island & Switch Landing, and Zone 5's Prototype Kiln.

const X0 := -32.0
const X1 := 32.0
const Z0 := 54.0
const Z1 := 288.0


func _init(w: World) -> void:
	super._init(w, "")


func _build() -> void:
	var offs: Array[Vector2] = [Vector2.ZERO, Vector2(0.1, 0.0), Vector2(-0.1, 0.0), Vector2(0.0, 0.1), Vector2(0.0, -0.1)]
	var near: Array[World.Solid] = []
	for s: World.Solid in world.solids:
		if s.off:
			continue
		var e := s.r if s.kind == "disc" else s.hx + s.hz
		if s.cx + e > X0 and s.cx - e < X1 and s.cz + e > Z0 and s.cz - e < Z1:
			near.append(s)
	var buckets := {}
	for s in near:
		var e := s.r if s.kind == "disc" else s.hx + s.hz
		for bx in range(floori((maxf(s.cx - e, X0) - 0.2) / 8.0), floori((minf(s.cx + e, X1) + 0.2) / 8.0) + 1):
			for bz in range(floori((maxf(s.cz - e, Z0) - 0.2) / 8.0), floori((minf(s.cz + e, Z1) + 0.2) / 8.0) + 1):
				var bk := Vector2i(bx, bz)
				if not buckets.has(bk):
					buckets[bk] = []
				(buckets[bk] as Array).append(s)
	var x := X0
	while x <= X1:
		var z := Z0
		while z <= Z1:
			var heights := {}
			for s: World.Solid in buckets.get(Vector2i(floori(x / 8.0), floori(z / 8.0)), []):
				for o in offs:
					var y: Variant = s.top_at(x + o.x, z + o.y)
					if y != null:
						heights[roundf(float(y) * 100.0) / 100.0] = true
			for y: float in heights:
				if y < 8.5 or y > 20.0:
					continue
				if not world.blocked(x, z, y, 2.05, 0.6, 0.42):
					var key := "%d,%d" % [int(x), int(z)]
					var c: PackedInt32Array = cells.get(key, PackedInt32Array())
					c.append(nx.size())
					cells[key] = c
					nx.append(x)
					ny.append(y)
					nz.append(z)
			z += STEP
		x += STEP
	edges.resize(nx.size())
	for a in nx.size():
		var out := PackedInt32Array()
		for d: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			var key := "%d,%d" % [int(nx[a]) + d.x, int(nz[a]) + d.y]
			if not cells.has(key):
				continue
			for bi: int in cells[key]:
				if absf(ny[a] - ny[bi]) > 1.1:
					continue
				var valid := true
				for k in range(1, 5):
					var u := float(k) / 5.0
					var qx: float = nx[a] + float(d.x) * u
					var qz: float = nz[a] + float(d.y) * u
					var expected: float = ny[a] + (ny[bi] - ny[a]) * u
					var y := world.ground_height(qx, qz, 0.52, expected + 0.45)
					if not is_finite(y) or absf(y - expected) > 0.45 or world.blocked(qx, qz, y, 2.05, 0.6, 0.42):
						valid = false
						break
				if valid:
					out.append(bi)
		edges[a] = out
