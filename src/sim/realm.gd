class_name Realm
extends RefCounted
## All settlements of one game (decision D3). Each is a Simulation of its own with its own region on the same coast; all of
## them live at the same time, minute by minute, and the view shows one. A new one is founded where a ship with families
## has landed (Explorers). They share what is known of the world and the privileges of the king.

## A new settlement stands.
signal founded(sim: Simulation)

## People go ashore so many ticks after one another.
const GAP := 6

var all: Array[Simulation] = []
## The one the player is in.
var active: Simulation
## Land for a new settlement is made on another thread (off: at once, for tests).
var beside := true
## Where the camera was last, by site.
var views: Dictionary[int, Dictionary] = {}

var _task := -1
var _made: Simulation


func _init(first: Simulation = null) -> void:
	if first:
		all.append(first)
		active = first


func step() -> void:
	for sim: Simulation in all:
		sim.step()
	if all.size() > 1:
		_between()
	for sim: Simulation in all.duplicate():
		for e: Expedition in sim.explorers.parties:
			if e.stage == Expedition.Stage.LAND:
				_land(sim, e)
				return  # one at a time


## The settlement at a site (null = none).
func at(site: int) -> Simulation:
	for sim: Simulation in all:
		if sim.region.site == site:
			return sim
	return null


## The player goes to another settlement: what one knows, the other knows as well.
func enter(sim: Simulation) -> void:
	if sim == active or sim not in all:
		return
	share(active)
	active = sim


## Everybody learns what is known here; first of all this settlement learns from the others.
func share(from: Simulation) -> void:
	for turn: int in 2:
		for sim: Simulation in all:
			if sim == from:
				continue
			if turn == 0:
				from.explorers.learn_from(sim.explorers, false)
				_same_rights(from, sim)
			else:
				sim.explorers.learn_from(from.explorers, true)
				_same_rights(sim, from)
	_introduce()


func _same_rights(sim: Simulation, other: Simulation) -> void:
	for id: StringName in other.privileges.granted:
		sim.privileges.share(id)


func _introduce() -> void:
	for sim: Simulation in all:
		sim.explorers.neighbours.clear()
		for other: Simulation in all:
			if other != sim:
				sim.explorers.neighbours[other.region.site] = other.setup.settlement_name


# --- ships between the settlements ------------------------------------------------------------------------------

func _between() -> void:
	for sim: Simulation in all:
		for line: FerryLine in sim.fleet.ferries.lines.values():
			var other := at(line.site) if not line.guest else null
			if other:
				_pass_on(sim, line, other)


func _pass_on(sim: Simulation, line: FerryLine, other: Simulation) -> void:
	var boat: Boat = sim.fleet.boats[line.boat_id]
	var ferries := other.fleet.ferries
	match line.stage:
		FerryLine.Stage.PORT:
			if sim.tick % 60 == boat.id % 60:
				line.open = ferries.receives(boat.kind)
				line.offer = ferries.can_spare(line.back)
		FerryLine.Stage.OUT:
			if sim.tick < line.until or sim.tick % 10 != 0:
				return
			var guest := ferries.receive(line, boat, sim.region.site)
			if guest:
				line.there = guest.boat_id
				line.aboard = []
				line.families_back = 0
				boat.cargo.clear()
				line.stage = FerryLine.Stage.THERE
			elif sim.tick > line.until + GameCalendar.MINUTES_PER_DAY:
				sim.fleet.ferries.homeward(line, boat.cargo, line.aboard)
				sim.chronicle.add(&"ferry_turned", [boat.name, other.setup.settlement_name])
		FerryLine.Stage.THERE:
			var guest := ferries.line_of(line.there)
			if guest == null:
				sim.fleet.ferries.homeward(line, {}, [])
			elif guest.stage == FerryLine.Stage.GONE:
				sim.fleet.ferries.homeward(line, (other.fleet.boats[line.there] as Boat).cargo, guest.aboard)
				ferries.farewell(guest)
			elif sim.tick % 10 == 0 and guest.stage == FerryLine.Stage.PORT:
				guest.load = line.back.duplicate()
				if line.families_back > 0:
					guest.families = line.families_back
					line.families_back = 0


