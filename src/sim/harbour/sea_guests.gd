class_name SeaGuests
extends RefCounted
## Merchants from far away (MerchantDef): now and then a foreign ship calls for a day or two, for provisions. It makes a
## few offers; what the player agrees to is brought on board by porters, as far as the stores have more than the
## settlement needs, and for every load the crew puts its share of their goods ashore. Refusing costs nothing.

## Days between two visits, and before the first one once there is a pier.
const GAP := 4
const GAP_MORE := 3
const FIRST_GAP := 1
## They come into sight in the morning and leave in the afternoon of the next day.
const COME_FROM := 7 * 60
const COME_TO := 11 * 60
const LEAVE_AT := 15 * 60
## After the last handshake the ship stays a little; then it waits at most so long for porters.
const LINGER := 90
const PATIENCE := 2 * GameCalendar.MINUTES_PER_DAY
## Most offers at once, the least and the most of a good they ask for, and the most they give of their own goods.
const OFFERS := 3
const LEAST := 6
const MOST := 40
const MOST_GIVEN := 12
## One visit in so many brings a real bargain on one of the offers, and how much better it is.
const BARGAIN_EVERY := 3
const BARGAIN := 1.5

enum What { TAKE, LEAVE_IT, FAREWELL }


## give: ours, n of it; get: theirs, m of it. taken: the player agreed. loaded: on board; ashore: handed over so far.
class Offer:
	extends RefCounted
	var give: StringName
	var n := 0
	var get_good: StringName
	var m := 0
	var bargain := false
	var taken := false
	var loaded := 0

	## What is due for the goods on board.
	func due() -> int:
		@warning_ignore("integer_division")
		return m * mini(loaded, n) / n

	func done() -> bool:
		return loaded >= n

	func to_dict() -> Dictionary:
		return {"give": give, "n": n, "get": get_good, "m": m, "bargain": bargain, "taken": taken, "loaded": loaded}

	static func from_dict(d: Dictionary) -> Offer:
		var o := Offer.new()
		o.give = StringName(d["give"])
		o.n = maxi(int(d["n"]), 1)
		o.get_good = StringName(d["get"])
		o.m = int(d["m"])
		o.bargain = bool(d["bargain"])
		o.taken = bool(d["taken"])
		o.loaded = int(d["loaded"])
		return o


## The ship as the porters see it.
class Dock:
	extends Quayside
	var guests: SeaGuests

	func porter_cell() -> int:
		return guests.foot()

	func goods() -> Array[StringName]:
		var out: Array[StringName] = []
		for o: Offer in guests.offers:
			for good: StringName in [o.give, o.get_good]:
				if good not in out:
					out.append(good)
		return out

	func short(good: StringName) -> int:
		var ashore := guests.owed(good)
		if ashore > 0:
			return -ashore
		var o := guests.offer_for(good)
		return mini(o.n - o.loaded, spare(good)) if o and o.taken and not guests.leaving else 0

	func accepts(good: StringName) -> bool:
		var o := guests.offer_for(good)
		return o != null and o.taken and not o.done()

	func spare(good: StringName) -> int:
		return guests.spare(good)

	func put(good: StringName, n: int) -> void:
		guests.load_up(good, n)

	func take(good: StringName, n: int) -> void:
		guests.hand_over(good, n)


## The merchant who is here or on the way (&"" = nobody), and their ship.
var merchant := &""
var boat_id := 0
var offers: Array[Offer] = []
## Theirs that porters have fetched already.
var ashore: Dictionary[StringName, int] = {}
## The player has said goodbye, or it is time to go.
var leaving := false
var leave_tick := 0
## When the next one may come (0 = there has never been a pier for one).
var next_tick := 0
var visits := 0
## Who will be the next, when that is known beforehand (HarbourOffice).
var expected := &""
## Everything they have brought so far.
var brought: Dictionary[StringName, int] = {}
## The last ones, so that somebody else comes next.
var _past: Array[StringName] = []
var _moored_at := 0
var _last_load := 0
var _sim: Simulation
var _fleet: FleetSystem


func _init(sim: Simulation, fleet: FleetSystem) -> void:
	_sim = sim
	_fleet = fleet


# --- the visit ----------------------------------------------------------------------------------------------

func boat() -> Boat:
	return _fleet.boats.get(boat_id)


func def() -> MerchantDef:
	return _sim.merchant_defs.get(merchant)


## This ship lies here and trades.
func here(b: Boat) -> bool:
	return b != null and b.id == boat_id and b.phase == Boat.Phase.MOORED


func is_place(id: int) -> bool:
	return boat_id > 0 and id == SeaTrade.place_id(boat_id)


func moored() -> bool:
	return here(boat())


