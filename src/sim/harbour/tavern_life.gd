class_name TavernLife
extends RefCounted
## The harbour tavern: sailors from the ships at the piers come for a mug and leave gold, and in the evening a few settlers
## come too, one plays and two dance (never more than EVENING of them, so that the settlement does not flock together).
## Drinks are what the settlement can spare; without them there is fish and cheese. Everything served was carried in before,
## and the gold waits in the house until a porter fetches it. Settlers and the crews of our own ships pay nothing.
## The inn in the middle of the settlement (BuildingDef.inn) works the same way, but it is for the settlers: old neighbours over
## a game of draughts in the afternoon, and in the evening skittles or a dance, a family, somebody asleep by the fire. Children
## get apple juice. Everybody goes to one house in an evening, or to none, and most stay at home.
## Here is who sits where and what they got; how it looks is worked out from this elsewhere.

const OPEN := 10 * 60
const LAST_CALL := 22 * 60
const CLOSE := 23 * 60
const DRINKS: Array[StringName] = [&"beer", &"cider", &"mead", &"wine"]
const FOOD: Array[StringName] = [&"cheese", &"fish"]
## At the inn: bread and cheese, and apples as pie (as juice for children).
const JUICE := &"apples"
const INN_FOOD: Array[StringName] = [&"cheese", JUICE]
## A dish for connoisseurs: every third thing served, as long as there are truffles.
const TREAT := &"truffles"
const KEEP_TREAT := 4
## From autumn on, and in the rain, the innkeeper warms the drinks with a pinch of spices: guests pay half as much again
## for such a mug, and settlers do not feel the cold until the next noon. One pinch is enough for so many mugs.
const SPICES := &"spices"
const MULLED := &"mulled"
const PINCH := 4
const DEARER := 150
const WARM_UNTIL := 12 * 60
## How much of each it keeps ready.
const KEEP_DRINKS := 12
const KEEP_FOOD := 8
## Places: at the two tables, then the stool of whoever plays, then the two who dance.
const SEATS := 8
const STOOL := 8
const DANCE := 9
const PLACES := 11
## At the inn: 0-3 at the long table, then two at the draughts board, two on the bench around the linden tree, the stool and
## the two who dance (as above), two who play skittles, the armchair, and two children.
const INN_SEATS := 4
const DRAUGHTS := 4
const LINDEN := 6
const SKITTLES := 11
const ARMCHAIR := 13
const CHILDREN := 14
const INN_PLACES := 16
## Most sailors at a time, and from one ship: the king's, a merchant's, our own.
const SAILORS := 6
const FROM_KING := 3
const FROM_GUEST := 2
const FROM_OURS := 1
## Most of them at the inn, which every third one visits.
const SAILORS_INN := 2
## Pause between two sailors of the same ship, and how far they walk (cells).
const REST := 45
const FAR := 260
## Settlers of one evening, from when, and how far away they live at most (m).
const EVENING := 5
const EVENING_FROM := 20 * 60
const EVENING_INN := 9
## No more than one of so many people is out in one house.
const SHARE := 4
## The old ones who play draughts in the afternoon, and when children have to go home.
const AFTERNOON_FROM := 14 * 60
const AFTERNOON_TO := 18 * 60
const BEDTIME := 21 * 60 + 30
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
## Settlers of this evening (or afternoon): citizen -> [building, place, from, until (minutes of the day)]; and what they have been given.
var evening: Dictionary[int, Array] = {}
var treated: Dictionary[int, StringName] = {}
## Money that is not a whole coin yet (hundredths), by building; coins and guests so far.
var till: Dictionary[int, int] = {}
var earned := 0
## Mugs that can still be warmed with the pinch that is in the pot, by building.
var pots: Dictionary[int, int] = {}
var _warmed_told := false
var served := 0
var _next: Dictionary[int, int] = {}
## What the last drink was worth before it was warmed.
var _worth := 0
var _count := 0
## Workers in good spirits whose minute counts twice now, per building.
var _brisk: Dictionary[int, int] = {}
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


