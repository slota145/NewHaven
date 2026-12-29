extends "res://tests/test_farming.gd"
## The pottery, the treasure of the lakes: clay that costs nothing but is not dug for a store, pots and bricks from it, dishes
## of families (supper goes further in them, until they break) and roofs of glazed tiles that the player orders.


func run() -> void:
	_works()
	_dishes()
	_roof()
	_changed_mind()
	_work()


func _finish(sim: Simulation, id: int) -> Building:
	var b: Building = sim.buildings.buildings.get(id)
	if b:
		sim.scheduler.cancel(b.finish_event)
		sim.buildings._on_finished({"data": {"id": id}})
	return b


func _put(sim: Simulation, what: StringName) -> Building:
	var size := sim.region.size
	@warning_ignore("integer_division")
	var camp := Vector2i(sim.routine.camp() % size, sim.routine.camp() / size)
	for r: int in range(8, size, 3):
		for x: int in range(-r, r + 1, 3):
			for z: int in range(-r, r + 1, 3 if absi(x) == r else maxi(r * 2, 1)):
				if sim.buildings.check(what, camp + Vector2i(x, z), 0) == BuildingSystem.Problem.NONE:
					return _finish(sim, sim.buildings.place(what, camp + Vector2i(x, z), 0))
	return null


## A settlement with one house that a family lives in.
func _town() -> Array:
	var sim := _sim(4, 0)
	sim.stockpile.add(&"bread", 900)
	_put(sim, &"storehouse")
	var home := _put(sim, &"house_small")
	for i: int in 30:
		if home == null or not _families(sim, home.id).is_empty():
			break
		_until(sim, sim.tick + 720)
	return [sim, home]


func _families(sim: Simulation, house: int) -> Array[Household]:
	var out: Array[Household] = []
	for id: int in sim.population.households:
		var h: Household = sim.population.households[id]
		if h.dwelling_id and sim.population.dwellings[h.dwelling_id].building_id == house:
			out.append(h)
	return out


func _works() -> void:
	var sim := _sim(8, 0)
	sim.gifts.land = &"plain"
	check(_put(sim, &"pottery") == null, "no clay on the plain")
	sim.gifts.land = &"lakes"
	var store := _put(sim, &"storehouse")
	var b := _put(sim, &"pottery")
	check(b != null and store != null, "a pottery by the lakes")
	if b == null:
		return
	sim.stockpile.add(&"bread", 900)
	sim.stockpile.add(&"wood", 100 - sim.stockpile.amount(&"wood"))
	_until(sim, DAY * 3)
	var pots: int = sim.stockpile.amount(&"pots") + b.output.get(&"pots", 0)
	var bricks: int = sim.stockpile.amount(&"bricks") + b.output.get(&"bricks", 0)
	var clay: int = sim.stockpile.amount(&"clay") + b.output.get(&"clay", 0)
	print("three days: %d pots, %d bricks, %d clay left, %d wood" % [pots, bricks, clay, sim.stockpile.amount(&"wood")])
	check(pots >= 8 and bricks >= 12, "pots (%d) and bricks (%d) in three days" % [pots, bricks])
	check(clay <= pots + bricks, "clay is dug for work, not for a store (%d)" % clay)
	check(sim.stockpile.amount(&"pots") > 0, "somebody carries pots to the store")


func _dishes() -> void:
	var town := _town()
	var sim: Simulation = town[0]
	var home: Building = town[1]
	if home == null or _families(sim, home.id).is_empty():
		check(false, "a family in a house")
		return
	var h := _families(sim, home.id)[0]
	check(not sim.comforts.cooks(h), "no dishes yet")
	sim.stockpile.add(&"pots", 2)
	_until(sim, sim.tick + DAY * 3)
	check(sim.comforts.dishes.has(home.id) and sim.stockpile.amount(&"pots") == 0, "the family fetched two pots home")
	check(sim.comforts.cooks(h), "and cooks in them")
	var again := HomeComforts.new(sim)
	again.from_dict(sim.comforts.to_dict())
	check(again.dishes == sim.comforts.dishes, "dishes are in the save")
	var before := _supper(sim)
	var kept: int = sim.comforts.dishes[home.id]
	sim.comforts.dishes.clear()
	check(before < _supper(sim), "supper goes further in good pots (%d)" % before)
	sim.comforts.dishes[home.id] = kept
	_until(sim, kept + DAY)
	check(not sim.comforts.dishes.has(home.id), "in the end every jug breaks")


