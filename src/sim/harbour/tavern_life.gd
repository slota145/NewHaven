class_name TavernLife
extends RefCounted
## The harbour tavern: sailors from the ships at the piers come for a mug and leave gold, and in the evening a few settlers
## come too, one plays and two dance (never more than EVENING of them, so that the settlement does not flock together).
## Drinks are what the settlement can spare; without them there is fish and cheese. Everything served was carried in before,
## and the gold waits in the house until a porter fetches it. Settlers and the crews of our own ships pay nothing.
## Here is who sits where and what they got; how it looks is worked out from this elsewhere.

const OPEN := 10 * 60
const LAST_CALL := 22 * 60
const CLOSE := 23 * 60
const DRINKS: Array[StringName] = [&"beer", &"cider"]
const FOOD: Array[StringName] = [&"cheese", &"fish"]
## How much of each it keeps ready.
const KEEP_DRINKS := 12
const KEEP_FOOD := 8
## Places: at the two tables, then the stool of whoever plays, then the two who dance.
const SEATS := 8
const STOOL := 8
const DANCE := 9
const PLACES := 11
## Most sailors at a time, and from one ship: the king's, a merchant's, our own.
const SAILORS := 6
const FROM_KING := 3
const FROM_GUEST := 2
const FROM_OURS := 1
## Pause between two sailors of the same ship, and how far they walk (cells).
const REST := 45
const FAR := 260
## Settlers of one evening, from when, and how far away they live at most (m).
const EVENING := 5
const EVENING_FROM := 20 * 60
const WALK := 100.0
## Ticks between the door and the seat; from sitting down to the first and the second round; the whole stay (and up to
## as many more); after so long without anything they go again.
const STEPS := 14
const SERVE := 14
const ROUND := 62
const STAY := 85
const THIRSTY := 40

enum Phase { COMING, SITTING, GOING }


## A sailor on shore. ship: number of our own or a merchant's ship, 0 = the king's.
class Guest:
	extends RefCounted
	var building := 0
	var ship := 0
	var number := 0
	var seat := 0
	var phase := Phase.COMING
	var walk: Walk
	var cell := -1
	## When they sat down, and when they go.
	var since := 0
	var until := 0
	var good := &""
	var rounds := 0

	func to_dict() -> Dictionary:
		return {"b": building, "ship": ship, "n": number, "seat": seat, "phase": phase, "walk": walk.to_dict() if walk else {},
			"cell": cell, "since": since, "until": until, "good": good, "rounds": rounds}

	static func from_dict(d: Dictionary) -> Guest:
		var g := Guest.new()
		g.building = int(d["b"])
		g.ship = int(d["ship"])
		g.number = int(d["n"])
		g.seat = int(d["seat"])
		g.phase = int(d["phase"]) as Phase
		var way: Dictionary = d["walk"]
		g.walk = Walk.from_dict(way) if not way.is_empty() else null
		g.cell = int(d["cell"])
		g.since = int(d["since"])
		g.until = int(d["until"])
		g.good = StringName(d["good"])
		g.rounds = int(d["rounds"])
		return g


var sailors: Array[Guest] = []
## Settlers of this evening: citizen -> [building, place]; and what they have been given.
var evening: Dictionary[int, Array] = {}
var treated: Dictionary[int, StringName] = {}
## Money that is not a whole coin yet (hundredths), by building; coins and guests so far.
var till: Dictionary[int, int] = {}
var earned := 0
var served := 0
var _next: Dictionary[int, int] = {}
var _count := 0
var _told_day := -1
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


# --- the house ----------------------------------------------------------------------------------------------

func houses() -> Array[Building]:
	var out: Array[Building] = []
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if b.done and def and def.tavern:
			out.append(b)
	return out


static func hours(minute: int) -> bool:
	return minute >= OPEN and minute < CLOSE


## In the rain and in winter everybody sits inside.
func indoors() -> bool:
	return _sim.weather.raining() or _sim.calendar.season(_sim.tick) == 3


## An innkeeper is in the house.
func attended(b: Building) -> bool:
	for c: Citizen in _sim.workforce.workers_of(b.id):
		if c.act == Citizen.Act.WORK and c.walk == null and c.building_id == b.id:
			return true
	return false


static func anything(b: Building) -> bool:
	for good: StringName in DRINKS + FOOD:
		if b.input.get(good, 0) > 0:
			return true
	return false


