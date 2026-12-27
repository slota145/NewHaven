extends "res://tests/test_tavern.gd"
## The fish market: fish is carried in, one of each family comes with a basket, never a crowd, supper is eaten from what
## has really come home, the cook of a foreign ship pays, nothing gets lost and nobody is worse off without it.


func run() -> void:
	_market_rules()
	var sim := _sim()
	_pier(sim)
	var b := _market(sim)
	if b == null:
		return
	_morning(sim, b)
	_market_supper(sim)
	_broken_off(sim, b)
	_cook(sim, b)
	_old_game(sim)
	_no_fish(sim, b)
	_how_it_looks(sim, b)


func _market(sim: Simulation) -> Building:
	sim.stockpile.add_all({&"fish": 400, &"stone": 200} as Dictionary[StringName, int])
	sim.setup.free_building = true
	var home := sim.routine.home_cell(sim.population.citizens.values()[0])
	var size := sim.region.size
	var foot := Vector2i(roundi(size * 0.5), size - 40)
	for cell: int in sim.roads.kinds:
		if sim.roads.kinds[cell] == RoadSystem.Kind.PIER_LOW:
			@warning_ignore("integer_division")
			foot = Vector2i(cell % size, cell / size)
			break
	var b := _near(sim, &"fish_market", foot, home)
	if b:
		@warning_ignore("integer_division")
		_near(sim, &"storehouse", Vector2i(home % size, home / size), home)
	return b


