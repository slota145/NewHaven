class_name ArmouryWork
extends RefCounted
## Who does what in the shed of the armourers, in seconds since they began: a blade at the grindstone, dents hammered out of a
## helmet, a helmet polished until one sees oneself in it, a shaft shaved for a spear, and cannonballs wiped and counted.
## Places are in the building before turning.

## Poses of citizen.gdshader.
const ANVIL := 162.0
const SCRAPE := 108.0
const MIRROR := 374.0
const WIPES := 326.0
const COUNTS := 218.0
const STROKE := 1.1
## Ten blows, then a look at it; how long a helmet is polished before the mirror; wiping and then counting.
const BLOWS := 10
const SHINE := 9.0
const WIPED := 7.0
const COUNTED := 13.0
const D := Garrison.Does


static func way(does: int, index: int) -> Array:
	var t := ArmouryModels.T
	var points: Array[Vector3] = [Vector3(2.4, t, 4.2)]
	var yaw := 0.0
	match does:
		D.GRIND:
			points.append_array([Vector3(1.75, t, 1.75), ArmouryModels.STUMP + Vector3(0.42, 0, -0.1), ArmouryModels.STUMP] as Array[Vector3])
		D.DENTS:
			points.append_array([Vector3(2.6, t, 0.5), Vector3(3.0, t, -0.5), Vector3(ArmouryModels.ANVIL.x, t, ArmouryModels.ANVIL.z - 0.8)] as Array[Vector3])
		D.MIRROR:
			var z := 2.55 - 1.45 * index
			points.append_array([Vector3(-0.75, t, 3.65), Vector3(-0.85, t, z), Vector3(-1.4, t, z)] as Array[Vector3])
			yaw = PI * 0.5
		D.SHAFT:
			points.append_array([Vector3(-1.5, t, 4.32), Vector3(-2.4, t, 4.3), Vector3(-2.35, t, 1.4), Vector3(-3.6, t, ArmouryModels.SHAFT_HIGH.z - 0.42)] as Array[Vector3])
		D.BALLS:
			points.append_array([Vector3(1.7, t, 1.75), Vector3(1.5, t, 0.3), ArmouryModels.BALLS + Vector3(0.86, 0, 0.05)] as Array[Vector3])
			yaw = -PI * 0.5
	return [points, yaw]


## [the pose, the height of the seat or -1].
static func look(does: int, index: int, t: float) -> Array:
	match does:
		D.GRIND:
			return [SawWork.sharpening_pose(t), ArmouryModels.T + 0.38]
		D.DENTS:
			var u := fposmod(t, STROKE * (BLOWS + 2))
			return [ANVIL + fposmod(u / STROKE, 1.0) * 0.998 if u < STROKE * BLOWS else Idling.HIPS + (u - STROKE * BLOWS) / (STROKE * 2.0) * 0.998, -1.0]
		D.MIRROR:
			return [MIRROR + fposmod(t / SHINE + index * 0.45, 1.0) * 0.998, ArmouryModels.SEAT]
		D.SHAFT:
			return [SCRAPE + fposmod(t / 1.35, 1.0) * 0.998, -1.0]
	var u := fposmod(t, COUNTED)
	return [WIPES + fposmod(u / 1.3, 1.0) * 0.998 if u < WIPED else COUNTS + (u - WIPED) / (COUNTED - WIPED) * 0.998, -1.0]


## What lies there and moves: [what, where]. since: seconds somebody has been at each place, or -1.
static func things(since: Dictionary[int, float], time: float, ready: int) -> Array[Array]:
	var out: Array[Array] = []
	for i: int in mini(ready, ArmouryModels.MOST):
		out.append([&"rack_spear", ArmouryModels.spear(i)])
		out.append([&"rack_helmet", ArmouryModels.helmet(i)])
	# the grindstone: the one of the sawmill, with a sword
	var grind: float = since[D.GRIND]
	var shift := ArmouryModels.STONE - SawmillModels.STONE
	for one: Array in SawWork.stone(grind >= 0.0, maxf(grind, 0.0)):
		var at: Transform3D = one[1]
		out.append([&"ground_sword" if one[0] == &"mill_blade" else one[0], Transform3D(at.basis, at.origin + shift)])
	if grind >= 0.0 and not SawWork.sharpens(grind):
		out.append([&"ground_sword", Transform3D(Basis.IDENTITY, ArmouryModels.STUMP + Vector3(0, -CitizensView.SITTING + 0.38, 0)) * SawWork.looked_at(SawWork.sharpening_pose(grind))])
	_helmet(out, since[D.DENTS])
	_shaft(out, since[D.SHAFT])
	return out


