class_name SrWorld
extends RefCounted
## SCHLEEDTECH RANGE 09 ("THE KILN"): builds all 5 canyon proving-ground zones (Sector 1 + Sector 2):
##   Zone 1: Drop Pad, CRT Booth, Launch Pad, Dual-Lane Animated Hard-Light Bridge & East Swing Pole
##   Zone 2: Calibration Gantry, Counter-Swaying Trolleys, Wall-Run Track, Kick Chimney & Gorge Climb
##   Zone 3: Live-Fire Shield Court (flush connected staircases, corner launch pads, Pylon & sweep beams)
##   Zone 4: Kinetic Propulsion Foundry (gulf Launch Pads, shoot-to-project Crystal Bridge, Secret Vault)
##   Zone 5: The Prototype Kiln Boss Arena (Unit-09 Bastion, Corner Flank Launch Pads, Furnace Core, Extraction Pad)

class HardLightPad:
	var solid: World.Solid
	var mesh: MeshInstance3D
	var mat: ShaderMaterial
	var gauge_l: MeshInstance3D = null
	var gauge_r: MeshInstance3D = null
	var gauge_mat: StandardMaterial3D = null
	var mode := "steady"           # "steady" | "cycling" | "triggered"
	var period := 6.4
	var phase := 0.0
	var timer := 0.0               # remaining active seconds for "triggered" bridges
	var max_timer := 9.5
	var reveal := 1.0
	var center := Vector3.ZERO
	var size_z := 6.0
	var was_warn := false
	var was_active := true
	var active := true

class LaunchPad:
	var pos := Vector3.ZERO
	var vel := Vector3(0.0, 18.5, 0.0)
	var lock_t := 0.42
	var radius := 1.65
	var rings: Array[MeshInstance3D] = []
	var mat: ShaderMaterial
	var cd := 0.0

class TriggerCrystal:
	var id := ""
	var pos := Vector3.ZERO
	var target: Target
	var mesh: MeshInstance3D
	var mat: StandardMaterial3D
	var light: OmniLight3D
	var linked: Array[HardLightPad] = []
	var flash := 0.0
	var dur := 9.5

class Stash:
	var pos := Vector3.ZERO
	var amount := 250
	var label := ""
	var node: Node3D
	var collected := false

class Relay:
	var idx := 0
	var pos := Vector3.ZERO
	var target: Target
	var core_mesh: MeshInstance3D
	var shield_mesh: MeshInstance3D
	var shield_mat: ShaderMaterial
	var light: OmniLight3D
	var broken := false

var level: Level
var world: World
var look: SrLook
var kit: SrKit
var mach: FwhMachines
var units: SrUnits
var audio: SrAudio

var pads: Array[HardLightPad] = []
var launch_pads: Array[LaunchPad] = []
var crystals: Array[TriggerCrystal] = []
var stashes: Array[Stash] = []
var relays: Array[Relay] = []
var bays: Dictionary = {}
var kills: Array = []          # [x0, x1, z0, z1, y]

var _root: Node3D
var _pylon_rings: Array[Node3D] = []
var _sweep_pivot: Node3D = null
var _sweep_active := false
var _sweep_ang := 0.0
var _sweep_hit_cd := 0.0
var _toast_cd := 0.0
var _relays_locked := true
var exit_open := false         # Sector 2 Blast Gate (end of Zone 3)
var kiln_cleared := false      # Unit-09 Boss Extraction Gate (end of Zone 5)
var furnace_phase := 0.0
var furnace_active := false
var _furnace_mat: ShaderMaterial = null
var _furnace_light: OmniLight3D = null
var _furnace_hit_cd := 0.0


func _init(p_level: Level, p_world: World, p_look: SrLook, p_mach: FwhMachines, p_units: SrUnits, p_audio: SrAudio) -> void:
	level = p_level
	world = p_world
	look = p_look
	mach = p_mach
	units = p_units
	audio = p_audio
	kit = SrKit.new(world, look)
	_root = Node3D.new()
	_root.name = "SchleedWorld"
	level.add_child(_root)


func build() -> void:
	_build_canyon_backdrop()
	_build_zone1_pad()
	_build_zone2_gantry()
	_build_zone3_court()
	_build_zone4_foundry()
	_build_zone5_kiln()
	kit.flush(_root)


func _build_canyon_backdrop() -> void:
	# Abyss floor stretching smoothly beneath Sector 1 & Sector 2
	kit.slab(&"canyon_far", -140.0, 140.0, -70.0, 380.0, -28.0, 4.0, {"solid": false, "bevel": false})
	# Overlapped stepped terracotta cliffs framing the playable corridor
	var west_cliffs: Array = [
		[-36.0, -8.0, 30.0, 44.0, 21.0, 1.1],
		[-34.0, 24.0, 28.0, 44.0, 24.0, 2.3],
		[-34.0, 60.0, 30.0, 46.0, 30.0, 3.7],
		[-38.0, 98.0, 32.0, 48.0, 30.0, 4.9],
		[-38.0, 142.0, 34.0, 50.0, 34.0, 6.1],
		[-38.0, 184.0, 34.0, 50.0, 35.0, 7.3],
		[-40.0, 224.0, 34.0, 50.0, 37.0, 8.5],
		[-42.0, 266.0, 36.0, 52.0, 38.0, 9.7],
		[-42.0, 306.0, 36.0, 50.0, 34.0, 10.9],
	]
	for c: Array in west_cliffs:
		kit.cliff_mass(float(c[0]), float(c[1]), float(c[2]), float(c[3]), -28.0, float(c[4]), float(c[5]), true)
	var east_cliffs: Array = [
		[36.0, -6.0, 30.0, 44.0, 22.0, 1.8],
		[34.0, 28.0, 28.0, 44.0, 24.0, 2.9],
		[34.0, 64.0, 30.0, 46.0, 29.0, 4.1],
		[38.0, 102.0, 32.0, 48.0, 29.0, 5.4],
		[38.0, 144.0, 34.0, 50.0, 33.0, 6.7],
		[38.0, 186.0, 34.0, 50.0, 34.0, 7.9],
		[40.0, 226.0, 34.0, 50.0, 36.0, 9.1],
		[42.0, 268.0, 36.0, 52.0, 37.0, 10.3],
		[42.0, 308.0, 36.0, 50.0, 33.0, 11.5],
	]
	for c: Array in east_cliffs:
		kit.cliff_mass(float(c[0]), float(c[1]), float(c[2]), float(c[3]), -28.0, float(c[4]), float(c[5]), true)

	# Distant vista mesas & horizon framing
	kit.cliff_mass(-52.0, 348.0, 58.0, 46.0, -28.0, 44.0, 12.2, false, &"canyon_far")
	kit.cliff_mass(54.0, 355.0, 60.0, 46.0, -28.0, 46.0, 13.4, false, &"canyon_far")
	kit.cliff_mass(0.0, 372.0, 88.0, 48.0, -28.0, 36.0, 14.1, false, &"canyon_far")
	kit.cliff_mass(-6.0, -54.0, 58.0, 32.0, -28.0, 28.0, 0.7, false, &"canyon_far")

	# Overhead Schleed canyon steel conduit bridges
	for z_span: float in [18.5, 30.0, 73.2, 120.0, 174.0, 221.2, 265.0]:
		kit.box(&"metal_dark", -26.0, 26.0, 30.0, 31.5, z_span - 0.5, z_span + 0.5, {"solid": false})
		kit.box(&"crimson", -24.0, 24.0, 31.5, 32.0, z_span - 0.35, z_span + 0.35, {"solid": false})


