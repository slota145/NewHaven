class_name ProductionSystem
extends RefCounted
## Recipes (docs/ARCHITECTURE.md, section 3): a building takes its recipe inputs from its input buffer, works
## for the recipe time and puts the outputs into its output buffer. Work goes only in working hours and is
## counted in worker-minutes, so fewer workers work slower (who works where: WorkforceSystem).
## Harvesting buildings take from the land: a woodcutter cuts the nearest free tree within its radius. In the
## middle of the work it falls, then it is cut up, and somebody carries the logs to the hut: only there they
## count as wood. Trees grow back after some days. Fishers catch their fish themselves (RoutineSystem); here is only the state. Where the goods come from and go to is logistics' job, not this one.

enum Status { NONE, WORKING, NO_INPUT, NO_TREES, OUTPUT_FULL, PAUSED, OFF_HOURS, NO_WORKERS, CLOSED, NO_ORDER, LAUNCH, NO_CUTTER, NO_PIER, SMALL_CREW, NO_GAME, OFF_SEASON, GROWING, FALLOW, NO_HENS, NO_SHEEP, NO_PIGS, NO_COWS, WINTERING, NO_HORSES, SHIP_COMES, WOOD_KEPT }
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
	Status.NO_ORDER: "Czeka na zamówienie",
	Status.LAUNCH: "Gotowy do wodowania!",
	Status.NO_CUTTER: "Brak wolnego kutra — zamów go w stoczni",
	Status.NO_PIER: "Kuter nie ma miejsca przy pomoście, do którego da się dojść",
	Status.SMALL_CREW: "Za mała załoga — trzeba co najmniej 2 osób",
	Status.NO_GAME: "W okolicy nie ma teraz zwierzyny do upolowania",
	Status.OFF_SEASON: "Nic teraz nie dojrzewa w zasięgu",
	Status.GROWING: "Rośnie",
	Status.FALLOW: "Czeka na siew",
	Status.NO_HENS: "Czeka na pierwsze kury",
	Status.NO_SHEEP: "Czeka na pierwsze owce",
	Status.NO_PIGS: "Czeka na pierwsze świnie",
	Status.NO_COWS: "Czeka na pierwsze krowy",
	Status.NO_HORSES: "Czeka na pierwsze konie",
	Status.SHIP_COMES: "Czeka, aż okręt stanie na pochylni",
	Status.WOOD_KEPT: "Zostawia drewno na budowę",
	Status.WINTERING: "Pszczoły zimują w ulach",
}
## Statuses that need the player's attention (the view marks the building).
const PROBLEMS: Array[Status] = [Status.NO_INPUT, Status.NO_TREES, Status.OUTPUT_FULL, Status.NO_WORKERS, Status.NO_CUTTER, Status.NO_PIER, Status.SMALL_CREW, Status.NO_GAME]
## Ticks between searches for a tree when there was none.
const SEARCH_EVERY := 30
const MIN_BUFFER := 24
## Part of the work on a tree after which it falls; the rest is cutting it up.
const FELL_AT := 0.55
const BEES := &"bees"
const SALT := &"salt"
const REGROW_EVENT := &"tree_regrow"

var _sim: Simulation
## Kinds of buildings that simply make something from something.
var _plain: Dictionary[StringName, bool] = {}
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
		if def == null or not def.works():
			continue
		b.status = _build_ship(b, def, working_hours) if def.slip else _work(b, def, working_hours)


## Total work (worker-minutes) one cycle needs.
static func cycle_work(b: Building, def: BuildingDef) -> int:
	return roundi(def.recipe_time * def.workers * share(b, def))


## How large a field is against the one its definition describes (1 for buildings and pastures).
static func share(b: Building, def: BuildingDef) -> float:
	return 1.0 if b.cells.is_empty() or def.pasture else float(b.cells.size()) / (def.footprint.x * def.footprint.y)


## Work places at full staff: a field has them by its area.
static func staff(b: Building, def: BuildingDef) -> int:
	return maxi(roundi(def.workers * share(b, def)), 1) if def.workers else 0


## Goods one cycle gives.
static func outputs(b: Building, def: BuildingDef) -> Dictionary[StringName, int]:
	if b.cells.is_empty() or def.pasture:
		return def.recipe_outputs if b.recipe == 0 else def.second_outputs if b.recipe == 1 else def.third_outputs if b.recipe == 2 else def.fourth_outputs
	if def.garden:
		return Crops.harvest(b)
	var out: Dictionary[StringName, int] = {}
	for good: StringName in def.recipe_outputs:
		out[good] = maxi(roundi(def.recipe_outputs[good] * share(b, def)), 1)
	return out


