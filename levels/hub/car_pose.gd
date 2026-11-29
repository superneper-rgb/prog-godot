class_name CarPose
extends RefCounted
## A townsperson at the wheel and getting out of a car (FOINT CITY's drivers, levels/hub/city_drivers.gd), baked into its species' bone texture as FolkSkin's pose clip.
## Rows 0..STEER-1: seated, hands on the wheel, steering full left to full right. Then EXIT rows of climbing out, in the person's own frame (+X its left, +Z its front):
## hands off the wheel, the outer hand to the door pillar and the inner one onto the seat, the legs lifted round and out over the sill, the push up and the step clear,
## ending exactly on the first idle frame (the walk takes over from there). The script carries the body: it turns it to face out of the door, slides it to the sill and out,
## lowers it to the road and lets it grow back from the cabin's scale to its own (see CityDrivers._exit_root). Poses are set by where the hands and feet go (ClubDance's solvers).
## (2026-11-22, user: the drivers were still the old JS folk-kit people, and got out by sliding sideways in a sitting pose.)

const STEER := 5                  # seat rows: steer -1, -0.5, 0, 0.5, 1
const EXIT := 36                  # getting-out rows
const ROWS := STEER + EXIT
const EXIT_LEN := 1.7             # seconds the getting out takes at its own pace (a fright plays it faster: CityDrivers)

## The species that can drive: two legs, two free hands, a body that sits. Not the ones with no legs or arms, the tiny ones whose hands do not reach a wheel, the ones whose
## hands are meshed into their clothes (the biker's pockets, the demon's thigh), the sandwich-board man (the boards go through the wheel), the spider (four arms), the giants
## (stilts, the snakeneck's neck, the mechanic's arms) and SAMBO FENRIR's suit (one of a kind).
const DRIVERS := ["accountant", "binocular", "climber", "cook", "cyclops", "fin_exec", "gardener", "grocery_dad", "hotdog", "lounge_singer", "manta_goth", "manta_maid",
	"mob_boss", "noodle", "nurse", "tvbot", "twohead", "veg_granny", "walkman", "mop_fringe", "spiral_rain", "hole_chest"]

var species := ""
var hip_sit := 0.5                # seated: hips above the feet's floor (m, its own size)
var top := 1.0                    # head top above the seated hips
var wheel_at := Vector3.ZERO      # seated, steering straight: the middle of its hands, from the hips
var _ready := false
var _base_pos: Array[Vector3] = []
var _base_rot: Array[Quaternion] = []
var _hip := -1
var _hip0 := Vector3.ZERO
var _thigh_y := 0.0               # the hip joints below the hips bone
var _thigh := 0.4
var _shin := 0.4
var _ankle := 0.1
var _feet: Array[Transform3D] = []
var _knees: Array[Vector3] = []
var _hands: Array[Vector3] = []
var _reach := 0.5
var _shw := 0.2                   # half the shoulders' width


func _init(sid: String) -> void:
	species = sid


static func can_drive(sid: String) -> bool:
	return DRIVERS.has(sid)