# --- a new settlement -------------------------------------------------------------------------------------------

func _land(sim: Simulation, e: Expedition) -> void:
	if at(e.site):
		sim.explorers.call_back(e.id)
		return
	if _made == null and _task < 0:
		var setup := _setup(sim, e)
		if beside:
			_task = WorkerThreadPool.add_task(func() -> void: _made = sim.another(setup), false, "new settlement")
			return
		_made = sim.another(setup)
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	var new := _made
	_made = null
	if new.region.site == e.site:  # else they were called back meanwhile and somebody else has landed
		_move_in(sim, e, new)


func _setup(sim: Simulation, e: Expedition) -> GameSetup:
	var setup := GameSetup.from_dict(sim.setup.to_dict())
	setup.settlement_name = sim.explorers.discovery_name(e.site)
	setup.land = GameSetup.LANDS[CoastSites.land_of(sim.world_seed, e.site)]
	setup.world_seed = sim.world_seed
	setup.region_size = sim.region.size
	setup.starting_goods = {}
	setup.site = e.site
	setup.land_version = sim.region.version
	setup.founded = sim.tick
	setup.first_site = all[0].region.site
	return setup


func _move_in(sim: Simulation, e: Expedition, new: Simulation) -> void:
	new.tick = sim.tick
	new.stockpile.add_all((sim.fleet.boats[e.boat_id] as Boat).cargo)
	var shore := _beach(new)
	var n := 0
	for id: int in e.families:
		var d := sim.population.take_family(id)
		if d.is_empty():
			continue
		new.population.add_family(d, shore, new.tick + n * GAP, GAP)
		n += (d["people"] as Array).size()
	all.append(new)
	new.chronicle.add(&"founded", [str(new.population.households.size()), str(n), new.setup.settlement_name])
	sim.explorers.landed(e)
	share(sim)
	founded.emit(new)


## Where they step ashore: the beach nearest to the camp.
func _beach(sim: Simulation) -> int:
	var map := sim.region
	var heart := Vector2i(map.heart)
	var best := map.index(heart.x, heart.y)
	var least := INF
	for z: int in range(maxi(heart.y - 10, 1), map.size - 1):
		for x: int in range(maxi(heart.x - 40, 1), mini(heart.x + 41, map.size - 1)):
			if map.is_water(x, z) or not map.is_water(x, z + 1) or not sim.paths.can_stand(x, z):
				continue
			var far := Vector2(x, z).distance_to(map.heart)
			if far < least and not sim.paths.route(map.index(x, z), map.index(heart.x, heart.y)).is_empty():
				least = far
				best = map.index(x, z)
	return best


# --- save ---------------------------------------------------------------------------------------------------------

## The settlements besides the active one, and the order they were founded in.
func to_dict() -> Dictionary:
	if all.size() < 2:
		return {}
	var others: Array = []
	for sim: Simulation in all:
		if sim != active:
			others.append(sim.to_dict())
	var seen := {}
	for site: int in views:
		seen[str(site)] = views[site]
	return {"others": others, "active": all.find(active), "views": seen}


## From the active settlement and the others, made from their saves already in the same order.
static func of(sim: Simulation, others: Array[Simulation], d: Dictionary) -> Realm:
	var r := Realm.new(sim)
	if others.is_empty():
		return r
	r.all.assign(others)
	r.all.insert(clampi(int(d.get("active", 0)), 0, others.size()), sim)
	for site: Variant in d.get("views", {}):
		r.views[str(site).to_int()] = d["views"][site]
	r._introduce()
	return r


## Before it is thrown away: nothing may go on beside.
func close() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
