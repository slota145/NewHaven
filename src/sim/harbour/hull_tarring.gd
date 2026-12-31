class_name HullTarring
extends RefCounted
## Tar for the hulls of our own ships. While a ship with sailors of its own lies at a pier and there is enough tar in the stores,
## two of its sailors fetch it barrel by barrel and paint the hull with long brushes. For a year such a ship is faster: on every
## way, and a merchant ship is back from the Old Continent a day sooner. Without tar nothing bad happens to any ship.
## One ship at a time, so the quay never gets crowded. Whoever is under way when the ship has to leave comes back first, and
## barrels that were not used yet wait on board for the next time.

const TAR := &"tar"
const HANDS := 2
## How much faster a tarred ship is, for how long, and how many days sooner it is back from the Old Continent.
const FASTER := 1.2
const LASTS := 24 * GameCalendar.MINUTES_PER_DAY
const SOONER := 1
## Hours in which it may begin, ticks of painting for each barrel, and how far sailors go for one (cells).
const FROM := 7 * 60
const TO := 14 * 60
## Nobody fetches a barrel or begins to paint later than this; what is there by then waits for the morning.
const LATE := 16 * 60
const PAINT := 28
const FAR := 260

enum Phase { FETCH, BRING, READY, HOME }


## A sailor who tars. walk is null while they stand beside the ship.
class Hand:
	extends RefCounted
	var number := 0
	var phase := Phase.READY
	var walk: Walk
	var cell := -1

	func to_dict() -> Dictionary:
		return {"n": number, "phase": phase, "walk": walk.to_dict() if walk else {}, "cell": cell}

	static func from_dict(d: Dictionary) -> Hand:
		var h := Hand.new()
		h.number = int(d["n"])
		h.phase = int(d["phase"]) as Phase
		var way: Dictionary = d["walk"]
		h.walk = Walk.from_dict(way) if not way.is_empty() else null
		h.cell = int(d["cell"])
		return h


## The ship that is being tarred (0 = none), who does it, and since when they paint (0 = not yet).
var ship := 0
var hands: Array[Hand] = []
var since := 0
## What they fetch, until when they begin, and when nobody begins with anything any more (minutes of the day).
var good := TAR
var until := TO
var late := LATE
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## Barrels for a hull.
func needs(boat: Boat) -> int:
	return _sim.fleet.def_of(boat.kind).tar


## Barrels on board that were not used yet.
func on_board(boat: Boat) -> int:
	return boat.tar


func _store(boat: Boat, n: int) -> void:
	boat.tar += n


## How much of the good there is in the stores; one of it is taken, or comes back.
func _left() -> int:
	return _sim.stockpile.amount(good)


func _take() -> void:
	_sim.stockpile.add(good, -1)


func _put_back() -> void:
	_sim.stockpile.add(good, 1)


## Ships at the piers it can be done to: number -> [the cell beside it, …].
func _ships() -> Dictionary[int, Array]:
	return _sim.tavern.ships_in()


## Nothing to do on this hull now.
func _has_it(boat: Boat) -> bool:
	return tarred(boat)


## Somebody else is busy at a ship: one job at a time.
func _others() -> bool:
	for job: HullTarring in [_sim.mending, _sim.tarring, _sim.fitting, _sim.stowing, _sim.dressing]:
		if job != self and job.ship:
			return true
	return false


func tarred(boat: Boat) -> bool:
	return _sim.tick < boat.tarred_until


## How fast a ship sails, against the others.
func speed_of(boat: Boat) -> float:
	return _sim.fleet.def_of(boat.kind).speed * (FASTER if tarred(boat) else 1.0)


## Days out of sight on the way to the Old Continent and back.
func days_away(boat: Boat, days: int) -> int:
	return maxi(days - (SOONER if tarred(boat) else 0), 1)


func paint_ticks(boat: Boat) -> int:
	return PAINT * needs(boat)


## How much of the hull is painted by now (0..1; 0 while nobody paints).
func painted(id: int, time: float) -> float:
	if id != ship or since == 0:
		return 0.0
	return clampf((time - since) / paint_ticks(_sim.fleet.boats[id]), 0.0, 1.0)


# --- every tick ---------------------------------------------------------------------------------------------

