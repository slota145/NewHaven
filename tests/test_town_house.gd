extends "res://tests/test_pottery.gd"
## The town house: built from bricks, two families one above the other, wall to wall in a street where no two neighbours
## look alike, warm inside, and each family with dishes of its own.


func run() -> void:
	_street()
	_two_families()
	_goods()
	_neighbours_bow()


func _place(sim: Simulation, at: Vector2i, turn := 0) -> Building:
	return _finish(sim, sim.buildings.place(&"town_house", at, turn))


## Where a row of so many fits.
func _row(sim: Simulation, many: int, turn := 0) -> Vector2i:
	var size := sim.region.size
	@warning_ignore("integer_division")
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	var step := Vector2i(0, 7) if turn % 2 else Vector2i(7, 0)
	for r: int in range(8, size, 3):
		for x: int in range(-r, r + 1, 3):
			for z: int in range(-r, r + 1, 3 if absi(x) == r else maxi(r * 2, 1)):
				var fits := true
				for i: int in many:
					fits = fits and sim.buildings.check(&"town_house", camp + Vector2i(x, z) + step * i, turn) == BuildingSystem.Problem.NONE
				if fits:
					return camp + Vector2i(x, z)
	return Vector2i(-1, -1)


func _street() -> void:
	for turn: int in [0, 1]:
		var sim := _sim(2, 0)
		sim.setup.free_building = true
		var at := _row(sim, 3, turn)
		check(at.x >= 0, "room for a row of three (%d)" % turn)
		if at.x < 0:
			continue
		var step := Vector2i(0, 7) if turn else Vector2i(7, 0)
		var looks: Array[int] = []
		var stood := 0
		for i: int in 3:
			var b := _place(sim, at + step * i, turn)
			stood += int(b != null)
			if b:
				looks.append(TownModels.look_of(b))
				var door := b.door()
				check(sim.paths.can_stand(door.x, door.y), "one can stand before the door")
		check(stood == 3, "three wall to wall")
		check(stood == 3 and looks[0] != looks[1] and looks[1] != looks[2], "neighbours look different" + " %s" % [looks])
	var def: BuildingDef = _sim(1, 0).building_defs[&"town_house"]
	check(def.build_cost.get(&"bricks", 0) > 0, "it costs bricks")


## A town house with two families, or as many as came.
func _house() -> Array:
	var sim := _sim(4, 1)
	sim.stockpile.add(&"bread", 900)
	sim.setup.free_building = true
	_put(sim, &"storehouse")
	var home := _put(sim, &"town_house")
	for i: int in 30:
		if home == null or _families(sim, home.id).size() == 2:
			break
		_until(sim, sim.tick + 720)
	return [sim, home]


func _two_families() -> void:
	var made := _house()
	var sim: Simulation = made[0]
	var home: Building = made[1]
	var def: BuildingDef = sim.building_defs[&"town_house"]
	check(sim.population.dwellings_of(home.id).size() == 2, "two homes")
	var families := _families(sim, home.id)
	check(families.size() == 2, "two families" + " %s" % [families.size()])
	if families.size() < 2:
		return
	check(sim.chronicle.entries.filter(func(e: Dictionary) -> bool: return e["k"] == "first_town_house").size() == 1, "it is in the chronicle")
	var first := HomeLife.family(sim, home)
	check(first in families, "one of them looks after what is before the house")
	_until(sim, sim.tick + DAY * 2)
	if sim.calendar.season(sim.tick) != 3:
		var benches := families.filter(func(h: Household) -> bool: return HomeLife.has_bench(sim, h)).size()
		check(benches == 1, "one bench for the house" + " %s" % [benches])
	# everybody has a bed and a seat of their own, on the right floor
	var spots: Array[Vector3] = []
	for i: int in TownModels.EACH * 2:
		var high := TownModels.floor_of(i)
		for p: Vector3 in [TownModels.bed(i), TownModels.seat(i)]:
			var at := Vector3(p.x, high, p.y)
			check(TownModels.RECT.has_point(Vector2(p.x, p.y)), "inside the house (%d)" % i)
			check(not TownModels.upstairs(i) or p.y < TownModels.EDGE, "on the upper floor (%d)" % i)
			for o: Vector3 in spots:
				if o.distance_to(at) < 0.45:
					check(false, "not two in one place (%d)" % i)
	check(BuildingModels.finished(def, home, true) != null, "it can be drawn")


func _goods() -> void:
	var made := _house()
	var sim: Simulation = made[0]
	var home: Building = made[1]
	var families := _families(sim, home.id)
	if families.is_empty():
		check(false, "somebody lives there")
		return
	var c: Citizen = sim.population.citizens[families[0].members()[0]]
	check(sim.comforts.warm(c) == (sim.calendar.minute_of_day(sim.tick) < HomeComforts.WARM_UNTIL), "bricks keep warm in the morning")
	sim.comforts.glazed[home.id] = true
	check(sim.comforts.warm(c), "with glass the whole day")
	sim.stockpile.add(&"pots", HomeComforts.DISHES * 2 - 1)
	check(sim.comforts._wish(home) != &"pots", "dishes for one family are not enough for two")
	sim.stockpile.add(&"pots", 1)
	check(sim.comforts._wish(home) == &"pots", "dishes for both")
	_until(sim, sim.tick + DAY * 3)
	check(sim.comforts.dishes.has(home.id), "they were brought home")
	check(sim.stockpile.amount(&"pots") == 0, "all of them")


func _neighbours_bow() -> void:
	var sim := _sim(1, 0)
	sim.setup.free_building = true
	var at := _row(sim, 3)
	if at.x < 0:
		return
	var ids: Array[int] = []
	for i: int in 3:
		ids.append(_place(sim, at + Vector2i(7 * i, 0)).id)
	var view := BuildingsView.new()
	view._sim = sim
	check(view.town_neighbours(sim.buildings.buildings[ids[0]], 0) == ([ids[1], ids[2]] as Array[int]), "two to the right")
	check(view.town_neighbours(sim.buildings.buildings[ids[0]], 1).is_empty(), "nobody to the left")
	check(view.town_neighbours(sim.buildings.buildings[ids[1]], 1) == ([ids[0]] as Array[int]), "one to the left")
	view.free()
