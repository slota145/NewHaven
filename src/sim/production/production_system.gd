class_name ProductionSystem
extends RefCounted
## Recipes (docs/ARCHITECTURE.md, section 3): a building takes its recipe inputs from its input buffer, works
## for the recipe time and puts the outputs into its output buffer. Work goes only in working hours and is
## counted in worker-minutes, so fewer workers work slower (who works where: WorkforceSystem).
## Harvesting buildings take from the land: a woodcutter cuts the nearest free tree within its radius; cut
## trees grow back after some days. Fishers catch their fish themselves (RoutineSystem); here is only the state. Where the goods come from and go to is logistics' job, not this one.

enum Status { NONE, WORKING, NO_INPUT, NO_TREES, OUTPUT_FULL, PAUSED, OFF_HOURS, NO_WORKERS, CLOSED }
const STATUS_TEXT := {
	Status.NONE: "",
	Status.WORKING: "Pracuje",
	Status.NO_INPUT: "Czeka na surowce",
	Status.NO_TREES: "Brak drzew w zasięgu",
	Status.OUTPUT_FULL: "Pełny — czeka na odbiór",
	Status.PAUSED: "Wstrzymany",
	Status.OFF_HOURS: "Po godzinach pracy",
	Status.NO_WORKERS: "Brak rąk do pracy",
	Status.CLOSED: "Zamknięty (0 miejsc pracy)",
}
## Statuses that need the player's attention (the view marks the building).
const PROBLEMS: Array[Status] = [Status.NO_INPUT, Status.NO_TREES, Status.OUTPUT_FULL, Status.NO_WORKERS]
## Ticks between searches for a tree when there was none.
const SEARCH_EVERY := 30
const MIN_BUFFER := 24
const REGROW_EVENT := &"tree_regrow"

var _sim: Simulation
## Trees chosen by a woodcutter (cell -> building id), so two do not cut the same one.
var _reserved: Dictionary[int, int] = {}
## Workers out carrying goods, per building, in this tick.
var _away: Dictionary[int, int] = {}
## Cells around a woodcutter from the nearest one, for each radius and place within the cell.
static var _rings: Dictionary[Vector3, Array] = {}


func _init(sim: Simulation) -> void:
	_sim = sim
	sim.on_event(REGROW_EVENT, _on_regrow)


func step() -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var working_hours := minute >= _sim.balance.work_start_minute and minute < _sim.balance.work_end_minute
	_away = _sim.logistics.away()
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if not b.done:
			continue
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if def == null or not def.produces():
			continue
		b.status = _work(b, def, working_hours)


## Total work (worker-minutes) one cycle needs.
static func cycle_work(b: Building, def: BuildingDef) -> int:
	return roundi(def.recipe_time * def.workers * share(b, def))


## How large a field is against the one its definition describes (1 for buildings).
static func share(b: Building, def: BuildingDef) -> float:
	return 1.0 if b.cells.is_empty() else float(b.cells.size()) / (def.footprint.x * def.footprint.y)


## Work places at full staff: a field has them by its area.
static func staff(b: Building, def: BuildingDef) -> int:
	return maxi(roundi(def.workers * share(b, def)), 1) if def.workers else 0


## Goods one cycle gives.
static func outputs(b: Building, def: BuildingDef) -> Dictionary[StringName, int]:
	if b.cells.is_empty():
		return def.recipe_outputs
	var out: Dictionary[StringName, int] = {}
	for good: StringName in def.recipe_outputs:
		out[good] = maxi(roundi(def.recipe_outputs[good] * share(b, def)), 1)
	return out


## 0..1 progress of the current cycle.
static func progress(b: Building, def: BuildingDef) -> float:
	if not b.cycle_active or def == null or cycle_work(b, def) == 0:
		return 0.0
	return clampf(float(b.work) / cycle_work(b, def), 0.0, 1.0)


## How many goods a full buffer holds: some cycles, but always enough for people to carry a good load.
static func buffer_limit(def: BuildingDef, recipe: Dictionary[StringName, int], good: StringName) -> int:
	return maxi(recipe.get(good, 0) * maxi(def.buffer_cycles, 1), MIN_BUFFER)


func _work(b: Building, def: BuildingDef, working_hours: bool) -> Status:
	if b.paused:
		return Status.PAUSED
	if b.wanted_workers <= 0:
		return Status.CLOSED
	if b.workers <= 0:
		return Status.NO_WORKERS
	if def.harvest == &"fish":
		b.cycle_active = false
		return Status.OUTPUT_FULL if fish_full(b, def) else Status.WORKING if working_hours else Status.OFF_HOURS
	if not b.cycle_active:
		for good: StringName in def.recipe_inputs:
			if b.input.get(good, 0) < def.recipe_inputs[good]:
				return Status.NO_INPUT
		if not _output_room(b, def):
			return Status.OUTPUT_FULL
		for good: StringName in def.recipe_inputs:
			b.input[good] -= def.recipe_inputs[good]
		b.cycle_active = true
		b.work = 0
	if def.harvest == &"tree" and not _has_target(b, def):
		return Status.NO_TREES
	if not working_hours:
		return Status.OFF_HOURS
	# those out carrying goods do not work meanwhile
	b.work = mini(b.work + maxi(b.workers - _away.get(b.id, 0), 0), cycle_work(b, def))
	if b.work < cycle_work(b, def):
		return Status.WORKING
	if not _output_room(b, def):
		return Status.OUTPUT_FULL
	_finish(b, def)
	return Status.WORKING