func _build_zone1_pad() -> void:
	const Y1 := 10.0
	# Main Drop Pad deck
	kit.slab(&"deck", -11.0, 11.0, -8.0, 12.0, Y1, 1.2)
	for px: float in [-9.5, 9.5]:
		for pz: float in [-6.5, 10.5]:
			kit.box(&"metal_dark", px - 0.7, px + 0.7, -28.0, Y1 - 1.2, pz - 0.7, pz + 0.7, {"solid": false})
	kit.rail(Vector3(-10.8, Y1, -7.8), Vector3(10.8, Y1, -7.8))
	kit.rail(Vector3(-10.8, Y1, -7.8), Vector3(-10.8, Y1, 11.8))
	kit.rail(Vector3(10.8, Y1, -7.8), Vector3(10.8, Y1, 11.8))
	kit.rail(Vector3(-10.8, Y1, 11.8), Vector3(-4.6, Y1, 11.8))
	kit.rail(Vector3(9.6, Y1, 11.8), Vector3(10.8, Y1, 11.8))

	# Welcome Gantry Arch + Billboards (clear of CRT booth & HUD)
	kit.arch(-4.4, 4.4, 11.4, Y1, 3.9, true)
	kit.sign_board(&"sign_welcome", Vector3(0.0, Y1 + 5.75, 11.0), PI, 4.4, 1.8, false)
	kit.sign_board(&"sign_bridge", Vector3(-6.2, Y1, 10.9), atan2(5.5, -10.0), 2.6, 1.4)

	# CRT Telemetry Booth on West edge + Launch Pad straight onto Booth Roof Cache (+$250)
	kit.slab(&"deck", -10.6, -5.4, 1.2, 8.2, Y1 + 3.4, 0.5)
	kit.box(&"wall", -10.6, -10.0, Y1, Y1 + 2.9, 1.2, 8.2)
	kit.box(&"wall", -10.0, -5.4, Y1, Y1 + 2.9, 7.6, 8.2)
	kit.box(&"wall", -10.0, -5.4, Y1, Y1 + 2.9, 1.2, 1.8)
	kit.box(&"wall", -6.0, -5.4, Y1, Y1 + 2.9, 1.8, 3.2)
	kit.box(&"wall", -6.0, -5.4, Y1, Y1 + 2.9, 5.8, 7.6)
	kit.crt_kiosk(_root, Vector3(-9.1, Y1, 4.5), PI * 0.5)
	kit.crate(-8.6, Y1, 0.2, Vector3(1.5, 1.35, 1.5), 0.08)
	kit.crate(-6.8, Y1, 0.2, Vector3(1.5, 2.35, 1.5), -0.05)
	_launch_pad(Vector3(-4.0, Y1, 4.5), Vector3(-3.35, 17.2, 0.0), 0.36)
	_add_stash(Vector3(-8.0, Y1 + 3.4, 4.6), 250, "BOOTH ROOF CACHE")
	kit.crate(8.2, Y1, 3.8, Vector3(1.5, 1.4, 1.5), 0.18)
	_omni(Vector3(0.0, Y1 + 4.0, 10.6), SrLook.AMBER, 1.6, 14.0)

	# Split Alternating Dual-Lane Animated Hard-Light Chasm (zero waiting!)
	_hard_light_pad(-4.2, -0.4, 12.2, 18.2, Y1, "cycling", 0.0, 6.4)
	_hard_light_pad(-4.2, -0.4, 18.6, 24.8, Y1, "cycling", 0.5, 6.4)
	_hard_light_pad(0.4, 4.2, 12.2, 18.2, Y1, "cycling", 0.5, 6.4)
	_hard_light_pad(0.4, 4.2, 18.6, 24.8, Y1, "cycling", 0.0, 6.4)

	# East Express Swing Pole shortcut across canyon chasm (Z=14 -> Z=23)
	kit.slab(&"deck", 5.2, 9.6, 11.8, 14.2, Y1, 0.9)
	kit.slab(&"deck", 5.2, 9.6, 22.8, 25.2, Y1, 0.9)
	kit.pole_truss(Vector3(7.4, Y1 + 3.0, 18.5), "x", 2.0, 30.5)

	# Far Check-In Terrace & Flush Industrial Staircase to Zone 2
	kit.slab(&"deck", -10.0, 10.0, 25.0, 34.0, Y1, 1.2)
	kit.box(&"metal_dark", -8.0, -6.8, -28.0, Y1 - 1.2, 26.5, 32.5, {"solid": false})
	kit.box(&"metal_dark", 6.8, 8.0, -28.0, Y1 - 1.2, 26.5, 32.5, {"solid": false})
	kit.rail(Vector3(-9.8, Y1, 25.2), Vector3(-4.5, Y1, 25.2))
	kit.rail(Vector3(4.5, Y1, 25.2), Vector3(5.2, Y1, 25.2))
	kit.rail(Vector3(-9.8, Y1, 25.2), Vector3(-9.8, Y1, 33.8))
	kit.rail(Vector3(9.8, Y1, 25.2), Vector3(9.8, Y1, 33.8))
	kit.sign_board(&"sign_goint", Vector3(-6.4, Y1, 31.8), atan2(6.4, -6.8), 4.2, 2.1)
	kit.crate(6.4, Y1, 31.2, Vector3(1.6, 1.5, 1.6), 0.14)

	kit.staircase(-4.6, 4.6, 34.0, 42.0, Y1, 12.0, "+z", -28.0)
	kit.rail(Vector3(-4.6, Y1, 34.0), Vector3(-4.6, 12.0, 42.0))
	kit.rail(Vector3(4.6, Y1, 34.0), Vector3(4.6, 12.0, 42.0))

	mach.pad(-11.0, 11.0, -8.0, 12.0, Y1, 0.0, {"x": 0.0, "y": Y1 + 0.05, "z": 2.0, "yaw": 0.0})
	mach.pad(-10.0, 10.0, 25.0, 34.0, Y1, 0.0, {"x": 0.0, "y": Y1 + 0.05, "z": 28.5, "yaw": 0.0})
	kills.append([-30.0, 30.0, -14.0, 42.0, 3.0])


func _build_zone2_gantry() -> void:
	const Y2 := 12.0
	# Entry Deck + Twin Counter-Swaying Rail Trolleys + East Wall-Run Plate
	kit.slab(&"deck", -6.0, 6.0, 42.0, 44.5, Y2, 0.9)
	kit.rail(Vector3(-5.8, Y2, 42.0), Vector3(-5.8, Y2, 44.3))
	kit.rail(Vector3(5.8, Y2, 42.0), Vector3(5.8, Y2, 44.0))
	for rx: float in [-2.8, -1.2, 1.2, 2.8]:
		kit.rail_beam(Vector3(rx, Y2 - 0.65, 44.0), Vector3(rx, Y2 - 0.65, 58.6), -28.0)

	_make_trolley(-2.0, Y2, 47.0, Vector3(0, 0, -0.5), Vector3(0, 0, 3.8), 5.4, 0.16, 0.0)
	_make_trolley(2.0, Y2, 54.4, Vector3(0, 0, -3.6), Vector3(0, 0, 1.2), 5.4, 0.16, 0.5)
	kit.wall_run_plate(5.5, 6.2, Y2 - 0.5, Y2 + 4.4, 44.5, 58.2, -1.0)

	# Mid-Gorge Platform + Bay Alpha + West Wall-Jump Chimney & Launch Pad
	kit.slab(&"deck", -7.5, 7.5, 58.0, 66.5, Y2, 1.0)
	kit.box(&"metal_dark", -5.5, 5.5, -28.0, Y2 - 1.0, 60.0, 64.5, {"solid": false})
	kit.crate(-2.8, Y2, 62.0, Vector3(1.5, 1.35, 1.5), 0.1)
	kit.crate(2.2, Y2, 63.2, Vector3(1.5, 1.35, 1.5), -0.12)

	# West Wall-Jump Kick Chimney & Kinetic Launch Pad up to West High Catwalk (+$500)
	kit.slab(&"deck", -11.6, -7.5, 58.2, 61.8, Y2, 1.0)
	kit.kick_chimney(-11.0, -7.6, Y2 + 2.4, 17.6, 58.2, 61.8, Y2)
	kit.box(&"crimson", -11.55, -11.0, Y2, Y2 + 2.5, 58.2, 61.8)
	_launch_pad(Vector3(-5.6, Y2, 64.5), Vector3(-4.2, 18.0, 0.0), 0.36)

	# Bay Alpha enclosure & anchored pier
	kit.box(&"metal_dark", 7.6, 14.4, -28.0, Y2 - 1.0, 58.2, 66.2, {"solid": false})
	kit.box(&"wall", 7.5, 14.5, Y2 - 1.0, Y2 + 5.0, 58.0, 60.0)
	kit.box(&"wall", 7.5, 14.5, Y2 - 1.0, Y2 + 5.0, 64.4, 66.5)
	kit.box(&"wall", 7.5, 14.5, Y2 + 4.2, Y2 + 5.5, 60.0, 64.4)
	kit.slab(&"deck", 7.5, 14.5, 60.0, 64.4, Y2, 1.0)
	kit.guard(13.8, 14.6, Y2, Y2 + 4.5, 59.5, 64.9, "alcove_back")
	bays["alpha"] = units.bay("alpha", Vector3(7.5, Y2, 62.2), Vector3.LEFT, {"w": 4.2, "h": 4.2, "depth": 5.2})

	# Dual-Option Kinetic Gorge Climb:
	#   West/Center Staggered Cycling Hard-Light Cascade
	_hard_light_pad(-4.8, 0.2, 67.6, 71.8, 13.3, "cycling", 0.0, 6.2)
	_hard_light_pad(-1.8, 3.0, 72.8, 77.0, 14.6, "cycling", 0.33, 6.2)
	_hard_light_pad(-4.6, 1.6, 78.0, 83.4, 15.9, "cycling", 0.66, 6.2)

	#   East Express Launch Pad -> Overhead Swing Pole -> Steady Hard-Light Landing
	_launch_pad(Vector3(4.2, Y2, 64.6), Vector3(0.0, 17.8, 11.4), 0.45)
	kit.pole_truss(Vector3(4.2, 17.4, 73.2), "x", 2.1, 30.5)
	_hard_light_pad(2.0, 6.4, 77.6, 83.4, 15.9, "steady")

	# Optional West High Maintenance Catwalk (starts clear south of kick chimney exit Z=61.8)
	kit.slab(&"deck", -11.6, -7.6, 61.8, 84.2, 16.0, 0.65)
	kit.rail(Vector3(-11.4, 16.0, 62.0), Vector3(-11.4, 16.0, 84.0))
	kit.rail(Vector3(-7.8, 16.0, 67.0), Vector3(-7.8, 16.0, 82.0))
	kit.box(&"metal_dark", -10.5, -8.5, -28.0, 15.35, 64.0, 66.0, {"solid": false})
	kit.box(&"metal_dark", -10.5, -8.5, -28.0, 15.35, 78.0, 80.0, {"solid": false})
	_add_stash(Vector3(-9.6, 16.0, 72.0), 500, "MAINTENANCE CATWALK CACHE")

	# Gateway Terrace + Arch + Flush Staircase down into Zone 3 Upper Gallery (15.9 -> 15.0)
	kit.slab(&"deck", -11.6, 8.0, 83.6, 86.2, 15.9, 0.9)
	kit.staircase(-6.0, 6.0, 86.2, 90.0, 15.0, 15.9, "-z", 13.8)
	kit.rail(Vector3(-6.0, 15.9, 86.2), Vector3(-6.0, 15.0, 90.0))
	kit.rail(Vector3(6.0, 15.9, 86.2), Vector3(6.0, 15.0, 90.0))
	kit.arch(-6.2, 6.2, 85.6, 15.9, 4.6, true)
	kit.sign_board(&"sign_court", Vector3(6.6, 15.9, 84.6), atan2(-5.5, -6.0), 4.0, 2.0)

	mach.pad(-7.5, 7.5, 58.0, 66.5, Y2, 0.0, {"x": 0.0, "y": Y2 + 0.05, "z": 62.2, "yaw": 0.0})
	mach.pad(-8.0, 8.0, 83.6, 86.2, 15.9, 0.0, {"x": 0.0, "y": 15.95, "z": 84.8, "yaw": 0.0})
	kills.append([-30.0, 30.0, 42.0, 90.0, 4.0])


