extends "res://tests/test_base.gd"
## Exploring: the country around is the same one its neighbours would find, two people and ships really go there with food
## from the stores, the mist lifts where they pass, what they find gets names and comes home, and all of it survives a save.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_land()
	_on_foot()
	_by_sea()


func _land() -> void:
	var seams := 0.0
	var where := ""
	for world: int in [1234, 77, 4242]:
		var land := WideLand.new(world, 256, 5, 0)
		var t := Time.get_ticks_msec()
		var sights := land.sights()
		print("  sights of %d: %d ms, %d: %s" % [world, Time.get_ticks_msec() - t, sights.size(), " ".join(sights.map(func(s: WideLand.Sight) -> String: return s.kind))])
		check(sights.size() >= 14, "there is enough to find")
		check(sights.all(func(s: WideLand.Sight) -> bool: return land.near_home(s.at) >= 40.0 and land.rect.has_point(s.at)), "all of it behind the mist")
		check(sights.any(func(s: WideLand.Sight) -> bool: return s.kind == &"site" and s.site == 1) and sights.any(func(s: WideLand.Sight) -> bool: return s.kind == &"site" and s.site == -1), "with places for settlements on both sides")
		# a neighbour sees the same land from the other side
		var other := WideLand.new(world, 128, 5, 1)
		var shift := land.site_at(1) - other.site_at(1)
		for i: int in 60:
			var at := other.rect.position + Vector2(1000 + i * 20, 2000 + (i * 137) % 1400)
			other.look(at)
			var there := other.inland
			land.look(at + shift)
			if absf(there - land.inland) > seams:
				seams = absf(there - land.inland)
				where = "%d %s" % [world, at]
	check(seams < 1.0, "the same coast from both settlements (%.1f m at %s)" % [seams, where])
	var a := WideLand.new(77, 256, 5, 0)
	var steps := 0.0
	for row: int in 40:
		var z := a._origin.y - 900.0 + row * 45.0
		a.look(Vector2(a._origin.x + 878.0, z))
		var before := a.inland
		for i: int in 60:
			a.look(Vector2(a._origin.x + 880.0 + i * 4.0, z))
			steps = maxf(steps, absf(a.inland - before) if absf(a.inland) < 60.0 else 0.0)
			before = a.inland
	check(steps < 18.0, "no step in the coast between two sites (%.1f)" % steps)


func _on_foot() -> void:
	var sim := _sim()
	var ex := sim.explorers
	check(ex.possible() and ex.trouble(0) == "", "people can go")
	check(ex.trouble(5) != "", "a ship nobody has cannot")
	var s := _nearest(sim, [&"ruin", &"oak"])
	var food := sim.food.stock()
	var gold := sim.stockpile.amount(Letters.GOLD) + sim.stockpile.amount(&"seedlings")
	var meals := ex.food_for(0, s.at)
	check(not ex.is_known(s.at), "nobody has seen that place")
	sim.submit(ExploreCommand.new(0, s.at))
	sim.step()
	var e := ex.scouts()
	check(e != null and e.food == meals and ex.trouble(0) != "", "one party at a time")
	check(_until(sim, func() -> bool: return e.stage == Expedition.Stage.PACK, 2), "two people meet at the store")
	check(e.people.size() == 2 and e.people.all(func(id: int) -> bool: return sim.population.citizens[id].act == Citizen.Act.SCOUT), "ready for the way")
	_same(sim, "packing")
	var stock := sim.food.stock()
	_until(sim, func() -> bool: return e.stage == Expedition.Stage.LEAVE, 1)
	check(stock - sim.food.stock() == meals and food >= stock, "they take their food from the store")
	check(_until(sim, func() -> bool: return e.stage == Expedition.Stage.OUT, 1), "and walk out of the region")
	check(e.people.all(func(id: int) -> bool: return not sim.population.citizens[id].outside()), "nobody sees them any more")
	_same(sim, "far away")
	var t := sim.tick
	check(_until(sim, func() -> bool: return e.stage == Expedition.Stage.BACK, 6), "they get there")
	var there := e.place()[0]
	print("  %d m, %.1f days there, at %.0f m of the place, guessed %d" % [e.length(), (sim.tick - t) / float(DAY), there.distance_to(s.at), ex.days(0, s.at)])
	check(ex.is_known(s.at) and ex.discovery(s.id) != null, "the mist is gone and the place found")
	check(ex.nameless() != null and ex.nameless().name != "", "it has a name to begin with")
	sim.submit(NamePlaceCommand.new(s.id, "  Wieża Kota  "))
	sim.step()
	check(ex.discovery(s.id).name == "Wieża Kota" and ex.discovery(s.id).named, "and gets one from the player")
	check(not e.finds.is_empty() and sim.stockpile.amount(Letters.GOLD) + sim.stockpile.amount(&"seedlings") == gold, "what they found is still in their bags")
	_same(sim, "on the way home")
	check(_until(sim, func() -> bool: return e.stage == Expedition.Stage.HOME, 5), "they come back")
	check(_until(sim, func() -> bool: return ex.parties.is_empty(), 1), "to the store")
	check(sim.stockpile.amount(Letters.GOLD) + sim.stockpile.amount(&"seedlings") > gold, "with something for everybody")
	for i: int in DAY:
		sim.step()
	check(e.people.all(func(id: int) -> bool: return sim.population.citizens[id].act not in [Citizen.Act.SCOUT, Citizen.Act.AWAY]), "and go on with their lives")
	# called back
	sim.submit(ExploreCommand.new(0, s.at + Vector2(200, 0)))
	sim.step()
	e = ex.scouts()
	_until(sim, func() -> bool: return e.stage == Expedition.Stage.OUT, 2)
	for i: int in 60:
		sim.step()
	sim.submit(ExploreCommand.new(0, Vector2.ZERO, e.id))
	sim.step()
	check(e.stage in [Expedition.Stage.BACK, Expedition.Stage.HOME], "the player can call them back")
	check(_until(sim, func() -> bool: return ex.parties.is_empty(), 2), "and they come")
	sim.stockpile.from_dict({})
	sim.submit(ExploreCommand.new(0, s.at))
	sim.step()
	check(ex.parties.is_empty(), "nobody goes without food")


