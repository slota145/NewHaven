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