func is_inn(b: Building) -> bool:
	return b != null and (_sim.building_defs[b.def_id] as BuildingDef).inn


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
	for good: StringName in DRINKS + FOOD + INN_FOOD + [TREAT]:
		if b.input.get(good, 0) > 0:
			return true
	return false


static func has_drinks(b: Building) -> bool:
	return DRINKS.any(func(good: StringName) -> bool: return b.input.get(good, 0) > 0)


func status(b: Building) -> ProductionSystem.Status:
	b.cycle_active = false
	if not hours(_sim.calendar.minute_of_day(_sim.tick)):
		return ProductionSystem.Status.OFF_HOURS
	return ProductionSystem.Status.WORKING if anything(b) else ProductionSystem.Status.NO_INPUT


static func wanted(good: StringName) -> int:
	return KEEP_DRINKS if good in DRINKS else KEEP_TREAT if good in [TREAT, SPICES] else KEEP_FOOD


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
	for place: int in INN_PLACES if is_inn(_sim.buildings.buildings.get(building)) else PLACES:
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
	elif minute == AFTERNOON_FROM:
		_invite_old()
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
	till[b.id] = till.get(b.id, 0) + (_worth * DEARER if good == MULLED else int(values.get(good, 0)) * 100) / int(values[Letters.GOLD])
	while till[b.id] >= 100:
		till[b.id] -= 100
		b.output[Letters.GOLD] = b.output.get(Letters.GOLD, 0) + 1
		earned += 1
		if earned == 1:
			_sim.chronicle.add(&"tavern_gold", [])


## Takes one thing from what stands ready: a drink, by turns, or something to eat. Children get juice.
func _pour(b: Building, turn: int, child := false) -> StringName:
	if child:
		if b.input.get(JUICE, 0) <= 0:
			return &""
		b.input[JUICE] -= 1
		served += 1
		return JUICE
	if turn % 3 == 2 and b.input.get(TREAT, 0) > 0:
		b.input[TREAT] -= 1
		served += 1
		return TREAT
	var lists: Array[Array] = [DRINKS, INN_FOOD if is_inn(b) else FOOD]
	for list: Array in lists:
		for i: int in list.size():
			var good: StringName = list[(turn + i) % list.size()]
			if b.input.get(good, 0) > 0:
				b.input[good] -= 1
				served += 1
				return MULLED if good in DRINKS and _warms(b, good) else good
	return &""


## Something to drink, warm or cold.
static func drink(good: StringName) -> bool:
	return good == MULLED or good in DRINKS


## It is the weather for something hot.
func chilly() -> bool:
	return _sim.weather.raining() or _sim.calendar.season(_sim.tick) >= 2


## Whether the drink is served hot; takes a pinch of spices when the pot has none.
func _warms(b: Building, good: StringName) -> bool:
	if not chilly():
		return false
	if pots.get(b.id, 0) <= 0:
		if b.input.get(SPICES, 0) <= 0:
			return false
		b.input[SPICES] -= 1
		pots[b.id] = PINCH
	pots[b.id] -= 1
	_worth = int(_sim.balance.trade_values.get(good, 0))
	if not _warmed_told:
		_warmed_told = true
		_sim.chronicle.add(&"first_mulled", [])
	return true


# --- sailors ------------------------------------------------------------------------------------------------

func _ours(ship: int) -> bool:
	return ship > 0 and ship != _sim.fleet.guests.boat_id


