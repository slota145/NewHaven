class_name SeaTrade
extends RefCounted
## Our own merchant ships: porters bring the goods the player wants to sell on board, as far as the stores have more of
## them than the player keeps. When the hold is full, or nothing more comes, the ship sails to the Old Continent and
## returns some days later with gold, which counts once it has been carried to a store.

## What a merchant over there pays of the worth of goods, and for what is wanted this season.
const RATE := 0.6
const WANTED_RATE := 0.9
## It does not sail for less than this, and waits so long for more after the last load.
const LEAST := 10
const WAIT := 5 * 60
const AWAY_DAYS := 2
## A sun of amber on the bow: what it costs, once, and how much more is paid over there to a ship that has one.
const SUN_COSTS: Dictionary[StringName, int] = {&"amber": 8}
const SUN_RENOWN := 1.1
## Sails of blue cloth (ShipDef.cloth pieces of it), and how much more is paid to a ship that has them.
const CLOTH := &"blue_cloth"
const SAILS_RENOWN := 1.05
const MOST_KEPT := 500
## One of each of these is wanted, others every season.
const FASHIONS: Array[Array] = [
	[&"wood", &"planks", &"stone", &"grain", &"wool", &"hide", &"hops", &"woad"],
	[&"fish", &"meat", &"berries", &"mushrooms", &"nuts", &"apples", &"grapes", &"raisins", &"olives", &"fresh_spices", &"eggs", &"bread", &"carrots", &"beans", &"pumpkins", &"salted_fish", &"sauerkraut"],
	[&"cheese", &"flour", &"leather", &"shoes", &"coat", &"pancakes", &"cider", &"beer", &"honey", &"mead", &"wine", &"oil", &"soap", &"gingerbread", &"truffles", &"amber", &"salt", &"pots", &"bricks", &"iron", &"powder", &"cannon", &"tools", &"fittings", &"horse", &"spices", &"sachets", &"blue_dye", &"blue_cloth", &"blue_coat", &"gambeson", &"arms", &"glass", &"seedlings"]]

## Goods for sale -> how many always stay in the stores.
var sale: Dictionary[StringName, int] = {}
## Gold earned by all ships, and their voyages.
var income := 0
var voyages := 0
## The last season whose wishes are known beforehand.
var known := -1

var _sim: Simulation
var _fleet: FleetSystem


## The hold of a ship at a pier, as the porters see it.
class Dock:
	extends Quayside
	var trade: SeaTrade
	var boat: Boat
	## It gets ready to explore: food for the crew comes on board, everything else goes ashore.
	var survey: Expedition
	## It goes to another of our settlements.
	var ferry: FerryLine

	func porter_cell() -> int:
		return trade.foot(boat)

	func goods() -> Array[StringName]:
		var out: Array[StringName] = []
		out.assign(boat.cargo.keys())
		if survey:
			for good: StringName in trade._sim.balance.foods:
				if good not in out:
					out.append(good)
			for good: StringName in survey.cargo:
				if good not in out:
					out.append(good)
			return out
		for good: StringName in ferry.load if ferry else trade.sale:
			if good not in out:
				out.append(good)
		return out

	func short(good: StringName) -> int:
		var there: int = boat.cargo.get(good, 0)
		if survey:
			if good not in trade._sim.balance.foods:
				return survey.cargo.get(good, 0) - there
			var more := survey.food - trade._sim.explorers.meals(boat)
			return more if more >= 0 else -mini(there, -more)
		if ferry:
			return trade._fleet.ferries.short(ferry, boat, good)
		if good == Letters.GOLD or not trade.sale.has(good):
			return -there
		if boat.cargo.has(Letters.GOLD) or boat.leaving or trade._sim.gunnery.awaited(boat.id):
			return 0
		return mini(trade.surplus(good), room())

	func accepts(good: StringName) -> bool:
		if survey:
			return short(good) > 0
		if ferry:
			return not ferry.unloading and boat.cargo.get(good, 0) < ferry.load.get(good, 0)
		return trade.sale.has(good) and room() > 0 and not boat.cargo.has(Letters.GOLD)

	func spare(good: StringName) -> int:
		return trade._sim.stockpile.amount(good) if survey else trade.above(good) if ferry else trade.surplus(good)

	func room() -> int:
		if survey:
			return maxi(survey.food - trade._sim.explorers.meals(boat), 0) + _missing()
		if ferry:
			return trade._fleet.ferries.room(ferry, boat)
		return maxi(trade.hold_of(boat) - trade.loaded(boat), 0)

	## Of what the settlers take along besides food.
	func _missing() -> int:
		var n := 0
		for good: StringName in survey.cargo:
			n += maxi(survey.cargo[good] - boat.cargo.get(good, 0), 0)
		return n

	func put(good: StringName, n: int) -> void:
		if n > 0:
			boat.cargo[good] = boat.cargo.get(good, 0) + n
			boat.load_tick = trade._sim.tick

	func take(good: StringName, n: int) -> void:
		boat.cargo[good] = boat.cargo.get(good, 0) - n
		if boat.cargo[good] <= 0:
			boat.cargo.erase(good)


