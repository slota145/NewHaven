extends "res://tests/test_base.gd"
## A ship between two of our settlements: porters load and unload it in both harbours, families move with it, nothing gets
## lost on the way, and all of it survives a save.

const DAY := GameCalendar.MINUTES_PER_DAY
const GOODS: Array[StringName] = [&"wood", &"planks", &"stone"]


func run() -> void:
	var sim := _sim()
	var realm := Realm.new(sim)
	realm.beside = false
	sim.harbour.next_tick = 1 << 40
	var boat := Boat.new()
	boat.id = 1
	boat.kind = &"cog"
	boat.name = "Pękata Berta"
	boat.phase = Boat.Phase.AWAY
	boat.back_tick = 1 << 40
	boat.add_key(0.0, Vector2(60, sim.region.size + SeaVoyage.HORIZON), 180.0)
	sim.fleet.boats[1] = boat
	sim.fleet._next_id = 2
	var colony := _colony(realm, boat)
	colony.harbour.next_tick = 1 << 40
	var ferries := sim.fleet.ferries
	var site := colony.region.site
	check(colony.population.households.size() == 3, "a second settlement")
	_pier(sim)
	check(_until(realm, func() -> bool: return boat.phase == Boat.Phase.MOORED and sim.explorers.parties.is_empty(), 4), "the cog is home")
	# orders
	sim.submit(FerryCommand.new(1, site, {}, {}))
	sim.submit(FerryCommand.new(1, 4242, {&"wood": 10}, {}))
	realm.step()
	check(not ferries.has(1), "nothing to carry, or nowhere to go")
	var before := _all(realm)
	sim.submit(FerryCommand.new(1, site, {&"planks": 40, &"bread": 90}, {&"wood": 20}))
	realm.step()
	var line := ferries.line_of(1)
	check(line != null and line.load == ({&"planks": 40, &"bread": 20} as Dictionary[StringName, int]), "no more than the hold takes (%s)" % line.load)
	check(sim.explorers.trouble(1) != "", "it does not explore meanwhile")
	check(not _until(realm, func() -> bool: return line.stage != FerryLine.Stage.PORT, 2), "without a pier over there it waits")
	check(boat.cargo.get(&"planks", 0) == 40, "loaded")
	colony.stockpile.add_all({&"wood": 300, &"planks": 200} as Dictionary[StringName, int])
	_pier(colony)
	before = _all(realm)
	check(_until(realm, func() -> bool: return line.stage == FerryLine.Stage.OUT, 2), "now it sails")
	check(_all(realm) == before, "nothing is lost (%s, %s)" % [before, _all(realm)])
	check(ferries.progress(line, sim.tick) >= 0.0 and ferries.way(site).size() > 1, "over the sea")
	print("  crossing: %d minutes" % ferries.crossing(line))
	_same(realm, "at sea")
	var planks := colony.stockpile.amount(&"planks")
	check(_until(realm, func() -> bool: return line.stage == FerryLine.Stage.THERE, 2), "and comes in over there")
	var guest: Boat = colony.fleet.boats[line.there]
	check(guest.visitor and boat.cargo.is_empty() and guest.cargo[&"planks"] == 40 and colony.stockpile.amount(&"planks") <= planks, "with its goods still on board")
	check(guest not in colony.fleet.trade.ships() and guest not in colony.explorers.ships(), "it is not theirs")
	_same(realm, "in the other harbour")
	check(_until(realm, func() -> bool: return colony.stockpile.amount(&"planks") >= planks + 40, 2), "porters carry them to the store")
	check(_until(realm, func() -> bool: return line.stage == FerryLine.Stage.BACK, 3), "back again")
	check(boat.cargo.get(&"wood", 0) > 0 and not colony.fleet.boats.values().any(func(b: Boat) -> bool: return b.visitor) and colony.fleet.ferries.lines.is_empty(), "with wood from there (%s)" % boat.cargo)
	check(_all(realm) == before, "still nothing lost")
	# families move there and back
	var people := _people(realm)
	var there := colony.population.households.size()
	sim.submit(FerryCommand.new(1, site, {&"planks": 20}, {}, 2, 0))
	check(_until(realm, func() -> bool: return line.group != null, 4), "families are called")
	_same(realm, "while they go on board")
	check(_until(realm, func() -> bool: return line.stage == FerryLine.Stage.OUT, 3), "they sail")
	check(line.aboard.size() == 2 and ferries.people_at_sea() > 3, "on board")
	_same(realm, "with families at sea")
	check(_until(realm, func() -> bool: return colony.population.households.size() == there + 2, 3), "and come ashore")
	check(_people(realm) >= people, "all of them")
	sim.submit(FerryCommand.new(1, site, {&"planks": 20}, {}, 0, 1))
	check(_until(realm, func() -> bool: return colony.population.households.size() == there + 1, 5), "one of them moves back")
	check(_until(realm, func() -> bool: return line.stage == FerryLine.Stage.PORT and line.aboard.is_empty() and boat.phase == Boat.Phase.MOORED, 4), "and is at home")
	check(_people(realm) >= people, "nobody is lost")
	# the food of those at home is theirs
	for good: StringName in sim.balance.foods:
		sim.stockpile.add(good, -sim.stockpile.amount(good))
	sim.stockpile.add(&"bread", 20)
	check(ferries.can_spare({&"bread": 60}) == 0, "the last bread stays")
	sim.stockpile.add(&"bread", 5000)
	# the pier over there is gone while it is at sea
	sim.submit(FerryCommand.new(1, site, {&"planks": 20}, {}))
	check(_until(realm, func() -> bool: return line.stage == FerryLine.Stage.OUT, 4), "off again")
	var decks := Rect2i()
	for cell: int in colony.roads.decks:
		@warning_ignore("integer_division")
		var one := Rect2i(cell % colony.region.size, cell / colony.region.size, 1, 1)
		decks = one if decks.size == Vector2i.ZERO else decks.merge(one)
	colony.roads.build(decks.position, decks.end - Vector2i.ONE, RoadSystem.Kind.NONE)
	check(colony.roads.decks.is_empty(), "the pier is taken down")
	before = _all(realm)
	check(_until(realm, func() -> bool: return line.stage == FerryLine.Stage.BACK, 4) and boat.cargo[&"planks"] == 20, "without a pier it turns round with everything")
	check(_all(realm) == before, "nothing is lost then either")
	# the end
	sim.submit(FerryCommand.stop(1))
	realm.step()
	check(ferries.has(1), "it still has to come home")
	check(_until(realm, func() -> bool: return not ferries.has(1), 4), "then it is free")
	check(boat.cargo.is_empty() and _all(realm) == before, "and what was on board is in the stores, not sold")
	check(sim.explorers.trouble(1) == "", "and it may explore again")


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	setup.starting_families = 9
	setup.starting_children = 6
	setup.settlement_name = "Stary Port"
	setup.starting_goods.merge({&"bread": 9000, &"wood": 400, &"planks": 300, &"stone": 300} as Dictionary[StringName, int], true)
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, defs.letters, defs.privileges, defs.ships, defs.merchants, defs.commissions)