## Ships at the piers whose sailors may go ashore: number -> [cell beside it, how many, name].
func ships_in() -> Dictionary[int, Array]:
	var out: Dictionary[int, Array] = {}
	var king := _sim.harbour.ship
	if king and king.phase == Ship.Phase.MOORED and _sim.tick < king.leave_tick - 4 * 60:
		out[0] = [_sim.region.index(king.berth.foot.x, king.berth.foot.y), FROM_KING, king.name]
	for id: int in _sim.fleet.boats:
		var boat: Boat = _sim.fleet.boats[id]
		if boat.phase != Boat.Phase.MOORED or boat.leaving or _sim.gunnery.awaited(id) or not _sim.fleet.has_sailors(boat):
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
	var ships := ships_in()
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
		# now and then somebody wants to see the settlement and walks on to the inn
		var inland := _count % 3 == 2
		var some := places.filter(func(b: Building) -> bool: return is_inn(b) == inland)
		for b: Building in some if not some.is_empty() else places:
			if is_inn(b) and sailors.filter(func(g: Guest) -> bool: return g.building == b.id).size() >= SAILORS_INN:
				continue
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
		if _told_day != day and not _ours(ship) and not is_inn(best):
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
	for seat: int in INN_SEATS if is_inn(b) else SEATS:
		if taken.has(seat):
			continue
		if taken.has(seat ^ 1):
			return seat
		if any < 0:
			any = seat
	return any


## The cell from which one goes on board of a ship at a pier (-1 = it is not there).
func gangway(ship: int) -> int:
	if ship == 0:
		var king := _sim.harbour.ship
		return _sim.region.index(king.berth.foot.x, king.berth.foot.y) if king and king.phase == Ship.Phase.MOORED else -1
	var boat: Boat = _sim.fleet.boats.get(ship)
	return _sim.fleet.voyage.foot(boat) if boat and boat.phase == Boat.Phase.MOORED else -1


func _send_back(g: Guest) -> void:
	var from := g.cell
	if g.walk:
		from = g.walk.cells[clampi(roundi(g.walk.progress(_sim.tick)), 0, g.walk.cells.size() - 1)]
	var foot := gangway(g.ship)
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
		var some := _neighbours(b)
		if is_inn(b):
			_fill_inn(b, some, day)
			continue
		var come := _couple(b, some)
		var pair := not come.is_empty()
		for c: Citizen in some:
			if come.size() >= _most(EVENING):
				break
			if c not in come and _reaches(c, b):
				come.append(c)
		var places: Array[int] = [STOOL]
		if pair:
			places = [DANCE, DANCE + 1, STOOL]
		for c: Citizen in come:
			_seat(c, b, places.pop_front() if not places.is_empty() else _free_seat(b))


## A small settlement sends fewer.
func _most(limit: int) -> int:
	@warning_ignore("integer_division")
	return clampi(_sim.population.citizens.size() / SHARE, mini(3, limit), limit)


func _seat(c: Citizen, b: Building, place: int, from := EVENING_FROM, until := CLOSE) -> void:
	if place < 0:
		return
	evening[c.id] = [b.id, place, from, until]
	if c.act == Citizen.Act.HOME:
		_sim.routine.replan(c)


## Grown-ups who live near and have nothing else to do, in the order of who feels like it today.
func _neighbours(b: Building) -> Array[Citizen]:
	var day := _sim.calendar.day(_sim.tick)
	var some: Array[Citizen] = []
	for id: int in _sim.population.citizens:
		var c: Citizen = _sim.population.citizens[id]
		if c.stage == Citizen.Stage.CHILD or c.workplace_id == b.id or evening.has(id) or _sim.bath.guests.has(id) or c.act == Citizen.Act.ABOARD:
			continue
		if Walk.centre(_sim.routine.home_cell(c), _sim.region.size).distance_to(b.middle()) <= WALK:
			some.append(c)
	some.sort_custom(func(x: Citizen, y: Citizen) -> bool: return _mood(x, day) < _mood(y, day))
	return some


func _reaches(c: Citizen, b: Building) -> bool:
	return _sim.routine.dry_way(_sim.routine.home_cell(c), _sim.routine.door_cell(b))