static func _ss(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


## the row for a seated driver steering s (-1..1), and for a getting out u of the way through (0..1)
static func seat_row(s: float) -> float:
	return (clampf(s, -1.0, 1.0) + 1.0) * 0.5 * float(STEER - 1)


static func exit_row(u: float) -> float:
	return float(STEER) + clampf(u, 0.0, 1.0) * float(EXIT - 1)


## FolkSkin's pose callable: the skeleton at its first idle frame, the row
func sample(sk: Skeleton3D, row: int) -> void:
	if not _ready:
		_prepare(sk)
	for i in _base_pos.size():
		sk.set_bone_pose_position(i, _base_pos[i])
		sk.set_bone_pose_rotation(i, _base_rot[i])
	if _hip < 0 or _feet.size() < 2:
		return
	if row < STEER:
		_pose(sk, float(row) / float(STEER - 1) * 2.0 - 1.0, -1.0)
	else:
		_pose(sk, 0.0, float(row - STEER) / float(EXIT - 1))


func _prepare(sk: Skeleton3D) -> void:
	_ready = true
	for i in sk.get_bone_count():
		_base_pos.append(sk.get_bone_pose_position(i))
		_base_rot.append(sk.get_bone_pose_rotation(i))
	_hip = sk.find_bone("hips")
	if _hip < 0 or sk.find_bone("foot.L") < 0 or sk.find_bone("hand.L") < 0:
		_hip = -1
		return
	_hip0 = sk.get_bone_global_pose(_hip).origin
	var th := sk.get_bone_global_pose(sk.find_bone("thigh.L")).origin
	var kn := sk.get_bone_global_pose(sk.find_bone("shin.L")).origin
	var an := sk.get_bone_global_pose(sk.find_bone("foot.L")).origin
	_thigh_y = _hip0.y - th.y
	_thigh = th.distance_to(kn)
	_shin = kn.distance_to(an)
	_ankle = an.y
	for side: String in ["L", "R"]:
		_feet.append(sk.get_bone_global_pose(sk.find_bone("foot." + side)))
		_knees.append(sk.get_bone_global_pose(sk.find_bone("shin." + side)).origin)
		_hands.append(sk.get_bone_global_pose(sk.find_bone("hand." + side)).origin)
	var ua := sk.get_bone_global_pose(sk.find_bone("upper_arm.L")).origin
	var fa := sk.get_bone_global_pose(sk.find_bone("forearm.L")).origin
	_reach = ua.distance_to(fa) + fa.distance_to(_hands[0])
	_shw = maxf(0.08, absf(ua.x))
	hip_sit = _ankle + _shin * 0.82 + _thigh_y
	var head := sk.find_bone("head")
	var hy := _hip0.y + 0.9
	if head >= 0:
		hy = sk.get_bone_global_pose(head).origin.y
	# (the head bone sits at the neck: the top of the head is about as far again above it as the neck is long, read off the species' own height in its file)
	var info: Dictionary = {}
	if FileAccess.file_exists(FolkSkin.meta_path(species)):
		info = JSON.parse_string(FileAccess.get_file_as_string(FolkSkin.meta_path(species)))
	top = maxf(float(info.get("height", hy + 0.25)), hy + 0.12) - _hip0.y


## one pose: steering s while seated (u < 0), or u of the way out
func _pose(sk: Skeleton3D, s: float, u: float) -> void:
	var out := u >= 0.0
	var a := _ss(0.0, 0.22, u) if out else 0.0        # hands off the wheel
	var b := _ss(0.12, 0.55, u) if out else 0.0       # legs round and out over the sill
	var c := _ss(0.5, 0.86, u) if out else 0.0        # up off the seat
	var d := _ss(0.84, 1.0, u) if out else 0.0        # settled into the stand
	# hips: down onto the seat, up as he stands
	var hy := lerpf(hip_sit, _hip0.y, c)
	var hp := sk.get_bone_parent(_hip)
	var hframe := sk.get_bone_global_pose(hp).basis if hp >= 0 else Basis.IDENTITY
	sk.set_bone_pose_position(_hip, sk.get_bone_pose_position(_hip) + hframe.inverse() * Vector3(0.0, hy - _hip0.y, 0.0))
	# the back: leaning on the seat back, forward as he pushes up, the head kept level
	var lean := lerpf(-0.14, 0.0, b) + 0.42 * sin(PI * c)
	ClubDance.turn(sk, "hips", Vector3(lerpf(-0.18, 0.0, c), 0.0, 0.0))
	ClubDance.turn(sk, "spine", Vector3(lean * 0.5 + lerpf(0.18, 0.0, c) * 0.5, 0.0, 0.0))
	ClubDance.turn(sk, "chest", Vector3(lean * 0.5 + lerpf(0.18, 0.0, c) * 0.5, 0.0, 0.0))
	ClubDance.turn(sk, "neck", Vector3(-lean * 0.35, 0.0, 0.0))
	ClubDance.turn(sk, "head", Vector3(-lean * 0.3 + 0.08 * (1.0 - c), 0.0, 0.0))
	# legs: feet forward in the footwell, lifted round and planted close in, then under him
	var z_seat := _thigh * 0.95 + _shin * 0.32
	var z_plant := _thigh * 0.5
	for j in 2:
		var side := "L" if j == 0 else "R"
		var sgn := 1.0 if j == 0 else -1.0
		var f0: Transform3D = _feet[j]
		var x := f0.origin.x
		var lift := 0.16 * sin(PI * b) * (1.0 if j == 0 else 0.85)      # (the outer foot leads)
		var z := lerpf(lerpf(z_seat, z_plant, b), f0.origin.z, c)
		var y := lerpf(_ankle, f0.origin.y, c) + lift
		var tgt := Transform3D(Basis(Vector3.RIGHT, -lift * 0.8 + 0.12 * (1.0 - c)) * f0.basis, Vector3(x + sgn * 0.02 * (1.0 - c), y, z))
		var kn: Vector3 = _knees[j]
		ClubDance.plant(sk, side, tgt, Vector3(kn.x + sgn * 0.04, kn.y + 0.15, kn.z + 1.0))
	# arms: on the wheel, then the outer (left, door side) hand to the pillar and the inner one to the seat, then down by the sides
	var shl := sk.get_bone_global_pose(sk.find_bone("upper_arm.L")).origin
	var shr := sk.get_bone_global_pose(sk.find_bone("upper_arm.R")).origin
	var mid := (shl + shr) * 0.5
	var C := mid + Vector3(0.0, -0.3 * _reach, 0.68 * _reach)
	var rw := clampf(_shw * 0.95, 0.1, 0.24)
	var V := Vector3(0.0, cos(0.45), -sin(0.45))
	var hip_now := sk.get_bone_global_pose(_hip).origin
	if not out and absf(s) < 0.01:
		wheel_at = C - hip_now
	for j in 2:
		var side := "L" if j == 0 else "R"
		var sgn := 1.0 if j == 0 else -1.0
		var sh := shl if j == 0 else shr
		var phi := (0.4 if j == 0 else PI - 0.4) - 0.9 * s
		var on_wheel := C + rw * (Vector3(cos(phi), 0.0, 0.0) + V * sin(phi))
		var brace := sh + Vector3(0.5 * _reach, 0.12 * _reach, 0.3 * _reach) if j == 0 else hip_now + Vector3(-(_shw + 0.1), 0.06, -0.04)
		var down: Vector3 = _hands[j] + Vector3(0.0, hy - _hip0.y, 0.0)
		var tgt := on_wheel.lerp(brace, a).lerp(down, _ss(0.45, 0.95, c))
		var pole := sh + Vector3(sgn * 0.6 * _reach, -0.5 * _reach, -0.45 * _reach)
		ClubDance.two_bone(sk, sk.find_bone("upper_arm." + side), sk.find_bone("forearm." + side), sk.find_bone("hand." + side), tgt, pole)
	# the last rows ease every bone onto the first idle frame, so the walk picks him up where the clip leaves him
	if d > 0.0:
		for i in _base_pos.size():
			sk.set_bone_pose_position(i, sk.get_bone_pose_position(i).lerp(_base_pos[i], d))
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(_base_rot[i], d))
