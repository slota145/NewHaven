class_name LogisticsSystem
extends RefCounted
## Carrying goods (M10, decision D4): people take what buildings made to the nearest store and bring them what
## they need. The time is the time of the walk, so the distance to a store matters.
## Who carries: porters employed in storehouses, and grown-ups without a job. When a building stands because
## nobody comes, its own workers go themselves (and do not work meanwhile), so nothing is ever stuck for good.
## Until there is a storehouse, the camp is the store. All stores share one stock of the settlement; goods in
## buildings and in people's hands are not in it.

## Smaller loads wait for more, unless the building stands or the day is ending.
const MIN_LOAD := 3
const TIDY_FROM := 17 * 60
## Ticks between looking at buildings that stand.
const HELP_EVERY := 10
## Metres of walking a load is worth more: by the building's priority, and when it stands.
const PRIORITY_METRES := 20.0
const URGENT_METRES := 60.0

## Trips under way: person id -> trip.
var hauls: Dictionary[int, Haul] = {}
## Goods move at once, without people (tests of other systems).
var instant := false

var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func step() -> void:
	if instant:
		_move_all()
	elif _sim.tick % HELP_EVERY == 0 and working_hours():
		_call_help()


func working_hours() -> bool:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	return minute >= _sim.balance.work_start_minute and minute < _sim.balance.work_end_minute


# --- stores -------------------------------------------------------------------------------------------------

func stores() -> Array[Building]:
	var out: Array[Building] = []
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if b.done and def and def.store:
			out.append(b)
	return out


func camp_is_store() -> bool:
	return stores().is_empty()


## The cell where goods are handed over in the store nearest to a cell.
func store_near(cell: int) -> int:
	var best := _nearest_store(cell)
	return best if best >= 0 else _sim.routine.camp()


func _nearest_store(cell: int) -> int:
	var best := -1
	var best_d := INF
	for b: Building in stores():
		var door := _sim.routine.door_cell(b)
		var d := _metres(cell, door)
		if d < best_d:
			best = door
			best_d = d
	return best


## Metres in a straight line from a cell to the nearest store (-1 = no store and no camp yet). For the UI:
## changes nothing.
func store_distance(cell: int) -> float:
	var store := _nearest_store(cell)
	if store < 0:
		store = _sim.routine.campfire
	return _metres(cell, store) if store >= 0 else -1.0


# --- trips --------------------------------------------------------------------------------------------------

## Finds the best trip for the person and takes it on. only: the one building to help (0 = any).
func take_job(c: Citizen, only := 0) -> bool:
	var h := _best(c.cell, only) if not instant else null
	if h == null:
		return false
	hauls[c.id] = h
	return true


## The person stands somewhere on their trip: loads or unloads if this is the place. Returns the cell to walk
## to next, or -1 when the trip is over.
func next_cell(c: Citizen) -> int:
	var h: Haul = hauls[c.id]
	var b: Building = _sim.buildings.buildings.get(h.building_id)
	if not h.loaded:
		if b == null:
			hauls.erase(c.id)
			return -1
		var door := _sim.routine.door_cell(b)
		var source := store_near(door) if h.deliver else door
		if c.cell != source:
			return source
		_load(h, b)
		if h.count <= 0:
			hauls.erase(c.id)
			return -1
	if h.deliver and b == null:
		h.deliver = false
	var goal := _sim.routine.door_cell(b) if h.deliver else store_near(c.cell)
	if c.cell != goal:
		return goal
	if h.deliver:
		b.input[h.good] = b.input.get(h.good, 0) + h.count
	else:
		_sim.stockpile.add(h.good, h.count)
	hauls.erase(c.id)
	return -1


## How many of the building's workers are away carrying.
func away_from(building_id: int) -> int:
	var n := 0
	for id: int in hauls:
		if _sim.population.citizens[id].workplace_id == building_id:
			n += 1
	return n


## Goods in people's hands.
func carried() -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for id: int in hauls:
		var h := hauls[id]
		if h.loaded:
			out[h.good] = out.get(h.good, 0) + h.count
	return out


