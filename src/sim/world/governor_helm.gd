class_name GovernorHelm
extends RefCounted
## One of our ships with the governor at the helm: it leaves its pier on ropes, goes where it is steered, and sails home by
## itself afterwards. Its pier waits for it meanwhile. On the way it may pick up crates that drift in the bay; back
## at the pier its crew puts them on the quay, where they wait for porters (or the governor) like any other goods.

enum No { NONE, STORM, SHIP, BUSY, AWAY }

## Crates in the bay each day, how far from its middle at most, and how near a ship has to come.
const CRATES := 3
const BAY := 85.0
const NEAR_PORT := 24.0
const REACH := 2.4
const GOODS: Array[Array] = [[&"planks", 6], [&"wood", 8], [&"wool", 3], [&"leather", 2], [&"stone", 6]]
## Longer jumps are not sailing (m).
const FARTHEST := 40.0
## How far the crew takes it out before the governor has the helm (m).
const OUT := 12.0

## The ship under the governor's hand (0 = none).
var aboard := 0
## Crates fished out so far.
var fished := 0
## The last crate: where it was and what was in it.
var latest: Array = []
## What it has fished out on this trip, and the ship that has it.
var hold: Dictionary[StringName, int] = {}
var _bearer := 0
var _taken: Array[int] = []
var _day := -1
## [place, good, count] of today's crates, and the day they are for.
var _drift: Array[Array] = []
var _drift_day := -1
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func boat() -> Boat:
	return _sim.fleet.boats.get(aboard)


## One of ours that lies at a pier with nothing else to do.
func suits(b: Boat) -> bool:
	return b != null and not b.visitor and b.id != _sim.fleet.guests.boat_id and b.phase == Boat.Phase.MOORED and b.crew.is_empty() and not b.leaving \
		and gangway(b) >= 0 and _sim.explorers.of_ship(b.id) == null and not _sim.fleet.ferries.has(b.id) and not _sim.gunnery.awaited(b.id)


## The cell of the deck beside it (-1 = it lies at anchor).
func gangway(b: Boat) -> int:
	if not b.has_place or b.out == Vector2i.ZERO:
		return -1
	var foot := Vector2i((Vector2(b.place.x, b.place.y) / 100.0 - Vector2(b.out) * (0.5 + _sim.fleet.half_width(b))).floor())
	var along := Vector2i(absi(b.out.y), absi(b.out.x))
	for k: int in [0, -1, 1, -2, 2]:
		var p := foot + along * k
		if _sim.region.in_bounds(p.x, p.y) and _sim.roads.has_deck(_sim.region.index(p.x, p.y)) and _sim.paths.can_stand(p.x, p.y):
			return _sim.region.index(p.x, p.y)
	return -1


## Why it cannot sail now.
func refuses(b: Boat) -> No:
	var visitor := _sim.harbour.ship
	if not suits(b) or aboard:
		return No.AWAY
	if _sim.weather.rough() and not _sim.fleet.voyage.steady(b):
		return No.STORM
	if visitor and visitor.phase != Ship.Phase.MOORED:
		return No.SHIP
	return No.NONE


func board(id: int) -> void:
	var b: Boat = _sim.fleet.boats.get(id)
	if refuses(b) != No.NONE:
		return
	# everybody who is ashore or at work on it has to come back first (all are asked)
	var busy := false
	for one: bool in [_sim.tavern.recall(id), _sim.market.recall(id), _sim.mending.recall(id), _sim.tarring.recall(id), _sim.fitting.recall(id), _sim.dressing.recall(id), _sim.stowing.recall(id), _sim.chores.recall(id)]:
		busy = busy or one
	if busy:
		return
	var here := b.pose(_sim.tick)
	var from := Vector2(here.x, here.y)
	_cast_off(b, from)
	b.phase = Boat.Phase.HELM
	aboard = id
	_sim.events.fleet_changed.emit()


