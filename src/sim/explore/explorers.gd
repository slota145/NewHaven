class_name Explorers
extends RefCounted
## Who goes to see what is behind the mist. The player shows a place on the map and sends two people on foot or a ship (any
## of ours but a cutter, which has fish to catch). They take food from the stores, are really away for as long as the way
## takes, and the mist lifts where they pass. What they find gets a name; some of it can be brought home, and counts once
## it is in a store.

## So much of the land around the region everybody knows from the beginning (m).
const HOME_REACH := 380.0
## Metres in a tick beyond the region: people on foot by day, and ships (times ShipDef.speed) with all sails set.
const PACE := 1.0
const SEA_PACE := 1.6
## Home it goes faster: they know the way.
const HOMEWARD := 1.3
const AWAKE_FROM := 6 * 60
const AWAKE_TO := 21 * 60
## Later in the day nobody sets out on foot.
const SET_OUT_TO := 15 * 60
const PACKING := 25
## How far people see from a hill (m); a ship: ShipDef.lookout.
const SIGHT := 190.0
const PARTY := 2
## With fewer grown-ups nobody can be spared.
const LEAST_PEOPLE := 4
## Meals for a day: of the two, and of a crew.
const MEALS := 2
const CREW_MEALS := 4
const MOST_FOOD := 24
## Days of good spirits after a bath in a hot spring.
const BATH_DAYS := 3
## Families that found a settlement together: at least so many, and at most (more on a ship with a bigger hold).
const LEAST_FAMILIES := 2
const FAMILIES := 3
## What they take along altogether: as much as the hold takes, but the smallest ships are packed to the captain's cabin.
const LEAST_CARGO := 100
const MOST_CARGO := 300
## Parts of it; the rest is food.
const CARGO: Dictionary[StringName, float] = {&"wood": 0.4, &"planks": 0.25, &"stone": 0.05}

const NAMES: Dictionary[StringName, Array] = {
	&"bay": ["Zatoka Zgubionego Buta", "Cicha Zatoka", "Zatoka Srebrnych Ryb", "Zatoka Długiego Obiadu", "Mewia Zatoka", "Zatoka Spokojnych Kotwic", "Bursztynowa Zatoka", "Zatoka Trzech Wioseł", "Zatoka Porannej Mgły"],
	&"island": ["Wyspa Śpiącego Żółwia", "Mewia Wyspa", "Wyspa Niczyja", "Zielony Kapelusz", "Wyspa Jednej Sosny", "Wyspa Ostatniego Suchara", "Foczy Ostrów", "Wyspa Wiatrów", "Mały Ląd"],
	&"lake": ["Jezioro Lustrzane", "Jezioro Dwóch Kaczek", "Czarna Toń", "Jezioro Zgubionej Wędki", "Żabie Oko", "Jezioro Ciszy", "Jezioro Porannej Kąpieli"],
	&"mountain": ["Siwe Szczyty", "Góra Zadyszka", "Wilcze Zęby", "Śnieżny Grzbiet", "Orle Turnie", "Góry Dalekiego Echa", "Stary Olbrzym", "Góra Jeszcze Kawałek"],
	&"site": ["Dobra Przystań", "Nowy Brzeg", "Zielone Ujście", "Port Nadziei", "Słoneczny Brzeg", "Ciche Wybrzeże", "Wietrzna Przystań"],
	&"ruin": ["Zapomniana Wieża", "Wieża Bez Dachu", "Krucza Strażnica", "Stara Strażnica"],
	&"stones": ["Krąg Olbrzymów", "Szepczące Kamienie", "Kamienna Narada", "Tańczące Głazy"],
	&"oak": ["Dziadek Dąb", "Dąb Tysiąca Wiewiórek", "Stary Dąb", "Dąb Mądrala"],
	&"spring": ["Ciepłe Źródło", "Gorący Kociołek", "Źródło Ciepłych Stóp", "Parująca Misa"],
	&"waterfall": ["Srebrny Welon", "Gadająca Woda", "Biała Grzywa", "Wodospad Mokrej Czapki"],
	&"wreck": ["Wrak „Upartego”", "Skały Trzech Desek", "Wrak „Jakoś To Będzie”", "Zęby Morza"],
	&"whirlpool": ["Morski Lejek", "Karuzela", "Kręcioł", "Wielki Wir"]}

