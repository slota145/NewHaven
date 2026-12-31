class_name Ferries
extends RefCounted
## Merchant ships that go to and fro between our settlements instead of sailing to the Old Continent. Porters load what the
## player has chosen, as far as the stores can spare it, and unload what comes; families can move with them. What happens
## between the two harbours is up to Realm.

## It does not sail for less than this, and waits so long for more after the last load.
const LEAST := 10
const WAIT := 5 * 60
## A guest does not stay longer, whatever happens.
const STAY := 2 * GameCalendar.MINUTES_PER_DAY
const MOST_FAMILIES := 3
## People go ashore so many ticks after one another.
const GAP := 6
## Its captain knows this way by heart.
const KNOWN_WAY := 1.5

var lines: Dictionary[int, FerryLine] = {}

var _sim: Simulation
var _fleet: FleetSystem
var _ways: Dictionary[int, PackedVector2Array] = {}


func _init(sim: Simulation, fleet: FleetSystem) -> void:
	_sim = sim
	_fleet = fleet


# --- the player ---------------------------------------------------------------------------------------------

func carries(good: StringName) -> bool:
	return _sim.balance.trade_values.has(good)


## Why this ship cannot go there regularly ("" = it can).
func trouble(boat_id: int, site: int) -> String:
	var boat: Boat = _fleet.boats.get(boat_id)
	if boat == null or boat.visitor or not _fleet.trade.trades(boat):
		return "Między osadami kursują tylko nasze statki handlowe"
	if not _sim.explorers.neighbours.has(site):
		return "Tam nie ma naszej osady"
	if _sim.explorers.of_ship(boat_id):
		return "Statek jest na wyprawie"
	return ""


## The ship goes there from now on, or its orders change. Amounts are for one voyage.
func order(boat_id: int, site: int, load: Dictionary[StringName, int], back: Dictionary[StringName, int], families: int, families_back: int) -> void:
	var why := trouble(boat_id, site)
	if why == "" and _fit(boat_id, load).is_empty() and _fit(boat_id, back).is_empty() and families + families_back <= 0:
		why = "Statek nie wie, co wozić"
	if why != "":
		_sim.events.command_failed.emit(why)
		return
	var line: FerryLine = lines.get(boat_id)
	if line and line.site != site:
		_sim.events.command_failed.emit("Ten statek kursuje już gdzie indziej")
		return
	if line == null:
		line = FerryLine.new()
		line.boat_id = boat_id
		line.site = site
		line.since = _sim.tick
		var boat: Boat = _fleet.boats[boat_id]
		if boat.phase in [Boat.Phase.VOYAGE, Boat.Phase.AWAY]:
			_sim.events.command_failed.emit("Statek jest w drodze. Poczekajmy, aż wróci")
			return
		boat.leaving = false
		line.unloading = not boat.cargo.is_empty()
		lines[boat_id] = line
	line.load = _fit(boat_id, load)
	line.back = _fit(boat_id, back)
	line.families = clampi(families, 0, MOST_FAMILIES)
	line.families_back = clampi(families_back, 0, MOST_FAMILIES)
	if line.ending:
		line.ending = false
		line.unloading = line.unloading and line.stage == FerryLine.Stage.PORT
	_sim.events.fleet_changed.emit()


## No more voyages: at once when it is here, else when it is home again.
func stop(boat_id: int) -> void:
	var line: FerryLine = lines.get(boat_id)
	if line == null or line.guest:
		return
	line.ending = true
	if line.stage == FerryLine.Stage.PORT:
		_let_go(line)
		line.unloading = true  # nothing of it is for sale
	_sim.events.fleet_changed.emit()


## No more than the hold takes.
func _fit(boat_id: int, goods: Dictionary[StringName, int]) -> Dictionary[StringName, int]:
	var room := _fleet.trade.hold_of(_fleet.boats[boat_id])
	var out: Dictionary[StringName, int] = {}
	for good: StringName in goods:
		var n := mini(goods[good], room)
		if n > 0 and carries(good):
			out[good] = n
			room -= n
	return out


# --- what others ask ----------------------------------------------------------------------------------------

func has(boat_id: int) -> bool:
	return lines.has(boat_id)


func line_of(boat_id: int) -> FerryLine:
	return lines.get(boat_id)


## The families somebody is moving with (null = stays here).
func group_of(citizen_id: int) -> Expedition:
	for line: FerryLine in lines.values():
		if line.group and line.group.people.has(citizen_id):
			return line.group
	return null


## People at sea between the settlements.
func people_at_sea() -> int:
	var n := 0
	for line: FerryLine in lines.values():
		for d: Dictionary in line.aboard:
			n += (d["people"] as Array).size()
	return n


