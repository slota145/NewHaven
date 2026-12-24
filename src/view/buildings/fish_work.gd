class_name FishWork
extends RefCounted
## What fishers do at a hut with a deck with the fish they have brought (Citizen.splits): they gut it at a table, carry
## it to the deck in a basket and hang it up, one after another. On the racks hangs what the hut really has.
## The others mend the net. Everything follows from how many ticks are left until they go back to the water.
## Places are in the building before turning, as in HutWork.

## Ticks before the end when they go with the basket, are at the racks and have hung up everything.
const GO := 17.0
const THERE := 7.0
const DONE := 0.6
## Ticks to gut one fish.
const CUT := 2.4
## The racks (x), their two poles, and the fish on them from the front backwards.
const POLES: Array[float] = [3.72, 5.18]
const HIGH := 1.98
const LOW := 1.3
const AISLE := 4.45
const FRONT := 2.75
const GAP := 0.42
const MOST := 24
const TABLE := 1.0
## At the tables, and at the net when there is no fish to gut: x, z, direction.
const STANDS: Array[Vector3] = [Vector3(1.25, 1.85, 180), Vector3(2.3, 1.85, 180), Vector3(1.4, 2.82, 0), Vector3(2.35, 2.82, 0)]
const NET: Array[Vector3] = [Vector3(-2.0, 3.35, 180), Vector3(-0.6, 3.35, 180), Vector3(-2.0, 2.0, 0), Vector3(-0.6, 2.0, 0)]
const STEP := 0.7
const WALKS := 15.0
const MENDS := 9.0
const HANGS := 66.0


## A place on the racks: the top of the string by which a fish hangs.
static func slot(i: int) -> Transform3D:
	var n := clampi(i, 0, MOST - 1)
	@warning_ignore("integer_division")
	var side := n % 4 / 2
	return Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.2 * (n * 5 % 3 - 1)), Vector3(POLES[side], LOW if n % 2 else HIGH, _row(n)))


static func _row(n: int) -> float:
	@warning_ignore("integer_division")
	return FRONT - mini(n, MOST - 1) / 4 * GAP


static func kind(i: int) -> StringName:
	return &"dry_red" if i * 7 % 5 == 0 else &"dry_fish"


## How many fish hang on the racks without those somebody is still busy with.
static func hanging(fish: int, waiting: int) -> int:
	return clampi(fish - waiting, 0, MOST)


## How many of the n fish somebody has hung up so far, with the part of the next one (1.4 = one, and on with the second).
static func hung(left: float, n: int) -> float:
	return clampf((THERE - left) / (THERE - DONE), 0.0, 1.0) * n


static func carries(left: float) -> bool:
	return left <= GO and left > THERE


static func way(station: int, first: int) -> Array[Vector2]:
	var from := STANDS[station % STANDS.size()]
	var out: Array[Vector2] = [Vector2(from.x, from.y)]
	if station % STANDS.size() != 1:
		out.append(Vector2(from.x + 0.3, 2.34))
	out.append_array([Vector2(3.15, 2.34), Vector2(3.15, 3.45), Vector2(AISLE, 3.45), Vector2(AISLE, _row(first))] as Array[Vector2])
	return out


## Where somebody is with n fish of which the first gets the place `first`: x, z and the direction (degrees).
static func place(station: int, left: float, first: int, n: int) -> Vector3:
	if left > GO:
		return STANDS[station % STANDS.size()]
	if left <= THERE:
		var now := hung(left, n)
		var i := first + clampi(floori(now), 0, maxi(n - 1, 0))
		var z := lerpf(_row(maxi(i - 1, first)), _row(i), smoothstep(0.0, 0.3, fposmod(now, 1.0)))
		if now >= n:
			z = _row(i)
		return Vector3(AISLE, z, 90.0 if mini(i, MOST - 1) % 4 >= 2 else 270.0)
	var points := way(station, first)
	var gone := _gone(points, left)
	for i: int in range(1, points.size()):
		var long := points[i - 1].distance_to(points[i])
		if gone <= long:
			var at := points[i - 1].lerp(points[i], gone / long)
			var d := points[i] - points[i - 1]
			return Vector3(at.x, at.y, rad_to_deg(atan2(d.x, d.y)))
		gone -= long
	return Vector3(points[-1].x, points[-1].y, 180.0)


static func pose(station: int, left: float, first: int, n: int, beat: float) -> float:
	if left > GO:
		return MENDS + beat
	if left > THERE:
		return WALKS + fposmod(_gone(way(station, first), left) / STEP, 1.0) * 0.99
	return HANGS + fposmod(hung(left, n), 1.0) * 0.99 if left > DONE else 0.0


## How many of the n fish are gutted and lie in the basket.
static func gutted(left: float, n: int) -> int:
	return clampi(n - ceili((left - GO - 0.6) / CUT), 0, n)


## The basket with what is in it, while it stands: [place, number of fish]; empty while it is carried.
static func basket(station: int, left: float, first: int, n: int) -> Array:
	if left > GO:
		return [_at_table(station, 0.0, 0.9) * Transform3D(Basis.IDENTITY, Vector3(0, 0.16, 0)), gutted(left, n)]
	if left <= THERE:
		var now := hung(left, n)
		var rest := n - floori(now) - (1 if fposmod(now, 1.0) > 0.3 else 0)
		return [Transform3D(Basis(Vector3.UP, 0.3), Vector3(AISLE, BuildingModels.FLOOR_Y + 0.17, _row(first) + 0.55)), maxi(rest, 0)]
	return []


## Fish on the table before they are gutted, and those that are hung up or on their way from the basket: [name, place].
static func fish(station: int, left: float, first: int, n: int) -> Array[Array]:
	var out: Array[Array] = []
	if left > GO:
		for i: int in n - gutted(left, n):
			# the last one of the row lies under the knife
			var at := _at_table(station, 0.0, 0.58) if i == 0 else _at_table(station, 0.36, 0.55 + 0.13 * (i - 1))
			out.append([&"fish_red" if kind(first + n - 1 - i) == &"dry_red" else &"fish_grey", at])
	elif left <= THERE:
		var now := hung(left, n)
		for i: int in mini(ceili(now), n):
			var to := slot(first + i)
			var part := now - i
			if part < 0.3:
				continue
			var from: Transform3D = basket(station, left, first, n)[0]
			var t := smoothstep(0.3, 0.8, part)
			to.origin = (from.origin + Vector3(0, 0.55, 0)).lerp(to.origin, t) + (Vector3(AISLE, 1.5, to.origin.z) - to.origin) * 0.5 * sin(t * PI)
			out.append([kind(first + i), to])
	return out


## A place on the table in front of somebody: to the side and away from them.
static func _at_table(station: int, side: float, away: float) -> Transform3D:
	var s := STANDS[station % STANDS.size()]
	var turn := Basis(Vector3.UP, deg_to_rad(s.z))
	return Transform3D(turn, Vector3(s.x, TABLE, s.y) + turn * Vector3(side, 0, away))


static func _gone(points: Array[Vector2], left: float) -> float:
	var all := 0.0
	for i: int in range(1, points.size()):
		all += points[i - 1].distance_to(points[i])
	return all * clampf((GO - left) / (GO - THERE), 0.0, 1.0)