var parties: Array[Expedition] = []
var found: Array[Discovery] = []
## Of every square of WideLand how clearly it was seen (0..255), and how often that has changed.
var seen := PackedByteArray()
var version := 0

## Our other settlements: site -> name (Realm).
var neighbours: Dictionary[int, String] = {}

var _sim: Simulation
var _land: WideLand
var _next := 1


func _init(sim: Simulation) -> void:
	_sim = sim
	seen.resize(WideLand.COLS * WideLand.ROWS)


func land() -> WideLand:
	if _land == null:
		var map := _sim.region
		_land = WideLand.new(map.world_seed, map.size, map.version, map.site, _sim.setup.first_site)
	return _land


## There is a country around this region.
func possible() -> bool:
	return WideLand.around(_sim.region)


# --- the player -----------------------------------------------------------------------------------------------

func party(id: int) -> Expedition:
	for e: Expedition in parties:
		if e.id == id:
			return e
	return null


func scouts() -> Expedition:
	return of_ship(0)


## The voyage of this ship (null = it is not exploring).
func of_ship(boat_id: int) -> Expedition:
	for e: Expedition in parties:
		if e.boat_id == boat_id:
			return e
	return null


func party_of(c: Citizen) -> Expedition:
	for e: Expedition in parties:
		if c.id in e.people:
			return e
	return _sim.fleet.ferries.group_of(c.id)


## With a bag on the back already (or still).
func packed(c: Citizen) -> bool:
	var e := party_of(c)
	return e != null and not e.settles() and e.stage >= Expedition.Stage.PACK


## On the way to a new settlement, for good.
func moving(c: Citizen) -> bool:
	var e := party_of(c)
	return e != null and e.settles()


## Ships that could go at all.
func ships() -> Array[Boat]:
	var out: Array[Boat] = []
	for boat: Boat in _sim.fleet.boats.values():
		if fit(boat):
			out.append(boat)
	return out


func fit(boat: Boat) -> bool:
	var def := _sim.fleet.def_of(boat.kind)
	return not def.fishes and not def.foreign and not boat.visitor


## Why they cannot go now ("" = they can).
func trouble(boat_id: int) -> String:
	if not possible():
		return "Ta kraina jest ze starszej mapy, bez dalekich ziem"
	if of_ship(boat_id):
		return "Już są w drodze" if boat_id == 0 else "Statek jest już na wyprawie"
	if boat_id == 0:
		return "" if _sim.workforce.hands() >= LEAST_PEOPLE else "Za mało dorosłych, żeby kogoś wysłać"
	var boat: Boat = _sim.fleet.boats.get(boat_id)
	if boat == null or not fit(boat):
		return "Kuter pilnuje śledzi"
	if _sim.fleet.ferries.has(boat_id):
		return "Statek kursuje między osadami"
	if _sim.gunnery.awaited(boat_id):
		return "Statek zaraz wchodzi na pochylnię"
	if boat.phase != Boat.Phase.MOORED:
		return "Statek jest teraz w drodze"
	if _sim.fleet.voyage.foot(boat) < 0:
		return "Statek potrzebuje pomostu, do którego dojdą tragarze"
	return ""


## Metres in a tick.
func pace(boat_id: int) -> float:
	var boat: Boat = _sim.fleet.boats.get(boat_id)
	return SEA_PACE * _sim.tarring.speed_of(boat) if boat else PACE


## How far they see from where they are.
func sight(boat_id: int) -> float:
	var boat: Boat = _sim.fleet.boats.get(boat_id)
	return _sim.fleet.def_of(boat.kind).lookout if boat else SIGHT


## Days until they are back, more or less: nobody knows what is on the way.
func days(boat_id: int, target: Vector2) -> int:
	var far := maxf(land().near_home(target) + HOME_REACH, 0.0) + 120.0
	var ticks := far * 1.2 * (1.0 + 1.0 / HOMEWARD) / pace(boat_id)
	return maxi(ceili(ticks / (AWAKE_TO - AWAKE_FROM if boat_id == 0 else GameCalendar.MINUTES_PER_DAY)), 1)


