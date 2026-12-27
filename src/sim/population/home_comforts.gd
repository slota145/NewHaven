class_name HomeComforts
extends RefCounted
## What families do with goods from far away: they glaze their windows and plant a fruit tree in the garden. Somebody of
## the family fetches the thing from the store and brings it home; in autumn they carry the apples of the tree to the store.
## In a house with glass windows it is so warm that people without a coat do not feel the cold until noon.

const GLASS := &"glass"
const SEEDLINGS := &"seedlings"
const FRUIT := &"apples"
const PANES := 2
const APPLES := 8
## Days until the tree bears, and ticks of work at home.
const GROWS := 8
const WORK_TICKS := 24
const FROM := 7 * 60
const UNTIL := 18 * 60
## So many at once at most, so that no crowd gathers at the store.
const AT_ONCE := 2
const WARM_UNTIL := 13 * 60

## Houses with glass windows.
var glazed: Dictionary[int, bool] = {}
## House -> when the tree was planted, and the year of its last harvest.
var trees: Dictionary[int, int] = {}
var picked: Dictionary[int, int] = {}
var _told: Dictionary[StringName, bool] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## Once an hour: what belonged to houses and gardens that are gone is gone too.
func step() -> void:
	if _sim.tick % 60:
		return
	for house: int in glazed.keys():
		if not _sim.buildings.buildings.has(house):
			glazed.erase(house)
	for house: int in trees.keys():
		if not _sim.gardens.plots.has(house):
			trees.erase(house)
			picked.erase(house)


func warm(c: Citizen) -> bool:
	if glazed.is_empty() or _sim.calendar.minute_of_day(_sim.tick) >= WARM_UNTIL:
		return false
	var home := _sim.population.home_of(c)
	return home != null and glazed.has(home.id)


## How far a tree has grown (0..1), -1 = none.
func grown(house: int) -> float:
	return clampf((_sim.tick - trees[house]) / float(GROWS * GameCalendar.MINUTES_PER_DAY), 0.0, 1.0) if trees.has(house) else -1.0


func ripe(house: int) -> bool:
	return grown(house) >= 1.0 and _sim.calendar.season(_sim.tick) == 2 and picked.get(house, -1) != _sim.calendar.year(_sim.tick)


# --- people -------------------------------------------------------------------------------------------------

## Sends somebody on such an errand, if there is one for their family.
func fetch(c: Citizen, minute: int) -> bool:
	if c.stage == Citizen.Stage.CHILD or minute < FROM or minute >= UNTIL:
		return false
	if _sim.stockpile.amount(GLASS) < PANES and _sim.stockpile.amount(SEEDLINGS) < 1 and trees.is_empty():
		return false
	var home := _sim.population.home_of(c)
	if home == null or not home.done or home.adding or not _sim.shoes._free(c):
		return false
	var good := _wish(home)
	if good == &"":
		return false
	var others := 0
	for o: Citizen in _sim.population.citizens.values():
		if o.errand != &"" and o.errand != FishMarket.FISH:
			others += 1
			if others >= AT_ONCE or o.building_id == home.id:
				return false
	c.errand = good
	c.errand_n = 0
	return _next(c, home)


func _wish(home: Building) -> StringName:
	if ripe(home.id):
		return FRUIT
	if not glazed.has(home.id) and _sim.stockpile.amount(GLASS) >= PANES:
		return GLASS
	if _sim.gardens.plots.has(home.id) and not trees.has(home.id) and _sim.calendar.season(_sim.tick) != 3 and _sim.stockpile.amount(SEEDLINGS) > 0:
		return SEEDLINGS
	return &""


## Goes on with the errand; false = it is over.
func go_on(c: Citizen) -> bool:
	if c.errand == &"":
		return false
	var home: Building = _sim.buildings.buildings.get(c.building_id)
	if home == null or not home.done:
		_give_back(c)
		return false
	return _next(c, home)


## Where the thing is fetched (first) and where it goes (then).
func _next(c: Citizen, home: Building) -> bool:
	var at_home := _sim.routine.door_cell(home)
	if c.errand != GLASS:
		if not _sim.gardens.plots.has(home.id):
			_give_back(c)
			return false
		at_home = _sim.gardens.inside(_sim.gardens.plots[home.id])
	var fruit := c.errand == FRUIT
	var goal := at_home if fruit == (c.errand_n == 0) else _sim.logistics.store_near(c.cell)
	if c.cell != goal:
		if goal < 0 or not _sim.gardens.cells.has(goal) and not _sim.gardens.cells.has(c.cell) and not _sim.routine.dry_way(c.cell, goal):
			_give_back(c)
			return false
		_sim.routine.stay(c, Citizen.Act.ERRAND, goal, 1, home.id)
		return true
	if c.errand_n == 0:
		if not _take(c, home):
			c.errand = &""
			return false
		return _next(c, home)
	return _arrived(c, home)


func _take(c: Citizen, home: Building) -> bool:
	if _wish(home) != c.errand:
		return false
	if c.errand == FRUIT:
		picked[home.id] = _sim.calendar.year(_sim.tick)
		c.errand_n = APPLES
	else:
		c.errand_n = PANES if c.errand == GLASS else 1
		_sim.stockpile.add(c.errand, -c.errand_n)
	return true


func _arrived(c: Citizen, home: Building) -> bool:
	var what := c.errand
	if what == FRUIT:
		_give_back(c)
		return false
	c.errand = &""
	c.errand_n = 0
	if what == GLASS:
		glazed[home.id] = true
	else:
		trees[home.id] = _sim.tick
	if not _told.has(what):
		_told[what] = true
		_sim.chronicle.add(&"first_glass" if what == GLASS else &"first_tree", [c.family_name])
	_sim.routine.stay(c, Citizen.Act.ERRAND, c.cell, WORK_TICKS, home.id)
	return true


func _give_back(c: Citizen) -> void:
	_sim.stockpile.add(c.errand, c.errand_n)
	c.errand = &""
	c.errand_n = 0


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var list: Array = []
	for house: int in trees:
		list.append([house, trees[house], picked.get(house, -1)])
	return {"glazed": glazed.keys(), "trees": list, "told": _told.keys()}


func from_dict(d: Dictionary) -> void:
	glazed.clear()
	trees.clear()
	picked.clear()
	_told.clear()
	for id: Variant in d.get("glazed", []):
		glazed[int(id)] = true
	for e: Array in d.get("trees", []):
		trees[int(e[0])] = int(e[1])
		if int(e[2]) >= 0:
			picked[int(e[0])] = int(e[2])
	for what: Variant in d.get("told", []):
		_told[StringName(what)] = true
