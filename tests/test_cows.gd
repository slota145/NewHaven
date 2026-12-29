extends "res://tests/test_base.gd"
## Cows and their keeper: a large drawn pasture, the first ones by ship or left by somebody, milk twice a day all year,
## hay in winter, calves that grow slowly, meat and hides from the surplus only; and the dairy that makes cheese; saves.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_arrive()
	_three_herds_by_ship()
	_year()
	_hungry()
	_spare()
	_cheese()
	_save()


func _sim(families := 3) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	setup.starting_families = families
	setup.starting_children = 0
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.gifts.land = &"none"  # what it gives everywhere: test_land_gifts is about the rest
	sim.stockpile.add(&"bread", 9000)
	return sim


func _fence(sim: Simulation, size := Vector2i(14, 13), id := &"cow_pasture", from := 14) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(from, 70, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			var cells := FieldPlan.rect_cells(Rect2i(at, size), sim.region.size)
			if sim.buildings.plan_field(id, cells).cells.size() == size.x * size.y:
				var n := sim.buildings.place_field(id, cells)
				if n:
					var b: Building = sim.buildings.buildings[n]
					sim.scheduler.cancel(b.finish_event)
					sim.buildings._on_finished({"data": {"id": b.id}})
					return b
	return null


func _told(sim: Simulation, kind: StringName) -> int:
	return sim.chronicle.entries.filter(func(e: Dictionary) -> bool: return e["k"] == kind).size()


func _home(sim: Simulation, b: Building) -> void:
	for i: int in 3 * DAY:
		if b.herd and b.herd.coming == FarmHerd.Coming.HOME:
			return
		sim.step()


func _have(sim: Simulation, b: Building, good: StringName) -> int:
	return b.output.get(good, 0) + sim.stockpile.amount(good) + sim.logistics.carried().get(good, 0)


func _arrive() -> void:
	var sim := _sim()
	var small := FieldPlan.rect_cells(Rect2i(100, 100, 9, 9), sim.region.size)
	check(sim.buildings.plan_field(&"cow_pasture", small).problem != BuildingSystem.Problem.NONE, "cows need much land")
	var b := _fence(sim)
	check(b != null and b.wanted_workers == 1 and sim.farming.fields().is_empty(), "their pasture is drawn like a field and has one keeper")
	while b.herd == null:
		sim.step()
	check(b.herd.limit == 7 and sim.cow_keeping.most(400) == CowKeeping.COW_MOST and sim.cow_keeping.most(182) < Shepherding.room(182), "more land, more cows, but fewer than sheep (%d)" % b.herd.limit)
	check(b.status == ProductionSystem.Status.NO_COWS, "it waits for them")
	_home(sim, b)
	check(b.herd.count(sim.tick) == Vector3i(2, 1, 0), "a bull and two cows: %s" % b.herd.count(sim.tick))
	check(_told(sim, &"cows_left") == 1 and _told(sim, &"first_cows") == 1 and _told(sim, &"first_sheep") == 0, "the chronicle tells of cows")
	for i: int in 2 * DAY:
		sim.step()
	check(_told(sim, &"first_milk") == 1, "and of the first milk")


func _three_herds_by_ship() -> void:
	var sim := _sim(6)
	var shape := RegionShape.of(sim.region)
	var x := roundi(shape.bay_x)
	var z := roundi(shape.coast_z(x)) - 6
	while not sim.region.is_water(x, z + 1):
		z += 1
	sim.roads.build(Vector2i(x - 7, z - 1), Vector2i(x + 7, z + 15), RoadSystem.Kind.QUAY_HIGH)
	sim.step()
	var all: Array[Building] = [_fence(sim), _fence(sim, Vector2i(12, 10), &"sheep_pasture"), _fence(sim, Vector2i(12, 10), &"pig_pen")]
	for i: int in 9 * DAY:
		sim.step()
		if all.all(func(b: Building) -> bool: return b.herd and b.herd.coming == FarmHerd.Coming.HOME):
			break
	check(all.all(func(b: Building) -> bool: return b.herd.coming == FarmHerd.Coming.HOME), "cows, sheep and pigs come with one ship and are led home (day %d)" % sim.calendar.day(sim.tick))
	check(_told(sim, &"cows_landed") == 1, "down the gangway")


func _year() -> void:
	for care: int in 2:
		var sim := _sim()
		var b := _fence(sim)
		_home(sim, b)
		b.herd.add(false, sim.tick - 30 * DAY, CowKeeping.UDDER)
		b.herd.add(false, sim.tick - 30 * DAY, CowKeeping.UDDER)
		var by_season: Array[int] = [0, 0, 0, 0]
		var least := 99
		var most := 0
		var chores: Dictionary[int, bool] = {}
		var start := sim.tick
		while sim.tick < start + 24 * DAY:
			if care and sim.tick % DAY == 0:
				sim.submit(SetWorkersCommand.new(b.id, 0, 1))
			var before: int = b.output.get(&"milk", 0)
			sim.step()
			by_season[sim.calendar.season(sim.tick)] += maxi(b.output.get(&"milk", 0) - before, 0)
			chores[b.herd.chore] = true
			var n := b.herd.count(sim.tick)
			least = mini(least, mini(n.x - 1, n.y))
			most = maxi(most, b.herd.sheep.size())
		print("     care %d: milk %s, herd %s, most %d, hay %d" % [care, by_season, b.herd.count(sim.tick), most, b.herd.hay])
		check(least >= 1 and most <= b.herd.limit + Shepherding.SPARE, "a breeding pair always stays, and never too many")
		if care:
			check(by_season[1] + by_season[2] + by_season[3] == 0, "without a keeper there is no milk, but nobody dies")
		else:
			check(by_season.min() > 60, "milk in every season, also in winter")
			check(b.herd.sheep.size() > 5 and _told(sim, &"first_calf") == 1, "calves were born")
			for chore: FarmHerd.Chore in [FarmHerd.Chore.MILK, FarmHerd.Chore.TUG, FarmHerd.Chore.HAY, FarmHerd.Chore.MOW, FarmHerd.Chore.WATER, FarmHerd.Chore.CLOSE]:
				check(chores.has(chore), "the keeper does %s" % FarmHerd.Chore.keys()[chore])


func _hungry() -> void:
	var made: Array[int] = []
	for hay: int in [70, 0]:
		var sim := _sim()
		var b := _fence(sim)
		_home(sim, b)
		while sim.calendar.season(sim.tick) != 3:
			sim.tick += DAY
		b.herd.hay = hay
		b.herd.fed_until = 0
		var sum := 0
		for i: int in 4 * DAY:
			var before: int = b.output.get(&"milk", 0)
			sim.step()
			sum += maxi(b.output.get(&"milk", 0) - before, 0)
		made.append(sum)
	check(made[0] > made[1] * 1.4 and made[1] > 0, "with hay there is much more milk in winter: %s" % [made])


func _spare() -> void:
	var sim := _sim()
	var b := _fence(sim)
	_home(sim, b)
	for i: int in 10:
		b.herd.add(i < 2, sim.tick - 30 * DAY)
	check(sim.cow_keeping.surplus(b.herd).size() == 6, "of 10 cows and 3 bulls 7 stay")
	sim.submit(SetFlockCommand.new(b.id, 1))
	for i: int in 2 * DAY:
		sim.step()
	var n := b.herd.count(sim.tick)
	check(b.herd.limit == Shepherding.LEAST and n.y == 1 and n.x == 2, "a breeding pair and one more always stay (%s)" % n)
	check(_have(sim, b, &"meat") >= 100 and _have(sim, b, &"hide") == CowKeeping.HIDES_PER_COW * 10, "the others are meat and hides")


func _cheese() -> void:
	check(defs.goods.has(&"milk") and defs.goods.has(&"cheese") and defs.balance.foods.has(&"milk") and defs.balance.foods.has(&"cheese"), "milk and cheese are food")
	check(defs.balance.trade_values[&"cheese"] * 5 > defs.balance.trade_values[&"milk"] * 4, "and cheese is worth more")
	var sim := _sim()
	var dairy := place_done(sim, &"dairy")
	check(dairy != null and sim.buildings.cells_of(dairy).size() == 71, "the dairy leaves a corner free")
	sim.stockpile.add(&"milk", 60)
	var most := 0
	for i: int in DAY:
		sim.step()
		most = maxi(most, _have(sim, dairy, &"cheese"))
	check(most >= 20, "milk becomes cheese (%d a day)" % most)


func place_done(sim: Simulation, id: StringName) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(12, 60, 2):
		for i: int in 16:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 16.0) * r).floor())
			if sim.buildings.check(id, at, 0) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(id, at, 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _save() -> void:
	var sim := _sim()
	var b := _fence(sim)
	_home(sim, b)
	while b.herd.chore != FarmHerd.Chore.MILK:
		sim.step()
	for days: int in [0, 6]:
		for i: int in days * DAY:
			sim.step()
		var text := JSON.stringify(sim.to_dict())
		var other := Simulation.new(defs.balance, sim.setup, defs.buildings, defs.terrains, defs.names)
		other.gifts.land = &"none"
		other.from_dict(JSON.parse_string(text) as Dictionary)
		for i: int in DAY:
			sim.step()
			other.step()
		check(JSON.parse_string(JSON.stringify(sim.to_dict())) == JSON.parse_string(JSON.stringify(other.to_dict())), "a saved game goes on the same way (after %d days)" % days)
