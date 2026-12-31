extends "res://tests/test_base.gd"
## A second settlement: families go on board with goods, sail to a place that was found and settle there; both settlements
## live at the same time, know the same world, and all of it survives a save.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_same_world()
	_found()


func _same_world() -> void:
	for world: int in [77, 1234]:
		var home := WideLand.new(world, 128, 5, 0)
		for site: int in [-1, 1, 2]:
			var colony := WideLand.new(world, 128, 5, site, 0)
			var away := colony.site_at(0) - home.site_at(0)
			check(((home.rect.position + away - colony.rect.position) / WideLand.CELL).is_equal_approx(((home.rect.position + away - colony.rect.position) / WideLand.CELL).round()), "the same squares of mist (%d)" % site)
			var known: Dictionary[String, Vector2] = {}
			for s: WideLand.Sight in home.sights():
				known[s.id] = s.at + away
			var both := 0
			var wrong := 0
			for s: WideLand.Sight in colony.sights():
				if known.has(s.id):
					both += 1
					wrong += 1 if known[s.id].distance_to(s.at) > 1.5 else 0
			check(wrong == 0 and (both > 3 or site == 2), "the same things in the same places from site %d (%d, %d wrong)" % [site, both, wrong])
			check(not colony.sights().any(func(s: WideLand.Sight) -> bool: return s.kind == &"site" and s.site in [0, site]), "nobody finds a home that is taken")
			if absi(site) == 1:
				var off := 0.0
				for i: int in 80:
					var at := Vector2(site * 600.0 + i * 11 * site, 100.0 - (i * 37) % 700)
					home.look(at)
					var there := home.inland
					colony.look(at + away)
					off = maxf(off, absf(colony.inland - there))
				check(off < 1.0, "the same coast (%.1f m)" % off)


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.region_size = 128
	setup.starting_families = 7
	setup.starting_children = 8
	setup.starting_goods.merge({&"bread": 9000, &"wood": 400, &"planks": 300, &"stone": 300} as Dictionary[StringName, int], true)
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, defs.letters, defs.privileges, defs.ships, defs.merchants, defs.commissions)


func _until(realm: Realm, what: Callable, days := 5) -> bool:
	for i: int in days * DAY:
		if what.call():
			return true
		realm.step()
	return what.call()


