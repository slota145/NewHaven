extends "res://tests/test_base.gd"
## Merchants from far away: when they come, what they offer, how porters carry goods both ways, that nothing gets lost and
## a refusal costs nothing, and what families do with what they bring.


func run() -> void:
	_defs()
	var sim := _sim()
	_nobody_without_pier(sim)
	_pier(sim)
	_visit(sim)
	_refused(sim)
	_reserve(sim)
	_ours_first(sim)
	_comforts()
	_spices()
	_looks()


func _defs() -> void:
	check(defs.merchants.size() >= 4, "there are several merchants")
	var given: Dictionary[StringName, bool] = {}
	for id: StringName in defs.merchants:
		var m: MerchantDef = defs.merchants[id]
		check(m.gives not in m.wants, "%s does not swap a thing for itself" % id)
		check(m.greeting.length() < 135 and m.farewell != "", "%s has something to say" % id)
		check(not given.has(m.gives), "%s brings something of their own" % id)
		given[m.gives] = true
		var ship: ShipDef = defs.ships[m.ship]
		check(ship.foreign and not ship.trades and not ship.mails and not ship.fishes, "%s has a ship nobody builds here" % id)
	for good: StringName in given:
		check(good == Letters.GOLD or defs.balance.trade_values.has(good), "%s is worth something" % good)
		if good != Letters.GOLD:
			check(GuestPanel.USES.has(good), "the player learns what %s is for" % good)
			check(defs.letters.values().any(func(l: LetterDef) -> bool: return l.wants.has(good)), "somebody asks for %s in a letter" % good)


func _new() -> Simulation:
	var setup: GameSetup = defs.setup(&"peaceful")
	setup.world_seed = 1234
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, {}, {}, defs.ships, defs.merchants, defs.commissions)


func _sim() -> Simulation:
	var sim := _new()
	sim.stockpile.add_all({&"wood": 900, &"planks": 900, &"bread": 900, &"cheese": 120, &"fish": 120, &"carrots": 120, &"stone": 300} as Dictionary[StringName, int])
	return sim


func _nobody_without_pier(sim: Simulation) -> void:
	for i: int in 2 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
	check(sim.fleet.guests.merchant == &"" and sim.fleet.boats.is_empty(), "nobody comes where there is no pier")


func _pier(sim: Simulation, wide := 3) -> void:
	for dx: int in range(-60, 60, 4):
		var x := roundi(sim.region.size * 0.5) + dx
		var z := sim.region.size - 1
		while z > 0 and (not sim.region.in_bounds(x, z) or sim.region.is_water(x, z)):
			z -= 1
		var plan := sim.roads.plan(Vector2i(x, z), Vector2i(x + wide - 1, mini(z + 24, sim.region.size - 2)), RoadSystem.Kind.PIER_LOW)
		if plan.problem == RoadSystem.Problem.NONE and plan.to.y - z > 18:
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.PIER_LOW)
			return
	check(false, "a pier is built")


func _until(sim: Simulation, done: Callable, days: int) -> bool:
	for i: int in days * GameCalendar.MINUTES_PER_DAY:
		if done.call():
			return true
		sim.step()
	return done.call()


func _all(sim: Simulation, good: StringName) -> int:
	return sim.stockpile.amount(good) + sim.logistics.carried().get(good, 0)


func _same(sim: Simulation, what: String, ticks := 250) -> void:
	var copy := _new()
	copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	for i: int in ticks:
		sim.step()
		copy.step()
	check(JSON.stringify(copy.fleet.to_dict()) == JSON.stringify(sim.fleet.to_dict()), "saved and loaded %s" % what)


