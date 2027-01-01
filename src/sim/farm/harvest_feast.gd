class_name HarvestFeast
extends RefCounted
## The harvest festival: on the evening after the last sheaf of the year is in, some families meet around a bonfire on a
## free place in the settlement. It begins after work, so nothing stops because of it, and only GUESTS people come.
## The first ones set everything up; then there is music, dancing and food until late. Here is who comes, where they
## belong (a slot, see `role`) and when; how it looks is worked out by the view from this.

enum Role { MUSIC, DANCE, TABLE, STAND }
const GUESTS := 32
const WALK := 110
## When it is announced, when people without work begin to come, when the feast ends and when everything is cleared away.
const ANNOUNCED := 17 * 60
const FIRST_COME := 18 * 60
const BEGINS := 20 * 60 + 15
const ENDS := 24 * 60 + 40
const CLEARED := 29 * 60
## Person-minutes to set the tables and the fire up.
const SET_UP := 150
## The place: free ground of so many metres to each side of the fire.
const HALF := Vector2i(6, 5)
const RING := 2.7
## The most the ground may rise from one side to the other (0.25 m steps), and how far one looks for a place (2 m steps).
const SLOPE := 6
const SEARCH := 32
const TABLE_X := 4.9
const SEATS := 14
const DANCERS := 10
const MUSICIANS := 3
const STANDING := GUESTS - SEATS - DANCERS - MUSICIANS
## What grown-ups drink there if there is any, and how much of it one of them rolls to the place in a barrel.
const DRINKS: Array[StringName] = [&"cider", &"beer", &"mead", &"wine"]
const BARREL := 8
## A barrel of powder is brought as well, very carefully, and late in the evening there are fireworks.
const BROUGHT: Array[StringName] = [&"cider", &"beer", &"mead", &"wine", BlackPowder.GOOD]
const SHOW_FROM := 22 * 60 + 10
const SHOW_TO := 23 * 60 + 20

## The cell of the fire (-1 = no feast now), and the midnight its day began.
var place := -1
## The ring in which a place is being looked for now (-1 = none); from SEARCH on, the second time round, one is less choosy.
var seek := -1
var day_tick := 0
## Work done on setting up, and whether the feast has begun.
var ready := 0
var begun := false
## Citizen id -> slot.
var guests: Dictionary[int, int] = {}
## Guests who roll a barrel here on their way, and what is in it; and what has arrived.
var rollers: Dictionary[int, StringName] = {}
var barrels: Dictionary[StringName, int] = {}
## The year of the last feast.
var last_year := -1
var _sim: Simulation
static var _cells: Array[Vector2i] = []


func _init(sim: Simulation) -> void:
	_sim = sim


func step() -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if place < 0:
		if minute == ANNOUNCED and _due():
			seek = 0
		if seek >= 0:
			# one ring in a tick: looking around takes time
			place = _find_place(seek % SEARCH, seek >= SEARCH)
			seek = -1 if place >= 0 or seek >= SEARCH * 2 - 1 else seek + 1
			if place >= 0:
				_announce()
		return
	var since := _sim.tick - day_tick
	if since >= CLEARED:
		_clear()
		return
	if since >= ENDS:
		return
	if since == BEGINS:
		# those who went home already come out again
		for id: int in guests:
			var c: Citizen = _sim.population.citizens.get(id)
			if c and c.act == Citizen.Act.HOME:
				_sim.routine.replan(c)
	var here := 0
	for id: int in guests:
		here += 1 if is_here(_sim.population.citizens.get(id)) else 0
	if ready < SET_UP:
		ready = mini(ready + here, SET_UP)
	elif not begun and (since >= BEGINS and here * 2 >= guests.size() or since == BEGINS + 90):
		begun = true
		_sim.chronicle.add(&"feast", [])
	if show_since() == 0:
		_sim.chronicle.add(&"fireworks", [])


## Barrels one can drink from.
func drinks() -> Array[StringName]:
	var out: Array[StringName] = []
	for good: StringName in barrels:
		if good != BlackPowder.GOOD:
			out.append(good)
	return out


## Rockets are flying: ticks since the first one (-1 = none now).
func show_since() -> int:
	var t := _sim.tick - day_tick - SHOW_FROM
	return t if begun and soon() and barrels.has(BlackPowder.GOOD) and t >= 0 and t < SHOW_TO - SHOW_FROM else -1


## Everything is on the way to the evening (or it is on): for the player.
func soon() -> bool:
	return place >= 0 and _sim.tick - day_tick < ENDS


## The fire burns: from the end of the setting up until late.
func burning() -> bool:
	return soon() and ready >= SET_UP


func is_here(c: Citizen) -> bool:
	return c != null and c.act == Citizen.Act.FEAST and c.walk == null


