class_name NightWatch
extends RefCounted
## The guards of the watch houses (BuildingDef.watch): who is on duty and when, who stands at the sentry box and when they
## are relieved, and their rounds through the settlement by day and by night. Nothing happens to a settlement without
## them. With them the homes they walk past at night sleep calmly, and whoever lives there is rested on the next day
## (Citizen.rested_until): only as many homes as one can really walk to with a lantern.

## The night shift (minutes of the day, the end lies in the next one), and when somebody comes who had it yesterday.
const DUSK := 19 * 60
const DAWN := 26 * 60
const LATE := 12 * 60
## They sleep until then.
const UP := 10 * 60
## A single guard gets some of both.
const ALONE := Vector2i(13 * 60, 25 * 60)
## From when until when a round is one of the night, and when the night is counted.
const NIGHT_FROM := 20 * 60 + 30
const NIGHT_TO := 5 * 60
const MORNING := 5 * 60 + 20
## The guard at the box is relieved every so many minutes, starting at midnight; at noon children come to look.
const RELIEF := 3 * 60
const SHOW := 12 * 60
const SHOW_FROM := SHOW - 40
const SHOW_UNTIL := SHOW + 14
const SHOW_WALK := 60.0
const CHILDREN := 3
## Stops of a round, how far from the watch house they are at most (m), how long each takes (ticks), and how near a home
## has to be to a stop to hear the steps outside.
const DAY_STOPS := 5
const NIGHT_STOPS := 7
const FAR := 120.0
const STAY := 5
const NEAR := 15.0
## Ticks at the watch house between two rounds.
const DAY_PAUSE := 150
const NIGHT_PAUSE := 22
## No round starts with less time left on duty.
const LEAST := 50


class Round:
	extends RefCounted
	var night := false
	## The buildings on the way, and which is next.
	var stops: Array[int] = []
	var next := 0


## Who stands at the box of each watch house.
var posts: Dictionary[int, int] = {}
var rounds: Dictionary[int, Round] = {}
## When guards may set out again; when buildings were last looked after, by day and at night.
var pause: Dictionary[int, int] = {}
var seen: Dictionary[int, int] = {}
var calm: Dictionary[int, int] = {}
## Homes that slept calmly in the last night, and all nights with a round so far.
var calm_homes := 0
var nights := 0
## The chronicle has told of the first guard.
var told := false
var _houses: Array[Building] = []
var _version := -1
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func houses() -> Array[Building]:
	if _version != _sim.buildings.version:
		_version = _sim.buildings.version
		_houses = []
		for b: Building in _sim.buildings.buildings.values():
			var def: BuildingDef = _sim.building_defs.get(b.def_id)
			if b.done and def and def.watch:
				_houses.append(b)
	return _houses


func house_of(c: Citizen) -> Building:
	for b: Building in houses():
		if b.id == c.workplace_id:
			return b
	return null


## Night guards work when nobody else does.
func status(b: Building) -> ProductionSystem.Status:
	b.cycle_active = false
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	for c: Citizen in _sim.workforce.workers_of(b.id):
		if on_duty(c, b, minute):
			return ProductionSystem.Status.WORKING
	return ProductionSystem.Status.OFF_HOURS


# --- who and when -------------------------------------------------------------------------------------------

func _rank(c: Citizen, b: Building) -> int:
	return _sim.workforce.workers_of(b.id).find(c)


## The first of at least two.
func is_sergeant(c: Citizen) -> bool:
	var b := house_of(c)
	if b == null:
		return false
	var all := _sim.workforce.workers_of(b.id)
	return all.size() > 1 and all[0] == c


## Whose turn the night is on a day.
static func has_night(rank: int, n: int, day: int) -> bool:
	return n > 1 and posmod(rank + day, n) == 0