func _build_zone3_court() -> void:
	const Y_LOW := 10.0
	const Y_UP := 15.0
	# Lower Court main floor
	kit.slab(&"deck", -22.5, 22.5, 95.5, 136.2, Y_LOW, 1.2)
	for sx: float in [-18.0, 0.0, 18.0]:
		for sz: float in [98.0, 118.0, 134.0]:
			kit.box(&"metal_dark", sx - 1.0, sx + 1.0, -28.0, Y_LOW - 1.2, sz - 1.0, sz + 1.0, {"solid": false})

	# Upper Catwalk Ring: North Gallery + West & East Balconies
	kit.slab(&"deck", -22.5, 22.5, 90.0, 96.0, Y_UP, 0.7)
	kit.slab(&"deck", -22.5, -15.2, 96.0, 134.0, Y_UP, 0.7)
	kit.slab(&"deck", 15.2, 22.5, 96.0, 134.0, Y_UP, 0.7)
	for cz: float in [100.0, 114.0, 128.0]:
		kit.box(&"metal_dark", -16.0, -15.2, Y_LOW, Y_UP - 0.7, cz - 0.4, cz + 0.4)
		kit.box(&"metal_dark", 15.2, 16.0, Y_LOW, Y_UP - 0.7, cz - 0.4, cz + 0.4)

	# FIXED RAILINGS: Leave ramp mouths (X = +-15.2..+-11.2, Z=96.0), balcony turns (Z=96..98), and launch pad bays (Z=128.2..132.4) WIDE OPEN!
	kit.rail(Vector3(-11.2, Y_UP, 96.0), Vector3(-6.0, Y_UP, 96.0))
	kit.rail(Vector3(6.0, Y_UP, 96.0), Vector3(11.2, Y_UP, 96.0))
	kit.rail(Vector3(-15.2, Y_UP, 98.0), Vector3(-15.2, Y_UP, 128.2))
	kit.rail(Vector3(-15.2, Y_UP, 132.4), Vector3(-15.2, Y_UP, 133.8))
	kit.rail(Vector3(15.2, Y_UP, 98.0), Vector3(15.2, Y_UP, 128.2))
	kit.rail(Vector3(15.2, Y_UP, 132.4), Vector3(15.2, Y_UP, 133.8))
	kit.rail(Vector3(-22.2, Y_UP, 133.8), Vector3(-15.2, Y_UP, 133.8))
	kit.rail(Vector3(15.2, Y_UP, 133.8), Vector3(22.2, Y_UP, 133.8))

	# CONNECTED FLUSH INDUSTRIAL STAIRCASES: North Gallery (Z=96.0, Y=15.0) <-> Lower Court (Z=110.0, Y=10.0)
	kit.staircase(-15.2, -11.2, 96.0, 110.0, Y_LOW, Y_UP, "-z", Y_LOW)
	kit.staircase(11.2, 15.2, 96.0, 110.0, Y_LOW, Y_UP, "-z", Y_LOW)
	kit.rail(Vector3(-11.2, Y_UP, 96.0), Vector3(-11.2, Y_LOW, 110.0))
	kit.rail(Vector3(11.2, Y_UP, 96.0), Vector3(11.2, Y_LOW, 110.0))

	# Twin South-Court Kinetic Launch Pads slingshotting straight back onto West & East Upper Balconies
	_launch_pad(Vector3(-12.6, Y_LOW, 130.3), Vector3(-6.4, 20.8, 0.0), 0.42)
	_launch_pad(Vector3(12.6, Y_LOW, 130.3), Vector3(6.4, 20.8, 0.0), 0.42)

	# Perimeter Bunker Walls & 4 Physical Blast Bays
	kit.box(&"wall", -22.5, -6.2, Y_LOW, Y_UP + 6.5, 89.2, 90.0)
	kit.box(&"wall", 6.2, 22.5, Y_LOW, Y_UP + 6.5, 89.2, 90.0)
	kit.box(&"wall", -23.3, -22.5, Y_LOW, Y_UP + 6.0, 90.0, 99.8)
	kit.box(&"wall", -23.3, -22.5, Y_LOW, Y_UP, 99.8, 104.2)
	kit.box(&"wall", -23.3, -22.5, Y_UP + 4.2, Y_UP + 6.0, 99.8, 104.2)
	kit.box(&"wall", -23.3, -22.5, Y_LOW, Y_UP + 6.0, 104.2, 113.8)
	kit.box(&"wall", -23.3, -22.5, Y_LOW + 3.6, Y_UP + 6.0, 113.8, 118.2)
	kit.box(&"wall", -23.3, -22.5, Y_LOW, Y_UP + 6.0, 118.2, 136.0)
	kit.box(&"wall", 22.5, 23.3, Y_LOW, Y_UP + 6.0, 90.0, 99.8)
	kit.box(&"wall", 22.5, 23.3, Y_LOW, Y_UP, 99.8, 104.2)
	kit.box(&"wall", 22.5, 23.3, Y_UP + 4.2, Y_UP + 6.0, 99.8, 104.2)
	kit.box(&"wall", 22.5, 23.3, Y_LOW, Y_UP + 6.0, 104.2, 113.8)
	kit.box(&"wall", 22.5, 23.3, Y_LOW + 3.6, Y_UP + 6.0, 113.8, 118.2)
	kit.box(&"wall", 22.5, 23.3, Y_LOW, Y_UP + 6.0, 118.2, 136.0)
	kit.box(&"wall", -23.3, -4.2, Y_LOW, Y_UP + 6.5, 136.0, 137.0)
	kit.box(&"wall", 4.2, 23.3, Y_LOW, Y_UP + 6.5, 136.0, 137.0)
	kit.box(&"crimson", -4.2, 4.2, Y_LOW + 6.2, Y_UP + 6.5, 136.0, 137.0)

	_alcove_west(-22.5, Y_LOW, 116.0)
	bays["w_low"] = units.bay("w_low", Vector3(-22.5, Y_LOW, 116.0), Vector3.RIGHT, {"h": 3.6})
	_alcove_east(22.5, Y_LOW, 116.0)
	bays["e_low"] = units.bay("e_low", Vector3(22.5, Y_LOW, 116.0), Vector3.LEFT, {"h": 3.6})
	_alcove_west(-22.5, Y_UP, 102.0)
	bays["w_up"] = units.bay("w_up", Vector3(-22.5, Y_UP, 102.0), Vector3.RIGHT)
	_alcove_east(22.5, Y_UP, 102.0)
	bays["e_up"] = units.bay("e_up", Vector3(22.5, Y_UP, 102.0), Vector3.LEFT)
	bays["exit"] = units.bay("exit", Vector3(0.0, Y_LOW, 136.2), Vector3.FORWARD, {"w": 8.4, "h": 6.2, "depth": 4.0, "exit": true})

	# Cover Bunkers & Crates in Lower Court & Balconies
	for c: Array in [[-7.2, 102.0], [7.2, 102.0], [-7.6, 123.5], [7.6, 123.5]]:
		kit.box(&"crimson", float(c[0]) - 1.5, float(c[0]) + 1.5, Y_LOW, Y_LOW + 1.65, float(c[1]) - 0.85, float(c[1]) + 0.85)
		kit.box(&"trim", float(c[0]) - 1.6, float(c[0]) + 1.6, Y_LOW + 1.65, Y_LOW + 1.95, float(c[1]) - 0.95, float(c[1]) + 0.95, {"uv_y_off": 0.0})
	kit.crate(-18.5, Y_UP, 118.0, Vector3(1.5, 1.35, 1.5), 0.1)
	kit.crate(18.5, Y_UP, 118.0, Vector3(1.5, 1.35, 1.5), -0.1)

	_build_pylon(Vector3(0.0, Y_LOW, 112.0))
	mach.pad(-10.0, 10.0, 90.2, 95.8, Y_UP, 0.0, {"x": 0.0, "y": Y_UP + 0.05, "z": 93.0, "yaw": 0.0})
	kills.append([-30.0, 30.0, 90.0, 152.0, 3.0])