func _by_sea() -> void:
	var sim := _sim()
	var ex := sim.explorers
	sim.harbour.next_tick = 1 << 40
	var at := _shore(sim)
	var guest := Boat.new()
	guest.kind = &"caravel"
	guest.add_key(0.0, Vector2(at.x, at.y + 20), 0.0)
	for dx: int in [0, -6, 6, -12, 12, -18, 18, -24, 24]:
		if sim.fleet.has_pier(guest):
			break
		var plan := sim.roads.plan(Vector2i(at.x + dx, at.y), Vector2i(at.x + dx + 2, mini(at.y + 22, sim.region.size - 2)), RoadSystem.Kind.PIER_LOW)
		if plan.problem == RoadSystem.Problem.NONE:
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.PIER_LOW)
	check(sim.fleet.has_pier(guest), "there is a pier")
	var boat := Boat.new()
	boat.id = 1
	boat.kind = &"caravel"
	boat.name = "Jaskółka"
	boat.phase = Boat.Phase.AWAY
	boat.add_key(0.0, Vector2(at.x, sim.region.size + SeaVoyage.HORIZON), 180.0)
	sim.fleet.boats[1] = boat
	sim.fleet._next_id = 2
	check(ex.fit(boat) and ex.trouble(1) != "", "not while it is away")
	var cutter := Boat.new()
	check(not ex.fit(cutter), "a cutter has fish to catch")
	check(_until(sim, func() -> bool: return boat.phase == Boat.Phase.MOORED), "it lies at the pier")
	var s := _nearest(sim, [&"wreck"])
	boat.mail = 0
	sim.submit(ExploreCommand.new(1, s.at))
	sim.step()
	var e := ex.of_ship(1)
	check(e != null and e.food > 0, "it is to go")
	check(_until(sim, func() -> bool: return ex.meals(boat) > 0, 1), "porters bring food")
	_same(sim, "loading")
	check(_until(sim, func() -> bool: return e.stage == Expedition.Stage.LEAVE, 2), "it sails")
	_same(sim, "sailing out")
	check(_until(sim, func() -> bool: return e.stage == Expedition.Stage.OUT, 1), "over the horizon")
	var dry := 0
	var land := ex.land()
	for i: int in range(1, floori(e.length()), 20):
		land.look(e.place(i)[0])
		dry += 1 if land.inland > -6.0 else 0
	check(dry == 0, "never over land (%d)" % dry)
	_same(sim, "at sea")
	check(_until(sim, func() -> bool: return e.stage == Expedition.Stage.BACK, 3), "it gets there")
	print("  %d m by sea, %.0f m from the wreck" % [e.length(), e.place()[0].distance_to(s.at)])
	check(ex.discovery(s.id) != null and e.finds.get(Letters.GOLD, 0) == 12, "and takes the chest of the wreck on board")
	check(_until(sim, func() -> bool: return ex.parties.is_empty(), 4), "it comes home")
	check(boat.cargo.get(Letters.GOLD, 0) == 12, "with the chest in the hold")
	check(_until(sim, func() -> bool: return sim.stockpile.amount(Letters.GOLD) >= 12, 1), "porters carry it to a store")
	check(_until(sim, func() -> bool: return boat.phase == Boat.Phase.VOYAGE, 3) or sim.letters.list.size() == Letters.MOST or sim.harbour.berth() == null, "then it is a mail ship again")


func _nearest(sim: Simulation, kinds: Array[StringName]) -> WideLand.Sight:
	var best: WideLand.Sight = null
	for s: WideLand.Sight in sim.explorers.land().sights():
		if s.kind in kinds and (best == null or s.at.distance_to(sim.region.heart) < best.at.distance_to(sim.region.heart)):
			best = s
	return best


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	setup.starting_families = 6
	setup.starting_goods.merge({&"bread": 9000, &"wood": 200, &"planks": 200, &"stone": 200} as Dictionary[StringName, int], true)
	setup.free_building = true
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, defs.letters, {}, defs.ships)


func _shore(sim: Simulation) -> Vector2i:
	var shape := RegionShape.of(sim.region)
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
	var text := JSON.stringify(sim.to_dict())
	var twins: Array[Simulation] = [_sim(), _sim()]
	twins[0].from_dict(JSON.parse_string(text))
	var again := JSON.stringify(twins[0].to_dict())
	twins[1].from_dict(JSON.parse_string(again))
	check(JSON.stringify(twins[0].explorers.to_dict()) == JSON.stringify(sim.explorers.to_dict()), "nothing is lost %s" % when)
	for i: int in 200:
		for twin: Simulation in twins:
			twin.step()
	check(JSON.stringify(twins[0].explorers.to_dict()) == JSON.stringify(twins[1].explorers.to_dict()) \
			and JSON.stringify(twins[0].population.to_dict()) == JSON.stringify(twins[1].population.to_dict()), "saved and loaded %s" % when)