func food_for(boat_id: int, target: Vector2) -> int:
	return mini(days(boat_id, target) * (MEALS if boat_id == 0 else CREW_MEALS), MOST_FOOD)


## Two people, or the ship, are to have a look there.
func send(boat_id: int, target: Vector2) -> void:
	var why := trouble(boat_id)
	if why == "" and _sim.food.stock() < food_for(boat_id, target):
		why = "Za mało jedzenia na drogę"
	if why != "":
		_sim.events.command_failed.emit(why)
		return
	var e := Expedition.new()
	e.id = _next
	_next += 1
	e.boat_id = boat_id
	e.target = target.clamp(land().rect.position + Vector2.ONE, land().rect.end - Vector2.ONE).round()
	e.food = food_for(boat_id, e.target)
	if boat_id:
		e.stage = Expedition.Stage.LOAD
		(_sim.fleet.boats[boat_id] as Boat).leaving = false
	parties.append(e)
	_changed()


# --- a new settlement -------------------------------------------------------------------------------------------

func most_families(boat: Boat) -> int:
	var hold := _sim.fleet.def_of(boat.kind).hold
	return FAMILIES if hold <= LEAST_CARGO else FAMILIES + 1 if hold <= MOST_CARGO else FAMILIES + 3


## What a ship takes to the new place besides food for the crew.
func settlers_goods(boat: Boat) -> Dictionary[StringName, int]:
	var all := clampi(_sim.fleet.def_of(boat.kind).hold, LEAST_CARGO, MOST_CARGO)
	var out: Dictionary[StringName, int] = {}
	for good: StringName in CARGO:
		out[good] = roundi(all * CARGO[good])
	return out


func settlers_food(boat: Boat) -> int:
	var n := clampi(_sim.fleet.def_of(boat.kind).hold, LEAST_CARGO, MOST_CARGO)
	var goods := settlers_goods(boat)
	for good: StringName in goods:
		n -= goods[good]
	return n


## Who would go: families from the camp first, then those who have lived in their house for the shortest time. Always whole
## families with two grown-ups.
func volunteers(n: int) -> Array[Household]:
	var list: Array[Household] = []
	for h: Household in _sim.population.households.values():
		if h.man_id and h.woman_id and h.members().all(func(id: int) -> bool: return party_of(_sim.population.citizens[id]) == null):
			list.append(h)
	list.sort_custom(func(a: Household, b: Household) -> bool:
		if (a.dwelling_id == 0) != (b.dwelling_id == 0):
			return a.dwelling_id == 0
		return a.settled_tick > b.settled_tick if a.settled_tick != b.settled_tick else a.id > b.id)
	return list.slice(0, n)


## Why nobody can settle there now ("" = they can).
func settle_trouble(boat_id: int, id: String, families: int) -> String:
	var d := discovery(id)
	if d == null or d.kind != &"site":
		return "To nie jest dobre miejsce na osadę"
	if neighbours.has(d.site) or parties.any(func(e: Expedition) -> bool: return e.site == d.site):
		return "Ktoś już tam płynie albo mieszka"
	var why := trouble(boat_id)
	if why != "":
		return why
	var boat: Boat = _sim.fleet.boats[boat_id]
	if families < LEAST_FAMILIES or families > most_families(boat):
		return "Tyle rodzin nie zmieści się na tym statku"
	var going := volunteers(families)
	if going.size() < families or _sim.population.households.size() - families < LEAST_FAMILIES:
		return "Za mało rodzin: ktoś musi też zostać w domu"
	var short: Array[String] = []
	var goods := settlers_goods(boat)
	for good: StringName in goods:
		if _sim.stockpile.amount(good) < goods[good]:
			short.append(String(good))
	if _sim.food.stock() < settlers_food(boat) + food_for(boat_id, d.at):
		short.append("food")
	return "" if short.is_empty() else "short:" + ",".join(short)


## A ship takes families and goods to a place that was found, to stay there.
func settle(boat_id: int, id: String, families: int) -> void:
	var why := settle_trouble(boat_id, id, families)
	if why != "":
		_sim.events.command_failed.emit("Za mało zapasów na nową osadę" if why.begins_with("short:") else why)
		return
	var d := discovery(id)
	send(boat_id, d.at)
	var e := of_ship(boat_id)
	if e == null:
		return
	var boat: Boat = _sim.fleet.boats[boat_id]
	e.site = d.site
	e.cargo = settlers_goods(boat)
	e.food += settlers_food(boat)
	for h: Household in volunteers(families):
		e.families.append(h.id)
	_changed()


