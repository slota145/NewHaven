class_name CastleEngine
extends RefCounted
## One gun or engine on a castle (EngineSystem keeps them): where it stands and looks, who works at it, what it shoots at, and
## its shots. Turned by hand in sixteenths of a full turn.

enum Kind { CANNON, BALLISTA, MANGONEL, TREBUCHET }
## WAITS for its goods, is being put together, is ready.
enum Phase { WAITS, BUILDS, READY }
enum Target { BARREL, RAFT, DUMMY }

const TURNS := 16
const NAMES: Array[String] = ["Działo", "Balista", "Mangonela", "Trebusz"]
## Room it takes on the stone (radius, m).
const ROOM: Array[float] = [1.1, 0.85, 1.6, 2.25]
## The shortest and the longest shot (m), and how far to a side it can be turned without carrying it (radians).
const NEAR: Array[float] = [24.0, 16.0, 20.0, 44.0]
const FAR: Array[float] = [92.0, 66.0, 60.0, 120.0]
const ASIDE: Array[float] = [0.5, 1.2, 0.45, 0.6]
const CREW: Array[int] = [2, 2, 3, 3]
## Ticks from shot to shot in a drill, and how long before the next round the shot goes.
const ROUND: Array[int] = [46, 28, 38, 60]
const AFTER := 12
const SHOTS := 4
## Ticks two people need to put it together.
const BUILD: Array[int] = [50, 80, 110, 170]
## Seconds the governor waits from shot to shot.
const RELOAD: Array[float] = [5.0, 3.0, 4.5, 7.0]
## How high above the floor a shot begins, how high it goes (share of its way), how fast it is (m/s).
const MOUTH: Array[float] = [0.95, 1.45, 3.3, 7.6]
const ARCH: Array[float] = [0.05, 0.06, 0.34, 0.42]
const PACE: Array[float] = [34.0, 30.0, 17.0, 20.0]
## Stones of one shot, how far apart they fall, and how near each has to fall (m).
const STONES: Array[int] = [1, 1, 5, 1]
const SPREAD: Array[float] = [0.0, 0.0, 2.6, 0.0]
const REACH: Array[float] = [2.0, 1.4, 1.5, 3.4]
## Targets are so big (m).
const SIZE: Array[float] = [0.6, 2.2, 0.6]
## Seconds of a tick at normal speed.
const SECOND := 0.29


class Work:
	extends RefCounted
	var drill := false
	## The player asked for it.
	var called := false
	var since := 0
	## By rank.
	var crew: Array[int] = []
	## The tick it began with everybody at their places, -1 = not yet.
	var start := -1
	## A gun without powder: they shout.
	var dry := false


class Shot:
	extends RefCounted
	var tick := 0
	var to := Vector2.ZERO
	var governor := false
	## It is no stone.
	var cheese := false
	var dry := false
	var landed := false


var id := 0
var kind := Kind.CANNON
## The middle, in quarter metres, and the height of its floor (cm).
var spot := Vector2i.ZERO
var floor_cm := 0
var turn := 0
var phase := Phase.WAITS
var built := 0
var drills := 0
var last_day := -1
## The day somebody cleaned and greased it last.
var tended := -1
## [x, z, Target, tick it was hit (-1 = it stands)].
var targets: Array[Array] = []
var work: Work
## The last ones only.
var shots: Array[Shot] = []
var count := 0
## Shots of the governor left in the keg that is open.
var charges := 0


func at() -> Vector2:
	return Vector2(spot) * 0.25


func height() -> float:
	return floor_cm / 100.0


## 0 = +z, as with ships and people.
func yaw() -> float:
	return turn * TAU / TURNS


func way() -> Vector2:
	return Vector2(sin(yaw()), cos(yaw()))


func title() -> String:
	return NAMES[kind]


func mouth() -> Vector3:
	return Vector3(at().x, height() + MOUTH[kind], at().y)


## Seconds in the air.
static func flight(p_kind: int, far: float) -> float:
	return (0.1 if p_kind < Kind.MANGONEL else 0.5) + far / PACE[p_kind]


func lands(s: Shot) -> int:
	return s.tick + maxi(1, ceili(flight(kind, at().distance_to(s.to)) / SECOND))


## Where the stones of a shot fall.
func falls(s: Shot) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i: int in STONES[kind]:
		out.append(s.to if i == 0 else s.to + Vector2.from_angle(i * 2.4 + s.tick) * SPREAD[kind] * (0.45 + 0.14 * i))
	return out


func stands(i: int) -> bool:
	return int(targets[i][3]) < 0


func target(i: int) -> Vector2:
	return Vector2(targets[i][0], targets[i][1])


## The targets a shot that falls there takes.
func under(s: Shot) -> Array[int]:
	var out: Array[int] = []
	for i: int in targets.size():
		if stands(i):
			for p: Vector2 in falls(s):
				if p.distance_to(target(i)) < REACH[kind] + SIZE[targets[i][2]]:
					out.append(i)
					break
	return out


## The bearing and the distance brought within what it can do: [direction, metres].
func within(direction: float, far: float) -> Vector2:
	return Vector2(yaw() + clampf(wrapf(direction - yaw(), -PI, PI), -ASIDE[kind], ASIDE[kind]), clampf(far, NEAR[kind], FAR[kind]))


func to_array() -> Array:
	var aims: Array = []
	for t: Array in targets:
		aims.append_array(t)
	var w: Array = []
	if work:
		w = [int(work.drill), int(work.called), work.since, work.crew.duplicate(), work.start, int(work.dry)]
	var flying: Array = []
	for s: Shot in shots:
		flying.append_array([s.tick, s.to.x, s.to.y, int(s.governor), int(s.cheese), int(s.dry), int(s.landed)])
	return [id, kind, spot.x, spot.y, floor_cm, turn, phase, built, drills, last_day, aims, w, flying, count, charges, tended]


static func from_array(a: Array) -> CastleEngine:
	var e := CastleEngine.new()
	e.id = int(a[0])
	e.kind = int(a[1]) as Kind
	e.spot = Vector2i(int(a[2]), int(a[3]))
	e.floor_cm = int(a[4])
	e.turn = int(a[5])
	e.phase = int(a[6]) as Phase
	e.built = int(a[7])
	e.drills = int(a[8])
	e.last_day = int(a[9])
	var aims: Array = a[10]
	for i: int in range(0, aims.size() - 3, 4):
		e.targets.append([float(aims[i]), float(aims[i + 1]), int(aims[i + 2]), int(aims[i + 3])])
	var w: Array = a[11]
	if w.size() > 5:
		e.work = Work.new()
		e.work.drill = int(w[0]) == 1
		e.work.called = int(w[1]) == 1
		e.work.since = int(w[2])
		for who: Variant in w[3] as Array:
			e.work.crew.append(int(who))
		e.work.start = int(w[4])
		e.work.dry = int(w[5]) == 1
	var flying: Array = a[12]
	for i: int in range(0, flying.size() - 6, 7):
		var s := Shot.new()
		s.tick = int(flying[i])
		s.to = Vector2(float(flying[i + 1]), float(flying[i + 2]))
		s.governor = int(flying[i + 3]) == 1
		s.cheese = int(flying[i + 4]) == 1
		s.dry = int(flying[i + 5]) == 1
		s.landed = int(flying[i + 6]) == 1
		e.shots.append(s)
	e.count = int(a[13])
	e.charges = int(a[14])
	e.tended = int(a[15]) if a.size() > 15 else -1
	return e