func _init(sim: Simulation, fleet: FleetSystem) -> void:
	_sim = sim
	_fleet = fleet


# --- the player ---------------------------------------------------------------------------------------------

func sellable(good: StringName) -> bool:
	return good != Letters.GOLD and _sim.balance.trade_values.has(good)


## Puts a good up for sale and says how many of it always stay, or takes it off the list.
func set_sale(good: StringName, on: bool, keep: int) -> void:
	if not on:
		sale.erase(good)
	elif sellable(good):
		sale[good] = clampi(keep, 0, MOST_KEPT)


## The ship is to leave with what it has.
func send(boat_id: int) -> void:
	var boat: Boat = _fleet.boats.get(boat_id)
	if boat and trades(boat) and boat.phase == Boat.Phase.MOORED and loaded(boat) > 0:
		boat.leaving = true


# --- what is worth what -------------------------------------------------------------------------------------

## Seasons since the beginning.
func season() -> int:
	@warning_ignore("integer_division")
	return _sim.calendar.day(_sim.tick) / _sim.balance.days_per_season


## A mail ship has told what will be wanted in that season.
func hear(of_season: int) -> void:
	known = maxi(known, of_season)


## Goods the Old Continent pays more for this season, or will some seasons ahead.
func wanted(ahead := 0) -> Array[StringName]:
	var out: Array[StringName] = []
	var when := season() + ahead
	for i: int in FASHIONS.size():
		out.append(FASHIONS[i][absi(hash(Vector3i(_sim.world_seed, when, i))) % FASHIONS[i].size()])
	return out


## Gold for one piece.
func price(good: StringName) -> float:
	var values := _sim.balance.trade_values
	return values.get(good, 0) * (WANTED_RATE if good in wanted() else RATE) / values[Letters.GOLD]


## How gladly they buy from this ship.
func renown_of(boat: Boat) -> float:
	return _fleet.def_of(boat.kind).renown * (SUN_RENOWN if boat.sun else 1.0) * (SAILS_RENOWN if boat.blue_sails else 1.0) * (Gunnery.RENOWN if boat.guns else 1.0)


## It has no sun yet, and there has been amber here.
func may_adorn(boat: Boat) -> bool:
	return boat != null and not boat.sun and not boat.visitor and boat.phase == Boat.Phase.MOORED and trades(boat) and _sim.amber.found > 0


## The player gives a ship its sun. It stays there for good.
func adorn(boat_id: int) -> bool:
	var boat: Boat = _fleet.boats.get(boat_id)
	if not may_adorn(boat):
		return false
	if not _sim.stockpile.take_all(SUN_COSTS):
		_sim.events.command_failed.emit("Na bursztynowe słońce potrzeba %d bursztynu" % SUN_COSTS[&"amber"])
		return false
	boat.sun = true
	_sim.chronicle.add(&"ship_sun", [boat.name])
	_sim.events.fleet_changed.emit()
	return true


## One of our ships in the harbour whose sails are not blue yet; every kind of ship may have them.
func may_dye(boat: Boat) -> bool:
	return boat != null and not boat.blue_sails and not boat.visitor and boat.phase == Boat.Phase.MOORED and _fleet.def_of(boat.kind).cloth > 0


## New sails of blue cloth, for good. Merchants know from far away who is coming.
func dye(boat_id: int) -> bool:
	var boat: Boat = _fleet.boats.get(boat_id)
	if not may_dye(boat):
		return false
	var costs := _fleet.def_of(boat.kind).cloth
	if _sim.stockpile.amount(CLOTH) < costs:
		_sim.events.command_failed.emit("Na błękitne żagle potrzeba %d sukna" % costs)
		return false
	_sim.stockpile.add(CLOTH, -costs)
	boat.blue_sails = true
	_sim.chronicle.add(&"blue_sails", [boat.name])
	_sim.events.fleet_changed.emit()
	return true