## By day the families come to the pier with their bundles. True when all are on board.
func all_on_board(e: Expedition, boat: Boat) -> bool:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var foot := _sim.fleet.voyage.foot(boat)
	var all := true
	var there := false
	for id: int in e.families:
		var h: Household = _sim.population.households.get(id)
		for one: int in h.members() if h else ([] as Array[int]):
			there = true
			var c: Citizen = _sim.population.citizens[one]
			if c.act == Citizen.Act.AWAY:
				continue
			all = false
			if one not in e.people:
				if minute >= AWAKE_FROM and minute < SeaVoyage.OUT_TO and _idle(c):
					e.people.append(one)
					c.bundle = true
					_sim.routine.send(c, Citizen.Act.SCOUT, foot, 0, _sim.routine.pace(c))
			elif c.walk == null:
				c.act = Citizen.Act.AWAY
				c.until_tick = SeaFishing.FAR
	return all and there


## The new settlement stands: the ship goes home without them.
func landed(e: Expedition) -> void:
	(_sim.fleet.boats[e.boat_id] as Boat).cargo.clear()
	_sim.chronicle.add(&"colony", [discovery_name(e.site), str(e.people.size())])
	e.people.clear()
	e.families.clear()
	e.cargo.clear()
	e.stage = Expedition.Stage.BACK
	_changed()


func discovery_name(site: int) -> String:
	for d: Discovery in found:
		if d.kind == &"site" and d.site == site:
			return d.name
	return "Nowy Brzeg"


## What another settlement knows of the world: its surroundings, what its explorers have seen, and the names. `theirs` = their names count.
func learn_from(other: Explorers, theirs: bool) -> void:
	var away := land().site_at(other._sim.region.site) - other.land().site_at(other._sim.region.site)
	var mine := land().cell_of(other.land().middle_of(Vector2i.ZERO) + away)
	for row: int in WideLand.ROWS:
		for col: int in WideLand.COLS:
			var cell := mine + Vector2i(col, row)
			if not WideLand.inside(cell):
				continue
			var clear := other.seen[row * WideLand.COLS + col]
			if clear < 255 and other.land().near_home(other.land().middle_of(Vector2i(col, row))) < 0.0:
				clear = 255
			var i := cell.y * WideLand.COLS + cell.x
			if clear > seen[i]:
				seen[i] = clear
				version += 1
	for d: Discovery in other.found:
		var known := discovery(d.id)
		if known == null:
			var at := d.at + away
			if not land().rect.has_point(at) or land().near_home(at) < 40.0 or d.kind == &"site" and d.site == _sim.region.site:
				continue
			known = Discovery.from_dict(d.to_dict())
			known.at = at
			found.append(known)
		elif theirs and d.named:
			known.name = d.name
			known.named = true
		known.full = known.full and d.full


# --- on the way ---------------------------------------------------------------------------------------------------

## Home again, from wherever they are.
func call_back(id: int) -> void:
	var e := party(id)
	if e == null or e.called or e.stage == Expedition.Stage.HOME:
		return
	e.called = true
	match e.stage:
		Expedition.Stage.WAIT, Expedition.Stage.GATHER, Expedition.Stage.PACK, Expedition.Stage.LOAD, Expedition.Stage.BOARD:
			_end(e)
		Expedition.Stage.LEAVE:
			if e.on_foot():
				_walk_home(e)
		Expedition.Stage.OUT, Expedition.Stage.LAND:
			e.stage = Expedition.Stage.BACK
	_changed()


func discovery(id: String) -> Discovery:
	for d: Discovery in found:
		if d.id == id:
			return d
	return null


func rename(id: String, name: String) -> void:
	var d := discovery(id)
	if d == null:
		return
	var text := name.strip_edges().left(ShipOrder.LONGEST_NAME)
	if text != "":
		d.name = text
	d.named = true
	_changed()