## All goods somebody may fetch from there, with what one cycle gives of each.
static func made(b: Building, def: BuildingDef) -> Dictionary[StringName, int]:
	if def.second_outputs.is_empty():
		return outputs(b, def)
	return def.recipe_outputs.merged(def.second_outputs).merged(def.third_outputs).merged(def.fourth_outputs)


## 0..1 progress of the current cycle.
static func progress(b: Building, def: BuildingDef) -> float:
	if not b.cycle_active or def == null or cycle_work(b, def) == 0:
		return 0.0
	if def.sown():
		return Farming.progress(b, def)
	return clampf(float(b.work) / cycle_work(b, def), 0.0, 1.0)


## The same, running smoothly between the ticks (alpha: 0..1 of a tick), for the view.
static func smooth_progress(b: Building, def: BuildingDef, alpha: float) -> float:
	if not b.cycle_active or def == null or cycle_work(b, def) == 0:
		return 0.0
	var steady := alpha * b.workers if b.status == Status.WORKING else 0.0
	if def.sown():
		return minf(Farming.progress(b, def, steady), 0.9999)
	return clampf((b.work + steady) / cycle_work(b, def), 0.0, 0.9999)


## How many goods a full buffer holds: some cycles, but always enough for people to carry a good load.
static func buffer_limit(def: BuildingDef, recipe: Dictionary[StringName, int], good: StringName) -> int:
	return maxi(recipe.get(good, 0) * maxi(def.buffer_cycles, 1), MIN_BUFFER)


## What a building wants brought to it now, for one cycle.
static func needs(b: Building, def: BuildingDef) -> Dictionary[StringName, int]:
	if def.slip:
		if _stages_to_begin(b) == 0:
			return {}
		return ShipOrder.stage_cost(b, def)
	var all := def.recipe_inputs if def.second_inputs.is_empty() else def.recipe_inputs.merged(def.second_inputs).merged(def.third_inputs if casts(b, def) else {} as Dictionary[StringName, int]).merged(def.fourth_inputs)
	return all if def.extra_inputs.is_empty() else all.merged(def.extra_inputs)


## The third recipe may be made now: guns are cast only when somebody waits for one (Battery).
static func casts(b: Building, def: BuildingDef) -> bool:
	return b.casting or not def.third_outputs.has(Battery.GUN)


## How much of a good it keeps ready: a shipyard only what the ordered ship still needs.
static func wanted(b: Building, def: BuildingDef, good: StringName) -> int:
	if def.slip:
		return ShipOrder.stage_cost(b, def).get(good, 0) * mini(_stages_to_begin(b), maxi(def.buffer_cycles, 1))
	if Poultry.keeps(def):
		return Poultry.GRAIN_KEPT
	if def.tavern:
		return TavernLife.wanted(good)
	if def.bath:
		return BathLife.KEEP
	if def.market:
		return FishMarket.KEEP
	if def.extra_inputs.has(good):
		return def.extra_inputs[good]
	if not def.inner_goods.is_empty():
		return BlackPowder.DUNG_KEPT if good == BlackPowder.DUNG else [def.recipe_inputs, def.second_inputs, def.third_inputs, def.fourth_inputs].map(func(r: Dictionary[StringName, int]) -> int: return r.get(good, 0)).max() * 3
	if def.third_outputs.has(Battery.GUN) and def.third_inputs.has(good) and not def.recipe_inputs.has(good):
		return def.third_inputs[good]
	if not def.recipe_inputs.has(good):
		return maxi(maxi(def.second_inputs.get(good, 0), def.third_inputs.get(good, 0)), def.fourth_inputs.get(good, 0)) * 3
	if def.id == &"sawmill" and good == TimberReserve.WOOD:
		return TimberReserve.AT_MILL
	return buffer_limit(def, def.recipe_inputs, good)


## Stages of the ordered ship whose timber has not been used yet.
static func _stages_to_begin(b: Building) -> int:
	return b.order.stages() - b.order.stage - (1 if b.cycle_active else 0) if b.order and not b.order.called_off else 0


