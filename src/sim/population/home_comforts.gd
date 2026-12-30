class_name HomeComforts
extends RefCounted
## What families do with goods from far away: they glaze their windows and plant a fruit tree in the garden. Somebody of
## the family fetches the thing from the store and brings it home; in autumn they carry the apples of the tree to the store.
## In a house with glass windows it is so warm that people without a coat do not feel the cold until noon.
## With goods from the pottery they do more: dishes of their own, in which supper goes further until the last jug is broken,
## and a roof of glazed tiles, when the player chooses a colour (TileRoofCommand): the family carries the bricks and tiles
## home, a few at a time. Under such a roof it is as warm as behind glass, and with both of them all day long. Walls of bricks
## (BuildingDef.bricks) keep warm like one of these.
## A jug of oil makes supper go further as well, and a little lamp burns in the window; with soap every washing day is a
## feast of bubbles, after which the whole family goes to work in a good mood (as after an evening at the inn).
## With a sack of blue from the dye house they paint their door and shutters, once and for good. Flies do not like blue, so in
## the warm half of the year supper keeps better there.

const GLASS := &"glass"
const SEEDLINGS := &"seedlings"
const FRUIT := &"apples"
const PANES := 2
const POTS := &"pots"
const BRICKS := &"bricks"
## Dishes for one house, days until they are broken, and the part of supper that no longer sticks to the pot.
const DISHES := 2
const DISH_DAYS := 24
const SAVED := 6  # one portion in so many
## One jug or one bar for each family lasts so many days.
const OIL := &"oil"
const SOAP := &"soap"
## A little bag of spices in the chest keeps the moths away: a winter coat lasts half as long again. Every day it is spared
## by so many ticks.
const SACHETS := &"sachets"
const SPARED := 8 * 60
const DYE := &"blue_dye"
const USED_UP := 12
## When clean clothes are put on, on a washing day.
const FRESH_AT := 6 * 60
## Tiles for one roof, and how many somebody carries at once.
const ROOF := 12
const LOAD := 4
const ROOFS: Array[StringName] = [&"red", &"blue", &"green"]
const APPLES := 8
## Days until the tree bears, and ticks of work at home.
const GROWS := 8
const WORK_TICKS := 24
const FROM := 7 * 60
const UNTIL := 18 * 60
## So many at once at most, so that no crowd gathers at the store.
const AT_ONCE := 2
const WARM_UNTIL := 13 * 60
const FIRST: Dictionary[StringName, StringName] = {GLASS: &"first_glass", SEEDLINGS: &"first_tree", POTS: &"first_pots", BRICKS: &"first_roof", OIL: &"first_oil", SOAP: &"first_soap", SACHETS: &"first_sachets", DYE: &"first_blue_doors"}

## Houses with glass windows.
var glazed: Dictionary[int, bool] = {}
## And those with a blue door.
var painted: Dictionary[int, bool] = {}
## House -> when the tree was planted, and the year of its last harvest.
var trees: Dictionary[int, int] = {}
var picked: Dictionary[int, int] = {}
## House -> when its dishes will be broken.
var dishes: Dictionary[int, int] = {}
## House -> when its oil and its soap will be used up.
var oils: Dictionary[int, int] = {}
var soaps: Dictionary[int, int] = {}
## And when the little bag of spices will smell of nothing.
var sachets: Dictionary[int, int] = {}
## House -> the colour of its tiled roof (ROOFS); the same for roofs that are ordered, and how many tiles lie there already.
var roofs: Dictionary[int, int] = {}
var ordered: Dictionary[int, int] = {}
var brought: Dictionary[int, int] = {}
## What was saved in good pots and is not a whole portion yet, in parts of SAVED.
var _left := 0
var _told: Dictionary[StringName, bool] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## Once an hour: what belonged to houses and gardens that are gone is gone too.
func step() -> void:
	if _sim.tick % 60:
		return
	for list: Dictionary[int, bool] in [glazed, painted] as Array[Dictionary]:
		for house: int in list.keys():
			if not _sim.buildings.buildings.has(house):
				list.erase(house)
	for house: int in trees.keys():
		if not _sim.gardens.plots.has(house):
			trees.erase(house)
			picked.erase(house)
	for list: Dictionary[int, int] in [dishes, oils, soaps, sachets] as Array[Dictionary]:
		for house: int in list.keys():
			if list[house] <= _sim.tick or not _sim.buildings.buildings.has(house):
				list.erase(house)
	if not soaps.is_empty() and _sim.calendar.minute_of_day(_sim.tick) == FRESH_AT:
		for id: int in _sim.population.citizens:
			var c: Citizen = _sim.population.citizens[id]
			if fresh(c):
				@warning_ignore("integer_division")
				c.rested_until = maxi(c.rested_until, _sim.tick / GameCalendar.MINUTES_PER_DAY * GameCalendar.MINUTES_PER_DAY + _sim.balance.work_end_minute)
	if not sachets.is_empty() and _sim.calendar.minute_of_day(_sim.tick) == FRESH_AT:
		for id: int in _sim.population.citizens:
			var c: Citizen = _sim.population.citizens[id]
			var home := _sim.population.home_of(c)
			if home and sachets.has(home.id) and _sim.coats.wears(c):
				c.coat_until += SPARED
	for list: Dictionary[int, int] in [roofs, ordered, brought] as Array[Dictionary]:
		for house: int in list.keys():
			if not _sim.buildings.buildings.has(house):
				list.erase(house)