## This good comes off that ship.
func brings(b: Boat, good: StringName) -> bool:
	return b.id == boat_id and offers.any(func(o: Offer) -> bool: return o.get_good == good)


func dock() -> Dock:
	if not moored() or foot() < 0:
		return null
	var d := Dock.new()
	d.guests = self
	return d


func foot() -> int:
	return _fleet.voyage.foot(boat())


func offer_for(good: StringName) -> Offer:
	for o: Offer in offers:
		if o.give == good:
			return o
	return null


## What the settlement can do without: neither food for the next days nor what was promised or is kept back.
func spare(good: StringName) -> int:
	return _fleet.trade.above(good)


## Theirs that is due and still on board.
func owed(good: StringName) -> int:
	var n: int = -ashore.get(good, 0)
	for o: Offer in offers:
		n += o.due() if o.get_good == good else 0
	return maxi(n, 0)


func owes() -> bool:
	return offers.any(func(o: Offer) -> bool: return owed(o.get_good) > 0)


func load_up(good: StringName, n: int) -> void:
	var o := offer_for(good)
	var b := boat()
	if o == null or n <= 0:
		return
	# whatever is more than agreed goes back
	var fits := clampi(o.n - o.loaded, 0, n)
	_sim.stockpile.add(good, n - fits)
	o.loaded += fits
	b.cargo[good] = b.cargo.get(good, 0) + fits
	_last_load = _sim.tick


func hand_over(good: StringName, n: int) -> void:
	var b := boat()
	ashore[good] = ashore.get(good, 0) + n
	brought[good] = brought.get(good, 0) + n
	b.cargo[good] = b.cargo.get(good, 0) - n
	if b.cargo[good] <= 0:
		b.cargo.erase(good)
	_last_load = _sim.tick


# --- the player ---------------------------------------------------------------------------------------------

func answer(what: What, index := 0) -> void:
	if not moored() and what == What.FAREWELL or merchant == &"":
		return
	if what == What.FAREWELL:
		leaving = true
	elif index >= 0 and index < offers.size() and not leaving:
		offers[index].taken = what == What.TAKE
	_sim.events.fleet_changed.emit()


# --- every tick ---------------------------------------------------------------------------------------------

func step() -> void:
	if _sim.merchant_defs.is_empty():
		return
	var b := boat()
	if b == null:
		if boat_id:
			_over()
		if _sim.tick % 60 == 0:
			_look_out()
		return
	match b.phase:
		Boat.Phase.MOORED:
			if _moored_at == 0:
				_moored_at = _sim.tick
				_last_load = _sim.tick
				_sim.chronicle.add(&"guest_moored", [def().display_name, b.name])
				_sim.events.fleet_changed.emit()
			if _sim.tick % 10 == 0 and (_fleet.voyage.at_pier(b) or _sim.tick >= leave_tick):
				_stay(b)
		Boat.Phase.VOYAGE:
			if _sim.tick >= b.end_tick():
				_fleet.forget(b)
				_over()


## Once an hour: is it time for somebody to come?
func _look_out() -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if minute < COME_FROM or minute > COME_TO or not _sim.roads.has_harbour():
		return
	if next_tick == 0:
		next_tick = _sim.tick + FIRST_GAP * GameCalendar.MINUTES_PER_DAY
	if _sim.tick < next_tick or not _fleet.voyage.may_sail():
		return
	var who: MerchantDef = _sim.merchant_defs.get(expected)
	if who == null or _liked(who).is_empty():
		who = _choose()  # nothing left of what they like: somebody else comes
	if who == null:
		return
	var b := _fleet.appear(who.ship, who.ship_name)
	if b == null:
		return
	merchant = who.id
	expected = &""
	boat_id = b.id
	offers = _offers(who)
	ashore.clear()
	leaving = false
	_moored_at = 0
	for o: Offer in offers:
		b.cargo[o.get_good] = b.cargo.get(o.get_good, 0) + o.m
	@warning_ignore("integer_division")
	leave_tick = (_sim.tick / GameCalendar.MINUTES_PER_DAY + 1) * GameCalendar.MINUTES_PER_DAY + LEAVE_AT
	_sim.chronicle.add(&"guest_sighted", [def().display_name, b.name])
	_sim.events.fleet_changed.emit()


## When the next one can be in sight: only in the morning.
func soonest() -> int:
	var at := maxi(next_tick, _sim.tick)
	var minute := at % GameCalendar.MINUTES_PER_DAY
	return at - minute + COME_FROM + (GameCalendar.MINUTES_PER_DAY if minute > COME_TO else 0) if minute < COME_FROM or minute > COME_TO else at


## Makes up their mind before they come: true when it is known now who it will be.
func expect() -> bool:
	var who := _choose()
	expected = who.id if who else &""
	return who != null