## The first two of them who live together, or nobody.
func _couple(b: Building, some: Array[Citizen]) -> Array[Citizen]:
	for c: Citizen in some:
		var partner: Citizen = _sim.population.citizens.get(c.partner_id)
		if partner and c.stage == Citizen.Stage.ADULT and partner in some and _reaches(c, b):
			return [c, partner]
	return []


## Whether there is a dance at the inn this evening; otherwise they play skittles (not in the winter).
func dances(day: int) -> bool:
	return day % 2 == 0 or _sim.calendar.season(_sim.tick) == 3


## An evening at the inn: first what everybody comes to see, then old people and children, and the rest at the tables.
func _fill_inn(b: Building, some: Array[Citizen], day: int) -> void:
	var most := _most(EVENING_INN)
	var come := 0
	var dance := dances(day)
	if dance:
		var pair := _couple(b, some)
		for i: int in pair.size():
			_seat(pair[i], b, DANCE + i)
			some.erase(pair[i])
			come += 1
	# one to play, or two at the skittles; then somebody old for the armchair, and a family
	var wanted: Array[int] = [STOOL]
	if not dance:
		wanted = [SKITTLES, SKITTLES + 1]
	for place: int in wanted:
		var who := _first(b, some, func(c: Citizen) -> bool: return c.stage == Citizen.Stage.ADULT)
		if who and come < most:
			_seat(who, b, place)
			some.erase(who)
			come += 1
	var old := _first(b, some, func(c: Citizen) -> bool: return c.stage == Citizen.Stage.ELDER)
	if old and come < most:
		_seat(old, b, ARMCHAIR)
		some.erase(old)
		come += 1
	var parent := _first(b, some, func(c: Citizen) -> bool: return not _children(c).is_empty())
	if parent and come + 1 < most:
		_seat(parent, b, 0)
		some.erase(parent)
		come += 1
		var children := _children(parent)
		for i: int in mini(children.size(), 2):
			if come < most:
				_seat(children[i], b, CHILDREN + i, EVENING_FROM, BEDTIME)
				come += 1
	for place: int in [DRAUGHTS, DRAUGHTS + 1, LINDEN, LINDEN + 1, 1, 2, 3]:
		if come >= most:
			return
		# the board is for the old ones, if there are any left
		var who := _first(b, some, func(c: Citizen) -> bool: return place > DRAUGHTS + 1 or c.stage == Citizen.Stage.ELDER)
		if who == null:
			who = _first(b, some, func(_c: Citizen) -> bool: return true)
		if who == null:
			return
		_seat(who, b, place)
		some.erase(who)
		come += 1


func _first(b: Building, some: Array[Citizen], fits: Callable) -> Citizen:
	for c: Citizen in some:
		if fits.call(c) and _reaches(c, b):
			return c
	return null


## Children of somebody who are big enough to come along.
func _children(c: Citizen) -> Array[Citizen]:
	var out: Array[Citizen] = []
	var home: Household = _sim.population.households.get(c.household_id)
	if home == null or c.id not in [home.man_id, home.woman_id]:
		return out
	for id: int in home.members():
		var child: Citizen = _sim.population.citizens.get(id)
		if child and child.stage == Citizen.Stage.CHILD and child.age_days(_sim.tick) >= 1.5 and not evening.has(id):
			out.append(child)
	return out


## Two old neighbours without work and their game; a single one sits under the linden tree.
func _invite_old() -> void:
	evening.clear()
	treated.clear()
	if _sim.feast.soon() or _sim.weather.raining():
		return
	for b: Building in houses():
		if not is_inn(b) or b.workers <= 0 or b.paused:
			continue
		var come: Array[Citizen] = []
		for c: Citizen in _neighbours(b):
			if c.stage == Citizen.Stage.ELDER and c.workplace_id == 0 and come.size() < 2 and _reaches(c, b):
				come.append(c)
		for i: int in come.size():
			_seat(come[i], b, DRAUGHTS + i if come.size() == 2 else LINDEN, AFTERNOON_FROM, AFTERNOON_TO)


