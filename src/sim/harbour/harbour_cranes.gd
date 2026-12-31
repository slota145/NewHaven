class_name HarbourCranes
extends RefCounted
## Cranes on the quays. With somebody in its wheels a crane helps the ship that lies at its foot: a porter takes twice as
## much for it, because nobody carries it up the gangplank any more, and the king's ship is unloaded in half the time.
## Our merchants like to lie at a crane; the king's ship keeps the place it is used to.
## Also where buildings may stand on a quay at all (the crane must, the harbour warehouse may).

## How far from the hook's place over the water a ship's side may be (m).
const NEAR := 5.0
## Where the hook hangs over the ship, from the middle of the building towards the water.
const HOOK := 6.0
## Length of its arm, also to the place on the quay beside it.
const REACH := 6.3

## Goods taken to a ship just now: the number of the place -> [tick, good].
var moved: Dictionary[int, Array] = {}

var _sim: Simulation
var _all: Array[int] = []
var _version := -1


func _init(sim: Simulation) -> void:
	_sim = sim


func _cranes() -> Array[int]:
	if _version != _sim.buildings.version:
		_version = _sim.buildings.version
		_all.clear()
		for id: int in _sim.buildings.buildings:
			var b: Building = _sim.buildings.buildings[id]
			var def: BuildingDef = _sim.building_defs.get(b.def_id)
			if b.done and def and def.crane:
				_all.append(id)
	return _all


static func hook(b: Building) -> Vector2:
	return b.middle() + Vector2(0, HOOK).rotated(-b.rotation * PI * 0.5)


## The side (1 or -1, across its front) where it puts things down on the quay, 0 = there is no room.
func side(b: Building) -> int:
	for s: int in [1, -1]:
		var p := landing(b, s)
		var cell := _sim.region.index(floori(p.x), floori(p.y)) if _sim.region.in_bounds(floori(p.x), floori(p.y)) else -1
		if cell >= 0 and _sim.buildings.occupancy[cell] == 0 and (_sim.roads.has_deck(cell) or not _sim.region.is_water(floori(p.x), floori(p.y))):
			return s
	return 0


static func landing(b: Building, s: int) -> Vector2:
	return b.middle() + Vector2(s * REACH, 0).rotated(-b.rotation * PI * 0.5)


## Cells of the quay where nothing may stand about, because loads come down there.
func landings() -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	for b: Building in _sim.buildings.buildings.values():
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if def == null or not def.crane:
			continue
		var s := side(b)
		if s:
			var p := Vector2i(landing(b, s).floor())
			for cell: int in FieldPlan.rect_cells(Rect2i(p - Vector2i.ONE, Vector2i.ONE * 3), _sim.region.size):
				out[cell] = true
	return out


## The crane standing at a ship whose middle is there (half: half of its length), or null. manned: only with people.
func at(middle: Vector2, angle: float, half: float, manned := true) -> Building:
	var along := Vector2(sin(angle), cos(angle)) * maxf(half - 2.0, 0.0)
	for id: int in _cranes():
		var b: Building = _sim.buildings.buildings[id]
		if manned and (b.workers == 0 or b.paused or not _sim.logistics.working_hours()):
			continue
		var p := hook(b)
		if Geometry2D.get_closest_point_to_segment(p, middle - along, middle + along).distance_to(p) <= NEAR:
			return b
	return null


func _boat_crane(boat: Boat, manned := true) -> Building:
	if boat.phase != Boat.Phase.MOORED or _cranes().is_empty():
		return null
	var pose := boat.pose(_sim.tick)
	return at(Vector2(pose.x, pose.y), pose.z, _sim.fleet.def_of(boat.kind).half_long, manned)


func _ship_crane(manned := true) -> Building:
	var ship := _sim.harbour.ship
	if ship == null or ship.phase != Ship.Phase.MOORED or _cranes().is_empty():
		return null
	var pose := ship.pose(_sim.tick)
	return at(Vector2(pose.x, pose.y), pose.z, HarbourSystem.HALF_LENGTH, manned)


## Loads a porter can take at once to this place at the water, against carrying them by hand.
func lift(place: int) -> int:
	if place == Letters.QUAY:
		return _times() if _ship_crane() else 1
	var boat: Boat = _sim.fleet.boats.get(Letters.QUAY - place)
	return _times() if boat and _boat_crane(boat) else 1


func _times() -> int:
	return roundi(_sim.privileges.value(Privileges.CRANE_LOADS, 2.0))