static func has_drinks(b: Building) -> bool:
	return b.input.get(DRINKS[0], 0) + b.input.get(DRINKS[1], 0) > 0


func status(b: Building) -> ProductionSystem.Status:
	b.cycle_active = false
	if not hours(_sim.calendar.minute_of_day(_sim.tick)):
		return ProductionSystem.Status.OFF_HOURS
	return ProductionSystem.Status.WORKING if anything(b) else ProductionSystem.Status.NO_INPUT


static func wanted(good: StringName) -> int:
	return KEEP_DRINKS if good in DRINKS else KEEP_FOOD


## Who sits or stands at a place now: Guest, Citizen, or null.
func at_place(building: int, place: int) -> RefCounted:
	for g: Guest in sailors:
		if g.building == building and g.seat == place and g.phase == Phase.SITTING:
			return g
	for id: int in evening:
		if evening[id][0] == building and evening[id][1] == place:
			var c: Citizen = _sim.population.citizens.get(id)
			return c if is_here(c) else null
	return null


## Everybody who is in the house or before it.
func company(building: int) -> int:
	var n := 0
	for place: int in PLACES:
		n += 1 if at_place(building, place) else 0
	return n


## Somebody plays, and people listen.
func music(building: int) -> bool:
	return at_place(building, STOOL) != null


# --- every tick ---------------------------------------------------------------------------------------------

func step() -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	for i: int in range(sailors.size() - 1, -1, -1):
		if not _go_on(sailors[i]):
			sailors.remove_at(i)
	if minute == EVENING_FROM:
		_invite()
	elif minute == 0:
		evening.clear()
		treated.clear()
	if not evening.is_empty() and minute % 5 == 0:
		_treat()
	if _sim.tick % 10 == 0 and minute >= OPEN and minute < LAST_CALL:
		_call_sailors()


## False = back on board.
func _go_on(g: Guest) -> bool:
	var b: Building = _sim.buildings.buildings.get(g.building)
	match g.phase:
		Phase.COMING:
			if b == null:
				_send_back(g)
			elif _sim.tick >= g.walk.arrive_tick:
				_sim.paths.tread(g.walk.cells)
				g.cell = g.walk.cells[-1]
				g.walk = null
				g.phase = Phase.SITTING
				g.since = _sim.tick + STEPS
				_count += 1
				g.until = g.since + STAY + absi(hash(Vector2i(_sim.tick, _count))) % STAY
		Phase.SITTING:
			var here := _sim.tick - g.since
			if b == null or _sim.calendar.minute_of_day(_sim.tick) >= CLOSE - 5 or _sim.tick >= g.until or here > THIRSTY and g.rounds == 0:
				_send_back(g)
			elif here >= SERVE + g.rounds * ROUND and g.rounds < 2 and here % 3 == 0 and attended(b):
				_serve(g, b)
		Phase.GOING:
			if g.walk == null:
				return false
			if _sim.tick >= g.walk.arrive_tick:
				_sim.paths.tread(g.walk.cells)
				_next[g.ship] = _sim.tick + REST
				return false
	return g.phase != Phase.GOING or g.walk != null


func _serve(g: Guest, b: Building) -> void:
	var good := _pour(b, g.number + g.rounds + g.ship)
	if good == &"":
		return
	g.good = good
	g.rounds += 1
	if _ours(g.ship):
		return
	# they pay what it is worth, coin by coin
	var values := _sim.balance.trade_values
	@warning_ignore("integer_division")
	till[b.id] = till.get(b.id, 0) + int(values.get(good, 0)) * 100 / int(values[Letters.GOLD])
	while till[b.id] >= 100:
		till[b.id] -= 100
		b.output[Letters.GOLD] = b.output.get(Letters.GOLD, 0) + 1
		earned += 1
		if earned == 1:
			_sim.chronicle.add(&"tavern_gold", [])


## Takes one thing from what stands ready: a drink, by turns, or something to eat.
func _pour(b: Building, turn: int) -> StringName:
	for list: Array[StringName] in [DRINKS, FOOD]:
		for i: int in 2:
			var good: StringName = list[(turn + i) % 2]
			if b.input.get(good, 0) > 0:
				b.input[good] -= 1
				served += 1
				return good
	return &""


# --- sailors ------------------------------------------------------------------------------------------------

