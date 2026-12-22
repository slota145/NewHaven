class_name BuildingSystem
extends RefCounted
## Placing, finishing and demolishing buildings: checks the ground and free space, takes the cost from the
## settlement stock, clears trees, keeps the grid occupancy and plans the end of construction.

enum Problem { NONE, UNKNOWN, OUTSIDE, WATER, TERRAIN, STEEP, OCCUPIED, COST, ROAD, NO_ROCK }
const PROBLEM_TEXT := {
	Problem.UNKNOWN: "Nieznany budynek",
	Problem.OUTSIDE: "Poza regionem",
	Problem.WATER: "Nie można budować na wodzie",
	Problem.TERRAIN: "Tu nie można tego postawić",
	Problem.STEEP: "Teren jest za stromy",
	Problem.OCCUPIED: "Miejsce jest zajęte",
	Problem.COST: "Brakuje towarów",
	Problem.ROAD: "Tędy biegnie droga",
	Problem.NO_ROCK: "Kamieniołom musi stać na skałach (szare miejsca)",
}
const FINISH_EVENT := &"building_finished"

var buildings: Dictionary[int, Building] = {}
## Building id per cell (0 = free).
var occupancy := PackedInt32Array()
## Goes up when a building appears, is finished or disappears (for things worked out from their places).
var version := 0

var _sim: Simulation
var _next_id := 1


## The id the next building will get.
func next_id() -> int:
	return _next_id


func _init(sim: Simulation) -> void:
	_sim = sim
	occupancy.resize(sim.region.size * sim.region.size)
	sim.on_event(FINISH_EVENT, _on_finished)


## Floor level (in steps) for ground from heights.x to heights.y: dig in by up to half the difference
## (at most max_cut), fill the rest with the foundation (at most max_fill). -1 when too steep.
static func level(def: BuildingDef, heights: Vector2i) -> int:
	var diff := heights.y - heights.x
	if diff > def.max_cut + def.max_fill:
		return -1
	@warning_ignore("integer_division")
	var cut := mini(def.max_cut, (diff + 1) / 2)
	cut = maxi(cut, diff - def.max_fill)
	return heights.y - cut


static func rotated_size(def: BuildingDef, rotation: int) -> Vector2i:
	return Vector2i(def.footprint.y, def.footprint.x) if rotation % 2 == 1 else def.footprint


## Why a building cannot stand there (Problem.NONE = it can).
func check(def_id: StringName, origin: Vector2i, rotation: int) -> Problem:
	var def: BuildingDef = _sim.building_defs.get(def_id)
	if def == null:
		return Problem.UNKNOWN
	var map := _sim.region
	var rect := Rect2i(origin, rotated_size(def, rotation))
	if rect.position.x < 0 or rect.position.y < 0 or rect.end.x > map.size or rect.end.y > map.size:
		return Problem.OUTSIDE
	var bad_terrain := false
	var rock := 0
	for z: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if map.is_water(x, z):
				return Problem.WATER
			var tid := map.terrain_id(x, z)
			var tdef: TerrainDef = _sim.terrain_defs.get(tid)
			if tid == &"rock":
				rock += 1
				if def.rock_cells > 0:
					continue
			if (tdef != null and not tdef.buildable) or (not def.allowed_terrain.is_empty() and tid not in def.allowed_terrain):
				bad_terrain = true
	if bad_terrain:
		return Problem.TERRAIN
	if rock < def.rock_cells:
		return Problem.NO_ROCK
	if level(def, map.height_range(rect)) < 0:
		return Problem.STEEP
	for z: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if occupancy[map.index(x, z)] != 0:
				return Problem.OCCUPIED
			if _sim.roads.has(map.index(x, z)):
				return Problem.ROAD
	if not _sim.setup.free_building and not _sim.stockpile.has_all(def.build_cost):
		return Problem.COST
	return Problem.NONE


