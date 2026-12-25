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
## Hours of sailing out and of coming into sight.
const OUT_FROM := 6 * 60
const OUT_TO := 17 * 60
const BACK_AT := 7 * 60
## Out there the ship can no longer be seen (m beyond the region), and how far the chart reaches.
const HORIZON := 170.0
const OFFING := 52.0
const STEP := 10
const MOST_KEPT := 500
## One of each of these is wanted, others every season.
const FASHIONS: Array[Array] = [
	[&"wood", &"planks", &"stone", &"grain", &"wool", &"hide"],
	[&"fish", &"meat", &"berries", &"mushrooms", &"nuts", &"apples", &"eggs", &"bread", &"carrots", &"beans", &"pumpkins"],
	[&"cheese", &"flour", &"leather", &"shoes", &"coat", &"pancakes"]]

## Goods for sale -> how many always stay in the stores.
var sale: Dictionary[StringName, int] = {}
## Gold earned by all ships, and their voyages.
var income := 0
var voyages := 0

var _sim: Simulation
var _fleet: FleetSystem
## Cells beside the ships where porters stand: ship -> [version of the harbour, cell].
var _feet: Dictionary[int, Array] = {}


## The hold of a ship at a pier, as the porters see it.
class Dock:
	extends Quayside
	var trade: SeaTrade
	var boat: Boat

	func porter_cell() -> int:
		return trade.foot(boat)

	func goods() -> Array[StringName]:
		var out: Array[StringName] = []
		out.assign(boat.cargo.keys())
		for good: StringName in trade.sale:
			if good not in out:
				out.append(good)
		return out

	func short(good: StringName) -> int:
		var there: int = boat.cargo.get(good, 0)
		if good == Letters.GOLD or not trade.sale.has(good):
			return -there
		if boat.cargo.has(Letters.GOLD) or boat.leaving:
			return 0
		return mini(trade.surplus(good), room())

	func accepts(good: StringName) -> bool:
		return trade.sale.has(good) and room() > 0 and not boat.cargo.has(Letters.GOLD)

	func spare(good: StringName) -> int:
		return trade.surplus(good)

	func room() -> int:
		return maxi(trade.hold_of(boat) - trade.loaded(boat), 0)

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

## Goods the Old Continent pays more for this season.
func wanted() -> Array[StringName]:
	var out: Array[StringName] = []
	@warning_ignore("integer_division")
	var season := _sim.calendar.day(_sim.tick) / _sim.balance.days_per_season
	for i: int in FASHIONS.size():
		out.append(FASHIONS[i][absi(hash(Vector3i(_sim.world_seed, season, i))) % FASHIONS[i].size()])
	return out


## Gold for one piece.
func price(good: StringName) -> float:
	var values := _sim.balance.trade_values
	return values.get(good, 0) * (WANTED_RATE if good in wanted() else RATE) / values[Letters.GOLD]


func worth(cargo: Dictionary[StringName, int]) -> int:
	var sum := 0.0
	for good: StringName in cargo:
		sum += 0.0 if good == Letters.GOLD else cargo[good] * price(good)
	return maxi(roundi(sum), 1) if sum > 0.0 else 0


## What the stores have too much of: not what the player keeps, nor food for the next days, nor what was promised in letters.
func surplus(good: StringName) -> int:
	if not sale.has(good):
		return 0
	var n := mini(_sim.stockpile.amount(good) - sale[good], _sim.letters.spare(good))
	return maxi(n - maxi(_sim.letters.short(good), 0), 0)


# --- ships --------------------------------------------------------------------------------------------------

func trades(boat: Boat) -> bool:
	return _fleet.def_of(boat.kind).trades


func ships() -> Array[Boat]:
	var out: Array[Boat] = []
	for boat: Boat in _fleet.boats.values():
		if trades(boat):
			out.append(boat)
	return out


func hold_of(boat: Boat) -> int:
	return _fleet.def_of(boat.kind).hold


## Goods for sale on board.
func loaded(boat: Boat) -> int:
	var n := 0
	for good: StringName in boat.cargo:
		n += 0 if good == Letters.GOLD else boat.cargo[good]
	return n


## Number of the trips to a ship, and back.
static func place_id(boat_id: int) -> int:
	return Letters.QUAY - boat_id


## The hold porters go to for such a number (null = no such ship at a pier).
func dock(id: int) -> Dock:
	var boat: Boat = _fleet.boats.get(Letters.QUAY - id)
	if boat == null or boat.phase != Boat.Phase.MOORED or not trades(boat) or foot(boat) < 0:
		return null
	var d := Dock.new()
	d.trade = self
	d.boat = boat
	return d


