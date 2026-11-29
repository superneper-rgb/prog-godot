class_name GointSigns
extends RefCounted
## GOINT CITY's lettering and displays: gold letters set round curved fronts (a plinth's drum, a band's nose), each glyph its own extruded TextMesh laid along the arc and merged
## into the kit's gold, so a whole sign is part of one draw. And the shield displays in GOINT Life Assurance's arcade: the canon blue energy shield over a white armour stand.

const CINZEL := "res://assets/fonts/Cinzel-Variable.ttf"
const RAJDHANI := "res://assets/fonts/Rajdhani-SemiBold.ttf"


## Letters round a vertical arc of radius r about c, centred on bearing `mid`, their foot at y, `height` tall, standing `depth` proud. outward: read from outside the circle
## (a drum), else from inside it (a crescent's front facing the plaza).
static func arc_text(kit: GointKit, key: StringName, text: String, font_path: String, height: float, c: Vector2, r: float, mid: float, y: float, depth: float, outward: bool) -> void:
	var font: Font = load(font_path)
	var fs := 64
	var px := height / (font.get_ascent(fs) * 0.78)        # (capital height is about 0.78 of the ascent)
	var widths := PackedFloat32Array()
	var total := 0.0
	for ch in text:
		var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * px * 1.06
		widths.append(w)
		total += w
	var dir := 1.0 if outward else -1.0
	var a := mid - dir * total * 0.5 / r
	var p := kit.part(key)
	var tm := TextMesh.new()
	tm.font = font
	tm.font_size = fs
	tm.pixel_size = px
	tm.depth = depth
	tm.curve_step = 1.0
	tm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tm.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	for i in text.length():
		var ch := text[i]
		var w := widths[i]
		var ac := a + dir * w * 0.5 / r
		a += dir * w / r
		if ch == " ":
			continue
		tm.text = ch
		var arr := tm.get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var radial := Vector3(sin(ac), 0.0, cos(ac))
		var n := radial if outward else -radial
		var right := Vector3(cos(ac), 0.0, -sin(ac)) * dir
		var b := Basis(right, Vector3.UP, n)
		var at := Vector3(c.x, y, c.y) + radial * r + n * depth * 0.5
		var base := p.pos.size()
		for k in vs.size():
			p.add(at + b * vs[k], (b * ns[k]).normalized(), right, Vector2(vs[k].x, vs[k].y), Color.WHITE)
		if idx.is_empty():
			for k in range(0, vs.size(), 3):
				p.idx.append(base + k)
				p.idx.append(base + k + 1)
				p.idx.append(base + k + 2)
		else:
			for k in idx:
				p.idx.append(base + k)


## A shield display: a white plinth, an armour stand, and the blue energy dome over it (its own material, drawn see-through)
static func shield_display(kit: GointKit, at: Vector3) -> void:
	kit.lathe(&"enamel", at, PackedVector3Array([Vector3(0.75, 0.0, 0.7), Vector3(0.75, 0.62, 1.0), Vector3(0.7, 0.7, 1.0), Vector3(0.0, 0.7, 1.0)]), 24, Color.WHITE)
	kit.lathe(&"gold", at + Vector3(0.0, 0.7, 0.0), PackedVector3Array([Vector3(0.66, 0.0, 1.0), Vector3(0.66, 0.05, 1.0), Vector3(0.0, 0.05, 1.0)]), 24, Color.WHITE)
	# the stand: a featureless torso on a pole, the armour as a white shell with a gold collar
	var s := at + Vector3(0.0, 0.75, 0.0)
	kit.lathe(&"render", s, PackedVector3Array([Vector3(0.05, 0.0, 0.8), Vector3(0.05, 0.75, 0.9)]), 8, Color(0.6, 0.6, 0.62))
	kit.lathe(&"enamel", s, PackedVector3Array([Vector3(0.0, 0.7, 0.8), Vector3(0.26, 0.72, 0.85), Vector3(0.34, 0.95, 1.0), Vector3(0.38, 1.3, 1.0), Vector3(0.34, 1.52, 1.0), Vector3(0.18, 1.6, 0.95)]), 18, Color.WHITE)
	kit.lathe(&"gold", s, PackedVector3Array([Vector3(0.18, 1.6, 0.95), Vector3(0.16, 1.66, 1.0), Vector3(0.0, 1.66, 1.0)]), 18, Color.WHITE)
	var dome := PackedVector3Array()
	for k in 13:
		var ph := PI * 0.5 * float(k) / 12.0
		dome.append(Vector3(cos(ph) * 1.02, sin(ph) * 2.0, 1.0))
	kit.lathe(&"shield", at + Vector3(0.0, 0.7, 0.0), dome, 36, Color.WHITE)
