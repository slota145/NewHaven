extends "res://tests/test_base.gd"
## The year on the fields (Farming): one harvest, seasonal work, old saves.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_year()
	_old_save()


func _sim(families := 8, children := 0) -> Simulation:
	var setup := (defs.setup(&"normal") as GameSetup).duplicate(true) as GameSetup
	setup.world_seed = 1234
	setup.free_building = true
	setup.starting_families = families
	setup.starting_children = children
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.gifts.land = &"none"  # what it gives everywhere: test_land_gifts is about the rest
	sim.weather.forced = 0.0  # the days are counted here; test_rain has the rain
	sim.stockpile.add(&"bread", 5000)
	return sim


func _build(sim: Simulation, id: StringName) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(12, 60, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			if sim.buildings.check(id, at, 0) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(id, at, 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _until(sim: Simulation, tick: int) -> void:
	while sim.tick < tick:
		sim.step()


func _copy(sim: Simulation) -> Simulation:
	var b := _sim(1)
	b.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())) as Dictionary)
	return b


func _same(a: Simulation, b: Simulation) -> bool:
	return JSON.parse_string(JSON.stringify(a.to_dict())) == JSON.parse_string(JSON.stringify(b.to_dict()))


func _grain(sim: Simulation) -> int:
	return sim.food.grain_reserve()


## From the first spring to the second harvest.
func _year() -> void:
	var sim := _sim()
	_build(sim, &"storehouse")
	var b := _build(sim, &"field")
	var def: BuildingDef = sim.building_defs[&"field"]
	var length := sim.calendar.days_per_season
	_until(sim, DAY * 2 + 600)
	check(sim.farming.stage(b, def) == Farming.Stage.FALLOW and b.workers == 0 and sim.farming.days_to_harvest() == -1,
		"a field laid in spring waits for the summer and nobody stands about on it")
	check(sim.farming.days_to_sowing() == length - 2, "sowing in %d days" % sim.farming.days_to_sowing())
	_until(sim, DAY * length + 600)
	check(b.workers == b.wanted_workers or b.sown_tick >= 0, "in summer the farmers sow (%d)" % b.workers)
	_until(sim, DAY * (length + 3) + 600)
	check(sim.farming.stage(b, def) == Farming.Stage.GROW and b.workers == 0 and _grain(sim) == 0, "it is sown and they work elsewhere")
	check(sim.farming.days_to_harvest() == sim.calendar.days_per_year() - 3, "harvest in %d days" % sim.farming.days_to_harvest())
	_until(sim, DAY * length * 3 + 600)
	var winter := ProductionSystem.progress(b, def)
	check(winter > Farming.SOWN and winter < 0.3, "green shoots in winter (%.2f)" % winter)
	_until(sim, DAY * (length * 5 - 1) + 600)
	check(ProductionSystem.progress(b, def) > 0.5 and _grain(sim) == 0, "nearly ripe at the end of spring")
	_until(sim, DAY * length * 5 + 6 * 60 + 30)
	check(sim.farming.stage(b, def) == Farming.Stage.MOW and b.workers > b.wanted_workers and b.workers <= b.wanted_workers * 3,
		"others help with the harvest (%d people)" % b.workers)
	while sim.farming.stage(b, def) != Farming.Stage.GATHER or b.gathered < 5:
		sim.step()
	# in the middle of it
	var other := _copy(sim)
	for i: int in DAY:
		sim.step()
		other.step()
	check(_same(sim, other), "a game saved in the middle of the harvest goes on the same")
	check(_grain(sim) == 576, "all the grain of the year came in (%d)" % _grain(sim))
	check(b.harvested and sim.farming.harvest_year == 1, "the harvest is remembered")
	_until(sim, DAY * length * 9 - 10)
	check(_grain(sim) == 576, "and no more until the next summer")
	check(sim.chronicle.entries.filter(func(e: Dictionary) -> bool: return e["k"] == "first_harvest").size() == 1,
		"the first harvest is in the chronicle once")


## A game from the time when fields gave grain every day.
func _old_save() -> void:
	var a := _sim()
	_build(a, &"storehouse")
	var b := _build(a, &"field")
	Farming.put(b, a.building_defs[&"field"], 0.9, a.tick)
	_until(a, DAY + 600)
	b.workers = 2
	var d := JSON.parse_string(JSON.stringify(a.to_dict())) as Dictionary
	d.erase("farming")
	d.erase("feast")
	for e: Dictionary in (d["buildings"] as Dictionary)["buildings"]:
		e.erase("sown")
		e.erase("stubble")
	var sim := _sim(1)
	var before := a.stockpile.amount(&"grain")
	sim.from_dict(d)
	var field: Building = sim.buildings.buildings[b.id]
	var given := sim.stockpile.amount(&"grain") - before
	check(field.sown_tick >= 0 and sim.farming.days_to_harvest() == 5, "in an old save the fields are sown")
	check(given == 24 * 5, "and there is as much grain as they would have given until the harvest (%d)" % given)
	_until(sim, DAY * 8)
	check(field.harvested, "then they go on by the seasons")