static func _mood(c: Citizen, day: int) -> int:
	return absi(hash(Vector3i(c.id, day, 77)))


## Whether somebody goes to the tavern now (or stays there).
func calls(c: Citizen) -> bool:
	if not evening.has(c.id) or not _sim.buildings.buildings.has(evening[c.id][0]):
		return false
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	return minute >= int(evening[c.id][2]) and minute < int(evening[c.id][3])


func house_of(c: Citizen) -> Building:
	return _sim.buildings.buildings.get(evening[c.id][0]) if evening.has(c.id) else null


func left(c: Citizen) -> int:
	return maxi(int(evening[c.id][3]) - _sim.calendar.minute_of_day(_sim.tick), 1)


func is_here(c: Citizen) -> bool:
	return c != null and c.act == Citizen.Act.TAVERN and c.walk == null and evening.has(c.id)


## Everybody gets one thing in an evening.
func _treat() -> void:
	for id: int in evening:
		var c: Citizen = _sim.population.citizens.get(id)
		var b: Building = _sim.buildings.buildings.get(evening[id][0])
		if is_here(c) and c.stage != Citizen.Stage.CHILD:
			# the good mood lasts until work is over on the next day
			@warning_ignore("integer_division")
			c.rested_until = (_sim.tick / GameCalendar.MINUTES_PER_DAY + 1) * GameCalendar.MINUTES_PER_DAY + _sim.balance.work_end_minute
		if not treated.has(id) and b and is_here(c) and attended(b):
			var good := _pour(b, id, c.stage == Citizen.Stage.CHILD)
			if good != &"":
				treated[id] = good
				if good == MULLED:
					@warning_ignore("integer_division")
					c.warm_until = maxi(c.warm_until, (_sim.tick / GameCalendar.MINUTES_PER_DAY + 1) * GameCalendar.MINUTES_PER_DAY + WARM_UNTIL)


# --- the day after ------------------------------------------------------------------------------------------

func rested(c: Citizen) -> bool:
	return c.rested_until > _sim.tick


func pace(c: Citizen) -> float:
	return _sim.balance.rested_pace if rested(c) else 1.0


func count_rested() -> int:
	var n := 0
	for id: int in _sim.population.citizens:
		n += 1 if rested(_sim.population.citizens[id]) else 0
	return n


## How many of a building's workers do the work of two in this tick, for their good mood.
func brisk(b: Building) -> int:
	return _brisk.get(b.id, 0) if not _brisk.is_empty() else 0


## Every tick, before the work of this minute is counted.
func cheer() -> void:
	_brisk.clear()
	for id: int in _sim.population.citizens:
		if (_sim.tick + id) % _sim.balance.rested_every == 0:
			var c: Citizen = _sim.population.citizens[id]
			if c.workplace_id and rested(c):
				_brisk[c.workplace_id] = _brisk.get(c.workplace_id, 0) + 1


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var list: Array = []
	for g: Guest in sailors:
		list.append(g.to_dict())
	return {"sailors": list, "evening": evening.duplicate(true), "treated": treated.duplicate(), "till": till.duplicate(), "earned": earned,
		"served": served, "next": _next.duplicate(), "count": _count, "told": _told_day, "pots": pots.duplicate(), "mulled": _warmed_told}


func from_dict(d: Dictionary) -> void:
	sailors.clear()
	for g: Dictionary in d.get("sailors", []):
		sailors.append(Guest.from_dict(g))
	evening.clear()
	var there: Dictionary = d.get("evening", {})
	for id: Variant in there:
		var how: Array = there[id]
		evening[int(id)] = [int(how[0]), int(how[1]), int(how[2]) if how.size() > 2 else EVENING_FROM, int(how[3]) if how.size() > 3 else CLOSE]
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
	pots = _numbers(d.get("pots", {}))
	_warmed_told = bool(d.get("mulled", false))


static func _numbers(d: Dictionary) -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	for id: Variant in d:
		out[int(id)] = int(d[id])
	return out