## A shift in minutes from the beginning of its day.
func _shift(rank: int, n: int, day: int) -> Vector2i:
	if n <= 1:
		return ALONE
	if has_night(rank, n, day):
		return Vector2i(DUSK, DAWN)
	return Vector2i(LATE if has_night(rank, n, day - 1) else _sim.balance.work_start_minute, _sim.balance.work_end_minute)


## The shift somebody has now, or the next one of today (minutes of today; below 0 = it began yesterday).
func duty(c: Citizen, b: Building, minute: int) -> Vector2i:
	var rank := _rank(c, b)
	var n := _sim.workforce.workers_of(b.id).size()
	var day := _sim.calendar.day(_sim.tick)
	var before := _shift(rank, n, day - 1) - Vector2i.ONE * GameCalendar.MINUTES_PER_DAY
	return before if minute < before.y else _shift(rank, n, day)


func on_duty(c: Citizen, b: Building, minute: int) -> bool:
	var d := duty(c, b, minute)
	return minute >= d.x and minute < d.y


## Works tonight, or still does: they have no time for an evening out.
func at_night(c: Citizen) -> bool:
	var b := house_of(c)
	if b == null:
		return false
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var d := duty(c, b, minute)
	return d.y > _sim.balance.work_end_minute and minute >= d.x - 60 or d.x < 0


## Comes home when others get up.
func sleeps_in(c: Citizen) -> bool:
	var b := house_of(c)
	if b == null or on_duty(c, b, _sim.calendar.minute_of_day(_sim.tick)):
		return false
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	return minute < UP and _shift(_rank(c, b), _sim.workforce.workers_of(b.id).size(), _sim.calendar.day(_sim.tick) - 1).y > GameCalendar.MINUTES_PER_DAY


## Guards who are at the watch house now, by their numbers.
func present(b: Building) -> Array[Citizen]:
	var out: Array[Citizen] = []
	for c: Citizen in _sim.workforce.workers_of(b.id):
		if c.act == Citizen.Act.WORK and c.walk == null and c.building_id == b.id:
			out.append(c)
	return out


func on_round(c: Citizen) -> bool:
	return c.act == Citizen.Act.PATROL


func is_night() -> bool:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	return minute >= NIGHT_FROM or minute < NIGHT_TO


# --- every tick ---------------------------------------------------------------------------------------------

func step() -> void:
	if houses().is_empty():
		return
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if minute == MORNING:
		_count_the_night()
	if _sim.tick % 5 == 0:
		# a shift is over before the round is: the others may go
		for id: int in rounds.keys():
			var c: Citizen = _sim.population.citizens.get(id)
			if c == null or c.act not in [Citizen.Act.PATROL, Citizen.Act.WORK]:
				rounds.erase(id)
		for b: Building in houses():
			_man_the_box(b, minute % RELIEF == 0)


## Somebody stands there as long as anybody is at home; everyone in turn.
func _man_the_box(b: Building, relief: bool) -> void:
	var there := present(b)
	if there.is_empty() or b.paused:
		posts.erase(b.id)
		return
	var now := there.find(_sim.population.citizens.get(posts.get(b.id, 0)))
	if now < 0:
		posts[b.id] = there[0 if there.size() == 1 else 1].id  # the sergeant would rather give orders
		if not told:
			told = true
			_sim.chronicle.add(&"first_watch", [_sim.population.citizens[posts[b.id]].given_name])
	elif relief and there.size() > 1:
		posts[b.id] = there[(now + 1) % there.size()].id


## Whoever slept with somebody watching over the street is rested until work is over.
func _count_the_night() -> void:
	calm_homes = 0
	for id: int in calm.keys():
		if _sim.tick - calm[id] > 10 * 60:
			continue
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null:
			calm.erase(id)
			continue
		calm_homes += 1
		for c: Citizen in _people_of(b):
			if c.stage != Citizen.Stage.CHILD:
				c.rested_until = maxi(c.rested_until, _sim.tick - MORNING + _sim.balance.work_end_minute)
	if calm_homes:
		nights += 1
		if nights == 1:
			_sim.chronicle.add(&"first_night_watch", [str(calm_homes)])


