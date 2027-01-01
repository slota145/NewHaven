class_name HullDressing
extends HullTarring
## The player wishes a ship to look otherwise (ShipDress): gold and goods are paid at once, then two of its people fetch paints
## and carvings from the stores, paint the hull and put up one thing after another. Nobody waits for that: a ship may sail
## half painted, what is done stays done, and the rest follows at the next pier.

## Ticks for the paint and for any other thing.
const PAINTING := 90
const OTHER := 30
const LOADS := 2

## What is still to be done since they began, in this order.
var plan: Array[StringName] = []


func _init(sim: Simulation) -> void:
	super(sim)
	good = &"planks"
	# four hours for everything: they are done before the evening
	until = 13 * 60
	late = 15 * 60


## Any ship that was built here: who has ever tried to paint the captured raven knows why.
func may(boat: Boat) -> bool:
	return boat != null and not boat.visitor and not boat.corsair and not _sim.fleet.def_of(boat.kind).foreign and not _sim.fleet.def_of(boat.kind).prize


func unlocked(option: StringName) -> bool:
	return option != ShipDress.TROPHY or _sim.commissions.wins.any(func(n: int) -> bool: return n > 0)


## What has to be paid now if the ship shall look like that: what was paid for and not done yet comes back first.
func to_pay(boat: Boat, wish: Dictionary[StringName, StringName]) -> Dictionary[StringName, int]:
	var big := _sim.fleet.def_of(boat.kind).big
	var out := ShipDress.cost(boat.dress, wish, big)
	var back := ShipDress.cost(boat.dress, boat.wish, big)
	for thing: StringName in back:
		out[thing] = out.get(thing, 0) - back[thing]
		if out[thing] == 0:
			out.erase(thing)
	return out


func order(boat_id: int, wish: Dictionary[StringName, StringName]) -> bool:
	var boat: Boat = _sim.fleet.boats.get(boat_id)
	if not may(boat):
		return false
	for slot: StringName in wish:
		if not ShipDress.known(slot, wish[slot]) or wish[slot] != boat.dress.get(slot, &"") and not unlocked(wish[slot]):
			return false
	if ShipDress.changes(boat.wish, wish).is_empty():
		return false
	var pay := to_pay(boat, wish)
	var takes: Dictionary[StringName, int] = {}
	for thing: StringName in pay:
		if pay[thing] > 0:
			takes[thing] = pay[thing]
	if not _sim.stockpile.has_all(takes):
		_sim.events.command_failed.emit("Na taki strój okrętu brakuje złota albo towarów")
		return false
	_sim.stockpile.take_all(takes)
	for thing: StringName in pay:
		if pay[thing] < 0:
			_sim.stockpile.add(thing, -pay[thing])
	boat.wish = wish.duplicate()
	if ship == boat.id and since:
		# they put the brushes down and begin again with the new wish; the paints are there already
		boat.gear = LOADS
		since = 0
		plan.clear()
	_sim.events.fleet_changed.emit()
	return true


func needs(_boat: Boat) -> int:
	return LOADS


func on_board(boat: Boat) -> int:
	return boat.gear


func _store(boat: Boat, n: int) -> void:
	boat.gear = maxi(boat.gear + n, 0)


# everything was paid when it was ordered

func _left() -> int:
	return LOADS


func _take() -> void:
	pass


func _put_back() -> void:
	pass


## The cutters, too: they have no sailors, so people of the harbour do it.
func _ships() -> Dictionary[int, Array]:
	var out := super()
	for boat: Boat in _sim.fleet.boats.values():
		if not out.has(boat.id) and boat.phase == Boat.Phase.MOORED and boat.crew.is_empty() and not _sim.fleet.has_sailors(boat):
			var foot := _sim.fleet.voyage.foot(boat)
			if foot >= 0:
				out[boat.id] = [foot]
	return out


func wants(boat: Boat) -> bool:
	return may(boat) and not boat.leaving and not _sim.gunnery.awaited(boat.id) and not ShipDress.changes(boat.dress, boat.wish).is_empty()


static func ticks_of(slot: StringName) -> int:
	return PAINTING if slot == &"paint" else OTHER


func paint_ticks(_boat: Boat) -> int:
	var sum := 0
	for slot: StringName in plan:
		sum += ticks_of(slot)
	return maxi(sum, 1)


## What they are at with that ship, and how far (0..1); nothing: ["", 0.0].
func at_work(id: int, time: float) -> Array:
	if id == ship and since:
		var from := float(since)
		for slot: StringName in plan:
			if time < from + ticks_of(slot):
				return [slot, clampf((time - from) / ticks_of(slot), 0.0, 1.0)]
			from += ticks_of(slot)
	return [&"", 0.0]


func step() -> void:
	var before := ship
	super()
	var boat: Boat = _sim.fleet.boats.get(ship)
	if boat == null or since == 0:
		return
	if before == ship and plan.is_empty():
		plan = ShipDress.changes(boat.dress, boat.wish)
		if plan.is_empty():
			_end()  # the player has thought better of it
			return
	var from := since
	for slot: StringName in plan:
		from += ticks_of(slot)
		if _sim.tick >= from and boat.dress.get(slot, &"") != boat.wish.get(slot, &""):
			_put_on(boat, slot)


static func _put_on(boat: Boat, slot: StringName) -> void:
	if boat.wish.has(slot):
		boat.dress[slot] = boat.wish[slot]
	else:
		boat.dress.erase(slot)


func _done(boat: Boat) -> void:
	if plan.is_empty():
		return  # they have only just begun
	for slot: StringName in plan:
		_put_on(boat, slot)
	_sim.chronicle.add(&"ship_dressed", [boat.name])
	_end()
	_sim.events.fleet_changed.emit()


func _end() -> void:
	super()
	plan.clear()


## Nobody waits for the paint to dry.
func recall(id: int) -> bool:
	if id and id == ship and since:
		(_sim.fleet.boats[id] as Boat).gear = LOADS  # the rest of the paint stays on board
		_end()
		return false
	return super(id)


func to_dict() -> Dictionary:
	var d := super()
	d["plan"] = plan.map(func(s: StringName) -> String: return String(s))
	return d


func from_dict(d: Dictionary) -> void:
	super(d)
	plan.clear()
	for s: Variant in d.get("plan", []):
		plan.append(StringName(str(s)))