## Whether somebody goes to the feast now (or stays there).
func calls(c: Citizen) -> bool:
	if not guests.has(c.id) or not soon() or _sim.tick < day_tick:
		return false
	return _sim.tick - day_tick >= (_sim.balance.work_end_minute if c.workplace_id else FIRST_COME)


## Ticks until it is over.
func left() -> int:
	return maxi(day_tick + ENDS - _sim.tick, 1)


# --- drinks --------------------------------------------------------------------------------------------------

## One grown-up for each drink there is; those who play have their hands full.
func _send_for_drinks() -> void:
	rollers.clear()
	barrels.clear()
	var free: Array[int] = []
	for id: int in guests:
		if _sim.population.citizens[id].stage == Citizen.Stage.ADULT and role(guests[id]) != Role.MUSIC:
			free.append(id)
	# best somebody who has no work today and is not far from a store: they come last in the list
	var far := {}
	for id: int in free:
		var c := _sim.population.citizens[id]
		var here := _sim.routine.cell_now(c) if c.cell >= 0 else place
		var store := _sim.logistics.store_near(here)
		far[id] = Walk.centre(here, _sim.region.size).distance_to(Walk.centre(maxi(store, 0), _sim.region.size)) + (1000.0 if c.workplace_id else 0.0)
	free.sort_custom(func(a: int, b: int) -> bool: return far[a] > far[b] if far[a] != far[b] else a < b)
	for good: StringName in BROUGHT:
		if _sim.stockpile.amount(good) > 0 and not free.is_empty():
			rollers[free.pop_back()] = good


## Somebody on the way for a barrel, or with one: where they go next (they carry it through a brook rather than stay away).
## False = there is nothing (more) to bring.
func brings(c: Citizen) -> bool:
	if c.errand != &"" and c.errand not in BROUGHT:
		return false  # first the window at home
	if not rollers.has(c.id) or not calls(c):
		if c.errand in BROUGHT:
			_put_back(c)
		return false
	var good := rollers[c.id]
	if c.errand == &"":
		var store := _sim.logistics.store_near(c.cell, good)
		if c.cell != store:
			if store < 0 or _sim.paths.route(c.cell, store).is_empty() or _sim.paths.route(store, cell_of(c)).is_empty():
				rollers.erase(c.id)
				return false
			_sim.routine.stay(c, Citizen.Act.ERRAND, store, 1, 0)
			return true
		var n := mini(_sim.stockpile.amount(good), 1 if good == BlackPowder.GOOD else BARREL)
		if n <= 0:
			rollers.erase(c.id)
			return false
		_sim.stockpile.add(good, -n)
		c.errand = good
		c.errand_n = n
	if c.cell != cell_of(c):
		if _sim.paths.route(c.cell, cell_of(c)).is_empty():
			rollers.erase(c.id)
			_put_back(c)
			return false
		_sim.routine.stay(c, Citizen.Act.ERRAND, cell_of(c), 1, 0)
		return true
	barrels[good] = barrels.get(good, 0) + c.errand_n
	c.errand = &""
	c.errand_n = 0
	rollers.erase(c.id)
	if good != BlackPowder.GOOD:
		_sim.chronicle.add(&"feast_barrel", [good])
	return false


func _put_back(c: Citizen) -> void:
	_sim.stockpile.add(c.errand, c.errand_n)
	c.errand = &""
	c.errand_n = 0


# --- the slots ----------------------------------------------------------------------------------------------

static func role(slot: int) -> Role:
	if slot < MUSICIANS:
		return Role.MUSIC
	if slot < MUSICIANS + DANCERS:
		return Role.DANCE
	return Role.TABLE if slot < MUSICIANS + DANCERS + SEATS else Role.STAND


## Where a slot is, in metres from the fire (dancers: where they begin).
static func spot(slot: int) -> Vector2:
	match role(slot):
		Role.MUSIC:
			return Vector2((slot - 1) * 1.15, -4.3)
		Role.DANCE:
			return Vector2.from_angle(float(slot - MUSICIANS) / DANCERS * TAU) * RING
		Role.TABLE:
			var k := slot - MUSICIANS - DANCERS
			@warning_ignore("integer_division")
			var side := -1.0 if k % 2 else 1.0
			@warning_ignore("integer_division")
			var row := k / 2
			# the outer benches first, so that they look at the fire
			var out := row < 4
			return Vector2(side * (TABLE_X + (0.72 if out else -0.72)), ((row if out else row - 4 + 0.5) - 1.5) * 0.95)
	return Vector2((slot - (GUESTS - STANDING) - (STANDING - 1) * 0.5) * 1.1, 4.4)


func _cell(slot: int) -> int:
	var at := Walk.centre(place, _sim.region.size) + spot(slot)
	return _sim.region.index(floori(at.x), floori(at.y))


func cell_of(c: Citizen) -> int:
	return _cell(guests[c.id])


