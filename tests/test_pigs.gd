extends "res://tests/test_base.gd"
## Pigs and their keeper: a drawn pen, the first ones by ship (also together with sheep) or left by somebody, a pail of
## vegetables or peelings every day, litters, meat and hides from the surplus only, dung for the fields, saves.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_arrive()
	_ship_with_both()
	_feeding()
	_pail()
	_spare()
	_dung()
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


func _fence(sim: Simulation, size := Vector2i(12, 10), id := &"pig_pen", from := 14) -> Building:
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


func _meat_of(sim: Simulation, b: Building) -> int:
	return b.output.get(&"meat", 0) + sim.stockpile.amount(&"meat") + sim.logistics.carried().get(&"meat", 0)


func _arrive() -> void:
	var sim := _sim()
	var small := FieldPlan.rect_cells(Rect2i(100, 100, 6, 6), sim.region.size)
	check(sim.buildings.plan_field(&"pig_pen", small).problem != BuildingSystem.Problem.NONE, "a pen needs some land")
	var b := _fence(sim)
	check(b != null and b.wanted_workers == 1 and sim.farming.fields().is_empty(), "a pen is drawn like a field and has one keeper")
	while b.herd == null:
		sim.step()
	check(b.herd.limit == 12 and PigKeeping.pens(400) == PigKeeping.PIG_MOST, "more land, more pigs, up to a limit")
	check(b.status == ProductionSystem.Status.NO_PIGS, "it waits for them")
	_home(sim, b)
	check(b.herd.count(sim.tick) == Vector3i(2, 1, 0), "a boar and two sows: %s" % b.herd.count(sim.tick))
	check(_told(sim, &"pigs_left") == 1 and _told(sim, &"first_pigs") == 1 and _told(sim, &"first_sheep") == 0, "the chronicle tells of pigs, not of sheep")


func _ship_with_both() -> void:
	var sim := _sim(5)
	var shape := RegionShape.new(sim.world_seed, sim.region.size, sim.region.version)
	var x := roundi(shape.bay_x)
	var z := roundi(shape.coast_z(x)) - 6
	while not sim.region.is_water(x, z + 1):
		z += 1
	sim.roads.build(Vector2i(x - 7, z - 1), Vector2i(x + 7, z + 15), RoadSystem.Kind.QUAY_HIGH)
	sim.step()
	var both: Array[Building] = [_fence(sim, Vector2i(12, 10), &"sheep_pasture"), _fence(sim)]
	var together := false
	var same := false
	for i: int in 5 * DAY:
		sim.step()
		if both.any(func(b: Building) -> bool: return b.herd == null):
			continue
		together = together or both.all(func(b: Building) -> bool: return b.herd.coming == FarmHerd.Coming.LANDING)
		same = same or both.all(func(b: Building) -> bool: return b.herd.coming == FarmHerd.Coming.WAITING) and both[0].herd.cell == both[1].herd.cell
		if both.all(func(b: Building) -> bool: return b.herd.coming == FarmHerd.Coming.HOME):
			break
	check(both.all(func(b: Building) -> bool: return b.herd.coming == FarmHerd.Coming.HOME), "sheep and pigs come by ship and are led home (day %d)" % sim.calendar.day(sim.tick))
	check(not together and not same, "one herd after the other, and they do not wait in the same place")
	check(_told(sim, &"pigs_landed") == 1 and _told(sim, &"sheep_landed") == 1, "both are told")


