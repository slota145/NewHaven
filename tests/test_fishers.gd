extends "res://tests/test_base.gd"
## Fisher's hut: only near water, rods at the edge of it and rowing boats out on it, a day of its people,
## fish as food from the first day, building over the water, saves.

const DAY := GameCalendar.MINUTES_PER_DAY


func run() -> void:
	_places()
	_day()
	_blocked_water()
	_food()
	_save_load()
	await _view()


func _sim(seed := 1234, size := 192) -> Simulation:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = seed
	setup.region_size = size
	setup.starting_families = 3
	setup.starting_children = 1
	return Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)


## Builds a hut where two boats fit, near the camp.
func _hut(sim: Simulation) -> Building:
	var def: BuildingDef = sim.building_defs[&"fisher_hut"]
	var camp := _pos(sim, sim.routine.campfire)
	for reach: int in range(6, 90, 4):
		for z: int in range(-reach, reach + 1, 4):
			for x: int in range(-reach, reach + 1, 4):
				var at := camp + Vector2i(x, z)
				if maxi(absi(x), absi(z)) < reach - 3 or sim.buildings.check(&"fisher_hut", at, 0) != BuildingSystem.Problem.NONE:
					continue
				if sim.buildings.grounds_at(def, at, 0).boats < 2:
					continue
				var b: Building = sim.buildings.buildings[sim.buildings.place(&"fisher_hut", at, 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


func _pos(sim: Simulation, cell: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(cell % sim.region.size, cell / sim.region.size)


func _places() -> void:
	var good := 0
	var both := 0
	var ok := true
	var none := 0
	var slowest := 0
	var hint := 0
	for seed: int in [1234, 7, 42]:
		var sim := _sim(seed)
		sim.step()
		sim.setup.free_building = true
		var def: BuildingDef = sim.building_defs[&"fisher_hut"]
		for z: int in range(0, sim.region.size - 8, 12):
			for x: int in range(0, sim.region.size - 8, 12):
				var from := Time.get_ticks_usec()
				var problem := sim.buildings.check(&"fisher_hut", Vector2i(x, z), 0)
				slowest = maxi(slowest, Time.get_ticks_usec() - from)
				if problem == BuildingSystem.Problem.NO_WATER:
					none += 1
				if problem != BuildingSystem.Problem.NONE:
					continue
				good += 1
				from = Time.get_ticks_usec()
				var g := sim.buildings.grounds_at(def, Vector2i(x, z), 0)
				hint = maxi(hint, Time.get_ticks_usec() - from)
				both += 1 if g.boats else 0
				ok = ok and g.places.size() >= FishingGrounds.FEWEST_PLACES
				for p: Vector4i in g.places:
					ok = ok and sim.paths.can_stand(p.x, p.y) and sim.region.is_water(p.x + p.z, p.y + p.w)
				for cell: int in g.waters:
					var shore := sim.region.index(g.landing.x, g.landing.y)
					var way := g.way(sim, shore, cell)
					ok = ok and way.size() > 3 and way[0] == shore and way[-1] == cell
					for i: int in range(1, way.size()):
						ok = ok and sim.paths.is_water(way[i])
					var home := g.way(sim, cell, shore)
					ok = ok and home.size() == way.size() and home[-1] == shore
	check(good > 20 and none > 100, "huts stand near water only (%d places, %d too far from it)" % [good, none])
	check(both * 2 > good, "most have room for boats (%d)" % both)
	check(ok, "rods on dry ground at the water, boats go over water there and back")
	print("     slowest check %.1f ms, with boats %.1f ms" % [slowest / 1000.0, hint / 1000.0])


func _day() -> void:
	var sim := _sim()
	sim.step()
	sim.setup.free_building = true
	var b := _hut(sim)
	check(b != null, "a hut with two boats can be built")
	if b == null:
		return
	var g := sim.routine.grounds(b)
	var rods: Dictionary[int, bool] = {}
	var rows := 0
	var out := 0
	var trips := 0
	var catches := 0
	var twice := false
	var wrong := false
	var was: Dictionary[int, int] = {}
	var held: Dictionary[int, int] = {}
	var brought := 0
	var unloads := 0
	var most := 0
	var honest := true
	var before := 0
	for i: int in DAY * 3:
		sim.step()
		var stands: Dictionary[int, bool] = {}
		var landed := 0
		for id: int in sim.population.citizens:
			var fish: int = sim.population.citizens[id].fish
			landed += maxi(held.get(id, 0) - fish, 0)
			most = maxi(most, fish)
			held[id] = fish
		var there: int = b.output.get(&"fish", 0)
		# more fish in the hut only when somebody has just brought them
		honest = honest and there - before <= landed
		before = there
		brought += landed
		for c: Citizen in sim.workforce.workers_of(b.id):
			if c.act == Citizen.Act.FISH and c.walk == null:
				twice = twice or stands.has(c.cell)
				stands[c.cell] = true
				rods[c.cell] = true
				wrong = wrong or sim.paths.is_water(c.cell)
			elif c.act == Citizen.Act.BOAT and sim.paths.is_water(c.cell):
				rows += 1 if c.walk else 0
				out += 0 if c.walk else 1
				wrong = wrong or (c.walk == null and c.cell not in g.waters)
			if c.act == Citizen.Act.UNLOAD and was.get(c.id, 0) == Citizen.Act.BOAT:
				unloads += 1
			if c.act == Citizen.Act.CATCH and was.get(c.id, 0) != Citizen.Act.CATCH:
				catches += 1
				trips += 1 if was.get(c.id, 0) == Citizen.Act.UNLOAD else 0
			was[c.id] = c.act
	check(rods.size() >= 2 and not twice, "people fish with rods, each at a place of their own (%d places)" % rods.size())
	check(rows > 0 and out > 100 and trips >= 4 and not wrong, "boats row out, stay and come back (%d trips)" % trips)
	check(unloads >= trips and most >= 2, "they unload the boats at the landing (%d times, up to %d fish)" % [unloads, most])
	check(honest and brought > 20, "fish come only when somebody brings them (%d in 3 days)" % brought)
	check(catches > trips, "what they catch they bring to the hut (%d times)" % catches)
	var fish := sim.stockpile.amount(&"fish") + int(b.output.get(&"fish", 0))
	check(b.output.get(&"fish", 0) > 0 or fish > 0, "there are fish (%d after 3 days, stock and hut)" % fish)
	while sim.calendar.minute_of_day(sim.tick) != 23 * 60:
		sim.step()
	var ashore := true
	for c: Citizen in sim.workforce.workers_of(b.id):
		ashore = ashore and c.act != Citizen.Act.BOAT and not sim.paths.is_water(c.cell)
	check(ashore, "at 23:00 nobody is left on the water")
	while sim.calendar.minute_of_day(sim.tick) != 0:
		sim.step()
	var home := true
	for c: Citizen in sim.workforce.workers_of(b.id):
		home = home and not c.outside()
	check(home, "and by midnight all fishers are at home, also those who took a long walk")


## A pier over the water where they fish, the hut taken down while boats are out.
func _blocked_water() -> void:
	var sim := _sim()
	sim.step()
	sim.setup.free_building = true
	var b := _hut(sim)
	var sailor := _wait_for_boat(sim, b)
	check(sailor != null, "somebody is out with a boat")
	if sailor == null:
		return
	sim.buildings.demolish(b.id)
	for i: int in DAY:
		sim.step()
	check(not sim.paths.is_water(sailor.cell) or sailor.walk != null, "with the hut gone they come ashore")


func _wait_for_boat(sim: Simulation, b: Building) -> Citizen:
	for i: int in DAY * 2:
		sim.step()
		for c: Citizen in sim.workforce.workers_of(b.id):
			if c.act == Citizen.Act.BOAT and c.walk == null and sim.paths.is_water(c.cell):
				return c
	return null


func _food() -> void:
	var sim := _sim()
	sim.step()
	check(&"fish" in sim.balance.foods and &"bread" in sim.balance.foods, "fish and bread are food")
	var def: BuildingDef = sim.building_defs[&"fisher_hut"]
	check(sim.stockpile.has_all(def.build_cost), "a hut can be built with what settlers bring")
	sim.stockpile.take_all({&"bread": sim.stockpile.amount(&"bread")})
	sim.stockpile.add(&"fish", 100)
	var need := sim.food.daily_need()
	for i: int in DAY:
		sim.step()
	check(sim.food.hungry_families() == 0 and sim.stockpile.amount(&"fish") <= 100 - floori(need), "a settlement can live on fish alone")


func _save_load() -> void:
	var sim := _sim()
	sim.step()
	sim.setup.free_building = true
	var b := _hut(sim)
	if _wait_for_boat(sim, b) == null:
		check(false, "somebody is out to be saved")
		return
	var other := _sim()
	other.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())) as Dictionary)
	for i: int in DAY:
		sim.step()
		other.step()
	check(_same(sim, other), "a game saved with a boat out goes on the same")