## The dancers who are there, in the order of their slots.
func dancers() -> Array[int]:
	var out: Array[int] = []
	for id: int in guests:
		if role(guests[id]) == Role.DANCE and is_here(_sim.population.citizens.get(id)):
			out.append(id)
	out.sort_custom(func(a: int, b: int) -> bool: return guests[a] < guests[b])
	return out


# --- beginning and end --------------------------------------------------------------------------------------

func _due() -> bool:
	var year := _sim.calendar.year(_sim.tick)
	if _sim.farming.harvest_year != year or last_year == year:
		return false
	if _sim.calendar.season(_sim.tick) == Farming.RIPE_SEASON and _sim.calendar.day_of_season(_sim.tick) == _sim.calendar.days_per_season - 1:
		return true  # late, but better than never
	for b: Building in _sim.farming.fields():
		if b.workers > 0 and _sim.farming.stage(b, _sim.building_defs[b.def_id]) in [Farming.Stage.MOW, Farming.Stage.GATHER]:
			return false
	return true


func _announce() -> void:
	day_tick = _sim.tick - _sim.calendar.minute_of_day(_sim.tick)
	ready = 0
	begun = false
	_invite()
	if guests.is_empty():
		place = -1
		return
	last_year = _sim.calendar.year(_sim.tick)
	_send_for_drinks()
	_sim.chronicle.add(&"feast_today", [])


## Whole families, those who live nearest first; the old ones get a seat, the young ones dance.
func _invite() -> void:
	guests.clear()
	var here := Walk.centre(place, _sim.region.size)
	var homes: Array = []
	for id: int in _sim.population.households:
		var members := _sim.population.households[id].members()
		if members.is_empty():
			continue
		var home := _sim.routine.home_cell(_sim.population.citizens[members[0]])
		var far := Walk.centre(home, _sim.region.size).distance_to(here)
		if far <= WALK and not _sim.paths.route(home, place).is_empty():
			homes.append([far, id])
	homes.sort()
	var people: Array[Citizen] = []
	for h: Array in homes:
		var members := _sim.population.households[h[1]].members()
		if people.size() + members.size() > GUESTS:
			break
		for id: int in members:
			people.append(_sim.population.citizens[id])
	var wishes := {
		Citizen.Stage.ELDER: [Role.TABLE, Role.STAND, Role.MUSIC, Role.DANCE],
		Citizen.Stage.CHILD: [Role.DANCE, Role.TABLE, Role.STAND, Role.MUSIC],
		Citizen.Stage.ADULT: [Role.DANCE, Role.TABLE, Role.STAND, Role.MUSIC],
	}
	var free: Array[int] = []
	for slot: int in GUESTS:
		free.append(slot)
	# there is no dance without somebody who plays
	var bands := clampi(ceili(people.size() / 9.0), 1, MUSICIANS)
	for c: Citizen in people:
		if bands > 0 and c.stage == Citizen.Stage.ADULT:
			bands -= 1
			guests[c.id] = [1, 0, 2][guests.size()]
			free.erase(guests[c.id])
	var turn := 0
	for c: Citizen in people:
		if guests.has(c.id):
			continue
		var order: Array = wishes[c.stage]
		# two dance, one sits down
		if c.stage == Citizen.Stage.ADULT and turn % 3 == 2:
			order = [Role.TABLE, Role.STAND, Role.DANCE, Role.MUSIC]
		turn += 1
		for want: Role in order:
			var found := -1
			for slot: int in free:
				if role(slot) == want:
					found = slot
					break
			if found >= 0:
				guests[c.id] = found
				free.erase(found)
				break


## Level free ground in the r-th ring around the middle of the homes (-1 = none).
func _find_place(r: int, choosy_no_more := false) -> int:
	var sum := Vector2.ZERO
	var n := 0
	for id: int in _sim.population.households:
		var members := _sim.population.households[id].members()
		if not members.is_empty():
			sum += Walk.centre(_sim.routine.home_cell(_sim.population.citizens[members[0]]), _sim.region.size)
			n += 1
	if n == 0:
		return -1
	var middle := Vector2i((sum / n).floor())
	for dz: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			if maxi(absi(dx), absi(dz)) != r:
				continue
			var p := middle + Vector2i(dx, dz) * 2
			if fits(p, choosy_no_more) and _reached(p):
				return _sim.region.index(p.x, p.y)
	return -1


## Most of the settlement's grown-ups can walk there without getting wet.
func _reached(p: Vector2i) -> bool:
	var to := _sim.region.index(p.x, p.y)
	var yes := 0
	var all := 0
	for id: int in _sim.population.households:
		var members := _sim.population.households[id].members()
		if members.is_empty() or all >= 3:
			continue
		all += 1
		var from := _sim.routine.home_cell(_sim.population.citizens[members[0]])
		yes += 1 if from == to or _sim.routine.dry_way(from, to) else 0
	return yes * 2 >= all