func _near(sim: Simulation, id: StringName, to: Vector2i, home: int) -> Building:
	var def: BuildingDef = defs.buildings[id]
	var best := Vector2i(-1, -1)
	for dx: int in range(-70, 70, 2):
		for dz: int in range(-60, 10, 2):
			var at := to + Vector2i(dx, dz)
			if sim.buildings.check(id, at, 0) == BuildingSystem.Problem.NONE and (best.x < 0 or (at - to).length_squared() < (best - to).length_squared()):
				if sim.routine.dry_way(home, (at.y + def.door.y) * sim.region.size + at.x + def.door.x):
					best = at
	check(best.x >= 0, "there is room for %s" % id)
	if best.x < 0:
		return null
	var b: Building = sim.buildings.buildings[sim.buildings.place(id, best, 0)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	return b


func _market_rules() -> void:
	var def: BuildingDef = defs.buildings[&"fish_market"]
	check(def.market and def.on_quay and def.workers == 2, "it may stand on a quay, two sellers")
	check(def.gaps.size() >= 2, "it is no plain rectangle")
	check(FishMarket.AT_ONCE <= 4 and FishMarket.PLACES < FishMarket.AT_ONCE + 1, "never a crowd")
	check(FishMarket.FEEDS > 2, "fresh fish feeds better")


## Everything there is of fish, wherever it is.
func _fish(sim: Simulation) -> int:
	var n := _all(sim, &"fish") + sim.market.sold
	for b: Building in sim.buildings.buildings.values():
		n += b.input.get(&"fish", 0) + (b.output.get(&"fish", 0) if not sim.building_defs[b.def_id].store else 0)
	for c: Citizen in sim.population.citizens.values():
		n += c.errand_n if c.errand == &"fish" else 0
	for h: Household in sim.population.households.values():
		@warning_ignore("integer_division")
		n += h.larder / FishMarket.FEEDS
	return n


func _morning(sim: Simulation, b: Building) -> void:
	var market := sim.market
	check(_until(sim, func() -> bool: return b.input.get(&"fish", 0) >= 6, 3), "fish is carried in")
	check(b.input.get(&"fish", 0) <= FishMarket.KEEP, "not the whole store")
	check(_until(sim, func() -> bool: return not market.shoppers.is_empty(), 2), "somebody sets out with a basket")
	var copy := _new()
	copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	check(JSON.stringify(copy.market.to_dict()) == JSON.stringify(sim.market.to_dict()), "the market is saved")
	for i: int in 240:
		sim.step()
		copy.step()
	check(JSON.stringify(copy.market.to_dict()) == JSON.stringify(sim.market.to_dict()), "and goes on in the same way")
	var most := 0
	var places := true
	var carried := false
	var twice := false
	var before := market.given
	var last: Dictionary[int, int] = {}
	_until(sim, func() -> bool: return sim.calendar.minute_of_day(sim.tick) == 5 * 60, 2)
	var total := _fish(sim)
	for i: int in 13 * 60:
		sim.step()
		most = maxi(most, market.shoppers.size())
		var used := {}
		for id: int in market.shoppers:
			var place := market.shoppers[id].place
			places = places and (place < 0 or not used.has(place))
			used[place] = true
			var home: int = sim.population.citizens[id].household_id
			twice = twice or last.has(home) and last[home] != id
			last[home] = id
		for c: Citizen in sim.population.citizens.values():
			carried = carried or c.errand == &"fish" and c.errand_n > 0 and c.walk != null
	check(most >= 1 and most <= FishMarket.AT_ONCE, "a few at a time (%d)" % most)
	check(places, "each has a place at the stalls")
	check(carried and market.given > before, "they carry fish home (%d)" % (market.given - before))
	check(not twice, "one of a family is enough")
	check(_fish(sim) >= total, "no fish is lost (%d, %d)" % [total, _fish(sim)])
	check(sim.chronicle.entries.any(func(e: Dictionary) -> bool: return String(e["k"]) == "first_market"), "the first basket is remembered")


func _market_supper(sim: Simulation) -> void:
	var full := 0
	_until(sim, func() -> bool: return sim.calendar.minute_of_day(sim.tick) == defs.balance.meal_minute - 1, 1)
	var h: Household = null
	for o: Household in sim.population.households.values():
		if o.larder > 0:
			full += 1
			h = o
	check(full > 0, "families have fish at home (%d)" % full)
	if h == null:
		return
	var had := h.larder
	var need := sim.food.need_of(h)
	var stock := sim.food.stock()
	var all := sim.food.daily_need()
	sim.step()
	sim.step()
	check(h.larder == maxi(had - need, 0), "they eat it for supper (%d of %d)" % [need, had])
	check(stock - sim.food.stock() < all, "and the stores give less (%d instead of %d)" % [stock - sim.food.stock(), ceili(all)])
	check(h.hungry_days == 0, "nobody is hungry")


func _broken_off(sim: Simulation, b: Building) -> void:
	var market := sim.market
	_until(sim, func() -> bool: return market.shoppers.values().any(func(s: FishMarket.Shopper) -> bool: return s.place >= 0), 2)
	b.paused = true
	var before := _fish(sim)
	for i: int in 90:
		sim.step()
	check(market.shoppers.is_empty(), "nobody waits at a closed market")
	check(_fish(sim) >= before, "and nothing is lost")
	b.paused = false


func _cook(sim: Simulation, b: Building) -> void:
	var market := sim.market
	var guests := sim.fleet.guests
	sim.stockpile.add_all({&"fish": 300, &"bread": 900} as Dictionary[StringName, int])
	check(_until(sim, func() -> bool: return not market.cooks.is_empty(), 12), "the cook of a merchant comes")
	if market.cooks.is_empty():
		return
	var copy := _new()
	copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())))
	check(JSON.stringify(copy.market.to_dict()) == JSON.stringify(market.to_dict()), "also with a cook")
	var ship := market.cooks[0].ship
	check(_until(sim, func() -> bool: return market.earned > 0, 1), "and pays in gold (%d)" % market.earned)
	var left := false
	for i: int in 3 * GameCalendar.MINUTES_PER_DAY:
		sim.step()
		var boat: Boat = sim.fleet.boats.get(ship)
		left = left or market.cooks.any(func(c: FishMarket.Cook) -> bool: return c.ship == ship) and (boat == null or boat.phase == Boat.Phase.VOYAGE)
		if boat == null and ship > 0:
			break
	check(not left, "no ship sails without its cook")
	check(_until(sim, func() -> bool: return b.output.get(Letters.GOLD, 0) == 0, 2), "a porter takes the gold away")


