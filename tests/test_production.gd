extends "res://tests/test_base.gd"
## Production (M4): recipes, working hours, workers, woodcutters cutting trees that grow back,
## the chain woodcutter -> sawmill -> planks, pausing, and saving mid-cycle.


func run() -> void:
	_defs()
	_sawmill()
	_woodcutter()
	_chain()
	_save_load()


func _sim(seed: int = 1234) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = seed
	setup.region_size = 128
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.logistics.instant = true  # carrying is test_transport.gd's subject
	return sim


## Places a building at the first free spot (with trees around for harvesters) and finishes it.
func _build(sim: Simulation, def_id: StringName) -> Building:
	var def: BuildingDef = sim.building_defs[def_id]
	var size := BuildingSystem.rotated_size(def, 0)
	var best := Vector2i(-1, -1)
	var best_trees := -1
	for z: int in range(0, sim.region.size - size.y, 4):
		for x: int in range(0, sim.region.size - size.x, 4):
			if sim.buildings.check(def_id, Vector2i(x, z), 0) != BuildingSystem.Problem.NONE:
				continue
			if def.harvest == &"":
				best = Vector2i(x, z)
				break
			var trees := sim.production.trees_in_radius(Vector2(x, z) + Vector2(size) * 0.5, def.work_radius)
			if trees > best_trees:
				best_trees = trees
				best = Vector2i(x, z)
		if best.x >= 0 and def.harvest == &"":
			break
	var id := sim.buildings.place(def_id, best, 0)
	var b: Building = sim.buildings.buildings[id]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": id}})
	return b


## Steps until the given minute of the day (the next time it comes).
func _until_minute(sim: Simulation, minute: int) -> void:
	sim.step()
	while sim.calendar.minute_of_day(sim.tick) != minute:
		sim.step()


func _defs() -> void:
	var wc: BuildingDef = defs.building(&"woodcutter")
	var sm: BuildingDef = defs.building(&"sawmill")
	check(wc.produces() and wc.harvest == &"tree" and wc.recipe_outputs == {&"wood": 2}, "woodcutter: trees -> wood")
	check(sm.produces() and sm.recipe_inputs == {&"wood": 1} and sm.recipe_outputs == {&"planks": 2}, "sawmill: 1 wood -> 2 planks")
	check(not defs.building(&"house_small").produces(), "a house produces nothing")


func _sawmill() -> void:
	var sim := _sim()
	var def: BuildingDef = sim.building_defs[&"sawmill"]
	var b := _build(sim, &"sawmill")
	sim.step()
	check(b.workers == def.workers, "with enough people a finished building is fully staffed")
	_until_minute(sim, sim.balance.work_start_minute)
	var wood := sim.stockpile.amount(&"wood")
	var planks := sim.stockpile.amount(&"planks")
	check(b.input.get(&"wood", 0) <= ProductionSystem.MIN_BUFFER and wood < 60, "inputs taken from the stock, up to the buffer")
	# measure a whole cycle: from one batch of planks to the next
	while sim.stockpile.amount(&"planks") == planks:
		sim.step()
	planks = sim.stockpile.amount(&"planks")
	var cycle_start := sim.tick
	while sim.stockpile.amount(&"planks") == planks:
		sim.step()
	var took := sim.tick - cycle_start
	check(took >= def.recipe_time and took <= def.recipe_time + 2, "one cycle takes the recipe time (%d)" % took)
	check(sim.stockpile.amount(&"planks") == planks + 2, "a cycle makes 2 planks")

	# fewer workers = slower
	sim.submit(SetWorkersCommand.new(b.id, 1, b.priority))
	var t0 := sim.tick
	var p0 := sim.stockpile.amount(&"planks")
	while sim.stockpile.amount(&"planks") == p0:
		sim.step()
	var slow := sim.tick - t0
	check(slow >= def.recipe_time * 2 or sim.calendar.minute_of_day(sim.tick) < sim.balance.work_start_minute + 10,
		"one worker of three works three times slower (%d)" % slow)
	sim.submit(SetWorkersCommand.new(b.id, def.workers, b.priority))

	# no work at night
	_until_minute(sim, sim.balance.work_end_minute)
	var night_work := b.work
	for i: int in 120:
		sim.step()
	check(b.work == night_work and b.status == ProductionSystem.Status.OFF_HOURS, "no work after hours")

	# out of wood (nothing is kept for building here)
	sim.timber.kept = 0
	sim.stockpile.amounts[&"wood"] = 0
	b.input.clear()
	_until_minute(sim, sim.balance.work_start_minute)
	for i: int in def.recipe_time * 3:
		sim.step()
	check(b.status == ProductionSystem.Status.NO_INPUT, "without wood it waits for it")

	# paused
	sim.stockpile.add(&"wood", 20)
	sim.submit(SetPausedCommand.new(b.id, true))
	var before := sim.stockpile.amount(&"planks")
	for i: int in def.recipe_time * 3:
		sim.step()
	check(b.status == ProductionSystem.Status.PAUSED and sim.stockpile.amount(&"planks") == before, "a paused building does not work")
	sim.submit(SetPausedCommand.new(b.id, false))
	for i: int in def.recipe_time * 3:
		sim.step()
	check(sim.stockpile.amount(&"planks") > before, "and works again when restarted")

	# demolishing gives the buffers back
	var stock_wood := sim.stockpile.amount(&"wood")
	var held: int = b.input.get(&"wood", 0)
	sim.buildings.demolish(b.id)
	check(sim.stockpile.amount(&"wood") >= stock_wood + held, "a demolished building returns the goods it held")