## The place that has waited longest for a name (null = none).
func nameless() -> Discovery:
	for d: Discovery in found:
		if not d.named:
			return d
	return null


# --- what is known ----------------------------------------------------------------------------------------------

func is_known(at: Vector2) -> bool:
	if land().near_home(at) < 0.0:
		return true
	var cell := land().cell_of(at)
	return WideLand.inside(cell) and seen[cell.y * WideLand.COLS + cell.x] >= 128


## The mist lifts around a place.
func reveal(at: Vector2, reach: float) -> bool:
	var from := land().cell_of(at - Vector2.ONE * reach)
	var to := land().cell_of(at + Vector2.ONE * reach)
	var changed := false
	for row: int in range(maxi(from.y, 0), mini(to.y, WideLand.ROWS - 1) + 1):
		for col: int in range(maxi(from.x, 0), mini(to.x, WideLand.COLS - 1) + 1):
			var clear := roundi(255.0 * (1.0 - smoothstep(reach * 0.7, reach, land().middle_of(Vector2i(col, row)).distance_to(at))))
			var i := row * WideLand.COLS + col
			if clear > seen[i]:
				seen[i] = clear
				changed = true
	if changed:
		version += 1
	return changed


# --- every tick ---------------------------------------------------------------------------------------------------

func step() -> void:
	for e: Expedition in parties.duplicate():
		if e.on_foot():
			_go_on_foot(e)
		else:
			_sail(e)


func _go_on_foot(e: Expedition) -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	match e.stage:
		Expedition.Stage.WAIT:
			if _sim.tick % 10 == 0 and minute >= AWAKE_FROM and minute < SET_OUT_TO:
				_choose(e)
		Expedition.Stage.GATHER:
			if _together(e):
				e.stage = Expedition.Stage.PACK
				e.until = _sim.tick + PACKING
				_changed()
		Expedition.Stage.PACK:
			if _sim.tick >= e.until:
				if not _take_food(e.food):
					_sim.events.command_failed.emit("Zwiadowcy zajrzeli do spiżarni i wrócili do domu: nie ma co zabrać na drogę")
					_end(e)
				else:
					_leave(e)
		Expedition.Stage.LEAVE:
			if _together(e):
				_out_of_sight(e)
		Expedition.Stage.OUT, Expedition.Stage.BACK:
			if minute >= AWAKE_FROM and minute < AWAKE_TO and _travel(e, PACE):
				_walk_home(e)
		Expedition.Stage.HOME:
			if _together(e):
				_sim.stockpile.add_all(e.finds)
				_told(e, &"scouts_back", _names(e))
				_end(e)


## Two people with nothing in their hands: first those without work, then from where most work together.
func _choose(e: Expedition) -> void:
	var free: Array[Array] = []
	var teams: Dictionary[int, int] = {}
	for c: Citizen in _sim.population.citizens.values():
		if c.workplace_id:
			teams[c.workplace_id] = teams.get(c.workplace_id, 0) + 1
	for c: Citizen in _sim.population.citizens.values():
		if c.stage == Citizen.Stage.ADULT and _idle(c):
			free.append([-teams.get(c.workplace_id, 1000), absi(hash(Vector2i(c.id, e.id))) % 1000, c.id])
	free.sort()
	var chosen: Array[Citizen] = []
	for one: Array in free:
		var c: Citizen = _sim.population.citizens[one[2]]
		if chosen.is_empty() or chosen[0].household_id != c.household_id:  # somebody has to stay with the children
			chosen.append(c)
		if chosen.size() == PARTY:
			break
	if chosen.size() < PARTY:
		return
	for c: Citizen in chosen:
		e.people.append(c.id)
	var meet := _meeting(chosen[0])
	for c: Citizen in chosen:
		_sim.routine.send(c, Citizen.Act.SCOUT, meet, 0, _sim.routine.pace(c))
	e.stage = Expedition.Stage.GATHER
	_sim.chronicle.add(&"scouts_left", _names(e))
	_changed()


