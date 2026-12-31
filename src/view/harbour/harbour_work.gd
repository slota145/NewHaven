class_name HarbourWork
extends RefCounted
## How the small jobs of the harbour look (HarbourChores): the seats at the frames for nets and sails, the pole of the lamplighter,
## and the crews who scrub their decks in the morning. The scrubbing is only to be seen, the ships do not need it.

## Poses of citizen.gdshader.
const LIGHT := 208.0
const MOP := 210.0
const LAST := 212.0
## Height of the stools at the frames, and where they are on them.
const STOOL := 0.42
const SEATS: Array[Vector2] = [Vector2(-0.82, 0.66), Vector2(0.82, 0.66)]
## Somebody gets from the cell to the seat in so many ticks.
const STEP := 3.0
## The decks are scrubbed between these minutes of the day.
const SCRUB_FROM := 7 * 60
const SCRUB_TO := 10 * 60 + 30
## Seconds of one stroke, and where the suds are from somebody's feet (m).
const STROKE := 1.7
const SUDS := 0.95
const FOAM := Color("#eef6f4", 0.0)


## The frame in the world.
static func frame(sim: Simulation, spot: Vector4i) -> Transform3D:
	var size := Vector2(3, 2) if spot.w % 2 == 0 else Vector2(2, 3)
	return Transform3D(Basis(Vector3.UP, spot.w * PI * 0.5), Vector3(spot.x + size.x * 0.5, sim.roads.height_m(spot.x, spot.y), spot.y + size.y * 0.5))


## Somebody on the stool, looking at the work; what the stool lifts is up to those who draw people.
static func seat(sim: Simulation, spot: Vector4i, number: int) -> Transform3D:
	var at := SEATS[clampi(number, 0, SEATS.size() - 1)]
	return frame(sim, spot) * Transform3D(Basis(Vector3.UP, PI), Vector3(at.x, STOOL, at.y))


## Draws the thread through; now and then there is a story to tell.
static func mending(seconds: float, number: int) -> float:
	if fposmod(seconds + number * 23.0, 46.0) < 7.0:
		return TavernWork.STORY + fposmod(seconds / 3.5, 1.0) * 0.998
	return LeatherWork.THREAD + fposmod(seconds / 1.9 + number * 0.4, 1.0) * 0.998


## Up to the lamp with the pole and down again; share: how much of the time at the lantern has passed.
static func lighting(share: float) -> float:
	return LIGHT + clampf(share, 0.0, 1.0) * 0.998


static func scrubs(sim: Simulation, ship: int) -> bool:
	var minute := sim.calendar.minute_of_day(sim.tick) - ship % 4 * 10
	return minute >= SCRUB_FROM and minute < SCRUB_TO and sim.chores.outdoors()


## Where somebody scrubs who stands there otherwise: they turn slowly from side to side over their piece of deck.
static func scrubber(at: Vector3, number: int, seconds: float) -> Transform3D:
	var way := _way(at, number)
	return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + 0.45 * sin(seconds * 0.22 + number * 2.0)), at)


## Towards the middle of the ship; the first one, at the helm, across it, because the deck ends before them.
static func _way(at: Vector3, number: int) -> Vector3:
	if number == 0:
		return Vector3.LEFT if at.x > 0.0 else Vector3.RIGHT
	return Vector3.FORWARD if at.z > 0.0 else Vector3.BACK


static func mopping(number: int, seconds: float) -> float:
	return MOP + fposmod(seconds / STROKE + number * 0.37, 1.0) * 0.998