func _visit(sim: Simulation) -> void:
	var guests := sim.fleet.guests
	check(_until(sim, func() -> bool: return guests.merchant != &"", 4), "somebody comes once there is a pier")
	var boat := guests.boat()
	if boat == null:
		return
	check(boat.pose(sim.tick).y > sim.region.size + 100, "from the horizon")
	check(sim.fleet.trade.ships().is_empty() and sim.fleet.mail.ships().is_empty(), "it is not one of ours")
	check(not guests.offers.is_empty() and guests.offers.size() <= SeaGuests.OFFERS, "with a few offers (%d)" % guests.offers.size())
	var m := guests.def()
	for o: SeaGuests.Offer in guests.offers:
		check(o.give in m.wants and o.n >= 1 and o.m >= 1, "%d %s for %d %s" % [o.n, o.give, o.m, o.get_good])
		var values: Dictionary[StringName, int] = defs.balance.trade_values
		check(o.m * values[o.get_good] <= o.n * values[o.give] * m.rate * SeaGuests.BARGAIN + 0.01, "for a sensible price")
	_same(sim, "while it sails in", 60)
	check(_until(sim, func() -> bool: return guests.moored(), 1), "it moors")
	check(guests.foot() >= 0, "where porters can reach it")
	var before: Dictionary[StringName, int] = {}
	for o: SeaGuests.Offer in guests.offers:
		before[o.give] = _all(sim, o.give)
		before[o.get_good] = _all(sim, o.get_good)
	for i: int in 200:
		sim.step()
	check(guests.offers.all(func(o: SeaGuests.Offer) -> bool: return o.loaded == 0), "nothing is taken without asking")
	var first := guests.offers[0]
	sim.submit(GuestCommand.new(SeaGuests.What.TAKE, 0))
	check(_until(sim, func() -> bool: return first.loaded > 0, 1), "porters bring what was agreed")
	_same(sim, "in the middle of loading")
	check(_until(sim, func() -> bool: return first.done() and not guests.owes() and sim.logistics.carried().is_empty(), 1), "all of it, and theirs comes ashore")
	check(first.loaded == first.n, "not more than agreed (%d of %d)" % [first.loaded, first.n])
	var got := _all(sim, first.get_good) - before[first.get_good]
	# a supper may have taken a pinch of it already
	check(got <= first.m and got >= first.m - 2, "%d %s are in the store" % [first.m, first.get_good])
	check(first.give == &"bread" or first.give in sim.balance.foods or _all(sim, first.give) == before[first.give] - first.n, "for ours")
	var gone := boat.id
	check(_until(sim, func() -> bool: return guests.merchant == &"", 3), "then it sails away")
	check(not sim.fleet.boats.has(gone) and sim.fleet.occupied.is_empty(), "and leaves its place free")
	check(guests.next_tick >= sim.tick + SeaGuests.GAP * GameCalendar.MINUTES_PER_DAY, "for some days")


func _refused(sim: Simulation) -> void:
	var guests := sim.fleet.guests
	var last := guests._past.back() as StringName
	check(_until(sim, func() -> bool: return guests.moored(), 9), "the next one comes")
	check(guests.merchant != last, "somebody else")
	var gold := _all(sim, Letters.GOLD)
	sim.submit(GuestCommand.new(SeaGuests.What.FAREWELL))
	check(_until(sim, func() -> bool: return guests.boat() == null or guests.boat().phase == Boat.Phase.VOYAGE, 1), "one word and it sails on")
	check(_all(sim, Letters.GOLD) == gold and guests.offers.all(func(o: SeaGuests.Offer) -> bool: return o.loaded == 0), "and it has cost nothing")
	_until(sim, func() -> bool: return guests.merchant == &"", 1)


## Food for the next days stays, whatever was agreed.
func _reserve(sim: Simulation) -> void:
	var guests := sim.fleet.guests
	check(_until(sim, func() -> bool: return guests.moored(), 9), "a third one comes")
	for i: int in guests.offers.size():
		sim.submit(GuestCommand.new(SeaGuests.What.TAKE, i))
	for good: StringName in sim.balance.foods:
		sim.stockpile.add(good, -sim.stockpile.amount(good))
	sim.stockpile.add(guests.offers[0].give, 5)
	for i: int in 300:
		sim.step()
	check(guests.offers[0].loaded == 0 or guests.offers[0].give not in sim.balance.foods, "hungry people come before merchants")
	sim.stockpile.add_all({&"bread": 900, &"cheese": 120, &"fish": 120, &"carrots": 120} as Dictionary[StringName, int])
	_until(sim, func() -> bool: return guests.merchant == &"", 4)
	check(guests.merchant == &"", "and it does not wait for ever")


## The last free place is for our own ship that will come home.
func _ours_first(sim: Simulation) -> void:
	var guest := Boat.new()
	guest.kind = &"guest_spice"
	guest.add_key(sim.tick, Vector2(sim.region.size * 0.5, sim.region.size - 1), 180.0)
	var places := sim.fleet.free_piers(guest, 9)
	check(places >= 1 and places <= 4, "the pier has room for some ships (%d)" % places)
	for i: int in places:
		var ours := Boat.new()
		ours.id = 900 + i
		ours.kind = &"cog"
		ours.phase = Boat.Phase.AWAY
		ours.back_tick = 1 << 40
		ours.add_key(sim.tick, Vector2(20, sim.region.size + 170), 180.0)
		sim.fleet.boats[ours.id] = ours
	check(sim.fleet.appear(&"guest_spice", "Wonny Wiatr") == null, "nobody takes the places of our ships")
	for i: int in places:
		sim.fleet.boats.erase(900 + i)


