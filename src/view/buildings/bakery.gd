class_name Bakery
extends RefCounted
## A baker's round, by the progress of the bakery's cycle: kneading, shaping six loaves, into the oven with the long
## shovel, waiting, out again golden, and onto the table. Places are in the building before turning (the door to +z).

const KNEAD := 0.3
const SHAPE := 0.44
const LOAD := 0.5
const IN := 0.6
const BAKED := 0.78
const OUT := 0.88
const DOWN := 0.95
const TABLE := 1.056
const TABLE_AT := Vector3(-1.3, 0, -0.68)
const OVEN_AT := Vector3(-0.32, 0, -1.55)
const LEAN_AT := Vector3(0.35, 0.25, -2.75)
## The baker while the governor works here.
const WATCHES := Vector3(-0.3, -2.45, -65)
## The bakery the governor works in, how far they reach into the oven with the shovel (0..1; below 0 = it leans in the corner), and
## where something half done waits (BakerWork). View only.
static var lent := 0
static var peel := -1.0
static var cold := 0


static func at_oven(p: float) -> bool:
	return p >= LOAD and p < DOWN


## Where the baker stands: x, z and the direction (degrees), as in BuildingDef.work_spots.
static func place(b: Building, def: BuildingDef, _job: int) -> Vector3:
	if b.id == lent:
		return WATCHES
	if at_oven(ProductionSystem.smooth_progress(b, def, 0.0)) and b.status == ProductionSystem.Status.WORKING:
		return Vector3(OVEN_AT.x, OVEN_AT.z, 90)
	return Vector3(TABLE_AT.x, TABLE_AT.z, 180)


## How far the shovel is pushed forwards, 0..1.
static func reach(p: float) -> float:
	if p < IN:
		return smoothstep(LOAD + 0.03, LOAD + 0.065, p) * (1.0 - smoothstep(IN - 0.03, IN, p))
	return smoothstep(BAKED, BAKED + 0.035, p) * (1.0 - smoothstep(OUT - 0.045, OUT - 0.01, p))


static func pose(b: Building, def: BuildingDef, alpha: float, beat: float) -> float:
	if b.id == lent:
		return 0.0
	var p := ProductionSystem.smooth_progress(b, def, alpha)
	if p < KNEAD:
		return 26.0 + beat
	if p < LOAD or p >= DOWN:
		return 9.0 + beat
	return 28.0 + 0.9 * reach(p)


## Where the hands on the shovel are, from the baker's feet (pose 28 of citizen.gdshader).
static func hands(r: float) -> Vector3:
	const HIP := 0.65
	var arm := 0.45 + 0.75 * r
	var fore := arm + 0.95 - 0.65 * r
	var bend := 0.05 + 0.25 * r
	var y := 1.1 - 0.26 * cos(arm) - 0.25 * cos(fore) - HIP
	var z := (0.26 * sin(arm) + 0.25 * sin(fore)) * cos(0.5) + 0.03
	return Vector3(0, HIP + y * cos(bend) - z * sin(bend), y * sin(bend) + z * cos(bend))


## How far the governor stands back from where the baker would.
static func back(r: float) -> float:
	return 0.24 + 0.3 * (1.0 - r)


## The shovel in the hands of somebody at the oven who stands so far back.
static func shovel_at(back: float, r: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI * 0.5), OVEN_AT + Vector3(-back, BuildingModels.FLOOR_Y + 0.02, 0)) * Transform3D(Basis(Vector3.RIGHT, 0.04), hands(r))