func _idle(c: Citizen) -> bool:
	if _sim.garrison.veteran.is_one(c):
		return false
	if c.bundle or c.wood or c.fish or c.basket or c.errand != &"" or c.plant >= 0 or c.cell < 0:
		return false
	if _sim.logistics.hauls.has(c.id) or _sim.logistics.carts.has(c.id) or _sim.hunting.hunt_of(c) or _sim.fleet.fishing.ship_of(c) or _sim.horse_shoes.job_of(c.id):
		return false
	return c.act in [Citizen.Act.HOME, Citizen.Act.WORK, Citizen.Act.BREAK, Citizen.Act.STROLL, Citizen.Act.WATCH, Citizen.Act.REST, Citizen.Act.PARK]


## Where they get their food: at the nearest store, or at the fire of the camp.
func _meeting(c: Citizen) -> int:
	return _sim.logistics.nearest_store_or_camp(_sim.routine.cell_now(c), true)


func _together(e: Expedition) -> bool:
	for id: int in e.people:
		var c: Citizen = _sim.population.citizens.get(id)
		if c and c.walk:
			return false
	return true


func _take_food(n: int) -> bool:
	if _sim.food.stock() < n:
		return false
	var left := n
	while left > 0:
		# of whatever there is most
		var best := &""
		for good: StringName in _sim.balance.foods:
			if best == &"" or _sim.stockpile.amount(good) > _sim.stockpile.amount(best):
				best = good
		_sim.stockpile.add(best, -1)
		left -= 1
	return true


## On foot to the edge of the region on the side of the place they are to see.
func _leave(e: Expedition) -> void:
	e.stage = Expedition.Stage.LEAVE
	var c: Citizen = _sim.population.citizens[e.people[0]]
	e.gate = _way_out(c.cell, e.target)
	for id: int in e.people:
		_sim.routine.send(_sim.population.citizens[id], Citizen.Act.SCOUT, e.gate, 0, 1.0)
	_changed()


func _way_out(from: int, target: Vector2) -> int:
	var size := _sim.region.size
	var middle := Vector2.ONE * size * 0.5
	var way := target - middle
	var most := maxf(absf(way.x), absf(way.y))
	var at := middle + way * (size * 0.5 - 1.0) / maxf(most, 1.0)
	var places: Array[Array] = []
	for i: int in range(1, size - 1, 12):
		for p: Vector2i in [Vector2i(i, 1), Vector2i(1, i), Vector2i(size - 2, i)]:
			var cell := _sim.region.index(p.x, p.y)
			if _sim.paths.can_stand(p.x, p.y) and not _sim.paths.is_water(cell):
				places.append([Vector2(p).distance_to(at), cell])
	places.sort()
	var wet := -1
	var tries := 0
	var last := Vector2.INF
	for one: Array in places:
		var cell: int = one[1]
		@warning_ignore("integer_division")
		var here := Vector2(cell % size, cell / size)
		if here.distance_to(last) < 24.0:
			continue
		last = here
		if _sim.fleet.fishing.dry_way(from, cell):
			return cell
		if wet < 0 and not _sim.paths.route(from, cell).is_empty():
			wet = cell
		tries += 1
		if tries >= 6:
			break
	return wet if wet >= 0 else from


func _out_of_sight(e: Expedition) -> void:
	for id: int in e.people:
		var c: Citizen = _sim.population.citizens[id]
		c.act = Citizen.Act.AWAY
		c.until_tick = SeaFishing.FAR
	@warning_ignore("integer_division")
	var from := Vector2(e.gate % _sim.region.size, e.gate / _sim.region.size)
	_set_out(e, from)


func _set_out(e: Expedition, from: Vector2) -> void:
	e.way = land().way(from, e.target, not e.on_foot())
	e.along = 0.0
	e.stage = Expedition.Stage.BACK if e.called else Expedition.Stage.OUT
	_changed()


## A bit of the way, out or home. True when they are at the edge of the region again.
func _travel(e: Expedition, metres: float) -> bool:
	if e.stage == Expedition.Stage.OUT:
		e.along += metres
		var there := e.along >= e.length()
		if _sim.tick % 8 == 0 or there:
			_look_around(e, 1.35 if there else 1.0)
		if there:
			e.along = e.length()
			e.stage = Expedition.Stage.LAND if e.settles() else Expedition.Stage.BACK
			_changed()
		return false
	e.along -= metres * HOMEWARD
	return e.along <= 0.0