## The promise becomes a load: as much as there really is (and some more, if more has been made meanwhile).
func _load(h: Haul, b: Building) -> void:
	if h.deliver:
		h.count = mini(h.count, _sim.stockpile.amount(h.good))
		_sim.stockpile.add(h.good, -h.count)
	else:
		var there: int = b.output.get(h.good, 0)
		var others := _promised(b.id, h.good, false) - h.count
		h.count = clampi(there - others, mini(h.count, there), mini(_sim.balance.carry_capacity, there))
		b.output[h.good] = there - h.count
	h.loaded = true


func _best(from: int, only: int) -> Haul:
	var best: Haul = null
	var best_score := INF
	var late := _sim.calendar.minute_of_day(_sim.tick) >= TIDY_FROM
	var capacity := _sim.balance.carry_capacity
	for id: int in _sim.buildings.buildings:
		if only and id != only:
			continue
		var b: Building = _sim.buildings.buildings[id]
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if not b.done or def == null or not def.produces():
			continue
		var door := -1
		var store := -1
		for deliver: bool in [false, true]:
			if deliver and (b.paused or b.wanted_workers <= 0):
				continue
			var recipe := def.recipe_inputs if deliver else def.recipe_outputs
			for good: StringName in recipe:
				var count := 0
				var urgent := false
				if deliver:
					var coming: int = b.input.get(good, 0) + _promised(id, good, true)
					urgent = coming < recipe[good]
					count = mini(ProductionSystem.buffer_limit(def, recipe, good) - coming,
						_sim.stockpile.amount(good) - _promised_stock(good))
				else:
					count = b.output.get(good, 0) - _promised(id, good, false)
					urgent = b.status == ProductionSystem.Status.OUTPUT_FULL
				count = mini(count, capacity)
				if count <= 0 or (count < MIN_LOAD and not urgent and not (late and not deliver) and not b.paused):
					continue
				if door < 0:
					door = _sim.routine.door_cell(b)
					store = store_near(door)
				var score := _metres(from, store if deliver else door) + _metres(door, store) \
					- b.priority * PRIORITY_METRES - (URGENT_METRES if urgent else 0.0)
				if score < best_score:
					best_score = score
					best = Haul.new()
					best.good = good
					best.count = count
					best.building_id = id
					best.deliver = deliver
	return best


## Goods others are already coming for (or bringing) in this building.
func _promised(building_id: int, good: StringName, deliver: bool) -> int:
	var n := 0
	for id: int in hauls:
		var h := hauls[id]
		if h.building_id == building_id and h.deliver == deliver and h.good == good and (deliver or not h.loaded):
			n += h.count
	return n


## Goods in the stock that somebody is coming for.
func _promised_stock(good: StringName) -> int:
	var n := 0
	for id: int in hauls:
		var h := hauls[id]
		if h.deliver and not h.loaded and h.good == good:
			n += h.count
	return n


## Buildings that stand for want of transport send one of their own.
func _call_help() -> void:
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if not needs_help(b) or _best(_sim.routine.door_cell(b), id) == null:
			continue
		for c: Citizen in _sim.workforce.workers_of(id):
			if c.walk == null and not hauls.has(c.id) and c.act != Citizen.Act.HOME:
				_sim.routine.replan(c)
				break


## The building stands and its own people could do something about it.
func needs_help(b: Building) -> bool:
	return b.status == ProductionSystem.Status.OUTPUT_FULL or b.status == ProductionSystem.Status.NO_INPUT


func _move_all() -> void:
	var stock := _sim.stockpile
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if not b.done or def == null or not def.produces():
			continue
		for good: StringName in b.output:
			stock.add(good, b.output[good])
			b.output[good] = 0
		if b.paused:
			continue
		for good: StringName in def.recipe_inputs:
			var want: int = ProductionSystem.buffer_limit(def, def.recipe_inputs, good) - b.input.get(good, 0)
			var part := clampi(want, 0, stock.amount(good))
			stock.add(good, -part)
			b.input[good] = b.input.get(good, 0) + part


@warning_ignore("integer_division")
func _metres(a: int, b: int) -> float:
	var size := _sim.region.size
	return Vector2(a % size, a / size).distance_to(Vector2(b % size, b / size))


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var list: Array = []
	for id: int in hauls:
		var d := hauls[id].to_dict()
		d["who"] = id
		list.append(d)
	return {"hauls": list}


func from_dict(d: Dictionary) -> void:
	hauls.clear()
	for e: Dictionary in d.get("hauls", []):
		hauls[int(e["who"])] = Haul.from_dict(e)