func _feeding() -> void:
	var made: Array[int] = []
	for care: int in 3:
		var sim := _sim()
		var b := _fence(sim)
		_home(sim, b)
		var start := sim.tick
		var meat := 0
		var hides := 0
		var most := 0
		var least := 99
		var eaten := 0
		while sim.tick < start + 24 * DAY:
			if sim.tick % DAY == 0:
				if care == 0:
					sim.stockpile.add(&"carrots", 60)
				if care == 2:
					sim.submit(SetWorkersCommand.new(b.id, 0, 1))
			var before := _meat_of(sim, b)
			var food := sim.stockpile.amount(&"carrots")
			var bucket := sim.workforce.workers_of(b.id).any(func(c: Citizen) -> bool: return c.basket_good == PigKeeping.SCRAPS and c.basket == 1)
			sim.step()
			meat += maxi(_meat_of(sim, b) - before, 0)
			if bucket and not sim.workforce.workers_of(b.id).any(func(c: Citizen) -> bool: return c.basket == 1):
				eaten += maxi(food - sim.stockpile.amount(&"carrots"), 0)
			hides = maxi(hides, sim.stockpile.amount(&"hide"))
			var n := b.herd.count(sim.tick)
			most = maxi(most, b.herd.sheep.size())
			least = mini(least, mini(n.x - 1, n.y))
		print("     care %d: %d meat, %d hides, %d vegetables in a year, herd %s, most %d" % [care, meat, hides, eaten, b.herd.count(sim.tick), most])
		made.append(meat)
		check(least >= 1, "a boar and two sows always stay")
		check(most <= b.herd.limit + PigKeeping.FATTENED, "there are never more than a phone can draw (%d)" % most)
	check(made[0] > made[1] * 1.2 and made[1] > 100, "vegetables make more meat than peelings: %s" % [made])
	check(made[2] == 0, "without a keeper there are no piglets, but nobody dies")


func _pail() -> void:
	var sim := _sim()
	var b := _fence(sim)
	_home(sim, b)
	var people := sim.population.citizens.size()
	sim.stockpile.add(&"turnips", people + 1)
	sim.stockpile.add(&"beans", 2)
	check(sim.pig_keeping.spare_vegetables() == 3, "one vegetable for everybody is kept")
	var seen: Dictionary[int, bool] = {}
	var walked := false
	for i: int in 2 * DAY:
		sim.step()
		for c: Citizen in sim.workforce.workers_of(b.id):
			if c.basket_good == PigKeeping.SCRAPS:
				seen[mini(c.basket, PigKeeping.FULL)] = true
				walked = walked or c.walk != null
		if b.herd.fed_slot >= 0:
			break
	check(seen.size() == 2 and walked and b.herd.fed_slot >= 0, "the keeper carries an empty pail to the store and a full one back")
	check(b.herd.well_fed and b.herd.sheep.all(func(s: FarmHerd.Sheep) -> bool: return not s.thin), "and they had vegetables")


func _spare() -> void:
	var sim := _sim()
	var b := _fence(sim)
	_home(sim, b)
	for i: int in 14:
		b.herd.add(i < 2, sim.tick - PigKeeping.PIG_GROWS - DAY)
	check(sim.pig_keeping.surplus(b.herd).size() == 5, "of 14 sows and 3 boars 12 stay (%d go)" % sim.pig_keeping.surplus(b.herd).size())
	sim.submit(SetFlockCommand.new(b.id, 1))
	var before := _meat_of(sim, b)
	for i: int in 2 * DAY:
		sim.step()
	var n := b.herd.count(sim.tick)
	check(b.herd.limit == Shepherding.LEAST and n.y == 1 and n.x >= 2, "a breeding pair and one more always stay (%s)" % n)
	check(_meat_of(sim, b) > before, "the others are meat")
	check(sim.stockpile.amount(&"hide") + b.output.get(&"hide", 0) > 0, "and hides")


func _dung() -> void:
	var sim := _sim()
	var b := _fence(sim)
	var field := _fence(sim, Vector2i(8, 6), &"field", 10)
	field.wanted_workers = 1
	_home(sim, b)
	b.herd.dung = Shepherding.DUNG_LOAD
	for i: int in DAY:
		sim.step()
	check(field.manured, "pigs are good for the fields too")


func _save() -> void:
	var sim := _sim()
	sim.stockpile.add(&"carrots", 90)
	var b := _fence(sim)
	_home(sim, b)
	while not sim.workforce.workers_of(b.id).any(func(c: Citizen) -> bool: return c.basket_good == PigKeeping.SCRAPS):
		sim.step()
	for days: int in [0, 6]:
		for i: int in days * DAY:
			sim.step()
		var text := JSON.stringify(sim.to_dict())
		var other := Simulation.new(defs.balance, sim.setup, defs.buildings, defs.terrains, defs.names)
		other.from_dict(JSON.parse_string(text) as Dictionary)
		for i: int in DAY:
			sim.step()
			other.step()
		check(JSON.parse_string(JSON.stringify(sim.to_dict())) == JSON.parse_string(JSON.stringify(other.to_dict())), "a saved game goes on the same way (after %d days)" % days)
