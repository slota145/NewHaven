class_name BathLife
extends RefCounted
## The bathhouse at the hot spring: old neighbours warm their bones there in the afternoon, and in the evening a few settlers
## come, those first who have waited the longest (never more than EVENING of them, so that the settlement does not flock
## together). Whoever was there is rested on the next day (Citizen.rested_until), and with soap one day longer: one bar is
## enough for LATHER people and has to be carried in before. The spring heats the water for nothing, so it is open without
## soap as well. Nobody loses anything who never goes there.
## Here is who has which place; how it looks is worked out from this elsewhere.

const OPEN := 14 * 60
const CLOSE := 22 * 60
const SOAP := &"soap"
const KEEP := 4
const LATHER := 4
## Places: three on the edge of the deck with their feet in the water, three in the pool, whoever tests the water with a toe,
## a child with a toy ship, and two in the wooden tub indoors.
const EDGE := 0
const POOL := 3
## In the pool, and always asleep there.
const ASLEEP := 4
const TOE := 6
const CHILD := 7
const TUB := 8
const PLACES := 10
const ORDER: Array[int] = [TOE, 0, 3, 1, 4, 2, 5, 8, 9]
const AFTERNOON_FROM := 15 * 60
const AFTERNOON_TO := 17 * 60 + 30
const EVENING_FROM := 19 * 60
const EVENING_TO := 21 * 60 + 30
const EVENING := 8
const SHARE := 4
const WALK := 170.0
## Ticks between the door and the place.
const STEPS := 14

## Guests now: citizen -> [building, place, from, until (minutes of the day)]; and who has been given soap.
var guests: Dictionary[int, Array] = {}
var washed: Dictionary[int, bool] = {}
## The day of everybody's last bath.
var last: Dictionary[int, int] = {}
var served := 0
## People the bar that was begun is still good for.
var lather := 0
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## The bathhouse, when it is finished (there is one spring, so there is one at most).
func house() -> Building:
	var b := _sim.spring.house()
	return b if b and b.done else null


static func hours(minute: int) -> bool:
	return minute >= OPEN and minute < CLOSE


func status(b: Building) -> ProductionSystem.Status:
	b.cycle_active = false
	return ProductionSystem.Status.WORKING if hours(_sim.calendar.minute_of_day(_sim.tick)) else ProductionSystem.Status.OFF_HOURS


func at_place(place: int) -> Citizen:
	for id: int in guests:
		if guests[id][1] == place:
			var c: Citizen = _sim.population.citizens.get(id)
			return c if is_here(c) else null
	return null


## Who sits beside them and is awake (null = nobody).
func beside(c: Citizen) -> Citizen:
	const PAIRS: Dictionary[int, int] = {0: 1, 1: 0, 3: 5, 5: 3, 8: 9, 9: 8}
	return at_place(PAIRS.get(guests[c.id][1], -1)) if guests.has(c.id) and is_here(c) else null


func company() -> int:
	var n := 0
	for id: int in guests:
		n += 1 if is_here(_sim.population.citizens.get(id)) else 0
	return n


# --- every tick ---------------------------------------------------------------------------------------------

func step() -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if minute == AFTERNOON_FROM - 10:
		_invite(true)
	elif minute == EVENING_FROM - 10:
		_invite(false)
	elif minute == CLOSE:
		guests.clear()
		washed.clear()
	if guests.is_empty() or _sim.tick % 5:
		return
	var b := house()
	if b == null:
		guests.clear()
		return
	for id: int in guests:
		var c: Citizen = _sim.population.citizens.get(id)
		if not is_here(c):
			continue
		if last.get(id, -1) != _sim.calendar.day(_sim.tick):
			last[id] = _sim.calendar.day(_sim.tick)
			served += 1
			if served == 1:
				_sim.chronicle.add(&"first_bath", [c.given_name])
			_rest(c, 1)
		if not washed.has(id) and _sim.tavern.attended(b) and _soap(b):
			washed[id] = true
			_rest(c, 2)


## In good spirits until work is over, so many days from now.
func _rest(c: Citizen, days: int) -> void:
	@warning_ignore("integer_division")
	var until := (_sim.tick / GameCalendar.MINUTES_PER_DAY + days) * GameCalendar.MINUTES_PER_DAY + _sim.balance.work_end_minute
	c.rested_until = maxi(c.rested_until, until)


func _soap(b: Building) -> bool:
	if lather <= 0:
		if b.input.get(SOAP, 0) <= 0:
			return false
		b.input[SOAP] -= 1
		lather = LATHER
	lather -= 1
	return true


# --- who comes ----------------------------------------------------------------------------------------------