static func _helmet(out: Array[Array], t: float) -> void:
	if t < 0.0:
		return
	var u := fposmod(t, STROKE * (BLOWS + 2))
	var n := floori(u / STROKE)
	var hit := fposmod(u / STROKE, 1.0) - 0.7
	var on := n < BLOWS and hit >= 0.0
	# turned a little before every blow, and it jumps
	var up := 0.05 * sin(clampf(hit / 0.2, 0.0, 1.0) * PI) if on else 0.0
	out.append([&"rack_helmet", Transform3D(Basis(Vector3.UP, n * 0.5) * Basis(Vector3.BACK, 0.25 * (1 if n % 2 else -1)), ArmouryModels.ANVIL + Vector3(0, 0.02 + up, 0))])
	if not on:
		return
	for i: int in 7:
		var a := i * 2.4 + n
		var far := (0.25 + 0.12 * (i % 4)) * hit * 7.0
		var at := ArmouryModels.ANVIL + Vector3(cos(a) * far, 0.16 + hit * (2.4 + 0.5 * (i % 3)) - 12.0 * hit * hit, sin(a) * far)
		out.append([&"spark", Transform3D(Basis.from_scale(Vector3.ONE * maxf(1.0 - hit * 3.3, 0.02)), at)])


## Bark, and behind the knife clean wood; the longer somebody works, the more curls lie there.
static func _shaft(out: Array[Array], t: float) -> void:
	var a := ArmouryModels.SHAFT_HIGH + Vector3(0, 0.07, -0.1)
	var b := ArmouryModels.SHAFT_LOW + Vector3(0, 0.07, 0.35)
	var along := (b - a).normalized()
	var turn := Basis(Vector3.RIGHT, along.cross(Vector3.LEFT).normalized(), along)
	var done := clampf(maxf(t, 0.0) / 12.0, 0.02, 0.98) if t >= 0.0 else 0.02
	var long := a.distance_to(b)
	out.append([&"shaved_shaft", Transform3D(turn * Basis.from_scale(Vector3(1, 1, long * done)), a)])
	out.append([&"raw_shaft", Transform3D(turn * Basis.from_scale(Vector3(1, 1, long * (1.0 - done))), a.lerp(b, done))])
	if t < 0.0:
		return
	for i: int in mini(floori(t / STROKE), 14):
		var d := Vector3((YardParts.dice(i, 3) - 0.5) * 0.9, 0.0, YardParts.dice(i, 8) * 1.2)
		out.append([&"curl", Transform3D(Basis(Vector3.UP, i * 1.9), Vector3(ArmouryModels.SHAFT_HIGH.x, ArmouryModels.T + 0.01, ArmouryModels.SHAFT_HIGH.z + 0.1) + d)])
	# and one is just coming off
	var u := fposmod(t / 1.35, 1.0)
	if u > 0.3 and u < 0.9:
		out.append([&"curl", Transform3D(Basis(Vector3.BACK, u * 9.0), a.lerp(b, 0.35) + Vector3(0.12, 0.25 * sin((u - 0.3) / 0.6 * PI) + 0.05, 0))])


## The gull takes the pile for a nest, in some hours of the day, as long as nobody comes to count.
static func broods(id: int, tick: int, night: bool) -> bool:
	@warning_ignore("integer_division")
	return not night and absi(hash(Vector2i(id, tick / 90))) % 3 == 0