## Its crew brings it off the wall and a little way out, with the bow towards the open sea.
func _cast_off(b: Boat, from: Vector2) -> void:
	var fleet := _sim.fleet
	var angle := b.track[-1] / 100.0
	var off := fleet.clear_of(b, from, b.out)
	var sea := Vector2(clampf(from.x, 20.0, _sim.region.size - 20.0), _sim.region.size + 20.0)
	var way := fleet.chart_for(b).way(off, sea, fleet.others(b))
	if way.size() < 2:
		b.track.clear()
		b.add_key(_sim.tick, from, angle)
		FleetSystem._pull(b, _sim.tick, from, off, angle)
	else:
		var path := _start_of(SeaChart.rounded(way), OUT)
		fleet.follow(b, fleet.leave(b, from, path), path)
	_hurry(b, 0.4)


static func _start_of(path: PackedVector2Array, metres: float) -> PackedVector2Array:
	var out := PackedVector2Array([path[0]])
	for i: int in path.size() - 1:
		var d := path[i].distance_to(path[i + 1])
		out.append(path[i].move_toward(path[i + 1], metres))
		metres -= d
		if metres <= 0.0:
			break
	return out


## The governor is watching: everything goes faster than on other days.
func _hurry(b: Boat, share: float) -> void:
	for i: int in range(0, b.track.size(), 4):
		b.track[i] = _sim.tick * 100 + roundi((b.track[i] - _sim.tick * 100) * share)
	b.set_tick = _sim.tick + roundi((b.set_tick - _sim.tick) * share)
	b.furl_tick = _sim.tick + roundi((b.furl_tick - _sim.tick) * share)


## Off the wall, so that it obeys the helm.
func afloat() -> bool:
	var b := boat()
	return b != null and b.phase == Boat.Phase.HELM and _sim.tick >= b.end_tick()


func steer(at: Vector2, degrees: float) -> void:
	var b := boat()
	if not afloat() or at.y > _sim.region.size + SeaVoyage.OFFING or not SeaChart.free_water(_sim, Vector2i(at.floor()), 1.0):
		return
	var here := b.pose(_sim.tick)
	if Vector2(here.x, here.y).distance_to(at) > FARTHEST:
		return
	b.track.clear()
	b.add_key(_sim.tick, at, degrees)
	_fish(b, at, degrees)


func dock() -> void:
	var b := boat()
	aboard = 0
	if b and b.phase == Boat.Phase.HELM and _sim.tick >= b.end_tick():
		_home(b)


## A ship that nobody steers any more finds its way by itself.
func step() -> void:
	if aboard and boat() == null:
		aboard = 0
	if not hold.is_empty() and aboard == 0:
		_unload()
	if _sim.tick % 10:
		return
	for b: Boat in _sim.fleet.boats.values():
		if b.phase == Boat.Phase.HELM and b.id != aboard and _sim.tick >= b.end_tick():
			_home(b)


## Something from far away is on board and goes ashore with everything else.
func bring(good: StringName, n: int) -> void:
	hold[good] = hold.get(good, 0) + n
	_bearer = aboard


## Caught from its deck (ShipDef.rod).
func stow_fish(n: int) -> void:
	if afloat() and _sim.fleet.def_of(boat().kind).rod and n > 0:
		bring(&"fish", mini(n, GovernorDeeds.LOAD))


func _unload() -> void:
	var b: Boat = _sim.fleet.boats.get(_bearer)
	if b and b.phase != Boat.Phase.MOORED:
		return
	for good: StringName in hold:
		if not _sim.harbour.leave_on_quay(good, hold[good]):
			_sim.stockpile.add(good, hold[good])
	hold.clear()


func _home(b: Boat) -> void:
	var visitor := _sim.harbour.ship
	if visitor and visitor.phase != Ship.Phase.MOORED:
		return
	var berth := b.out
	b.out = Vector2i.ZERO  # it is in open water, not at a wall
	_sim.fleet.sail_to_place(b)
	if b.phase == Boat.Phase.SAIL:
		_hurry(b, 0.6)
		return
	b.out = berth
	# too near to the shore for the chart: poled off to where it is deep
	var here := b.pose(_sim.tick)
	var p := _sim.fleet.chart_for(b).point_near(Vector2(here.x, here.y), 12)
	if p.x >= 0:
		b.track.clear()
		b.add_key(_sim.tick, Vector2(p) * SeaChart.STEP, rad_to_deg(here.z))