func _same(a: Simulation, b: Simulation) -> bool:
	return JSON.stringify(JSON.parse_string(JSON.stringify(a.to_dict()))) == JSON.stringify(JSON.parse_string(JSON.stringify(b.to_dict())))


## Everything about them is drawn: boats out and at the landing, rods, lines.
func _view() -> void:
	var sim := _sim()
	sim.step()
	sim.setup.free_building = true
	var b := _hut(sim)
	var good := true
	for i: int in 3:
		for id: StringName in [&"pole", &"line", &"bobber", &"caught", &"oar", &"rowboat", &"rowboat_out", &"fish", &"basket", &"fish_grey", &"fish_red"]:
			good = good and CitizenMeshes.load_of(id) != null and CitizenMeshes.load_of(id).get_surface_count() == 1
	check(good and b != null, "rods, boats, oars and baskets of fish have a shape")
	var view: Node3D = (load("res://src/view/citizens/citizens_view.gd") as GDScript).new()
	root.add_child(view)
	view.setup(sim, null, null)
	await wait_frames(2)
	check(view._load_counts.get(&"rowboat", 0) == 2, "both boats lie at the landing before anybody is out")
	var sailor := _wait_for_boat(sim, b)
	await wait_frames(2)
	check(sailor != null and view._load_counts.get(&"rowboat", 0) + view._load_counts.get(&"rowboat_out", 0) == 2,
		"and there are still two when somebody is out")
	check(view._load_counts.get(&"line", 0) > 0 and view._load_counts.get(&"line", 0) == view._load_counts.get(&"pole", 0), "every rod has a line")
	view.free()