func _look_around(e: Expedition, more: float) -> void:
	var at := e.place()[0]
	var reach := sight(e.boat_id) * more
	reveal(at, reach)
	for sight_: WideLand.Sight in land().sights():
		if sight_.at.distance_to(at) > reach * 0.9 or discovery(sight_.id):
			continue
		_find(e, sight_)
	for d: Discovery in found:
		if d.full and d.at.distance_to(at) <= reach * 0.9:
			_take_from(e, d)


func _find(e: Expedition, s: WideLand.Sight) -> void:
	var d := Discovery.new()
	d.id = s.id
	d.kind = s.kind
	d.at = s.at
	d.radius = s.radius
	d.site = s.site
	d.tick = _sim.tick
	d.full = s.kind in [&"ruin", &"wreck", &"oak"]
	d.name = suggestion(s.kind, found.size())
	found.append(d)
	e.seen += 1
	if d.kind == &"spring" and e.on_foot():
		for id: int in e.people:
			_sim.population.citizens[id].rested_until = _sim.tick + BATH_DAYS * GameCalendar.MINUTES_PER_DAY
	_sim.chronicle.add(&"discovery", [String(d.kind), d.name])
	_changed()


## The chest in the ruin, the seedlings around the old oak: on foot; the chest of the wreck: from a ship.
func _take_from(e: Expedition, d: Discovery) -> void:
	if e.on_foot() == (d.kind == &"wreck"):
		return
	d.full = false
	var good := &"seedlings" if d.kind == &"oak" else Letters.GOLD
	var n := 3 if d.kind == &"oak" else 12 if d.kind == &"wreck" else 8
	e.finds[good] = e.finds.get(good, 0) + n


## A name nobody has used yet.
func suggestion(kind: StringName, roll: int) -> String:
	var list: Array = NAMES[kind]
	for i: int in list.size():
		var name: String = list[(absi(hash(Vector2i(_sim.world_seed, 77))) + roll + i) % list.size()]
		if found.all(func(d: Discovery) -> bool: return d.name != name):
			return name
	return "%s %d" % [list[roll % list.size()], found.size() + 1]


func _walk_home(e: Expedition) -> void:
	e.stage = Expedition.Stage.HOME
	e.along = 0.0
	for id: int in e.people:
		var c: Citizen = _sim.population.citizens[id]
		_sim.routine.send(c, Citizen.Act.SCOUT, _meeting(c), 0, 1.0)
	_changed()


func _names(e: Expedition) -> Array[String]:
	var out: Array[String] = []
	for id: int in e.people:
		out.append(_sim.population.citizens[id].given_name)
	return out


func _told(e: Expedition, kind: StringName, who: Array[String]) -> void:
	_sim.chronicle.add(kind, who + ([str(e.seen), str(e.finds.get(Letters.GOLD, 0)), str(e.finds.get(&"seedlings", 0))] as Array[String]))


func _end(e: Expedition) -> void:
	parties.erase(e)
	send_home(e)


func send_home(e: Expedition) -> void:
	for id: int in e.people:
		var c: Citizen = _sim.population.citizens.get(id)
		if c:
			if c.act == Citizen.Act.AWAY:
				c.act = Citizen.Act.SCOUT
			_sim.routine.let_go(c)
	_changed()


func _changed() -> void:
	_sim.events.explorers_changed.emit()


# --- ships --------------------------------------------------------------------------------------------------------