func _build_zone4_foundry() -> void:
	const Y4 := 12.5
	# Sector 2 Airlock Tunnel continuing south from Blast Gate (Z=136.2 -> 152.0, open south exit!)
	kit.slab(&"deck", -6.5, 6.5, 136.2, 152.0, 10.0, 1.0)
	kit.box(&"wall", -7.2, -6.5, 10.0, 16.8, 136.2, 150.5)
	kit.box(&"wall", 6.5, 7.2, 10.0, 16.8, 136.2, 150.5)
	kit.box(&"crimson", -7.2, 7.2, 16.2, 17.0, 136.2, 150.5)
	kit.crt_kiosk(_root, Vector3(4.8, 10.0, 144.0), -PI * 0.5)
	_omni(Vector3(0.0, 14.8, 144.0), SrLook.AMBER_HOT, 2.0, 14.0)

	# Launch Deck overlooking Kinetic Propulsion Foundry Canyon (Z=152.0..162.0, Y=10.0)
	kit.slab(&"deck", -9.5, 9.5, 152.0, 162.0, 10.0, 1.2)
	for px: float in [-8.0, 8.0]:
		kit.box(&"metal_dark", px - 0.7, px + 0.7, -28.0, 8.8, 153.5, 159.5, {"solid": false})
	kit.arch(-5.2, 5.2, 151.6, 10.0, 4.6, true)
	kit.sign_board(&"sign_sector2", Vector3(0.0, 10.0 + 6.45, 151.2), PI, 4.4, 1.8, false)
	kit.rail(Vector3(-9.3, 10.0, 152.2), Vector3(-9.3, 10.0, 161.8))
	kit.rail(Vector3(9.3, 10.0, 152.2), Vector3(9.3, 10.0, 161.8))
	# Twin Kinetic Launch Pads catapulting 12m over canyon onto Foundry Island
	_launch_pad(Vector3(-3.8, 10.0, 159.5), Vector3(0.0, 19.6, 15.5), 0.55)
	_launch_pad(Vector3(3.8, 10.0, 159.5), Vector3(0.0, 19.6, 15.5), 0.55)

	# Foundry Island (Z=171.5..187.5, Y=12.5) + Bay Beta + East Wall-Run Perch
	kit.slab(&"deck", -11.0, 11.0, 171.5, 187.5, Y4, 1.2)
	for px: float in [-8.5, 8.5]:
		for pz: float in [173.5, 185.5]:
			kit.box(&"metal_dark", px - 0.9, px + 0.9, -28.0, Y4 - 1.2, pz - 0.9, pz + 0.9, {"solid": false})
	kit.crate(-3.2, Y4, 178.0, Vector3(1.6, 1.45, 1.6), 0.2)
	kit.crate(3.4, Y4, 181.5, Vector3(1.6, 1.45, 1.6), -0.15)
	kit.box(&"crimson", -1.5, 1.5, Y4, Y4 + 1.5, 183.5, 184.8)

	# West Bay Beta & pier
	kit.box(&"metal_dark", -18.0, -11.0, -28.0, Y4 - 1.0, 176.0, 184.0, {"solid": false})
	kit.box(&"wall", -18.0, -11.0, Y4 - 1.0, Y4 + 5.0, 176.0, 177.8)
	kit.box(&"wall", -18.0, -11.0, Y4 - 1.0, Y4 + 5.0, 182.2, 184.2)
	kit.box(&"wall", -18.0, -11.0, Y4 + 4.2, Y4 + 5.5, 177.8, 182.2)
	kit.slab(&"deck", -18.0, -11.0, 177.8, 182.2, Y4, 1.0)
	kit.guard(-18.2, -17.4, Y4, Y4 + 4.5, 177.4, 182.6, "alcove_back")
	bays["beta"] = units.bay("beta", Vector3(-11.0, Y4, 180.0), Vector3.RIGHT, {"w": 4.2, "h": 4.2, "depth": 5.2})

	# Shoot-to-Project Hard-Light Bridge (Z=187.9..203.6) powered by overhead Amber Capacitor Crystal
	var foundry_bridge := _hard_light_pad(-3.4, 3.4, 187.9, 203.6, Y4, "triggered", 0.0, 9.5)
	kit.arch(-5.0, 5.0, 195.8, Y4, 4.4, false)
	_trigger_crystal("foundry_bridge", Vector3(0.0, Y4 + 3.6, 194.2), [foundry_bridge], 9.5)

	# Optional East Wall-Run Plate -> High Smelter Vault Cache (+$750)
	_launch_pad(Vector3(9.2, Y4, 175.8), Vector3(3.2, 15.8, 8.6), 0.34)
	kit.wall_run_plate(11.6, 12.3, Y4 - 0.5, Y4 + 5.2, 177.5, 192.5, -1.0)
	kit.slab(&"deck", 11.6, 18.6, 192.5, 203.5, 16.2, 0.8)
	kit.box(&"metal_dark", 14.5, 16.5, -28.0, 15.4, 195.0, 200.5, {"solid": false})
	kit.rail(Vector3(18.4, 16.2, 192.7), Vector3(18.4, 16.2, 203.3))
	kit.rail(Vector3(11.8, 16.2, 192.7), Vector3(11.8, 16.2, 200.0))
	_add_stash(Vector3(15.2, 16.2, 198.0), 750, "FOUNDRY SMELTER CACHE")

	# Switch Landing (Z=204.0..211.0) + Split Canyon Gorge Ascent (Z=211.0..225.8, Y4=12.5 -> 15.0)
	kit.slab(&"deck", -8.5, 8.5, 204.0, 211.0, Y4, 1.2)
	kit.box(&"metal_dark", -5.5, 5.5, -28.0, Y4 - 1.2, 205.5, 209.5, {"solid": false})
	kit.box(&"crimson", -2.2, 2.2, Y4, Y4 + 1.5, 207.2, 208.4)

	# West Kinetic Pad + Cycling Hard-Light Catch Pad
	_launch_pad(Vector3(-4.2, Y4, 209.2), Vector3(0.0, 18.2, 10.6), 0.42)
	_hard_light_pad(-6.8, -1.4, 215.5, 225.8, 14.8, "cycling", 0.0, 6.4)
	# East Wall-Run Plate -> Swing Pole -> Steady Hard-Light Catch Pad
	kit.wall_run_plate(8.2, 8.9, Y4 - 0.5, Y4 + 5.2, 211.2, 219.5, -1.0)
	kit.pole_truss(Vector3(5.6, 17.4, 221.2), "x", 2.8, 30.5)
	_hard_light_pad(2.0, 8.6, 221.0, 225.8, 14.8, "steady")

	# Kiln Overlook Deck (Z=226.0..231.0, Y=15.0) + Flush Staircase down into Prototype Kiln (15.0 -> 12.0)
	kit.slab(&"deck", -10.5, 10.5, 226.0, 231.0, 15.0, 1.0)
	kit.box(&"metal_dark", -7.5, 7.5, -28.0, 14.0, 227.5, 229.5, {"solid": false})
	kit.rail(Vector3(-10.3, 15.0, 226.2), Vector3(-10.3, 15.0, 230.8))
	kit.rail(Vector3(10.3, 15.0, 226.2), Vector3(10.3, 15.0, 230.8))
	kit.arch(-6.2, 6.2, 230.2, 15.0, 4.6, true)
	kit.sign_board(&"sign_kiln", Vector3(0.0, 15.0 + 6.45, 229.8), PI, 4.4, 1.8, false)
	kit.staircase(-6.0, 6.0, 231.0, 239.0, 12.0, 15.0, "-z", 10.8)
	kit.rail(Vector3(-6.0, 15.0, 231.0), Vector3(-6.0, 12.0, 239.0))
	kit.rail(Vector3(6.0, 15.0, 231.0), Vector3(6.0, 12.0, 239.0))

	mach.pad(-9.5, 9.5, 152.0, 162.0, 10.0, 0.0, {"x": 0.0, "y": 10.05, "z": 154.0, "yaw": 0.0})
	mach.pad(-11.0, 11.0, 171.5, 187.5, Y4, 0.0, {"x": 0.0, "y": Y4 + 0.05, "z": 175.0, "yaw": 0.0})
	mach.pad(-8.5, 8.5, 204.0, 211.0, Y4, 0.0, {"x": 0.0, "y": Y4 + 0.05, "z": 206.0, "yaw": 0.0})
	mach.pad(-10.5, 10.5, 226.0, 231.0, 15.0, 0.0, {"x": 0.0, "y": 15.05, "z": 228.5, "yaw": 0.0})
	kills.append([-30.0, 30.0, 152.0, 239.0, 4.0])


