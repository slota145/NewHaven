extends "res://tests/test_base.gd"
## Daily life (M7): ways around obstacles, going to work and home, children near home, the camp,
## paths trodden by walking, saving in the middle of a walk.


func run() -> void:
	_ways()
	_walks()
	_workday()
	_moving_house()
	_worn_paths()
	_obstacles()
	_save_load()
	await _view()


func _sim(families: int = 2, children: int = 2) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.starting_families = families
	setup.starting_children = children
	setup.free_building = true
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


## A finished building near the campfire's side of the river.
func _build(sim: Simulation, def_id: StringName, from: Vector2i = Vector2i(26, 30)) -> Building:
	for z: int in range(from.y, 110, 3):
		for x: int in range(from.x, 78, 3):
			if sim.buildings.check(def_id, Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(def_id, Vector2i(x, z), 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _until(sim: Simulation, hour: int, minute: int = 0) -> void:
	sim.step()
	while sim.calendar.minute_of_day(sim.tick) != hour * 60 + minute:
		sim.step()


func _same(a: Simulation, b: Simulation) -> bool:
	return JSON.parse_string(JSON.stringify(a.to_dict())) == JSON.parse_string(JSON.stringify(b.to_dict()))


func _ways() -> void:
	var sim := _sim()
	var b := _build(sim, &"sawmill")
	var map := sim.region
	var mid := b.origin + b.size / 2
	var from := sim.paths.nearest_free(b.origin.x - 2, mid.y)
	var to := sim.paths.nearest_free(b.origin.x + b.size.x + 1, mid.y)
	var way := sim.paths.route(from, to)
	var through := false
	var jumps := false
	for i: int in way.size():
		through = through or sim.paths.is_blocked(way[i])
		if i > 0:
			jumps = jumps or Walk.centre(way[i], map.size).distance_to(Walk.centre(way[i - 1], map.size)) > 1.5
	check(way.size() > b.size.x and way[0] == from and way[-1] == to, "a way around the building")
	check(not through and not jumps, "not through walls, cell by cell")
	sim.buildings.demolish(b.id)
	check(sim.paths.route(from, to).size() < way.size(), "shorter once the building is gone")
	for r: int in 4:
		b.rotation = r
		check(not b.rect().has_point(b.door()) and b.rect().grow(1).has_point(b.door()), "door cell outside, rotation %d" % r)


func _walks() -> void:
	var sim := _sim()
	var way := PackedInt32Array([1000, 1001, 1002, 1002 + sim.region.size + 1])
	var w := sim.paths.walk(way, 50)
	check(w.progress(0.0) == 0.0 and w.progress(9999.0) == 3.0, "waits at the start, stays at the end")
	var last := -1.0
	var ok := true
	for i: int in 100:
		var p := w.progress(50.0 + i * 0.1)
		ok = ok and p >= last
		last = p
	check(ok and is_equal_approx(w.progress(50.0 + w.times[2] / 100.0), 2.0), "moves steadily forward")
	check(w.point(0.5, sim.region.size).is_equal_approx(
		(Walk.centre(1000, sim.region.size) + Walk.centre(1001, sim.region.size)) * 0.5), "half way between two cells")


func _workday() -> void:
	var sim := _sim(3, 3)
	_build(sim, &"house_large")
	_build(sim, &"house_large")
	_build(sim, &"house_large")
	var mill := _build(sim, &"sawmill")
	var cutter := _build(sim, &"woodcutter")
	_until(sim, 3)
	check(sim.population.homeless().is_empty() and sim.routine.tents.is_empty(), "everyone has a house, no tents left")
	var home := true
	for id: int in sim.population.citizens:
		var c: Citizen = sim.population.citizens[id]
		home = home and not c.outside() and c.act == Citizen.Act.HOME and c.cell == sim.routine.home_cell(c)
	check(home, "at 3:00 everyone is at home")
	var walked := false
	while sim.calendar.minute_of_day(sim.tick) != 6 * 60 + 1:
		sim.step()
		for c: Citizen in sim.workforce.workers_of(mill.id):
			walked = walked or c.walk != null
	var there := sim.workforce.workers_of(mill.id).size() == 3
	for c: Citizen in sim.workforce.workers_of(mill.id):
		there = there and c.walk == null and c.act == Citizen.Act.WORK and c.cell == sim.routine.door_cell(mill)
	check(walked and there, "the sawmill's people walk there before 6:00 and are in time")
	var chopping := false
	var play := false
	var near := true
	while sim.calendar.minute_of_day(sim.tick) != 12 * 60:
		sim.step()
		for c: Citizen in sim.workforce.workers_of(cutter.id):
			if c.act == Citizen.Act.CHOP and c.walk == null and cutter.target >= 0:
				chopping = chopping or Walk.centre(c.cell, sim.region.size).distance_to(
					Walk.centre(cutter.target, sim.region.size)) < 1.5
		for id: int in sim.population.citizens:
			var c: Citizen = sim.population.citizens[id]
			if c.stage == Citizen.Stage.CHILD and c.outside():
				play = true
				# (some go to look at the sea)
				near = near and c.act == Citizen.Act.WATCH or near and Walk.centre(c.cell, sim.region.size).distance_to(
					Walk.centre(sim.routine.home_cell(c), sim.region.size)) < 16.0
	check(chopping, "woodcutters stand by the tree they cut")
	check(play and near, "children play outside, near home")


func _moving_house() -> void:
	var sim := _sim(2, 0)
	sim.step()
	check(sim.routine.campfire >= 0 and sim.routine.tents.size() == 2, "families without a house have tents")
	var spots: Array = sim.routine.tents.values()
	check(spots[0] != spots[1], "each its own")
	# building on the camp moves it
	var fire := sim.routine.campfire
	@warning_ignore("integer_division")
	var origin := Vector2i(fire % sim.region.size, fire / sim.region.size) - Vector2i(2, 2)
	sim.setup.free_building = true
	check(sim.buildings.place(&"house_small", origin, 0) != 0, "one can build on the camp")
	for i: int in 200:
		sim.step()
	check(sim.routine.campfire != fire and sim.routine.campfire >= 0 and sim.routine.tents.size() == 2, "it moves aside")
	var first: Citizen = sim.population.citizens.values()[0]
	var b := _build(sim, &"house_small")
	_until(sim, 2)
	check(b != null and first.cell == sim.routine.home_cell(first), "after moving in people sleep in the new house")


func _worn_paths() -> void:
	var sim := _sim(3, 0)
	for i: int in 3:
		_build(sim, &"house_small")
	var mill := _build(sim, &"sawmill", Vector2i(26, 45))
	for i: int in 6:
		_until(sim, 12)
	check(sim.paths.levels.size() > 5, "after 6 days there are paths (%d cells)" % sim.paths.levels.size())
	var door := sim.routine.door_cell(mill)
	check(sim.paths.levels.get(door, 0) == 2, "the ground at the sawmill's door is beaten")
	check(sim.paths.cell_time(door) < sim.terrain_defs[sim.region.terrain_id(door % sim.region.size, floori(door / float(sim.region.size)))].move_cost, "and faster to walk")
	var dry := true
	for cell: int in sim.paths.wear:
		dry = dry and not sim.paths.is_water(cell) and not sim.paths.is_blocked(cell)
	check(dry, "no marks on water or under buildings")
	sim.population.citizens.clear()
	sim.population.households.clear()
	sim.workforce.mark_changed()
	for i: int in PathGrid.MAX_WEAR / sim.balance.wear_regrow_unused + 1:
		sim.paths.on_midnight()
	check(sim.paths.wear.is_empty() and sim.paths.levels.is_empty(), "unused paths grow over")


func _obstacles() -> void:
	var sim := _sim(1, 0)
	_until(sim, 9)
	var c: Citizen = sim.population.citizens.values()[0]
	var from := c.cell
	@warning_ignore("integer_division")
	var p := Vector2i(from % sim.region.size, from / sim.region.size)
	var placed := false
	for x: int in range(p.x + 3, p.x + 30):
		var to := sim.region.index(x + 14, p.y)
		if sim.paths.is_blocked(to) or sim.buildings.check(&"house_small", Vector2i(x, p.y - 3), 0) != BuildingSystem.Problem.NONE:
			continue
		var way := sim.paths.route(from, to)
		c.walk = sim.paths.walk(way, sim.tick)
		c.act = Citizen.Act.STROLL
		c.until_tick = c.walk.arrive_tick
		sim.buildings.place(&"house_small", Vector2i(x, p.y - 3), 0)
		placed = true
		break
	var clear := true
	for i: int in 200:
		if c.walk:
			for cell: int in c.walk.cells:
				clear = clear and not sim.paths.is_blocked(cell)
		clear = clear and not sim.paths.is_blocked(c.cell)
		sim.step()
	check(placed and clear, "a new building in the way: people go around")


func _save_load() -> void:
	var a := _sim(3, 2)
	_build(a, &"house_small")
	_build(a, &"sawmill")
	_build(a, &"woodcutter")
	for i: int in 3:
		_until(a, 5, 57)
	var walking := 0
	while walking == 0:
		a.step()
		for id: int in a.population.citizens:
			walking += 1 if a.population.citizens[id].walk else 0
	var b := _sim(1, 0)
	b.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())) as Dictionary)
	check(_same(a, b), "saved in the middle of a walk (%d walking)" % walking)
	for i: int in 3 * GameCalendar.MINUTES_PER_DAY:
		a.step()
		b.step()
	check(_same(a, b), "and goes on exactly the same, paths included")


func _view() -> void:
	var sim := _sim(2, 3)
	_until(sim, 10)
	var view: Node3D = (load("res://src/view/citizens/citizens_view.gd") as GDScript).new()
	root.add_child(view)
	view.setup(sim, null, null)
	await wait_frames(2)
	var outside := 0
	var kid: Citizen = null
	for id: int in sim.population.citizens:
		var c: Citizen = sim.population.citizens[id]
		outside += 1 if c.outside() else 0
		if c.stage == Citizen.Stage.CHILD:
			kid = c
	check(outside > 0 and view.shown == outside, "everyone outside is drawn, nobody else (%d)" % outside)
	var now: float = view.size_of(kid, kid.birth_tick)
	var later: float = view.size_of(kid, kid.birth_tick + 7.0 * GameCalendar.MINUTES_PER_DAY)
	check(now < 0.5 and later > now + 0.3 and later < 0.95, "a child grows (%.2f -> %.2f)" % [now, later])
	kid.stage = Citizen.Stage.ADULT
	check(view.size_of(kid, 0.0) >= 0.95, "a grown-up is taller")
	view.queue_free()
	await wait_frames(1)
