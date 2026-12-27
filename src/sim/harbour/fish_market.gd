class_name FishMarket
extends RefCounted
## The fish market at the harbour. Porters and the sellers bring fish from the stores; from the morning until the afternoon
## somebody of every family comes with a basket, takes fish for supper and carries it home. Fresh fish feeds better than the
## same fish out of the store, so less bread is eaten; whoever does not come eats from the stores as always. Settlers do not
## pay. The cook of a foreign ship at a pier comes once a day and pays in gold.
## Fish counts for a family only when it is at home (Household.larder).

const FISH := &"fish"
const OPEN := 7 * 60
const CLOSE := 17 * 60
## People with work come in the middle of the day, and only when nobody at home has time.
const NOON := 11 * 60 + 30
const AFTER_NOON := 14 * 60
## Fish that lies ready, people at the stalls at once, and on their way or there in all.
const KEEP := 24
const PLACES := 3
const AT_ONCE := 4
const BUYING := 14
const WAITING := 6
const PATIENCE := 8
## How far families come (m), the age of children who may go (share of their childhood).
const FAR := 150.0
const OLD_ENOUGH := 0.5
## One fresh fish feeds like so many half loaves; from the store it is two.
const FEEDS := 3
## The cook: their place, how many fish, how many stay for the settlers, how long they choose, pause between visits.
const COOK_PLACE := 3
const COOK_BUYS := 8
const COOK_LEAVES := 8
const CHOOSING := 30
const COOK_REST := GameCalendar.MINUTES_PER_DAY

enum Phase { COMING, CHOOSING, GOING }


## Somebody of the settlement on the way to the market or there.
class Shopper:
	extends RefCounted
	var market := 0
	## At the stalls (-1 = still waiting for a place), and since when.
	var place := -1
	var since := 0
	var waited := 0


## The cook of a ship (0 = the king's).
class Cook:
	extends RefCounted
	var ship := 0
	var market := 0
	var phase := Phase.COMING
	var walk: Walk
	var cell := -1
	var since := 0
	var fish := 0

	func to_dict() -> Dictionary:
		return {"ship": ship, "market": market, "phase": phase, "walk": walk.to_dict() if walk else {}, "cell": cell, "since": since, "fish": fish}

	static func from_dict(d: Dictionary) -> Cook:
		var c := Cook.new()
		c.ship = int(d["ship"])
		c.market = int(d["market"])
		c.phase = int(d["phase"]) as Phase
		var way: Dictionary = d["walk"]
		c.walk = Walk.from_dict(way) if not way.is_empty() else null
		c.cell = int(d["cell"])
		c.since = int(d["since"])
		c.fish = int(d["fish"])
		return c


var shoppers: Dictionary[int, Shopper] = {}
var cooks: Array[Cook] = []
## Fish given to families and sold to ships so far, families that came today, and gold earned.
var given := 0
var sold := 0
var today := 0
var earned := 0
## Family -> the day somebody of it last set out.
var _asked: Dictionary[int, int] = {}
var _next: Dictionary[int, int] = {}
## What the cooks have paid beyond whole coins (hundredths), per market.
var _till: Dictionary[int, int] = {}
var _markets: Array[Building] = []
var _version := -1
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func step() -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if minute == 0:
		today = 0
		for id: int in _asked.keys():
			if not _sim.population.households.has(id):
				_asked.erase(id)
	for id: int in shoppers.keys():
		var c: Citizen = _sim.population.citizens.get(id)
		if c == null or c.errand != FISH or c.errand_n > 0:
			shoppers.erase(id)
	for i: int in range(cooks.size() - 1, -1, -1):
		if not _go_on(cooks[i]):
			cooks.remove_at(i)
	if _sim.tick % 10 == 3 and minute >= OPEN + 60 and minute < CLOSE - 60 and not houses().is_empty():
		_call_cook()


func houses() -> Array[Building]:
	if _version != _sim.buildings.version:
		_version = _sim.buildings.version
		_markets = []
		for b: Building in _sim.buildings.buildings.values():
			var def: BuildingDef = _sim.building_defs.get(b.def_id)
			if b.done and def and def.market:
				_markets.append(b)
	return _markets


static func hours(minute: int) -> bool:
	return minute >= OPEN and minute < CLOSE


func status(b: Building) -> ProductionSystem.Status:
	b.cycle_active = false
	if not hours(_sim.calendar.minute_of_day(_sim.tick)):
		return ProductionSystem.Status.OFF_HOURS
	return ProductionSystem.Status.WORKING if b.input.get(FISH, 0) > 0 else ProductionSystem.Status.NO_INPUT


