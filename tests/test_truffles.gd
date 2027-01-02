extends "res://tests/test_base.gd"
## Truffles: the keeper of the pigs walks the oldest sow to the woods in autumn and winter, she digs, sometimes she eats them, and
## what is in the basket counts at the pen. Guests are served them, and all of it is saved.

const DAY := GameCalendar.MINUTES_PER_DAY


## The cells of the best pen, looked for once.
var _best := PackedInt32Array()


func run() -> void:
	_places()
	_walk()
	_not_now()
	_felled()
	_dish()
	_goods()


## A pen near woods with truffles, everybody fed; the season (0..3).
func _pen(season: int, seed_ := 1234) -> Array:
	var setup: GameSetup = defs.setup(&"normal")
	setup.world_seed = seed_
	setup.free_building = true
	setup.starting_families = 3
	setup.starting_children = 0
	var sim := Simulation.new(defs.balance, setup, defs.buildings, defs.terrains, defs.names)
	sim.stockpile.add(&"bread", 9000)
	sim.stockpile.add(&"carrots", 900)
	var camp := Walk.centre(sim.routine.camp(), sim.region.size)
	var best := _best
	var most := 1 if _best else -1
	for r: int in range(14, 100, 9) if most < 1 else []:
		for i: int in 12:
			var at := Vector2i((camp + Vector2.from_angle(i * TAU / 12.0) * r).floor())
			var cells := FieldPlan.rect_cells(Rect2i(at, Vector2i(12, 10)), sim.region.size)
			if sim.buildings.plan_field(&"pig_pen", cells).cells.size() != 120:
				continue
			var n := 0
			for tree: int in sim.region.tree_cells:
				if Walk.centre(tree, sim.region.size).distance_to(Vector2(at) + Vector2(6, 5)) < Truffles.REACH and sim.truffles.grow_at(tree):
					n += 1
			if n > most:
				most = n
				best = cells
	if most < 1:
		return []
	_best = best
	sim.tick = (season * 6 + 1) * DAY + 6 * 60
	var b: Building = sim.buildings.buildings[sim.buildings.place_field(&"pig_pen", best)]
	sim.scheduler.cancel(b.finish_event)
	sim.buildings._on_finished({"data": {"id": b.id}})
	sim.pig_keeping.settle(b)
	return [sim, b]


func check_is(ok: bool, what: String) -> bool:
	check(ok, what)
	return ok


func _all(sim: Simulation, b: Building) -> int:
	return b.output.get(&"truffles", 0) + sim.stockpile.amount(&"truffles") + sim.logistics.carried().get(&"truffles", 0)


func _told(sim: Simulation, kind: StringName) -> int:
	return sim.chronicle.entries.filter(func(e: Dictionary) -> bool: return e["k"] == kind).size()


func _places() -> void:
	var made := _pen(2)
	if not check_is(not made.is_empty(), "there is a pen near truffles"):
		return
	var sim: Simulation = made[0]
	var b: Building = made[1]
	var n := sim.truffles.around(b)
	check(n.x > 0 and n.x == n.y, "places in the woods around, all untouched (%d)" % n.x)
	var given: Array[int] = [0, 0, 0, 0]
	for tree: int in sim.region.tree_cells:
		if sim.truffles.grow_at(tree):
			given[sim.truffles.gives(tree)] += 1
	var all: int = given.reduce(func(x: int, y: int) -> int: return x + y, 0)
	check(given.min() > 0 and given[0] < all * 0.3, "from none (eaten) to three at a place: %s" % str(given))


