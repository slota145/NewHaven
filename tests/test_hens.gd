extends "res://tests/test_base.gd"
## Hens and their keeper: the first ones come in a crate (from the settlers' things or on a ship), eggs count only when they
## were gathered, chicks hatch and grow up, only spare birds become meat, nobody starves; pancakes from the bakery; saves.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_arrive_with_settlers()
	_arrive_by_ship()
	_year()
	_spare()
	_pancakes()
	_save()


func _sim(families := 3) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	setup.starting_families = families
	setup.starting_children = 0
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.stockpile.add(&"bread", 9000)
	return sim


func _place(sim: Simulation, id: StringName, from := 12) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(from, 60, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			if sim.buildings.check(id, at, 0) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(id, at, 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _told(sim: Simulation, kind: StringName) -> int:
	return sim.chronicle.entries.filter(func(e: Dictionary) -> bool: return e["k"] == kind).size()


func _eggs(sim: Simulation, b: Building) -> int:
	return b.output.get(&"eggs", 0) + sim.stockpile.amount(&"eggs") + sim.logistics.carried().get(&"eggs", 0)


func _arrive_with_settlers() -> void:
	var sim := _sim()
	var b := _place(sim, &"coop")
	check(b != null and b.shape.size() == 27, "a coop stands, shaped like an L")
	var carried := false
	var burnt := false
	for i: int in DAY:
		sim.step()
		burnt = burnt or b.flock.crate == Flock.Crate.WAITING and b.flock.crate_cell == sim.routine.campfire
		for c: Citizen in sim.workforce.workers_of(b.id):
			carried = carried or (c.basket > 0 and c.basket_good == Poultry.CRATE and c.walk != null)
		if not b.flock.hens.is_empty():
			break
	check(not burnt, "it does not wait in the campfire")
	check(carried, "without a harbour the keeper carries a crate from the settlers' things")
	check(b.flock.count(sim.tick) == Vector3i(4, 1, 0), "a rooster and four hens move in: %s" % b.flock.count(sim.tick))
	check(_told(sim, &"first_hens") == 1, "the chronicle tells it")
	var nests := false
	var waited := true
	while sim.tick < DAY + 20 * 60:
		var before := _eggs(sim, b)
		var lying := b.flock.eggs
		sim.step()
		nests = nests or lying > 0
		var more := _eggs(sim, b) - before
		if more > 0 and lying == 0:
			waited = false
	check(nests and waited, "eggs lie in the nests and count only when the keeper gathered them")
	check(_told(sim, &"first_eggs") == 1, "the first eggs are gathered on the second day")
	# without a keeper the hens live on
	sim.submit(SetWorkersCommand.new(b.id, 0, 1))
	for i: int in 3 * DAY:
		sim.step()
	check(b.flock.count(sim.tick).x >= 4 and b.status == ProductionSystem.Status.CLOSED and b.flock.eggs <= Poultry.NEST_ROOM, "without a keeper they live on")


func _arrive_by_ship() -> void:
	var sim := _sim()
	var shape := RegionShape.new(sim.world_seed, sim.region.size, sim.region.version)
	var x := roundi(shape.bay_x)
	var z := roundi(shape.coast_z(x)) - 6
	while not sim.region.is_water(x, z + 1):
		z += 1
	sim.roads.build(Vector2i(x - 7, z - 1), Vector2i(x + 7, z + 15), RoadSystem.Kind.QUAY_HIGH)
	sim.step()
	var b := _place(sim, &"coop")
	for i: int in 20:
		sim.step()
	check(b.flock.crate == Flock.Crate.AT_SEA and b.status == ProductionSystem.Status.NO_HENS, "with a harbour the hens come by ship")
	var on_quay := false
	for i: int in 4 * DAY:
		sim.step()
		if b.flock.crate == Flock.Crate.WAITING and not on_quay:
			on_quay = sim.harbour.moored() and sim.roads.has_deck(b.flock.crate_cell)
		if not b.flock.hens.is_empty():
			break
	check(on_quay and _told(sim, &"hens_landed") == 1, "the crate stands on the quay")
	check(b.flock.hens.size() == 5, "and the keeper brings it home (day %d)" % sim.calendar.day(sim.tick))


func _year() -> void:
	var made: Array[int] = []
	for grain: int in [0, 2000]:
		var sim := _sim()
		var b := _place(sim, &"coop")
		sim.stockpile.add(&"grain", grain)
		var eggs := 0
		var least := 99
		var worst := 0
		var chicks := false
		var winter := 0
		var meat := 0
		while sim.tick < 24 * DAY:
			var before := _eggs(sim, b)
			var flesh: int = sim.stockpile.amount(&"meat") + b.output.get(&"meat", 0)
			sim.step()
			var more := maxi(_eggs(sim, b) - before, 0)
			meat += maxi(sim.stockpile.amount(&"meat") + b.output.get(&"meat", 0) - flesh, 0)
			eggs += more
			if sim.calendar.season(sim.tick) == 3:
				winter += more
			var n := b.flock.count(sim.tick)
			if not b.flock.hens.is_empty():
				chicks = chicks or n.z > 0
				least = mini(least, mini(n.x - 1, n.y))
				worst = maxi(worst, b.flock.hens.size())
		var n := b.flock.count(sim.tick)
		print("     grain %d: %d eggs (%d in winter), %d meat, used %d grain, flock %s, most %d" % [grain, eggs, winter, meat, grain - sim.stockpile.amount(&"grain"), n, worst])
		made.append(eggs)
		check(least >= 1, "a rooster and two hens always stay")
		check(chicks and n.x + n.y >= 7, "chicks hatch and the flock grows")
		check(worst <= b.flock.limit + Poultry.SPARE, "but not beyond its limit")
		check(meat > 0 and meat < eggs, "a little meat besides the eggs")
	check(made[1] > made[0] * 1.6, "with grain hens lay much more")
	check(made[1] < 24 * 12, "but one keeper does not feed the whole settlement")


func _spare() -> void:
	var sim := _sim()
	var b := _place(sim, &"coop")
	while b.flock == null or b.flock.hens.is_empty():
		sim.step()
	for i: int in 8:
		b.flock.add(1, i == 0, sim.tick - Poultry.GROW_TICKS - DAY * 2)
	check(sim.poultry.surplus(b.flock).size() == 5, "of 11 hens and 2 roosters 8 stay")
	sim.submit(SetFlockCommand.new(b.id, 1))
	sim.step()
	check(b.flock.limit == Poultry.LEAST, "the player cannot give up the flock")
	for i: int in DAY:
		sim.step()
	var n := b.flock.count(sim.tick)
	check(n.x + n.y == Poultry.LEAST and n.y == 1, "in the evening the spare ones are gone (%s)" % n)
	check(sim.stockpile.amount(&"meat") + b.output.get(&"meat", 0) > 0, "and there is meat")
	sim.submit(SetFlockCommand.new(99, 5))
	sim.step()


func _pancakes() -> void:
	var sim := _sim()
	var b := _place(sim, &"bakery")
	sim.stockpile.add(&"flour", 200)
	for i: int in DAY:
		sim.step()
	check(sim.stockpile.amount(&"pancakes") + b.output.get(&"pancakes", 0) == 0, "no eggs, no pancakes")
	var bread := sim.stockpile.amount(&"bread")
	sim.stockpile.add(&"eggs", 40)
	sim.stockpile.add(&"flour", 200)
	for i: int in DAY:
		sim.step()
	var got: int = sim.stockpile.amount(&"pancakes") + b.output.get(&"pancakes", 0)
	check(got >= 18, "with eggs there are pancakes (%d)" % got)
	check(sim.stockpile.amount(&"bread") + b.output.get(&"bread", 0) > bread, "and bread as well")
	check(sim.logistics.is_food(&"pancakes") and sim.logistics.is_food(&"eggs"), "both are food")


func _save() -> void:
	var sim := _sim()
	var b := _place(sim, &"coop")
	while b.flock == null or b.flock.crate != Flock.Crate.CARRIED:
		sim.step()
	for days: int in [0, 5]:
		for i: int in days * DAY:
			sim.step()
		var text := JSON.stringify(sim.to_dict())
		var other := Simulation.new(defs.balance, sim.setup, defs.buildings, defs.terrains, defs.names)
		other.from_dict(JSON.parse_string(text) as Dictionary)
		for i: int in DAY:
			sim.step()
			other.step()
		check(JSON.parse_string(JSON.stringify(sim.to_dict())) == JSON.parse_string(JSON.stringify(other.to_dict())), "a saved game goes on the same way (after %d days)" % days)
