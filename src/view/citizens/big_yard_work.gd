class_name BigYardWork
extends RefCounted
## What the people of the big shipyard do (assets/concepts/people/big_shipyard_poses_v01.jpg): two on the scaffolds along
## the hull, one walking in the wheel of the crane, a smith between the hearth and the anvil, two with the long saw.
## Places as in ShipWork.

const ROUNDS := 3
## Radians the wheel turns while the load goes all the way up.
const TURNS := 11.0


## built: ShipOrder.built(); boards: how far from the middle the scaffolds are; dry: how far down the slip one can stand
## (BigYardModels.dry_to).
static func job(spot: int, built: float, boards := 4.0, dry := 5.0) -> ShipWork.Job:
	var stage := clampi(floori(built), 0, ShipOrder.STAGES - 1)
	var part := built - stage
	match spot % 6:
		0:
			return _hull(stage, part, -1, 0.0, boards, dry)
		1:
			return walker(part)
		2:
			return _smith(part)
		3:
			return ShipWork._job(Vector2(BigYardModels.PIT.x - 0.72, BigYardModels.PIT.z), 90.0, &"saw")
		4:
			return ShipWork._job(Vector2(BigYardModels.PIT.x + 0.72, BigYardModels.PIT.z), 270.0, &"saw_end")
	return _hull(stage, part, 1, 5.0, boards, dry)


## Along the scaffold, a new place every now and then: walks there and works.
static func _hull(stage: int, part: float, side: int, offset: float, boards: float, dry: float) -> ShipWork.Job:
	var rounds := 10
	var turn := mini(floori(part * rounds), rounds - 1)
	var t := part * rounds - turn
	var place := func(i: int) -> float: return 5.4 - fposmod(i * 3.7 + stage * 1.3 + offset, 14.0)
	var here: float = place.call(turn)
	var before: float = place.call(turn - 1) if turn else here
	var level := 1 if stage >= 4 and (stage + turn / 5 + (1 if side > 0 else 0)) % 2 == 0 else 0
	var x := boards * side
	var j: ShipWork.Job
	if stage == 0:
		# the keel, from the slipway itself
		here = dry - fposmod(turn * 2.3 + offset, dry + 8.0)
		j = ShipWork._job(Vector2(1.35 * side, here), -90.0 * side, &"hammer")
		return j
	if t < 0.22 and absf(here - before) > 0.1:
		var z := lerpf(before, here, t / 0.22)
		j = ShipWork._job(Vector2(x, z), 0.0 if here > before else 180.0, &"walk", absf(z - before), 1.0)
	else:
		j = ShipWork._job(Vector2(x, here), -90.0 * side, ShipWork._hull_work(stage, turn % 4), 0.0, 1.0)
	j.level = level
	return j


## In the wheel, uphill as long as the rope is drawn in, backwards while it is let out.
static func walker(part: float) -> ShipWork.Job:
	var t := lift_of(part)
	var moves := absf(rope(t + 0.004) - rope(t - 0.004)) > 0.0005
	var j := ShipWork._job(Vector2(BigYardModels.WHEEL.x, BigYardModels.WHEEL.z), 0.0, &"walk" if moves else &"stand", rope(t) * TURNS * BigYardModels.WHEEL_RADIUS)
	j.up = BigYardModels.WHEEL.y - BigYardModels.WHEEL_RADIUS + 0.08
	return j


static func _smith(part: float) -> ShipWork.Job:
	var t := fposmod(part * 9.0, 1.0)
	var fire := Vector2(BigYardModels.HEARTH.x, BigYardModels.HEARTH.z - 1.65)
	var anvil := Vector2(BigYardModels.ANVIL.x + 0.95, BigYardModels.ANVIL.z)
	var way: Array[Vector2] = [fire, Vector2(BigYardModels.HEARTH.x, -11.6), anvil]
	if t < 0.3:
		return ShipWork._job(fire, 180.0, &"stir")
	if t < 0.38:
		return ShipWork._walk(way, (t - 0.3) / 0.08, &"walk", 0.0, false)
	if t < 0.92:
		return ShipWork._job(anvil, 270.0, &"anvil")
	way.reverse()
	return ShipWork._walk(way, (t - 0.92) / 0.08, &"walk", 0.0, false)


static func lift_of(part: float) -> float:
	return fposmod(part * ROUNDS, 1.0)


## How high the hook is: 0 = at the timber on the ground, 1 = all the way up.
static func rope(t: float) -> float:
	var into := 0.42
	if t < 0.36:
		return smoothstep(0.07, 0.34, t)
	if t < 0.74:
		return 1.0 - into * (smoothstep(0.5, 0.6, t) - smoothstep(0.65, 0.73, t))
	return 1.0 - smoothstep(0.88, 0.99, t)


## Where the arm points (radians, 0 = the water): from the timber over to the ship and back.
static func arm(t: float) -> float:
	var over := smoothstep(0.32, 0.52, t) - smoothstep(0.7, 0.9, t)
	return lerpf(from_crane(BigYardModels.PICK), from_crane(Vector3(0.0, 0.0, -3.4)), over)


static func from_crane(at: Vector3) -> float:
	return atan2(at.x - BigYardModels.CRANE.x, at.z - BigYardModels.CRANE.z)


## A ship that gets its guns looks to the people like the planking and the tarring of a new one.
static func like(o: ShipOrder, built: float) -> float:
	if not o.refits():
		return built
	var stage := mini(floori(built), o.stages() - 1)
	return (5.0 if stage == o.stages() - 1 else 3.0) + minf(built - stage, 0.999)


## Radians the capstan has gone round for a ship on the ropes.
const PER_METRE := 0.85

static func turned(b: Building, boat: Boat, time: float) -> float:
	return (BigShipOnStocks.far_out(b, boat, boat.start_tick()) - BigShipOnStocks.far_out(b, boat, time)) * PER_METRE


## A ship is hauled up: four go round the capstan, two watch the bow come and wave it in.
static func haul(spot: int, round_: float, moves: bool) -> ShipWork.Job:
	if spot % 6 >= 4:
		return launch(4 if spot % 6 == 4 else 0, 99.0) if not moves else ShipWork._job(Vector2(-5.7, 5.5 if spot % 6 == 4 else -1.0), 55.0, &"wave")
	var a := round_ + (spot % 6) * PI * 0.5
	# behind the end of a bar, along the circle
	var at := Vector2(BigYardModels.CAPSTAN.x, BigYardModels.CAPSTAN.z) + Vector2(cos(a), sin(a)) * 1.1 - Vector2(-sin(a), cos(a)) * 0.5
	return ShipWork._job(at, rad_to_deg(atan2(-sin(a), cos(a))), &"capstan" if moves else &"stand", round_ * 1.1)


static func launch(spot: int, minutes: float) -> ShipWork.Job:
	var places: Array[Vector2] = [Vector2(-5.7, 2.0), Vector2(5.8, -9.0), Vector2(5.9, 4.0), Vector2(5.9, 9.5), Vector2(-5.7, 7.5), Vector2(-5.7, -3.0)]
	var at := places[spot % 6]
	var inwards := 90.0 if at.x < 0.0 else 270.0
	if minutes > 14.0:
		return ShipWork._job(at, inwards, &"stand")
	if minutes > 0.0 and spot % 2:
		return ShipWork._job(at, inwards, &"sledge")
	return ShipWork._job(at, 25.0 * signf(-at.x), &"wave")
