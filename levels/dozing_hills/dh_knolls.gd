class_name DhKnolls
extends Node3D
## THE DOZING HILLS' breathing knolls (dh_level.gd): grass-capped columns standing in the ravine that rise as the giant breathes in and sink as it breathes out. The breath
## runs along them as a slow wave from the bowl side to the far bank, so you can watch it coming and time the jump. Each one's cap swells a little at the top of the breath.
## The line teaches itself: the first is an easy hop down from the bowl whatever the breath; each is a little higher than the last; the last lifts you level with the ledge
## at the top of the breath and leaves a climb you can't make at the bottom. Falling costs a swim and the walk up the ravine's west slope.

const BREATH_T := 6.0           # one breath, in and out (the whole level breathes on it: dh_level.gd breath)
const LAG := 0.07               # each knoll is this much of a breath behind the one before
## x, z, radius, middle height of its top, how far it rises and sinks either side of that
const KNOLLS: Array = [
	[0.0, 10.5, 3.2, -0.6, 0.9],
	[6.0, 16.8, 3.0, 1.2, 1.3],
	[0.5, 23.4, 3.0, 2.8, 1.5],
	[5.0, 30.4, 3.3, 4.2, 1.8],
	# (2026-12-01) the breathing standing stones up to the ring knoll in the north meadow (DhGround.MOUND_Y 8): the same breath, now with the glide; the last at
	# the top of the breath leaves a hop onto the knoll's lip, at the bottom a climb you can't make
	[-14.0, 133.0, 2.4, 2.8, 1.0],
	[-19.5, 137.5, 2.4, 4.4, 1.3],
	[-25.5, 141.5, 2.4, 6.2, 1.6],
]

var lv: DozingHillsLevel
var _solids: Array[World.Solid] = []
var _meshes: Array[MeshInstance3D] = []
var _breath_snd: AudioStreamPlayer3D
var _last_ph := 0.0


func _init(level: DozingHillsLevel) -> void:
	lv = level
	name = "Knolls"


func build() -> void:
	for i in KNOLLS.size():
		var k: Array = KNOLLS[i]
		var r := float(k[2])
		# the column: soft grey-violet stones, a little lumpy, down past the river's floor
		var col := PlantBuild.lathe(PackedVector2Array([Vector2(r * 0.8, -24.0), Vector2(r * 0.88, -8.0), Vector2(r * 0.97, -2.2), Vector2(r * 1.02, -0.9)]),
			PackedInt32Array([0x6a5a7a, 0xc0b0c8, 0xffffff, 0xffffff]), 10, 0, 0.0, 0.05, float(i) * 3.0, false)
		# the cap: a soft round mound of grass with a lip hanging over the rock
		var cap := PlantBuild.lathe(PackedVector2Array([Vector2(r * 1.06, -1.05), Vector2(r * 1.08, -0.5), Vector2(r * 0.94, -0.05), Vector2(r * 0.6, 0.18), Vector2(0.0, 0.26)]),
			PackedInt32Array([0xb0b8a0, 0xffffff]), 10, 0, 0.0, 0.03, float(i) * 5.0)
		var node := MeshInstance3D.new()
		node.name = "Knoll%d" % i
		node.mesh = col.mesh(lv.pmat("knoll_stone", "stone", 1, Vector2(4.0, 0.4)))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var capm := MeshInstance3D.new()
		capm.mesh = cap.mesh(lv.pmat("knoll_grass", "grass", 2, Vector2(0.42, 0.42)))
		capm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(capm)
		add_child(node)
		_meshes.append(node)
		var top := float(k[3])
		_solids.append(lv.world.add({"kind": "disc", "cx": float(k[0]), "cz": float(k[1]), "r": r, "bottom": top - 30.0, "top": top, "tag": "floor"}))
	var p := "res://assets/sfx/dozing_hills/breath.wav"
	if ResourceLoader.exists(p):
		_breath_snd = AudioStreamPlayer3D.new()
		_breath_snd.stream = load(p)
		_breath_snd.bus = &"SFX"
		_breath_snd.unit_size = 22.0
		_breath_snd.max_distance = 90.0
		_breath_snd.volume_db = -4.0
		_breath_snd.position = Vector3(2.0, -4.0, 20.0)
		add_child(_breath_snd)
	update(0.0)


## the top of knoll i now
func top_of(i: int) -> float:
	var k: Array = KNOLLS[i]
	var ph := fmod(lv.breath_ph - LAG * i + 1.0, 1.0)
	var b := 0.5 - 0.5 * cos(TAU * ph)
	return float(k[3]) + float(k[4]) * (b * 2.0 - 1.0)


func update(_dt: float) -> void:
	for i in KNOLLS.size():
		var k: Array = KNOLLS[i]
		var top := top_of(i)
		var ph := fmod(lv.breath_ph - LAG * i + 1.0, 1.0)
		var b := 0.5 - 0.5 * cos(TAU * ph)
		_solids[i].set_span(top - 30.0, top)
		var mi := _meshes[i]
		mi.position = Vector3(float(k[0]), top, float(k[1]))
		var sw := 1.0 + 0.045 * b * b
		mi.scale = Vector3(sw, 1.0 + 0.03 * b, sw)
	# the breath you hear: one long draw and sigh a cycle, from the ravine
	if _breath_snd != null and lv.breath_ph < _last_ph:
		_breath_snd.play()
	_last_ph = lv.breath_ph