func _walk() -> void:
	var made := _pen(2)
	var sim: Simulation = made[0]
	var b: Building = made[1]
	var before := sim.truffles.around(b)
	var sow := sim.truffles.nose(b.herd)
	check(sow != null and not sow.ram, "the best nose is a sow")
	var dig := 0
	var saved := false
	var late := false
	var days: Dictionary[int, bool] = {}
	var expected := 0
	for i: int in 4 * DAY:
		var held := {}
		for tree: int in sim.truffles.dug:
			held[tree] = true
		sim.step()
		for tree: int in sim.truffles.dug:
			if not held.has(tree):
				expected += sim.truffles.gives(tree)
				check(sim.region.has_tree(tree) and Walk.centre(tree, sim.region.size).distance_to(b.middle()) <= Truffles.REACH, "she digs under a tree near by")
		var o := sim.truffles.of_building(b.id)
		if o:
			days[sim.calendar.day(sim.tick)] = true
			late = late or sim.calendar.minute_of_day(sim.tick) > 18 * 60 + 30
			var c := sim.workforce.workers_of(b.id)[0]
			if days.size() == 1 and dig == 1:
				check(c.basket_good == Truffles.LEASH and sim.truffles.is_out(b.id, sow.id), "she is out with her keeper")
			if o.since >= 0:
				dig += 1
				if not saved:
					saved = true
					var copy := Simulation.new(defs.balance, sim.setup, defs.buildings, defs.terrains, defs.names)
					copy.from_dict(JSON.parse_string(JSON.stringify(sim.to_dict())) as Dictionary)
					var same := copy.truffles.of_building(b.id)
					check(same != null and same.tree == o.tree and same.since == o.since and same.pig == o.pig, "a walk is saved")
					for k: int in DAY:
						copy.step()
						if copy.truffles.of_building(b.id) == null:
							break
					check(copy.truffles.of_building(b.id) == null and copy.truffles.dug.size() > 0, "and goes on after loading")
	# unless a river keeps her from all the rest
	var rest := sim.truffles._places(b).filter(func(tree: int) -> bool: return sim.truffles.left_at(tree) and not sim.truffles._barred.has(tree)).size()
	check(dig > 0 and (days.size() >= 3 or rest == 0) and not late, "once a day, home before the evening (%d days)" % days.size())
	var walked := sim.truffles.of_building(b.id)
	check(walked == null and _all(sim, b) == expected and expected > 0, "all that was found is there, and only that: %d of %d" % [_all(sim, b), expected])
	check(sim.truffles.around(b).y < before.y, "every place gives only once a year")
	check(sim.stockpile.amount(&"truffles") > 0 and not sim.logistics.is_food(&"truffles"), "a porter carries them to a store, nobody eats them for supper")
	check(_told(sim, &"first_truffles") == 1, "the chronicle knows")
	check(b.herd.watered_day >= sim.calendar.day(sim.tick) - 1 and not sim.pig_keeping.hungry(b.herd), "the pigs are looked after all the same")
	sim.tick += 24 * DAY
	check(sim.truffles.left_at(sim.truffles.dug.keys()[0]), "next year there are new ones")


func _not_now() -> void:
	for season: int in [0, 1]:
		var made := _pen(season)
		var sim: Simulation = made[0]
		for i: int in DAY:
			sim.step()
			if not sim.truffles.outings.is_empty():
				break
		check(sim.truffles.outings.is_empty(), "no walks in season %d" % season)
	var made := _pen(3)
	var sim: Simulation = made[0]
	var out := false
	for i: int in DAY:
		sim.step()
		out = out or not sim.truffles.outings.is_empty()
	check(out, "but in winter")


func _felled() -> void:
	var made := _pen(2)
	var sim: Simulation = made[0]
	var b: Building = made[1]
	for i: int in DAY:
		sim.step()
		if sim.truffles.of_building(b.id):
			break
	var o := sim.truffles.of_building(b.id)
	if not check_is(o != null, "on the way"):
		return
	var tree := o.tree
	var n := sim.truffles.around(b).x
	sim.region.removed_trees[tree] = true
	for i: int in DAY:
		sim.step()
		if sim.truffles.of_building(b.id) == null:
			break
	check(sim.truffles.of_building(b.id) == null and not sim.truffles.dug.has(tree), "where the tree was felled there is nothing to dig")
	sim.tick += 200
	check(sim.truffles.around(b).x == n - 1, "and no place any more")
	# the keeper gets another trade on the way
	sim.tick += DAY
	for i: int in 2 * DAY:
		sim.step()
		if sim.truffles.of_building(b.id):
			break
	b.wanted_workers = 0
	b.paused = true
	var keeper: int = sim.truffles.outings.keys()[0]
	sim.population.citizens[keeper].workplace_id = 0
	for i: int in 12:
		sim.step()
	check(sim.truffles.outings.is_empty(), "nobody walks a pig of somebody else")


func _dish() -> void:
	var made := _pen(2)
	var sim: Simulation = made[0]
	var b := Building.new()
	b.def_id = &"tavern"
	b.input = {&"beer": 9, &"truffles": 2} as Dictionary[StringName, int]
	var got: Array[StringName] = []
	for i: int in 9:
		got.append(sim.tavern._pour(b, i))
	check(got.count(&"truffles") == 2 and got.count(&"beer") == 7, "now and then there is the dish with truffles: %s" % str(got))
	check((defs.buildings[&"inn"] as BuildingDef).recipe_inputs.has(&"truffles") and (defs.buildings[&"tavern"] as BuildingDef).recipe_inputs.has(&"truffles"), "both houses serve it")


func _goods() -> void:
	for what: StringName in [&"truffle", &"truffles", &"heap_truffles", &"truffle_hole"]:
		check(CitizenMeshes.load_of(what).get_surface_count() > 0, "%s can be drawn" % what)
	check(defs.balance.trade_values.get(&"truffles", 0) > defs.balance.trade_values[&"mushrooms"] * 4, "worth far more than mushrooms")