## The cell of the deck beside the ship where goods go on board (-1 = nobody can walk there).
func foot(boat: Boat) -> int:
	if not boat.has_place or boat.out == Vector2i.ZERO:
		return -1
	var version := hash([_sim.roads.version, _sim.buildings.version, boat.place])
	var known: Array = _feet.get(boat.id, [])
	if known.is_empty() or known[0] != version:
		var cells := _fleet.fishing.beside(Vector2(boat.place.x, boat.place.y) / 100.0, boat.out, _fleet.base_of(boat), _fleet.half_width(boat), true)
		known = [version, -1 if cells.is_empty() else cells[0]]
		_feet[boat.id] = known
	return known[1]


# --- every tick ---------------------------------------------------------------------------------------------

func step() -> void:
	var tick := _sim.tick
	for boat: Boat in _fleet.boats.values():
		if not trades(boat):
			continue
		match boat.phase:
			Boat.Phase.MOORED:
				if tick % 10 != boat.id % 10:
					continue
				if foot(boat) >= 0:
					if _ready_to_go(boat):
						_sail(boat)
				elif tick % 60 == boat.id % 60 and _fleet.has_pier(boat):
					_fleet.sail_to_place(boat)
			Boat.Phase.VOYAGE:
				if tick >= boat.end_tick():
					_vanish(boat)
			Boat.Phase.AWAY:
				if tick >= boat.back_tick and tick % 10 == boat.id % 10:
					_return(boat)


func _daylight() -> bool:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	return minute >= OUT_FROM and minute < OUT_TO


func _ready_to_go(boat: Boat) -> bool:
	var n := loaded(boat)
	if n == 0:
		boat.leaving = false
		return false
	if boat.cargo.has(Letters.GOLD) or not _daylight():
		return false
	var visitor := _sim.harbour.ship
	if visitor and visitor.phase != Ship.Phase.MOORED:
		return false
	if _sim.logistics.expected(place_id(boat.id)):
		return false  # somebody is on the way with a load
	if boat.leaving or n >= hold_of(boat):
		return true
	return n >= LEAST and _sim.tick - boat.load_tick >= WAIT


func _sail(boat: Boat) -> void:
	var here := boat.pose(_sim.tick)
	var from := Vector2(here.x, here.y)
	var start := from + Vector2(boat.out) * 4.0
	var size := _sim.region.size
	var avoid := _fleet.others(boat)
	for aside: float in [0.0, 40.0, -40.0, 90.0, -90.0]:
		var x := clampf(start.x + aside, 30.0, size - 30.0)
		var way := _fleet.chart().way(start, Vector2(x, size + OFFING), avoid)
		if way.size() < 2:
			continue
		way.append(Vector2(x, size + HORIZON))
		var path := SeaChart.rounded(way)
		_fleet.follow(boat, _fleet.leave(boat, from, path), path)
		boat.phase = Boat.Phase.VOYAGE
		boat.earned = worth(boat.cargo)
		boat.leaving = false
		_sim.chronicle.add(&"trade_left", [boat.name])
		_sim.events.fleet_changed.emit()
		return


func _vanish(boat: Boat) -> void:
	boat.phase = Boat.Phase.AWAY
	@warning_ignore("integer_division")
	var day := _sim.tick / GameCalendar.MINUTES_PER_DAY + AWAY_DAYS
	boat.back_tick = day * GameCalendar.MINUTES_PER_DAY + BACK_AT + absi(hash(Vector2i(boat.id, day))) % 120
	_sim.events.fleet_changed.emit()


## In sight again, with gold where the goods were.
func _return(boat: Boat) -> void:
	var visitor := _sim.harbour.ship
	if not _daylight() or visitor and visitor.phase != Ship.Phase.MOORED:
		return
	_fleet.sail_to_place(boat)
	if boat.phase == Boat.Phase.AWAY:
		return
	boat.cargo.clear()
	boat.cargo[Letters.GOLD] = boat.earned
	income += boat.earned
	voyages += 1
	_sim.chronicle.add(&"trade_back", [boat.name, str(boat.earned)])


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"sale": sale.duplicate(), "income": income, "voyages": voyages}


func from_dict(d: Dictionary) -> void:
	sale.clear()
	_feet.clear()
	for good: Variant in d.get("sale", {}):
		sale[StringName(good)] = int(d["sale"][good])
	income = int(d.get("income", 0))
	voyages = int(d.get("voyages", 0))