## Three families land with the cog.
func _colony(realm: Realm, boat: Boat) -> Simulation:
	var sim := realm.active
	var ex := sim.explorers
	var sight: WideLand.Sight = null
	for s: WideLand.Sight in ex.land().sights():
		if s.kind == &"site":
			sight = s
	ex._find(Expedition.new(), sight)
	ex.rename(sight.id, "Mewi Brzeg")
	boat.cargo = {&"wood": 60, &"bread": 900}
	var e := Expedition.new()
	e.id = 7
	e.boat_id = boat.id
	e.site = sight.site
	e.target = sight.at
	e.way = PackedVector2Array([sim.region.heart, sight.at])
	e.along = e.length()
	e.stage = Expedition.Stage.LAND
	for h: Household in ex.volunteers(3):
		e.families.append(h.id)
		for id: int in h.members():
			e.people.append(id)
			sim.population.citizens[id].act = Citizen.Act.AWAY
	ex.parties.append(e)
	realm.step()
	return realm.all[-1]


func _pier(sim: Simulation) -> void:
	var shape := RegionShape.of(sim.region)
	for dx: int in [0, -6, 6, -12, 12, -18, 18, -24, 24, -32, 32, -40, 40]:
		var at := Vector2i(roundi(shape.bay_x) + dx, 0)
		at.y = roundi(shape.coast_z(at.x)) - 6
		while at.y < sim.region.size - 2 and not sim.region.is_water(at.x, at.y + 1):
			at.y += 1
		var plan := sim.roads.plan(at, Vector2i(at.x + 2, mini(at.y + 26, sim.region.size - 2)), RoadSystem.Kind.PIER_LOW)
		if plan.problem == RoadSystem.Problem.NONE:
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.PIER_LOW)
		if sim.fleet.has_room_for(&"cog"):
			return
	check(false, "a pier can be built")


func _until(realm: Realm, what: Callable, days := 5) -> bool:
	for i: int in days * DAY:
		if what.call():
			return true
		realm.step()
	return what.call()


## Everything there is of the goods nobody uses up here: in stores, in hands and in holds.
func _all(realm: Realm) -> Dictionary:
	var out := {}
	for good: StringName in GOODS:
		var n := 0
		for sim: Simulation in realm.all:
			n += sim.stockpile.amount(good) + (sim.logistics.carried().get(good, 0) as int)
			for boat: Boat in sim.fleet.boats.values():
				n += boat.cargo.get(good, 0)
		out[good] = n
	return out


func _people(realm: Realm) -> int:
	var n := 0
	for sim: Simulation in realm.all:
		n += sim.population.count() + sim.fleet.ferries.people_at_sea()
	return n


## Both settlements from their saves go on exactly alike.
func _same(realm: Realm, when: String) -> void:
	var twins: Array[Realm] = [_load(_text(realm)), null]
	twins[1] = _load(_text(twins[0]))
	for i: int in 250:
		for twin: Realm in twins:
			twin.step()
	check(_text(twins[0]) == _text(twins[1]), "saved and loaded %s" % when)


func _text(realm: Realm) -> String:
	return JSON.stringify({"sim": realm.active.to_dict(), "realm": realm.to_dict()})


func _load(text: String) -> Realm:
	var d: Dictionary = JSON.parse_string(text)
	var sims: Array[Simulation] = []
	for one: Dictionary in [d["sim"]] + (d["realm"] as Dictionary).get("others", []):
		var fresh := _sim() if (one["setup"] as Dictionary).get("founded", 0) == 0 else _sim().another(GameSetup.from_dict(one["setup"]))
		fresh.from_dict(one)
		sims.append(fresh)
	var r := Realm.of(sims[0], sims.slice(1), d["realm"])
	r.beside = false
	return r
