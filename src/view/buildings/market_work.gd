class_name MarketWork
extends RefCounted
## What people do at the fish market (FishMarket): before it opens the sellers fetch basket after basket and lay the fish
## out, then they sell, call, and chase gulls; afterwards they scrub the boards. Places are in the building before turning.

const LAY := 212.0
const CALL := 214.0
const SHOO := 216.0
const POINT := 218.0
const LAST := 220.0
## Laying out begins (minute of the day); the last fish lies there when the market opens.
const LAYING := 6 * 60 + 10
## One basket: seconds, and the part of it at the crates.
const BASKET := 13.0
const FETCHES := 0.3
## Where the fish waits, by seller: x, z, direction (degrees).
const STORE: Array[Vector3] = [Vector3(-2.9, -2.35, 180), Vector3(4.55, -1.5, 155)]
## Before the counters: which one, x along it, and how far away.
const BUYERS: Array[Vector3] = [Vector3(0, -0.9, 0.95), Vector3(0, 0.75, 0.95), Vector3(1, 0.7, 0.95), Vector3(1, -0.65, 0.95)]


const DOOR := Vector2(-0.5, 6.0)
const STEPS_IN := 3.0
const STEPS_OUT := 2.5


static func open(sim: Simulation) -> bool:
	return FishMarket.hours(sim.calendar.minute_of_day(sim.tick))


static func lays_out(sim: Simulation, b: Building) -> bool:
	var minute := sim.calendar.minute_of_day(sim.tick)
	return minute >= LAYING and minute < FishMarket.OPEN and b.input.get(FishMarket.FISH, 0) > 0


## How many fish lie on the counters now.
static func shown(sim: Simulation, b: Building) -> int:
	var n: int = mini(b.input.get(FishMarket.FISH, 0), FishMarketModels.slots())
	if open(sim):
		return n
	if not lays_out(sim, b) or not sim.tavern.attended(b):
		return 0
	return ceili(n * float(sim.calendar.minute_of_day(sim.tick) - LAYING) / (FishMarket.OPEN - LAYING - 6)) if n else 0


static func _behind(which: int, along: float) -> Vector3:
	var c := FishMarketModels.counter(which)
	var p := c * Vector3(along, 0, -0.85)
	return Vector3(p.x, p.z, FishMarketModels.COUNTERS[which].z)


static func place(sim: Simulation, b: Building, turn: int, time: float) -> Vector3:
	var which := turn % 2
	var t := time + which * 5.0
	if lays_out(sim, b):
		if fposmod(t / BASKET, 1.0) < FETCHES:
			return STORE[which]
		return _behind(which, [-0.8, 0.0, 0.8][posmod(floori(t / BASKET), 3)])
	var buyer := _buyer(sim, b, which)
	if buyer >= 0:
		return _behind(which, BUYERS[buyer].y)
	return _behind(which, [-0.7, 0.5, 0.0][posmod(floori(t / 11.0), 3)])


## Which place before the counter somebody stands at (-1 = nobody).
static func _buyer(sim: Simulation, b: Building, which: int) -> int:
	for id: int in sim.market.shoppers:
		var s := sim.market.shoppers[id]
		if s.market == b.id and s.place >= 0 and roundi(BUYERS[s.place].x) == which:
			return s.place
	for c: FishMarket.Cook in sim.market.cooks:
		if c.market == b.id and c.phase == FishMarket.Phase.CHOOSING and which == 1:
			return FishMarket.COOK_PLACE
	return -1


## thief: a gull is at this seller's fish.
static func pose(sim: Simulation, b: Building, turn: int, time: float, thief: bool) -> float:
	var which := turn % 2
	var t := time + which * 5.0
	if thief:
		return SHOO + fposmod(time / 0.7, 1.0) * 0.998
	if lays_out(sim, b):
		if fposmod(t / BASKET, 1.0) < FETCHES:
			return 9.0 + fposmod(t / 1.4, 1.0)
		return LAY + fposmod(t / 1.9, 1.0) * 0.998
	if not open(sim):
		return TavernWork.WIPE + fposmod(t / 2.4, 1.0) * 0.998 if fposmod(t, 22.0) < 15.0 else 0.0
	if b.input.get(FishMarket.FISH, 0) <= 0:
		return 0.0
	if _buyer(sim, b, which) >= 0:
		return LAY + fposmod(t / 2.3, 1.0) * 0.998 if fposmod(t, 8.0) < 4.6 else Idling.TALK + fposmod(t / 2.6, 1.0) * 0.998
	var u := fposmod(t, 24.0)
	if u < 3.2:
		return CALL + u / 3.2 * 0.998
	return LAY + fposmod(t / 2.3, 1.0) * 0.998 if u > 9.0 and u < 16.0 else 0.0


## With a basket from the crates to the counter.
static func carries(sim: Simulation, b: Building, turn: int, time: float) -> StringName:
	return FishMarket.FISH if lays_out(sim, b) and fposmod((time + turn % 2 * 5.0) / BASKET, 1.0) >= FETCHES else &""


## The floor of the hall is higher than the square.
static func floor_at(local: Vector2) -> float:
	var away := local - Vector2(FishMarketModels.HALL.x, FishMarketModels.HALL.z)
	return FishMarketModels.FLOOR if away.length() < FishMarketModels.POSTS + 0.15 else FishMarketModels.PAVING


## Where somebody who buys stands: place in the building, direction in w.
static func buyer(number: int) -> Vector4:
	var s := BUYERS[number]
	var c := FishMarketModels.counter(roundi(s.x))
	var p := c * Vector3(s.y, 0, s.z)
	return Vector4(p.x, FishMarketModels.PAVING, p.z, deg_to_rad(FishMarketModels.COUNTERS[roundi(s.x)].z) + PI)


## Somebody walks from the edge of the square to their place and back: [place, pose or -1 when they are there].
## since, left: ticks since they came and until they go.
static func visit(number: int, since: float, left: float) -> Array:
	var to := buyer(number)
	var share := minf(since / STEPS_IN, left / STEPS_OUT)
	if share >= 1.0:
		return [to, -1.0]
	share = clampf(share, 0.0, 1.0)
	var from := Vector3(DOOR.x, to.y, DOOR.y)
	var at := from.lerp(Vector3(to.x, to.y, to.z), share)
	var way := Vector2(to.x - from.x, to.z - from.z)
	var out := left / STEPS_OUT < since / STEPS_IN
	return [Vector4(at.x, at.y, at.z, atan2(way.x, way.y) + (PI if out else 0.0)), 1.0 + fposmod((1.0 - share if out else share) * way.length() / 1.3, 1.0) * 0.998]


static func buyer_pose(number: int, time: float) -> float:
	var t := fposmod(time + number * 3.1, 10.0)
	if t < 2.4:
		return POINT + t / 2.4 * 0.998
	if t < 5.4:
		return Idling.LISTEN + fposmod(t / 3.0, 1.0) * 0.998
	return Idling.TALK + (t - 7.0) / 3.0 * 0.998 if t >= 7.0 else 0.0
