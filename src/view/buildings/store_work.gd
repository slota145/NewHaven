class_name StoreWork
extends RefCounted
## What porters do in the open sheds of a storehouse (StoreWings) while there is nothing to carry: each something else,
## with the goods that really lie there. One round of the work takes one SLOT, so everything is back in its place when they
## change. And the cat of the storehouse, on its planks. Places are in the building before turning, as in GranaryWork.

## Ticks before a porter does something else.
const SLOT := 90
## INSIDE: nothing to do in the sheds, so they are in the building.
enum Job { PLANKS, STONE, CRATE, PET, INSIDE }
const LEFT_X := -4.12
const RIGHT_X := 4.78
## Parts of a round: takes it, walks over with it, puts it down, has a rest; then all of it back.
const TAKE := 0.07
const WALK := 0.2
const PUT := 0.27
## Ticks the cat stays somewhere, and metres it walks in a tick.
const STAY := 170
const CAT_PACE := 0.35
const CAT_Z := StoreWings.PLANKS_Z
const CAT_X := StoreWings.PLANKS_X
## Where it goes from the planks: the sunny edge of the foundation, and the end of the passage.
const WALKS: Array[Vector3] = [Vector3(-4.9, 0.27, 7.22), Vector3(-4.05, 0.29, 6.72)]


## Something a porter moves: what, from where to where.
class Move:
	extends RefCounted
	var good: StringName
	var from: Transform3D
	var to: Transform3D


## What the porter of this turn (their number in the building) does.
static func job(b: Building, turn: int, tick: int, stock: Dictionary[StringName, int]) -> Job:
	@warning_ignore("integer_division")
	var now := (tick / SLOT + turn + b.id) % 4 as Job
	match now:
		Job.PLANKS, Job.CRATE:
			return now if move(now, stock) else Job.INSIDE
		Job.STONE:
			return now if stock.get(&"stone", 0) > 0 else Job.INSIDE
	var high := cat_bed(stock).y
	return now if high > 0.6 and high < 1.2 and cat_at_home(b, tick) else Job.INSIDE


## Planks go from the second stack to the third, a crate to the free place beside it (null = nothing to move).
static func move(what: Job, stock: Dictionary[StringName, int]) -> Move:
	var m := Move.new()
	if what == Job.PLANKS:
		var n := StoreWings.bundles(stock, &"planks", StoreWings.BUNDLE, StoreWings.PLANKS_MOST)
		if n < 2:
			return null
		m.good = &"planks"
		@warning_ignore("integer_division")
		var second := (n + 1) / 3
		@warning_ignore("integer_division")
		m.from = StoreWings.planks(1 + (second - 1) * 3)
		@warning_ignore("integer_division")
		m.to = StoreWings.planks(2 + n / 3 * 3)
		return m
	for k: int in StoreWings.RACK.size():
		if StoreWings.bundles(stock, StoreWings.RACK[k], StoreWings.CRATE, 2) == 1:
			m.good = StoreWings.RACK[k]
			m.from = StoreWings.on_rack(k * 2)
			m.to = StoreWings.on_rack(k * 2 + 1)
			return m
	return null


## How far the round is, 0..1.
static func part(tick_time: float) -> float:
	return fposmod(tick_time, SLOT) / SLOT


## [how far on the way from the first place to the second, how much of it is in the hands (0 = lies there), walks].
static func round_at(t: float) -> Vector3:
	var back := t >= 0.5
	var u := t - 0.5 if back else t
	var way := smoothstep(TAKE, WALK, u)
	var held := smoothstep(0.0, TAKE, u) * (1.0 - smoothstep(WALK, PUT, u))
	return Vector3(1.0 - way if back else way, held, 1.0 if u > TAKE and u < WALK else 0.0)


## Where a porter stands: x, z and the direction (degrees), as in BuildingDef.work_spots.
static func place(what: Job, time: float, stock: Dictionary[StringName, int]) -> Vector3:
	match what:
		Job.STONE:
			return Vector3(-4.3, 1.1, -90.0)
		Job.PET:
			return Vector3(LEFT_X, CAT_Z, -90.0)
	var m := move(what, stock)
	var z := lerpf(m.from.origin.z, m.to.origin.z, round_at(part(time)).x)
	return Vector3(LEFT_X, z, -90.0) if what == Job.PLANKS else Vector3(RIGHT_X, z, 90.0)


## Pose of citizen.gdshader; 0 = stands about.
static func pose(what: Job, time: float, seconds: float, stock: Dictionary[StringName, int]) -> float:
	match what:
		Job.STONE:
			return 84.0 + fmod(seconds / 6.0, 1.0) * 0.998
		Job.PET:
			return GranaryWork.PET + fmod(seconds / 3.4, 1.0) * 0.998
	var r := round_at(part(time))
	if r.z > 0.0:
		var m := move(what, stock)
		return 15.0 + fmod(absf(m.to.origin.z - m.from.origin.z) * r.x / 0.7, 1.0) * 0.99
	return 15.0 if r.y > 0.05 else 0.0


# --- the cat -----------------------------------------------------------------------------------------------

## On top of the first stack of planks, or on the floor where it would be.
static func cat_bed(stock: Dictionary[StringName, int]) -> Vector3:
	var n := StoreWings.bundles(stock, &"planks", StoreWings.BUNDLE, StoreWings.PLANKS_MOST)
	return Vector3(CAT_X, StoreWings.planks(n - 1 - (n - 1) % 3).origin.y + 0.14 if n else StoreWings.FLOOR + 0.01, CAT_Z)


## It lies on its planks now and is not about to leave.
static func cat_at_home(b: Building, tick: float) -> bool:
	return floori((tick + b.id * 37.0) / STAY) % 2 == 0 and STAY - fposmod(tick + b.id * 37.0, STAY) > 14.0


## [name of CitizenMeshes.load_of, place]. petted: somebody strokes it, and it wakes up for that now and then.
static func cat(b: Building, time: float, seconds: float, petted: bool, stock: Dictionary[StringName, int]) -> Array:
	var coat := (b.id + 1) % 3
	var bed := cat_bed(stock)
	var now := time + b.id * 37.0
	var n := floori(now / STAY)
	var away := WALKS[posmod(floori(n * 0.5), WALKS.size())]
	var home := n % 2 == 0
	var here := bed if home else away
	var next := away if home else bed
	var takes := here.distance_to(next) / CAT_PACE
	var left := STAY - fposmod(now, STAY)
	if left < takes:
		var t := 1.0 - left / takes
		var at := here.lerp(next, t)
		# jumps down at the start, up at the end
		at.y = lerpf(here.y, next.y, smoothstep(0.0, 0.3, t) if home else smoothstep(0.7, 1.0, t))
		var way := next - here
		var step := &"cat_walk_a_" if fmod(t * takes * 1.2, 1.0) < 0.5 else &"cat_walk_b_"
		return [StringName(String(step) + str(coat)), Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), at)]
	if home:
		return GranaryWork.resting(bed, 90.0 if petted else 20.0, not petted and n % 4 == 0 or petted and floori(seconds / 9.0) % 2 == 1, coat, seconds)
	return GranaryWork.resting(away, 15.0, n % 4 == 3, coat, seconds)