func _ours(ship: int) -> bool:
	return ship > 0 and ship != _sim.fleet.guests.boat_id


## Ships at the piers whose sailors may go ashore: number -> [cell beside it, how many].
func _ships() -> Dictionary[int, Array]:
	var out: Dictionary[int, Array] = {}
	var king := _sim.harbour.ship
	if king and king.phase == Ship.Phase.MOORED and _sim.tick < king.leave_tick - 4 * 60:
		out[0] = [_sim.region.index(king.berth.foot.x, king.berth.foot.y), FROM_KING, king.name]
	for id: int in _sim.fleet.boats:
		var boat: Boat = _sim.fleet.boats[id]
		if boat.phase != Boat.Phase.MOORED or boat.leaving or not _sim.fleet.has_sailors(boat):
			continue
		var guest := id == _sim.fleet.guests.boat_id
		if guest and (_sim.fleet.guests.leaving or _sim.tick > _sim.fleet.guests.leave_tick - 2 * 60):
			continue
		var foot := _sim.fleet.voyage.foot(boat)
		if foot >= 0:
			out[id] = [foot, FROM_GUEST if guest else FROM_OURS, boat.name]
	return out


## One more sailor of every ship that has some to spare.
func _call_sailors() -> void:
	var places := houses().filter(func(b: Building) -> bool: return b.workers > 0 and not b.paused and anything(b) and attended(b))
	if places.is_empty():
		return
	var ships := _ships()
	for ship: int in ships:
		if sailors.size() >= SAILORS or _sim.tick < _next.get(ship, 0):
			continue
		var numbers := {}
		for g: Guest in sailors:
			if g.ship == ship:
				numbers[g.number] = true
		if numbers.size() >= int(ships[ship][1]):
			continue
		var from: int = ships[ship][0]
		var best: Building = null
		var way := PackedInt32Array()
		for b: Building in places:
			var there := _sim.paths.route(from, _sim.routine.door_cell(b))
			if not there.is_empty() and there.size() <= FAR and (best == null or there.size() < way.size()):
				best = b
				way = there
		var seat := _free_seat(best) if best else -1
		_next[ship] = _sim.tick + REST
		if seat < 0:
			continue
		var g := Guest.new()
		g.building = best.id
		g.ship = ship
		while numbers.has(g.number):
			g.number += 1
		g.seat = seat
		g.walk = _sim.paths.walk(way, _sim.tick, 1.0)
		sailors.append(g)
		var day := _sim.calendar.day(_sim.tick)
		if _told_day != day and not _ours(ship):
			_told_day = day
			_sim.chronicle.add(&"tavern_sailors", [ships[ship][2]])


## Best opposite somebody: one likes to clink mugs.
func _free_seat(b: Building) -> int:
	var taken := {}
	for g: Guest in sailors:
		if g.building == b.id:
			taken[g.seat] = true
	for id: int in evening:
		if evening[id][0] == b.id:
			taken[evening[id][1]] = true
	var any := -1
	for seat: int in SEATS:
		if taken.has(seat):
			continue
		if taken.has(seat ^ 1):
			return seat
		if any < 0:
			any = seat
	return any


func _send_back(g: Guest) -> void:
	var from := g.cell
	if g.walk:
		from = g.walk.cells[clampi(roundi(g.walk.progress(_sim.tick)), 0, g.walk.cells.size() - 1)]
	var foot := -1
	if g.ship == 0:
		var king := _sim.harbour.ship
		foot = _sim.region.index(king.berth.foot.x, king.berth.foot.y) if king and king.phase == Ship.Phase.MOORED else -1
	else:
		var boat: Boat = _sim.fleet.boats.get(g.ship)
		foot = _sim.fleet.voyage.foot(boat) if boat and boat.phase == Boat.Phase.MOORED else -1
	var way := _sim.paths.route(from, foot) if foot >= 0 else PackedInt32Array()
	# first down the steps
	g.walk = _sim.paths.walk(way, _sim.tick + (STEPS if g.phase == Phase.SITTING else 0), 1.0) if not way.is_empty() else null
	g.phase = Phase.GOING


## The ship wants to sail: whoever of its crew is ashore comes back. True while it has to wait for them.
func recall(ship: int) -> bool:
	var out := false
	for g: Guest in sailors:
		if g.ship != ship:
			continue
		if g.phase != Phase.GOING:
			_send_back(g)
		out = out or g.walk != null
	return out


