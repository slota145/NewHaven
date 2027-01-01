extends "res://tests/test_base.gd"
## Our own merchant ship: ordering a cog, porters who carry the surplus on board, the voyage, gold that comes ashore, and
## saves in the middle of it all.


func run() -> void:
	_defs()
	var sim := _sim()
	var yard := _yard(sim)
	_building(sim, yard)
	_pier(sim, yard)
	var boat := _launch(sim, yard)
	_prices(sim)
	_voyage(sim, boat)
	_taken_off(sim, boat)
	_no_fishing(sim, boat)


func _defs() -> void:
	for id: StringName in defs.ships:
		var d: ShipDef = defs.ships[id]
		check(int(d.fishes) + int(d.trades) + int(d.mails) + int(d.foreign) + int(d.bow_gun) + int(d.rod) == 1 and d.half_width < (5.0 if d.big else 3.0) and (d.hold > 0 or d.mails or d.foreign or d.bow_gun or d.rod), "%s has one trade and fits its mooring" % id)
		for name: String in d.names:
			check(name.length() <= ShipOrder.LONGEST_NAME, "the name %s fits" % name)
	check(defs.ships[&"cutter"].stage_cost == defs.buildings[&"shipyard"].recipe_inputs, "a cutter costs what it did")


func _new() -> Simulation:
	var setup: GameSetup = defs.setup(&"peaceful")
	setup.world_seed = 1234
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names, {}, {}, defs.ships)


func _sim() -> Simulation:
	var sim := _new()
	sim.stockpile.add_all({&"wood": 900, &"planks": 900, &"bread": 900, &"stone": 300} as Dictionary[StringName, int])
	return sim