func _build_zone5_kiln() -> void:
	const Y5 := 12.0
	const Y_FLANK := 16.2
	# Main Kiln Boss Arena Deck (X=-22..22, Z=239..280, Y=12.0)
	kit.slab(&"deck", -22.0, 22.0, 239.0, 280.0, Y5, 1.4)
	for sx: float in [-18.0, 0.0, 18.0]:
		for sz: float in [242.0, 260.0, 277.0]:
			kit.box(&"metal_dark", sx - 1.1, sx + 1.1, -28.0, Y5 - 1.4, sz - 1.1, sz + 1.1, {"solid": false})

	# Central Molten Furnace Grate Hazard (Z=254..265, X=-5.5..5.5)
	_furnace_mat = look.make_shield_mat(SrLook.AMBER, 0.48, 2.4, 1.2, 0.0)
	var gm := BoxMesh.new()
	gm.size = Vector3(11.0, 0.14, 11.0)
	var furnace_mesh := MeshInstance3D.new()
	furnace_mesh.mesh = gm
	furnace_mesh.material_override = _furnace_mat
	furnace_mesh.position = Vector3(0.0, Y5 + 0.04, 259.5)
	furnace_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(furnace_mesh)
	kit.box(&"crimson", -6.0, -5.5, Y5 - 0.1, Y5 + 0.25, 253.8, 265.2)
	kit.box(&"crimson", 5.5, 6.0, Y5 - 0.1, Y5 + 0.25, 253.8, 265.2)
	_furnace_light = _omni(Vector3(0.0, Y5 + 2.2, 259.5), SrLook.AMBER_HOT, 1.8, 20.0)

	# Tactical Boss Cover Barriers around Furnace Core
	for c: Array in [[-9.5, 252.0], [9.5, 252.0], [-9.5, 267.0], [9.5, 267.0]]:
		kit.box(&"crimson", float(c[0]) - 1.6, float(c[0]) + 1.6, Y5, Y5 + 1.7, float(c[1]) - 0.8, float(c[1]) + 0.8)
		kit.box(&"trim", float(c[0]) - 1.7, float(c[0]) + 1.7, Y5 + 1.7, Y5 + 2.0, float(c[1]) - 0.9, float(c[1]) + 0.9, {"uv_y_off": 0.0})

	# Four Elevated Corner Flank Decks (Y=16.2) + Corner Launch Pads (flank behind Bastion or dodge shockwaves!)
	var corners: Array = [
		[-22.0, -14.8, 241.0, 251.0, -12.6, 246.0, -5.6],
		[14.8, 22.0, 241.0, 251.0, 12.6, 246.0, 5.6],
		[-22.0, -14.8, 268.0, 278.0, -12.6, 273.0, -5.6],
		[14.8, 22.0, 268.0, 278.0, 12.6, 273.0, 5.6],
	]
	for cn: Array in corners:
		var x0 := float(cn[0])
		var x1 := float(cn[1])
		var z0 := float(cn[2])
		var z1 := float(cn[3])
		kit.slab(&"deck", x0, x1, z0, z1, Y_FLANK, 0.7)
		var px := x1 - 0.5 if x0 < 0.0 else x0 + 0.5
		for pz: float in [z0 + 1.5, z1 - 1.5]:
			kit.box(&"metal_dark", px - 0.35, px + 0.35, Y5, Y_FLANK - 0.7, pz - 0.35, pz + 0.35)
		_launch_pad(Vector3(float(cn[4]), Y5, float(cn[5])), Vector3(float(cn[6]), 19.6, 0.0), 0.40)

	# Perimeter Arena Walls + West/East Kiln Bays + South Boss Gate & Extraction Chamber
	kit.box(&"wall", -22.5, -6.2, Y5, Y5 + 5.8, 238.2, 239.0)
	kit.box(&"wall", 6.2, 22.5, Y5, Y5 + 5.8, 238.2, 239.0)
	kit.box(&"wall", -22.8, -22.0, Y5, Y5 + 5.5, 239.0, 257.2)
	kit.box(&"wall", -22.8, -22.0, Y5 + 4.2, Y5 + 5.5, 257.2, 261.8)
	kit.box(&"wall", -22.8, -22.0, Y5, Y5 + 5.5, 261.8, 280.0)
	kit.box(&"wall", 22.0, 22.8, Y5, Y5 + 5.5, 239.0, 257.2)
	kit.box(&"wall", 22.0, 22.8, Y5 + 4.2, Y5 + 5.5, 257.2, 261.8)
	kit.box(&"wall", 22.0, 22.8, Y5, Y5 + 5.5, 261.8, 280.0)
	kit.box(&"wall", -22.8, -4.2, Y5, Y5 + 6.8, 280.0, 281.0)
	kit.box(&"wall", 4.2, 22.8, Y5, Y5 + 6.8, 280.0, 281.0)
	kit.box(&"crimson", -4.2, 4.2, Y5 + 6.2, Y5 + 6.8, 280.0, 281.0)

	_alcove_west(-22.0, Y5, 259.5)
	bays["kiln_w"] = units.bay("kiln_w", Vector3(-22.0, Y5, 259.5), Vector3.RIGHT)
	_alcove_east(22.0, Y5, 259.5)
	bays["kiln_e"] = units.bay("kiln_e", Vector3(22.0, Y5, 259.5), Vector3.LEFT)
	bays["kiln_boss"] = units.bay("kiln_boss", Vector3(0.0, Y5, 280.2), Vector3.FORWARD, {"w": 8.4, "h": 6.2, "depth": 5.2, "exit": true})

	# Extraction Chamber behind Bastion Boss Gate (Z=280.2..294.5)
	kit.slab(&"deck", -8.0, 8.0, 280.2, 294.5, Y5, 1.2)
	kit.box(&"metal_dark", -6.0, 6.0, -28.0, Y5 - 1.2, 282.0, 293.0, {"solid": false})
	kit.box(&"wall", -8.8, -8.0, Y5, Y5 + 6.8, 280.2, 294.5)
	kit.box(&"wall", 8.0, 8.8, Y5, Y5 + 6.8, 280.2, 294.5)
	kit.box(&"wall", -8.8, 8.8, Y5, Y5 + 6.8, 294.5, 295.3)
	kit.box(&"crimson", -8.8, 8.8, Y5 + 6.2, Y5 + 7.0, 280.2, 295.3)
	kit.crt_kiosk(_root, Vector3(6.2, Y5, 289.0), -PI * 0.5)
	# Extraction Helipad ring + cyan beacon light
	var ring_m := TorusMesh.new()
	ring_m.inner_radius = 2.0
	ring_m.outer_radius = 2.35
	ring_m.rings = 24
	ring_m.ring_segments = 6
	var pad_ring := MeshInstance3D.new()
	pad_ring.mesh = ring_m
	pad_ring.material_override = look.mats[&"glow_cyan"]
	pad_ring.position = Vector3(0.0, Y5 + 0.06, 289.0)
	_root.add_child(pad_ring)
	_omni(Vector3(0.0, Y5 + 4.8, 289.0), Color("38f2ff"), 2.4, 16.0)

	kills.append([-30.0, 30.0, 239.0, 298.0, 4.0])


