class_name ShipWork
extends RefCounted
## What the shipwrights do, by the progress of the ship: two carry planks on their shoulders from the stack to the hull and
## fix them, the third works along the other side, the fourth squares beams, boils tar or turns the crane's winch, which lifts
## timber for the hull. Places are in the yard before turning: x, z in metres.

## Rounds with a new plank in each stage.
const ROUNDS := 4
const STEP := 1.5
## Hull work from the ground (keel) or from the boards (the rest).
enum On { FLOOR, BOARDS }


class Job:
	extends RefCounted
	## x and z, and how high above the yard's floor there (or on the boards).
	var at := Vector2.ZERO
	var boards := 0.0
	var look := 0.0
	## hammer, caulk, tar, adze, winch, plank (carried), walk, take, stand, sledge
	var does := &"stand"
	var step := 0.0
	## In the big yard: which floor of the scaffold, and how high above the ground.
	var level := 0
	var up := 0.0


static func _job(at: Vector2, look: float, does: StringName, step := 0.0, boards := 0.0) -> Job:
	var j := Job.new()
	j.at = at
	j.look = look
	j.does = does
	j.step = step
	j.boards = boards
	return j


## built: ShipOrder.built(); seconds only move the hands.
static func job(spot: int, built: float) -> Job:
	var stage := clampi(floori(built), 0, ShipOrder.STAGES - 1)
	var part := built - stage
	match spot % 4:
		0, 1:
			return _carrier(spot % 4, stage, part)
		2:
			return _side(stage, part)
	return _fourth(stage, part)


## Along the hull something is fixed at a new place every round, from the stern to the bow.
static func _place(stage: int, turn: int, offset: float) -> float:
	return 1.75 - fposmod(turn * 1.9 + stage * 0.7 + offset, 5.3)


static func _hull_work(stage: int, turn: int) -> StringName:
	if stage == 4 and turn % 2 == 1:
		return &"caulk"
	return &"tar" if stage == 5 and turn < 2 else &"hammer"


static func _carrier(spot: int, stage: int, part: float) -> Job:
	var turn := mini(floori(part * ROUNDS), ROUNDS - 1)
	var t := part * ROUNDS - turn
	var z := _place(stage, turn, 0.0)
	var boards := 1.0 if stage > 0 else 0.0
	var own := Vector2(2.45 if stage > 0 else 1.35, z + (0.95 if spot == 0 else -0.95))
	var out := Vector2(3.35, own.y)
	var stack := Vector2(3.65, 1.9 + (0.95 if spot == 0 else -0.95))
	var before := Vector2(2.45 if stage > 0 else 1.35, _place(stage, turn - 1, 0.0) + (0.95 if spot == 0 else -0.95)) if turn > 0 else own
	if t < 0.12:
		return _walk([before, Vector2(3.35, before.y), Vector2(3.35, stack.y), stack], t / 0.12, &"walk", boards, true)
	if t < 0.15:
		return _job(stack, 90.0, &"take")
	if t < 0.29:
		return _walk([stack, Vector2(3.35, stack.y), out, own], (t - 0.15) / 0.14, &"plank", boards, false)
	return _job(own, 270.0, _hull_work(stage, turn), 0.0, boards)


## Along a way of straight pieces; onto the boards at its end, or down from them at its start.
static func _walk(points: Array[Vector2], k: float, does: StringName, boards: float, down: bool) -> Job:
	var all := 0.0
	for i: int in points.size() - 1:
		all += points[i].distance_to(points[i + 1])
	var gone := k * all
	var left := gone
	for i: int in points.size() - 1:
		var long := points[i].distance_to(points[i + 1])
		if left <= long or i == points.size() - 2:
			var at := points[i].lerp(points[i + 1], clampf(left / maxf(long, 0.01), 0.0, 1.0))
			var way := points[i + 1] - points[i]
			if way.length() < 0.05:
				way = Vector2.LEFT
			var end := 1.0 - smoothstep(0.0, 0.7, absf(at.x - (points[0] if down else points[points.size() - 1]).x))
			return _job(at, rad_to_deg(atan2(way.x, way.y)), does, gone, boards * end)
		left -= long
	return _job(points[0], 0.0, &"stand")


static func _side(stage: int, part: float) -> Job:
	var turn := mini(floori(part * ROUNDS * 1.5), ROUNDS * 2 - 1)
	var boards := 1.0 if stage > 0 else 0.0
	return _job(Vector2(-2.45 if stage > 0 else -1.35, _place(stage, turn, 2.3)), 90.0, _hull_work(stage, turn + 1), 0.0, boards)


## Whether the crane works in this stage: it lifts ribs, planks and the mast.
static func lifts(stage: int) -> bool:
	return stage in [1, 3, 4, 6]


static func _fourth(stage: int, part: float) -> Job:
	if lifts(stage):
		# beside the winch behind the arm, wherever that has turned
		var a := arm(part)
		var back := Vector2(-sin(a), -cos(a))
		var at := Vector2(ShipyardModels.CRANE.x, ShipyardModels.CRANE.z) + back * 1.35
		return _job(at, rad_to_deg(a), &"winch")
	if stage == 5:
		# to the cauldron for tar and back
		return _job(Vector2(ShipyardModels.FURNACE.x - 0.15, ShipyardModels.FURNACE.z + 1.15), 180.0, &"stir")
	return _job(Vector2(ShipyardModels.BEAM.x, ShipyardModels.BEAM.z + 0.75 - 1.3 * part), 180.0, &"adze")


## Where the crane's arm points: 0 = towards the water.
static func arm(part: float) -> float:
	var t := lift_of(part)
	var over := smoothstep(0.22, 0.45, t) - smoothstep(0.68, 0.92, t)
	return lerpf(from_crane(ShipyardModels.PICK).x, from_crane(Vector3(-1.2, 0, 0.2)).x, over)


## 0..1 of one lift.
static func lift_of(part: float) -> float:
	return fposmod(part * ROUNDS * 0.5, 1.0)


static func from_crane(at: Vector3) -> Vector2:
	var d := Vector2(at.x - ShipyardModels.CRANE.x, at.z - ShipyardModels.CRANE.z)
	return Vector2(atan2(d.x, d.y), d.length())


## A ship is hauled up: two on each side of where its bow will be, on two ropes (ShipOnStocks draws them).
const PULLERS: Array[Vector2] = [Vector2(2.55, -5.3), Vector2(2.75, -6.35), Vector2(-2.55, -5.3), Vector2(-2.75, -6.35)]

static func haul(spot: int, moves: bool) -> Job:
	var at := PULLERS[spot % 4]
	return _job(at, -8.0 * signf(at.x), &"haul_rope" if moves else &"stand")


## At the launch: some knock out the last props, then all of them wave.
static func launch(spot: int, minutes: float) -> Job:
	var places: Array[Vector2] = [Vector2(2.75, -3.4), Vector2(3.2, 2.2), Vector2(-2.75, -3.4), Vector2(-3.2, 2.2)]
	var at := places[spot % 4]
	if minutes > 14.0:
		return _job(at, 0.0, &"stand" if minutes > 40.0 and spot % 2 else &"rest")
	if minutes > 0.0 and spot % 4 < 4:
		return _job(at, 270.0 if at.x > 0 else 90.0, &"sledge")
	return _job(at + Vector2(signf(at.x) * 0.4, 0), 40.0 * signf(-at.x), &"wave")
