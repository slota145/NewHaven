extends "res://tests/test_base.gd"
## The mail caravel: it fetches letters whenever there is room on the board, asks for what the settlement has, brings the
## news of next season, rests between its voyages, and all of it survives a save.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	var sim := _sim()
	var at := _shore(sim)
	sim.roads.build(at + Vector2i(-7, -1), at + Vector2i(7, 15), RoadSystem.Kind.QUAY_HIGH)
	check(sim.harbour.berth() != null, "there is a harbour")
	sim.harbour.next_tick = 1 << 40  # the big ship stays away
	var pier := false
	var guest := Boat.new()
	guest.kind = &"caravel"
	guest.add_key(0.0, Vector2(at.x, at.y + 20), 0.0)
	for dx: int in [-24, -30, -36, -42, 24, 28, -50, -60, -70]:
		var x := at.x + dx
		var z := sim.region.size - 1
		while z > 0 and sim.region.in_bounds(x, z) and sim.region.is_water(x, z):
			z -= 1
		if pier or not sim.region.in_bounds(x + 2, z):
			continue
		var plan := sim.roads.plan(Vector2i(x, z), Vector2i(x + 2, mini(z + 22, sim.region.size - 2)), RoadSystem.Kind.PIER_LOW)
		if plan.problem == RoadSystem.Problem.NONE:
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.PIER_LOW)
			pier = sim.fleet.has_pier(guest)
	check(pier, "and a pier")
	# it comes from the horizon, as if it had been away
	var boat := Boat.new()
	boat.id = 1
	boat.kind = &"caravel"
	boat.name = "Jaskółka"
	boat.phase = Boat.Phase.AWAY
	boat.add_key(0.0, Vector2(at.x, sim.region.size + SeaVoyage.HORIZON), 180.0)
	sim.fleet.boats[1] = boat
	sim.fleet._next_id = 2
	check(_until(sim, func() -> bool: return boat.phase == Boat.Phase.SAIL), "it comes in sight")
	check(boat.mail > 0 and sim.letters.list.is_empty(), "with letters in its bag")
	_same(sim, "on its way")
	check(_until(sim, func() -> bool: return not sim.letters.list.is_empty()), "the letters are handed over")
	check(boat.phase == Boat.Phase.MOORED and boat.mail == 0 and sim.fleet.voyage.foot(boat) >= 0, "at a pier people can walk to")
	var trade := sim.fleet.trade
	check(trade.known == trade.season() + 1 and trade.wanted(1).size() == 3, "the news of next season is here")
	var landed := sim.tick
	_until(sim, func() -> bool: return boat.phase == Boat.Phase.VOYAGE)
	check(boat.phase == Boat.Phase.VOYAGE and sim.tick - landed >= SeaMail.REST, "after a rest it goes for another one")
	check(boat.earned == 0 and boat.cargo.is_empty(), "it is no merchant")
	_same(sim, "on its way out")
	var before := sim.letters.list.size()
	_until(sim, func() -> bool: return sim.letters.list.size() > before)
	check(sim.letters.list.size() > before and sim.tick - landed < 3 * DAY, "a letter in less than three days (%.1f)" % ((sim.tick - landed) / float(DAY)))
	# a full board
	_until(sim, func() -> bool: return sim.letters.list.size() == Letters.MOST and boat.phase == Boat.Phase.MOORED and boat.mail == 0)
	check(sim.letters.list.size() == Letters.MOST, "the board fills up")
	for i: int in 2 * DAY:
		sim.step()
	check(boat.phase == Boat.Phase.MOORED and sim.letters.list.size() == Letters.MOST, "then it waits in the harbour")
	sim.letters.drop(sim.letters.list[0].id)
	check(_until(sim, func() -> bool: return boat.phase == Boat.Phase.VOYAGE), "until there is room again")
	# the board was filled meanwhile: the bag waits
	while sim.letters.list.size() < Letters.MOST:
		sim.letters._write(sim.letter_defs.values()[0])
	_until(sim, func() -> bool: return boat.phase == Boat.Phase.MOORED)
	for i: int in 60:
		sim.step()
	check(boat.mail == 1, "a letter without a place stays in the bag")
	sim.letters.drop(sim.letters.list[0].id)
	_until(sim, func() -> bool: return boat.mail == 0, 1)
	check(boat.mail == 0 and sim.letters.list.size() == Letters.MOST, "and gets it as soon as there is one")
	_told(sim)
	check(sim.logistics._quayside(SeaTrade.place_id(1)) == null, "porters bring it no goods")
	var before_speed := FleetSystem.SPEED * sim.ship_defs[&"caravel"].speed
	check(before_speed > FleetSystem.SPEED * 1.2, "it is faster than the others")


## Letters by the caravel ask for what lies in the stores.
func _told(sim: Simulation) -> void:
	var good := 0
	for i: int in 30:
		sim.letters.list.clear()
		sim.letters.past.assign([&"king_first"])
		var def := sim.letters._choose(true)
		good += 1 if def and sim.letters._plenty_for(def) else 0
	check(good == 30, "the captain has told what we have (%d of 30)" % good)


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	setup.starting_families = 6
	setup.starting_goods.merge({&"bread": 9000, &"wood": 200, &"planks": 200, &"stone": 200} as Dictionary[StringName, int], true)
	setup.free_building = true
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, defs.letters, {}, defs.ships)


func _shore(sim: Simulation) -> Vector2i:
	var shape := RegionShape.new(sim.world_seed, sim.region.size, sim.region.version)
	var x := roundi(shape.bay_x)
	var z := roundi(shape.coast_z(x)) - 6
	while not sim.region.is_water(x, z + 1):
		z += 1
	return Vector2i(x, z)


func _until(sim: Simulation, what: Callable, days := 5) -> bool:
	for i: int in days * DAY:
		if what.call():
			return true
		sim.step()
	return what.call()


func _same(sim: Simulation, when: String) -> void:
	var copy := _sim()
	copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	for i: int in 200:
		sim.step()
		copy.step()
	check(JSON.stringify(copy.fleet.to_dict()) == JSON.stringify(sim.fleet.to_dict()) \
			and JSON.stringify(copy.letters.to_dict()) == JSON.stringify(sim.letters.to_dict()), "saved and loaded %s" % when)