## The cells the feast needs, from the fire: the dance floor, the tables and everybody's own place; and those that must be level.
static func _ground() -> Array[Vector2i]:
	if _cells.is_empty():
		for z: int in range(-HALF.y, HALF.y + 1):
			for x: int in range(-HALF.x, HALF.x + 1):
				var here := Vector2(x, z)
				if here.length() < RING + 0.8 or (absf(absf(x) - TABLE_X) < 1.3 and absi(z) <= 2):
					_cells.append(Vector2i(x, z))
		for barrel: Vector2i in [Vector2i(-2, -4), Vector2i(2, -4)]:
			if not _cells.has(barrel):
				_cells.append(barrel)
		for slot: int in GUESTS:
			var c := Vector2i((spot(slot) + Vector2(0.5, 0.5)).floor())
			if not _cells.has(c):
				_cells.append(c)
	return _cells


## Room for everything: free ground, hardly sloping where people dance and where the tables stand. On a hilly shore it may
## be `rough`: with stones, and higher on one side.
func fits(p: Vector2i, rough := false) -> bool:
	var region := _sim.region
	if not Rect2i(0, 0, region.size, region.size).encloses(Rect2i(p - HALF, HALF * 2 + Vector2i.ONE)):
		return false
	var low := 1 << 20
	var high := -1
	for d: Vector2i in _ground():
		var q := p + d
		var cell := region.index(q.x, q.y)
		if not _sim.paths.can_stand(q.x, q.y) or region.has_tree(cell) or _sim.roads.has(cell) or _sim.moats.has(cell) or _sim.moats.stakes.has(cell) or (not rough and region.terrain[cell] == RegionMap.ROCK):
			return false
		var plant: ForagePlant = _sim.forage.plants.get(cell)
		if plant and _sim.forage.grows(plant):
			return false
		low = mini(low, region.height(q.x, q.y))
		high = maxi(high, region.height(q.x, q.y))
	if high - low > (SLOPE + 3 if rough else SLOPE):
		return false
	for around: Rect2i in [Rect2i(-1, -1, 3, 3), Rect2i(-6, -2, 3, 5), Rect2i(4, -2, 3, 5)]:
		var heights := region.height_range(Rect2i(p + around.position, around.size))
		if heights.y - heights.x > 2:
			return false
	var rect := Rect2i(p - HALF, HALF * 2 + Vector2i.ONE)
	for tent: int in _sim.routine.tents.values():
		if rect.has_point(_cell_pos(tent)):
			return false
	return _sim.routine.campfire < 0 or not rect.has_point(_cell_pos(_sim.routine.campfire))


@warning_ignore("integer_division")
func _cell_pos(cell: int) -> Vector2i:
	return Vector2i(cell % _sim.region.size, cell / _sim.region.size)


## Something is built on the place: they meet somewhere else tomorrow, or go home when it had begun.
func on_ground_taken() -> void:
	if place < 0 or fits(_cell_pos(place), true):
		return
	if not begun:
		last_year = -1
	_clear()


func _clear() -> void:
	place = -1
	var people := guests.keys()
	guests.clear()
	rollers.clear()
	barrels.clear()
	for id: int in people:
		var c: Citizen = _sim.population.citizens.get(id)
		if c and c.act == Citizen.Act.FEAST:
			_sim.routine.replan(c)


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var list: Array = []
	for id: int in guests:
		list.append_array([id, guests[id]])
	var rolled: Array = []
	for id: int in rollers:
		rolled.append_array([id, String(rollers[id])])
	var there: Array = []
	for good: StringName in barrels:
		there.append_array([String(good), barrels[good]])
	return {"rollers": rolled, "barrels": there, "place": place, "seek": seek, "day": day_tick, "ready": ready, "begun": begun, "guests": list, "year": last_year}


func from_dict(d: Dictionary) -> void:
	place = int(d.get("place", -1))
	seek = int(d.get("seek", -1))
	day_tick = int(d.get("day", 0))
	ready = int(d.get("ready", 0))
	begun = bool(d.get("begun", false))
	last_year = int(d.get("year", -1))
	guests.clear()
	var list: Array = d.get("guests", [])
	for i: int in range(0, list.size() - 1, 2):
		guests[int(list[i])] = int(list[i + 1])
	rollers.clear()
	var rolled: Array = d.get("rollers", [])
	for i: int in range(0, rolled.size() - 1, 2):
		rollers[int(rolled[i])] = StringName(rolled[i + 1])
	barrels.clear()
	var there: Array = d.get("barrels", [])
	for i: int in range(0, there.size() - 1, 2):
		barrels[StringName(there[i])] = int(there[i + 1])