func _found() -> void:
	var sim := _sim()
	var realm := Realm.new(sim)
	realm.beside = false
	var ex := sim.explorers
	sim.harbour.next_tick = 1 << 40
	var shape := RegionShape.of(sim.region)
	var at := Vector2i(roundi(shape.bay_x), roundi(shape.coast_z(roundi(shape.bay_x))) - 6)
	while not sim.region.is_water(at.x, at.y + 1):
		at.y += 1
	var boat := Boat.new()
	boat.id = 1
	boat.kind = &"cog"
	boat.name = "Pękata Berta"
	boat.phase = Boat.Phase.AWAY
	boat.add_key(0.0, Vector2(at.x, sim.region.size + SeaVoyage.HORIZON), 180.0)
	for dx: int in [0, -6, 6, -12, 12, -18, 18, -24, 24]:
		if sim.fleet.has_pier(boat):
			break
		var plan := sim.roads.plan(Vector2i(at.x + dx, at.y), Vector2i(at.x + dx + 2, mini(at.y + 26, sim.region.size - 2)), RoadSystem.Kind.PIER_LOW)
		if plan.problem == RoadSystem.Problem.NONE:
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.PIER_LOW)
	sim.fleet.boats[1] = boat
	sim.fleet._next_id = 2
	check(_until(realm, func() -> bool: return boat.phase == Boat.Phase.MOORED), "the cog lies at the pier")
	sim.privileges.grant(&"ship_plan")
	# somebody has found the place
	var sight: WideLand.Sight = null
	for s: WideLand.Sight in ex.land().sights():
		if s.kind == &"site" and s.site == sim.region.site + 1:
			sight = s
	ex.reveal(sight.at, 200.0)
	ex._find(Expedition.new(), sight)
	ex.rename(sight.id, "Mewi Brzeg")
	check(ex.settle_trouble(1, sight.id, 1) != "" and ex.settle_trouble(1, sight.id, 6) != "", "not alone, and not everybody")
	check(ex.settle_trouble(1, sight.id, 3) == "", "three families can go (%s)" % ex.settle_trouble(1, sight.id, 3))
	var wood := sim.stockpile.amount(&"wood")
	var people := sim.population.count()
	sim.submit(SettleCommand.new(1, sight.id, 3))
	realm.step()
	var e := ex.of_ship(1)
	check(e != null and e.families.size() == 3 and ex.settle_trouble(1, sight.id, 3) != "", "the ship is to go")
	var going := 0
	for id: int in e.families:
		going += sim.population.households[id].size()
	check(_until(realm, func() -> bool: return e.stage == Expedition.Stage.BOARD, 3), "porters fill the hold")
	check(sim.stockpile.amount(&"wood") <= wood - 40 and boat.cargo[&"wood"] == 40 and boat.cargo[&"planks"] == 25, "with what a settlement begins with (%s)" % boat.cargo)
	check(_until(realm, func() -> bool: return e.people.any(func(id: int) -> bool: return sim.population.citizens[id].walk != null), 1), "families walk to the pier")
	_same(realm, "going on board")
	check(_until(realm, func() -> bool: return e.stage == Expedition.Stage.LEAVE, 2), "and it sails")
	check(e.people.size() >= going and e.people.all(func(id: int) -> bool: return sim.population.citizens[id].act == Citizen.Act.AWAY), "with everybody on board")
	going = e.people.size()
	_same(realm, "sailing")
	var there := sim.population.count()
	check(_until(realm, func() -> bool: return realm.all.size() == 2, 5), "a new settlement is founded")
	check(e.stage == Expedition.Stage.BACK and boat.cargo.is_empty(), "the ship goes home empty")
	var colony := realm.all[1]
	check(colony.setup.settlement_name == "Mewi Brzeg" and colony.region.site == sight.site and colony.tick == sim.tick, "on the right place, at the same time")
	check(colony.population.count() == going and sim.population.count() == there - going and there >= people, "nobody is lost on the way (%d)" % going)
	check(colony.stockpile.amount(&"wood") == 40 and colony.food.stock() >= 28, "the goods are there (%d food)" % colony.food.stock())
	for c: Citizen in colony.population.citizens.values():
		var h: Household = colony.population.households[c.household_id]
		check(c.id in h.members() and (c.mother_id == 0 or c.mother_id in colony.population.citizens), "families stay families")
	check(colony.chronicle.entries.size() > 0 and colony.privileges.granted == sim.privileges.granted, "with the rights of the old one")
	check(colony.explorers.neighbours.has(sim.region.site) and ex.neighbours.has(sight.site), "they know of each other")
	check(colony.explorers.is_known(colony.explorers.land().site_at(sim.region.site)), "and the way home")
	_same(realm, "with two settlements")
	check(_until(realm, func() -> bool: return colony.population.citizens.values().all(func(c: Citizen) -> bool: return not c.bundle), 1), "they carry their bundles to the camp")
	check(_until(realm, func() -> bool: return ex.parties.is_empty(), 5), "the ship comes home")
	# it goes on by itself
	for i: int in 2 * DAY:
		realm.step()
	check(colony.tick == sim.tick and colony.population.count() >= going, "both live on")
	var t := Time.get_ticks_usec()
	for i: int in 500:
		colony.step()
	print("  %.2f ms for a tick of %d people" % [(Time.get_ticks_usec() - t) / 500000.0, colony.population.count()])
	for i: int in 500:
		sim.step()
	# what one finds, the other knows after a visit
	realm.enter(colony)
	var cell := Vector2(700, -700)
	colony.explorers.reveal(cell, 150.0)
	realm.enter(sim)
	var here := cell + ex.land().site_at(colony.region.site) - colony.explorers.land().site_at(colony.region.site)
	check(realm.active == sim and ex.is_known(here), "news travel with the player")
	var before := ex.seen.duplicate()
	for i: int in 3:
		realm.enter(colony)
		realm.enter(sim)
	check(ex.seen == before, "going to and fro lifts no more mist")
	# called back with everything
	ex.neighbours.clear()
	realm.all.erase(colony)
	sim.stockpile.add_all({&"wood": 100, &"planks": 100, &"stone": 50} as Dictionary[StringName, int])
	_until(realm, func() -> bool: return boat.phase == Boat.Phase.MOORED and boat.cargo.is_empty(), 4)
	var n := sim.population.count()
	check(ex.settle_trouble(1, sight.id, 2) == "", "others can go (%s)" % ex.settle_trouble(1, sight.id, 2))
	ex.settle(1, sight.id, 2)
	e = ex.of_ship(1)
	check(_until(realm, func() -> bool: return e.stage == Expedition.Stage.OUT, 4), "others sail")
	sim.submit(ExploreCommand.new(0, Vector2.ZERO, e.id))
	check(_until(realm, func() -> bool: return ex.parties.is_empty(), 4), "and are called back")
	check(sim.population.count() >= n and boat.cargo.get(&"wood", 0) == 40, "with everything they took")
	for i: int in 2 * DAY:
		realm.step()
	check(sim.population.citizens.values().all(func(c: Citizen) -> bool: return c.act != Citizen.Act.AWAY and not c.bundle), "and live as before")


## Both settlements from their saves go on exactly alike.
func _same(realm: Realm, when: String) -> void:
	var text := JSON.stringify({"sim": realm.active.to_dict(), "realm": realm.to_dict()})
	var twins: Array[Realm] = [_load(text), null]
	twins[1] = _load(_text(twins[0]))
	check(twins[0].all.size() == realm.all.size() and twins[0].active.region.site == realm.active.region.site, "all settlements are saved %s" % when)
	for i: int in 200:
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