## Somebody whose crew likes what we have; whoever was not here for the longest time.
func _choose() -> MerchantDef:
	var fresh: Array[MerchantDef] = []
	var best: MerchantDef = null
	for id: StringName in _sim.merchant_defs:
		var one := _sim.merchant_defs[id]
		if _liked(one).is_empty():
			continue
		if id not in _past:
			fresh.append(one)
		elif best == null or _past.find(id) < _past.find(best.id):
			best = one
	return fresh[_sim.rng.randi_range(0, fresh.size() - 1)] if not fresh.is_empty() else best


func _liked(who: MerchantDef) -> Array[StringName]:
	var out: Array[StringName] = []
	for good: StringName in who.wants:
		if spare(good) >= LEAST:
			out.append(good)
	return out


func _offers(who: MerchantDef) -> Array[Offer]:
	var out: Array[Offer] = []
	var goods := _liked(who)
	var special := _sim.rng.randi_range(0, OFFERS - 1) if (visits + _sim.world_seed) % BARGAIN_EVERY == 1 else -1
	while out.size() < OFFERS and not goods.is_empty():
		var good := goods[_sim.rng.randi_range(0, goods.size() - 1)]
		goods.erase(good)
		var o := Offer.new()
		o.give = good
		# the last one is paid in gold, so that there is always something to choose from
		o.get_good = Letters.GOLD if out.size() == OFFERS - 1 else who.gives
		o.bargain = out.size() == special
		o.n = clampi(Letters.rounded(spare(good) * _sim.rng.randf_range(0.3, 0.55)), LEAST, MOST)
		_price(o, who.rate * (BARGAIN if o.bargain else 1.0))
		out.append(o)
	return out


## How much they give; for a whole number of theirs they ask for no more than that is worth.
func _price(o: Offer, rate: float) -> void:
	var values := _sim.balance.trade_values
	var one: float = values[o.give] * rate / values[o.get_good]
	o.m = clampi(floori(o.n * one), 1, 1000 if o.get_good == Letters.GOLD else MOST_GIVEN)
	o.n = clampi(ceili(o.m / one), 1, o.n if o.n * one >= 1.0 else MOST)


func _stay(b: Boat) -> void:
	var waits := _sim.tick - leave_tick
	if waits > PATIENCE and owes():
		# the way to the ship is gone: the sailors bring it themselves
		for o: Offer in offers:
			var n := owed(o.get_good)
			hand_over(o.get_good, n)
			_sim.stockpile.add(o.get_good, n)
	if owes() or _sim.logistics.expected(SeaTrade.place_id(b.id)):
		return
	var agreed := offers.filter(func(o: Offer) -> bool: return o.taken)
	var happy: bool = not agreed.is_empty() and agreed.all(func(o: Offer) -> bool: return o.done()) and agreed.size() == offers.size()
	if not (leaving or waits >= 0 or happy and _sim.tick - _last_load >= LINGER):
		return
	leaving = true
	if _fleet.voyage.may_sail() and _fleet.voyage.sail(b):
		_sim.chronicle.add(&"guest_left", [def().display_name, b.name])


func _over() -> void:
	_past.erase(merchant)
	_past.append(merchant)
	merchant = &""
	boat_id = 0
	offers.clear()
	ashore.clear()
	leaving = false
	_moored_at = 0
	visits += 1
	next_tick = _sim.tick + (GAP + _sim.rng.randi_range(0, GAP_MORE)) * GameCalendar.MINUTES_PER_DAY
	_sim.events.fleet_changed.emit()


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var list: Array = []
	for o: Offer in offers:
		list.append(o.to_dict())
	return {"who": merchant, "boat": boat_id, "offers": list, "ashore": ashore.duplicate(), "leaving": leaving, "leave": leave_tick,
		"next": next_tick, "visits": visits, "expected": expected, "brought": brought.duplicate(), "past": _past.duplicate(), "moored": _moored_at, "last": _last_load}


func from_dict(d: Dictionary) -> void:
	merchant = StringName(d.get("who", ""))
	boat_id = int(d.get("boat", 0))
	offers.clear()
	for o: Dictionary in d.get("offers", []):
		offers.append(Offer.from_dict(o))
	ashore = _numbers(d.get("ashore", {}))
	brought = _numbers(d.get("brought", {}))
	leaving = bool(d.get("leaving", false))
	leave_tick = int(d.get("leave", 0))
	next_tick = int(d.get("next", 0))
	visits = int(d.get("visits", 0))
	expected = StringName(d.get("expected", ""))
	_past.clear()
	for id: Variant in d.get("past", []):
		_past.append(StringName(id))
	_moored_at = int(d.get("moored", 0))
	_last_load = int(d.get("last", 0))


static func _numbers(d: Dictionary) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for good: Variant in d:
		out[StringName(good)] = int(d[good])
	return out