## One stage after another, each from its own timber.
func _build_ship(b: Building, def: BuildingDef, working_hours: bool) -> Status:
	if b.order == null:
		return Status.NO_ORDER
	if b.order.ready():
		return Status.LAUNCH
	if b.order.waits:
		return Status.SHIP_COMES
	if b.paused:
		return Status.PAUSED
	if b.wanted_workers <= 0:
		return Status.CLOSED
	if b.workers <= 0:
		return Status.NO_WORKERS
	if not b.cycle_active:
		var cost := ShipOrder.stage_cost(b, def)
		if not _enough(b, cost):
			return Status.NO_INPUT
		for good: StringName in cost:
			b.input[good] -= cost[good]
		b.cycle_active = true
		b.work = 0
	if not working_hours:
		return Status.OFF_HOURS
	b.work += _hands(b, def)
	if b.work >= cycle_work(b, def):
		b.order.stage += 1
		b.cycle_active = false
		b.work = 0
	return Status.WORKING


## Those out carrying goods do not work meanwhile, in winter some have to blow into their hands, and who had
## a merry evening gets on a little faster, just as those with good tools do (ToolKits). A smith who shoes a horse does nothing else.
func _hands(b: Building, def: BuildingDef) -> int:
	var out := maxi(b.workers - _away.get(b.id, 0) - _sim.coats.numb(b, def) - _sim.horse_shoes.busy(b.id), 0)
	return out + mini(_sim.tavern.brisk(b), out) + _sim.tool_kits.extra(b, out)


func _work(b: Building, def: BuildingDef, working_hours: bool) -> Status:
	if def.sown():
		return _sim.farming.work(b, def, working_hours, _hands(b, def))
	if b.paused:
		return Status.PAUSED
	if b.wanted_workers <= 0:
		return Status.CLOSED
	if b.workers <= 0:
		return Status.NO_WORKERS
	if def.tavern:
		return _sim.tavern.status(b)
	if def.bath:
		return _sim.bath.status(b)
	if def.market:
		return _sim.market.status(b)
	if def.office:
		return _sim.office.status(b)
	if def.watch:
		return _sim.watch.status(b)
	if def.battery:
		return _sim.battery.status(b)
	if not _plain.has(def.id):
		_plain[def.id] = not (SeaFishing.fishes(def) or def.harvest == &"fish" or Hunting.hunts_here(def) or ForageSystem.gathers(def)
			or Poultry.keeps(def) or _sim.herder(def) != null)
	if def.harvest == BEES and _sim.calendar.season(_sim.tick) == 3:
		return Status.WINTERING
	if _plain[def.id]:
		return _make(b, def, working_hours)
	if SeaFishing.fishes(def):
		b.cycle_active = false
		if fish_full(b, def):
			return Status.OUTPUT_FULL
		var state := _sim.fleet.fishing.status(b)
		return Status.OFF_HOURS if state == Status.WORKING and not working_hours else state
	if def.harvest == &"fish":
		b.cycle_active = false
		return Status.OUTPUT_FULL if fish_full(b, def) else Status.WORKING if working_hours else Status.OFF_HOURS
	if Hunting.hunts_here(def):
		b.cycle_active = false
		if _sim.hunting.full(b):
			return Status.OUTPUT_FULL
		if not working_hours:
			return Status.OFF_HOURS
		return Status.NO_GAME if _sim.hunting.nothing_found(b) else Status.WORKING
	if ForageSystem.gathers(def):
		b.cycle_active = false
		if _sim.forage.full(b):
			return Status.OUTPUT_FULL
		if not working_hours:
			return Status.OFF_HOURS
		if (_sim.tick + b.id) % SEARCH_EVERY != 0 and b.status in [Status.WORKING, Status.OFF_SEASON]:
			return b.status  # looking around takes time
		return Status.WORKING if _sim.forage.anything(b) else Status.OFF_SEASON
	if Poultry.keeps(def):
		b.cycle_active = false
		if Poultry.full(b):
			return Status.OUTPUT_FULL
		if b.flock == null or b.flock.hens.is_empty():
			return Status.NO_HENS
		return Status.WORKING if working_hours else Status.OFF_HOURS
	var herder := _sim.herder(def)
	if herder:
		b.cycle_active = false
		if herder.stuffed(b):
			return Status.OUTPUT_FULL
		if b.herd == null or b.herd.coming != FarmHerd.Coming.HOME:
			return herder.awaited
		return Status.WORKING if working_hours else Status.OFF_HOURS
	return Status.OFF_HOURS


