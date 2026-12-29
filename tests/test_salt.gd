extends "res://tests/test_farming.gd"
## The salt works, the treasure of the islands: only there and only by the sea; salt from wood and sea water, salted fish and
## sauerkraut with the salt that is already at hand, more cheese from the same milk, and how the salt makers work.


func run() -> void:
	_only_by_the_sea()
	_river()
	_salt_and_more()
	_no_wood()
	_cheese()
	_work()


func check_is(ok: bool, text: String) -> bool:
	check(ok, text)
	return ok


func _fill(sim: Simulation, goods: Dictionary) -> void:
	for good: StringName in goods:
		sim.stockpile.add(good, int(goods[good]) - sim.stockpile.amount(good))


func _works_at_the_sea(sim: Simulation) -> Building:
	sim.gifts.land = &"islands"
	var size := sim.region.size
	@warning_ignore("integer_division")
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	for r: int in range(12, size, 4):
		for x: int in range(-r, r + 1, 4):
			for z: int in range(-r, r + 1, 4 if absi(x) == r else maxi(r * 2, 1)):
				var at := camp + Vector2i(x, z)
				if sim.buildings.check(&"salt_works", at, 0) == BuildingSystem.Problem.NONE:
					var b: Building = sim.buildings.buildings[sim.buildings.place(&"salt_works", at, 0)]
					sim.scheduler.cancel(b.finish_event)
					sim.buildings._on_finished({"data": {"id": b.id}})
					return b
	return null


func _only_by_the_sea() -> void:
	var sim := _sim(4, 0)
	var b := _works_at_the_sea(sim)
	if not check_is(b != null, "there is a place by the sea"):
		return
	check(sim.region.sea_within(b.rect(), 7), "the sea is close to it")
	var dry := 0
	for i: int in 400:
		var at := Vector2i(20 + (i * 37) % (sim.region.size - 60), 20 + (i * 53) % (sim.region.size - 60))
		var problem := sim.buildings.check(&"salt_works", at, 0)
		var near := sim.region.sea_within(Rect2i(at, Vector2i(14, 12)), 7)
		dry += 1 if problem == BuildingSystem.Problem.NO_SEA else 0
		if (problem == BuildingSystem.Problem.NONE) and not near or problem == BuildingSystem.Problem.NO_SEA and near:
			check(false, "%s: %s" % [at, BuildingSystem.PROBLEM_TEXT[problem]])
	check(dry > 0, "not away from the sea (%d places tried)" % dry)
	sim.gifts.land = &"plain"
	check(sim.buildings.check(&"salt_works", b.origin + Vector2i(0, 0), 0) == BuildingSystem.Problem.NOT_HERE, "and only on the islands")


## A river is water too, but there is no salt in it.
func _river() -> void:
	var map := _sim(1, 0).region
	for cell: int in map.terrain.size():
		if map.terrain[cell] == RegionMap.WATER:
			map.terrain[cell] = RegionMap.MEADOW
	for z: int in map.size:
		for x: int in range(60, 72):
			map.terrain[map.index(x, z)] = RegionMap.WATER
	check(not map.sea_within(Rect2i(74, 78, 14, 12), 7), "a river 12 m wide is not enough")
	for z: int in range(50, 122):
		for x: int in range(12, 72):
			map.terrain[map.index(x, z)] = RegionMap.WATER
	check(map.sea_within(Rect2i(74, 78, 14, 12), 7), "a wide bay is")
	check(not map.sea_within(Rect2i(90, 78, 14, 12), 7), "but not from far away")


func _salt_and_more() -> void:
	var sim := _sim(8, 0)
	var b := _works_at_the_sea(sim)
	var store := _near(sim, &"storehouse", b)
	if not check_is(b != null and store != null, "salt works and a store near by"):
		return
	_fill(sim, {&"bread": 900, &"wood": 200})
	_until(sim, DAY * 2)
	var salt: int = sim.stockpile.amount(&"salt") + b.output.get(&"salt", 0)
	check(salt >= 12 and salt < 120, "salt from wood and the sea (%d in two days)" % salt)
	check(sim.stockpile.amount(&"salt") > 0, "and somebody carries it to the store")
	check(sim.stockpile.amount(&"wood") < 200 and sim.stockpile.amount(&"wood") > 150, "it burns little wood (%d left)" % sim.stockpile.amount(&"wood"))
	check(b.input.get(&"salt", 0) == 3, "a little stays there for salting (%d)" % b.input.get(&"salt", 0))
	check(not sim.logistics.is_food(&"salt"), "salt alone is no supper")
	_fill(sim, {&"fish": 60, &"cabbages": 60, &"bread": 900})
	_until(sim, DAY * 5)
	for good: StringName in [&"salted_fish", &"sauerkraut"]:
		var n: int = sim.stockpile.amount(good) + b.output.get(good, 0)
		check(n >= 9 and sim.logistics.is_food(good), "%s for the winter (%d)" % [good, n])
	var winter := DAY * sim.calendar.days_per_season * 3
	sim.tick = winter + 9 * 60
	sim.production.step()
	check(b.status != ProductionSystem.Status.WINTERING, "the pan is hot in winter as well")
	# always more food than went in, and it is the last to be eaten
	var def: BuildingDef = defs.buildings[&"salt_works"]
	for way: Array in def.recipes().slice(1):
		var takes := way[0] as Dictionary
		check((way[1] as Dictionary).values()[0] > takes.values()[0] and takes[&"salt"] == 1, "salting gives more food than it takes")
	check(sim.balance.foods.find(&"salted_fish") > sim.balance.foods.find(&"fish"), "fresh fish is eaten first")