## Slept calmly last night (for what people say).
func slept_well(c: Citizen) -> bool:
	var home := _sim.population.home_of(c)
	return home != null and calm.has(home.id) and _sim.tick - calm[home.id] < 20 * 60


func _people_of(b: Building) -> Array[Citizen]:
	var out: Array[Citizen] = []
	for c: Citizen in _sim.population.citizens.values():
		if _sim.population.home_of(c) == b:
			out.append(c)
	return out


func _lived_in() -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	for h: Household in _sim.population.households.values():
		if h.dwelling_id:
			out[_sim.population.dwellings[h.dwelling_id].building_id] = true
	return out


# --- rounds -------------------------------------------------------------------------------------------------

## The next step of a round, or a new one; false = there is something to do at the watch house.
func next(c: Citizen, b: Building, left: int) -> bool:
	var r: Round = rounds.get(c.id)
	if r == null:
		r = _set_out(c, b, left)
		if r == null:
			return false
		rounds[c.id] = r
	elif c.act == Citizen.Act.PATROL and c.walk == null and r.next < r.stops.size() and c.building_id == r.stops[r.next]:
		_look_after(r, c)
		r.next += 1
	while r.next < r.stops.size() and not _sim.buildings.buildings.has(r.stops[r.next]):
		r.next += 1
	if r.next >= r.stops.size() or _sim.weather.stormy():
		rounds.erase(c.id)
		pause[c.id] = _sim.tick + (NIGHT_PAUSE if r.night else DAY_PAUSE)
		return false
	var stop := _sim.buildings.buildings[r.stops[r.next]]
	_sim.routine.stay(c, Citizen.Act.PATROL, _sim.routine.door_cell(stop), STAY, stop.id)
	return true


func _set_out(c: Citizen, b: Building, left: int) -> Round:
	if left < LEAST or b.paused or _sim.weather.stormy() or _sim.tick < pause.get(c.id, 0) or c.act != Citizen.Act.WORK or c.walk:
		return null
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	# not in the dusk between the two, and nobody misses the change of the guard
	if minute > NIGHT_FROM - 150 and minute < NIGHT_FROM or absi(minute - SHOW) < 45:
		return null
	var there := present(b)
	if there.size() > 1 and posts.get(b.id, 0) == c.id:
		return null
	# one at a time, unless two are left
	for other: Citizen in _sim.workforce.workers_of(b.id):
		if other != c and rounds.has(other.id) and there.size() < 3:
			return null
	var r := Round.new()
	r.night = is_night()
	r.stops = plan(b, r.night)
	return r if not r.stops.is_empty() else null


## Where a round goes: first of all where nobody has been for the longest time, then from one to the next.
func plan(b: Building, night: bool) -> Array[int]:
	var when := calm if night else seen
	var here := b.middle()
	var some: Array[Building] = []
	var homes := _lived_in()
	for other: Building in _sim.buildings.buildings.values():
		var def: BuildingDef = _sim.building_defs.get(other.def_id)
		if other == b or not other.done or def == null or not other.cells.is_empty() or other.middle().distance_to(here) > FAR:
			continue
		if night and not homes.has(other.id):
			continue
		some.append(other)
	some.sort_custom(func(x: Building, y: Building) -> bool:
		var a: int = when.get(x.id, 0)
		var z: int = when.get(y.id, 0)
		if a != z:
			return a < z
		var p := x.middle().distance_squared_to(here)
		var q := y.middle().distance_squared_to(here)
		return p < q if p != q else x.id < y.id)
	var from := _sim.routine.door_cell(b)
	var chosen: Array[Building] = []
	for other: Building in some:
		if chosen.size() >= (NIGHT_STOPS if night else DAY_STOPS):
			break
		# at night one stop does for all neighbours
		if night and chosen.any(func(o: Building) -> bool: return o.middle().distance_to(other.middle()) < NEAR):
			continue
		if _sim.routine.dry_way(from, _sim.routine.door_cell(other)):
			chosen.append(other)
	var out: Array[int] = []
	var at := here
	while not chosen.is_empty():
		var best := chosen[0]
		for other: Building in chosen:
			if other.middle().distance_squared_to(at) < best.middle().distance_squared_to(at):
				best = other
		chosen.erase(best)
		out.append(best.id)
		at = best.middle()
	return out