## Whether this family cooks in pots of its own.
func cooks(h: Household) -> bool:
	return h.dwelling_id != 0 and dishes.has(_sim.population.dwellings[h.dwelling_id].building_id)


## Dishes, oil and, while there are flies, a blue door: how many good things the kitchen of this family has.
func kitchen(h: Household) -> int:
	if h.dwelling_id == 0:
		return 0
	var house := _sim.population.dwellings[h.dwelling_id].building_id
	return int(dishes.has(house)) + int(oils.has(house)) + int(painted.has(house) and _sim.calendar.season(_sim.tick) < 2)


## Every other day; in winter seldom.
static func wash_day(house: int, day: int, winter: bool) -> bool:
	return posmod(day + absi(hash(Vector2i(house, 11))), 4 if winter else 2) == 0


## In clean clothes that smell of olives, today.
func fresh(c: Citizen) -> bool:
	if soaps.is_empty():
		return false
	var home := _sim.population.home_of(c)
	return home != null and soaps.has(home.id) and wash_day(home.id, _sim.calendar.day(_sim.tick), _sim.calendar.season(_sim.tick) == 3)


## How much of `eaten` in such houses need not be taken from the store.
func saved(eaten: int) -> int:
	_left += eaten
	@warning_ignore("integer_division")
	var out := _left / SAVED
	_left %= SAVED
	return out


## Whether the settlement has anything to do with tiles yet.
func knows_tiles() -> bool:
	return _sim.stockpile.amount(BRICKS) > 0 or not roofs.is_empty() or not ordered.is_empty()


func order_roof(house: int, colour: int) -> void:
	var b: Building = _sim.buildings.buildings.get(house)
	if b == null or not b.done or _sim.population.dwellings_of(house).is_empty() or colour >= ROOFS.size():
		return
	if colour >= 0 and roofs.get(house, -1) != colour:
		ordered[house] = colour
		return
	# no longer wanted: what was brought goes back
	_sim.stockpile.add(BRICKS, brought.get(house, 0))
	ordered.erase(house)
	brought.erase(house)


func warm(c: Citizen) -> bool:
	var home := _sim.population.home_of(c)
	if home == null:
		return false
	var good := int(glazed.has(home.id)) + int(roofs.has(home.id)) + int((_sim.building_defs[home.def_id] as BuildingDef).bricks)
	return good >= 2 or good == 1 and _sim.calendar.minute_of_day(_sim.tick) < WARM_UNTIL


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
	if _sim.stockpile.amount(GLASS) < PANES and _sim.stockpile.amount(SEEDLINGS) < 1 and trees.is_empty() \
			and _sim.stockpile.amount(POTS) < DISHES and _sim.stockpile.amount(OIL) < 1 and _sim.stockpile.amount(SOAP) < 1 and _sim.stockpile.amount(SACHETS) < 1 and _sim.stockpile.amount(DYE) < 1 and (ordered.is_empty() or _sim.stockpile.amount(BRICKS) < 1):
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


## How many homes there are in the house: each needs its own dishes and panes.
func _homes(home: Building) -> int:
	return maxi((_sim.building_defs[home.def_id] as BuildingDef).dwellings.size(), 1)