## Water and suds before each of them, and the bucket.
static func suds(places: Array[Vector3]) -> ArrayMesh:
	var m := MeshBuilder.new()
	for i: int in places.size():
		var way := _way(places[i], i)
		var side := Vector3(-signf(places[i].x) if places[i].x != 0.0 else 1.0, 0, 0) if i else Vector3.BACK * 0.7
		PortMeshes._bucket(m, places[i] + side * 0.5 + way * 0.12)
		var spot := places[i] + way * SUDS
		m.box(spot + Vector3(-0.42, 0.0, -0.26), spot + Vector3(0.42, 0.012, 0.26), Color("#8a7a66", 0.0))
		for k: int in 9:
			var h := absi(hash(Vector2i(i, k)))
			var at := spot + Vector3((h % 100) / 125.0 - 0.4, 0.0, ((h >> 7) % 100) / 210.0 - 0.24)
			var r := 0.03 + (h >> 14 & 7) * 0.008
			m.box(at - Vector3(r, 0, r), at + Vector3(r, 0.02 + r * 0.7, r), FOAM)
	return m.build()


## A mallet against what is in front (citizen.gdshader).
const NAILING := 40.0


# --- a hull that is mended (HullMending) -----------------------------------------------------------------------

## The stage hangs so far from the planks, and its people stand so far below the hole (m).
const OFF := 0.42
const BELOW := 1.05


## A board on two ropes, one metre of rope, and a new plank; the stage looks along +z, at the hull.
static func stage_thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"stage":
			m.box(Vector3(-1.25, -0.07, -0.2), Vector3(1.25, 0.0, 0.2), Color("#a9743f", 0.0), true)
			for x: float in [-1.12, 1.12]:
				m.box(Vector3(x - 0.05, -0.12, -0.26), Vector3(x + 0.05, -0.07, 0.26), Color("#6b4527", 0.0), true)
			m.box(Vector3(-0.1, 0.0, -0.17), Vector3(0.12, 0.2, 0.03), Color("#8a5a30", 0.0), true)
			m.box(Vector3(-0.07, 0.2, -0.14), Vector3(0.09, 0.21, 0.0), Color("#5d6268", 0.0))
		&"stage_rope":
			m.box(Vector3(-0.022, 0, -0.022), Vector3(0.022, 1, 0.022), Color("#c9ad78", 0.0))
		&"stage_plank":
			m.box(Vector3(-0.72, -0.1, -0.03), Vector3(0.72, 0.1, 0.03), Color("#d3a468", 0.0), true)
			for x: float in [-0.62, 0.62]:
				m.box(Vector3(x - 0.02, -0.02, 0.03), Vector3(x + 0.02, 0.02, 0.045), Color("#5d6268", 0.0))


## The widest the hull is there, from the feet of a person on the stage to their head.
static func _wide(look: ShipLook, z: float, from: float) -> float:
	var out := 0.0
	for i: int in 8:
		for dz: float in [-1.1, 0.0, 1.1]:
			out = maxf(out, look.side(from + i * 0.26, z + dz))
	return out


static func rail(look: ShipLook, z: float) -> float:
	return (look as HullLook).top(z) + 0.1 if look is HullLook else 3.0


## Where the stage hangs, in the ship's space.
static func stage_at(look: ShipLook, side: int, hole: Vector3) -> Transform3D:
	var y := maxf(hole.y - BELOW, 0.25)
	return Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3(side * (_wide(look, hole.x, y) + OFF), y, hole.x))


## One of three planks over a hole, in the ship's space.
static func plank_at(look: ShipLook, side: int, hole: Vector3, i: int) -> Transform3D:
	var y := hole.y + (i - 1) * 0.24
	return Transform3D(Basis(Vector3.UP, side * PI * 0.5) * Basis(Vector3.BACK, [0.03, -0.05, 0.02][i]),
		Vector3(side * (maxf(look.side(y, hole.x), look.side(hole.y, hole.x)) + 0.03), y, hole.x + [0.08, -0.1, 0.03][i]))


## The height of the quay beside that part of the ship (INF = the stage hangs over water).
static func quay_beside(sim: Simulation, boat: Boat, hull: Transform3D, side: int, z: float) -> float:
	var out := Vector3(boat.out.x, 0, boat.out.y)
	if (hull.basis.x * side).dot(out) > -0.5:
		return INF
	var at := hull * Vector3(side * (sim.fleet.half_width(boat) + 0.85), 0, z)
	var cell := Vector2i(floori(at.x), floori(at.z))
	if not sim.region.in_bounds(cell.x, cell.y) or not sim.roads.has_deck(sim.region.index(cell.x, cell.y)):
		return INF
	return sim.roads.height_m(cell.x, cell.y)