# --- settlers -----------------------------------------------------------------------------------------------

## Others every evening; a couple for the dance, one to play, and two for the tables.
func _invite() -> void:
	evening.clear()
	treated.clear()
	if _sim.feast.soon() or _sim.weather.raining():
		return
	var day := _sim.calendar.day(_sim.tick)
	for b: Building in houses():
		if b.workers <= 0 or b.paused or not anything(b):
			continue
		var some: Array[Citizen] = []
		for id: int in _sim.population.citizens:
			var c: Citizen = _sim.population.citizens[id]
			if c.stage == Citizen.Stage.CHILD or c.workplace_id == b.id or evening.has(id) or c.act == Citizen.Act.ABOARD:
				continue
			if Walk.centre(_sim.routine.home_cell(c), _sim.region.size).distance_to(b.middle()) <= WALK:
				some.append(c)
		some.sort_custom(func(x: Citizen, y: Citizen) -> bool: return _mood(x, day) < _mood(y, day))
		var door := _sim.routine.door_cell(b)
		var come: Array[Citizen] = []
		for c: Citizen in some:
			var partner: Citizen = _sim.population.citizens.get(c.partner_id)
			if partner and c.stage == Citizen.Stage.ADULT and partner in some and _sim.routine.dry_way(_sim.routine.home_cell(c), door):
				come = [c, partner]
				break
		var pair := come.size() == 2
		for c: Citizen in some:
			if come.size() >= EVENING:
				break
			if c not in come and _sim.routine.dry_way(_sim.routine.home_cell(c), door):
				come.append(c)
		var places: Array[int] = [STOOL]
		if pair:
			places = [DANCE, DANCE + 1, STOOL]
		for c: Citizen in come:
			var place: int = places.pop_front() if not places.is_empty() else _free_seat(b)
			if place < 0:
				break
			evening[c.id] = [b.id, place]
			if c.act == Citizen.Act.HOME:
				_sim.routine.replan(c)


static func _mood(c: Citizen, day: int) -> int:
	return absi(hash(Vector3i(c.id, day, 77)))


## Whether somebody goes to the tavern now (or stays there).
func calls(c: Citizen) -> bool:
	if not evening.has(c.id) or not _sim.buildings.buildings.has(evening[c.id][0]):
		return false
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	return minute >= EVENING_FROM and minute < CLOSE


func house_of(c: Citizen) -> Building:
	return _sim.buildings.buildings.get(evening[c.id][0]) if evening.has(c.id) else null


func left() -> int:
	return maxi(CLOSE - _sim.calendar.minute_of_day(_sim.tick), 1)


func is_here(c: Citizen) -> bool:
	return c != null and c.act == Citizen.Act.TAVERN and c.walk == null and evening.has(c.id)


## Everybody gets one thing in an evening.
func _treat() -> void:
	for id: int in evening:
		var c: Citizen = _sim.population.citizens.get(id)
		var b: Building = _sim.buildings.buildings.get(evening[id][0])
		if not treated.has(id) and b and is_here(c) and attended(b):
			var good := _pour(b, id)
			if good != &"":
				treated[id] = good


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var list: Array = []
	for g: Guest in sailors:
		list.append(g.to_dict())
	return {"sailors": list, "evening": evening.duplicate(true), "treated": treated.duplicate(), "till": till.duplicate(), "earned": earned,
		"served": served, "next": _next.duplicate(), "count": _count, "told": _told_day}


func from_dict(d: Dictionary) -> void:
	sailors.clear()
	for g: Dictionary in d.get("sailors", []):
		sailors.append(Guest.from_dict(g))
	evening.clear()
	var there: Dictionary = d.get("evening", {})
	for id: Variant in there:
		evening[int(id)] = [int(there[id][0]), int(there[id][1])]
	treated.clear()
	var given: Dictionary = d.get("treated", {})
	for id: Variant in given:
		treated[int(id)] = StringName(given[id])
	till = _numbers(d.get("till", {}))
	_next = _numbers(d.get("next", {}))
	earned = int(d.get("earned", 0))
	served = int(d.get("served", 0))
	_count = int(d.get("count", 0))
	_told_day = int(d.get("told", -1))


static func _numbers(d: Dictionary) -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	for id: Variant in d:
		out[int(id)] = int(d[id])
	return out