## Ticks between lots of goods from the king's ship.
func lot_ticks(usual: int) -> int:
	@warning_ignore("integer_division")
	return maxi(usual / _times(), 1) if _ship_crane() else usual


func is_near(p: Vector2, along: Vector2, half: float) -> bool:
	return not _cranes().is_empty() and at(p, atan2(along.x, along.y), half, false) != null


func note(place: int, good: StringName) -> void:
	moved[place] = [_sim.tick, good]


## What a crane has to do now: {good, ashore, at (over the ship), deck (its height, m)}; empty = nothing.
func job(b: Building) -> Dictionary:
	var water := _sim.region.water_level_m()
	var ship := _sim.harbour.ship
	if _ship_crane() == b:
		if not ship.unloading.is_empty():
			return {"good": ship.unloading[0]["good"], "ashore": true, "at": hook(b), "deck": water + 2.2}
		var good := _recent(Letters.QUAY)
		if good != &"":
			return {"good": good, "ashore": false, "at": hook(b), "deck": water + 2.2}
	for boat: Boat in _sim.fleet.boats.values():
		if boat.phase != Boat.Phase.MOORED or _boat_crane(boat) != b:
			continue
		var place := SeaTrade.place_id(boat.id)
		var good := _recent(place)
		if good != &"":
			return {"good": good, "ashore": good == Letters.GOLD or _sim.fleet.guests.brings(boat, good), "at": hook(b), "deck": water + (2.2 if _sim.fleet.def_of(boat.kind).big else 1.2)}
	return {}


## The good somebody has just handed over there, or is bringing.
func _recent(place: int) -> StringName:
	if moved.has(place) and _sim.tick - int(moved[place][0]) < 40:
		return moved[place][1]
	for h: Haul in _sim.logistics.hauls.values():
		if h.building_id == place and h.loaded:
			return h.good
	return &""


# --- standing on a quay -------------------------------------------------------------------------------------

## The height of the quay's floor (steps) under the whole rectangle, or -1 when it does not lie on one level quay.
static func quay_level(sim: Simulation, rect: Rect2i) -> int:
	var level := -1
	for cell: int in FieldPlan.rect_cells(rect, sim.region.size):
		var kind: int = sim.roads.kinds.get(cell, RoadSystem.Kind.NONE)
		if not RoadSystem.is_quay(kind) or sim.roads.decks[cell] != sim.roads.level_of(kind):
			return -1
		if level >= 0 and sim.roads.decks[cell] != level:
			return -1
		level = sim.roads.decks[cell]
	return sim.region.water_level + roundi(RoadSystem.DECK[sim.roads.kinds[sim.region.index(rect.position.x, rect.position.y)]] / (100.0 * RegionMap.HEIGHT_STEP)) if level >= 0 else -1


## Its front is the edge of the quay, with water before it.
static func faces_water(sim: Simulation, rect: Rect2i, rotation: int) -> bool:
	for u: int in rect.size.y if rotation % 2 else rect.size.x:
		var p := ShoreFace.cell_at(rect, rotation, u, rect.size.x if rotation % 2 else rect.size.y)
		if not sim.region.in_bounds(p.x, p.y) or not sim.region.is_water(p.x, p.y) or sim.roads.has(sim.region.index(p.x, p.y)):
			return false
	return true


## The nearest place for a crane whose middle should be at `centre`; z = its turn, -1 = none.
static func nearest(sim: Simulation, def: BuildingDef, centre: Vector2i, reach: int, only := -1) -> Vector3i:
	var best := Vector3i(0, 0, -1)
	var best_d := INF
	for z: int in range(centre.y - reach, centre.y + reach + 1):
		for x: int in range(centre.x - reach, centre.x + reach + 1):
			var d := Vector2(x - centre.x, z - centre.y).length_squared()
			if d >= best_d or not sim.region.in_bounds(x, z) or not sim.roads.has_deck(sim.region.index(x, z)):
				continue
			for turn: int in 4:
				if only >= 0 and turn != only:
					continue
				var size := Vector2i(def.footprint.y, def.footprint.x) if turn % 2 else def.footprint
				var from := Vector2i(x, z) - size / 2
				if faces_water(sim, Rect2i(from, size), turn) and sim.buildings.check(def.id, from, turn) in [BuildingSystem.Problem.NONE, BuildingSystem.Problem.COST]:
					best = Vector3i(from.x, from.y, turn)
					best_d = d
					break
	return best