func step() -> void:
	if ship == 0:
		if _sim.tick % 10 == 7:
			_begin()
		return
	var boat: Boat = _sim.fleet.boats.get(ship)
	var foot := _sim.tavern.gangway(ship) if boat else -1
	if foot < 0:
		# no pier any more: nobody can go on
		_end()
		return
	if since:
		if _sim.tick >= since + paint_ticks(boat):
			_done(boat)
		return
	for i: int in range(hands.size() - 1, -1, -1):
		if not _go_on(hands[i], boat, foot):
			hands.remove_at(i)
	if hands.is_empty() or _late() and hands.all(func(h: Hand) -> bool: return h.phase == Phase.READY):
		_end()
	elif on_board(boat) >= needs(boat) and hands.all(func(h: Hand) -> bool: return h.phase == Phase.READY):
		_store(boat, -needs(boat))
		since = _sim.tick


func _begin() -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if minute < FROM or minute >= until or _sim.weather.raining() or _others():
		return
	var ships := _ships()
	for id: int in ships:
		var boat: Boat = _sim.fleet.boats.get(id)
		if boat == null or not wants(boat):
			continue
		var from: int = ships[id][0]
		var store := _sim.logistics.store_near(from, good)
		if store < 0:
			continue
		var way := _sim.paths.route(from, store)
		if way.is_empty() and from != store or way.size() > FAR:
			continue
		ship = id
		since = 0
		for i: int in HANDS:
			var h := Hand.new()
			h.number = i
			h.cell = from
			hands.append(h)
		return


func _late() -> bool:
	return _sim.calendar.minute_of_day(_sim.tick) >= late


## Our own ship, not tarred this year, and there is enough for all of it.
func wants(boat: Boat) -> bool:
	var def := _sim.fleet.def_of(boat.kind)
	return needs(boat) > 0 and not def.foreign and not boat.visitor and not boat.leaving and not _sim.gunnery.awaited(boat.id) and not _has_it(boat) \
		and on_board(boat) + _sim.stockpile.amount(good) >= needs(boat)


## False = back on board for good.
func _go_on(h: Hand, boat: Boat, foot: int) -> bool:
	if h.walk:
		if _sim.tick < h.walk.arrive_tick:
			return true
		_sim.paths.tread(h.walk.cells)
		h.cell = h.walk.cells[-1]
		h.walk = null
		match h.phase:
			Phase.HOME:
				return false
			Phase.FETCH:
				var there := _left() > 0
				if there:
					_take()
				h.phase = Phase.BRING if there else Phase.HOME
				return _walk(h, foot, h.number * 4)
			Phase.BRING:
				_store(boat, 1)
				h.phase = Phase.READY
	if h.phase != Phase.READY:
		return false
	if _late():
		return true
	# another barrel, unless those here and on the way are enough
	var coming := hands.filter(func(o: Hand) -> bool: return o.phase in [Phase.FETCH, Phase.BRING]).size()
	if on_board(boat) + coming < needs(boat):
		if _left() == 0:
			return false
		h.phase = Phase.FETCH
		return _walk(h, _sim.logistics.store_near(h.cell, good), 2 + h.number * 5)
	return true


## False = there is no way.
func _walk(h: Hand, to: int, wait: int) -> bool:
	var way := _sim.paths.route(h.cell, to) if to >= 0 else PackedInt32Array()
	if way.is_empty():
		if h.phase == Phase.BRING:
			_put_back()
		return false
	h.walk = _sim.paths.walk(way, _sim.tick + wait, 1.0)
	return true


func _done(boat: Boat) -> void:
	if boat.tarred_until == 0:
		_sim.chronicle.add(&"ship_tarred", [boat.name])
	boat.tarred_until = _sim.tick + LASTS
	boat.patched_until = 0  # all of it is black now
	_end()
	_sim.events.fleet_changed.emit()


func _end() -> void:
	for h: Hand in hands:
		if h.phase == Phase.BRING:
			_put_back()
	ship = 0
	since = 0
	hands.clear()


## The ship wants to sail: true while it has to wait. A hull that is being painted is finished first; who is on the way for
## tar turns round, and who has a barrel brings it on board.
func recall(id: int) -> bool:
	if id == 0 or id != ship:
		return false
	if since:
		return true
	var foot := _sim.tavern.gangway(ship)
	var out := false
	for h: Hand in hands:
		if h.phase == Phase.FETCH:
			var at := h.walk.cells[clampi(roundi(h.walk.progress(_sim.tick)), 0, h.walk.cells.size() - 1)]
			h.phase = Phase.HOME
			h.cell = at
			h.walk = null
			_walk(h, foot, 0)
		out = out or h.walk != null
	if not out:
		_end()
	return out


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"ship": ship, "since": since, "hands": hands.map(func(h: Hand) -> Dictionary: return h.to_dict())}


func from_dict(d: Dictionary) -> void:
	ship = int(d.get("ship", 0))
	since = int(d.get("since", 0))
	hands.clear()
	for h: Dictionary in d.get("hands", []):
		hands.append(Hand.from_dict(h))