## Somebody is behind the stalls and has something on them.
func sells(b: Building) -> bool:
	return b != null and b.done and not b.paused and b.input.get(FISH, 0) > 0 and hours(_sim.calendar.minute_of_day(_sim.tick)) and _sim.tavern.attended(b)


## How many fish a family needs for one supper.
func portion(h: Household) -> int:
	return ceili(_sim.food.need_of(h) / float(FEEDS))


# --- the families -------------------------------------------------------------------------------------------

## Sends somebody for fish, if their family has not been there today.
func fetch(c: Citizen, minute: int) -> bool:
	if houses().is_empty() or minute < OPEN or minute >= CLOSE - 30 or shoppers.size() >= AT_ONCE:
		return false
	var h: Household = _sim.population.households.get(c.household_id)
	if h == null or c.errand != &"" or _asked.get(h.id, -1) == _sim.calendar.day(_sim.tick) or h.larder >= _sim.food.need_of(h):
		return false
	if not _may_go(c) or not _sim.shoes._free(c):
		return false
	if c.workplace_id:
		if minute < NOON or minute >= AFTER_NOON or (_sim.building_defs[(_sim.buildings.buildings[c.workplace_id] as Building).def_id] as BuildingDef).market:
			return false
		for id: int in h.members():
			var o: Citizen = _sim.population.citizens[id]
			if o.workplace_id == 0 and _may_go(o):
				return false
	var best: Building = null
	var least := FAR
	var from := Walk.centre(c.cell, _sim.region.size)
	for b: Building in houses():
		var away := from.distance_to(b.middle())
		if away < least and sells(b) and _sim.routine.dry_way(c.cell, _sim.routine.door_cell(b)):
			least = away
			best = b
	if best == null:
		return false
	_asked[h.id] = _sim.calendar.day(_sim.tick)
	var s := Shopper.new()
	s.market = best.id
	shoppers[c.id] = s
	c.errand = FISH
	c.errand_n = 0
	return go_on(c)


func _may_go(c: Citizen) -> bool:
	return c.stage != Citizen.Stage.CHILD or c.age_days(_sim.tick) >= _sim.balance.childhood_days * OLD_ENOUGH


## The next part of the errand; false = it is over.
func go_on(c: Citizen) -> bool:
	if c.errand_n > 0:
		var home := _sim.routine.home_cell(c)
		if c.cell != home:
			_sim.routine.stay(c, Citizen.Act.SHOP, home, 1, 0)
			return true
		_bring(c)
		return false
	var s: Shopper = shoppers.get(c.id)
	var b: Building = _sim.buildings.buildings.get(s.market) if s else null
	if not sells(b):
		return _forget(c)
	var door := _sim.routine.door_cell(b)
	if c.cell != door:
		_sim.routine.stay(c, Citizen.Act.SHOP, door, 1, b.id)
		return true
	if s.place < 0:
		s.place = _free_place(b.id)
		if s.place < 0:
			s.waited += 1
			if s.waited > PATIENCE:
				return _forget(c)
			_sim.routine.stay(c, Citizen.Act.SHOP, door, WAITING, b.id)
			return true
		s.since = _sim.tick
		_sim.routine.stay(c, Citizen.Act.SHOP, door, BUYING, b.id)
		return true
	var h: Household = _sim.population.households.get(c.household_id)
	var n := mini(portion(h), b.input[FISH]) if h else 0
	if n <= 0:
		return _forget(c)
	b.input[FISH] -= n
	c.errand_n = n
	given += n
	today += 1
	shoppers.erase(c.id)
	if given == n:
		_sim.chronicle.add(&"first_market", [h.family_name])
	return go_on(c)


func _free_place(market: int) -> int:
	for place: int in PLACES:
		var taken := false
		for id: int in shoppers:
			taken = taken or shoppers[id].market == market and shoppers[id].place == place
		if not taken:
			return place
	return -1


func _forget(c: Citizen) -> bool:
	c.errand = &""
	c.errand_n = 0
	shoppers.erase(c.id)
	return false


func _bring(c: Citizen) -> void:
	var h: Household = _sim.population.households.get(c.household_id)
	if h:
		h.larder += c.errand_n * FEEDS
	else:
		_sim.stockpile.add(FISH, c.errand_n)
	_forget(c)


## Where somebody stands at the stalls (-1 = not there).
func place_of(c: Citizen) -> int:
	var s: Shopper = shoppers.get(c.id)
	return s.place if s and c.act == Citizen.Act.SHOP and c.walk == null else -1