func _sail(e: Expedition) -> void:
	var boat: Boat = _sim.fleet.boats.get(e.boat_id)
	if boat == null:
		_end(e)
		return
	var voyage := _sim.fleet.voyage
	match e.stage:
		Expedition.Stage.LOAD:
			if _sim.tick % 10 != boat.id % 10 or boat.phase != Boat.Phase.MOORED or not voyage.at_pier(boat):
				return
			if not _packed_right(e, boat) or _sim.logistics.expected(SeaTrade.place_id(boat.id)) or not voyage.may_sail():
				return
			if e.settles():
				e.stage = Expedition.Stage.BOARD
				_changed()
			else:
				_cast_off(e, boat)
		Expedition.Stage.BOARD:
			if _sim.tick % 5 == 0 and all_on_board(e, boat) and voyage.may_sail():
				_cast_off(e, boat)
		Expedition.Stage.LEAVE:
			if boat.phase == Boat.Phase.VOYAGE and _sim.tick >= boat.end_tick():
				var from := boat.pose(_sim.tick)
				voyage.vanish(boat, days(boat.id, e.target))
				_set_out(e, Vector2(from.x, from.y))
		Expedition.Stage.OUT, Expedition.Stage.BACK:
			if _travel(e, pace(boat.id)):
				e.along = 0.0
				e.stage = Expedition.Stage.HOME
				boat.back_tick = _sim.tick
				_changed()
			elif e.stage == Expedition.Stage.BACK:
				boat.back_tick = _sim.tick + ceili(e.along / (pace(boat.id) * HOMEWARD))
		Expedition.Stage.HOME:
			if e.settles():  # they have changed their minds and go ashore with everything they took along
				if boat.phase == Boat.Phase.AWAY:
					if _sim.tick % 10 == boat.id % 10:
						voyage.come_back(boat)
				elif boat.phase == Boat.Phase.MOORED:
					for id: int in e.people:
						_sim.population.citizens[id].cell = maxi(voyage.foot(boat), 0)
					boat.load_tick = _sim.tick
					_end(e)
			elif _sim.tick % 10 == boat.id % 10 and voyage.come_back(boat):
				boat.cargo = e.finds.duplicate()
				boat.load_tick = _sim.tick
				_told(e, &"survey_back", [boat.name])
				_end(e)


func _cast_off(e: Expedition, boat: Boat) -> void:
	if not _sim.fleet.voyage.sail(boat):
		return
	e.stage = Expedition.Stage.LEAVE
	if e.settles():
		# the crew lives on what is not for the settlers
		var crew := e.food - settlers_food(boat)
		for good: StringName in _sim.balance.foods:
			var n := mini(crew, boat.cargo.get(good, 0))
			crew -= n
			boat.cargo[good] = boat.cargo.get(good, 0) - n
			if boat.cargo[good] <= 0:
				boat.cargo.erase(good)
		_sim.chronicle.add(&"colony_left", [boat.name, str(e.people.size()), discovery_name(e.site)])
	else:
		boat.cargo.clear()  # that is for the crew
		_sim.chronicle.add(&"survey_left", [boat.name])
	_changed()


## Everything is on board and nothing else.
func _packed_right(e: Expedition, boat: Boat) -> bool:
	var other := 0
	for good: StringName in e.cargo:
		if boat.cargo.get(good, 0) != e.cargo[good]:
			return false
		other += e.cargo[good]
	return meals(boat) >= e.food and loads(boat) == meals(boat) + other


## Goods and meals on board.
func loads(boat: Boat) -> int:
	var n := 0
	for good: StringName in boat.cargo:
		n += boat.cargo[good]
	return n


func meals(boat: Boat) -> int:
	var n := 0
	for good: StringName in boat.cargo:
		n += boat.cargo[good] if good in _sim.balance.foods else 0
	return n


# --- save ---------------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	if parties.is_empty() and found.is_empty() and version == 0:
		return {}
	return {"parties": parties.map(func(e: Expedition) -> Dictionary: return e.to_dict()), "found": found.map(func(d: Discovery) -> Dictionary: return d.to_dict()),
		"seen": Marshalls.raw_to_base64(seen.compress(FileAccess.COMPRESSION_DEFLATE)), "next": _next}


func from_dict(d: Dictionary) -> void:
	_land = null
	parties.clear()
	found.clear()
	seen.fill(0)
	version = 0
	_next = int(d.get("next", 1))
	for one: Dictionary in d.get("parties", []):
		parties.append(Expedition.from_dict(one))
	for one: Dictionary in d.get("found", []):
		var old := Discovery.from_dict(one)
		if old.id.begins_with("-1:"):  # till build 121 that land was drawn in a wrong place
			for s: WideLand.Sight in land().sights():
				if s.id == old.id:
					old.at = s.at
		found.append(old)
	if d.has("seen"):
		var wide := WideLand.COLS * WideLand.ROWS
		var known := Marshalls.base64_to_raw(str(d["seen"])).decompress(wide, FileAccess.COMPRESSION_DEFLATE)
		if known.size() == wide:
			seen = known
			version = 1