func _invite(old: bool) -> void:
	guests.clear()
	washed.clear()
	var b := house()
	if b == null or b.workers <= 0 or b.paused or _sim.feast.soon() or _sim.weather.stormy():
		return
	var some := _neighbours(b, old)
	@warning_ignore("integer_division")
	var most := 2 if old else clampi(_sim.population.citizens.size() / SHARE, 3, EVENING)
	var places := ORDER.duplicate()
	if old:
		places = [3, 0]
	for c: Citizen in some:
		if guests.size() >= most or places.is_empty():
			return
		if guests.has(c.id) or not _sim.routine.dry_way(_sim.routine.home_cell(c), _sim.routine.door_cell(b)):
			continue
		_seat(c, b, places.pop_front(), old)
		if old:
			continue
		# a couple comes together, and one of the children with the toy ship
		var partner: Citizen = _sim.population.citizens.get(c.partner_id)
		if partner and partner in some and not guests.has(partner.id) and guests.size() < most and not places.is_empty():
			_seat(partner, b, places.pop_front(), false)
		if guests.size() < most and not _taken(CHILD):
			var child := _child(c)
			if child:
				_seat(child, b, CHILD, false)


func _taken(place: int) -> bool:
	return guests.values().any(func(how: Array) -> bool: return how[1] == place)


func _seat(c: Citizen, b: Building, place: int, old: bool) -> void:
	guests[c.id] = [b.id, place, AFTERNOON_FROM if old else EVENING_FROM, AFTERNOON_TO if old else EVENING_TO]
	if c.act == Citizen.Act.HOME:
		_sim.routine.replan(c)


## Grown-ups who live near and go nowhere else today: whoever has not been there for the longest time comes first.
func _neighbours(b: Building, old: bool) -> Array[Citizen]:
	var day := _sim.calendar.day(_sim.tick)
	var some: Array[Citizen] = []
	for id: int in _sim.population.citizens:
		var c: Citizen = _sim.population.citizens[id]
		if c.stage == Citizen.Stage.CHILD or c.workplace_id == b.id or c.act == Citizen.Act.ABOARD or c.act == Citizen.Act.AWAY \
				or _sim.tavern.evening.has(id) or old and (c.stage != Citizen.Stage.ELDER or c.workplace_id != 0) or last.get(id, -1) == day:
			continue
		if Walk.centre(_sim.routine.home_cell(c), _sim.region.size).distance_to(b.middle()) <= WALK:
			some.append(c)
	some.sort_custom(func(x: Citizen, y: Citizen) -> bool:
		var a: int = last.get(x.id, -1)
		var z: int = last.get(y.id, -1)
		return a < z if a != z else hash(Vector3i(x.id, day, 91)) < hash(Vector3i(y.id, day, 91)))
	return some


func _child(c: Citizen) -> Citizen:
	var home: Household = _sim.population.households.get(c.household_id)
	if home == null or c.id not in [home.man_id, home.woman_id]:
		return null
	for id: int in home.members():
		var child: Citizen = _sim.population.citizens.get(id)
		if child and child.stage == Citizen.Stage.CHILD and child.age_days(_sim.tick) >= 1.5:
			return child
	return null


## Whether somebody goes to the bathhouse now (or stays there).
func calls(c: Citizen) -> bool:
	if not guests.has(c.id) or not _sim.buildings.buildings.has(guests[c.id][0]):
		return false
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	return minute >= int(guests[c.id][2]) and minute < int(guests[c.id][3])


func left(c: Citizen) -> int:
	return maxi(int(guests[c.id][3]) - _sim.calendar.minute_of_day(_sim.tick), 1)


func house_of(c: Citizen) -> Building:
	return _sim.buildings.buildings.get(guests[c.id][0]) if guests.has(c.id) else null


func is_here(c: Citizen) -> bool:
	return c != null and c.act == Citizen.Act.BATH and c.walk == null and guests.has(c.id)


func to_dict() -> Dictionary:
	return {"guests": guests.duplicate(true), "washed": washed.keys(), "last": last.duplicate(), "served": served, "lather": lather}


func from_dict(d: Dictionary) -> void:
	guests.clear()
	washed.clear()
	last.clear()
	var there: Dictionary = d.get("guests", {})
	for id: Variant in there:
		var how: Array = there[id]
		guests[int(id)] = [int(how[0]), int(how[1]), int(how[2]), int(how[3])]
	for id: Variant in d.get("washed", []):
		washed[int(id)] = true
	var days: Dictionary = d.get("last", {})
	for id: Variant in days:
		last[int(id)] = int(days[id])
	served = int(d.get("served", 0))
	lather = int(d.get("lather", 0))