func _old_game(sim: Simulation) -> void:
	var d: Dictionary = JSON.parse_string(JSON.stringify(sim.to_dict()))
	d.erase("market")
	var copy := _new()
	copy.from_dict(d)
	for i: int in 400:
		copy.step()
	check(copy.market.shoppers.size() <= FishMarket.AT_ONCE, "an older game goes on")


func _no_fish(sim: Simulation, b: Building) -> void:
	sim.stockpile.add(&"fish", -sim.stockpile.amount(&"fish"))
	b.input[&"fish"] = 0
	for id: int in sim.market.shoppers.keys():
		sim.market._forget(sim.population.citizens[id])
	var ok := true
	for i: int in GameCalendar.MINUTES_PER_DAY:
		sim.step()
		if sim.stockpile.amount(&"fish") > 0:
			sim.stockpile.add(&"fish", -sim.stockpile.amount(&"fish"))
		b.input[&"fish"] = 0
		ok = ok and sim.market.shoppers.is_empty()
	check(ok, "nobody goes there for nothing")
	check(sim.food.hungry_families() == 0, "and everybody eats from the stores as before")


func _how_it_looks(sim: Simulation, b: Building) -> void:
	var def: BuildingDef = defs.buildings[&"fish_market"]
	var near := FishMarketModels.finished(b, true)
	var far := FishMarketModels.finished(b, false)
	@warning_ignore("integer_division")
	var most := near.surface_get_array_index_len(0) / 3
	@warning_ignore("integer_division")
	var few := far.surface_get_array_index_len(0) / 3
	check(most < 9000 and few * 3 < most, "simple from far away (%d, %d triangles)" % [most, few])
	var box := near.get_aabb()
	check(box.position.x > -7.1 and box.end.x < 7.1 and box.position.z > -5.6 and box.end.z < 5.6, "on its plot %s" % box)
	var used := {}
	var over := true
	for i: int in FishMarketModels.slots():
		var at := FishMarketModels.slot(i).origin
		used[at.snapped(Vector3.ONE * 0.05)] = true
		var c := FishMarketModels.counter(FishMarketModels.counter_of(i)).affine_inverse() * at
		over = over and absf(c.x) < FishMarketModels.LONG[FishMarketModels.counter_of(i)] * 0.5 and absf(c.z) < FishMarketModels.DEEP * 0.5
	check(used.size() == FishMarketModels.slots() and used.size() == FishMarket.KEEP and over, "a place on the counters for every fish")
	var free := true
	for place: int in FishMarket.PLACES + 1:
		var s := MarketWork.buyer(place)
		var cell := Vector2i(floori(s.x + 7.0), floori(s.z + 5.5))
		for gap: Rect2i in def.gaps:
			free = free and not gap.has_point(cell)
		for i: int in 2:
			free = free and absf((FishMarketModels.counter(i).affine_inverse() * Vector3(s.x, 0, s.z)).z) > 0.6
	check(free, "buyers stand before the counters and on the plot")
	var gull := MarketGull.new(Vector3(0, 3, 0), Vector3(20, 14, 0), 3)
	var stole := false
	var eats := false
	var fish: Dictionary[int, Vector3] = {4: Vector3(2, 1, 1)}
	for i: int in 2400:
		gull.live(0.05, fish, false)
		stole = stole or gull.does == MarketGull.Does.GRAB and gull.slot == 4 and gull.at.distance_to(fish[4]) < 0.5
		eats = eats or gull.does == MarketGull.Does.EAT
	check(stole and eats, "a gull takes a fish and eats it")
	for i: int in 800:
		gull.live(0.05, fish, true)
	check(not gull.seen(), "at night it is gone")
	var before: int = b.input.get(&"fish", 0)
	check(MarketWork.shown(sim, b) <= before, "no more fish is shown than there is")
	FishMarketModels._kept.clear()