func _near(sim: Simulation, id: StringName, by: Building) -> Building:
	if by == null:
		return null
	for r: int in range(12, 60, 3):
		for i: int in 12:
			var at := Vector2i((by.middle() + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			if sim.buildings.check(id, at, 0) == BuildingSystem.Problem.NONE:
				var b: Building = sim.buildings.buildings[sim.buildings.place(id, at, 0)]
				sim.scheduler.cancel(b.finish_event)
				sim.buildings._on_finished({"data": {"id": b.id}})
				return b
	return null


## Without wood nothing is locked for good: it only waits.
func _no_wood() -> void:
	var sim := _sim(4, 0)
	var b := _works_at_the_sea(sim)
	_near(sim, &"storehouse", b)
	_fill(sim, {&"wood": 0, &"bread": 400})
	_until(sim, DAY + 10 * 60)
	check(b.output.is_empty() and b.status == ProductionSystem.Status.NO_INPUT, "without wood there is no salt")
	_fill(sim, {&"wood": 40})
	_until(sim, DAY * 2 + 12 * 60)
	check(sim.stockpile.amount(&"salt") + b.output.get(&"salt", 0) > 0, "with wood it goes on")


func _cheese() -> void:
	var def: BuildingDef = defs.buildings[&"dairy"]
	check(def.recipe_inputs == ({&"milk": 4} as Dictionary[StringName, int]) and def.recipe_outputs[&"cheese"] == 5, "cheese without salt as before")
	check(def.second_inputs[&"milk"] == 4 and def.second_outputs[&"cheese"] == 7, "with salt there is more of it")
	var sim := _sim(4, 0)
	_build(sim, &"storehouse")
	var b := _build(sim, &"dairy")
	_fill(sim, {&"milk": 200, &"salt": 20, &"bread": 500})
	_until(sim, DAY * 2)
	check(sim.stockpile.amount(&"cheese") + b.output.get(&"cheese", 0) > 0, "a dairy anywhere takes salt from a store")
	check(sim.stockpile.amount(&"salt") + b.input.get(&"salt", 0) < 20, "and uses it up")


## Nobody walks through the pans, the hearth or the posts, and everybody faces what they work at.
func _work() -> void:
	var things: Array[Rect2] = [SaltModels.HOUSE, SaltModels.HEARTH, SaltModels.BOARD, SaltModels.TABLE, SaltModels.SHED, SaltWork.RACK,
		Rect2(SaltModels.PANS, SaltModels.PAN * 3.0 + Vector2.ONE * SaltModels.RIM), Rect2(SaltModels.WHEEL.x - 0.5, -3.7, 1.0, 1.75)]
	for i: int in SaltWork.BARRELS:
		var at := SaltWork.barrel(i)
		things.append(Rect2(at.x - 0.22, at.z - 0.22, 0.44, 0.44))
	for turn: int in 2:
		for recipe: int in 3:
			var hit := ""
			var last := SaltWork.place(turn, 0.999, recipe)
			for i: int in 200:
				var at := SaltWork.place(turn, i / 200.0, recipe)
				for k: int in 21:
					var p := Vector2(last.x, last.y).lerp(Vector2(at.x, at.y), k / 20.0)
					for r: Rect2 in things:
						if r.grow(0.1).has_point(p) and hit == "":
							hit = "%s at %.2f near %s" % [r, i / 200.0, p]
				last = at
			check(hit == "", "worker %d, recipe %d: nothing stands in the way %s" % [turn, recipe, hit])
	var white := SaltModels.pan(2, 2).get_center()
	for job: Array in [[0, 0, 0.1, SaltModels.WHEEL, 1.3], [0, 0, 0.4, Vector3(white.x, 0, white.y), 2.6], [0, 0, 0.7, SaltWork.hook(0), 1.2], [0, 1, 0.2, Vector3(2.46, 0, 4.3), 1.0],
			[0, 1, 0.7, SaltWork.barrel(0), 1.0], [0, 2, 0.7, SaltWork.on_rack(2), 1.0], [1, 0, 0.1, Vector3(SaltModels.FIRE_X, 0, 1.65), 1.0], [1, 0, 0.5, SaltModels.KETTLE, 1.9], [1, 0, 0.9, Vector3(2.55, 0, 2.0), 1.0]]:
		var at := SaltWork.place(job[0], job[2], job[1])
		var goal := Vector2((job[3] as Vector3).x, (job[3] as Vector3).z) - Vector2(at.x, at.y)
		var ahead := Vector2(sin(deg_to_rad(at.z)), cos(deg_to_rad(at.z)))
		check(goal.length() < float(job[4]) and goal.normalized().dot(ahead) > 0.85, "worker %d, recipe %d within reach at %.2f (%.2f m)" % [job[0], job[1], job[2], goal.length()])
	var def: BuildingDef = defs.buildings[&"salt_works"]
	var gap := Rect2(Vector2(def.gaps[0].position) - Vector2(def.footprint) * 0.5, def.gaps[0].size)
	check(not things.any(func(r: Rect2) -> bool: return r.intersects(gap)), "the free corner is free")
	var b := Building.new()
	b.def_id = &"salt_works"
	b.cycle_active = true
	b.workers = 2
	b.status = ProductionSystem.Status.WORKING
	b.output = {&"salt": 40, &"salted_fish": 30, &"sauerkraut": 30}
	b.input = {&"wood": 24, &"fish": 12, &"cabbages": 12}
	var known := true
	for recipe: int in 3:
		b.recipe = recipe
		for i: int in 40:
			for thing: Array in SaltWork.things(b, i / 40.0, i % 5 == 0, i * 0.4):
				known = known and CitizenMeshes.load_of(thing[0]).get_surface_count() > 0
	check(known, "every basket, barrel and crock can be drawn")