## How much of the store six suppers take.
func _supper(sim: Simulation) -> int:
	var had := sim.stockpile.amount(&"bread")
	for i: int in 6:
		sim.food._meal()
	return had - sim.stockpile.amount(&"bread")


func _roof() -> void:
	var town := _town()
	var sim: Simulation = town[0]
	var home: Building = town[1]
	if home == null or _families(sim, home.id).is_empty():
		check(false, "a family in a house")
		return
	check(not sim.comforts.knows_tiles(), "nobody speaks of tiles before there are any")
	sim.submit(TileRoofCommand.new(home.id, 1))
	_until(sim, sim.tick + DAY)
	check(sim.comforts.ordered.get(home.id, -1) == 1 and sim.comforts.roofs.is_empty(), "no roof without tiles")
	sim.stockpile.add(&"bricks", 6)
	_until(sim, sim.tick + DAY * 2)
	check(sim.comforts.brought.get(home.id, 0) == 6 and sim.stockpile.amount(&"bricks") == 0, "half of it lies by the house (%d)" % sim.comforts.brought.get(home.id, 0))
	var again := HomeComforts.new(sim)
	again.from_dict(sim.comforts.to_dict())
	check(again.brought == sim.comforts.brought and again.ordered == sim.comforts.ordered, "tiles by the house are in the save")
	sim.stockpile.add(&"bricks", 20)
	_until(sim, sim.tick + DAY * 3)
	check(sim.comforts.roofs.get(home.id, -1) == 1 and not sim.comforts.ordered.has(home.id), "a blue roof")
	check(sim.stockpile.amount(&"bricks") == 14, "it took %d tiles and no more (%d left)" % [HomeComforts.ROOF, sim.stockpile.amount(&"bricks")])
	again.from_dict(sim.comforts.to_dict())
	check(again.roofs == sim.comforts.roofs, "roofs are in the save")
	var c: Citizen = null
	for id: int in sim.population.citizens:
		if sim.population.home_of(sim.population.citizens[id]) == home:
			c = sim.population.citizens[id]
	_until(sim, (sim.tick / DAY + 1) * DAY + 8 * 60)
	check(c != null and sim.comforts.warm(c), "warm in the morning")
	_until(sim, sim.tick + 7 * 60)
	check(not sim.comforts.warm(c), "but not in the afternoon")
	sim.comforts.glazed[home.id] = true
	check(sim.comforts.warm(c), "with glass in the windows too: all day")


func _changed_mind() -> void:
	var town := _town()
	var sim: Simulation = town[0]
	var home: Building = town[1]
	if home == null:
		return
	sim.comforts.order_roof(home.id, 0)
	sim.comforts.brought[home.id] = 8
	var had := sim.stockpile.amount(&"bricks")
	sim.comforts.order_roof(home.id, -1)
	check(sim.stockpile.amount(&"bricks") == had + 8 and sim.comforts.ordered.is_empty() and sim.comforts.brought.is_empty(), "tiles that nobody wants go back")
	sim.comforts.order_roof(home.id, 9)
	check(sim.comforts.ordered.is_empty(), "no such colour")


## Everybody stands on something, and their poses are the ones of the shader.
func _work() -> void:
	var def: BuildingDef = defs.buildings[&"pottery"]
	var lot := Rect2(-6.5, -5.5, 13.0, 11.0)
	for recipe: int in 3:
		for turn: int in 2:
			for i: int in 50:
				var p := i / 50.0
				var at := PotteryWork.place(turn, p, recipe)
				var pose := PotteryWork.pose(turn, p, i * 0.37, recipe)
				if not lot.has_point(Vector2(at.x, at.y)) or pose >= 240.0:
					check(false, "recipe %d, %d at %.2f: %s, pose %.1f" % [recipe, turn, p, at, pose])
	check(PotteryModels.floor_at(Vector2(PotteryWork.AT_PIT.x, PotteryWork.AT_PIT.y)) < BuildingModels.FLOOR_Y - 0.1, "whoever digs stands in the pit")
	check(PotteryModels.floor_at(Vector2(PotteryWork.AT_PLATES.x, PotteryWork.AT_PLATES.y)) == BuildingModels.FLOOR_Y, "and the other one on the ground")
	check(def.recipe_inputs.is_empty() and def.land == &"lakes", "clay for free, by the lakes")