## A workshop that turns goods (or trees) into others.
func _make(b: Building, def: BuildingDef, working_hours: bool) -> Status:
	if not b.cycle_active:
		var recipe := def.recipe_inputs
		if not def.second_inputs.is_empty():
			# the recipes take turns as far as they can be made
			var all_ways := def.recipes()
			for i: int in range(1, all_ways.size() + 1):
				var next := (b.recipe + i) % all_ways.size()
				if next == 2 and not casts(b, def) or not b.arming and (all_ways[next][1].has(GearSystem.ARMS) or all_ways[next][1].has(GearSystem.GAMBESON)):
					continue
				recipe = all_ways[next][0]
				if _enough(b, recipe) and not _dug_enough(b, def, recipe, all_ways[next][1]):
					b.recipe = next
					break
		if not _enough(b, recipe) or not def.second_inputs.is_empty() and _dug_enough(b, def, recipe, outputs(b, def)):
			return Status.WOOD_KEPT if _sim.timber.holds_back(def) else Status.NO_INPUT
		if not _output_room(b, def):
			return Status.OUTPUT_FULL
		for good: StringName in recipe:
			b.input[good] -= recipe[good]
		b.cycle_active = true
		b.work = 0
	if def.harvest == &"tree" and not _has_target(b, def):
		return Status.NO_TREES
	if not working_hours:
		return Status.OFF_HOURS
	if def.pit and _sim.powder.blasting(b, progress(b, def)):
		return Status.WORKING
	var all := cycle_work(b, def)
	b.work = mini(b.work + _hands(b, def), all)
	if def.harvest == &"tree":
		return _cut(b, def, all)
	if b.work < all:
		return Status.WORKING
	if not _output_room(b, def):
		return Status.OUTPUT_FULL
	_finish(b, def)
	return Status.WORKING


## What costs nothing and is only used up there (clay) is not dug for a store: enough of it lies ready.
static func _dug_enough(b: Building, def: BuildingDef, recipe: Dictionary[StringName, int], gives: Dictionary[StringName, int]) -> bool:
	var own := needs(b, def)
	for good: StringName in gives:
		if not recipe.is_empty() and good not in def.inner_goods:
			return false
		if not own.has(good) or b.input.get(good, 0) < wanted(b, def, good):
			return false
	return true


static func _enough(b: Building, recipe: Dictionary[StringName, int]) -> bool:
	for good: StringName in recipe:
		if b.input.get(good, 0) < recipe[good]:
			return false
	return true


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
	var own := needs(b, def)
	for good: StringName in made:
		var n := _sim.gifts.add(b, made[good])
		if own.has(good):
			# what it needs itself for another recipe stays there
			var kept := n if good in def.inner_goods else clampi(wanted(b, def, good) - b.input.get(good, 0), 0, n)
			b.input[good] = b.input.get(good, 0) + kept
			n -= kept
		b.output[good] = b.output.get(good, 0) + n
	b.cycle_active = false
	b.work = 0
	if made.has(BlackPowder.GOOD):
		_sim.powder.made(b)
	if made.has(Battery.GUN):
		_sim.battery.cast()


## The work on a tree: it falls and leaves the tree's place only when somebody stands there with the axe.
func _cut(b: Building, def: BuildingDef, all: int) -> Status:
	var fall := roundi(all * FELL_AT)
	if b.felled_tick < 0 and b.work >= fall:
		b.work = fall
		if _at_tree(b) == null:
			return Status.WORKING
		b.felled_tick = _sim.tick
		fell(b.target)
	if b.work < all:
		return Status.WORKING
	if not _output_room(b, def):
		return Status.OUTPUT_FULL
	var c := _at_tree(b, b.target)
	if c:
		c.wood = _sim.gifts.add(b, outputs(b, def)[&"wood"])
		b.cycle_active = false
		b.work = 0
		release(b)
		_sim.routine.bring_wood(c, b)
	return Status.WORKING


## A tree goes down; some days later there is a new one, unless the player wanted it away.
func fell(cell: int) -> void:
	var for_good := _sim.forestry.felled(cell)
	_sim.region.removed_trees[cell] = true
	_sim.paths.tree_changed(cell)
	_sim.events.trees_removed.emit(PackedInt32Array([cell]))
	if not for_good:
		_sim.scheduler.schedule(_sim.tick + _sim.balance.tree_regrow_days * GameCalendar.MINUTES_PER_DAY,
			REGROW_EVENT, {"cell": cell})


## Somebody of the building who stands at its tree now (null = nobody); turn: which one, when there are more.
func _at_tree(b: Building, turn := 0) -> Citizen:
	var there: Array[Citizen] = []
	for c: Citizen in _sim.workforce.workers_of(b.id):
		if c.act == Citizen.Act.CHOP and c.walk == null and c.building_id == b.id and c.wood == 0:
			var d := Walk.centre(c.cell, _sim.region.size) - Walk.centre(b.target, _sim.region.size)
			if d.length() < 1.5:
				there.append(c)
	return null if there.is_empty() else there[turn % there.size()]