func _yard(sim: Simulation) -> Building:
	var s := ShoreFace.nearest(sim, sim.building_defs[&"shipyard"], Vector2i(roundi(sim.region.size * 0.5), sim.region.size - 40), 70)
	var b: Building = sim.buildings.buildings[sim.buildings.place(&"shipyard", Vector2i(s.x, s.y), s.z)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	return b


func _building(sim: Simulation, yard: Building) -> void:
	var def: BuildingDef = sim.building_defs[&"shipyard"]
	sim.submit(OrderShipCommand.new(yard.id, "Grosik", false, &"cog"))
	sim.step()
	check(yard.order != null and yard.order.kind == &"cog" and yard.order.name == "Grosik", "a cog is ordered")
	check(ProductionSystem.needs(yard, def) == defs.ships[&"cog"].stage_cost, "with its own price")
	var before := sim.stockpile.amount(&"planks")
	_until(sim, func() -> bool: return yard.order.stage >= 1, 3)
	check(yard.order.stage >= 1, "shipwrights build it")
	var used: int = before - sim.stockpile.amount(&"planks") - yard.input.get(&"planks", 0) - sim.logistics.carried().get(&"planks", 0)
	check(used % 9 == 0 and used > 0, "from nine planks for each stage (%d)" % used)
	yard.input.clear()
	var saved := _again(sim)
	check((saved.buildings.buildings[yard.id] as Building).order.cost == yard.order.cost, "the order is saved")


func _pier(sim: Simulation, b: Building) -> void:
	for dx: int in [-24, -30, 28, 34, 40]:
		var x := b.origin.x + dx
		var z := sim.region.size - 1
		while z > 0 and (not sim.region.in_bounds(x, z) or sim.region.is_water(x, z)):
			z -= 1
		var plan := sim.roads.plan(Vector2i(x, z), Vector2i(x + 2, mini(z + 22, sim.region.size - 2)), RoadSystem.Kind.PIER_LOW)
		if plan.problem == RoadSystem.Problem.NONE:
			sim.roads.build(plan.from, plan.to, RoadSystem.Kind.PIER_LOW)
			return
	check(false, "a pier is built")


func _launch(sim: Simulation, yard: Building) -> Boat:
	yard.order.stage = ShipOrder.STAGES
	yard.cycle_active = false
	_until(sim, func() -> bool: return not sim.fleet.boats.is_empty() and sim.fleet.boats[1].phase == Boat.Phase.MOORED, 3)
	var boat: Boat = sim.fleet.boats[1]
	check(boat.kind == &"cog" and boat.out != Vector2i.ZERO, "it lies at the pier")
	check(sim.fleet.trade.foot(boat) >= 0, "and porters can reach it")
	return boat


func _prices(sim: Simulation) -> void:
	var trade := sim.fleet.trade
	check(trade.wanted().size() == 3, "three goods are in fashion")
	for good: StringName in sim.balance.trade_values:
		if good == Letters.GOLD:
			continue
		var worth: float = sim.balance.trade_values[good] / float(sim.balance.trade_values[Letters.GOLD])
		check(trade.price(good) > 0.0 and trade.price(good) < worth, "nobody gets rich by carrying %s to and fro" % good)
	for group: Array in SeaTrade.FASHIONS:
		for good: StringName in group:
			check(trade.sellable(good), "%s can be sold" % good)
	check(not trade.sellable(Letters.GOLD), "gold is not for sale")


func _until(sim: Simulation, done: Callable, days: int) -> bool:
	for i: int in days * GameCalendar.MINUTES_PER_DAY:
		if done.call():
			return true
		sim.step()
	return done.call()


func _all(sim: Simulation, boat: Boat, good: StringName) -> int:
	return sim.stockpile.amount(good) + sim.logistics.carried().get(good, 0) + boat.cargo.get(good, 0)


func _again(sim: Simulation) -> Simulation:
	var copy := _new()
	copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	return copy


func _same(sim: Simulation, what: String) -> void:
	var copy := _again(sim)
	for i: int in 200:
		sim.step()
		copy.step()
	check(JSON.stringify(copy.fleet.to_dict()) == JSON.stringify(sim.fleet.to_dict()), "saved and loaded %s" % what)


func _voyage(sim: Simulation, boat: Boat) -> void:
	var trade := sim.fleet.trade
	for i: int in 600:
		sim.step()
	check(boat.cargo.is_empty(), "nothing is taken without asking")
	var stone := sim.stockpile.amount(&"stone")
	sim.submit(SetSaleCommand.new(&"stone", true, stone - 30))
	check(_until(sim, func() -> bool: return trade.loaded(boat) > 0, 2), "porters bring the first load")
	check(_all(sim, boat, &"stone") == stone, "nothing gets lost")
	_same(sim, "while it is being loaded")
	_until(sim, func() -> bool: return boat.phase == Boat.Phase.VOYAGE, 2)
	check(boat.phase == Boat.Phase.VOYAGE and trade.loaded(boat) == 30 and sim.stockpile.amount(&"stone") == stone - 30, "it sails with the surplus alone (%d)" % trade.loaded(boat))
	var earned := boat.earned
	check(earned == roundi(30 * trade.price(&"stone")), "for a known price (%d)" % earned)
	_same(sim, "on its way out")
	var land := 0
	while boat.phase == Boat.Phase.VOYAGE:
		var at := boat.pose(sim.tick)
		land += 0 if SeaChart.free_water(sim, Vector2i(Vector2(at.x, at.y).floor())) else 1
		sim.step()
	check(land == 0 and boat.phase == Boat.Phase.AWAY and boat.pose(sim.tick).y > sim.region.size + 150, "over the horizon")
	_same(sim, "while it is away")
	var from := sim.tick
	_until(sim, func() -> bool: return boat.phase != Boat.Phase.AWAY, 5)
	check(sim.tick - from < 3 * GameCalendar.MINUTES_PER_DAY and boat.phase == Boat.Phase.SAIL, "it comes back in time")
	_same(sim, "on its way home")
	_until(sim, func() -> bool: return boat.phase == Boat.Phase.MOORED, 1)
	check(boat.cargo.get(Letters.GOLD, 0) == earned and sim.stockpile.amount(Letters.GOLD) == 0, "gold is on board, not yet in the store")
	check(_until(sim, func() -> bool: return sim.stockpile.amount(Letters.GOLD) == earned, 2), "porters carry it ashore")
	check(boat.cargo.is_empty() and trade.income == earned and trade.voyages == 1, "and the hold is empty")


func _taken_off(sim: Simulation, boat: Boat) -> void:
	var planks := _all(sim, boat, &"planks")
	sim.submit(SetSaleCommand.new(&"planks", true, 0))
	_until(sim, func() -> bool: return sim.fleet.trade.loaded(boat) > 10, 2)
	sim.submit(SetSaleCommand.new(&"planks", false))
	check(_until(sim, func() -> bool: return boat.cargo.is_empty() and sim.logistics.carried().get(&"planks", 0) == 0, 2), "no longer for sale: carried back")
	check(sim.stockpile.amount(&"planks") == planks, "all of it (%d of %d)" % [sim.stockpile.amount(&"planks"), planks])
	_until(sim, func() -> bool: return sim.calendar.minute_of_day(sim.tick) == 7 * 60, 1)
	sim.submit(SetSaleCommand.new(&"stone", true, sim.stockpile.amount(&"stone") - 6))
	_until(sim, func() -> bool: return sim.fleet.trade.loaded(boat) == 6, 1)
	for i: int in SeaTrade.WAIT + 60:
		sim.step()
	check(boat.phase == Boat.Phase.MOORED, "six stones are no cargo")
	_until(sim, func() -> bool: return sim.calendar.minute_of_day(sim.tick) == 7 * 60, 1)
	sim.submit(SendShipCommand.new(boat.id))
	for i: int in 30:
		sim.step()
	check(boat.phase == Boat.Phase.VOYAGE and boat.earned > 0, "unless the player says so")
	sim.submit(SetSaleCommand.new(&"planks", true, 0))
	_until(sim, func() -> bool: return boat.phase == Boat.Phase.MOORED and not boat.cargo.has(Letters.GOLD), 5)
	sim.submit(SetSaleCommand.new(&"wood", true, 0))
	_until(sim, func() -> bool: return boat.phase == Boat.Phase.VOYAGE, 3)
	check(sim.fleet.trade.loaded(boat) == 60, "a full hold is full (%d)" % sim.fleet.trade.loaded(boat))


func _no_fishing(sim: Simulation, boat: Boat) -> void:
	var at := Vector2i(boat.place.x, boat.place.y) / 100
	for r: int in range(8, 60, 3):
		for k: int in 16:
			var o := at + Vector2i(Vector2(r, 0).rotated(k * TAU / 16))
			var id := sim.buildings.place(&"net_house", o, 0)
			if id:
				sim.scheduler.cancel(sim.buildings.buildings[id].finish_event)
				sim.buildings._on_finished({"data": {"id": id}})
				for i: int in 60:
					sim.step()
				check(sim.fleet.fishing.boat_of(id) == null, "nobody casts nets from a merchant ship")
				return
	check(false, "a net house stands somewhere")