## On the deck, one at each side, pulling the top of the main mast up.
static func haul_place(look: ShipLook, i: int) -> Transform3D:
	# close beside it: before and behind it there are hatches
	var z := (look.mast_breaks.y + look.mast_breaks.z) * 0.5
	var x := -1.05 if i else 1.05
	return Transform3D(Basis(Vector3.UP, atan2(-x, 0.0)), Vector3(x, (look as HullLook).deck(z) if look is HullLook else 2.0, z))


# --- tar on a hull (HullTarring) ------------------------------------------------------------------------------

## Metres along the quay painted from one place, and the part of it spent on the step to the next.
const TAR_STEP := 1.1
const TAR_WALK := 0.16


## At the edge of the quay beside a ship, so far from the middle of it towards one end (number: which); looks at the hull.
static func tar_place(sim: Simulation, boat: Boat, number: int, along: float, back := 0.3) -> Transform3D:
	var out := Vector2(boat.out)
	var way := Vector2(absf(out.y), absf(out.x)) * (1.0 if number else -1.0)
	var from := Vector2(boat.place.x, boat.place.y) / 100.0 - out * (sim.fleet.half_width(boat) + back)
	var size := sim.region.size
	var at := from + way * 0.7
	var cell := sim.region.index(clampi(floori(at.x), 0, size - 1), clampi(floori(at.y), 0, size - 1))
	# as far as the quay goes
	for i: int in floori(along / 0.5) + 1:
		var next := from + way * (0.7 + minf((i + 1) * 0.5, along))
		var there := Vector2i(floori(next.x), floori(next.y))
		if not sim.region.in_bounds(there.x, there.y) or not sim.roads.has_deck(sim.region.index(there.x, there.y)):
			break
		at = next
		cell = sim.region.index(there.x, there.y)
	@warning_ignore("integer_division")
	return Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), Vector3(at.x, sim.roads.height_m(cell % size, cell / size), at.y))


## Where somebody tars when so much is done (0..1), the pose, and where the bucket stands. ticks: how long all of it takes.
static func tarring(sim: Simulation, boat: Boat, number: int, done: float, _ticks: int, seconds: float) -> Array:
	var long := sim.fleet.def_of(boat.kind).half_long * 0.85
	var steps := ceili(long / TAR_STEP)
	var k := clampf(done, 0.0, 0.9999) * steps
	var i := floori(k)
	var share := k - i
	var here := tar_place(sim, boat, number, i * TAR_STEP)
	var bucket := tar_place(sim, boat, number, i * TAR_STEP + 0.45, 0.5)
	if i and share < TAR_WALK:
		var before := tar_place(sim, boat, number, (i - 1) * TAR_STEP)
		var way := here.origin - before.origin
		if way.length() > 0.2:
			return [Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), before.origin.lerp(here.origin, share / TAR_WALK)), 1.0 + fposmod(share / TAR_WALK * 1.4, 1.0) * 0.998, bucket]
	return [here, MOP + fposmod(seconds / STROKE + number * 0.41, 1.0) * 0.998, bucket]


## Barrels that wait on the quay beside the ship, in two rows.
static func tar_barrel(sim: Simulation, boat: Boat, i: int) -> Transform3D:
	# not around a lantern or anything else that stands there
	var aside := 0.2
	while aside < 5.0:
		var free := true
		for k: int in 4:
			var at := tar_place(sim, boat, 1, aside + 0.5 * k, 1.6).origin
			free = free and not sim.harbour.layout.blocked.has(sim.region.index(floori(at.x), floori(at.z)))
		if free:
			break
		aside += 0.5
	@warning_ignore("integer_division")
	return tar_place(sim, boat, 1, aside + 0.5 * (i / 2), 1.35 + 0.5 * (i % 2))
