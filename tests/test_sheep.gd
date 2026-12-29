extends "res://tests/test_base.gd"
## Sheep and their shepherd: a drawn pasture, the first ones from a ship or a wandering shepherd, shearing twice a year, hay
## for the winter, lambs, spare sheep, dung for the fields, coats from wool, saves.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_draw()
	_arrive()
	_arrive_by_ship()
	_years()
	_spare()
	_dung()
	_wool()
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


func _finish(sim: Simulation, id: int) -> Building:
	var b: Building = sim.buildings.buildings[id]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	return b


func _fence(sim: Simulation, size := Vector2i(12, 10), id := &"sheep_pasture", from := 14) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(from, 70, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			var cells := FieldPlan.rect_cells(Rect2i(at, size), sim.region.size)
			if sim.buildings.plan_field(id, cells).cells.size() == size.x * size.y:
				var n := sim.buildings.place_field(id, cells)
				if n:
					return _finish(sim, n)
	return null


func _told(sim: Simulation, kind: StringName) -> int:
	return sim.chronicle.entries.filter(func(e: Dictionary) -> bool: return e["k"] == kind).size()


func _wool_of(sim: Simulation, b: Building) -> int:
	return b.output.get(&"wool", 0) + sim.stockpile.amount(&"wool") + sim.logistics.carried().get(&"wool", 0)


func _home(sim: Simulation, b: Building) -> void:
	for i: int in 3 * DAY:
		if b.herd and b.herd.coming == FarmHerd.Coming.HOME:
			return
		sim.step()


func _draw() -> void:
	var sim := _sim()
	var small := FieldPlan.rect_cells(Rect2i(100, 100, 6, 6), sim.region.size)
	check(sim.buildings.plan_field(&"sheep_pasture", small).problem != BuildingSystem.Problem.NONE, "a pasture needs more land than a field")
	var b := _fence(sim)
	check(b != null and b.cells.size() == 120 and b.wanted_workers == 1, "a pasture is drawn like a field and has one shepherd")
	var big := _fence(sim, Vector2i(18, 14))
	sim.step()
	while sim.tick % Shepherding.EVERY:
		sim.step()
	check(b.herd.limit == 10 and big.herd.limit == Shepherding.MOST, "more land, more sheep (%d, %d)" % [b.herd.limit, big.herd.limit])
	check(sim.farming.fields().is_empty(), "it is no field of grain")
	sim.submit(SetFlockCommand.new(b.id, 99))
	sim.step()
	check(b.herd.limit == 10, "not more than there is land for")


func _arrive() -> void:
	var sim := _sim()
	var b := _fence(sim)
	var led := false
	var moved := false
	var from := -1
	while sim.tick < 2 * DAY and (b.herd == null or b.herd.coming != FarmHerd.Coming.HOME):
		sim.step()
		if b.herd and b.herd.coming == FarmHerd.Coming.WAITING:
			from = b.herd.cell
		if b.herd and b.herd.coming == FarmHerd.Coming.LED:
			led = true
			moved = moved or b.herd.cell != from
	check(led and moved, "without a harbour they wait near the store and the shepherd leads them home")
	check(b.herd.count(sim.tick) == Vector3i(3, 1, 0), "a ram and three ewes: %s" % b.herd.count(sim.tick))
	check(_told(sim, &"sheep_left") == 1 and _told(sim, &"first_sheep") == 1, "the chronicle tells it")
	var from_day := sim.calendar.day(sim.tick)
	while sim.calendar.day(sim.tick) < from_day + 2:
		sim.step()
	check(_wool_of(sim, b) == 8 and _told(sim, &"first_wool") == 1, "in spring they are shorn (%d)" % _wool_of(sim, b))
	check(b.herd.sheep.all(func(s: FarmHerd.Sheep) -> bool: return s.wool < 2 * DAY), "and are without wool then")
	# the shepherd is needed elsewhere: they live on
	sim.submit(SetWorkersCommand.new(b.id, 0, 1))
	for i: int in 3 * DAY:
		sim.step()
	check(b.herd.count(sim.tick).x >= 3 and b.status == ProductionSystem.Status.CLOSED, "without a shepherd they live on")


func _arrive_by_ship() -> void:
	var sim := _sim()
	var shape := RegionShape.of(sim.region)
	var x := roundi(shape.bay_x)
	var z := roundi(shape.coast_z(x)) - 6
	while not sim.region.is_water(x, z + 1):
		z += 1
	sim.roads.build(Vector2i(x - 7, z - 1), Vector2i(x + 7, z + 15), RoadSystem.Kind.QUAY_HIGH)
	sim.step()
	var b := _fence(sim)
	for i: int in 20:
		sim.step()
	check(b.herd.coming == FarmHerd.Coming.AT_SEA and b.status == ProductionSystem.Status.NO_SHEEP, "with a harbour the sheep come by ship")
	var after_people := true
	var on_quay := false
	for i: int in 4 * DAY:
		sim.step()
		if b.herd.coming == FarmHerd.Coming.LANDING:
			for c: Citizen in sim.population.citizens.values():
				after_people = after_people and (c.act != Citizen.Act.ABOARD or c.until_tick < b.herd.land_tick)
		if b.herd.coming == FarmHerd.Coming.WAITING:
			on_quay = sim.roads.has_deck(b.herd.cell)
		if b.herd.coming == FarmHerd.Coming.HOME:
			break
	check(after_people and on_quay and _told(sim, &"sheep_landed") == 1, "they walk down the gangway after the settlers")
	check(b.herd.coming == FarmHerd.Coming.HOME, "and the shepherd leads them home (day %d)" % sim.calendar.day(sim.tick))


func _years() -> void:
	var made: Array[int] = []
	for care: bool in [true, false]:
		var sim := _sim()
		var b := _fence(sim)
		_home(sim, b)
		if not care:
			b.herd.hay = 0
		var wool := 0
		var least := 99
		var worst := 0
		var meat := 0
		var hay := 0
		var thin := false
		var grew := false
		while sim.tick < 40 * DAY:
			var before := _wool_of(sim, b)
			var flesh: int = sim.stockpile.amount(&"meat") + b.output.get(&"meat", 0)
			sim.step()
			if not care:
				b.herd.hay = 0
			wool += maxi(_wool_of(sim, b) - before, 0)
			meat += maxi(sim.stockpile.amount(&"meat") + b.output.get(&"meat", 0) - flesh, 0)
			hay = maxi(hay, b.herd.hay)
			var n := b.herd.count(sim.tick)
			grew = grew or n.z > 0
			least = mini(least, mini(n.x - 1, n.y))
			worst = maxi(worst, b.herd.sheep.size())
			thin = thin or b.herd.sheep.any(func(s: FarmHerd.Sheep) -> bool: return s.thin)
		var n := b.herd.count(sim.tick)
		print("     care %s: %d wool, %d meat, hay up to %d, herd %s, most %d" % [care, wool, meat, hay, n, worst])
		made.append(wool)
		check(least >= 1, "a ram and two ewes always stay")
		check(worst <= b.herd.limit + Shepherding.SPARE + 1, "the herd does not grow beyond its limit")
		check(grew and thin != care, "with hay nobody is hungry in winter, without it they are")
		if care:
			check(hay >= Shepherding.hay_wanted(b.herd) and _told(sim, &"first_lamb") == 1, "the shepherd makes enough hay")
			check(n.x + n.y >= 8 and meat > 0, "the herd grows, and there is a little meat")
	check(made[1] < made[0] and made[1] > 0, "hungry sheep give less wool, but nobody starves")


func _spare() -> void:
	var sim := _sim()
	var b := _fence(sim)
	_home(sim, b)
	for i: int in 9:
		b.herd.add(i == 0, sim.tick - Shepherding.GROW_TICKS - DAY)
	check(sim.shepherding.surplus(b.herd).size() == 3, "of 12 ewes and 2 rams 10 stay... and one ram")
	sim.submit(SetFlockCommand.new(b.id, 1))
	for i: int in DAY:
		sim.step()
	var n := b.herd.count(sim.tick)
	check(b.herd.limit == Shepherding.LEAST and n.x == 2 and n.y == 1, "a breeding pair and one more always stay (%s)" % n)
	check(sim.stockpile.amount(&"meat") + b.output.get(&"meat", 0) > 0, "the others are meat")


func _dung() -> void:
	var sim := _sim()
	var b := _fence(sim)
	var field := _fence(sim, Vector2i(8, 6), &"field", 10)
	field.wanted_workers = 1
	_home(sim, b)
	b.herd.dung = Shepherding.DUNG_LOAD
	var carried := false
	var spread := 0
	for i: int in DAY:
		sim.step()
		for c: Citizen in sim.workforce.workers_of(b.id):
			carried = carried or c.basket_good == Shepherding.DUNG and c.walk != null
			spread += 1 if c.basket == Shepherding.SPREADS and c.act == Citizen.Act.GATHER and c.walk == null else 0
	check(Vector2(field.door()).distance_to(b.door()) < Shepherding.DUNG_REACH, "a field is near")
	check(carried and field.manured and _told(sim, &"first_dung") == 1, "the shepherd carries dung to a field near the pasture")
	check(spread >= Shepherding.SPREAD_TICKS - 1, "and takes time to spread it (%d)" % spread)
	var def: BuildingDef = sim.building_defs[&"field"]
	Farming.put(field, def, 0.81, sim.tick)
	field.gathered = 0
	field.output.clear()
	var most := ProductionSystem.outputs(field, def)[&"grain"]
	field.work = ProductionSystem.cycle_work(field, def)
	sim.farming._gather(field, def)
	check(field.output[&"grain"] > most * 1.1, "and it gives more (%d instead of %d)" % [field.output[&"grain"], most])
	sim.farming._finish(field, def)
	check(not field.manured, "once")


func _wool() -> void:
	var sim := _sim()
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	var b: Building = null
	for i: int in 60:
		var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * (14 + i)).floor())
		if sim.buildings.check(&"tailor", at, 0) == BuildingSystem.Problem.NONE:
			b = _finish(sim, sim.buildings.place(&"tailor", at, 0))
			break
	sim.stockpile.add(&"wool", 30)
	for i: int in 2 * DAY:
		sim.step()
	var coats: int = sim.stockpile.amount(&"coat") + b.output.get(&"coat", 0)
	for c: Citizen in sim.population.citizens.values():
		coats += 1 if sim.coats.wears(c) else 0
	check(coats >= 2, "the tailor makes coats from wool alone (%d)" % coats)
	sim.stockpile.add(&"wool", 30)
	var asked := false
	for i: int in 30:
		sim.harbour.ship = Ship.new()
		sim.harbour._make_offers()
		asked = asked or sim.harbour.ship.offers.any(func(o: Dictionary) -> bool: return o["give"] == &"wool")
	sim.harbour.ship = null
	check(asked, "and the merchant asks for wool")


func _save() -> void:
	var sim := _sim()
	var b := _fence(sim)
	while b.herd == null or b.herd.coming != FarmHerd.Coming.LED:
		sim.step()
	for days: int in [0, 5]:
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
