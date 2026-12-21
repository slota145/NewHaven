extends "res://tests/test_base.gd"
## Workforce (M6): only real grown-ups work, no people = no production, fair automatic staffing,
## places and priorities set by the player, jobs kept, nearest workers first, orders during a pause, saving.


func run() -> void:
	_no_people()
	_fair_share()
	_priorities()
	_changes()
	_nearest()
	_pause_orders()
	_save_load()


func _sim(families: int, children: int = 0, seed: int = 1234) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = seed
	setup.starting_families = families
	setup.starting_children = children
	setup.free_building = true
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


## A finished building at a free spot, searching from the given row down.
func _build(sim: Simulation, def_id: StringName, from_z: int = 0) -> Building:
	for z: int in range(from_z, 118, 2):
		for x: int in range(0, 118, 2):
			if sim.buildings.check(def_id, Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				var id := sim.buildings.place(def_id, Vector2i(x, z), 0)
				var b: Building = sim.buildings.buildings[id]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": id}})
				return b
	return null


func _steps(sim: Simulation, n: int) -> void:
	for i: int in n:
		sim.step()


## The numbers in the buildings match the people's jobs, nobody is over the limit, no child works.
func _consistent(sim: Simulation) -> bool:
	for id: int in sim.buildings.buildings:
		var b: Building = sim.buildings.buildings[id]
		if sim.workforce.workers_of(id).size() != b.workers or b.workers > sim.workforce.places(b):
			return false
	for id: int in sim.population.citizens:
		var c: Citizen = sim.population.citizens[id]
		if c.workplace_id and (c.stage == Citizen.Stage.CHILD or not sim.buildings.buildings.has(c.workplace_id)):
			return false
	return true


func _no_people() -> void:
	var sim := _sim(0)
	sim.stockpile.add(&"wood", 50)
	var planks := sim.stockpile.amount(&"planks")
	var b := _build(sim, &"sawmill")
	_steps(sim, 700)
	check(b.workers == 0 and b.status == ProductionSystem.Status.NO_WORKERS, "no people: the sawmill has no workers")
	check(sim.stockpile.amount(&"planks") == planks, "no people = no production")
	sim.population.add_settlers(2, 0)
	sim.workforce.mark_changed()
	_steps(sim, 1440)
	check(b.workers == 3 and sim.stockpile.amount(&"planks") > planks, "people came: it works")


func _fair_share() -> void:
	var sim := _sim(2, 2)  # 4 grown-ups and 2 children
	var a := _build(sim, &"sawmill")
	var b := _build(sim, &"sawmill")
	sim.step()
	check(a.workers + b.workers == 4 and absi(a.workers - b.workers) == 0, "4 people, two sawmills: 2 and 2")
	var c := _build(sim, &"woodcutter")
	sim.step()
	check(a.workers >= 1 and b.workers >= 1 and c.workers >= 1 and a.workers + b.workers + c.workers == 4,
		"a new building gets a hand from the others (%d, %d, %d)" % [a.workers, b.workers, c.workers])
	check(sim.workforce.unemployed() == 0 and sim.workforce.vacancies() == 4, "nobody idle, 4 places empty")
	check(_consistent(sim), "children do not work, numbers match")
	# the children grow up and take the empty places
	_steps(sim, 9 * GameCalendar.MINUTES_PER_DAY)
	check(sim.workforce.hands() == 6 and a.workers + b.workers + c.workers == 6, "grown children start working")
	check(_consistent(sim), "still consistent")


func _priorities() -> void:
	var sim := _sim(2)
	var a := _build(sim, &"sawmill")
	var b := _build(sim, &"sawmill")
	var high := WorkforceSystem.Priority.HIGH
	var low := WorkforceSystem.Priority.LOW
	sim.submit(SetWorkersCommand.new(b.id, 3, high))
	sim.step()
	check(b.workers == 3 and a.workers == 1, "high priority is staffed first")
	sim.submit(SetWorkersCommand.new(b.id, 3, low))
	sim.step()
	check(a.workers == 3 and b.workers == 1, "low priority gets what is left")
	sim.submit(SetWorkersCommand.new(a.id, 0, high))
	_steps(sim, 2)
	check(a.workers == 0 and b.workers == 3 and a.status == ProductionSystem.Status.CLOSED, "0 places closes the building")
	check(not (a.status as ProductionSystem.Status) in ProductionSystem.PROBLEMS, "which is no problem to mark")
	sim.submit(SetWorkersCommand.new(a.id, 99, 99))
	sim.step()
	check(a.wanted_workers == 3 and a.priority == high, "orders are kept within limits")


func _changes() -> void:
	var sim := _sim(3)
	var a := _build(sim, &"sawmill")
	var b := _build(sim, &"woodcutter")
	sim.step()
	var team := sim.workforce.workers_of(a.id)
	_build(sim, &"house_small")
	_steps(sim, 300)
	check(sim.workforce.workers_of(a.id) == team, "people keep their jobs")
	sim.submit(SetPausedCommand.new(a.id, true))
	sim.step()
	check(a.workers == 0 and b.workers == 2 and sim.workforce.unemployed() == 4, "a paused building lets its people go")
	sim.submit(SetPausedCommand.new(a.id, false))
	sim.step()
	check(a.workers == 3, "and hires again")
	sim.submit(DemolishCommand.new(a.id))
	sim.step()
	check(sim.workforce.unemployed() == 4 and _consistent(sim), "a demolished building frees its people")


func _nearest() -> void:
	var sim := _sim(2)
	var far := _build(sim, &"house_small", 0)
	var near := _build(sim, &"house_small", 60)
	_steps(sim, 60)
	check(sim.population.homeless().is_empty(), "both families have homes")
	var w := _build(sim, &"woodcutter", near.origin.y)
	sim.step()
	var ok := w.workers == 2
	for c: Citizen in sim.workforce.workers_of(w.id):
		ok = ok and sim.population.home_of(c) == near
	check(ok and far != near, "those who live nearest get the job")


func _pause_orders() -> void:
	var sim := _sim(2)
	var a := _build(sim, &"sawmill")
	sim.step()
	var tick := sim.tick
	sim.submit(SetWorkersCommand.new(a.id, 1, 1))
	sim.apply_commands()
	check(sim.tick == tick and a.workers == 1, "orders given during a pause work at once, time stands")


func _save_load() -> void:
	var a := _sim(3, 3)
	_build(a, &"house_medium")
	_build(a, &"woodcutter")
	var s := _build(a, &"sawmill")
	a.submit(SetWorkersCommand.new(s.id, 2, WorkforceSystem.Priority.HIGH))
	_steps(a, 500)
	var b := _sim(1, 0, 9)
	b.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())) as Dictionary)
	var sb: Building = b.buildings.buildings[s.id]
	check(sb.wanted_workers == 2 and sb.priority == WorkforceSystem.Priority.HIGH, "places and priority are saved")
	_steps(a, 3 * GameCalendar.MINUTES_PER_DAY)
	_steps(b, 3 * GameCalendar.MINUTES_PER_DAY)
	# both through JSON once more: it turns whole numbers into floats (10 -> 10.0)
	check(JSON.parse_string(JSON.stringify(a.to_dict())) == JSON.parse_string(JSON.stringify(b.to_dict())), "a loaded game goes on exactly the same")