func worth(cargo: Dictionary[StringName, int], renown := 1.0) -> int:
	var sum := 0.0
	for good: StringName in cargo:
		sum += 0.0 if good == Letters.GOLD else cargo[good] * price(good) * renown
	return maxi(roundi(sum), 1) if sum > 0.0 else 0


## What the stores have too much of: not what the player keeps, nor food for the next days, nor what was promised in letters.
func surplus(good: StringName) -> int:
	return above(good) if sale.has(good) else 0


## The same for a good that may not be for sale.
func above(good: StringName) -> int:
	var n := mini(_sim.stockpile.amount(good) - sale.get(good, 0), _sim.letters.spare(good))
	return maxi(n - maxi(_sim.letters.short(good), 0), 0)


# --- ships --------------------------------------------------------------------------------------------------

func trades(boat: Boat) -> bool:
	return _fleet.def_of(boat.kind).trades


## Porters have something to do there: a merchant ship, or another one with goods on board or on its way to unknown lands.
func served(boat: Boat) -> bool:
	return trades(boat) or not boat.cargo.is_empty() or _sim.explorers.of_ship(boat.id) != null


func ships() -> Array[Boat]:
	var out: Array[Boat] = []
	for boat: Boat in _fleet.boats.values():
		if trades(boat) and not boat.visitor:
			out.append(boat)
	return out


func hold_of(boat: Boat) -> int:
	return _sim.fitting.hold(boat)


## Goods for sale on board.
func loaded(boat: Boat) -> int:
	var n := 0
	for good: StringName in boat.cargo:
		n += 0 if good == Letters.GOLD else boat.cargo[good]
	return n


## Everything on board, gold as well.
func loads(boat: Boat) -> int:
	return loaded(boat) + boat.cargo.get(Letters.GOLD, 0)


## Number of the trips to a ship, and back.
static func place_id(boat_id: int) -> int:
	return Letters.QUAY - boat_id


## The hold porters go to for such a number (null = no such ship at a pier).
func dock(id: int) -> Dock:
	var boat: Boat = _fleet.boats.get(Letters.QUAY - id)
	if boat == null or boat.phase != Boat.Phase.MOORED or not served(boat) or foot(boat) < 0:
		return null
	var d := Dock.new()
	d.trade = self
	d.boat = boat
	d.survey = _sim.explorers.of_ship(boat.id)
	d.ferry = _fleet.ferries.line_of(boat.id)
	return d


## The cell of the deck beside the ship where goods go on board (-1 = nobody can walk there).
func foot(boat: Boat) -> int:
	return _fleet.voyage.foot(boat)


# --- every tick ---------------------------------------------------------------------------------------------

func step() -> void:
	var tick := _sim.tick
	var voyage := _fleet.voyage
	for boat: Boat in _fleet.boats.values():
		if not trades(boat) or _sim.explorers.of_ship(boat.id) or _fleet.ferries.has(boat.id) or _sim.gunnery.awaited(boat.id):
			continue
		if boat.phase == Boat.Phase.VOYAGE and tick >= boat.end_tick():
			voyage.vanish(boat, _sim.tarring.days_away(boat, AWAY_DAYS))
		if tick % 10 != boat.id % 10:
			continue
		if boat.phase == Boat.Phase.MOORED:
			if voyage.at_pier(boat) and _ready_to_go(boat) and voyage.sail(boat):
				boat.earned = worth(boat.cargo, renown_of(boat))
				_sim.chronicle.add(&"trade_left", [boat.name])
		elif boat.phase == Boat.Phase.AWAY and voyage.come_back(boat):
			# gold where the goods were
			boat.cargo.clear()
			boat.cargo[Letters.GOLD] = boat.earned
			income += boat.earned
			voyages += 1
			_sim.chronicle.add(&"trade_back", [boat.name, str(boat.earned)])


func _ready_to_go(boat: Boat) -> bool:
	var n := loaded(boat)
	if n == 0:
		boat.leaving = false
		return false
	if boat.cargo.has(Letters.GOLD) or not _fleet.voyage.may_sail(boat):
		return false
	if _sim.logistics.expected(place_id(boat.id)):
		return false  # somebody is on the way with a load
	if boat.leaving or n >= hold_of(boat):
		return true
	return n >= LEAST and _sim.tick - boat.load_tick >= WAIT


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"sale": sale.duplicate(), "income": income, "voyages": voyages, "known": known}


func from_dict(d: Dictionary) -> void:
	sale.clear()
	for good: Variant in d.get("sale", {}):
		sale[StringName(good)] = int(d["sale"][good])
	income = int(d.get("income", 0))
	voyages = int(d.get("voyages", 0))
	known = int(d.get("known", -1))