## How many more of a good are to come on board (less than 0 = go ashore).
func short(line: FerryLine, boat: Boat, good: StringName) -> int:
	var there: int = boat.cargo.get(good, 0)
	if line.unloading:
		return -there
	if boat.leaving or line.group:
		return 0
	var more: int = line.load.get(good, 0) - there
	return more if more <= 0 else mini(more, _fleet.trade.above(good))


func room(line: FerryLine, boat: Boat) -> int:
	var n := 0
	if not line.unloading:
		for good: StringName in line.load:
			n += maxi(line.load[good] - boat.cargo.get(good, 0), 0)
	return n


## How much of these goods the stores can spare for a voyage.
func can_spare(goods: Dictionary[StringName, int]) -> int:
	var n := 0
	for good: StringName in goods:
		n += mini(goods[good], _fleet.trade.above(good))
	return n


## A ship of that kind from another settlement would find a free pier here.
func receives(kind: StringName) -> bool:
	return _fleet.has_room_for(kind)


## The way over the sea (m), as on the map.
func way(site: int) -> PackedVector2Array:
	if not _ways.has(site):
		var land := _sim.explorers.land()
		var size := _sim.region.size
		_ways[site] = land.way(Vector2(size * 0.5, size + SeaVoyage.HORIZON), land.site_at(site), true)
	return _ways[site]


## Ticks at sea.
func crossing(line: FerryLine) -> int:
	var road := way(line.site)
	var metres := 0.0
	for i: int in range(1, road.size()):
		metres += road[i].distance_to(road[i - 1])
	return maxi(ceili(metres / _sim.explorers.pace(line.boat_id) / KNOWN_WAY), 60)


## How far it is on that way (0..1), or -1 when it is in a harbour.
func progress(line: FerryLine, tick: float) -> float:
	if line.guest or line.stage != FerryLine.Stage.OUT and line.stage != FerryLine.Stage.BACK:
		return -1.0
	var k := clampf(1.0 - (line.until - tick) / crossing(line), 0.0, 1.0)
	return k if line.stage == FerryLine.Stage.OUT else 1.0 - k


# --- every tick ---------------------------------------------------------------------------------------------

func step() -> void:
	for line: FerryLine in lines.values():
		var boat: Boat = _fleet.boats.get(line.boat_id)
		if boat == null:
			lines.erase(line.boat_id)
			continue
		match line.stage:
			FerryLine.Stage.PORT:
				_in_port(line, boat)
			FerryLine.Stage.LEAVE:
				if boat.phase == Boat.Phase.VOYAGE and _sim.tick >= boat.end_tick():
					if line.guest:
						line.stage = FerryLine.Stage.GONE
					else:
						_fleet.voyage.vanish(boat, 0)
						line.stage = FerryLine.Stage.OUT
						line.until = _sim.tick + crossing(line)
						boat.back_tick = line.until + crossing(line)
			FerryLine.Stage.BACK:
				boat.back_tick = line.until
				if _sim.tick % 10 == boat.id % 10 and _fleet.voyage.come_back(boat):
					line.stage = FerryLine.Stage.PORT
					line.unloading = not boat.cargo.is_empty()
					line.since = _sim.tick
					line.trips += 1
					_sim.chronicle.add(&"ferry_back", [boat.name, name_of(line), str(_fleet.trade.loads(boat))])


func name_of(line: FerryLine) -> String:
	return _sim.explorers.neighbours.get(line.site, "Nowy Brzeg")


func _in_port(line: FerryLine, boat: Boat) -> void:
	if boat.phase != Boat.Phase.MOORED:
		return
	var late := line.guest and _sim.tick - line.since > STAY
	if not _fleet.voyage.at_pier(boat):
		if late and _sim.tick % 10 == boat.id % 10:
			_go(line, boat)
		return
	if not line.aboard.is_empty():
		_ashore(line, boat)
	if _sim.tick % 10 != boat.id % 10:
		return
	if _sim.logistics.expected(SeaTrade.place_id(boat.id)):
		return
	if line.unloading:
		if boat.cargo.is_empty():
			line.unloading = false
			line.since = _sim.tick
		elif not late:
			return
	if line.ending:
		lines.erase(line.boat_id)
		_sim.events.fleet_changed.emit()
		return
	if not _fleet.voyage.may_sail():
		return
	if line.group:
		if late or _nobody(line.group):
			_let_go(line)
		elif not _sim.explorers.all_on_board(line.group, boat):
			return
	elif late or _ready_to_go(line, boat):
		if line.families > 0 and not late:
			_call_families(line)
			if line.group:
				return
	else:
		return
	_go(line, boat)