## No more fish fit in the hut until some are taken away.
static func fish_full(b: Building, def: BuildingDef) -> bool:
	return b.output.get(&"fish", 0) >= buffer_limit(def, def.recipe_outputs, &"fish")


func _output_room(b: Building, def: BuildingDef) -> bool:
	var made := outputs(b, def)
	for good: StringName in made:
		if b.output.get(good, 0) + made[good] > buffer_limit(def, made, good):
			return false
	return true


func _finish(b: Building, def: BuildingDef) -> void:
	var made := outputs(b, def)
	for good: StringName in made:
		b.output[good] = b.output.get(good, 0) + made[good]
	b.cycle_active = false
	b.work = 0
	if def.harvest == &"tree" and b.target >= 0:
		var cell := b.target
		_reserved.erase(cell)
		b.target = -1
		_sim.region.removed_trees[cell] = true
		_sim.paths.tree_changed(cell)
		_sim.events.trees_removed.emit(PackedInt32Array([cell]))
		_sim.scheduler.schedule(_sim.tick + _sim.balance.tree_regrow_days * GameCalendar.MINUTES_PER_DAY,
			REGROW_EVENT, {"cell": cell})


## Keeps a tree to cut: the chosen one while it stands, else the nearest free one in range.
func _has_target(b: Building, def: BuildingDef) -> bool:
	if b.target >= 0 and _sim.region.has_tree(b.target):
		return true
	release(b)
	# with no trees around, look again only now and then: the search is slow
	if b.status == Status.NO_TREES and (_sim.tick + b.id) % SEARCH_EVERY != 0:
		return false
	var cell := nearest_tree(centre(b), def.work_radius)
	if cell < 0:
		return false
	b.target = cell
	_reserved[cell] = b.id
	return true


## Gives up the tree a building had chosen (it is demolished or its tree is gone).
func release(b: Building) -> void:
	if b.target >= 0 and _reserved.get(b.target, 0) == b.id:
		_reserved.erase(b.target)
	b.target = -1


static func centre(b: Building) -> Vector2:
	return Vector2(b.origin) + Vector2(b.size) * 0.5


## Nearest standing tree not chosen by another woodcutter (cell index, -1 = none).
func nearest_tree(from: Vector2, radius: int) -> int:
	var map := _sim.region
	var corner := Vector2i(floori(from.x), floori(from.y))
	for d: Vector2i in _ring(from - Vector2(corner), radius):
		var x := corner.x + d.x
		var z := corner.y + d.y
		if map.in_bounds(x, z):
			var cell := map.index(x, z)
			if map.has_tree(cell) and not _reserved.has(cell):
				return cell
	return -1


## Steps to all cells within the radius of a point in the cell (0, 0), the nearest first.
static func _ring(inside: Vector2, radius: int) -> Array:
	var key := Vector3(inside.x, inside.y, radius)
	if _rings.has(key):
		return _rings[key]
	var found: Array = []
	for z: int in range(-radius, radius + 1):
		for x: int in range(-radius, radius + 1):
			var d := Vector2(x + 0.5, z + 0.5).distance_squared_to(inside)
			if d < radius * radius + 0.001:
				found.append([d, z, x])
	found.sort()
	var out: Array = []
	for f: Array in found:
		out.append(Vector2i(f[2], f[1]))
	_rings[key] = out
	return out


## Standing trees within the radius (for the build preview and the info panel).
func trees_in_radius(from: Vector2, radius: int) -> int:
	var map := _sim.region
	var count := 0
	for z: int in range(floori(from.y) - radius, floori(from.y) + radius + 1):
		for x: int in range(floori(from.x) - radius, floori(from.x) + radius + 1):
			if map.in_bounds(x, z) and Vector2(x + 0.5, z + 0.5).distance_squared_to(from) < radius * radius \
					and map.has_tree(map.index(x, z)):
				count += 1
	return count


func _on_regrow(event: Dictionary) -> void:
	var cell := int(event["data"]["cell"])
	var map := _sim.region
	@warning_ignore("integer_division")
	if _sim.buildings.at(Vector2i(cell % map.size, cell / map.size)) != 0 or _sim.roads.has(cell):
		return  # something was built there meanwhile
	if _sim.paths.levels.has(cell):  # a path leads there: look again tomorrow
		_sim.scheduler.schedule(_sim.tick + GameCalendar.MINUTES_PER_DAY,
			REGROW_EVENT, {"cell": cell})
		return
	if map.removed_trees.erase(cell):
		_sim.paths.tree_changed(cell)
		_sim.events.trees_grown.emit(PackedInt32Array([cell]))


## Rebuilds the reserved trees after loading a game.
func after_load() -> void:
	_reserved.clear()
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if b.target >= 0:
			_reserved[b.target] = b.id