## In stock, at the hut and in the arms of the woodcutters.
func _all_wood(sim: Simulation, b: Building) -> int:
	var n: int = sim.stockpile.amount(&"wood") + b.output.get(&"wood", 0)
	for c: Citizen in sim.population.citizens.values():
		n += c.wood
	return n


func _woodcutter() -> void:
	var sim := _sim()
	var def: BuildingDef = sim.building_defs[&"woodcutter"]
	var b := _build(sim, &"woodcutter")
	var c := ProductionSystem.centre(b)
	_until_minute(sim, 0)
	var trees := sim.production.trees_in_radius(c, def.work_radius)
	check(trees > 5, "trees around the woodcutter (%d)" % trees)
	var cut: Array[int] = []
	sim.events.trees_removed.connect(func(cells: PackedInt32Array) -> void: cut.append_array(cells))
	var wood := _all_wood(sim, b)
	var lay := 1 if b.felled_tick >= 0 else 0  # cut down last evening, not cut up yet
	for i: int in GameCalendar.MINUTES_PER_DAY:
		sim.step()
	@warning_ignore("integer_division")
	var per_day := (sim.balance.work_end_minute - sim.balance.work_start_minute) / def.recipe_time
	# walking there and carrying the logs back takes the time of one tree
	@warning_ignore("integer_division")
	var made := (_all_wood(sim, b) - wood) / def.recipe_outputs[&"wood"]
	check(made == per_day or made == per_day - 1, "a day of work: about %d trees (%d)" % [per_day, made])
	check(cut.size() + lay - made == (1 if b.felled_tick >= 0 else 0) and sim.production.trees_in_radius(c, def.work_radius) == trees - cut.size(), "each of them gives two wood")
	per_day = cut.size()
	var first := cut[0]
	var map := sim.region
	@warning_ignore("integer_division")
	var d := Vector2(first % map.size + 0.5, first / map.size + 0.5).distance_to(c)
	check(d <= def.work_radius, "trees cut within the radius (%.1f m)" % d)

	# two woodcutters never cut the same tree
	var other := _build(sim, &"woodcutter")
	for i: int in 600:
		sim.step()
		if b.target >= 0 and b.target == other.target:
			check(false, "two woodcutters chose the same tree")
			break

	# trees grow back
	var grown: Array[int] = []
	sim.events.trees_grown.connect(func(cells: PackedInt32Array) -> void: grown.append_array(cells))
	for i: int in sim.balance.tree_regrow_days * GameCalendar.MINUTES_PER_DAY:
		sim.step()
	var back := 0
	var trodden := 0
	for i: int in per_day:
		back += 1 if grown.has(cut[i]) else 0
		@warning_ignore("integer_division")
		var built := sim.buildings.at(Vector2i(cut[i] % map.size, cut[i] / map.size)) != 0
		check(not (built and grown.has(cut[i])), "no tree grows into a hut")
		trodden += 1 if sim.paths.levels.has(cut[i]) or built else 0
	check(back > 0 and back + trodden >= per_day, "cut trees grow back after %d days, but not on a path or under a hut (%d + %d of %d)" % [sim.balance.tree_regrow_days, back, trodden, per_day])

	# no trees left in range
	var lonely := _sim(77)
	var w := _build(lonely, &"woodcutter")
	var cw := ProductionSystem.centre(w)
	for z: int in range(floori(cw.y) - 20, floori(cw.y) + 21):
		for x: int in range(floori(cw.x) - 20, floori(cw.x) + 21):
			if lonely.region.in_bounds(x, z):
				lonely.region.removed_trees[lonely.region.index(x, z)] = true
	_until_minute(lonely, lonely.balance.work_start_minute + 30)
	check(w.status == ProductionSystem.Status.NO_TREES, "without trees in range the woodcutter stands")


func _chain() -> void:
	# a settlement with no planks makes them from its own trees
	var sim := _sim()
	_build(sim, &"woodcutter")
	_build(sim, &"woodcutter")
	_build(sim, &"sawmill")
	sim.stockpile.amounts[&"wood"] = 0
	sim.stockpile.amounts[&"planks"] = 0
	for i: int in GameCalendar.MINUTES_PER_DAY * 2:
		sim.step()
	check(sim.stockpile.amount(&"planks") >= 6 and sim.stockpile.amount(&"wood") >= TimberReserve.USUAL - 4, "woodcutters + sawmill: planks from trees (%d), and wood is left for building (%d)" % [sim.stockpile.amount(&"planks"), sim.stockpile.amount(&"wood")])


func _save_load() -> void:
	var a := _sim()
	_build(a, &"woodcutter")
	_build(a, &"sawmill")
	_until_minute(a, a.balance.work_start_minute + 47)  # in the middle of cycles
	var b := _sim(5)
	b.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())) as Dictionary)
	for i: int in GameCalendar.MINUTES_PER_DAY * 4:
		a.step()
		b.step()
	check(a.stockpile.amounts == b.stockpile.amounts, "a loaded game produces exactly the same (%s / %s)" % [a.stockpile.amounts, b.stockpile.amounts])
	check(a.region.removed_trees == b.region.removed_trees, "and cuts and regrows the same trees")
