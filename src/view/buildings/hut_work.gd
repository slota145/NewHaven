class_name HutWork
extends RefCounted
## What woodcutters do at a hut with a lean-to with the wood they have brought (Citizen.splits): one splits it on the block, the
## other saws it on the trestles; then they pick it up and lay it on the stack. The stack is what the hut really has.
## Everything follows from how many ticks are left until they go back to the forest. Places are in the building
## before turning, as in SawWork.

## Ticks before the end when they bend for the wood, go with it, are at the stack and have laid it down.
const GATHER := 12.5
const GO := 11.0
const THERE := 2.2
const DONE := 0.8
## The stack: its left end, the middle of its depth, how high it lies, and one wood in it.
const STACK_X := 2.62
const STACK_Z := -1.5
const STACK_Y := 0.09
const UNIT_X := 0.42
const UNIT_Y := 0.29
const WIDE := 5
const MOST := 25
## Where they work (the def's stations), the way out of the yard past its corner, and where the split wood falls.
const STANDS: Array[Vector2] = [Vector2(-0.35, 1.3), Vector2(1.3, 1.35)]
const LOOKS: Array[float] = [270.0, 180.0]
const HEAPS: Array[Vector2] = [Vector2(0.3, 1.45), Vector2(1.95, 1.5)]
const STEP := 0.7
const SPLITS := 3.0
const SAWS := 5.0
const CARRIES := 15.0
const BENDS := 21.0

enum Part { WORK, GATHER, GO, PUT, DONE }


static func part(left: float) -> Part:
	return Part.WORK if left > GATHER else Part.GATHER if left > GO else Part.GO if left > THERE else Part.PUT if left > DONE else Part.DONE


## The place of a wood in the stack, counted from the floor.
static func unit(i: int) -> Transform3D:
	var n := mini(i, MOST - 1)
	@warning_ignore("integer_division")
	return Transform3D(Basis.IDENTITY, Vector3(STACK_X + (n % WIDE + 0.5) * UNIT_X, BuildingModels.FLOOR_Y + STACK_Y + n / WIDE * UNIT_Y, STACK_Z + 0.02 * (n * 7 % 3 - 1)))


static func way(station: int, slot: int) -> Array[Vector2]:
	var out: Array[Vector2] = [STANDS[station]]
	if station == 0:
		out.append_array([Vector2(0.25, 2.1), Vector2(2.1, 2.1)] as Array[Vector2])
	out.append_array([Vector2(2.2, 0.8), Vector2(2.8, 0.2), Vector2(clampf(unit(slot).origin.x, 2.75, 4.4), STACK_Z + 0.88)] as Array[Vector2])
	return out


## Where somebody is: x, z and the direction (degrees), as in BuildingDef.work_spots.
static func place(station: int, left: float, slot: int) -> Vector3:
	var now := part(left)
	var stand := STANDS[station]
	if now == Part.WORK:
		return Vector3(stand.x, stand.y, LOOKS[station])
	if now == Part.GATHER:
		return Vector3(stand.x, stand.y, _towards(HEAPS[station] - stand))
	var points := way(station, slot)
	if now != Part.GO:
		return Vector3(points[-1].x, points[-1].y, 180.0)
	var gone := _gone(points, left)
	for i: int in range(1, points.size()):
		var long := points[i - 1].distance_to(points[i])
		if gone <= long:
			var at := points[i - 1].lerp(points[i], gone / long)
			return Vector3(at.x, at.y, _towards(points[i] - points[i - 1]))
		gone -= long
	return Vector3(points[-1].x, points[-1].y, 180.0)


static func pose(station: int, left: float, slot: int, chop: float, beat: float) -> float:
	match part(left):
		Part.WORK:
			return SPLITS + chop if station == 0 else SAWS + beat
		Part.GATHER, Part.PUT:
			return BENDS + bend(left)
		Part.GO:
			return CARRIES + fposmod(_gone(way(station, slot), left) / STEP, 1.0) * 0.99
	return 0.0


## While they bend: 0.5 = upright, 0 = the hands are at their lowest (half way through).
static func bend(left: float) -> float:
	var t := (GATHER - left) / (GATHER - GO) if left > GO else (THERE - left) / (THERE - DONE)
	return minf(fposmod(0.5 + clampf(t, 0.0, 1.0), 1.0), 0.998)


## Whether the wood is in the hands.
static func held(left: float) -> bool:
	return left <= (GATHER + GO) * 0.5 and left > (THERE + DONE) * 0.5


## Whether it lies on the stack already.
static func laid(left: float) -> bool:
	return left <= (THERE + DONE) * 0.5


## The wood that waits at a station and what has been made of it; carried_in: they are still coming with it.
static func things(station: int, left: float, carried_in: bool) -> Array[Array]:
	var out: Array[Array] = []
	var y := BuildingModels.FLOOR_Y
	if left > GATHER and not carried_in:
		if station == 0:
			out.append([&"wood", Transform3D(Basis.IDENTITY, Vector3(-0.8, y + 0.18, 2.2))])
		else:
			var log_ := Vector3(1.22, 0.95, 0.85)
			out.append([&"mill_log", Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(0.66, 0.66, 1.2)), log_ - Vector3(0.6, 0, 0))])
			var deep := fposmod((GATHER - left) / 6.0, 1.0)
			out.append([&"mill_kerf", Transform3D(Basis.from_scale(Vector3(1.0, 0.02 + 0.33 * deep, 0.64)), log_ + Vector3(0.12, 0.183, 0))])
	if left <= GATHER + 6.0 and not held(left) and not laid(left):
		for i: int in clampi(ceili((GATHER + 6.0 - left) / 1.5), 0, 4):
			var at := Vector3(HEAPS[station].x + (i % 2 - 0.5) * 0.2, y + (0.15 if i > 1 else 0.0), HEAPS[station].y)
			out.append([&"billet", Transform3D(Basis(Vector3.UP, 0.25 * (i * 5 % 3 - 1)), at)])
	return out


## The stack without the wood that is still being worked on.
static func stack(wood: int, waiting: int) -> int:
	return clampi(wood - waiting, 0, MOST)


static func _gone(points: Array[Vector2], left: float) -> float:
	var all := 0.0
	for i: int in range(1, points.size()):
		all += points[i - 1].distance_to(points[i])
	return all * clampf((GO - left) / (GO - THERE), 0.0, 1.0)


static func _towards(d: Vector2) -> float:
	return rad_to_deg(atan2(d.x, d.y))