## Starts a construction site; returns its id, or 0 when it cannot be placed (command_failed is emitted).
func place(def_id: StringName, origin: Vector2i, rotation: int) -> int:
	var problem := check(def_id, origin, rotation)
	if problem != Problem.NONE:
		_sim.events.command_failed.emit(PROBLEM_TEXT[problem])
		return 0
	var def: BuildingDef = _sim.building_defs[def_id]
	if not _sim.setup.free_building:
		_sim.stockpile.take_all(def.build_cost)
	var b := Building.new()
	b.id = _next_id
	_next_id += 1
	b.def_id = def_id
	b.origin = origin
	b.rotation = posmod(rotation, 4)
	b.size = rotated_size(def, b.rotation)
	var heights := _sim.region.height_range(b.rect())
	b.ground_low = heights.x
	b.base_height = level(def, heights)
	_dig(b)
	b.started_tick = _sim.tick
	b.finish_tick = _sim.tick + maxi(1, roundi(def.build_time * _sim.setup.build_time_multiplier))
	b.finish_event = _sim.scheduler.schedule(b.finish_tick, FINISH_EVENT, {"id": b.id})
	buildings[b.id] = b
	_fill(b, b.id)
	version += 1
	var trees := _sim.region.remove_trees_in(b.rect())
	if not trees.is_empty():
		_sim.events.trees_removed.emit(trees)
	_sim.paths.clear_wear(b.rect())
	_sim.paths.update_rect(b.rect())
	_sim.routine.on_building_placed(b)
	_sim.events.building_placed.emit(b.id)
	return b.id


## Removes a building: a construction site gives back its whole cost, a finished building half of it.
func demolish(id: int) -> void:
	var b: Building = buildings.get(id)
	if b == null:
		_sim.events.command_failed.emit("Nie ma takiego budynku")
		return
	var def: BuildingDef = _sim.building_defs.get(b.def_id)
	if def and not _sim.setup.free_building:
		var refund: Dictionary[StringName, int] = {}
		for good: StringName in def.build_cost:
			@warning_ignore("integer_division")
			refund[good] = def.build_cost[good] if not b.done else def.build_cost[good] / 2
		_sim.stockpile.add_all(refund)
	if not b.done:
		_sim.scheduler.cancel(b.finish_event)
	_sim.production.release(b)
	_sim.workforce.on_building_removed(b)
	_sim.population.on_building_removed(b)
	# goods waiting in the building go back to the stock
	_sim.stockpile.add_all(b.input)
	_sim.stockpile.add_all(b.output)
	_fill(b, 0)
	buildings.erase(id)
	version += 1
	_sim.paths.update_rect(b.rect())
	_sim.routine.on_building_removed(b)
	_sim.events.building_removed.emit(id)


## Id of the building on a cell, 0 when none.
func at(cell: Vector2i) -> int:
	if not _sim.region.in_bounds(cell.x, cell.y):
		return 0
	return occupancy[_sim.region.index(cell.x, cell.y)]


func _on_finished(event: Dictionary) -> void:
	var b: Building = buildings.get(int(event["data"]["id"]))
	if b == null or b.done:
		return
	b.done = true
	version += 1
	var def: BuildingDef = _sim.building_defs.get(b.def_id)
	if def:
		b.wanted_workers = def.workers
		_sim.workforce.mark_changed()
		_sim.population.on_building_completed(b, def)
		_sim.chronicle.add(&"built", [def.display_name])
	_sim.events.building_completed.emit(b.id)


## Lowers the ground under the building that is above its floor.
func _dig(b: Building) -> void:
	var map := _sim.region
	var rect := b.rect()
	var changed := false
	for z: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if map.height(x, z) > b.base_height:
				map.set_height(x, z, b.base_height)
				changed = true
	if changed:
		_sim.events.terrain_changed.emit(rect)


func _fill(b: Building, value: int) -> void:
	var rect := b.rect()
	for z: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			occupancy[_sim.region.index(x, z)] = value


func to_dict() -> Dictionary:
	var list: Array = []
	for id: int in buildings:
		list.append(buildings[id].to_dict())
	return {"next_id": _next_id, "buildings": list}


func from_dict(d: Dictionary) -> void:
	buildings.clear()
	occupancy.fill(0)
	version += 1
	_next_id = int(d.get("next_id", 1))
	for entry: Dictionary in d.get("buildings", []):
		var b := Building.from_dict(entry)
		buildings[b.id] = b
		_fill(b, b.id)