## 0..1 how far the tree is cut through, or once it lies, cut up.
static func cut_share(b: Building, def: BuildingDef) -> float:
	var all := cycle_work(b, def)
	var fall := roundi(all * FELL_AT)
	return clampf(float(b.work) / fall, 0.0, 1.0) if b.felled_tick < 0 else clampf(float(b.work - fall) / maxi(all - fall, 1), 0.0, 1.0)


## Keeps a tree to cut: the chosen one while it stands, else the nearest free one in range.
func _has_target(b: Building, def: BuildingDef) -> bool:
	if b.target >= 0 and b.felled_tick < 0 and b.target != _sim.governor.tree and _sim.region.has_tree(b.target) and not _sim.park.has(b.target):
		return true
	if b.felled_tick >= 0:
		if b.target >= 0 and _sim.buildings.at(_pos(b.target)) == 0 and not _sim.roads.has(b.target):
			return true
		b.work = 0  # something was built where it lay
	release(b)
	# with no trees around, look again only now and then: the search is slow
	if b.status == Status.NO_TREES and (_sim.tick + b.id) % SEARCH_EVERY != 0:
		return false
	var cell := _sim.forestry.nearest_marked(centre(b), def.work_radius)
	if cell < 0:
		cell = nearest_tree(centre(b), def.work_radius)
	if cell < 0:
		return false
	b.target = cell
	_reserved[cell] = b.id
	return true


## Gives up the tree a building had chosen (it is demolished or its tree is gone).
func release(b: Building) -> void:
	if b.target >= 0 and _reserved.get(b.target, 0) == b.id:
		_reserved.erase(b.target)
		_sim.forestry.version += 1  # the last stumps of a clearing go
	b.target = -1
	b.felled_tick = -1


@warning_ignore("integer_division")
func _pos(cell: int) -> Vector2i:
	return Vector2i(cell % _sim.region.size, cell / _sim.region.size)


## Cells of cut trees that will grow again and with nothing built there or trodden over (for the view).
func stumps() -> PackedInt32Array:
	var out := PackedInt32Array()
	for data: Dictionary in _sim.scheduler.planned(REGROW_EVENT):
		var cell := int(data["cell"])
		if _sim.buildings.at(_pos(cell)) == 0 and not _sim.roads.has(cell) and not _sim.paths.levels.has(cell):
			if _sim.forestry.may_regrow(cell):
				out.append(cell)
	return out


func is_reserved(cell: int) -> bool:
	return _reserved.has(cell)


static func centre(b: Building) -> Vector2:
	return b.middle()


## Nearest standing tree not chosen by another woodcutter (cell index, -1 = none).
func nearest_tree(from: Vector2, radius: int) -> int:
	var map := _sim.region
	var corner := Vector2i(floori(from.x), floori(from.y))
	for d: Vector2i in _ring(from - Vector2(corner), radius):
		var x := corner.x + d.x
		var z := corner.y + d.y
		if map.in_bounds(x, z):
			var cell := map.index(x, z)
			if map.has_tree(cell) and not _reserved.has(cell) and not _sim.park.has(cell) and not _sim.forestry.claimed(cell):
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
## Those a woodcutter may fell; parked: those in the park instead.
func trees_in_radius(from: Vector2, radius: int, parked := false) -> int:
	var map := _sim.region
	var count := 0
	for z: int in range(floori(from.y) - radius, floori(from.y) + radius + 1):
		for x: int in range(floori(from.x) - radius, floori(from.x) + radius + 1):
			if map.in_bounds(x, z) and Vector2(x + 0.5, z + 0.5).distance_squared_to(from) < radius * radius \
					and map.has_tree(map.index(x, z)) and _sim.park.has(map.index(x, z)) == parked:
				count += 1
	return count


func _on_regrow(event: Dictionary) -> void:
	var cell := int(event["data"]["cell"])
	var map := _sim.region
	if not _sim.forestry.may_regrow(cell):
		return
	@warning_ignore("integer_division")
	if _sim.buildings.at(Vector2i(cell % map.size, cell / map.size)) != 0 or _sim.roads.has(cell):
		return  # something was built there meanwhile
	if _sim.paths.levels.has(cell) or _reserved.has(cell) or _sim.gardens.cells.has(cell) or _sim.governor.trunks.has(cell):  # a path leads there, somebody has a garden or the old one still lies there: look again tomorrow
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