func _comforts() -> void:
	var sim := _sim()
	var at := sim.logistics.store_near(sim.routine.camp())
	@warning_ignore("integer_division")
	var o := Vector2i(at % sim.region.size, at / sim.region.size)
	var house: Building = null
	for r: int in range(6, 40, 3):
		for k: int in 12:
			var p := o + Vector2i(Vector2(r, 0).rotated(k * TAU / 12))
			if house == null and sim.region.in_bounds(p.x, p.y):
				house = sim.buildings.buildings.get(sim.buildings.place(&"house_small", p, 0))
	check(house != null, "a house is built")
	if house == null:
		return
	sim.scheduler.cancel(house.finish_event)
	sim.buildings._on_finished({"data": {"id": house.id}})
	sim.stockpile.add_all({&"glass": 5, &"seedlings": 3} as Dictionary[StringName, int])
	check(_until(sim, func() -> bool: return sim.comforts.glazed.has(house.id), 3), "a family fetches glass for its windows")
	check(_all(sim, &"glass") == 3, "two panes of it")
	check(_until(sim, func() -> bool: return sim.gardens.plots.has(house.id), 4), "it has a garden")
	var on_way := _until(sim, func() -> bool: return sim.population.citizens.values().any(func(c: Citizen) -> bool: return c.errand == &"seedlings" and c.errand_n > 0), 3)
	check(on_way, "somebody carries a young tree home")
	var copy := _new()
	copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	for i: int in 200:
		copy.step()
		sim.step()
	check(copy.comforts.to_dict() == sim.comforts.to_dict() and copy.comforts.trees.has(house.id), "also after loading, and plants it")
	check(sim.stockpile.amount(&"seedlings") == 2, "one is enough")
	check(sim.comforts.grown(house.id) < 0.2 and not sim.comforts.ripe(house.id), "it has to grow")
	check(_until(sim, func() -> bool: return sim.comforts.ripe(house.id), 40), "in autumn it bears")
	var apples := sim.stockpile.amount(&"apples")
	var most := 0
	for i: int in 2 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
		most = maxi(most, sim.stockpile.amount(&"apples"))
	check(most == apples + HomeComforts.APPLES, "and the family brings the apples to the store (%d)" % most)
	check(not sim.comforts.ripe(house.id), "once a year")
	sim.buildings.demolish(house.id)
	for i: int in 61:
		sim.step()
	check(sim.comforts.glazed.is_empty() and sim.comforts.trees.is_empty(), "with the house all of it is gone")


func _spices() -> void:
	var sim := _sim()
	var plain := _supper(sim)
	sim.stockpile.add(&"spices", 3)
	var tasty := _supper(sim)
	check(sim.stockpile.amount(&"spices") == 2 and sim.food.seasoned, "one pinch for a small supper")
	check(tasty < plain and tasty > 0, "and it goes further (%d instead of %d)" % [tasty, plain])


func _supper(sim: Simulation) -> int:
	sim.food.leftover = 0
	var before := sim.food.stock()
	sim.food._meal()
	return before - sim.food.stock()


## Every merchant has their own flag, colours and crew; glass and trees can be seen.
func _looks() -> void:
	var flags: Array[Array] = []
	for id: StringName in defs.merchants:
		var ship: StringName = defs.merchants[id].ship
		var style := GuestStyle.of(ship)
		check(style != null and style.pattern.size() == GuestStyle.FLAG.y, "%s has a flag" % id)
		check(style.pattern.all(func(row: String) -> bool: return row.length() == GuestStyle.FLAG.x), "without holes")
		check(style.pattern not in flags, "that nobody else has")
		flags.append(style.pattern)
		var look := ShipLook.of(ship)
		var faces := 0
		for mesh: ArrayMesh in look.ready_parts():
			@warning_ignore("integer_division")
			faces += mesh.get_faces().size() / 3
		check(faces > 2000 and faces < 30000, "%s is not too heavy (%d)" % [ship, faces])
		check(PersonMeshes.has_hat(ship), "its crew has its own clothes")
		var rig := look.rig()
		root.add_child(rig)
		rig.setup(StandardMaterial3D.new(), 0.0)
		rig.pose(1.0, 0.2)
		rig.free()
	check(GuestStyle.of(&"cog") == null, "ours stay ours")
	var def: BuildingDef = defs.buildings[&"house_small"]
	var b := Building.new()
	b.id = 5
	b.def_id = def.id
	HouseModels.glazed = {} as Dictionary[int, bool]
	var plain := HouseModels.finished(def, b, true)
	HouseModels.glazed = {5: true} as Dictionary[int, bool]
	check(HouseModels.finished(def, b, true) != plain, "coloured glass can be seen")
	HouseModels.glazed = {} as Dictionary[int, bool]
	for grown: int in 3:
		for season: int in 4:
			var tree := GardenPlot.model(StringName("plot_tree_%d_%d_%d" % [grown, season, int(season == 2 and grown == 2)]))
			check(tree.get_faces().size() / 3 < 6000, "a tree of %d in season %d (%d)" % [grown, season, tree.get_faces().size() / 3])