func _build_pylon(base: Vector3) -> void:
	kit.box(&"metal_dark", base.x - 2.9, base.x + 2.9, base.y, base.y + 1.2, base.z - 2.9, base.z + 2.9)
	kit.box(&"crimson", base.x - 2.2, base.x + 2.2, base.y + 1.2, base.y + 3.2, base.z - 2.2, base.z + 2.2)
	kit.box(&"wall", base.x - 1.5, base.x + 1.5, base.y + 3.2, base.y + 17.5, base.z - 1.5, base.z + 1.5)
	kit.box(&"crimson", base.x - 2.1, base.x + 2.1, base.y + 16.5, base.y + 18.5, base.z - 2.1, base.z + 2.1, {"solid": false})

	var col_m := CylinderMesh.new()
	col_m.top_radius = 1.05
	col_m.bottom_radius = 1.25
	col_m.height = 17.0
	col_m.radial_segments = 16
	var core := MeshInstance3D.new()
	core.mesh = col_m
	core.material_override = look.make_shield_mat(SrLook.AMBER, 0.72, 1.8, 1.1, 0.0)
	core.position = base + Vector3(0.0, 9.5, 0.0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(core)

	for ry: float in [8.2, 13.4]:
		var ring_node := Node3D.new()
		ring_node.position = base + Vector3(0.0, ry, 0.0)
		_root.add_child(ring_node)
		var tm := TorusMesh.new()
		tm.inner_radius = 2.2
		tm.outer_radius = 2.75
		tm.rings = 18
		tm.ring_segments = 6
		var rmi := MeshInstance3D.new()
		rmi.mesh = tm
		rmi.material_override = look.mats[&"glow_amber"]
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring_node.add_child(rmi)
		_pylon_rings.append(ring_node)

	_omni(base + Vector3(0.0, 5.5, 0.0), SrLook.AMBER, 2.8, 22.0)

	_sweep_pivot = Node3D.new()
	_sweep_pivot.name = "PylonSweep"
	_sweep_pivot.position = base + Vector3(0.0, 0.72, 0.0)
	_sweep_pivot.visible = false
	_root.add_child(_sweep_pivot)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.28, 0.34, 13.2)
	for side_z: float in [-1.0, 1.0]:
		var beam := MeshInstance3D.new()
		beam.mesh = bm
		beam.material_override = look.make_shield_mat(SrLook.AMBER_HOT, 0.92, 2.5, 1.6, 2.0)
		beam.position = Vector3(0.0, 0.0, side_z * (3.0 + 6.6))
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sweep_pivot.add_child(beam)

	var angles: Array[float] = [PI, PI / 3.0, -PI / 3.0]
	for i in 3:
		var a := angles[i]
		var rp := base + Vector3(sin(a) * 3.8, 0.0, cos(a) * 3.8)
		kit.box(&"metal_dark", rp.x - 0.85, rp.x + 0.85, rp.y, rp.y + 0.65, rp.z - 0.85, rp.z + 0.85)
		var rel := Relay.new()
		rel.idx = i
		rel.pos = rp + Vector3(0.0, 1.45, 0.0)
		var pm := CylinderMesh.new()
		pm.top_radius = 0.42
		pm.bottom_radius = 0.50
		pm.height = 1.55
		pm.radial_segments = 12
		rel.core_mesh = MeshInstance3D.new()
		rel.core_mesh.mesh = pm
		rel.core_mesh.material_override = look.mats[&"glow_amber"]
		rel.core_mesh.position = rel.pos
		_root.add_child(rel.core_mesh)

		var sm := CylinderMesh.new()
		sm.top_radius = 0.86
		sm.bottom_radius = 0.86
		sm.height = 1.95
		sm.radial_segments = 14
		rel.shield_mesh = MeshInstance3D.new()
		rel.shield_mesh.mesh = sm
		rel.shield_mat = look.make_shield_mat(SrLook.AMBER, 0.55, 3.0, 1.0, 1.0)
		rel.shield_mesh.material_override = rel.shield_mat
		rel.shield_mesh.position = rel.pos
		rel.shield_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(rel.shield_mesh)

		rel.light = _omni(rel.pos + Vector3(0.0, 0.4, 0.0), SrLook.AMBER, 1.5, 9.0)

		var t := Target.new(9100 + i, rp.x, rp.z, rp.y + 0.65, {"r": 0.92, "h": 1.9, "max": 95.0, "hp": 95.0})
		t.data["impervious"] = true
		t.data["relay_idx"] = i
		t.data["on_hit"] = func(_pt: Variant, _from: Variant, _amt: float) -> void:
			if _relays_locked and _toast_cd <= 0.0:
				_toast_cd = 1.8
				if Game.hud != null:
					Game.hud.toast("RELAYS LOCKED — CLEAR WAVE 1", 1.5)
				audio.cue(SrAudio.SND_POWERUP, rel.pos, 0.4, 30.0, 0.7)
		rel.target = t
		relays.append(rel)


func _launch_pad(pos: Vector3, vel: Vector3, lock_t: float = 0.42) -> LaunchPad:
	kit.pad_base(pos, 1.45)
	var lp := LaunchPad.new()
	lp.pos = pos
	lp.vel = vel
	lp.lock_t = lock_t
	lp.mat = look.make_shield_mat(SrLook.AMBER, 0.62, 2.0, 1.8, 2.0)
	var rm := TorusMesh.new()
	rm.inner_radius = 0.96
	rm.outer_radius = 1.16
	rm.rings = 16
	rm.ring_segments = 6
	for k in 3:
		var ring := MeshInstance3D.new()
		ring.mesh = rm
		ring.material_override = lp.mat
		ring.position = pos + Vector3(0.0, 0.35 + float(k) * 0.45, 0.0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(ring)
		lp.rings.append(ring)
	_omni(pos + Vector3(0.0, 1.2, 0.0), SrLook.AMBER, 1.4, 7.5)
	launch_pads.append(lp)
	return lp


func _trigger_crystal(id: String, pos: Vector3, linked: Array, dur: float = 9.5) -> TriggerCrystal:
	var tc := TriggerCrystal.new()
	tc.id = id
	tc.pos = pos
	tc.dur = dur
	for p: Variant in linked:
		if p is HardLightPad:
			tc.linked.append(p)
	tc.mat = StandardMaterial3D.new()
	tc.mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tc.mat.albedo_color = Color(1.35, 0.56, 0.10)
	var pm := BoxMesh.new()
	pm.size = Vector3(0.72, 0.72, 0.72)
	tc.mesh = MeshInstance3D.new()
	tc.mesh.mesh = pm
	tc.mesh.material_override = tc.mat
	tc.mesh.position = pos
	tc.mesh.rotation = Vector3(0.7, 0.0, 0.78)
	_root.add_child(tc.mesh)
	tc.light = _omni(pos, SrLook.AMBER, 1.8, 12.0)

	var t := Target.new(9200 + crystals.size(), pos.x, pos.z, pos.y - 0.8, {"r": 0.95, "h": 1.6, "max": 100.0, "hp": 100.0})
	t.data["impervious"] = true
	t.data["on_hit"] = func(_pt: Variant, _from: Variant, _amt: float) -> void:
		tc.flash = 1.0
		for pad in tc.linked:
			var first_on := pad.timer <= 0.0
			pad.timer = tc.dur
			pad.max_timer = tc.dur
			if first_on and Game.hud != null:
				Game.hud.toast("CAPACITOR BRIDGE ONLINE (9.5s)", 1.8)
		if Game.fx != null:
			Game.fx.sparks(pos, 14, 7.0, null, 0xff8a1e)
		if Game.hud != null:
			Game.hud.hit_marker(false)
		audio.cue(SrAudio.SND_POWERUP, pos, 0.85, 45.0, 1.3)
	tc.target = t
	crystals.append(tc)
	return tc


func register_targets() -> void:
	if Game.combat == null:
		return
	for rel in relays:
		if not Game.combat.targets.has(rel.target):
			Game.combat.targets.append(rel.target)
	for tc in crystals:
		if not Game.combat.targets.has(tc.target):
			Game.combat.targets.append(tc.target)


func _alcove_west(wall_x: float, y0: float, cz: float) -> void:
	kit.slab(&"deck", wall_x - 6.0, wall_x, cz - 2.2, cz + 2.2, y0, 0.8)
	kit.guard(wall_x - 6.2, wall_x - 5.6, y0, y0 + 4.4, cz - 2.4, cz + 2.4, "alcove")
	kit.guard(wall_x - 6.0, wall_x, y0, y0 + 4.4, cz - 2.4, cz - 2.1, "alcove")
	kit.guard(wall_x - 6.0, wall_x, y0, y0 + 4.4, cz + 2.1, cz + 2.4, "alcove")
	kit.guard(wall_x - 6.0, wall_x, y0 + 4.2, y0 + 4.6, cz - 2.4, cz + 2.4, "alcove")


func _alcove_east(wall_x: float, y0: float, cz: float) -> void:
	kit.slab(&"deck", wall_x, wall_x + 6.0, cz - 2.2, cz + 2.2, y0, 0.8)
	kit.guard(wall_x + 5.6, wall_x + 6.2, y0, y0 + 4.4, cz - 2.4, cz + 2.4, "alcove")
	kit.guard(wall_x, wall_x + 6.0, y0, y0 + 4.4, cz - 2.4, cz - 2.1, "alcove")
	kit.guard(wall_x, wall_x + 6.0, y0, y0 + 4.4, cz + 2.1, cz + 2.4, "alcove")
	kit.guard(wall_x, wall_x + 6.0, y0 + 4.2, y0 + 4.6, cz - 2.4, cz + 2.4, "alcove")


func _hard_light_pad(x0: float, x1: float, z0: float, z1: float, top: float, mode: String = "steady", phase: float = 0.0, period: float = 6.4) -> HardLightPad:
	var w := x1 - x0
	var d := z1 - z0
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	kit.box(&"crimson", x0 - 0.35, x0, top - 0.45, top + 0.14, z0, z1)
	kit.box(&"crimson", x1, x1 + 0.35, top - 0.45, top + 0.14, z0, z1)

	var pad := HardLightPad.new()
	pad.mode = mode
	pad.phase = phase
	pad.period = period
	pad.max_timer = period
	pad.size_z = maxf(0.4, d - 0.3)
	pad.center = Vector3(cx, top, cz)
	pad.active = (mode != "triggered")
	pad.reveal = 1.0 if pad.active else 0.0
	pad.was_active = pad.active

	pad.solid = world.add({"kind": "box", "cx": cx, "cz": cz, "hx": w * 0.5, "hz": d * 0.5, "bottom": top - 0.32, "top": top, "tag": "hardlight"})
	pad.solid.set_off(not pad.active)
	pad.mat = look.make_shield_mat(SrLook.AMBER, 0.54, 2.4, 0.8, 0.0)
	pad.mat.set_shader_parameter(&"reveal", pad.reveal)

	var bm := BoxMesh.new()
	bm.size = Vector3(w - 0.04, 0.18, d)
	pad.mesh = MeshInstance3D.new()
	pad.mesh.mesh = bm
	pad.mesh.material_override = pad.mat
	pad.mesh.position = Vector3(cx, top - 0.10, cz)
	pad.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(pad.mesh)

	# Animated emitter rail timer/charge gauge bars along both flanking rails
	pad.gauge_mat = StandardMaterial3D.new()
	pad.gauge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pad.gauge_mat.albedo_color = Color(1.4, 0.56, 0.10)
	var gm := BoxMesh.new()
	gm.size = Vector3(0.09, 0.14, pad.size_z)
	pad.gauge_l = MeshInstance3D.new()
	pad.gauge_l.mesh = gm
	pad.gauge_l.material_override = pad.gauge_mat
	pad.gauge_l.position = Vector3(x0 + 0.02, top + 0.02, cz)
	_root.add_child(pad.gauge_l)
	pad.gauge_r = MeshInstance3D.new()
	pad.gauge_r.mesh = gm
	pad.gauge_r.material_override = pad.gauge_mat
	pad.gauge_r.position = Vector3(x1 - 0.02, top + 0.02, cz)
	_root.add_child(pad.gauge_r)

	pads.append(pad)
	return pad


func _make_trolley(cx: float, top_y: float, cz: float, a: Vector3, b: Vector3, period: float, dwell: float, phase: float) -> void:
	var s := world.add({"kind": "box", "cx": cx, "cz": cz, "hx": 2.0, "hz": 2.0, "bottom": top_y - 0.65, "top": top_y, "tag": "trolley"})
	var node := Node3D.new()
	node.name = "RailTrolley"
	node.position = Vector3(cx, top_y, cz)
	_root.add_child(node)
	var deck_m := BoxMesh.new()
	deck_m.size = Vector3(4.0, 0.45, 4.0)
	var dmi := MeshInstance3D.new()
	dmi.mesh = deck_m
	dmi.material_override = look.mats[&"deck"]
	dmi.position = Vector3(0.0, -0.225, 0.0)
	node.add_child(dmi)
	var trim_m := BoxMesh.new()
	trim_m.size = Vector3(4.16, 0.32, 0.32)
	for sz: float in [-1.92, 1.92]:
		var tm := MeshInstance3D.new()
		tm.mesh = trim_m
		tm.material_override = look.mats[&"crimson"]
		tm.position = Vector3(0.0, -0.22, sz)
		node.add_child(tm)
	var bogie_m := BoxMesh.new()
	bogie_m.size = Vector3(3.4, 0.42, 1.4)
	var bmi := MeshInstance3D.new()
	bmi.mesh = bogie_m
	bmi.material_override = look.mats[&"metal_dark"]
	bmi.position = Vector3(0.0, -0.64, 0.0)
	node.add_child(bmi)
	mach.mover(s, node, FwhMachines.pingpong(a, b, period, dwell, phase))


func _add_stash(pos: Vector3, amount: int, label: String) -> void:
	var st := Stash.new()
	st.pos = pos
	st.amount = amount
	st.label = label
	var base := MeshInstance3D.new()
	var base_m := CylinderMesh.new()
	base_m.top_radius = 0.52
	base_m.bottom_radius = 0.62
	base_m.height = 0.18
	base_m.radial_segments = 12
	base.mesh = base_m
	base.material_override = look.mats[&"crimson"]
	base.position = pos + Vector3(0.0, 0.09, 0.0)
	_root.add_child(base)

	st.node = Node3D.new()
	st.node.position = pos + Vector3(0.0, 0.95, 0.0)
	_root.add_child(st.node)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.46, 0.46, 0.46)
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = look.mats[&"glow_amber"]
	mi.rotation = Vector3(0.65, 0.0, 0.78)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	st.node.add_child(mi)
	var ring_m := TorusMesh.new()
	ring_m.inner_radius = 0.48
	ring_m.outer_radius = 0.58
	ring_m.rings = 16
	ring_m.ring_segments = 6
	var rmi := MeshInstance3D.new()
	rmi.mesh = ring_m
	rmi.material_override = look.mats[&"crimson"]
	st.node.add_child(rmi)
	_omni(pos + Vector3(0.0, 1.1, 0.0), SrLook.AMBER, 1.0, 5.5)
	stashes.append(st)


