class_name FwhMachinePress
extends RefCounted
## FOINT WAREHOUSE, the Machine Hall: one press's stroke as a function of time (0 up .. 1 down on the belt), shared by its collider, its lamp and its sound.

const T := 3.0


static func phase(t: float) -> float:
	return fposmod(t / T, 1.0)


## Up and clear for over half of it, a slam, a breath, the rise.
static func down(t: float) -> float:
	var u := phase(t)
	if u < 0.55:
		return 0.0
	if u < 0.61:
		return pow((u - 0.55) / 0.06, 2.0)
	if u < 0.7:
		return 1.0
	return 1.0 - smoothstep(0.0, 1.0, (u - 0.7) / 0.3)