func _look_after(r: Round, c: Citizen) -> void:
	if not r.night:
		seen[c.building_id] = _sim.tick
		return
	var here := _sim.buildings.buildings[c.building_id].middle()
	for b: Building in _sim.buildings.buildings.values():
		if b.done and b.middle().distance_to(here) < NEAR and not (_sim.building_defs[b.def_id] as BuildingDef).dwellings.is_empty():
			calm[b.id] = _sim.tick


# --- children at the change of the guard --------------------------------------------------------------------

## Where a child stands to watch it now (-1 = not this one, not now), and at which watch house.
func show_for(c: Citizen) -> Vector2i:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if c.stage != Citizen.Stage.CHILD or minute < SHOW_FROM or minute >= SHOW_UNTIL or c.age_days(_sim.tick) < 1.0:
		return Vector2i(-1, 0)
	for b: Building in houses():
		if present(b).size() < 2 or _sim.routine.home_cell(c) < 0:
			continue
		if Walk.centre(_sim.routine.home_cell(c), _sim.region.size).distance_to(b.middle()) > SHOW_WALK:
			continue
		var door := _sim.routine.door_cell(b)
		var others := 0
		var taken: Dictionary[int, bool] = {door: true}
		for id: int in _sim.population.citizens:
			var o: Citizen = _sim.population.citizens[id]
			if o != c and o.act == Citizen.Act.WATCH and o.building_id == b.id:
				others += 1
				taken[o.walk.cells[-1] if o.walk else o.cell] = true
		if others >= CHILDREN:
			continue
		var d := b.door()
		for p: Vector2i in _stands(b):
			var q := d + p
			if not _sim.paths.can_stand(q.x, q.y):
				continue
			var cell := _sim.region.index(q.x, q.y)
			if not taken.has(cell) and not _sim.region.has_tree(cell) and (cell == c.cell or _sim.routine.dry_way(c.cell, cell)):
				return Vector2i(cell, b.id)
	return Vector2i(-1, 0)


## Before the box: in the street, one step away from the door.
static func _stands(b: Building) -> Array[Vector2i]:
	var out: Vector2i = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)][b.rotation % 4]
	var side := Vector2i(out.y, -out.x) * (-1 if b.flip else 1)
	return [out + side * 2, out + side * 3, out + side, out * 2 + side * 2]


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var going := {}
	for id: int in rounds:
		going[id] = [rounds[id].night, rounds[id].next, rounds[id].stops.duplicate()]
	return {"posts": posts.duplicate(), "rounds": going, "pause": pause.duplicate(), "seen": seen.duplicate(), "calm": calm.duplicate(),
		"homes": calm_homes, "nights": nights, "told": told}


func from_dict(d: Dictionary) -> void:
	posts = TavernLife._numbers(d.get("posts", {}))
	pause = TavernLife._numbers(d.get("pause", {}))
	seen = TavernLife._numbers(d.get("seen", {}))
	calm = TavernLife._numbers(d.get("calm", {}))
	calm_homes = int(d.get("homes", 0))
	nights = int(d.get("nights", 0))
	told = bool(d.get("told", false))
	rounds.clear()
	var going: Dictionary = d.get("rounds", {})
	for id: Variant in going:
		var r := Round.new()
		r.night = bool(going[id][0])
		r.next = int(going[id][1])
		for stop: Variant in going[id][2]:
			r.stops.append(int(stop))
		rounds[int(id)] = r
	_version = -1