func _omni(pos: Vector3, col: Color, energy: float, range_m: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = range_m
	l.shadow_enabled = false
	_root.add_child(l)
	return l


func unlock_relays() -> void:
	_relays_locked = false
	_sweep_active = true
	if _sweep_pivot != null:
		_sweep_pivot.visible = true
	for rel in relays:
		if not rel.broken:
			rel.target.data["impervious"] = false
			if is_instance_valid(rel.shield_mesh):
				rel.shield_mesh.visible = false


func open_exit_gate() -> void:
	exit_open = true
	_sweep_active = false
	if _sweep_pivot != null:
		_sweep_pivot.visible = false
	var exit_bay: SrUnits.Bay = bays.get("exit")
	if exit_bay != null:
		exit_bay.stay = true


func open_kiln_exit() -> void:
	kiln_cleared = true
	furnace_active = false
	var boss_bay: SrUnits.Bay = bays.get("kiln_boss")
	if boss_bay != null:
		boss_bay.stay = true


func reset_court() -> void:
	_relays_locked = true
	_sweep_active = false
	_sweep_ang = 0.0
	_sweep_hit_cd = 0.0
	exit_open = false
	if _sweep_pivot != null:
		_sweep_pivot.visible = false
		_sweep_pivot.rotation.y = 0.0
	for rel in relays:
		rel.broken = false
		rel.target.dead = false
		rel.target.hp = rel.target.max
		rel.target.data["impervious"] = true
		if is_instance_valid(rel.core_mesh):
			rel.core_mesh.material_override = look.mats[&"glow_amber"]
		if is_instance_valid(rel.shield_mesh):
			rel.shield_mesh.visible = true
		if is_instance_valid(rel.light):
			rel.light.light_energy = 1.5
	var exit_bay: SrUnits.Bay = bays.get("exit")
	if exit_bay != null:
		exit_bay.stay = false
	register_targets()


func reset_sector2() -> void:
	kiln_cleared = false
	furnace_active = false
	furnace_phase = 0.0
	for pad in pads:
		if pad.mode == "triggered":
			pad.timer = 0.0
			pad.active = false
			pad.reveal = 0.0
			pad.solid.set_off(true)
			pad.mat.set_shader_parameter(&"reveal", 0.0)
	var boss_bay: SrUnits.Bay = bays.get("kiln_boss")
	if boss_bay != null:
		boss_bay.stay = false
	register_targets()


func broken_relays() -> int:
	var n := 0
	for rel in relays:
		if rel.broken:
			n += 1
	return n


func cleanup_targets() -> void:
	if Game.combat == null:
		return
	for rel in relays:
		Game.combat.targets.erase(rel.target)
	for tc in crystals:
		Game.combat.targets.erase(tc.target)


func tick(dt: float, P: Player) -> void:
	_toast_cd = maxf(0.0, _toast_cd - dt)
	_sweep_hit_cd = maxf(0.0, _sweep_hit_cd - dt)
	_furnace_hit_cd = maxf(0.0, _furnace_hit_cd - dt)

	# 1. Hard-Light Pads: smooth rail-to-center materialization wipe + gauge bar + warning shake
	for pad in pads:
		var want_on := true
		var warn := false
		var frac := 1.0
		if pad.mode == "cycling":
			var u := fposmod(Game.time / pad.period + pad.phase, 1.0)
			var on_end := 5.2 / 6.4
			var warn_start := 3.9 / 6.4
			if u >= on_end:
				want_on = false
				frac = 0.04
			elif u >= warn_start:
				warn = true
				frac = clampf(1.0 - (u / on_end), 0.06, 1.0)
			else:
				frac = clampf(1.0 - (u / on_end), 0.15, 1.0)
		elif pad.mode == "triggered":
			if pad.timer > 0.0:
				pad.timer = maxf(0.0, pad.timer - dt)
				want_on = pad.timer > 0.0
				warn = want_on and pad.timer < 2.2
				frac = clampf(pad.timer / maxf(0.1, pad.max_timer), 0.05, 1.0)
			else:
				want_on = false
				frac = 0.04

		pad.active = want_on
		var wipe_rate := dt / (0.36 if want_on else 0.24)
		pad.reveal = move_toward(pad.reveal, 1.0 if want_on else 0.0, wipe_rate)
		pad.solid.set_off(pad.reveal < 0.48)
		pad.mat.set_shader_parameter(&"reveal", pad.reveal)
		pad.mat.set_shader_parameter(&"charge", 1.0 if pad.reveal > 0.1 else 0.45)
		pad.mat.set_shader_parameter(&"warn", 1.0 if warn else 0.0)

		if want_on != pad.was_active and P != null and pad.center.distance_to(Vector3(P.x, P.y, P.z)) < 28.0:
			audio.cue(SrAudio.SND_POWERUP, pad.center, 0.30, 24.0, 1.35 if want_on else 0.65)
			if Game.fx != null:
				Game.fx.sparks(pad.center, 10, 4.5, null, 0xff8a1e)
		if warn and not pad.was_warn and P != null and pad.center.distance_to(Vector3(P.x, P.y, P.z)) < 26.0:
			audio.cue(SrAudio.SND_POWERUP, pad.center, 0.25, 24.0, 0.55)
		pad.was_active = want_on
		pad.was_warn = warn

		if pad.gauge_l != null and pad.gauge_r != null:
			pad.gauge_l.scale.z = frac
			pad.gauge_r.scale.z = frac
			var blink := 0.5 + 0.5 * sin(Game.time * 24.0)
			pad.gauge_mat.albedo_color = Color(1.6, 0.22 + 0.5 * blink, 0.06) if warn else (Color(1.4, 0.58, 0.12) if want_on else Color(0.35, 0.12, 0.04))

	# 2. Kinetic Launch Pads: rising holographic chevron rings & snappy Player slingshot
	for lp in launch_pads:
		lp.cd = maxf(0.0, lp.cd - dt)
		for k in lp.rings.size():
			var cy := fposmod(Game.time * 1.45 + float(k) / 3.0, 1.0)
			lp.rings[k].position.y = lp.pos.y + 0.25 + cy * 1.55
			var s := 1.0 - cy * 0.28
			lp.rings[k].scale = Vector3(s, 1.0, s)
		if P != null and not P.dead and lp.cd <= 0.0:
			var dxz := Vector2(P.x - lp.pos.x, P.z - lp.pos.z).length()
			if dxz < lp.radius and P.y >= lp.pos.y - 0.35 and P.y <= lp.pos.y + 0.95:
				lp.cd = 0.55
				P.vy = lp.vel.y
				if absf(lp.vel.x) > 0.1 or absf(lp.vel.z) > 0.1:
					P.vx = lp.vel.x
					P.vz = lp.vel.z
					var hspd := Vector2(lp.vel.x, lp.vel.z).length()
					if hspd > 6.5:
						P.long_j = true
						P.long_spd = hspd
					P.wall_lock = lp.lock_t
				P.grounded = false
				P.air_jump = true
				P.jumping = false
				P.wall_run = null
				P.wall_slide = null
				P.flip = 0.0
				P.flip_type = &"front"
				P.flip_len = 0.58
				audio.cue(SrAudio.SND_POWERUP, lp.pos, 0.78, 32.0, 1.38)
				if Game.fx != null:
					Game.fx.sparks(lp.pos + Vector3(0.0, 0.4, 0.0), 18, 8.0, null, 0xff8a1e)
					Game.fx.shake = maxf(Game.fx.shake, 0.35)

	# 3. Trigger Crystals (Zone 4 shoot-to-project bridge)
	for tc in crystals:
		tc.flash = maxf(0.0, tc.flash - dt * 3.5)
		tc.mesh.rotation.y += dt * 1.6
		tc.mesh.position.y = tc.pos.y + sin(Game.time * 2.2) * 0.12
		var lit := false
		for pad in tc.linked:
			if pad.timer > 0.0:
				lit = true
		tc.mat.albedo_color = Color(1.9, 1.1, 0.45) if tc.flash > 0.05 else (Color(0.45, 1.6, 1.1) if lit else Color(1.4, 0.56, 0.10))
		tc.light.light_color = Color(0.4, 1.0, 0.7) if lit else SrLook.AMBER
		tc.light.light_energy = 2.4 if lit else 1.5

	# 4. Cash Stashes spin + pickup
	for st in stashes:
		if st.collected:
			continue
		st.node.rotation.y += dt * 1.9
		st.node.position.y = st.pos.y + 0.95 + sin(Game.time * 2.6) * 0.14
		if P != null and not P.dead and Vector3(P.x, P.y + 0.8, P.z).distance_to(st.pos + Vector3(0.0, 0.9, 0.0)) < 2.2:
			st.collected = true
			st.node.visible = false
			Game.add_money(st.amount)
			if Game.hud != null:
				Game.hud.toast("%s  +$%d" % [st.label, st.amount], 2.0)
			if Game.fx != null:
				Game.fx.sparks(st.pos + Vector3(0.0, 1.0, 0.0), 16, 6.0, null, 0xff8a1e)
			audio.cue(SrAudio.SND_JACKPOT, st.pos, 0.75, 25.0)

	# 5. Central Pylon turbine rings + relay destruction + sweep beams
	for i in _pylon_rings.size():
		_pylon_rings[i].rotation.y += dt * (1.2 if i == 0 else -1.6)
		_pylon_rings[i].rotation.x = sin(Game.time * 0.9 + float(i)) * 0.08

	for rel in relays:
		if not rel.broken and rel.target.dead:
			rel.broken = true
			if Game.combat != null:
				Game.combat.targets.erase(rel.target)
			if is_instance_valid(rel.core_mesh):
				rel.core_mesh.material_override = look.mats[&"metal_dark"]
			if is_instance_valid(rel.light):
				rel.light.light_energy = 0.0
			if Game.fx != null:
				Game.fx.explosion(rel.pos, 4.2)
				Game.fx.sparks(rel.pos, 22, 9.0, null, 0xff8a1e)
				Game.fx.shake = maxf(Game.fx.shake, 0.85)
			audio.cue(SrAudio.SND_PURGE, rel.pos, 0.95, 55.0)
			if Game.hud != null:
				Game.hud.toast("COOLING RELAY DESTROYED (%d/3)" % broken_relays(), 1.6)

	if _sweep_active and _sweep_pivot != null:
		_sweep_ang = fposmod(_sweep_ang + dt * 0.56, TAU)
		_sweep_pivot.rotation.y = _sweep_ang
		if P != null and not P.dead and _sweep_hit_cd <= 0.0 and absf(P.y - 10.0) < 0.88:
			var pc := Vector2(P.x, P.z - 112.0)
			var dir := Vector2(sin(_sweep_ang), cos(_sweep_ang))
			var along := pc.dot(dir)
			var perp := absf(pc.x * dir.y - pc.y * dir.x)
			if absf(along) >= 2.8 and absf(along) <= 16.2 and perp < 0.62:
				_sweep_hit_cd = 1.0
				if Game.combat != null:
					Game.combat.hurt_player(P, 12.0, 0.0, 112.0, "laser")
				if Game.fx != null:
					Game.fx.sparks(Vector3(P.x, P.y + 0.7, P.z), 10, 5.5, null, 0xff8a1e)

	# 6. Zone 5 Central Molten Furnace grate periodic heat vent during Bastion boss fight
	if _furnace_mat != null and _furnace_light != null:
		if furnace_active:
			furnace_phase = fposmod(furnace_phase + dt, 10.0)
			var venting := furnace_phase >= 7.2
			var warning := furnace_phase >= 5.2 and furnace_phase < 7.2
			_furnace_mat.set_shader_parameter(&"warn", 1.0 if warning else 0.0)
			_furnace_mat.set_shader_parameter(&"hit_flash", 0.85 if venting else 0.0)
			_furnace_mat.set_shader_parameter(&"charge", 1.25 if venting else 0.72)
			_furnace_light.light_energy = 4.0 if venting else (2.4 if warning else 1.5)
			if venting and P != null and not P.dead and _furnace_hit_cd <= 0.0 and absf(P.x) < 5.4 and absf(P.z - 259.5) < 5.4 and absf(P.y - 12.0) < 1.0:
				_furnace_hit_cd = 0.8
				P.vy = 14.0
				P.grounded = false
				if Game.combat != null:
					Game.combat.hurt_player(P, 10.0, 0.0, 259.5, "fire")
				if Game.fx != null:
					Game.fx.sparks(Vector3(P.x, 12.4, P.z), 14, 7.0, null, 0xff8a1e)
		else:
			_furnace_mat.set_shader_parameter(&"warn", 0.0)
			_furnace_mat.set_shader_parameter(&"hit_flash", 0.0)
			_furnace_mat.set_shader_parameter(&"charge", 0.65)
			_furnace_light.light_energy = 1.5