func _ready_to_go(line: FerryLine, boat: Boat) -> bool:
	if not line.guest and not line.open:
		return false
	if boat.leaving:
		return true
	var worth := line.guest or line.families > 0 or line.families_back > 0 or line.offer >= mini(LEAST, _sum(line.back)) and not line.back.is_empty()
	var n := _fleet.trade.loads(boat)
	if room(line, boat) == 0:
		return n > 0 or worth
	return _sim.tick - maxi(boat.load_tick, line.since) >= WAIT and (n >= LEAST or worth)


static func _sum(goods: Dictionary[StringName, int]) -> int:
	var n := 0
	for good: StringName in goods:
		n += goods[good]
	return n


func _go(line: FerryLine, boat: Boat) -> void:
	if not _fleet.voyage.sail(boat):
		return
	line.stage = FerryLine.Stage.LEAVE
	if line.group:
		var n := 0
		for id: int in line.group.families:
			var d := _sim.population.take_family(id)
			if not d.is_empty():
				line.aboard.append(d)
				n += (d["people"] as Array).size()
		if n:
			_sim.chronicle.add(&"movers_left", [str(n), name_of(line), boat.name])
	line.group = null
	line.families = 0


## Those who want to go come to the pier; somebody always stays.
func _call_families(line: FerryLine) -> void:
	var most := mini(line.families, _sim.population.households.size() - Explorers.LEAST_FAMILIES)
	line.families = 0
	if most <= 0:
		return
	var who := _sim.explorers.volunteers(most)
	if who.is_empty():
		return
	line.group = Expedition.new()
	line.group.boat_id = line.boat_id
	line.group.site = line.site
	line.group.stage = Expedition.Stage.BOARD
	for h: Household in who:
		line.group.families.append(h.id)


func _nobody(group: Expedition) -> bool:
	return not group.families.any(func(id: int) -> bool: return _sim.population.households.has(id))


## They stay after all.
func _let_go(line: FerryLine) -> void:
	if line.group == null:
		return
	var group := line.group
	line.group = null
	_sim.explorers.send_home(group)


func _ashore(line: FerryLine, boat: Boat) -> void:
	var foot := _fleet.voyage.foot(boat)
	var n := 0
	for d: Dictionary in line.aboard:
		_sim.population.add_family(d, foot, _sim.tick + n * GAP, GAP)
		n += (d["people"] as Array).size()
	line.aboard.clear()
	_sim.chronicle.add(&"movers_came", [str(n), name_of(line)])


# --- between the harbours (Realm) ---------------------------------------------------------------------------

## A ship from the settlement at `from` comes in with its goods and people. Null = there is no room for it now.
func receive(line: FerryLine, ship: Boat, from: int) -> FerryLine:
	if not _fleet.voyage.may_sail():
		return null
	var boat := _fleet.appear(ship.kind, ship.name)
	if boat == null:
		return null
	boat.visitor = true
	boat.sun = ship.sun
	boat.blue_sails = ship.blue_sails
	boat.dress = ship.dress.duplicate()
	boat.wish = ship.dress.duplicate()
	boat.tarred_until = ship.tarred_until
	boat.cargo = ship.cargo.duplicate()
	var l := FerryLine.new()
	l.boat_id = boat.id
	l.site = from
	l.guest = true
	l.load = line.back.duplicate()
	l.families = line.families_back
	l.aboard = line.aboard
	l.unloading = not boat.cargo.is_empty()
	l.since = _sim.tick
	lines[boat.id] = l
	_sim.chronicle.add(&"ferry_here", [boat.name, name_of(l), str(_fleet.trade.loads(boat))])
	_sim.events.fleet_changed.emit()
	return l


## The guest has sailed away.
func farewell(line: FerryLine) -> void:
	lines.erase(line.boat_id)
	_fleet.forget(_fleet.boats[line.boat_id])


## The ship is on its way home with this.
func homeward(line: FerryLine, cargo: Dictionary[StringName, int], aboard: Array) -> void:
	(_fleet.boats[line.boat_id] as Boat).cargo = cargo.duplicate()
	line.aboard = aboard
	line.there = 0
	line.stage = FerryLine.Stage.BACK
	line.until = _sim.tick + crossing(line)


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {} if lines.is_empty() else {"lines": lines.values().map(func(l: FerryLine) -> Dictionary: return l.to_dict())}


func from_dict(d: Dictionary) -> void:
	lines.clear()
	_ways.clear()
	for one: Dictionary in d.get("lines", []):
		var l := FerryLine.from_dict(one)
		lines[l.boat_id] = l
