extends "res://tests/test_base.gd"
## Winter coats from the tailor, and the light penalty for the cold: never in the first winter, never for children, only
## outdoors, and the campfire helps. Also saves.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_tailor()
	_cold()
	_fire()
	_first_winter()
	_saves()
	_work()


func _sim() -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = 1234
	setup.free_building = true
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.stockpile.add(&"bread", 1900)
	return sim


## To the morning (05:00) of the first day of a winter: 0 = the first one.
func _to_winter(sim: Simulation, year: int) -> void:
	var to := (sim.calendar.days_per_year() * year + sim.calendar.days_per_season * 3) * DAY + 5 * 60
	for c: Citizen in sim.population.citizens.values():
		c.until_tick += to - sim.tick
		if c.walk:
			c.walk = null
			c.until_tick = 0
	sim.tick = to


func _build(sim: Simulation, id: StringName) -> Building:
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	for r: int in range(9, 60, 3):
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			if sim.buildings.check(id, at, 0) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(id, at, 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _kinds(sim: Simulation) -> Array:
	return sim.chronicle.entries.map(func(e: Dictionary) -> String: return e["k"])


func _tailor() -> void:
	var sim := _sim()
	_build(sim, &"storehouse")
	_build(sim, &"tailor")
	sim.stockpile.add_all({&"hide": 12, &"leather": 12} as Dictionary[StringName, int])
	var most := 0
	for i: int in DAY * 5:
		sim.step()
		most = maxi(most, sim.population.citizens.values().filter(func(c: Citizen) -> bool: return c.act == Citizen.Act.COAT and c.walk != null).size())
	var n := sim.coats.count()
	check(n.x >= n.y - 1 and n.y >= 6, "all grown-ups have coats: %s" % n)
	check(most > 0 and most <= WearSystem.AT_ONCE, "they come a few at a time: %d" % most)
	check(sim.stockpile.amount(&"coat") > 0, "the others go to the store")
	check("all_warm" in _kinds(sim) and ("first_coat_f" in _kinds(sim) or "first_coat_m" in _kinds(sim)), "the chronicle tells it")


func _cold() -> void:
	var sim := _sim()
	var warm := _sim()
	_to_winter(sim, 1)
	_to_winter(warm, 1)
	for c: Citizen in warm.population.citizens.values():
		c.coat_until = 1 << 40
	var grown: Citizen = null
	for c: Citizen in sim.population.citizens.values():
		if c.stage == Citizen.Stage.CHILD:
			check(not sim.coats.cold(c), "children are never cold")
		else:
			grown = c
	check(sim.coats.cold(grown) and is_equal_approx(sim.routine.pace(grown), sim.balance.cold_pace), "without a coat slower")
	grown.shoes_until = 1 << 40
	check(sim.routine.pace(grown) > 1.0, "good shoes make up for it")
	grown.shoes_until = 0
	grown.warm_until = sim.tick + 10
	check(is_equal_approx(sim.routine.pace(grown), 1.0), "warm after the fire")
	# the same work outdoors with and without coats
	var works: Array[int] = []
	for s: Simulation in [sim, warm]:
		var b := _build(s, &"quarry")
		if b == null:
			b = _build(s, &"sawmill")
			s.stockpile.add(&"wood", 100)
		var def: BuildingDef = s.building_defs[b.def_id]
		check(CoatSystem.outdoors(def), "%s is outdoors" % b.def_id)
		b.workers = def.workers
		for good: StringName in def.recipe_inputs:
			b.input[good] = 1000
		var done := 0
		for c: Citizen in s.population.citizens.values():
			c.warm_until = 0
			if c.stage != Citizen.Stage.CHILD and s.workforce.workers_of(b.id).size() < 2:
				c.workplace_id = b.id
				s.workforce._forget_teams()
		for i: int in 400:
			s.tick += 1
			s.coats.step()
			done += s.production._hands(b, def)
		works.append(done)
	var share := float(works[0]) / works[1]
	check(share > 0.85 and share < 0.97, "a little less work: %.2f" % share)
	check(not CoatSystem.outdoors(defs.buildings[&"bakery"]) and not CoatSystem.outdoors(defs.buildings[&"tailor"]), "nobody is cold at the oven")


func _fire() -> void:
	var sim := _sim()
	_to_winter(sim, 1)
	var most := 0
	var been: Dictionary[int, bool] = {}
	var places_twice := false
	for i: int in DAY:
		sim.step()
		var at: Dictionary[int, bool] = {}
		var n := 0
		for c: Citizen in sim.population.citizens.values():
			if c.act == Citizen.Act.WARM:
				n += 1
				var cell := c.walk.cells[-1] if c.walk else c.cell
				places_twice = places_twice or at.has(cell)
				at[cell] = true
				if c.walk == null:
					been[c.id] = true
					if sim.coats.cold(c):
						check(false, "at the fire nobody is cold")
						return
		most = maxi(most, n)
	check(sim.routine.fire_burns(), "the fire burns")
	check(been.size() >= 3 and most <= CoatSystem.AT_FIRE, "people warm up, at most %d at once (%d in all)" % [most, been.size()])
	check(not places_twice, "each at an own place")
	check("cold_winter" in _kinds(sim), "the chronicle warns")


func _first_winter() -> void:
	var sim := _sim()
	_to_winter(sim, 0)
	for i: int in DAY:
		sim.step()
		for c: Citizen in sim.population.citizens.values():
			if sim.coats.cold(c) or c.act == Citizen.Act.WARM:
				check(false, "nobody is cold in the first winter")
				return
	check("first_winter" in _kinds(sim) and "cold_winter" not in _kinds(sim), "the first winter is easy")


func _saves() -> void:
	var sim := _sim()
	_to_winter(sim, 1)
	sim.stockpile.add(&"coat", 3)
	for i: int in DAY / 2:
		sim.step()
	check(sim.coats.count().x == 3, "three coats from the store")
	var text := JSON.stringify(sim.to_dict())
	var one := _sim()
	var two := _sim()
	one.from_dict(JSON.parse_string(text))
	two.from_dict(JSON.parse_string(text))
	check(JSON.stringify(JSON.parse_string(JSON.stringify(one.to_dict()))) == JSON.stringify(JSON.parse_string(text)), "the same after loading")
	for i: int in 600:
		one.step()
		two.step()
	check(JSON.stringify(one.to_dict()) == JSON.stringify(two.to_dict()), "and goes on alike")
	var old: Dictionary = JSON.parse_string(text)
	old.erase("coats")
	for c: Dictionary in old["population"]["citizens"]:
		c.erase("coat")
		c.erase("warm")
	var three := _sim()
	three.from_dict(old)
	three.step()
	check(three.coats.count().x == 0, "an old save loads")


## The tailor's yard: what lies there is what there is; everybody has a place; the pieces of clothes are there.
func _work() -> void:
	var b := Building.new()
	b.def_id = &"tailor"
	b.output = {&"coat": 4}
	b.input = {&"hide": 2, &"leather": 3}
	var shown := func(what: StringName) -> int: return LeatherWork.things(b, 0.3, false, 0.0).filter(func(t: Array) -> bool: return t[0] == what).size()
	check(shown.call(&"coat_hanging") == 4 and shown.call(&"hide_roll") == 2 and shown.call(&"leather_sheet") == 3 and shown.call(&"hide_cut") == 0, "as many as there are")
	var def: BuildingDef = defs.buildings[&"tailor"]
	var walls := BuildingModels.covered(def)
	for turn: int in 2:
		for i: int in 20:
			var at := LeatherWork.place(&"tailor", turn, i / 20.0)
			var p := Vector2(at.x, at.y)
			check(Rect2(-Vector2(def.footprint) * 0.5, def.footprint).has_point(p) and not walls.grow(0.2).has_point(p), "outside, on the plot")
			var pose := LeatherWork.pose(&"tailor", turn, i / 20.0, i * 0.77)
			check(LeatherWork.sits(pose) == (turn == 0), "the first one sits")
			for thing: Array in LeatherWork.in_hands(i / 20.0, pose) if turn == 0 else []:
				check((thing[1] as Transform3D).origin.length() < 2.3, "within reach")
	for i: int in PersonMeshes.WINTER.size():
		check(PersonMeshes.winter_piece(i) != null and PersonMeshes.winter_piece(i).get_surface_count() == 1, "%s is there" % PersonMeshes.WINTER[i])
	for i: int in PersonMeshes.OUTFITS.size():
		if PersonMeshes.goes_over(PersonMeshes.OUTFITS[i]):
			check(PersonMeshes.winter_piece(PersonMeshes.OVER + i).get_surface_count() == 1, "%s over the coat" % PersonMeshes.OUTFITS[i])
