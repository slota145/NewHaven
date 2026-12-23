extends "res://tests/test_base.gd"
## Food (M8): field -> mill -> bakery -> bread, the daily meal, hunger that stops births but kills nobody.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_meals()
	_hunger()
	_chain()
	_save_load()
	await _field_view()


func _sim(families: int, children: int, bread: int) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.starting_families = families
	setup.starting_children = children
	setup.starting_goods[&"bread"] = bread
	setup.free_building = true
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


func _build(sim: Simulation, def_id: StringName) -> Building:
	for z: int in range(0, 116, 2):
		for x: int in range(0, 116, 2):
			if sim.buildings.check(def_id, Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(def_id, Vector2i(x, z), 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _steps(sim: Simulation, n: int) -> void:
	for i: int in n:
		sim.step()


func _meals() -> void:
	var sim := _sim(2, 1, 20)  # 4 grown-ups and a child: 4.5 loaves
	check(is_equal_approx(sim.food.daily_need(), 4.5), "a grown-up eats a loaf, a child half (%.1f)" % sim.food.daily_need())
	check(is_equal_approx(sim.food.days_left(), 20 / 4.5), "the stock lasts %.1f days" % sim.food.days_left())
	_steps(sim, DAY)
	check(sim.stockpile.amount(&"bread") == 15 and sim.food.leftover == 1, "after a day 4.5 are gone, half a loaf is kept")
	_steps(sim, DAY)
	check(sim.stockpile.amount(&"bread") == 11 and sim.food.leftover == 0, "after two days 9")
	check(sim.food.hungry_families() == 0, "nobody is hungry")


func _hunger() -> void:
	var sim := _sim(2, 0, 2)  # enough for one family
	_steps(sim, DAY)
	check(sim.food.hungry_families() == 1 and sim.stockpile.amount(&"bread") == 0, "bread for one family: the other is hungry")
	var hungry := 0
	for id: int in sim.population.households:
		if sim.population.households[id].hungry_days > 0:
			hungry = id
	sim.stockpile.add(&"bread", 2)
	_steps(sim, DAY)
	check(sim.population.households[hungry].hungry_days == 0 and sim.food.hungry_families() == 1, "next day the hungry one eats first")
	for i: int in 3:
		_build(sim, &"house_large")
	var people := sim.population.count()
	_steps(sim, 20 * DAY)
	check(sim.population.count() == people, "without food nobody is born, and nobody dies")
	check(sim.chronicle.entries.any(func(e: Dictionary) -> bool: return e["k"] == "hunger"), "the chronicle tells about it")
	sim.stockpile.add(&"bread", 5000)
	_steps(sim, 12 * DAY)
	check(sim.food.hungry_families() == 0 and sim.population.count() > people, "with food children are born again")
	check(sim.chronicle.entries.any(func(e: Dictionary) -> bool: return e["k"] == "fed"), "and the chronicle tells that too")


func _chain() -> void:
	var sim := _sim(8, 0, 60)
	for id: StringName in [&"field", &"mill", &"bakery"]:
		var b := _build(sim, id)
		check(b != null, "%s can be built" % id)
		if id == &"field":
			# sown last year: ripe on the first day of summer
			Farming.put(b, sim.building_defs[id], Farming.SOWN, sim.tick)
	sim.stockpile.add(&"bread", 100)
	var made: Dictionary[StringName, bool] = {}
	for i: int in 24 * DAY:
		sim.step()
		for good: StringName in [&"grain", &"flour"]:
			if sim.stockpile.amount(good) + sim.logistics.carried().get(good, 0) > 0:
				made[good] = true
	check(made.has(&"grain"), "the field gives grain")
	var stock := sim.stockpile.amount(&"bread") + roundi(sim.food.grain_reserve())
	check(stock > sim.food.daily_need() * 6 and sim.food.hungry_families() == 0,
		"one field, mill and bakery feed 16 people until the next harvest (%d loaves and grain for them at the end of spring)" % stock)


func _save_load() -> void:
	var a := _sim(3, 3, 9)
	_build(a, &"field")
	_build(a, &"mill")
	_build(a, &"bakery")
	_steps(a, 3 * DAY + 500)
	var b := _sim(1, 0, 0)
	b.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())) as Dictionary)
	_steps(a, 4 * DAY)
	_steps(b, 4 * DAY)
	check(JSON.parse_string(JSON.stringify(a.to_dict())) == JSON.parse_string(JSON.stringify(b.to_dict())),
		"a loaded game goes on the same, hunger included (%d hungry)" % a.food.hungry_families())


func _field_view() -> void:
	var sim := _sim(3, 0, 50)
	var field := _build(sim, &"field")
	var mill := _build(sim, &"mill")
	var view: Node3D = (load("res://src/view/buildings/buildings_view.gd") as GDScript).new()
	root.add_child(view)
	view.setup(sim, StandardMaterial3D.new())
	await wait_frames(2)
	var node: MeshInstance3D = view._nodes[field.id]
	Farming.put(field, sim.building_defs[&"field"], 0.5, sim.tick)
	await wait_frames(2)
	check(absf((node as FieldNode).growth - 0.5) < 0.01, "grain grows on the field (%.2f)" % (node as FieldNode).growth)
	view.open(field.id)
	check(not view.is_open(field.id), "a field has nothing to open")
	var sails: Node3D = view._sails[mill.id]
	mill.status = ProductionSystem.Status.WORKING
	var before := sails.rotation.z
	await wait_frames(3)
	check(sails.rotation.z != before, "the sails turn while the mill works")
	mill.status = ProductionSystem.Status.NO_INPUT
	await wait_frames(1)
	before = sails.rotation.z
	await wait_frames(3)
	check(sails.rotation.z == before, "and stand when it does not")
	view.queue_free()
	await wait_frames(1)