func _wish(home: Building) -> StringName:
	if ripe(home.id):
		return FRUIT
	if ordered.has(home.id) and _sim.stockpile.amount(BRICKS) > 0:
		return BRICKS
	if not dishes.has(home.id) and _sim.stockpile.amount(POTS) >= DISHES * _homes(home):
		return POTS
	if not oils.has(home.id) and _sim.stockpile.amount(OIL) >= _homes(home):
		return OIL
	if not soaps.has(home.id) and _sim.stockpile.amount(SOAP) >= _homes(home):
		return SOAP
	if not sachets.has(home.id) and _sim.stockpile.amount(SACHETS) >= _homes(home):
		return SACHETS
	if not glazed.has(home.id) and _sim.stockpile.amount(GLASS) >= PANES * _homes(home):
		return GLASS
	if not painted.has(home.id) and _sim.stockpile.amount(DYE) >= _homes(home) and not _sim.weather.raining():
		return DYE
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
	if c.errand in [FRUIT, SEEDLINGS]:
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
		match c.errand:
			GLASS:
				c.errand_n = PANES * _homes(home)
			POTS:
				c.errand_n = DISHES * _homes(home)
			BRICKS:
				c.errand_n = mini(mini(LOAD, ROOF - brought.get(home.id, 0)), _sim.stockpile.amount(BRICKS))
			OIL, SOAP, SACHETS, DYE:
				c.errand_n = _homes(home)
			_:
				c.errand_n = 1
		_sim.stockpile.add(c.errand, -c.errand_n)
	return true


func _arrived(c: Citizen, home: Building) -> bool:
	var what := c.errand
	if what == FRUIT or what == BRICKS and not ordered.has(home.id):
		_give_back(c)
		return false
	var n := c.errand_n
	c.errand = &""
	c.errand_n = 0
	var whole := true
	match what:
		GLASS:
			glazed[home.id] = true
		DYE:
			painted[home.id] = true
		POTS:
			dishes[home.id] = _sim.tick + DISH_DAYS * GameCalendar.MINUTES_PER_DAY
		OIL:
			oils[home.id] = _sim.tick + USED_UP * GameCalendar.MINUTES_PER_DAY
		SOAP:
			soaps[home.id] = _sim.tick + USED_UP * GameCalendar.MINUTES_PER_DAY
		SACHETS:
			sachets[home.id] = _sim.tick + USED_UP * GameCalendar.MINUTES_PER_DAY
		BRICKS:
			brought[home.id] = brought.get(home.id, 0) + n
			whole = brought[home.id] >= ROOF
			if whole:
				roofs[home.id] = ordered[home.id]
				ordered.erase(home.id)
				brought.erase(home.id)
		_:
			trees[home.id] = _sim.tick
	if whole and not _told.has(what):
		_told[what] = true
		_sim.chronicle.add(FIRST[what], [c.family_name])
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
	var tiles: Array = []
	for house: int in ordered:
		tiles.append([house, ordered[house], brought.get(house, 0)])
	return {"glazed": glazed.keys(), "painted": painted.keys(), "trees": list, "told": _told.keys(), "dishes": _pairs(dishes), "oils": _pairs(oils), "soaps": _pairs(soaps), "sachets": _pairs(sachets), "roofs": _pairs(roofs), "tiles": tiles, "left": _left}


static func _pairs(of: Dictionary[int, int]) -> Array:
	var out: Array = []
	for house: int in of:
		out.append([house, of[house]])
	return out


func from_dict(d: Dictionary) -> void:
	glazed.clear()
	painted.clear()
	trees.clear()
	picked.clear()
	_told.clear()
	_left = int(d.get("left", 0))
	dishes.clear()
	oils.clear()
	soaps.clear()
	sachets.clear()
	roofs.clear()
	ordered.clear()
	brought.clear()
	for e: Array in d.get("dishes", []):
		dishes[int(e[0])] = int(e[1])
	for e: Array in d.get("oils", []):
		oils[int(e[0])] = int(e[1])
	for e: Array in d.get("soaps", []):
		soaps[int(e[0])] = int(e[1])
	for e: Array in d.get("sachets", []):
		sachets[int(e[0])] = int(e[1])
	for e: Array in d.get("roofs", []):
		roofs[int(e[0])] = int(e[1])
	for e: Array in d.get("tiles", []):
		ordered[int(e[0])] = int(e[1])
		if int(e[2]):
			brought[int(e[0])] = int(e[2])
	for id: Variant in d.get("glazed", []):
		glazed[int(id)] = true
	for id: Variant in d.get("painted", []):
		painted[int(id)] = true
	for e: Array in d.get("trees", []):
		trees[int(e[0])] = int(e[1])
		if int(e[2]) >= 0:
			picked[int(e[0])] = int(e[2])
	for what: Variant in d.get("told", []):
		_told[StringName(what)] = true