## What to draw now: [name of CitizenMeshes.load_of, place in the building].
static func things(b: Building, def: BuildingDef, alpha: float, baker: bool, time: float) -> Array[Array]:
	var out: Array[Array] = []
	if b.id == lent:
		# the table is free for the governor
		out.append([&"shovel", shovel_at(back(peel), peel) if peel >= 0.0 else Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.2), LEAN_AT + Vector3(0, 0.18, 0))])
		return out
	var p := ProductionSystem.smooth_progress(b, def, alpha)
	var busy := baker and b.status == ProductionSystem.Status.WORKING
	# finished bread that waits to be fetched, at the back of the table
	var raw := &"gingerbread_raw" if b.recipe == 2 else &"cake_raw" if b.second else &"loaf_raw"
	var done := &"gingerbread_heart" if b.recipe == 2 else &"cake" if b.second else &"loaf"
	var ready := mini(b.output.get(&"bread", 0), 12)
	for i: int in ready:
		@warning_ignore("integer_division")
		out.append([&"loaf", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-2.02 + (i % 6) * 0.24, TABLE - 0.006 + (i / 6) * 0.1, -1.76))])
	for i: int in mini(b.output.get(&"pancakes", 0), 24):
		# stacks of six beside it
		@warning_ignore("integer_division")
		out.append([&"cake", Transform3D(Basis.IDENTITY, Vector3(-1.95 + (i / 6) * 0.23 + 0.006 * (i % 3), TABLE + (i % 6) * 0.028, -1.5 if ready > 0 else -1.7))])
	for i: int in mini(b.output.get(&"gingerbread", 0), 12):
		# hearts leaning in a row at the wall
		@warning_ignore("integer_division")
		out.append([&"gingerbread_heart", Transform3D(Basis(Vector3.UP, 0.15 * (i % 3 - 1)), Vector3(-1.0 + (i % 4) * 0.2, TABLE + (i / 4) * 0.034, -1.78))])
	if b.cycle_active:
		if p < KNEAD:
			var s := sin(time * 3.0) if busy else 0.0
			var push := Basis.from_scale(Vector3(1.0 - 0.1 * s, 1.0 - 0.22 * s, 1.0 + 0.24 * s))
			out.append([&"dough", Transform3D(push, Vector3(TABLE_AT.x, TABLE, -1.4 - 0.03 * s))])
		elif p < LOAD:
			# the dough gets smaller, one loaf after another lies beside it
			var made := (p - KNEAD) / (SHAPE - KNEAD) * 6.0
			if made < 6.0:
				out.append([&"dough", Transform3D(Basis.from_scale(Vector3.ONE * (1.0 - made / 7.0)), Vector3(TABLE_AT.x - 0.28, TABLE, -1.4))])
			for i: int in mini(ceili(made), 6):
				var size := clampf(made - i, 0.05, 1.0)
				@warning_ignore("integer_division")
				out.append([raw, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(TABLE_AT.x + 0.02 + (i % 2) * 0.26, TABLE, -1.56 + (i / 2) * 0.16))])
		elif p >= DOWN:
			for i: int in 6:
				@warning_ignore("integer_division")
				out.append([done, Transform3D(Basis.IDENTITY, Vector3(TABLE_AT.x + 0.02 + (i % 2) * 0.26, TABLE, -1.56 + (i / 2) * 0.16))])
	if busy and at_oven(p):
		var r := reach(p)
		var shovel := shovel_at(0.0, r)
		out.append([&"shovel", shovel])
		# loaves slide off inside, and lie on it again when it comes out
		var full := p < IN and r > 0.0 or p < LOAD + 0.04
		full = full and p < (LOAD + IN) * 0.5 + 0.01
		# on it, or on the floor of the oven
		var on := shovel if full or p > (BAKED + OUT) * 0.5 else shovel_at(0.0, 1.0)
		if full or p > LOAD + 0.04:
			for i: int in 6:
				@warning_ignore("integer_division")
				out.append([raw if p < (IN + BAKED) * 0.5 else done, on * Transform3D(Basis.IDENTITY, Vector3(-0.1 + (i % 2) * 0.205, 0.01, 0.86 + (i / 2) * 0.155))])
	else:
		# leans in the corner
		out.append([&"shovel", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.2), LEAN_AT + Vector3(0, 0.18, 0))])
	return out