# --- crates in the water ------------------------------------------------------------------------------------

func _has_ship() -> bool:
	for b: Boat in _sim.fleet.boats.values():
		if not b.visitor and b.id != _sim.fleet.guests.boat_id:
			return true
	return false


## Today's crates that still drift: number -> [place, good, count]. None as long as we have no ship to fetch them with.
func drifting() -> Dictionary[int, Array]:
	var out: Dictionary[int, Array] = {}
	if not _has_ship():
		return out
	var day := _sim.calendar.day(_sim.tick)
	if _drift_day != day:
		_drift_day = day
		_drift = _find(day)
	for i: int in _drift.size():
		if _day != day or i not in _taken:
			out[i] = _drift[i]
	return out


func _find(day: int) -> Array[Array]:
	var out: Array[Array] = []
	var shape := RegionShape.of(_sim.region)
	var chart := _sim.fleet.chart(true)
	for k: int in 200:
		if out.size() >= CRATES:
			break
		var h := absi(hash(Vector3i(_sim.world_seed, day, k)))
		var at := Vector2(shape.bay_x + ((h & 1023) / 1023.0 * 2.0 - 1.0) * BAY, _sim.region.size - 36.0 + ((h >> 10) & 1023) / 1023.0 * 72.0)
		var p := Vector2i((at / SeaChart.STEP).round())
		if not chart.is_free(p) or at.x < 12.0 or at.x > _sim.region.size - 12.0 or near_deck(_sim, at, NEAR_PORT):
			continue
		if out.any(func(o: Array) -> bool: return (o[0] as Vector2).distance_to(at) < 22.0):
			continue
		if _sim.fleet.boats.values().any(func(b: Boat) -> bool: return b.has_place and (Vector2(b.place.x, b.place.y) / 100.0).distance_to(at) < NEAR_PORT):
			continue
		var what: Array = GOODS[(h >> 20) % GOODS.size()]
		out.append([at, what[0], what[1]])
	return out


## A deck of ours is as near as that (m).
static func near_deck(sim: Simulation, at: Vector2, far: float) -> bool:
	var size := sim.region.size
	for z: int in range(floori(at.y - far), mini(ceili(at.y + far), size), 3):
		for x: int in range(maxi(floori(at.x - far), 0), mini(ceili(at.x + far), size), 3):
			if z >= 0 and sim.roads.has_deck(sim.region.index(x, z)):
				return true
	return false


func _fish(b: Boat, at: Vector2, degrees: float) -> void:
	var def := _sim.fleet.def_of(b.kind)
	var ahead := Berth.direction(degrees) * (def.half_long - 1.0)
	var drift := drifting()
	for i: int in drift:
		var there: Vector2 = drift[i][0]
		if Geometry2D.get_closest_point_to_segment(there, at - ahead, at + ahead).distance_to(there) > def.half_width + REACH + def.hook:
			continue
		var day := _sim.calendar.day(_sim.tick)
		if _day != day:
			_day = day
			_taken.clear()
		_taken.append(i)
		latest = [there, drift[i][1]]
		if fished == 0:
			_sim.chronicle.add(&"first_catch", [b.name])
		fished += 1
		hold[drift[i][1]] = hold.get(drift[i][1], 0) + int(drift[i][2])
		_bearer = b.id
		return


func to_dict() -> Dictionary:
	return {"ship": aboard, "n": fished, "day": _day, "taken": _taken.duplicate(), "hold": hold.duplicate(), "by": _bearer} if aboard or fished or not hold.is_empty() else {}


func from_dict(d: Dictionary) -> void:
	aboard = int(d.get("ship", 0))
	fished = int(d.get("n", 0))
	_day = int(d.get("day", -1))
	_taken.clear()
	for i: Variant in d.get("taken", []):
		_taken.append(int(i))
	hold.clear()
	for good: Variant in d.get("hold", {}):
		hold[StringName(good)] = int(d["hold"][good])
	_bearer = int(d.get("by", 0))
	_drift_day = -1