# --- the cooks ----------------------------------------------------------------------------------------------

## One foreign ship after the other sends its cook, when there is enough for everybody.
func _call_cook() -> void:
	if _sim.food.days_left() < Letters.KEEP_FOOD_DAYS:
		return
	var ships := _sim.tavern.ships_in()
	for ship: int in ships:
		if _sim.tavern._ours(ship) or _sim.tick < _next.get(ship, 0):
			continue
		for b: Building in houses():
			if not sells(b) or b.input[FISH] < COOK_BUYS + COOK_LEAVES or cooks.any(func(o: Cook) -> bool: return o.market == b.id):
				continue
			var way := _sim.paths.route(ships[ship][0], _sim.routine.door_cell(b))
			if way.is_empty() or way.size() > FAR:
				continue
			var c := Cook.new()
			c.ship = ship
			c.market = b.id
			c.walk = _sim.paths.walk(way, _sim.tick, 1.0)
			cooks.append(c)
			_next[ship] = _sim.tick + COOK_REST
			return


## False = back on board.
func _go_on(c: Cook) -> bool:
	match c.phase:
		Phase.COMING:
			if _sim.tick >= c.walk.arrive_tick:
				_sim.paths.tread(c.walk.cells)
				c.cell = c.walk.cells[-1]
				c.walk = null
				c.phase = Phase.CHOOSING
				c.since = _sim.tick
		Phase.CHOOSING:
			if _sim.tick >= c.since + CHOOSING:
				_sell(c)
				_send_back(c)
		Phase.GOING:
			if _sim.tick >= c.walk.arrive_tick:
				_sim.paths.tread(c.walk.cells)
				c.walk = null
	return c.phase != Phase.GOING or c.walk != null


func _sell(c: Cook) -> void:
	var b: Building = _sim.buildings.buildings.get(c.market)
	if not sells(b):
		return
	c.fish = mini(COOK_BUYS, b.input[FISH])
	b.input[FISH] -= c.fish
	sold += c.fish
	var values := _sim.balance.trade_values
	@warning_ignore("integer_division")
	_till[b.id] = _till.get(b.id, 0) + c.fish * int(values[FISH]) * 100 / int(values[Letters.GOLD])
	while _till[b.id] >= 100:
		_till[b.id] -= 100
		b.output[Letters.GOLD] = b.output.get(Letters.GOLD, 0) + 1
		earned += 1


func _send_back(c: Cook) -> void:
	var from := c.cell
	if c.walk:
		from = c.walk.cells[clampi(roundi(c.walk.progress(_sim.tick)), 0, c.walk.cells.size() - 1)]
	var foot := _sim.tavern.gangway(c.ship)
	var way := _sim.paths.route(from, foot) if foot >= 0 else PackedInt32Array()
	c.walk = _sim.paths.walk(way, _sim.tick, 1.0) if not way.is_empty() else null
	c.phase = Phase.GOING


## The ship wants to sail: True while it has to wait for its cook.
func recall(ship: int) -> bool:
	for c: Cook in cooks:
		if c.ship == ship:
			if c.phase != Phase.GOING:
				_send_back(c)
			return c.walk != null
	return false


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var people: Array = []
	for id: int in shoppers:
		var s := shoppers[id]
		people.append([id, s.market, s.place, s.since, s.waited])
	var list: Array = []
	for c: Cook in cooks:
		list.append(c.to_dict())
	return {"shoppers": people, "cooks": list, "given": given, "sold": sold, "today": today, "earned": earned, "asked": _asked.duplicate(), "next": _next.duplicate(), "till": _till.duplicate()}


func from_dict(d: Dictionary) -> void:
	shoppers.clear()
	for e: Array in d.get("shoppers", []):
		var s := Shopper.new()
		s.market = int(e[1])
		s.place = int(e[2])
		s.since = int(e[3])
		s.waited = int(e[4])
		shoppers[int(e[0])] = s
	cooks.clear()
	for c: Dictionary in d.get("cooks", []):
		cooks.append(Cook.from_dict(c))
	given = int(d.get("given", 0))
	sold = int(d.get("sold", 0))
	today = int(d.get("today", 0))
	earned = int(d.get("earned", 0))
	_asked = TavernLife._numbers(d.get("asked", {}))
	_next = TavernLife._numbers(d.get("next", {}))
	_till = TavernLife._numbers(d.get("till", {}))
	_version = -1
