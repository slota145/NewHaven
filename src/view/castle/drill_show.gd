class_name DrillShow
extends RefCounted
## How the drill looks (GuardDrill), by the seconds since it began: turn, turn, about, march there and back, salute. One of them
## hears something else every time, notices it a little too late, and runs after the others.

const SECOND := 0.29
const LONG := (GuardDrill.DRILL.y - GuardDrill.DRILL.x) * SECOND
const RUNS := 278.0
const WAVES := 17.0
const SORRY := 201.0
const MARCHED := 1.2
const STEP := 1.1
const SNAP := 0.34
## [seconds, which way they face: 0 = whoever leads, a quarter = along the row].
const TURNS: Array[Vector2] = [Vector2(2.6, 0.25), Vector2(4.4, 0.0), Vector2(5.6, -0.25), Vector2(7.2, 0.0), Vector2(8.2, 0.5), Vector2(9.8, 1.0), Vector2(10.9, 1.25), Vector2(14.6, 1.75), Vector2(18.0, 2.0)]
const WRONG: Array[Vector2] = [Vector2(2.75, -0.25), Vector2(4.6, 0.0), Vector2(5.75, 0.25), Vector2(7.4, 0.0), Vector2(9.2, 0.5), Vector2(11.05, 0.75), Vector2(12.9, 1.25), Vector2(14.75, 1.75), Vector2(18.15, 1.5), Vector2(22.9, 2.0)]
const GO := Vector2(11.5, 13.0)
const LOST := Vector2(11.6, 12.7)
const CATCHES := Vector2(13.1, 14.5)
const BACK := Vector2(15.1, 16.6)
const SALUTES := Vector2(19.0, 22.4)
const LAUGHS := 23.6
## When the orders are called.
const CALLS: Array[float] = [0.4, 2.0, 3.8, 5.0, 6.6, 7.6, 9.2, 10.3, 14.0, 17.4, 18.5]


static func _turned(keys: Array[Vector2], t: float) -> float:
	var at := 0.0
	for k: Vector2 in keys:
		at = lerpf(at, k.y, smoothstep(k.x, k.x + SNAP, t))
	return at


static func _turning(keys: Array[Vector2], t: float) -> bool:
	return keys.any(func(k: Vector2) -> bool: return t >= k.x and t < k.x + SNAP)


static func _part(span: Vector2, t: float) -> float:
	return clampf((t - span.x) / (span.y - span.x), 0.0, 1.0)


## [place on the ground, how it is turned there (0 = along x, towards y), the pose] of a part at t seconds.
## wrong: this is the one who turns the other way.
static func look(part: int, t: float, id: int, wrong: bool) -> Array:
	var idle := WatchView.ATTENTION + fposmod(t / 7.0 + id * 0.3, 1.0) * 0.998
	if part == GuardDrill.LEADER:
		var pose := WatchView.ATTENTION + 0.02
		for call: float in CALLS:
			if t >= call and t < call + 1.1:
				pose = WatchView.ORDERS + (t - call) / 1.1 * 0.998
		if t >= 12.0 and t < 13.9 and wrong:
			pose = SORRY  # whoever leads sees it, and would rather not
		elif t >= SALUTES.x + 0.5 and t < SALUTES.y:
			pose = WatchView.SALUTE + _part(Vector2(SALUTES.x + 0.5, SALUTES.y), t) * 0.998
		return [GuardDrill.LEADS, 0.0, pose]
	var at := GuardDrill.PLACES[part]
	var keys := WRONG if wrong else TURNS
	var yaw := PI + _turned(keys, t) * TAU
	var pose := idle
	if _turning(keys, t):
		pose = WatchView.MARCH + fposmod(t / SNAP, 1.0) * 0.998
	if wrong:
		var lost := _part(LOST, t) * 0.95
		var runs := _part(CATCHES, t)
		at.y += lost - runs * (0.95 + MARCHED) + _part(BACK, t) * MARCHED
		if t >= LOST.x and t < LOST.y:
			pose = WatchView.MARCH + fposmod(lost / STEP, 1.0) * 0.998
		elif t >= CATCHES.x and t < CATCHES.y:
			pose = RUNS + fposmod(runs * 2.0, 1.0) * 0.998
	else:
		at.y -= _part(GO, t) * MARCHED - _part(BACK, t) * MARCHED
		if t >= GO.x and t < GO.y:
			pose = WatchView.MARCH + fposmod(_part(GO, t) * MARCHED / STEP, 1.0) * 0.998
	if t >= BACK.x and t < BACK.y:
		pose = WatchView.MARCH + fposmod(_part(BACK, t) * MARCHED / STEP, 1.0) * 0.998
	if t >= SALUTES.x and t < SALUTES.y:
		pose = WatchView.SALUTE + _part(SALUTES, t) * 0.998
	elif t >= LAUGHS and not wrong and id % 2:
		pose = WAVES + fposmod(t * 1.3 + id * 0.3, 1.0) * 0.998
	elif t >= LAUGHS and wrong:
		pose = SORRY
	return [at, yaw, pose]


static func drums(t: float) -> bool:
	return t >= GO.x and t < GO.y or t >= BACK.x and t < BACK.y


## A child beside them, without a spear: [turned by so much of a whole turn, pose].
static func copy(t: float, id: int) -> Array:
	var late := t - 0.25 - 0.2 * (id % 3)
	if late < 0.0 or late >= SALUTES.y:
		return [0.0, WAVES + fposmod(t * 1.4 + id * 0.37, 1.0) if late > 0.0 else 0.0]
	if late >= SALUTES.x:
		return [0.0, OfficeView.SALUTE + _part(SALUTES, late) * 0.998]
	# marching on the spot
	return [_turned(TURNS, late), 1.0 + fposmod(late * 1.3, 1.0) * 0.998 if late >= GO.x and late < BACK.y else 0.0]


## The gull at the end of the second row: [place, turn, how high it hops, how far it leans]. Without the one who always
## turns wrongly it does that instead. Somebody has to.
static func gull(t: float, wrong: bool) -> Array:
	var at := Vector2(2.95, -1.2)
	var late := t - 0.3
	var walked := _part(GO, late) * MARCHED - _part(BACK, late) * MARCHED
	at.y += walked if wrong else -walked
	var moves := late >= GO.x and late < GO.y or late >= BACK.x and late < BACK.y
	var greets := 0.35 * (smoothstep(SALUTES.x + 0.4, SALUTES.x + 0.8, t) * (1.0 - smoothstep(SALUTES.y - 0.5, SALUTES.y, t)))
	return [at, PI + _turned(TURNS, late) * TAU * (-1.0 if wrong else 1.0), 0.13 * absf(sin(walked * 8.0)) if moves else 0.0, greets]
